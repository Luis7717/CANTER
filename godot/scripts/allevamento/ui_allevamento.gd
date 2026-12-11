class_name UiAllevamento
extends RefCounted
## Pezzi d'interfaccia comuni alle schermate di allevamento e collezione (sopra a Stile).

const LATO_TASTO := 52
## Altezza della vista CavalloVista a scala 1 (vedi CavalloVista.rettangolo()).
const ALTEZZA_VISTA := 240.0
const LARGHEZZA_VISTA := 270.0
const COLORE_SAGOMA := Color(0.16, 0.12, 0.09)
const ALFA_SAGOMA := 0.42


static func testata(colonna: VBoxContainer, testo: String, indietro: Callable) -> Label:
	## Riga in alto: "‹", titolo, e a destra un'etichetta (torna quella, per i soldi).
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 8)
	var t := Stile.tasto("‹", false)
	t.custom_minimum_size = Vector2(LATO_TASTO, LATO_TASTO)
	t.add_theme_font_size_override("font_size", 30)
	t.pressed.connect(indietro)
	riga.add_child(t)
	var tit := Stile.etichetta(testo, Stile.DIM_TITOLO)
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tit.autowrap_mode = TextServer.AUTOWRAP_OFF
	tit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	riga.add_child(tit)
	var destra := Stile.etichetta("", Stile.DIM_PICCOLO, Stile.CUOIO)
	destra.autowrap_mode = TextServer.AUTOWRAP_OFF
	destra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	riga.add_child(destra)
	colonna.add_child(riga)
	return destra


static func sezione(testo: String) -> Label:
	var l := Stile.etichetta(testo.to_upper(), Stile.DIM_PICCOLO, Stile.CUOIO)
	l.add_theme_constant_override("line_spacing", 0)
	return l


static func scorrimento(colonna: VBoxContainer) -> VBoxContainer:
	## Area che scorre (riempie lo spazio libero della colonna). Torna la VBox interna.
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	colonna.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	sc.add_child(v)
	return v


static func ritratto(c: Dictionary, oggi: int, alto: float, sinistra := false, sagoma := false) -> Control:
	## Il cavallo disegnato dentro un riquadro alto `alto`. sagoma = solo ombra scura (voce non scoperta).
	var box := Control.new()
	var k := alto / ALTEZZA_VISTA
	box.custom_minimum_size = Vector2(LARGHEZZA_VISTA * k, alto)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.clip_contents = true
	var vista := CavalloVista.new()
	vista.imposta(c, oggi)
	vista.guarda_sinistra = sinistra
	vista.scale = Vector2(k, k)
	var nodo: Node2D = vista
	if sagoma:
		# CanvasGroup: le parti sovrapposte diventano un'unica ombra piena, poi resa trasparente tutta insieme
		var gruppo := CanvasGroup.new()
		gruppo.material = _materiale_sagoma()
		gruppo.add_child(vista)
		nodo = gruppo
	box.add_child(nodo)
	box.resized.connect(func(): nodo.position = Vector2(box.size.x * 0.5, box.size.y - 3.0 * k))
	return box


static func _materiale_sagoma() -> ShaderMaterial:
	## Tinta unica sull'immagine già composta del cavallo: un'ombra piena, senza motivi né sovrapposizioni.
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform sampler2D schermo : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 tinta : source_color;
void fragment() {
	float a = textureLod(schermo, SCREEN_UV, 0.0).a;
	COLOR = vec4(tinta.rgb, tinta.a * a);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tinta", Color(COLORE_SAGOMA, ALFA_SAGOMA))
	return m


static func stile_carta(scelta: bool, attiva := true) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = Stile.CARTA_SCURA if attiva else Stile.CARTA_SCURA.lerp(Stile.CARTA, 0.55)
	b.set_corner_radius_all(Stile.RAGGIO)
	b.set_content_margin_all(8)
	if scelta:
		b.border_color = Stile.VERDE
		b.set_border_width_all(3)
		b.bg_color = b.bg_color.lerp(Color(0.80, 0.88, 0.80), 0.35)
	return b


static func carta(scelta := false, attiva := true) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", stile_carta(scelta, attiva))
	return p


static func carta_tattile(scelta: bool, attiva: bool, al_tocco: Callable) -> PanelContainer:
	## Carta che reagisce al tocco (rilascio del dito senza trascinare: così si può scorrere la lista).
	var p := carta(scelta, attiva)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var stato := {"giu": Vector2.ZERO}
	p.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				stato.giu = e.position
			elif e.position.distance_to(stato.giu) < 12.0 and attiva:
				al_tocco.call())
	return p


static func riga_testo(titolo: String, sotto: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var a := Stile.etichetta(titolo, Stile.DIM_TESTO)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(a)
	if sotto != "":
		var b := Stile.etichetta(sotto, Stile.DIM_PICCOLO, Stile.INCHIOSTRO.lerp(Stile.CARTA, 0.25))
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(b)
	return v


static func eta_testo(c: Dictionary, oggi: int) -> String:
	var e := Cavallo.eta_anni(c, oggi)
	if e < 1.0:
		var g := oggi - int(c.get("nascita", oggi))
		return ("nata oggi" if String(c.get("sesso", "")) == "F" else "nato oggi") if g <= 0 else ("%d giorni" % g if g > 1 else "1 giorno")
	return "%d anni" % int(e) if e >= 2.0 else "1 anno"
