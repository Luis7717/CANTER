class_name HudPasseggiata
extends Control
## Il HUD della passeggiata in prima persona, sopra il 3D: in alto "‹", sentiero e cavallo, raccolti e avanzamento;
## sotto il pannello un messaggio; in basso le azioni del momento (bivio, foto) e le andature. Disegna anche le
## scritte fluttuanti, gli anelli sugli oggetti a portata di dito e il segnale "accarezza il collo".
## Non prende i tocchi (tranne i suoi tasti): li gestisce la passeggiata.

signal indietro
signal andatura_scelta(nome: String)

const DURATA_SCRITTE := 1.5
const DIM_SCRITTE := 22
const ORO_TENUE := Color(1.0, 0.86, 0.45)

## Posizioni (pixel) degli oggetti raccoglibili adesso: un anello pulsante attorno.
var evidenzia: Array = []
## Segnale della carezza: {} oppure {rimasto 0..1, zona: Rect2}.
var segnale: Dictionary = {}
## Traccia del dito sul collo (pixel), svanisce da sola.
var traccia: Array = []

var _titolo: Label
var _conti: Label
var _barra: ProgressBar
var _msg: Label
var _azioni: HBoxContainer
var _riga_andature: HBoxContainer
var _azioni_chiave := ""
var _sopra: Control
var _galleggianti: Array = []
var _tempo := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func costruisci(titolo: String) -> void:
	_sopra = Control.new()
	_sopra.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sopra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sopra.draw.connect(_disegna)
	add_child(_sopra)
	_alto(titolo)
	_basso()


func _alto(titolo: String) -> void:
	var alto := Stile.pannello()
	alto.set_anchors_preset(Control.PRESET_TOP_WIDE)
	alto.offset_left = 10
	alto.offset_right = -10
	alto.offset_top = 40
	alto.modulate = Color(1, 1, 1, 0.93)
	add_child(alto)
	var va := VBoxContainer.new()
	va.add_theme_constant_override("separation", 6)
	alto.add_child(va)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 10)
	va.add_child(riga)
	var t_indietro := Stile.tasto("‹", false)
	t_indietro.custom_minimum_size = Vector2(52, 52)
	t_indietro.pressed.connect(func(): indietro.emit())
	riga.add_child(t_indietro)
	var testi := VBoxContainer.new()
	testi.add_theme_constant_override("separation", 0)
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(testi)
	_titolo = Stile.etichetta(titolo, Stile.DIM_TESTO)
	testi.add_child(_titolo)
	_conti = Stile.etichetta("", Stile.DIM_PICCOLO, Stile.CUOIO)
	testi.add_child(_conti)
	_barra = Stile.barra(0.0)
	va.add_child(_barra)
	# il messaggio, sotto il pannello: una striscia chiara e leggibile sul cielo
	var striscia := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(Stile.CARTA_CHIARA, 0.82)
	box.set_corner_radius_all(Stile.RAGGIO)
	box.set_content_margin_all(8)
	striscia.add_theme_stylebox_override("panel", box)
	striscia.set_anchors_preset(Control.PRESET_TOP_WIDE)
	striscia.offset_left = 24
	striscia.offset_right = -24
	striscia.offset_top = 150
	striscia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(striscia)
	_msg = Stile.etichetta("", Stile.DIM_PICCOLO + 1)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	striscia.add_child(_msg)


func _basso() -> void:
	var basso := VBoxContainer.new()
	basso.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	basso.offset_left = 10
	basso.offset_right = -10
	basso.offset_bottom = -22
	basso.grow_vertical = Control.GROW_DIRECTION_BEGIN
	basso.add_theme_constant_override("separation", 8)
	basso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(basso)
	_azioni = HBoxContainer.new()
	_azioni.add_theme_constant_override("separation", 8)
	_azioni.mouse_filter = Control.MOUSE_FILTER_IGNORE
	basso.add_child(_azioni)
	var pan := Stile.pannello()
	pan.modulate = Color(1, 1, 1, 0.94)
	basso.add_child(pan)
	_riga_andature = HBoxContainer.new()
	_riga_andature.add_theme_constant_override("separation", 8)
	pan.add_child(_riga_andature)


# ---------------------------------------------------------------- aggiornamenti

func conti(raccolti: Dictionary) -> void:
	_conti.text = "Mele %d · Carote %d · Fiori %d · Ferri %d" % [raccolti.mela, raccolti.carota, raccolti.fiore, raccolti.ferro]


func progresso(v: float) -> void:
	_barra.value = v


func messaggio(t: String) -> void:
	_msg.text = t


func testo_messaggio() -> String:
	return _msg.text


func imposta_andatura(a: String) -> void:
	for figlio in _riga_andature.get_children():
		figlio.queue_free()
	for nome in Sentieri.ANDATURE:
		var t := Stile.tasto(Sentieri.NOMI_ANDATURE[nome], nome == a)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.custom_minimum_size = Vector2(0, 56)
		var n: String = nome
		t.pressed.connect(func(): andatura_scelta.emit(n))
		_riga_andature.add_child(t)


func mostra_azioni(chiave: String, tasti: Array) -> void:
	## tasti: [[testo, Callable], ...]. Ricostruisce solo se cambia la chiave.
	if chiave == _azioni_chiave:
		return
	_azioni_chiave = chiave
	for figlio in _azioni.get_children():
		figlio.queue_free()
	for d in tasti:
		var t := Stile.tasto(String(d[0]), true)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.clip_text = true
		t.add_theme_font_size_override("font_size", Stile.DIM_PICCOLO + 1)
		var f: Callable = d[1]
		t.pressed.connect(func(): f.call())
		_azioni.add_child(t)


func galleggia(testo: String, col: Color, pos: Vector2) -> void:
	_galleggianti.append({"testo": testo, "col": col, "pos": pos, "t": 0.0})


func _process(delta: float) -> void:
	_tempo += delta
	for g in _galleggianti:
		g.t = float(g.t) + delta
	_galleggianti = _galleggianti.filter(func(g): return float(g.t) < DURATA_SCRITTE)
	for p in traccia:
		p.t = float(p.t) + delta
	traccia = traccia.filter(func(p): return float(p.t) < 0.6)
	_sopra.queue_redraw()


# ---------------------------------------------------------------- disegno

func _disegna() -> void:
	var font := ThemeDB.fallback_font
	for p: Vector2 in evidenzia:
		var r := 30.0 + 4.0 * sin(_tempo * 6.0)
		_sopra.draw_arc(p, r, 0.0, TAU, 32, Color(ORO_TENUE, 0.85), 3.0, true)
		_sopra.draw_arc(p, r + 6.0, 0.0, TAU, 32, Color(ORO_TENUE, 0.3), 2.0, true)
	if not segnale.is_empty():
		_disegna_segnale(font)
	for i in range(1, traccia.size()):
		var a: Dictionary = traccia[i - 1]
		var b: Dictionary = traccia[i]
		var alfa := clampf(1.0 - float(b.t) / 0.6, 0.0, 1.0)
		_sopra.draw_line(a.p, b.p, Color(1.0, 0.95, 0.8, alfa * 0.8), 10.0 * alfa + 2.0, true)
	for g in _galleggianti:
		var a := clampf((DURATA_SCRITTE - float(g.t)) / 0.5, 0.0, 1.0)
		var p: Vector2 = g.pos + Vector2(0, -36.0 * float(g.t))
		var w := font.get_string_size(String(g.testo), HORIZONTAL_ALIGNMENT_LEFT, -1, DIM_SCRITTE).x
		_sopra.draw_string_outline(font, p - Vector2(w * 0.5, 0), String(g.testo), HORIZONTAL_ALIGNMENT_LEFT, -1,
			DIM_SCRITTE, 9, Color(0.16, 0.11, 0.07, a * 0.9))
		_sopra.draw_string(font, p - Vector2(w * 0.5, 0), String(g.testo), HORIZONTAL_ALIGNMENT_LEFT, -1, DIM_SCRITTE,
			Color(g.col, a))


func _disegna_segnale(font: Font) -> void:
	## Sul collo: un ovale dorato che pulsa, l'anello del tempo che resta, frecce su e giù e la scritta.
	var z: Rect2 = segnale.zona
	var c := z.get_center()
	var puls := 0.5 + 0.5 * sin(_tempo * 7.0)
	var raggio := Vector2(z.size.x * 0.32, z.size.y * 0.42)
	var punti := PackedVector2Array()
	for i in 41:
		var a := TAU * i / 40.0
		punti.append(c + Vector2(cos(a) * raggio.x, sin(a) * raggio.y))
	_sopra.draw_polyline(punti, Color(ORO_TENUE, 0.55 + 0.4 * puls), 4.0, true)
	var resto := float(segnale.rimasto)
	_sopra.draw_arc(c + Vector2(0, -raggio.y - 34.0), 20.0, -PI * 0.5, -PI * 0.5 + TAU * resto, 32, Color(1, 1, 1, 0.95), 5.0, true)
	_sopra.draw_circle(c + Vector2(0, -raggio.y - 34.0), 14.0, Color(Stile.ROSSO, 0.9))
	var esc := "!"
	var w := font.get_string_size(esc, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	_sopra.draw_string(font, c + Vector2(-w * 0.5, -raggio.y - 26.0), esc, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	var off := 10.0 * sin(_tempo * 5.0)
	for verso in [-1.0, 1.0]:
		var punta := c + Vector2(0, verso * (raggio.y * 0.55 + off))
		_sopra.draw_colored_polygon(PackedVector2Array([punta, punta + Vector2(-12, -verso * 14), punta + Vector2(12, -verso * 14)]),
			Color(ORO_TENUE, 0.9))
	var testo := "Accarezza il collo"
	var tw := font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var pos := c + Vector2(-tw * 0.5, 6.0)
	_sopra.draw_string_outline(font, pos, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 8, Color(0.16, 0.11, 0.07, 0.85))
	_sopra.draw_string(font, pos, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.95, 0.82))
