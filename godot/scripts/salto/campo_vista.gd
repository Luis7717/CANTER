class_name SaltoCampo
extends Node2D
## Sfondo del campo di gara visto di lato, in coordinate dello schermo: cielo, alberi, tribuna col pubblico, steccato,
## sabbia rastrellata. I piani scorrono a velocità diverse (parallasse) secondo la camera. Disegna anche le linee di
## partenza e arrivo (bandiere rossa a destra, bianca a sinistra).

const CIELO_ALTO := Color(0.58, 0.75, 0.90)
const CIELO_BASSO := Color(0.88, 0.91, 0.88)
const ALBERI := Color(0.30, 0.45, 0.32)
const ALBERI_SCURI := Color(0.24, 0.38, 0.27)
const TETTO := Color(0.20, 0.36, 0.27)
const GRADONI := [Color(0.86, 0.84, 0.80), Color(0.78, 0.76, 0.72)]
const SABBIA := Color(0.87, 0.77, 0.61)
const SABBIA_SCURA := Color(0.79, 0.68, 0.51)
const PISTA := Color(0.81, 0.70, 0.53)
const MAGLIE := [Color(0.80, 0.25, 0.20), Color(0.20, 0.35, 0.65), Color(0.95, 0.95, 0.92), Color(0.25, 0.25, 0.28),
	Color(0.90, 0.70, 0.25), Color(0.35, 0.55, 0.35), Color(0.60, 0.35, 0.55), Color(0.55, 0.75, 0.85)]
const PELLE := [Color(0.95, 0.80, 0.68), Color(0.80, 0.60, 0.45), Color(0.55, 0.38, 0.27), Color(0.92, 0.75, 0.60)]

const PARALLASSE_ALBERI := 0.15
const PARALLASSE_TRIBUNA := 0.4
const PARALLASSE_STECCATO := 0.75
const MODULO_TRIBUNA := 300.0
const LARGHEZZA_TRIBUNA := 250.0
const FILE := 5
const ALTEZZA_FILA := 22.0
const POSTO := 12.0
const CAMPATA := 72.0

var cam_x := 0.0
var larghezza := 390.0
var altezza := 844.0
var terra := 590.0                ## y della linea del cavallo
var linee: Array = []             ## [{x: px mondo, testo: "PARTENZA"}]
var _t := 0.0
var _font: Font


func _ready() -> void:
	_font = ThemeDB.fallback_font


func aggiorna(camera_x: float, dim: Vector2, y_terra: float, delta: float) -> void:
	cam_x = camera_x
	larghezza = dim.x
	altezza = dim.y
	terra = y_terra
	_t += delta
	queue_redraw()


func y_steccato() -> float:
	return terra - 250.0


func _draw() -> void:
	var ys := y_steccato()
	_cielo(ys)
	_alberi(ys - 120.0)
	_tribuna(ys)
	_sabbia(ys + 30.0)
	_steccato(ys)
	for l in linee:
		_linea(float(l.x) - cam_x, String(l.testo))


func _cielo(fondo: float) -> void:
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(larghezza, 0), Vector2(larghezza, fondo), Vector2(0, fondo)]),
		PackedColorArray([CIELO_ALTO, CIELO_ALTO, CIELO_BASSO, CIELO_BASSO]))
	# qualche nuvola lenta
	for i in 3:
		var x := fposmod(80.0 + i * 170.0 - cam_x * 0.05 - _t * 4.0, larghezza + 160.0) - 80.0
		var y := 70.0 + i * 28.0
		for k in 3:
			draw_circle(Vector2(x + k * 22.0, y - (8.0 if k == 1 else 0.0)), 16.0, Color(1, 1, 1, 0.75))


func _alberi(y: float) -> void:
	var off := fposmod(cam_x * PARALLASSE_ALBERI, 60.0)
	var i := int(floor(cam_x * PARALLASSE_ALBERI / 60.0))
	var x := -off - 60.0
	while x < larghezza + 60.0:
		var h := 26.0 + float(absi(hash(i)) % 22)
		draw_circle(Vector2(x, y + 40.0 - h), 30.0, ALBERI if i % 2 == 0 else ALBERI_SCURI)
		x += 60.0
		i += 1
	draw_rect(Rect2(0, y + 24.0, larghezza, 120.0), ALBERI_SCURI)


func _tribuna(ys: float) -> void:
	var cx := cam_x * PARALLASSE_TRIBUNA
	var primo := int(floor((cx - LARGHEZZA_TRIBUNA) / MODULO_TRIBUNA))
	var ultimo := int(ceil((cx + larghezza) / MODULO_TRIBUNA))
	var alto := ys - 20.0 - FILE * ALTEZZA_FILA
	for m in range(primo, ultimo + 1):
		var x0 := m * MODULO_TRIBUNA - cx
		_modulo_tribuna(m, x0, alto, ys)


func _modulo_tribuna(m: int, x0: float, alto: float, ys: float) -> void:
	var w := LARGHEZZA_TRIBUNA
	# struttura e tetto
	draw_rect(Rect2(x0, alto, w, ys - alto + 4.0), Color(0.70, 0.68, 0.64))
	draw_colored_polygon(PackedVector2Array([Vector2(x0 - 10, alto - 8), Vector2(x0 + w + 10, alto - 8),
		Vector2(x0 + w, alto - 26), Vector2(x0, alto - 26)]), TETTO)
	draw_rect(Rect2(x0 - 10, alto - 8, w + 20, 4), TETTO.darkened(0.3))
	for p in [x0 + 4.0, x0 + w - 8.0]:
		draw_rect(Rect2(p, alto - 6, 4, ys - alto + 6), Color(0.55, 0.53, 0.50))
	# file di gradoni col pubblico
	for f in FILE:
		var y := alto + 2.0 + f * ALTEZZA_FILA
		draw_rect(Rect2(x0 + 8, y + ALTEZZA_FILA - 7, w - 16, 7), GRADONI[f % 2])
		var n := int((w - 24.0) / POSTO)
		for s in n:
			var h := absi(hash(Vector3i(m, f, s)))
			if h % 6 == 0:
				continue   # posto vuoto
			var px := x0 + 14.0 + s * POSTO + float(h % 3)
			var salto := 0.0
			if h % 11 == 0:
				salto = maxf(0.0, sin(_t * 6.0 + float(h % 7))) * 2.5   # qualcuno si agita
			var maglia: Color = MAGLIE[h % MAGLIE.size()]
			draw_rect(Rect2(px - 4.5, y + 8.0 - salto, 9.0, 9.0), maglia)
			draw_circle(Vector2(px, y + 5.0 - salto), 3.8, PELLE[(h / 7) % PELLE.size()])
	# bandierine sul tetto
	for k in 3:
		var fx := x0 + 40.0 + k * 85.0
		draw_line(Vector2(fx, alto - 26), Vector2(fx, alto - 46), Color(0.3, 0.3, 0.3), 1.5)
		var onda := sin(_t * 3.0 + k + m) * 2.0
		draw_colored_polygon(PackedVector2Array([Vector2(fx, alto - 46), Vector2(fx + 14, alto - 42 + onda),
			Vector2(fx, alto - 38)]), [Stile.ROSSO, Stile.ORO, Color(0.95, 0.95, 0.92)][(k + m) % 3])


func _steccato(ys: float) -> void:
	var cx := cam_x * PARALLASSE_STECCATO
	var off := fposmod(cx, CAMPATA)
	var i := int(floor(cx / CAMPATA))
	var x := -off
	while x < larghezza + CAMPATA:
		if absi(i) % 3 == 1:
			# pannello pubblicitario della manifestazione
			var r := Rect2(x + 4, ys - 2, CAMPATA - 8, 22)
			draw_rect(r, Stile.VERDE)
			draw_string(_font, r.position + Vector2(0, 16), "CRINIERA" if absi(i) % 2 == 0 else "CONCORSO",
				HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, Stile.CARTA)
		draw_rect(Rect2(x - 3, ys - 8, 6, 36), Color(0.97, 0.97, 0.95))
		x += CAMPATA
		i += 1
	draw_rect(Rect2(0, ys - 6, larghezza, 5), Color(0.97, 0.97, 0.95))
	draw_rect(Rect2(0, ys + 22, larghezza, 5), Color(0.97, 0.97, 0.95))
	draw_rect(Rect2(0, ys + 27, larghezza, 2), Color(0, 0, 0, 0.12))


func _sabbia(y0: float) -> void:
	draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(larghezza, y0), Vector2(larghezza, altezza), Vector2(0, altezza)]),
		PackedColorArray([SABBIA.lightened(0.04), SABBIA.lightened(0.04), SABBIA_SCURA, SABBIA_SCURA]))
	# pista battuta dove galoppa il cavallo
	draw_rect(Rect2(0, terra - 26.0, larghezza, 52.0), Color(PISTA, 0.55))
	# righe del rastrello (prospettiva: più fitte in fondo)
	var y := y0 + 10.0
	var passo := 9.0
	while y < altezza:
		draw_line(Vector2(0, y), Vector2(larghezza, y), Color(1, 1, 1, 0.07), 1.0)
		y += passo
		passo *= 1.08
	# impronte e sassolini che scorrono con il campo
	var tile := 260.0
	var primo := int(floor(cam_x / tile))
	for t in range(primo, primo + int(larghezza / tile) + 2):
		for k in 9:
			var h := absi(hash(Vector2i(t, k)))
			var px := t * tile + float(h % int(tile)) - cam_x
			var py := y0 + 20.0 + float((h / 300) % int(altezza - y0 - 30.0))
			draw_circle(Vector2(px, py), 1.5 + float(h % 3), Color(0.55, 0.45, 0.32, 0.25))


func _linea(x: float, testo: String) -> void:
	## Linea di partenza o d'arrivo tra due bandiere (rossa a destra del cavaliere = lato vicino).
	if x < -60.0 or x > larghezza + 60.0:
		return
	var vicino := Vector2(x - 26.0, terra + 38.0)
	var lontano := Vector2(x + 26.0, terra - 38.0)
	var n := 10
	for k in n:
		if k % 2 == 0:
			draw_line(vicino.lerp(lontano, float(k) / n), vicino.lerp(lontano, float(k + 1) / n), Color(1, 1, 1, 0.8), 3.0)
	for estremo in [[lontano, Color(0.97, 0.97, 0.95)], [vicino, Color(0.82, 0.12, 0.12)]]:
		var b: Vector2 = estremo[0]
		draw_line(b, b + Vector2(0, -62), Color(0.25, 0.22, 0.2), 2.5)
		draw_colored_polygon(PackedVector2Array([b + Vector2(0, -62), b + Vector2(22, -55), b + Vector2(0, -46)]), estremo[1])
	var r := Rect2(lontano + Vector2(-38, -96), Vector2(76, 22))
	draw_rect(r, Stile.VERDE)
	draw_string(_font, r.position + Vector2(0, 16), testo, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, Stile.CARTA)
