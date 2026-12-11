class_name Stile
extends RefCounted
## Stile grafico comune (palette, misure, costruttori di controlli). Tutte le schermate lo usano, così il gioco ha un
## aspetto unico. Il modulo Art/UI può rifinirlo: cambiando qui cambia ovunque.

const CARTA := Color(0.96, 0.93, 0.86)      ## sfondo crema
const CARTA_SCURA := Color(0.90, 0.85, 0.75)
const INCHIOSTRO := Color(0.20, 0.16, 0.12) ## testo
const VERDE := Color(0.20, 0.36, 0.27)      ## verde scuderia (tasti principali)
const CUOIO := Color(0.55, 0.35, 0.20)      ## marrone sella (accenti)
const ORO := Color(0.80, 0.63, 0.25)        ## premi, rarità
const ROSSO := Color(0.70, 0.22, 0.18)      ## errori, penalità
const MARGINE := 16
const TASTO_ALTEZZA := 52
const RAGGIO := 14

const DIM_TITOLO := 28
const DIM_TESTO := 18
const DIM_PICCOLO := 14


static func etichetta(testo: String, dim: int = DIM_TESTO, colore: Color = INCHIOSTRO) -> Label:
	var l := Label.new()
	l.text = testo
	l.add_theme_font_size_override("font_size", dim)
	l.add_theme_color_override("font_color", colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func titolo(testo: String) -> Label:
	var l := etichetta(testo, DIM_TITOLO)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func _box(colore: Color) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = colore
	b.set_corner_radius_all(RAGGIO)
	b.content_margin_left = 14
	b.content_margin_right = 14
	b.content_margin_top = 8
	b.content_margin_bottom = 8
	return b


static func tasto(testo: String, principale: bool = true) -> Button:
	## Tasto grande, comodo col pollice (almeno 52 punti di altezza).
	var t := Button.new()
	t.text = testo
	t.custom_minimum_size = Vector2(0, TASTO_ALTEZZA)
	t.add_theme_font_size_override("font_size", DIM_TESTO)
	var fondo := VERDE if principale else CARTA_SCURA
	var testo_c := CARTA if principale else INCHIOSTRO
	t.add_theme_stylebox_override("normal", _box(fondo))
	t.add_theme_stylebox_override("hover", _box(fondo.lightened(0.08)))
	t.add_theme_stylebox_override("pressed", _box(fondo.darkened(0.15)))
	t.add_theme_stylebox_override("disabled", _box(fondo.lerp(CARTA, 0.6)))
	t.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for stato in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.add_theme_color_override(stato, testo_c)
	return t


static func pannello() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _box(CARTA_SCURA))
	return p


static func sfondo(nodo: Control) -> ColorRect:
	## Sfondo crema a tutto schermo (primo figlio della schermata).
	var r := ColorRect.new()
	r.color = CARTA
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodo.add_child(r)
	return r


static func colonna(nodo: Control, margine_alto: int = 48) -> VBoxContainer:
	## Colonna con margini sicuri (notch e home indicator) dentro una schermata a tutto schermo.
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", MARGINE)
	m.add_theme_constant_override("margin_right", MARGINE)
	m.add_theme_constant_override("margin_top", margine_alto)
	m.add_theme_constant_override("margin_bottom", 28)
	nodo.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)
	return v


static func barra(valore: float, colore: Color = VERDE) -> ProgressBar:
	var b := ProgressBar.new()
	b.min_value = 0
	b.max_value = 100
	b.value = valore
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, 12)
	var fondo := _box(CARTA_SCURA.darkened(0.08))
	fondo.set_content_margin_all(0)
	var pieno := _box(colore)
	pieno.set_content_margin_all(0)
	b.add_theme_stylebox_override("background", fondo)
	b.add_theme_stylebox_override("fill", pieno)
	return b
