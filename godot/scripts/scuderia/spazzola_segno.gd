class_name ScuderiaSpazzola
extends Node2D
## Il segno della spazzola che segue il dito (dorso di legno e setole), con una leggera oscillazione.

const LEGNO := Color(0.55, 0.35, 0.20)
const LEGNO_SCURO := Color(0.40, 0.24, 0.13)
const SETOLE := Color(0.25, 0.20, 0.16)

var _t := 0.0


func _process(delta: float) -> void:
	if visible:
		_t += delta
		rotation = sin(_t * 18.0) * 0.12
		queue_redraw()


func _draw() -> void:
	# setole sotto, dorso sopra
	for i in 9:
		var x := -20.0 + i * 5.0
		draw_line(Vector2(x, 4), Vector2(x, 14), SETOLE, 2.0)
	draw_rect(Rect2(-24, -10, 48, 15), LEGNO_SCURO)
	draw_rect(Rect2(-22, -12, 44, 13), LEGNO)
	draw_circle(Vector2(-22, -5.5), 6.5, LEGNO)
	draw_circle(Vector2(22, -5.5), 6.5, LEGNO)
	draw_line(Vector2(-14, -9), Vector2(14, -9), LEGNO.lightened(0.25), 2.0)
