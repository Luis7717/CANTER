class_name CampioneMantello
extends Control
## Piccolo campione di colore di un mantello: corpo, crini in alto, punti neri in basso, segni dei motivi.

const DIMENSIONE := Vector2(40, 28)

var colore_id := "baio"
var motivi: Array = []


func _init(cid: String = "baio", mot: Array = []) -> void:
	colore_id = cid
	motivi = mot
	custom_minimum_size = DIMENSIONE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var info: Dictionary = Genetica.COLORI.get(colore_id, Genetica.COLORI.baio)
	var r := Rect2(Vector2.ZERO, size)
	var corpo := StyleBoxFlat.new()
	corpo.bg_color = info.corpo
	corpo.set_corner_radius_all(6)
	corpo.border_color = Color(0, 0, 0, 0.25)
	corpo.set_border_width_all(1)
	draw_style_box(corpo, r)
	# crini: striscia in alto; punti neri: striscia in basso
	draw_rect(Rect2(3, 2, size.x - 6, 5), info.crini)
	if info.punti_neri:
		draw_rect(Rect2(3, size.y - 6, size.x - 6, 4), Color(0.08, 0.07, 0.07))
	var bianco := Color(0.97, 0.96, 0.93)
	if "tobiano" in motivi:
		draw_circle(Vector2(size.x * 0.45, size.y * 0.55), 7.0, bianco)
	var macchia := Color(0.14, 0.11, 0.09)
	if "leopardato" in motivi or "fewspot" in motivi:
		draw_rect(Rect2(3, 8, size.x - 6, size.y - 15), bianco)
		var n := 6 if "leopardato" in motivi else 2
		for i in n:
			draw_circle(Vector2(7 + i * (size.x - 14) / maxf(1, n - 1), 12 + (i % 2) * 6), 2.2, macchia)
	elif "coperta" in motivi:
		draw_rect(Rect2(size.x * 0.5, 8, size.x * 0.5 - 3, size.y - 15), bianco)
		draw_circle(Vector2(size.x * 0.68, 13), 2.0, macchia)
		draw_circle(Vector2(size.x * 0.82, 18), 2.0, macchia)
