extends Control
## Schermata "fantino" (arg {primo: bool}): crea o cambia il fantino del giocatore.
## In alto il fantino 3D su una pedana che gira piano (trascina col dito per ruotarlo); sotto le schede Corpo, Capelli,
## Abbigliamento e Scuderia. "Conferma" salva Gioco.s.fantino (passando da Fantino.valido), mette fantino_creato = true
## e apre l'hub. Con primo falso c'è anche "‹" per tornare all'hub senza salvare. Funziona anche con arg vuoto.
##
## Logica pura testabile: scegli(f, campo, valore) → nuovo dizionario valido (non tocca quello vecchio).

var arg: Dictionary = {}

const SCHEDE := ["Corpo", "Capelli", "Abbigliamento", "Scuderia"]
const CAPI := [["casco", "Casco"], ["giacca", "Giacca"], ["pantaloni", "Pantaloni"], ["stivali", "Stivali"],
	["guanti", "Guanti"]]
const NOMI_CORPI := {"donna": "Donna", "uomo": "Uomo"}
const NOMI_VISI := ["Ovale", "Tondo", "Affilato"]
const PARTE_3D := 0.52             # frazione dello schermo occupata dal 3D
const GIRO := 0.32                 # radianti al secondo quando nessuno lo tocca
const PAUSA_DOPO_TOCCO := 2.5      # secondi fermo dopo che lo hai girato col dito
const SENSIBILITA := 0.011         # radianti per punto trascinato
const DIAMETRO := 44               # tasti colore tondi
const ALTEZZA_OPZIONE := 44
const DIM_SCHEDE := 13

var primo := false
var scheda := 0
var capo := "giacca"

var _f: Dictionary = {}
var _figura: Fantino3D
var _perno: Node3D
var _contenuto: VBoxContainer
var _barra_schede: HBoxContainer
var _avviso: Label
var _targa: Label
var _nome: LineEdit
var _pausa := 0.0


static func scegli(f: Dictionary, campo: String, valore: Variant) -> Dictionary:
	## Il fantino con un campo cambiato, già reso valido (indici dentro le tavolozze, nome pulito).
	var nuovo := f.duplicate()
	nuovo[campo] = valore
	return Fantino.valido(nuovo)


func _ready() -> void:
	primo = bool(arg.get("primo", not bool(Gioco.s.get("fantino_creato", false))))
	_f = Fantino.valido(Gioco.s.get("fantino", {}))
	Stile.sfondo(self)
	_crea_palco()
	_crea_intestazione()
	_crea_pannello()
	_mostra_scheda(0)
	_aggiorna_targa()


func _process(delta: float) -> void:
	if _perno == null:
		return
	if _pausa > 0.0:
		_pausa -= delta
	else:
		_perno.rotation.y = wrapf(_perno.rotation.y + GIRO * delta, -PI, PI)


# ---------------------------------------------------------------- scelte

func scegli_campo(campo: String, valore: Variant) -> void:
	_f = scegli(_f, campo, valore)
	_figura.imposta(_f)
	_mostra_scheda(scheda)


func risultato() -> Dictionary:
	return Fantino.valido(_f)


func conferma() -> bool:
	## Salva e va all'hub; senza nome apre la scheda Scuderia e lo chiede (false).
	var f := risultato()
	if f.nome == "":
		_avviso.text = "Scrivi il nome del tuo fantino."
		_avviso.visible = true
		_mostra_scheda(SCHEDE.find("Scuderia"))
		if _nome and _nome.is_inside_tree():
			_nome.grab_focus()
		return false
	Gioco.s.fantino = f
	Gioco.s.fantino_creato = true
	Gioco.salva()
	Gioco.cambiato.emit()
	Gioco.apri("hub")
	return true


# ---------------------------------------------------------------- 3D

func _crea_palco() -> void:
	var cont := SubViewportContainer.new()
	cont.name = "Palco"
	cont.stretch = true
	cont.anchor_right = 1.0
	cont.anchor_bottom = PARTE_3D
	cont.mouse_filter = Control.MOUSE_FILTER_STOP
	cont.gui_input.connect(_trascina)
	add_child(cont)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.handle_input_locally = false
	cont.add_child(vp)
	var mondo := Node3D.new()
	vp.add_child(mondo)
	_ambiente(mondo)
	_pedana(mondo)
	_perno = Node3D.new()
	_perno.rotation.y = 0.45  # tre quarti: si vede subito che è 3D
	mondo.add_child(_perno)
	_figura = Fantino3D.new()
	_figura.imposta(_f)
	_perno.add_child(_figura)
	var cam := Camera3D.new()
	cam.fov = 30.0
	mondo.add_child(cam)
	cam.position = Vector3(0, 1.14, -4.9)  # il titolo sta sopra la testa, la pedana sopra le schede
	cam.look_at_from_position(cam.position, Vector3(0, 1.08, 0), Vector3.UP)
	cam.current = true


func _ambiente(mondo: Node3D) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Stile.CARTA
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.86, 0.85, 0.92)
	e.ambient_light_energy = 0.62
	env.environment = e
	mondo.add_child(env)
	var sole := DirectionalLight3D.new()
	sole.light_color = Color(1.0, 0.95, 0.86)
	sole.light_energy = 1.15
	sole.rotation_degrees = Vector3(-58, 150, 0)  # da davanti a sinistra, alle spalle della camera
	sole.shadow_enabled = true
	sole.directional_shadow_max_distance = 8.0
	sole.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	mondo.add_child(sole)


func _pedana(mondo: Node3D) -> void:
	# una pedana rotonda color crema scuro (riceve l'ombra) sullo sfondo crema della carta
	var pedana := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.62
	cil.bottom_radius = 0.66
	cil.height = 0.04
	cil.radial_segments = 48
	pedana.mesh = cil
	pedana.position.y = -0.02 + 0.001
	pedana.material_override = _opaco(Stile.CUOIO.lerp(Stile.CARTA, 0.62), 0.95)
	mondo.add_child(pedana)


func _opaco(c: Color, ruvido: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = ruvido
	return m


func _trascina(e: InputEvent) -> void:
	var dx := 0.0
	if e is InputEventScreenDrag:
		dx = (e as InputEventScreenDrag).relative.x
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION \
			and ((e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		dx = (e as InputEventMouseMotion).relative.x
	if dx != 0.0:
		_perno.rotation.y = wrapf(_perno.rotation.y + dx * SENSIBILITA, -PI, PI)
		_pausa = PAUSA_DOPO_TOCCO


# ---------------------------------------------------------------- interfaccia

func _crea_intestazione() -> void:
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_TOP_WIDE)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", Stile.MARGINE)
	m.add_theme_constant_override("margin_right", Stile.MARGINE)
	m.add_theme_constant_override("margin_top", 44)
	add_child(m)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	m.add_child(v)
	var h := Stile.intestazione("Il tuo fantino", not primo, "hub")
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(h.get_child(1) as Label).add_theme_color_override("font_color", Stile.VERDE_SCURO)
	v.add_child(h)
	var sotto := Stile.etichetta("Chi monterà i tuoi cavalli" if primo else "Trascina per girarlo",
		Stile.DIM_PICCOLO, Stile.INCHIOSTRO_TENUE)
	sotto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sotto)
	# il nome sotto la pedana, come una targa
	_targa = Stile.etichetta("", 19, Stile.CUOIO_SCURO)
	_targa.add_theme_font_override("font", Stile.serif())
	_targa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_targa.anchor_right = 1.0
	_targa.anchor_top = PARTE_3D
	_targa.anchor_bottom = PARTE_3D
	_targa.offset_top = -30
	_targa.offset_bottom = -4
	_targa.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_targa)


func _aggiorna_targa() -> void:
	var nome := String(_f.get("nome", ""))
	_targa.text = nome if nome != "" else "Senza nome"
	_targa.add_theme_color_override("font_color", Stile.CUOIO_SCURO if nome != "" else Stile.INCHIOSTRO_TENUE)


func _crea_pannello() -> void:
	var m := MarginContainer.new()
	m.anchor_top = PARTE_3D
	m.anchor_right = 1.0
	m.anchor_bottom = 1.0
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 6)
	m.add_theme_constant_override("margin_bottom", 26)
	add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	m.add_child(v)
	_barra_schede = HBoxContainer.new()
	_barra_schede.add_theme_constant_override("separation", 4)
	v.add_child(_barra_schede)
	var carta := Stile.carta()
	carta.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(carta)
	var scorri := ScrollContainer.new()
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	carta.add_child(scorri)
	_contenuto = VBoxContainer.new()
	_contenuto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contenuto.add_theme_constant_override("separation", 6)
	scorri.add_child(_contenuto)
	_avviso = Stile.etichetta("", Stile.DIM_PICCOLO, Stile.ROSSO)
	_avviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_avviso.visible = false
	v.add_child(_avviso)
	var ok := Stile.tasto("Conferma")
	ok.pressed.connect(conferma)
	v.add_child(ok)


func _mostra_scheda(i: int) -> void:
	scheda = i
	for c in _barra_schede.get_children():
		_barra_schede.remove_child(c)
		c.queue_free()
	for k in SCHEDE.size():
		_barra_schede.add_child(_tasto_scheda(k))
	for c in _contenuto.get_children():
		_contenuto.remove_child(c)
		c.queue_free()
	_nome = null
	_figura.mostra_casco(SCHEDE[i] != "Capelli")
	match SCHEDE[i]:
		"Corpo":
			_scheda_corpo()
		"Capelli":
			_scheda_capelli()
		"Abbigliamento":
			_scheda_abiti()
		"Scuderia":
			_scheda_scuderia()


func _tasto_scheda(k: int) -> Button:
	var scelto := k == scheda
	var t := Button.new()
	t.text = SCHEDE[k]
	t.custom_minimum_size = Vector2(0, Stile.TOCCO_MINIMO)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_font_size_override("font_size", DIM_SCHEDE)
	var b := StyleBoxFlat.new()
	b.bg_color = Stile.VERDE if scelto else Color(0, 0, 0, 0)
	b.set_corner_radius_all(Stile.TOCCO_MINIMO / 2)
	b.set_content_margin_all(2)
	if not scelto:
		b.set_border_width_all(1)
		b.border_color = Stile.CUOIO.lerp(Stile.CARTA, 0.5)
	for stato in ["normal", "hover", "pressed"]:
		t.add_theme_stylebox_override(stato, b)
	t.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var colore := Stile.CARTA_CHIARA if scelto else Stile.INCHIOSTRO
	for stato in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.add_theme_color_override(stato, colore)
	t.pressed.connect(_mostra_scheda.bind(k))
	return t


func _scheda_corpo() -> void:
	_riga_opzioni("Figura", Fantino.CORPI.map(func(c): return NOMI_CORPI[c]), Fantino.CORPI.find(_f.corpo),
		func(k: int): scegli_campo("corpo", Fantino.CORPI[k]))
	_riga_opzioni("Viso", NOMI_VISI, int(_f.viso), func(k: int): scegli_campo("viso", k))
	_tavolozza("Carnagione", "pelle")


func _scheda_capelli() -> void:
	var griglia := GridContainer.new()
	griglia.columns = 3
	griglia.add_theme_constant_override("h_separation", 6)
	griglia.add_theme_constant_override("v_separation", 6)
	for k in Fantino.CAPELLI.size():
		var t := _opzione(String(Fantino.NOMI_CAPELLI[Fantino.CAPELLI[k]]), k == int(_f.capelli))
		t.pressed.connect(scegli_campo.bind("capelli", k))
		griglia.add_child(t)
	_contenuto.add_child(griglia)
	_tavolozza("Colore", "colore_capelli")


func _scheda_abiti() -> void:
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 4)
	for c in CAPI:
		var t := _opzione(String(c[1]), c[0] == capo, 13)
		t.pressed.connect(func():
			capo = String(c[0])
			_mostra_scheda(scheda))
		riga.add_child(t)
	_contenuto.add_child(riga)
	var nome_capo := ""
	for c in CAPI:
		if c[0] == capo:
			nome_capo = c[1]
	_tavolozza(nome_capo, capo)


func _scheda_scuderia() -> void:
	_tavolozza("Sottosella", "sottosella")
	_contenuto.add_child(_titoletto("Nome del fantino"))
	_nome = LineEdit.new()
	_nome.text = String(_f.nome)
	_nome.placeholder_text = "Scrivi il nome"
	_nome.max_length = Fantino.NOME_MAX
	_nome.custom_minimum_size = Vector2(0, 48)
	_nome.add_theme_font_size_override("font_size", Stile.DIM_TESTO)
	_nome.add_theme_color_override("font_color", Stile.INCHIOSTRO)
	_nome.add_theme_color_override("font_placeholder_color", Stile.INCHIOSTRO_TENUE)
	_nome.add_theme_color_override("caret_color", Stile.VERDE)
	var b := StyleBoxFlat.new()
	b.bg_color = Stile.CARTA
	b.set_corner_radius_all(10)
	b.set_border_width_all(1)
	b.border_color = Stile.CUOIO.lerp(Stile.CARTA, 0.3)
	b.content_margin_left = 12
	b.content_margin_right = 12
	_nome.add_theme_stylebox_override("normal", b)
	var fuoco := b.duplicate() as StyleBoxFlat
	fuoco.set_border_width_all(2)
	fuoco.border_color = Stile.VERDE
	_nome.add_theme_stylebox_override("focus", fuoco)
	_nome.text_changed.connect(_nome_cambiato)
	_nome.text_submitted.connect(func(_t): _nome.release_focus())
	_contenuto.add_child(_nome)


func _nome_cambiato(testo: String) -> void:
	_f = scegli(_f, "nome", testo)
	_aggiorna_targa()
	if _f.nome != "":
		_avviso.visible = false


# ---------------------------------------------------------------- pezzi

func _titoletto(testo: String) -> Label:
	var l := Stile.etichetta(testo, 15, Stile.CUOIO_SCURO)
	l.add_theme_font_override("font", Stile.serif())
	return l


func _opzione(testo: String, scelto: bool, dim: int = 15) -> Button:
	var t := Stile.tasto(testo, scelto)
	t.custom_minimum_size = Vector2(0, ALTEZZA_OPZIONE)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_font_size_override("font_size", dim)
	for stato in ["normal", "hover", "pressed", "disabled"]:
		var sb := t.get_theme_stylebox(stato).duplicate() as StyleBoxFlat
		sb.content_margin_left = 4
		sb.content_margin_right = 4
		t.add_theme_stylebox_override(stato, sb)
	return t


func _riga_opzioni(titolo: String, nomi: Array, scelto: int, azione: Callable) -> void:
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 6)
	var l := _titoletto(titolo)
	l.custom_minimum_size = Vector2(70, 0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	riga.add_child(l)
	for k in nomi.size():
		var t := _opzione(String(nomi[k]), k == scelto)
		t.pressed.connect(azione.bind(k))
		riga.add_child(t)
	_contenuto.add_child(riga)


func _tavolozza(titolo: String, campo: String) -> void:
	var nome := Fantino.nome_colore(_f, campo)
	_contenuto.add_child(_titoletto(titolo + (" · " + nome if nome != "" else "")))
	var flusso := HFlowContainer.new()
	flusso.add_theme_constant_override("h_separation", 10)
	flusso.add_theme_constant_override("v_separation", 8)
	var tav: Array = Fantino.TAVOLOZZE[campo]
	for k in tav.size():
		var prova := _f.duplicate()
		prova[campo] = k
		var t := _tasto_colore(Fantino.colore(prova, campo), k == int(_f[campo]))
		t.tooltip_text = Fantino.nome_colore(prova, campo)
		t.pressed.connect(scegli_campo.bind(campo, k))
		flusso.add_child(t)
	_contenuto.add_child(flusso)


func _tasto_colore(c: Color, scelto: bool) -> Button:
	var t := Button.new()
	t.custom_minimum_size = Vector2(DIAMETRO, DIAMETRO)
	var b := StyleBoxFlat.new()
	b.bg_color = c
	b.set_corner_radius_all(DIAMETRO / 2)
	b.anti_aliasing = true
	b.set_border_width_all(4 if scelto else 1)
	b.border_color = Stile.VERDE_SCURO if scelto else Stile.CUOIO.lerp(Stile.CARTA, 0.35)
	if scelto:
		b.shadow_color = Stile.OMBRA
		b.shadow_size = 4
	for stato in ["normal", "hover", "pressed"]:
		t.add_theme_stylebox_override(stato, b)
	t.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return t
