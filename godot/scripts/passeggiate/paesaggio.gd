class_name PaesaggioSentiero
extends Node2D
## Paesaggio a più piani in parallasse, disegnato nel codice, diverso per sentiero e per ora del giorno.
## Due istanze nella passeggiata: piano "fondo" (cielo, lontananze, piani medi, sentiero) dietro al cavallo e
## piano "davanti" (primo piano) sopra al cavallo. Il disegno delle singole forme è in FormePaesaggio.

const PX_M := 25.0  ## pixel per metro sul piano del sentiero

## Luce delle ore: cielo, sole (posizione in frazioni di larghezza / altezza dell'orizzonte), tinta e foschia.
const ORE := {
	"alba": {"alto": Color(0.40, 0.50, 0.72), "basso": Color(0.99, 0.80, 0.66), "sole": Color(1.0, 0.88, 0.64),
		"sole_pos": Vector2(0.18, 0.72), "luce": Color(1.0, 0.93, 0.88), "foschia": Color(0.93, 0.80, 0.76)},
	"giorno": {"alto": Color(0.33, 0.57, 0.84), "basso": Color(0.80, 0.89, 0.95), "sole": Color(1.0, 0.98, 0.88),
		"sole_pos": Vector2(0.80, 0.22), "luce": Color(1.0, 1.0, 1.0), "foschia": Color(0.76, 0.85, 0.92)},
	"tramonto": {"alto": Color(0.27, 0.25, 0.50), "basso": Color(1.0, 0.64, 0.42), "sole": Color(1.0, 0.72, 0.42),
		"sole_pos": Vector2(0.72, 0.84), "luce": Color(1.0, 0.82, 0.72), "foschia": Color(0.90, 0.62, 0.56)},
}

var sentiero := "bosco"
var ora := "giorno"
var piano := "fondo"                   ## "fondo" o "davanti"
var dimensione := Vector2(390, 844)
var y_orizzonte := 420.0
var y_terra := 600.0                   ## dove poggiano gli zoccoli
var avanzamento := 0.0                 ## metri percorsi
var x_riferimento := 136.0             ## x dello schermo che corrisponde ad "avanzamento"
var soggetti: Array = []               ## soggetti dei panorami: [{id, pos}]
var animato := true

var _t := 0.0
var _f: FormePaesaggio


func _ready() -> void:
	_f = FormePaesaggio.new(self)
	set_process(animato)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func tempo() -> float:
	return _t


# ---------------------------------------------------------------- aiuti comuni

func tinta(base: Color, profondita: float = 0.0) -> Color:
	## Colore sotto la luce dell'ora, schiarito verso la foschia con la distanza (0 vicino, 1 orizzonte).
	var o: Dictionary = ORE[ora]
	var l: Color = o.luce
	var c := Color(base.r * l.r, base.g * l.g, base.b * l.b, base.a)
	return c.lerp(Color(o.foschia, base.a), clampf(profondita, 0.0, 1.0))


func scorri(k: float) -> float:
	return avanzamento * PX_M * k


func h(i: int, sale: int) -> float:
	## Numero 0..1 fisso per (i, sale): niente casualità, il paesaggio è sempre lo stesso.
	var x := (i * 374761393 + sale * 668265263) & 0x7FFFFFFF
	x = ((x ^ (x >> 13)) * 1274126177) & 0x7FFFFFFF
	return float((x ^ (x >> 16)) & 0xFFFF) / 65535.0


func rumore(x: float, sale: int) -> float:
	var i := floori(x)
	var f := x - i
	f = f * f * (3.0 - 2.0 * f)
	return lerpf(h(i, sale), h(i + 1, sale), f)


func crinale(x: float, scala: float, sale: int) -> float:
	## Rumore morbido 0..1 a tre ottave.
	var u := x / scala
	return rumore(u, sale) * 0.62 + rumore(u * 2.3, sale + 1) * 0.28 + rumore(u * 5.3, sale + 2) * 0.10


func cresta(x: float, scala: float, sale: int) -> float:
	## Rumore a creste aguzze 0..1 (cime di montagna).
	var u := x / scala
	var s := 0.0
	var a := 0.6
	var tot := 0.0
	for o in 4:
		s += a * (1.0 - absf(rumore(u, sale + o) * 2.0 - 1.0))
		tot += a
		u *= 2.1
		a *= 0.45
	return pow(s / tot, 1.6)


func profilo(k: float, base: float, amp: float, scala: float, sale: int, aguzzo := false, passo := 6.0) -> PackedVector2Array:
	## Linea di un crinale (punti da sinistra a destra) per lo strato con parallasse k.
	var sc := scorri(k)
	var pts := PackedVector2Array()
	var x := -passo
	while x <= dimensione.x + passo:
		var n := cresta(x + sc, scala, sale) if aguzzo else crinale(x + sc, scala, sale)
		pts.append(Vector2(x, base - amp * n))
		x += passo
	return pts


func riempi_sotto(linea: PackedVector2Array, colore: Color, fondo := -1.0) -> PackedVector2Array:
	var y := dimensione.y + 4.0 if fondo < 0.0 else fondo
	var p := linea.duplicate()
	p.append(Vector2(linea[linea.size() - 1].x, y))
	p.append(Vector2(linea[0].x, y))
	draw_colored_polygon(p, colore)
	return p


func per_ogni(k: float, spaziatura: float, margine: float, sale: int, f: Callable, deriva := 0.0) -> void:
	## Chiama f(i, x_schermo) per ogni oggetto dello strato k visibile (posti a intervalli con un po' di scarto).
	## deriva: pixel in più di scorrimento (nuvole, onde che si muovono da sole).
	var sc := scorri(k) + deriva
	var i0 := floori((sc - margine) / spaziatura)
	var i1 := floori((sc + dimensione.x + margine) / spaziatura)
	for i in range(i0, i1 + 1):
		f.call(i, i * spaziatura + h(i, sale) * spaziatura * 0.7 - sc)


func ellisse(c: Vector2, rx: float, ry: float, colore: Color) -> void:
	draw_set_transform(c, 0.0, Vector2(1.0, ry / maxf(rx, 0.01)))
	draw_circle(Vector2.ZERO, rx, colore)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func banda(y0: float, y1: float, c0: Color, c1: Color) -> void:
	## Rettangolo a tutta larghezza con sfumatura verticale.
	var w := dimensione.x
	draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(w, y0), Vector2(w, y1), Vector2(0, y1)]),
		PackedColorArray([c0, c0, c1, c1]))


func x_soggetto(pos: float) -> float:
	## I soggetti dei panorami stanno sul piano medio (parallasse 0,5).
	return x_riferimento + (pos - avanzamento) * PX_M * 0.5


# ---------------------------------------------------------------- disegno

func _draw() -> void:
	if _f == null:
		_f = FormePaesaggio.new(self)
	if piano == "davanti":
		_f.primo_piano()
		return
	_cielo()
	match sentiero:
		"lago":
			_f.lago()
		"spiaggia":
			_f.spiaggia()
		"montagna":
			_f.montagna()
		_:
			_f.bosco()


func disegna_soggetti() -> void:
	for s in soggetti:
		var x := x_soggetto(float(s.pos))
		if x > -160.0 and x < dimensione.x + 160.0:
			SoggettiPanorama.disegna(self, String(s.id), x)


func _cielo() -> void:
	var o: Dictionary = ORE[ora]
	banda(0.0, y_orizzonte, o.alto, o.basso)
	banda(y_orizzonte - 1.0, y_terra + 40.0, o.basso, o.basso)
	var sp: Vector2 = o.sole_pos
	var c := Vector2(sp.x * dimensione.x, sp.y * y_orizzonte)
	var sole: Color = o.sole
	for i in 7:
		draw_circle(c, 26.0 + i * 16.0, Color(sole, 0.07))
	draw_circle(c, 24.0, Color(sole, 0.95))
	# nuvole: scorrono piano, e un poco da sole
	per_ogni(0.03, 210.0, 120.0, 7, func(i: int, xx: float) -> void:
		var y := y_orizzonte * (0.12 + 0.42 * h(i, 8))
		var col := Color(1, 1, 1, 0.82).lerp(Color(o.basso, 0.82), 0.35)
		var r := 26.0 + 16.0 * h(i, 9)
		for j in 5:
			ellisse(Vector2(xx + (j - 2) * r * 0.8, y - absf(j - 2) * -4.0 - (8.0 if j == 2 else 0.0)), r * (1.0 - absf(j - 2) * 0.18), r * 0.42, col), _t * 5.0)
