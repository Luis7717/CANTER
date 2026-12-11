class_name DisegniPasseggiata
extends RefCounted
## Le cose lungo il sentiero: oggetti da toccare, tronchi, rami bassi, il cartello del bivio.
## `ci` è il CanvasItem su cui disegnare (dentro il suo _draw o il segnale draw).

const ALONE := Color(1.0, 0.98, 0.86, 0.30)


static func oggetto(ci: CanvasItem, tipo: String, c: Vector2, t: float) -> void:
	## Oggetto da raccogliere, con un alone che pulsa (si capisce che si può toccare).
	var pulsa := 1.0 + 0.08 * sin(t * 4.0 + c.x * 0.05)
	ci.draw_circle(c, 26.0 * pulsa, ALONE)
	ci.draw_arc(c, 26.0 * pulsa, 0.0, TAU, 32, Color(1, 1, 1, 0.55), 1.5, true)
	match tipo:
		"mela": mela(ci, c)
		"carota": carota(ci, c)
		"ferro": ferro(ci, c)
		_: fiore(ci, c, t)


static func mela(ci: CanvasItem, c: Vector2) -> void:
	ci.draw_circle(c + Vector2(-4, 1), 10.0, Color(0.72, 0.12, 0.10))
	ci.draw_circle(c + Vector2(4, 1), 10.0, Color(0.78, 0.16, 0.12))
	ci.draw_circle(c + Vector2(-4, -3), 3.5, Color(1, 1, 1, 0.35))
	ci.draw_line(c + Vector2(0, -7), c + Vector2(2, -15), Color(0.32, 0.22, 0.12), 2.0)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(2, -13), c + Vector2(11, -17), c + Vector2(6, -10)]), Color(0.30, 0.55, 0.20))


static func carota(ci: CanvasItem, c: Vector2) -> void:
	var a := c + Vector2(-12, -8)
	var b := c + Vector2(13, 10)
	var n := (b - a).normalized().orthogonal()
	ci.draw_colored_polygon(PackedVector2Array([a + n * 6.0, b, a - n * 6.0]), Color(0.93, 0.48, 0.12))
	for j in 3:
		var q := a.lerp(b, 0.25 + j * 0.2)
		ci.draw_line(q + n * 3.0, q - n * 1.0, Color(0.75, 0.35, 0.08), 1.0)
	for j in 3:
		ci.draw_line(a, a + Vector2(-6 + j * 4.0, -10), Color(0.28, 0.55, 0.20), 2.5)


static func ferro(ci: CanvasItem, c: Vector2) -> void:
	var col := Color(0.55, 0.56, 0.58)
	ci.draw_arc(c + Vector2(0, 2), 11.0, PI * 0.95, TAU + PI * 0.05, 18, col, 6.0)
	ci.draw_arc(c + Vector2(0, 2), 11.0, PI * 1.1, PI * 1.5, 8, Color(0.85, 0.86, 0.88), 2.0)
	for j in 3:
		var a := PI * 1.15 + j * 0.35
		ci.draw_circle(c + Vector2(0, 2) + Vector2(cos(a), sin(a)) * 11.0, 1.3, Color(0.25, 0.25, 0.27))
		var b := TAU - PI * 0.15 - j * 0.35
		ci.draw_circle(c + Vector2(0, 2) + Vector2(cos(b), sin(b)) * 11.0, 1.3, Color(0.25, 0.25, 0.27))


static func fiore(ci: CanvasItem, c: Vector2, t: float) -> void:
	ci.draw_line(c + Vector2(0, 4), c + Vector2(1, 18), Color(0.28, 0.50, 0.20), 2.0)
	var rot := sin(t * 1.5) * 0.15
	for j in 5:
		var a := TAU * j / 5.0 + rot
		ci.draw_circle(c + Vector2(cos(a), sin(a)) * 7.0, 5.5, Color(0.96, 0.88, 0.94))
	ci.draw_circle(c, 4.0, Color(0.96, 0.76, 0.20))


static func tronco(ci: CanvasItem, base: Vector2, attivo: bool, t: float) -> void:
	## Tronco a terra di traverso al sentiero (base = centro, a terra). attivo = si può saltare ora.
	var r := 13.0
	var lung := 58.0
	var cor := Color(0.36, 0.25, 0.16)
	ci.draw_set_transform(base + Vector2(0, 6), 0.0, Vector2(1.0, 0.3))
	ci.draw_circle(Vector2.ZERO, lung * 0.6, Color(0, 0, 0, 0.25))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	ci.draw_rect(Rect2(base.x - lung * 0.5, base.y - r * 2.0, lung, r * 2.0), cor)
	ci.draw_line(Vector2(base.x - lung * 0.5, base.y - r * 1.5), Vector2(base.x + lung * 0.5 - 6, base.y - r * 1.5), cor.lightened(0.15), 2.0)
	ci.draw_line(Vector2(base.x - lung * 0.4, base.y - r * 0.7), Vector2(base.x + lung * 0.3, base.y - r * 0.7), cor.darkened(0.25), 2.0)
	ci.draw_circle(Vector2(base.x + lung * 0.5, base.y - r), r, Color(0.66, 0.52, 0.34))
	ci.draw_arc(Vector2(base.x + lung * 0.5, base.y - r), r * 0.6, 0.0, TAU, 20, Color(0.50, 0.38, 0.24), 1.5)
	ci.draw_arc(Vector2(base.x + lung * 0.5, base.y - r), r, 0.0, TAU, 24, cor.darkened(0.2), 2.0)
	if attivo:
		var a := 0.55 + 0.45 * sin(t * 10.0)
		ci.draw_arc(base + Vector2(0, -r), lung * 0.62, PI, TAU, 24, Color(1.0, 0.92, 0.55, a), 3.0, true)


static func ramo(ci: CanvasItem, punta: Vector2, altezza_schermo: float) -> void:
	## Ramo basso che scende dall'alto fino a `punta` (all'altezza della testa del cavallo).
	var cor := Color(0.24, 0.18, 0.12)
	var su := Vector2(punta.x + 70.0, -10.0)
	ci.draw_line(su, su + Vector2(0, altezza_schermo * 0.2), cor, 18.0)
	var gomito := Vector2(punta.x + 40.0, punta.y - 50.0)
	ci.draw_polyline(PackedVector2Array([su + Vector2(0, 40), gomito, punta]), cor, 8.0)
	ci.draw_line(gomito, gomito + Vector2(-50, 10), cor, 4.0)
	var foglie := [Color(0.20, 0.38, 0.16), Color(0.28, 0.46, 0.18)]
	for j in 9:
		var q := gomito.lerp(punta, j / 8.0) + Vector2(sin(j * 2.1) * 10.0, 6.0 + cos(j * 1.7) * 6.0)
		ci.draw_circle(q, 10.0 + (j % 3) * 2.0, foglie[j % 2])
	for j in 4:
		ci.draw_circle(gomito + Vector2(-14.0 - j * 11.0, 10.0 + (j % 2) * 7.0), 9.0, foglie[(j + 1) % 2])


static func cartello(ci: CanvasItem, base: Vector2, sinistra: String, destra: String, font: Font) -> void:
	## Palo con due frecce di legno (bivio).
	var legno := Color(0.50, 0.36, 0.22)
	ci.draw_rect(Rect2(base.x - 4, base.y - 120, 8, 120), legno.darkened(0.25))
	_freccia(ci, Vector2(base.x, base.y - 108), -1.0, legno, sinistra, font)
	_freccia(ci, Vector2(base.x, base.y - 80), 1.0, legno.lightened(0.08), destra, font)


static func _freccia(ci: CanvasItem, attacco: Vector2, verso: float, col: Color, testo: String, font: Font) -> void:
	var w := 96.0
	var hh := 22.0
	var x0 := attacco.x
	var x1 := attacco.x + verso * w
	ci.draw_colored_polygon(PackedVector2Array([Vector2(x0, attacco.y - hh * 0.5), Vector2(x1 - verso * 12.0, attacco.y - hh * 0.5),
		Vector2(x1, attacco.y), Vector2(x1 - verso * 12.0, attacco.y + hh * 0.5), Vector2(x0, attacco.y + hh * 0.5)]), col)
	if font:
		var x_testo := minf(x0, x1 - verso * 12.0) + 6.0
		ci.draw_string(font, Vector2(x_testo, attacco.y + 5.0), testo, HORIZONTAL_ALIGNMENT_LEFT, w - 16.0, 12,
			Color(0.98, 0.94, 0.84))
