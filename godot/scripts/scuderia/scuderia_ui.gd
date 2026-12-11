class_name ScuderiaUi
extends RefCounted
## Piccoli costruttori di controlli comuni alle schermate di scuderia, cura e mercato (sopra Stile).

const LATO_INDIETRO := 52
const COLORI_BARRE := {"fame": Color(0.55, 0.45, 0.20), "sete": Color(0.25, 0.45, 0.62), "pulizia": Color(0.45, 0.52, 0.40),
	"energia": Color(0.72, 0.52, 0.18), "umore": Color(0.62, 0.35, 0.40)}
const SOTTO_SOGLIA := 30
const MARGINE_BARRA := 10


static func intestazione(titolo: String, dove_torna: String) -> HBoxContainer:
	## Riga in alto: tasto "‹" (torna a `dove_torna`) e titolo centrato.
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var t := Stile.tasto("‹", false)
	t.custom_minimum_size = Vector2(LATO_INDIETRO, LATO_INDIETRO)
	t.add_theme_font_size_override("font_size", 30)
	t.pressed.connect(func(): Gioco.apri(dove_torna))
	h.add_child(t)
	var l := Stile.titolo(titolo)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	h.add_child(l)
	# spazio simmetrico al tasto, così il titolo resta al centro
	var vuoto := Control.new()
	vuoto.custom_minimum_size = Vector2(LATO_INDIETRO, 0)
	h.add_child(vuoto)
	return h


static func fondo_carta(colore: Color = Stile.CARTA_SCURA, raggio: int = Stile.RAGGIO) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = colore
	b.set_corner_radius_all(raggio)
	b.set_content_margin_all(10)
	return b


static func barra_con_nome(nome: String, valore: float, colore: Color, dim: int = 12) -> VBoxContainer:
	## Nome piccolo sopra, barra sotto. Il nome diventa rosso se il valore è basso.
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Stile.etichetta(nome, dim, Stile.ROSSO if valore < SOTTO_SOGLIA else Stile.INCHIOSTRO)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	var b := Stile.barra(valore, colore)
	b.custom_minimum_size = Vector2(0, 8)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(b)
	return v


static func griglia_bisogni(c: Dictionary, colonne: int = 3, dim: int = 12) -> GridContainer:
	## I cinque bisogni e il legame in una griglia di barre.
	var g := GridContainer.new()
	g.columns = colonne
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 6)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b: Dictionary = c.get("bisogni", {})
	for k in Cavallo.BISOGNI:
		g.add_child(barra_con_nome(SchedaCavallo.NOMI_BARRE[k], float(b.get(k, 0)), COLORI_BARRE[k], dim))
	g.add_child(barra_con_nome("Legame", float(c.get("legame", 0)), Stile.ORO, dim))
	return g


static func badge(testo: String, colore: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := fondo_carta(colore, 8)
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Stile.etichetta(testo, 12, Stile.CARTA)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	p.add_child(l)
	return p


static func scritta_fluttuante(radice: Control, testo: String, pos: Vector2, colore: Color = Stile.VERDE, ritardo: float = 0.0) -> void:
	## Scritta che sale e svanisce ("+15 umore"). pos in coordinate di `radice`.
	var l := Stile.etichetta(testo, 20, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_outline_color", Stile.CARTA)
	l.add_theme_constant_override("outline_size", 6)
	l.position = pos
	l.modulate.a = 0.0
	radice.add_child(l)
	# resta dentro lo schermo
	l.reset_size()
	l.position.x = clampf(pos.x - l.size.x * 0.5, 8.0, radice.size.x - l.size.x - 8.0)
	var tw := l.create_tween()
	tw.tween_interval(ritardo)
	tw.tween_property(l, "modulate:a", 1.0, 0.12)
	tw.parallel().tween_property(l, "position:y", pos.y - 70.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.35)
	tw.tween_callback(l.queue_free)


static func rendi_trasparente(n: Node) -> void:
	## Tutti i Control dentro `n` lasciano passare il tocco (al tasto della carta o allo scorrimento).
	for f in n.get_children():
		if f is Control:
			(f as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		rendi_trasparente(f)


static func con_spazio_barra(contenuto: Control) -> MarginContainer:
	## Contenuto di uno ScrollContainer con un margine a destra, così la barra di scorrimento non copre le carte.
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_right", MARGINE_BARRA)
	m.mouse_filter = Control.MOUSE_FILTER_PASS
	contenuto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_child(contenuto)
	return m


static func su_carta(t: Button) -> Button:
	## Tasto secondario dentro una carta: fondo chiaro, così si distingue dalla carta (CARTA_SCURA).
	for stato in ["normal", "hover", "pressed", "disabled"]:
		var sb := t.get_theme_stylebox(stato) as StyleBoxFlat
		if sb:
			sb.bg_color = Stile.CARTA.darkened(0.06) if stato == "pressed" else Stile.CARTA
	return t
