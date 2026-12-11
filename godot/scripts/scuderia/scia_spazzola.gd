class_name ScuderiaScia
extends Node2D
## I segni della spazzola sopra la vista 3D: strisce chiare che seguono il dito e svaniscono, e qualche
## granello di fango che cade quando una macchia viene via.

const DURATA := 0.9
const LARGHEZZA := 9.0
const COLORE := Color(1.0, 0.95, 0.82, 0.55)
const FANGO := Color(0.36, 0.26, 0.16)

var _punti: Array = []      ## [posizione, età]
var _granelli: Array = []   ## [posizione, velocità, età]


func aggiungi(p: Vector2) -> void:
	if not _punti.is_empty() and (_punti[-1][0] as Vector2).distance_to(p) < 4.0:
		return
	_punti.append([p, 0.0])


func stacca(p: Vector2) -> void:
	## Una spruzzata di fango dove una macchia è venuta via (grafica: casualità libera).
	for k in 7:
		_granelli.append([p + Vector2(randf_range(-10, 10), randf_range(-6, 6)), Vector2(randf_range(-60, 60), randf_range(-140, -30)), 0.0])


func interrompi() -> void:
	## Il dito si è staccato: la prossima striscia non si unisce a questa.
	if not _punti.is_empty():
		_punti.append([_punti[-1][0], DURATA])


func _process(delta: float) -> void:
	for p in _punti:
		p[1] += delta
	while not _punti.is_empty() and float(_punti[0][1]) > DURATA:
		_punti.pop_front()
	for g in _granelli:
		g[1] += Vector2(0, 520) * delta
		g[0] += g[1] * delta
		g[2] += delta
	_granelli = _granelli.filter(func(g): return float(g[2]) < 0.7)
	queue_redraw()


func _draw() -> void:
	for i in range(1, _punti.size()):
		var a: Array = _punti[i - 1]
		var b: Array = _punti[i]
		if float(b[1]) >= DURATA or float(a[1]) >= DURATA:
			continue
		var vita := 1.0 - float(b[1]) / DURATA
		var c := COLORE
		c.a *= vita
		draw_line(a[0], b[0], c, LARGHEZZA * (0.6 + 0.4 * vita), true)
		draw_line(a[0] + Vector2(0, 5), b[0] + Vector2(0, 5), Color(c, c.a * 0.5), 3.0, true)
	for g in _granelli:
		draw_circle(g[0], 2.6, Color(FANGO, 1.0 - float(g[2]) / 0.7))
