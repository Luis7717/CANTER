class_name ScuderiaRitratto
extends Control
## Un riquadro che tiene una CavalloVista centrata e in scala, qualunque sia la sua misura.
## La vista ha l'origine a terra tra gli zoccoli: la posiziono io a ogni ridimensionamento.

const MARGINE_BASSO := 6.0

var vista: CavalloVista
## Scala massima (la vista si rimpicciolisce se il riquadro è piccolo).
var scala_max := 1.0


func _init(c: Dictionary = {}, oggi: int = 1, minimo: Vector2 = Vector2(110, 100)) -> void:
	custom_minimum_size = minimo
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	vista = CavalloVista.new()
	add_child(vista)
	if not c.is_empty():
		vista.imposta(c, oggi)
	resized.connect(_sistema)


func _sistema() -> void:
	var r := vista.rettangolo()
	var sc := minf(scala_max, minf((size.x - 8.0) / r.size.x, (size.y - MARGINE_BASSO - 4.0) / r.size.y))
	sc = maxf(sc, 0.1)
	vista.scale = Vector2(sc, sc)
	# centra in orizzontale l'ingombro (non l'origine) e appoggia gli zoccoli in basso
	var centro_x := (r.position.x + r.size.x * 0.5) * sc
	vista.position = Vector2(size.x * 0.5 - centro_x, size.y - MARGINE_BASSO)
