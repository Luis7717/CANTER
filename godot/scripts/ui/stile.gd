class_name Stile
extends RefCounted
## Stile grafico comune (palette, misure, costruttori di controlli). Tutte le schermate lo usano, così il gioco ha un
## aspetto unico: scuderia d'alto livello, crema, verde bosco, cuoio e oro. Cambiando qui cambia ovunque.
##
## Costruttori: etichetta, titolo, tasto (principale / secondario), pannello, carta, sfondo, colonna, barra,
## tasto_indietro ("‹" 44×44), intestazione(titolo, con_indietro, dove), separatore, serif (font dei titoli).

const CARTA := Color(0.96, 0.93, 0.86)      ## sfondo crema
const CARTA_SCURA := Color(0.90, 0.85, 0.75)
const CARTA_CHIARA := Color(0.99, 0.97, 0.93) ## carte e pannelli in rilievo
const INCHIOSTRO := Color(0.20, 0.16, 0.12) ## testo
const INCHIOSTRO_TENUE := Color(0.42, 0.36, 0.29)  ## testo secondario
const VERDE := Color(0.20, 0.36, 0.27)      ## verde bosco (tasti principali)
const VERDE_SCURO := Color(0.13, 0.25, 0.18)
const CUOIO := Color(0.55, 0.35, 0.20)      ## marrone sella (accenti)
const CUOIO_SCURO := Color(0.38, 0.23, 0.12)
const ORO := Color(0.80, 0.63, 0.25)        ## premi, rarità
const ORO_CHIARO := Color(0.92, 0.80, 0.50)
const ROSSO := Color(0.70, 0.22, 0.18)      ## errori, penalità
const OMBRA := Color(0.25, 0.17, 0.08, 0.18)
const MARGINE := 16
const TASTO_ALTEZZA := 52
const TOCCO_MINIMO := 44
const RAGGIO := 14

const DIM_TITOLO := 28
const DIM_TESTO := 18
const DIM_PICCOLO := 14

## Font con grazie per i titoli: quello di sistema (Didot/Baskerville su iPhone, Georgia su PC), niente file inclusi.
const FONT_TITOLI := ["Didot", "Baskerville", "Georgia", "Palatino", "Times New Roman", "serif"]

static var _serif: SystemFont


static func serif() -> Font:
	if _serif == null:
		_serif = SystemFont.new()
		_serif.font_names = PackedStringArray(FONT_TITOLI)
		_serif.font_weight = 600
	return _serif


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
	l.add_theme_font_override("font", serif())
	return l


static func _box(colore: Color, bordo: Color = Color(0, 0, 0, 0), ombra: bool = false) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = colore
	b.set_corner_radius_all(RAGGIO)
	b.content_margin_left = 14
	b.content_margin_right = 14
	b.content_margin_top = 8
	b.content_margin_bottom = 8
	b.anti_aliasing = true
	if bordo.a > 0.0:
		b.set_border_width_all(1)
		b.border_color = bordo
	if ombra:
		b.shadow_color = OMBRA
		b.shadow_size = 6
		b.shadow_offset = Vector2(0, 2)
	return b


static func tasto(testo: String, principale: bool = true) -> Button:
	## Tasto grande, comodo col pollice (almeno 52 punti di altezza). Principale: verde bosco con filo d'oro;
	## secondario: crema chiaro con bordo cuoio.
	var t := Button.new()
	t.text = testo
	t.custom_minimum_size = Vector2(0, TASTO_ALTEZZA)
	t.add_theme_font_size_override("font_size", DIM_TESTO)
	var fondo := VERDE if principale else CARTA_CHIARA
	var bordo := ORO.darkened(0.1) if principale else CUOIO.lerp(CARTA, 0.45)
	var testo_c := CARTA_CHIARA if principale else INCHIOSTRO
	var normale := _box(fondo, bordo, true)
	normale.border_width_bottom = 3
	var premuto := _box(fondo.darkened(0.15), bordo)
	premuto.border_width_top = 3
	t.add_theme_stylebox_override("normal", normale)
	t.add_theme_stylebox_override("hover", _box(fondo.lightened(0.06), bordo, true))
	t.add_theme_stylebox_override("pressed", premuto)
	t.add_theme_stylebox_override("disabled", _box(fondo.lerp(CARTA, 0.6), bordo.lerp(CARTA, 0.6)))
	t.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for stato in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.add_theme_color_override(stato, testo_c)
	t.add_theme_color_override("font_disabled_color", testo_c.lerp(CARTA, 0.4))
	return t


static func tasto_indietro(dove: String = "hub", arg: Dictionary = {}) -> Button:
	## Il tasto "‹" (44×44) da mettere in alto a sinistra: torna a `dove` (Gioco.apri).
	var t := Button.new()
	t.text = "‹"
	t.custom_minimum_size = Vector2(TOCCO_MINIMO, TOCCO_MINIMO)
	t.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.add_theme_font_size_override("font_size", 30)
	var b := _box(CARTA_CHIARA, CUOIO.lerp(CARTA, 0.4), true)
	b.set_corner_radius_all(TOCCO_MINIMO / 2)
	b.set_content_margin_all(0)
	b.content_margin_bottom = 4
	var p := b.duplicate() as StyleBoxFlat
	p.bg_color = CARTA_SCURA
	p.shadow_size = 0
	t.add_theme_stylebox_override("normal", b)
	t.add_theme_stylebox_override("hover", b)
	t.add_theme_stylebox_override("pressed", p)
	t.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for stato in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.add_theme_color_override(stato, CUOIO_SCURO)
	t.tooltip_text = "Indietro"
	t.pressed.connect(func(): Gioco.apri(dove, arg))
	return t


static func intestazione(testo: String, con_indietro: bool = true, dove: String = "hub") -> HBoxContainer:
	## Riga in cima alla schermata: tasto "‹" (se richiesto), titolo centrato, spazio di pari misura a destra.
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	if con_indietro:
		h.add_child(tasto_indietro(dove))
	else:
		var vuoto := Control.new()
		vuoto.custom_minimum_size = Vector2(TOCCO_MINIMO, TOCCO_MINIMO)
		h.add_child(vuoto)
	var t := titolo(testo)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(t)
	var destra := Control.new()
	destra.custom_minimum_size = Vector2(TOCCO_MINIMO, TOCCO_MINIMO)
	h.add_child(destra)
	return h


static func pannello() -> PanelContainer:
	## Pannello incassato (sfondo crema scuro, bordo leggero).
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _box(CARTA_SCURA, CARTA_SCURA.darkened(0.08)))
	return p


static func carta() -> PanelContainer:
	## Carta in rilievo (crema chiaro, bordo cuoio tenue, ombra morbida): elenchi di cavalli, offerte, gare.
	var p := PanelContainer.new()
	var b := _box(CARTA_CHIARA, CUOIO.lerp(CARTA, 0.6), true)
	b.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", b)
	return p


static func separatore() -> HSeparator:
	var s := HSeparator.new()
	var linea := StyleBoxLine.new()
	linea.color = CUOIO.lerp(CARTA, 0.5)
	linea.thickness = 1
	s.add_theme_stylebox_override("separator", linea)
	return s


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
