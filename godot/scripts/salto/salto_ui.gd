class_name SaltoUI
extends RefCounted
## Pezzi d'interfaccia del salto costruiti con Stile: tasto "‹", riquadri, pannello della classifica.

const LARGHEZZA_POS := 34
const LARGHEZZA_RISULTATO := 72
const DIM_RIGA := 13
## Sopra il campo di gara (che usa z_index per mettere ritti e cavallo in profondità).
const Z_SOPRA := 10


static func tasto_indietro(azione: Callable) -> Button:
	var t := Stile.tasto("‹", false)
	t.custom_minimum_size = Vector2(52, 52)
	t.add_theme_font_size_override("font_size", 30)
	t.pressed.connect(azione)
	return t


static func riquadro(colore: Color, raggio: int = Stile.RAGGIO) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = colore
	b.set_corner_radius_all(raggio)
	b.set_content_margin_all(12)
	return b


static func velo(padre: Control) -> MarginContainer:
	## Velo scuro a tutto schermo con un margine sicuro: dentro si mette un pannello.
	var v := ColorRect.new()
	v.color = Color(0, 0, 0, 0.45)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_STOP
	v.z_index = Z_SOPRA
	padre.add_child(v)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lato in ["left", "right"]:
		m.add_theme_constant_override("margin_" + lato, 12)
	m.add_theme_constant_override("margin_top", 52)
	m.add_theme_constant_override("margin_bottom", 26)
	v.add_child(m)
	return m


static func pannello_su(m: MarginContainer, pieno: bool = true) -> VBoxContainer:
	## pieno = alto quanto lo schermo (classifica lunga); altrimenti centrato e alto quanto il contenuto.
	var p := PanelContainer.new()
	if not pieno:
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", riquadro(Stile.CARTA))
	m.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	return v


static func riga_classifica(p: Dictionary, con_barrage: bool) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var pos := int(p.get("posizione", 0))
	var colore := Stile.INCHIOSTRO
	if pos >= 1 and pos <= 3:
		colore = Stile.CUOIO
	_cella(h, ("%d°" % pos) if pos > 0 else "–", LARGHEZZA_POS, colore, HORIZONTAL_ALIGNMENT_LEFT)
	var nome := Stile.etichetta(String(p.nome), DIM_RIGA)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(nome)
	_cella(h, SaltoRegole.testo_risultato(p.giro), LARGHEZZA_RISULTATO, Stile.INCHIOSTRO, HORIZONTAL_ALIGNMENT_RIGHT)
	if con_barrage:
		_cella(h, SaltoRegole.testo_risultato(p.get("barrage", {})) if not p.get("barrage", {}).is_empty() else "",
			LARGHEZZA_RISULTATO, Stile.VERDE, HORIZONTAL_ALIGNMENT_RIGHT)
	# stessa cornice per tutte le righe (così i nomi restano allineati); la tua è dorata
	var evidenza := PanelContainer.new()
	var box := riquadro(Color(Stile.ORO, 0.30) if p.giocatore else Color(0, 0, 0, 0), 8)
	box.set_content_margin_all(4)
	evidenza.add_theme_stylebox_override("panel", box)
	evidenza.add_child(h)
	return evidenza


static func intestazione(con_barrage: bool) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	_cella(h, "", LARGHEZZA_POS, Stile.CUOIO, HORIZONTAL_ALIGNMENT_LEFT)
	var b := Stile.etichetta("Binomio", 12, Stile.CUOIO)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(b)
	_cella(h, "Pen. · tempo", LARGHEZZA_RISULTATO, Stile.CUOIO, HORIZONTAL_ALIGNMENT_RIGHT, 12)
	if con_barrage:
		_cella(h, "Barrage", LARGHEZZA_RISULTATO, Stile.VERDE, HORIZONTAL_ALIGNMENT_RIGHT, 12)
	return h


static func _cella(h: HBoxContainer, testo: String, w: int, colore: Color, allinea: int, dim: int = DIM_RIGA) -> void:
	var l := Stile.etichetta(testo, dim, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.custom_minimum_size = Vector2(w, 0)
	l.horizontal_alignment = allinea
	h.add_child(l)


static func elenco(classificati: Array, con_barrage: bool) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	s.add_child(v)
	for p in classificati:
		v.add_child(riga_classifica(p, con_barrage))
	return s


static func ordinale(pos: int) -> String:
	return "%d°" % pos if pos > 0 else "eliminato"
