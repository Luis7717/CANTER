class_name SaltoOstacoloVista
extends Node2D
## Un elemento del percorso disegnato di lato, in leggera prospettiva: il ritto vicino (bandiera rossa, a destra del
## cavaliere) è in basso a sinistra, quello lontano (bandiera bianca) in alto a destra. Barriere a strisce sui ritti,
## ali, numero dell'ostacolo, zona di battuta a terra, barriere che cadono, spruzzi della riviera.
##
## Origine: a terra sulla linea del cavallo, al primo piano dell'ostacolo. Le parti "vicine" (ritto, ala, numero) sono
## in un nodo figlio davanti al cavallo (z_index più alto).

const PX_M := 45.0          ## pixel per metro in orizzontale
const CM_PX := 0.5          ## pixel per centimetro in altezza (coerente col cavallo a scala 0.55)
const DX := 18.0            ## mezza profondità prospettica
const DY := 27.0
const ALTO_RITTO := 16.0    ## quanto il ritto supera la barriera più alta
const DURATA_CADUTA := 0.7
const DURATA_SPRUZZO := 0.9
const SIEPE_CM := 40.0
const BIANCO := Color(0.97, 0.96, 0.92)
const SCURO := Color(0.16, 0.13, 0.11, 0.85)
const ACQUA := Color(0.27, 0.55, 0.78)
const LIVREE := [
	{"a": Color(0.78, 0.17, 0.15), "ala": Color(0.20, 0.36, 0.27)},
	{"a": Color(0.17, 0.33, 0.66), "ala": Color(0.17, 0.33, 0.66)},
	{"a": Color(0.22, 0.52, 0.32), "ala": Color(0.55, 0.35, 0.20)},
	{"a": Color(0.92, 0.62, 0.16), "ala": Color(0.24, 0.24, 0.30)},
	{"a": Color(0.47, 0.26, 0.56), "ala": Color(0.80, 0.63, 0.25)},
]

var el: Dictionary = {}
var zona := false
var fin: Dictionary = {}
var fatto := false          ## già saltato: la zona di battuta sparisce

var _davanti: Node2D
var _cadute := {}           ## indice del piano -> secondi dalla caduta
var _spruzzo_t := -1.0
var _spruzzo_x := 0.0
var _font: Font


func imposta(elemento: Dictionary, mostra_zona: bool, finestre: Dictionary) -> void:
	el = elemento
	zona = mostra_zona
	fin = finestre
	_font = ThemeDB.fallback_font
	if _davanti == null:
		_davanti = Node2D.new()
		_davanti.z_index = 3
		_davanti.draw.connect(_disegna_davanti)
		add_child(_davanti)
	queue_redraw()


func abbatti(davanti: bool) -> void:
	## Fa cadere la barriera alta del primo piano (stacco tardi) o dell'ultimo (stacco presto).
	var p := piani()
	if p.is_empty():
		return
	_cadute[0 if davanti else p.size() - 1] = 0.0
	set_process(true)


func spruzzo(x_locale_m: float) -> void:
	_spruzzo_t = 0.0
	_spruzzo_x = x_locale_m * PX_M
	set_process(true)


func ripristina() -> void:
	## Dopo un rifiuto in una combinazione: barriere rimesse in sella, si risalta.
	_cadute.clear()
	_spruzzo_t = -1.0
	fatto = false
	queue_redraw()


func piani() -> Array:
	## Piani verticali dell'ostacolo: {dx (px dal primo piano), h (cm), sbarre: [altezze cm]}.
	var h := float(el.get("altezza", 0))
	var hf := float(el.get("altezza_fronte", h))
	var l := float(el.get("larghezza", 0)) / 100.0 * PX_M
	match String(el.get("tipo", "")):
		"verticale":
			return [{"dx": 0.0, "h": h, "sbarre": [h, h * 0.7, h * 0.4]}]
		"oxer":
			return [{"dx": 0.0, "h": hf, "sbarre": [hf, hf * 0.55]}, {"dx": l, "h": h, "sbarre": [h, h * 0.6]}]
		"triplice":
			var hm := (hf + h) * 0.5
			return [{"dx": 0.0, "h": hf, "sbarre": [hf]}, {"dx": l * 0.5, "h": hm, "sbarre": [hm, hm * 0.5]},
				{"dx": l, "h": h, "sbarre": [h, h * 0.55]}]
	return []


func _process(delta: float) -> void:
	var attivo := false
	for k in _cadute:
		if _cadute[k] < DURATA_CADUTA:
			_cadute[k] += delta
			attivo = true
	if _spruzzo_t >= 0.0:
		_spruzzo_t += delta
		if _spruzzo_t > DURATA_SPRUZZO:
			_spruzzo_t = -1.0
		attivo = true
	queue_redraw()
	if not attivo:
		set_process(false)


# ---------------------------------------------------------------- disegno (dietro il cavallo)

func _draw() -> void:
	if el.is_empty():
		return
	if zona and not fatto:
		_disegna_zona()
	if el.tipo == "riviera":
		_disegna_riviera()
		return
	var p := piani()
	var liv: Dictionary = LIVREE[int(el.get("colore", 0)) % LIVREE.size()]
	var h_max := 0.0
	for pi in p:
		h_max = maxf(h_max, float(pi.h))
	var ultimo: Dictionary = p[-1]
	_ala_su(self, Vector2(float(ultimo.dx) + DX, -DY), Vector2(1, -1.4), h_max, liv)
	for pi in p:
		_ritto_su(self, Vector2(float(pi.dx) + DX, -DY), float(pi.h), false)
	for i in p.size():
		_sbarre_piano(i, p[i], liv)


func _disegna_zona() -> void:
	var ideale := -float(el.ideale) * PX_M
	var buono := float(fin.get("buono", 1.0)) * PX_M
	var perf := float(fin.get("perfetto", 0.4)) * PX_M
	_striscia(ideale - buono, ideale + buono, Color(1, 1, 1, 0.16))
	_striscia(ideale - perf, ideale + perf, Color(1, 0.97, 0.85, 0.30))
	draw_line(Vector2(ideale - DX, DY), Vector2(ideale + DX, -DY), Color(0.55, 0.38, 0.22, 0.45), 2.0)


func _striscia(x0: float, x1: float, colore: Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(x0 - DX, DY), Vector2(x1 - DX, DY),
		Vector2(x1 + DX, -DY), Vector2(x0 + DX, -DY)]), colore)


func _disegna_riviera() -> void:
	var w := float(el.larghezza) / 100.0 * PX_M
	# specchio d'acqua con bordo
	_striscia(0.0, w, ACQUA.darkened(0.25))
	draw_colored_polygon(PackedVector2Array([Vector2(3 - DX, DY - 2), Vector2(w - 3 - DX, DY - 2),
		Vector2(w - 3 + DX, -DY + 2), Vector2(3 + DX, -DY + 2)]), ACQUA)
	for k in 4:
		var y := -DY + 6 + k * 8.0
		var off := DX * (-y / DY)
		var x0 := 12.0 + float(k * 17 % 30)
		draw_line(Vector2(x0 + off, y), Vector2(x0 + off + w * 0.35, y), Color(1, 1, 1, 0.35), 1.5)
	_ritto_su(self, Vector2(w + DX + 4, -DY), 60.0, false)
	# listello bianco sul bordo lontano (lì si giudica il piede in acqua)
	draw_line(Vector2(w - DX, DY), Vector2(w + DX, -DY), BIANCO, 4.0)
	# siepe bassa davanti
	var hs := SIEPE_CM * CM_PX
	var s0 := -0.45 * PX_M
	var verde := Color(0.20, 0.42, 0.22)
	# siepe come un piccolo prisma: fianco verso l'acqua, faccia vicina, cima
	draw_colored_polygon(PackedVector2Array([Vector2(-DX, DY), Vector2(DX, -DY), Vector2(DX, -DY - hs),
		Vector2(-DX, DY - hs)]), verde.darkened(0.15))
	draw_colored_polygon(PackedVector2Array([Vector2(s0 - DX, DY), Vector2(-DX, DY), Vector2(-DX, DY - hs),
		Vector2(s0 - DX, DY - hs)]), verde)
	draw_colored_polygon(PackedVector2Array([Vector2(s0 - DX, DY - hs), Vector2(-DX, DY - hs), Vector2(DX, -DY - hs),
		Vector2(s0 + DX, -DY - hs)]), verde.lightened(0.1))
	for k in 6:
		var t := float(k) / 5.0
		var base := Vector2(lerpf(s0, 0.0, 0.5) - DX + 2 * DX * t, DY - 2 * DY * t - hs)
		draw_circle(base, 4.5, Color(0.26, 0.52, 0.27))
	if _spruzzo_t >= 0.0:
		_disegna_spruzzo()


func _disegna_spruzzo() -> void:
	var t := _spruzzo_t
	var a := clampf(1.0 - t / DURATA_SPRUZZO, 0.0, 1.0)
	for i in 12:
		var vx := (float(i) - 5.5) * 16.0
		var vy := -110.0 - float(i % 4) * 28.0
		var p := Vector2(_spruzzo_x + vx * t, vy * t + 260.0 * t * t)
		if p.y <= 2.0:
			draw_circle(p, 3.0 + float(i % 3), Color(0.75, 0.88, 1.0, a))


func _sbarre_piano(i: int, piano: Dictionary, liv: Dictionary) -> void:
	var dx := float(piano.dx)
	var sbarre: Array = piano.sbarre
	for k in sbarre.size():
		var hpx := float(sbarre[k]) * CM_PX
		var a := Vector2(dx - DX, DY - hpx)
		var b := Vector2(dx + DX, -DY - hpx)
		if k == 0 and _cadute.has(i):
			var c := _caduta(a, b, float(_cadute[i]))
			a = c[0]
			b = c[1]
		_sbarra(a, b, liv.a)


func _caduta(a: Vector2, b: Vector2, t: float) -> Array:
	## Barriera che cade: prima scende il capo lontano, poi quello vicino; rimbalzo a terra.
	var fa := _rimbalzo(clampf((t - 0.08) / (DURATA_CADUTA - 0.1), 0.0, 1.0))
	var fb := _rimbalzo(clampf(t / (DURATA_CADUTA - 0.1), 0.0, 1.0))
	var a2 := Vector2(a.x + 16.0, DY - 3.0)
	var b2 := Vector2(b.x + 20.0, -DY - 3.0)
	return [a.lerp(a2, fa), b.lerp(b2, fb)]


static func _rimbalzo(x: float) -> float:
	## Easing "rimbalzo" (out bounce).
	if x < 1.0 / 2.75:
		return 7.5625 * x * x
	if x < 2.0 / 2.75:
		x -= 1.5 / 2.75
		return 7.5625 * x * x + 0.75
	if x < 2.5 / 2.75:
		x -= 2.25 / 2.75
		return 7.5625 * x * x + 0.9375
	x -= 2.625 / 2.75
	return 7.5625 * x * x + 0.984375


func _sbarra(a: Vector2, b: Vector2, colore: Color) -> void:
	draw_line(a, b, SCURO, 7.0)
	var n := 6
	for k in n:
		var p0 := a.lerp(b, float(k) / n)
		var p1 := a.lerp(b, float(k + 1) / n)
		draw_line(p0, p1, colore if k % 2 == 0 else BIANCO, 5.0)
	draw_line(a + Vector2(0, -1.5), b + Vector2(0, -1.5), Color(1, 1, 1, 0.35), 1.0)


# ---------------------------------------------------------------- disegno (davanti al cavallo)

func _disegna_davanti() -> void:
	if el.is_empty():
		return
	_targa()
	if el.tipo == "riviera":
		_ritto_su(_davanti, Vector2(-0.45 * PX_M - DX - 4, DY), 60.0, true)
		return
	var p := piani()
	var liv: Dictionary = LIVREE[int(el.get("colore", 0)) % LIVREE.size()]
	var h_max := 0.0
	for pi in p:
		h_max = maxf(h_max, float(pi.h))
	for pi in p:
		_ritto_su(_davanti, Vector2(float(pi.dx) - DX, DY), float(pi.h), true)
	_ala_su(_davanti, Vector2(-DX, DY), Vector2(-1, 1.4), h_max, liv)


func _ritto_su(nodo: CanvasItem, base: Vector2, h_cm: float, vicino: bool) -> void:
	## Ritto con piede e bandierina: rossa a destra del cavaliere (lato vicino), bianca a sinistra (lato lontano).
	var alto := h_cm * CM_PX + ALTO_RITTO
	nodo.draw_colored_polygon(PackedVector2Array([base + Vector2(-6, 0), base + Vector2(6, 0), base + Vector2(3, -5),
		base + Vector2(-3, -5)]), SCURO)
	nodo.draw_rect(Rect2(base.x - 2.5, base.y - alto, 5.0, alto), BIANCO)
	nodo.draw_rect(Rect2(base.x - 2.5, base.y - alto, 5.0, alto), SCURO, false, 1.0)
	var cima := base + Vector2(0, -alto)
	var col := Color(0.82, 0.12, 0.12) if vicino else BIANCO
	var bandiera := PackedVector2Array([cima, cima + Vector2(12, 4), cima + Vector2(0, 8)])
	nodo.draw_colored_polygon(bandiera, col)
	bandiera.append(cima)
	nodo.draw_polyline(bandiera, SCURO, 1.0)


func _ala_su(nodo: CanvasItem, base: Vector2, verso: Vector2, h_cm: float, liv: Dictionary) -> void:
	## Ala decorativa accanto al ritto: pannello a righe che scende verso l'esterno.
	var hpx := h_cm * CM_PX + ALTO_RITTO - 4.0
	var fuori := base + verso * 11.0
	var poly := PackedVector2Array([base, fuori, fuori + Vector2(0, -hpx * 0.6), base + Vector2(0, -hpx)])
	nodo.draw_colored_polygon(poly, liv.ala)
	for k in range(1, 4):
		var t := float(k) / 4.0
		nodo.draw_line(base + Vector2(0, -hpx * t), fuori + Vector2(0, -hpx * 0.6 * t), Color(1, 1, 1, 0.55), 1.2)
	poly.append(base)
	nodo.draw_polyline(poly, BIANCO, 1.5)


func _targa() -> void:
	## Numero dell'ostacolo su un paletto, sul lato vicino (a destra del cavaliere, come in campo).
	var testo := SaltoPercorso.etichetta(el)
	var base := Vector2(-DX - 34.0, DY + 22.0)
	var r := Rect2(base + Vector2(-15, -40), Vector2(30, 20))
	_davanti.draw_line(base, base + Vector2(0, -20), SCURO, 2.0)
	_davanti.draw_rect(r, BIANCO)
	_davanti.draw_rect(r, SCURO, false, 1.5)
	_davanti.draw_string(_font, r.position + Vector2(0, 15), testo, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Color(0.1, 0.1, 0.1))
