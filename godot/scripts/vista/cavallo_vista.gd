class_name CavalloVista
extends Node2D
## Disegno del cavallo di profilo (guarda verso destra), con mantello, motivi, segni e andature.
## SEGNAPOSTO dell'ossatura: forme semplici. Il modulo Art lo rifà dentro, MANTENENDO questa API (vedi DESIGN.md).
##
## Misure a scala 1: cavallo lungo ~260 px, alto ~230 px al garrese+testa; origine = a terra, a metà tra gli zoccoli.
## Quindi il cavallo occupa circa Rect2(-130, -230, 260, 230).

signal salto_finito

var cavallo: Dictionary = {}
var oggi: int = 1
var andatura: String = "fermo"   ## "fermo", "passo", "trotto", "galoppo"
var guarda_sinistra := false     ## true = specchiato

var _m: Dictionary = {}
var _t := 0.0
var _salto_t := -1.0
var _salto_durata := 0.6


func imposta(c: Dictionary, giorno: int) -> void:
	cavallo = c
	oggi = giorno
	_m = Cavallo.mantello(c, giorno) if not c.is_empty() else {}
	queue_redraw()


func imposta_andatura(a: String) -> void:
	andatura = a


func salta(durata: float = 0.6) -> void:
	## Raccoglie le gambe per `durata` secondi (la posizione in aria la muove chi chiama), poi emette salto_finito.
	_salto_durata = maxf(durata, 0.1)
	_salto_t = 0.0


func in_salto() -> bool:
	return _salto_t >= 0.0


func rettangolo() -> Rect2:
	## Ingombro in coordinate locali (prima della scala del nodo).
	return Rect2(-130, -230, 260, 230)


func contiene(punto_locale: Vector2) -> bool:
	## true se il punto (coordinate locali) cade sul corpo, collo o testa (per spazzolare, accarezzare...).
	var p := punto_locale
	if guarda_sinistra:
		p.x = -p.x
	var corpo := (p - Vector2(-5, -120)) / Vector2(95, 45)
	if corpo.length() <= 1.0:
		return true
	return Rect2(55, -215, 60, 100).has_point(p)


func _process(delta: float) -> void:
	_t += delta
	if _salto_t >= 0.0:
		_salto_t += delta
		if _salto_t >= _salto_durata:
			_salto_t = -1.0
			salto_finito.emit()
	queue_redraw()


func _velocita_passo() -> float:
	return {"fermo": 0.0, "passo": 4.0, "trotto": 7.0, "galoppo": 10.0}.get(andatura, 0.0)


func _draw() -> void:
	if _m.is_empty():
		return
	var sx := -1.0 if guarda_sinistra else 1.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, 1.0))
	var corpo: Color = _m.corpo
	var crini: Color = _m.crini
	var gamba_bassa: Color = Color(0.08, 0.07, 0.07) if _m.punti_neri else corpo.darkened(0.1)
	var f := _t * _velocita_passo()
	var raccolta := 0.0
	if _salto_t >= 0.0:
		raccolta = sin(clampf(_salto_t / _salto_durata, 0.0, 1.0) * PI)
	var calze: Array = cavallo.get("segni", {}).get("calze", [0, 0, 0, 0])
	# gambe: anteriori a x≈50, posteriori a x≈-60
	var gambe := [Vector2(-70, -95), Vector2(-50, -95), Vector2(40, -95), Vector2(60, -95)]
	for i in 4:
		var ang := sin(f + i * PI * 0.5) * 0.35
		if raccolta > 0.0:
			ang = (0.9 if i >= 2 else -0.7) * raccolta
		var top: Vector2 = gambe[i]
		var piede: Vector2 = top + Vector2(0, 95).rotated(ang)
		var meta: Vector2 = top.lerp(piede, 0.55)
		draw_line(top, meta, corpo, 13.0)
		draw_line(meta, piede, Color(0.95, 0.94, 0.90) if int(calze[i]) > 0 else gamba_bassa, 11.0)
		draw_circle(piede, 7.0, Color(0.15, 0.12, 0.10))
	# coda
	draw_line(Vector2(-95, -140), Vector2(-120, -70 + sin(_t * 2.0) * 6.0), crini, 14.0)
	# corpo (ellisse)
	draw_set_transform(Vector2(-5 * sx, -120), 0.0, Vector2(sx, 0.47))
	draw_circle(Vector2.ZERO, 95.0, corpo)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, 1.0))
	if _m.tobiano:
		draw_circle(Vector2(-20, -115), 30.0, Color(0.96, 0.95, 0.92))
	if _m.leopard != "":
		for i in 9:
			draw_circle(Vector2(-80 + i * 17, -128 + (i % 3) * 12), 5.0, Color(0.15, 0.12, 0.1))
	# collo e testa
	draw_colored_polygon(PackedVector2Array([Vector2(50, -150), Vector2(80, -215), Vector2(105, -205), Vector2(85, -120)]), corpo)
	draw_colored_polygon(PackedVector2Array([Vector2(80, -215), Vector2(125, -175), Vector2(115, -160), Vector2(80, -185)]), corpo)
	draw_line(Vector2(55, -150), Vector2(82, -218), crini, 9.0)
	draw_circle(Vector2(97, -200), 3.0, Color(0.05, 0.05, 0.05))
	if String(cavallo.get("segni", {}).get("testa", "")) != "":
		draw_line(Vector2(95, -207), Vector2(120, -172), Color(0.96, 0.95, 0.92), 5.0)
