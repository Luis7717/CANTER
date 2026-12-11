extends Control
## Piccola icona disegnata a tratto (cuoio e oro) per le voci dell'hub e per chi la vuole usare.
## tipo: "scuderia", "salto", "allevamento", "passeggiate", "collezione", "mercato", "ferro". Si carica con preload.

const TRATTO := Color(0.38, 0.23, 0.12)
const ORO := Color(0.80, 0.63, 0.25)
const VERDE := Color(0.20, 0.36, 0.27)
const FONDO := Color(0.93, 0.88, 0.78)

var tipo := "ferro"


static func crea(t: String, lato: float = 44.0) -> Control:
	var i: Control = load("res://scripts/vista/icone.gd").new()
	i.tipo = t
	i.custom_minimum_size = Vector2(lato, lato)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


func _draw() -> void:
	var l := minf(size.x, size.y)
	var c := size * 0.5
	draw_circle(c, l * 0.5, FONDO)
	draw_arc(c, l * 0.5 - 1.0, 0.0, TAU, 40, Color(ORO, 0.8), 1.5, true)
	var k := l / 44.0
	draw_set_transform(c, 0.0, Vector2(k, k))
	match tipo:
		"scuderia":
			_scuderia()
		"salto":
			_salto()
		"allevamento":
			_allevamento()
		"passeggiate":
			_passeggiate()
		"collezione":
			_collezione()
		"mercato":
			_mercato()
		_:
			_ferro()
	draw_set_transform(Vector2.ZERO)


func _linea(pts: Array, col: Color = TRATTO, w: float = 2.0) -> void:
	draw_polyline(PackedVector2Array(pts), col, w, true)


func _scuderia() -> void:
	## Fienile con tetto a capanna e porta a croce.
	_linea([Vector2(-12, 11), Vector2(-12, -3), Vector2(0, -12), Vector2(12, -3), Vector2(12, 11), Vector2(-12, 11)])
	_linea([Vector2(-6, 11), Vector2(-6, 1), Vector2(6, 1), Vector2(6, 11)])
	_linea([Vector2(-6, 1), Vector2(6, 11)], TRATTO, 1.4)
	_linea([Vector2(6, 1), Vector2(-6, 11)], TRATTO, 1.4)
	draw_circle(Vector2(0, -5), 2.0, ORO)


func _salto() -> void:
	## Verticale: due ritti e barriere a strisce.
	_linea([Vector2(-13, 12), Vector2(-13, -10)])
	_linea([Vector2(13, 12), Vector2(13, -10)])
	for y in [-6.0, 1.0, 8.0]:
		draw_line(Vector2(-13, y), Vector2(13, y), Color(0.96, 0.95, 0.92), 3.2)
		for x in [-8.0, 0.0, 8.0]:
			draw_line(Vector2(x - 2.5, y), Vector2(x + 2.5, y), Color(0.70, 0.22, 0.18), 3.2)
	draw_circle(Vector2(-13, -11), 1.8, ORO)
	draw_circle(Vector2(13, -11), 1.8, ORO)


func _allevamento() -> void:
	## Doppia elica: la genetica del mantello.
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for i in 21:
		var y := -12.0 + i * 1.2
		a.append(Vector2(sin(y * 0.33) * 8.0, y))
		b.append(Vector2(-sin(y * 0.33) * 8.0, y))
	for i in range(1, 20, 3):
		draw_line(a[i], b[i], Color(ORO, 0.9), 1.4, true)
	draw_polyline(a, TRATTO, 2.0, true)
	draw_polyline(b, VERDE, 2.0, true)


func _passeggiate() -> void:
	## Sentiero tra due alberi.
	draw_colored_polygon(PackedVector2Array([Vector2(-11, 2), Vector2(-6, -12), Vector2(-1, 2)]), VERDE)
	draw_colored_polygon(PackedVector2Array([Vector2(3, -1), Vector2(8, -13), Vector2(13, -1)]), VERDE.lightened(0.15))
	_linea([Vector2(-6, 2), Vector2(-6, 5)], TRATTO, 1.6)
	_linea([Vector2(8, -1), Vector2(8, 2)], TRATTO, 1.6)
	_linea([Vector2(-3, 13), Vector2(1, 8), Vector2(-1, 5), Vector2(3, 3)], ORO, 2.4)


func _collezione() -> void:
	## Coccarda con nastri.
	draw_colored_polygon(PackedVector2Array([Vector2(-5, 2), Vector2(-9, 14), Vector2(-4, 11), Vector2(-1, 14), Vector2(0, 3)]),
		Color(0.70, 0.22, 0.18))
	draw_colored_polygon(PackedVector2Array([Vector2(5, 2), Vector2(9, 14), Vector2(4, 11), Vector2(1, 14), Vector2(0, 3)]),
		Color(0.55, 0.16, 0.13))
	for i in 12:
		var a := TAU * i / 12.0
		draw_circle(Vector2(cos(a), sin(a)) * 8.0 + Vector2(0, -3), 3.0, ORO)
	draw_circle(Vector2(0, -3), 7.5, ORO.lightened(0.2))
	draw_circle(Vector2(0, -3), 4.5, VERDE)


func _mercato() -> void:
	## Pila di monete e una moneta di taglio.
	var k := minf(size.x, size.y) / 44.0
	for i in 3:
		draw_set_transform(size * 0.5 + Vector2(-4, 8.0 - i * 5.0) * k, 0.0, Vector2(k, k * 0.45))
		draw_circle(Vector2(0, 5), 9.0, ORO.darkened(0.25))
		draw_circle(Vector2.ZERO, 9.0, ORO)
		draw_arc(Vector2.ZERO, 6.0, 0.0, TAU, 20, ORO.darkened(0.2), 1.2, true)
	draw_set_transform(size * 0.5, 0.0, Vector2(k, k))
	draw_circle(Vector2(8, 4), 6.5, ORO.darkened(0.15))
	draw_circle(Vector2(8, 4), 5.0, ORO.lightened(0.15))
	_linea([Vector2(8, 1), Vector2(8, 7)], TRATTO, 1.4)


func _ferro() -> void:
	## Ferro di cavallo, aperto in basso, con i fori dei chiodi.
	draw_arc(Vector2(0, 0), 10.0, PI * 0.72, PI * 2.28, 28, ORO, 5.0, true)
	draw_arc(Vector2(0, 0), 12.4, PI * 0.72, PI * 2.28, 28, ORO.darkened(0.3), 0.8, true)
	for i in 6:
		var a := PI * (0.85 + 0.26 * i) + (0.12 if i >= 3 else 0.0)
		draw_circle(Vector2(cos(a), sin(a)) * 10.0, 0.8, ORO.darkened(0.45))
