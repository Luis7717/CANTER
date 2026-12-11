class_name ScuderiaSporco
extends Node2D
## Macchie di sporco disegnate sopra la CavalloVista (figlio della vista: stesse coordinate locali).
## Le posizioni sono scelte con un generatore locale (grafica, non logica di gioco) dentro `vista.contiene()`.

const RAGGIO := 15.0
const DISTANZA_MIN := 30.0
const TENTATIVI := 400
const FANGO := Color(0.36, 0.26, 0.16, 0.78)
const FANGO_CHIARO := Color(0.50, 0.38, 0.24, 0.55)

var macchie: Array[Vector2] = []
var _forme: Array = []   ## per ogni macchia: Array di [offset, raggio] per un contorno irregolare


func prepara(vista: CavalloVista, quante: int, seme: int) -> void:
	macchie.clear()
	_forme.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seme
	var r := vista.rettangolo()
	var prove := 0
	while macchie.size() < quante and prove < TENTATIVI:
		prove += 1
		var p := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
		if not vista.contiene(p) or _troppo_vicina(p):
			continue
		macchie.append(p)
		var forma := []
		for i in 4:
			forma.append([Vector2(rng.randf_range(-8, 8), rng.randf_range(-5, 5)), rng.randf_range(5.0, 9.0)])
		_forme.append(forma)
	queue_redraw()


func _troppo_vicina(p: Vector2) -> bool:
	for q in macchie:
		if p.distance_to(q) < DISTANZA_MIN:
			return true
	return false


func togli_vicino(p: Vector2, raggio: float) -> int:
	## Toglie le macchie entro `raggio` da p (coordinate locali). Torna quante ne ha tolte.
	var tolte := 0
	for i in range(macchie.size() - 1, -1, -1):
		if macchie[i].distance_to(p) <= raggio:
			macchie.remove_at(i)
			_forme.remove_at(i)
			tolte += 1
	if tolte > 0:
		queue_redraw()
	return tolte


func _draw() -> void:
	for i in macchie.size():
		var c: Vector2 = macchie[i]
		draw_circle(c, RAGGIO * 0.7, FANGO)
		for f in _forme[i]:
			draw_circle(c + f[0], f[1], FANGO)
		draw_circle(c + Vector2(-3, -3), RAGGIO * 0.3, FANGO_CHIARO)
