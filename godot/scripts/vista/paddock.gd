extends Control
## Sfondo dipinto per l'hub: prato al tramonto, colline, filari d'alberi, steccato di legno, cornice dorata.
## Disegnato nel codice (si carica con preload). Il cavallo lo mette sopra chi lo usa.

const CIELO_ALTO := Color(0.96, 0.80, 0.60)
const CIELO_BASSO := Color(0.99, 0.93, 0.79)
const SOLE := Color(1.0, 0.95, 0.78)
const COLLINA_LONTANA := Color(0.64, 0.66, 0.52)
const COLLINA := Color(0.50, 0.58, 0.40)
const ALBERI := Color(0.29, 0.38, 0.27)
const PRATO_ALTO := Color(0.60, 0.66, 0.38)
const PRATO_BASSO := Color(0.40, 0.52, 0.28)
const LEGNO := Color(0.58, 0.42, 0.27)
const LEGNO_SCURO := Color(0.40, 0.27, 0.16)
const CORNICE := Color(0.80, 0.63, 0.25)

## Quota dell'orizzonte (frazione dell'altezza) e dello steccato.
const ORIZZONTE := 0.50
const STECCATO := 0.60


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 0.0 or h <= 0.0:
		return
	var oy := h * ORIZZONTE
	_rettangolo_sfumato(Rect2(0, 0, w, oy + 2), CIELO_ALTO, CIELO_BASSO)
	# sole basso con alone
	var sole := Vector2(w * 0.78, oy - h * 0.06)
	for i in 9:
		draw_circle(sole, h * (0.34 - i * 0.032), Color(SOLE, 0.07 + i * 0.012))
	draw_circle(sole, h * 0.07, Color(SOLE, 0.95))
	_colline(w, h, oy)
	_rettangolo_sfumato(Rect2(0, oy, w, h - oy), PRATO_ALTO, PRATO_BASSO)
	_colline_vicine(w, oy)
	_steccato(w, h)
	_ciuffi(w, h)
	# cornice dorata
	draw_rect(Rect2(1.5, 1.5, w - 3, h - 3), CORNICE, false, 3.0)
	draw_rect(Rect2(5, 5, w - 10, h - 10), Color(CORNICE, 0.45), false, 1.0)


func _rettangolo_sfumato(r: Rect2, alto: Color, basso: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([alto, alto, basso, basso]))


func _profilo(w: float, base: float, ampiezza: float, freq: float, fase: float, fondo: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := 24
	for i in n + 1:
		var x := w * i / n
		pts.append(Vector2(x, base - ampiezza * (0.6 + 0.4 * sin(x * freq + fase)) * (0.7 + 0.3 * sin(x * freq * 2.3))))
	pts.append(Vector2(w, fondo))
	pts.append(Vector2(0, fondo))
	return pts


func _colline(w: float, h: float, oy: float) -> void:
	draw_colored_polygon(_profilo(w, oy, h * 0.12, 0.011, 1.3, oy + 2), COLLINA_LONTANA.lerp(CIELO_BASSO, 0.35))
	# filari di alberi tondi e qualche pioppo
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var x := -10.0
	while x < w + 10.0:
		var r := rng.randf_range(5.0, 10.0)
		if rng.randf() < 0.22:
			draw_set_transform(Vector2(x, oy - r * 2.0), 0.0, Vector2(0.45, 1.0))
			draw_circle(Vector2.ZERO, r * 2.2, ALBERI.lerp(CIELO_BASSO, 0.25))
			draw_set_transform(Vector2.ZERO)
		else:
			draw_circle(Vector2(x, oy - r * 0.6), r, ALBERI.lerp(CIELO_BASSO, 0.15 + rng.randf() * 0.15))
		x += rng.randf_range(6.0, 16.0) if fmod(x, 140.0) < 70.0 else rng.randf_range(20.0, 40.0)
	draw_colored_polygon(_profilo(w, oy + 3, h * 0.05, 0.02, 0.2, oy + 6), COLLINA)


func _colline_vicine(w: float, oy: float) -> void:
	var striscia := PackedVector2Array([Vector2(0, oy + 4), Vector2(w, oy + 2), Vector2(w, oy + 10), Vector2(0, oy + 12)])
	draw_colored_polygon(striscia, Color(PRATO_ALTO.lightened(0.12), 0.6))


func _steccato(w: float, h: float) -> void:
	## Steccato da paddock: pali ogni tanto e due traverse, con un filo di luce sopra.
	var y := h * STECCATO
	var passo := 74.0
	var alto := h * 0.13
	for traversa: float in [0.18, 0.62]:
		var ty := y - alto + alto * traversa
		draw_rect(Rect2(0, ty, w, 5), LEGNO)
		draw_line(Vector2(0, ty), Vector2(w, ty), LEGNO.lightened(0.3), 1.0)
		draw_line(Vector2(0, ty + 5), Vector2(w, ty + 5), LEGNO_SCURO, 1.0)
	var x := 18.0
	while x < w:
		draw_rect(Rect2(x - 3.5, y - alto - 4, 7, alto + 6), LEGNO_SCURO)
		draw_rect(Rect2(x - 2.5, y - alto - 4, 4, alto + 6), LEGNO)
		draw_circle(Vector2(x, y - alto - 4), 3.5, LEGNO_SCURO)
		x += passo
	draw_line(Vector2(0, y + 2), Vector2(w, y + 2), Color(PRATO_BASSO.darkened(0.2), 0.5), 2.0)


func _ciuffi(w: float, h: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 26:
		var p := Vector2(rng.randf() * w, h * rng.randf_range(0.70, 0.99))
		var col := PRATO_BASSO.darkened(rng.randf_range(0.05, 0.25))
		for k in 3:
			var a := (k - 1) * 0.35 + rng.randf_range(-0.1, 0.1)
			draw_line(p, p + Vector2(sin(a), -cos(a)) * rng.randf_range(4.0, 8.0), col, 1.2, true)
	for i in 6:
		var p := Vector2(rng.randf() * w, h * rng.randf_range(0.75, 0.97))
		draw_circle(p, 1.6, Color(0.98, 0.96, 0.88))
		draw_circle(p, 0.7, Color(0.92, 0.78, 0.30))
