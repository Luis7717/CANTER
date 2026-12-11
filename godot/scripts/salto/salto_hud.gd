class_name SaltoHud
extends Control
## Gli indicatori sopra la gara 3D (fatti con Stile): in alto "‹", categoria, tempo, ostacolo N/M, penalità; al
## centro i messaggi e la conta delle falcate "3 · 2 · 1"; in basso la livella della linea (quanto sei fuori e da che
## parte gira), i pallini degli ostacoli, il prossimo salto e un consiglio. Tocchi e trascinamenti passano sotto.

const ALTO := 108.0              ## altezza della barra in alto (i tocchi lì sopra non sono stacchi)
const BASSO := 132.0
const COLORE_ESITO := {"perfetto": Color(0.20, 0.55, 0.30), "buono": Color(0.55, 0.70, 0.35),
	"abbattuto": Color(0.75, 0.20, 0.15), "acqua": Color(0.20, 0.45, 0.80), "rifiuto": Color(0.90, 0.55, 0.15)}
const COLORE_LINEA := {"dritto": Color(0.20, 0.55, 0.30), "largo": Color(0.92, 0.62, 0.16), "fuori": Color(0.75, 0.20, 0.15)}
const SCARTO_PIENO := 2.4        ## metri a fondo scala sulla livella
const BORDO_TESTO := Color(0.15, 0.11, 0.08, 0.85)

var lbl_cat: Label
var lbl_tempo: Label
var lbl_pen: Label
var lbl_rif: Label
var lbl_numero: Label
var _messaggio: Label
var _sotto_msg: Label
var _conta: Label
var _puntini: Control
var _n_conta := 0
var _lbl_prossimo: Label
var _lbl_aiuto: Label
var _progresso: Control
var _livella: Control
var _tween_msg: Tween
var _tween_conta: Tween
var _dati: Dictionary = {}
var _veloce := 1.0


func costruisci(indietro: Callable, veloce: float) -> void:
	_veloce = veloce
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_barra_alta(indietro)
	_messaggi()
	_costruisci_conta()
	_basso()


func aggiorna(d: Dictionary) -> void:
	## d: {cat, tempo, tempo_max, pen, rifiuti, numero, numeri, prossimo, aiuto, esiti, i, fine, scarto, svolta, linea}
	_dati = d
	lbl_cat.text = String(d.cat)
	var t := float(d.tempo)
	lbl_tempo.text = "%s s  /  %d" % [("%.1f" % t).replace(".", ","), int(d.tempo_max)]
	lbl_tempo.add_theme_color_override("font_color", Stile.ROSSO if t > float(d.tempo_max) else Stile.INCHIOSTRO)
	var pen := int(d.pen)
	lbl_pen.text = "%d pen." % pen
	lbl_pen.add_theme_color_override("font_color", Stile.VERDE if pen == 0 else Stile.ROSSO)
	lbl_rif.text = "Rifiuti %d/2" % int(d.rifiuti) if int(d.rifiuti) > 0 else "Penalità"
	lbl_numero.text = "Ostacolo %d/%d" % [mini(int(d.numero), int(d.numeri)), int(d.numeri)] if not bool(d.fine) else "Giro concluso"
	_lbl_prossimo.text = String(d.prossimo)
	_lbl_aiuto.text = String(d.aiuto)
	_progresso.queue_redraw()
	_livella.queue_redraw()


func mostra(testo: String, colore: Color, sotto: String = "") -> void:
	_messaggio.text = testo
	_messaggio.add_theme_color_override("font_color", colore)
	_sotto_msg.text = sotto
	if _tween_msg:
		_tween_msg.kill()
	_messaggio.modulate.a = 1.0
	_sotto_msg.modulate.a = 1.0
	_messaggio.pivot_offset = Vector2(size.x * 0.5, 22)
	_messaggio.scale = Vector2(1.25, 1.25)
	_tween_msg = create_tween()
	_tween_msg.tween_property(_messaggio, "scale", Vector2.ONE, 0.18)
	_tween_msg.tween_interval(1.1 / _veloce)
	_tween_msg.tween_property(_messaggio, "modulate:a", 0.0, 0.4)
	_tween_msg.parallel().tween_property(_sotto_msg, "modulate:a", 0.0, 0.4)


func conta(n: int, battito: bool) -> void:
	## Mostra il numero della conta (0 = niente); `battito` = appena battuto: il numero pulsa.
	_conta.visible = n > 0
	_puntini.visible = n > 0
	if n <= 0:
		return
	_conta.text = str(n)
	_conta.add_theme_color_override("font_color", Stile.ORO_CHIARO if n == 1 else Stile.CARTA)
	if n != _n_conta:
		_n_conta = n
		_puntini.queue_redraw()
	if battito:
		if _tween_conta:
			_tween_conta.kill()
		_conta.pivot_offset = _conta.size * 0.5
		_conta.scale = Vector2(1.45, 1.45)
		_conta.modulate.a = 1.0
		_tween_conta = create_tween()
		_tween_conta.tween_property(_conta, "scale", Vector2.ONE, 0.22 / _veloce).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- costruzione

func _barra_alta(indietro: Callable) -> void:
	var barra := ColorRect.new()
	barra.color = Color(Stile.CARTA, 0.9)
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.set_anchors_preset(Control.PRESET_TOP_WIDE)
	barra.custom_minimum_size = Vector2(0, ALTO)
	add_child(barra)
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_TOP_WIDE)
	h.offset_left = 12
	h.offset_right = -14
	h.offset_top = 46
	h.add_theme_constant_override("separation", 12)
	add_child(h)
	var t := SaltoUI.tasto_indietro(indietro)
	t.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(t)
	var sx := VBoxContainer.new()
	sx.add_theme_constant_override("separation", -2)
	sx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sx)
	lbl_cat = Stile.etichetta("", Stile.DIM_PICCOLO, Stile.CUOIO)
	sx.add_child(lbl_cat)
	lbl_tempo = Stile.etichetta("", 22)
	sx.add_child(lbl_tempo)
	var dx := VBoxContainer.new()
	dx.add_theme_constant_override("separation", -2)
	dx.custom_minimum_size = Vector2(110, 0)
	h.add_child(dx)
	lbl_rif = Stile.etichetta("", Stile.DIM_PICCOLO, Stile.CUOIO)
	dx.add_child(lbl_rif)
	lbl_pen = Stile.etichetta("", 22, Stile.ROSSO)
	dx.add_child(lbl_pen)
	for l in [lbl_rif, lbl_pen]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for l in [lbl_cat, lbl_tempo, lbl_rif, lbl_pen]:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
	lbl_cat.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl_cat.clip_text = true
	# "Ostacolo N/M" in una targhetta sotto la barra
	var targa := PanelContainer.new()
	var box := SaltoUI.riquadro(Color(Stile.CARTA, 0.85), 10)
	box.set_content_margin_all(6)
	box.content_margin_left = 12
	box.content_margin_right = 12
	targa.add_theme_stylebox_override("panel", box)
	targa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	targa.set_anchors_preset(Control.PRESET_CENTER_TOP)
	targa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	targa.offset_top = ALTO + 6
	add_child(targa)
	lbl_numero = Stile.etichetta("", Stile.DIM_PICCOLO, Stile.INCHIOSTRO)
	lbl_numero.autowrap_mode = TextServer.AUTOWRAP_OFF
	targa.add_child(lbl_numero)


func _messaggi() -> void:
	_messaggio = _scritta(36, 0.30)
	_sotto_msg = _scritta(17, 0.30)
	_sotto_msg.offset_top += 50
	_sotto_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sotto_msg.offset_left = 24
	_sotto_msg.offset_right = -24


func _costruisci_conta() -> void:
	_conta = _scritta(96, 0.40)
	_conta.add_theme_font_override("font", Stile.serif())
	_conta.add_theme_constant_override("outline_size", 16)
	_conta.custom_minimum_size = Vector2(0, 110)
	_conta.visible = false
	_puntini = Control.new()
	_puntini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_puntini.anchor_right = 1.0
	_puntini.anchor_top = 0.40
	_puntini.anchor_bottom = 0.40
	_puntini.offset_top = 118
	_puntini.offset_bottom = 140
	_puntini.visible = false
	_puntini.draw.connect(_disegna_puntini)
	add_child(_puntini)


func _scritta(dim: int, quota: float) -> Label:
	var l := Stile.etichetta("", dim, Stile.CARTA)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 10 if dim > 20 else 6)
	l.add_theme_color_override("font_outline_color", BORDO_TESTO)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = quota
	l.anchor_bottom = quota
	add_child(l)
	return l


func _basso() -> void:
	_livella = Control.new()
	_livella.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_livella.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_livella.offset_top = -BASSO - 26 - 44
	_livella.offset_bottom = -BASSO - 26 - 8
	_livella.draw.connect(_disegna_livella)
	add_child(_livella)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", SaltoUI.riquadro(Color(Stile.CARTA, 0.86)))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	p.offset_left = 12
	p.offset_right = -12
	p.offset_bottom = -26
	p.offset_top = -26 - BASSO
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	_progresso = Control.new()
	_progresso.custom_minimum_size = Vector2(0, 26)
	_progresso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progresso.draw.connect(_disegna_progresso)
	v.add_child(_progresso)
	_lbl_prossimo = Stile.etichetta("", Stile.DIM_TESTO)
	v.add_child(_lbl_prossimo)
	_lbl_aiuto = Stile.etichetta("", Stile.DIM_PICCOLO, Stile.CUOIO)
	v.add_child(_lbl_aiuto)


# ---------------------------------------------------------------- disegno

func _disegna_progresso() -> void:
	var esiti: Array = _dati.get("esiti", [])
	var etichette: Array = _dati.get("etichette", [])
	var n := esiti.size()
	if n == 0:
		return
	var i := int(_dati.get("i", 0))
	var fine := bool(_dati.get("fine", false))
	var passo := _progresso.size.x / float(n)
	var font := ThemeDB.fallback_font
	for k in n:
		var c := Vector2(passo * (k + 0.5), 13.0)
		var e := String(esiti[k])
		var col: Color = COLORE_ESITO.get(e, Stile.CARTA_SCURA)
		var attuale := k == i and not fine
		_progresso.draw_circle(c, 10.0 if attuale else 8.0, col)
		if attuale:
			_progresso.draw_arc(c, 12.0, 0.0, TAU, 24, Stile.INCHIOSTRO, 1.5)
		if passo >= 22.0 and k < etichette.size():
			_progresso.draw_string(font, c + Vector2(-12, 4), String(etichette[k]), HORIZONTAL_ALIGNMENT_CENTER, 24, 9,
				Stile.CARTA if e != "" else Stile.INCHIOSTRO)


func _disegna_puntini() -> void:
	## Tre pallini della conta: pieni quelli già battuti, l'ultimo (l'"1", lo stacco) dorato.
	var c := Vector2(_puntini.size.x * 0.5, _puntini.size.y * 0.5)
	for k in 3:
		var numero := 3 - k
		var p := c + Vector2((k - 1) * 30.0, 0.0)
		var colore := Stile.ORO_CHIARO if numero == 1 else Stile.CARTA
		_puntini.draw_circle(p, 8.0, BORDO_TESTO)
		if numero >= _n_conta:
			_puntini.draw_circle(p, 6.0, colore)
		else:
			_puntini.draw_arc(p, 5.0, 0.0, TAU, 16, colore, 1.5)


func _disegna_livella() -> void:
	## Una livella orizzontale: il pallino è il cavallo rispetto alla linea; le frecce dicono dove gira la linea.
	if _dati.is_empty() or bool(_dati.get("fine", false)):
		return
	var w := minf(_livella.size.x - 120.0, 220.0)
	var c := Vector2(_livella.size.x * 0.5, _livella.size.y * 0.5)
	var r := Rect2(c.x - w * 0.5 - 14.0, c.y - 15.0, w + 28.0, 30.0)
	_livella.draw_rect(r, Color(Stile.CARTA, 0.78))
	var largo := w * 0.5 * SaltoLinea.LARGO / SCARTO_PIENO
	var fuori := w * 0.5 * SaltoLinea.FUORI / SCARTO_PIENO
	_livella.draw_rect(Rect2(c.x - fuori, c.y - 3.0, fuori * 2.0, 6.0), Color(COLORE_LINEA.largo, 0.45))
	_livella.draw_rect(Rect2(c.x - largo, c.y - 3.0, largo * 2.0, 6.0), Color(COLORE_LINEA.dritto, 0.55))
	_livella.draw_line(Vector2(c.x, c.y - 11.0), Vector2(c.x, c.y + 11.0), Stile.INCHIOSTRO, 2.0)
	var d := clampf(float(_dati.get("scarto", 0.0)) / SCARTO_PIENO, -1.0, 1.0)
	var col: Color = COLORE_LINEA.get(String(_dati.get("linea", "dritto")), Stile.VERDE)
	_livella.draw_circle(Vector2(c.x + d * w * 0.5, c.y), 9.0, col)
	_livella.draw_arc(Vector2(c.x + d * w * 0.5, c.y), 9.0, 0.0, TAU, 20, Stile.CARTA, 1.5)
	var svolta := float(_dati.get("svolta", 0.0))
	if absf(svolta) > 0.12:
		var verso := signf(svolta)
		var x := c.x + verso * (w * 0.5 + 34.0)
		var colore_freccia := Color(Stile.CARTA, 0.95)
		for k in 2:
			var px := x + verso * k * 11.0
			_livella.draw_colored_polygon(PackedVector2Array([Vector2(px - verso * 7.0, c.y - 11.0),
				Vector2(px + verso * 5.0, c.y), Vector2(px - verso * 7.0, c.y + 11.0)]), colore_freccia)
			_livella.draw_polyline(PackedVector2Array([Vector2(px - verso * 7.0, c.y - 11.0), Vector2(px + verso * 5.0, c.y),
				Vector2(px - verso * 7.0, c.y + 11.0)]), BORDO_TESTO, 1.5)
