extends Control
## Schermata principale: intestazione (giorno, monete, cavalli), il cavallo preferito nel paddock al tramonto,
## le sei attività con la loro icona e "Fine giornata" con i messaggi della notte.
## Toccare il cavallo apre la sua cura. Preferito = Gioco.s.preferito (id) se c'è, altrimenti il legame più forte.

var arg: Dictionary = {}

const Paddock := preload("res://scripts/vista/paddock.gd")
const Icone := preload("res://scripts/vista/icone.gd")

const VOCI := [
	["Scuderia", "scuderia", "Cura e allenamento", "scuderia"],
	["Salto ostacoli", "salto", "Gare e premi", "salto"],
	["Allevamento", "allevamento", "Monte e genetica", "allevamento"],
	["Passeggiate", "passeggiate", "Sentieri e incontri", "passeggiate"],
	["Collezione", "collezione", "Mantelli e razze", "collezione"],
	["Mercato", "mercato", "Cavalli e scorte", "mercato"],
]
const ALTEZZA_PALCO := 292.0
const SCALA_CAVALLO := 0.92
const RITARDO_CURA := 0.45
const ALTEZZA_VOCE := 66

var _info: Label
var _messaggi: Label
var _carta_messaggi: PanelContainer
var _palco: Control
var _vista: CavalloVista
var _targa_nome: Label
var _targa_info: Label
var _id_preferito := -1


func _ready() -> void:
	Stile.sfondo(self)
	var v := Stile.colonna(self, 40)
	v.add_theme_constant_override("separation", 10)
	_intestazione(v)
	_crea_palco(v)
	_griglia(v)
	var fine := Stile.tasto("Fine giornata")
	fine.pressed.connect(_fine_giornata)
	v.add_child(fine)
	_carta_messaggi = Stile.carta()
	_messaggi = Stile.etichetta("", Stile.DIM_PICCOLO)
	_carta_messaggi.add_child(_messaggi)
	_carta_messaggi.visible = false
	v.add_child(_carta_messaggi)
	Gioco.cambiato.connect(_aggiorna)
	_aggiorna()


func _intestazione(v: VBoxContainer) -> void:
	var t := Stile.titolo("Canter")
	t.add_theme_font_size_override("font_size", 34)
	t.add_theme_color_override("font_color", Stile.VERDE_SCURO)
	v.add_child(t)
	var fregio := HBoxContainer.new()
	fregio.alignment = BoxContainer.ALIGNMENT_CENTER
	fregio.add_theme_constant_override("separation", 8)
	for i in 3:
		if i == 1:
			fregio.add_child(Icone.crea("ferro", 22))
			continue
		var linea := Stile.separatore()
		linea.custom_minimum_size = Vector2(70, 0)
		linea.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fregio.add_child(linea)
	v.add_child(fregio)
	_info = Stile.etichetta("", Stile.DIM_PICCOLO, Stile.CUOIO_SCURO)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_info)
	# riapre la creazione del fantino
	var nome_fantino := String(Gioco.s.fantino.get("nome", ""))
	var tasto_fantino := Stile.tasto(("Fantino · " + nome_fantino) if nome_fantino != "" else "Il tuo fantino", false)
	tasto_fantino.custom_minimum_size = Vector2(0, Stile.TOCCO_MINIMO)
	tasto_fantino.pressed.connect(func(): Gioco.apri("fantino", {"primo": false}))
	v.add_child(tasto_fantino)


func _crea_palco(v: VBoxContainer) -> void:
	_palco = Control.new()
	_palco.custom_minimum_size = Vector2(0, ALTEZZA_PALCO)
	_palco.clip_contents = true
	v.add_child(_palco)
	var sfondo: Control = Paddock.new()
	sfondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_palco.add_child(sfondo)
	_vista = CavalloVista.new()
	_vista.scale = Vector2(SCALA_CAVALLO, SCALA_CAVALLO)
	_palco.add_child(_vista)
	var targa := Stile.carta()
	targa.position = Vector2(10, 10)
	targa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 0)
	_targa_nome = Stile.etichetta("", 17, Stile.VERDE_SCURO)
	_targa_nome.add_theme_font_override("font", Stile.serif())
	_targa_info = Stile.etichetta("", 11, Stile.INCHIOSTRO_TENUE)
	_targa_nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	_targa_info.autowrap_mode = TextServer.AUTOWRAP_OFF
	tv.add_child(_targa_nome)
	tv.add_child(_targa_info)
	targa.add_child(tv)
	_palco.add_child(targa)
	_palco.resized.connect(_posiziona_cavallo)
	_palco.gui_input.connect(_tocco_palco)


func _griglia(v: VBoxContainer) -> void:
	var griglia := GridContainer.new()
	griglia.columns = 2
	griglia.add_theme_constant_override("h_separation", 10)
	griglia.add_theme_constant_override("v_separation", 10)
	v.add_child(griglia)
	for voce in VOCI:
		griglia.add_child(_voce(voce))


func _voce(voce: Array) -> Button:
	var t := Stile.tasto("", false)
	t.custom_minimum_size = Vector2(0, ALTEZZA_VOCE)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.tooltip_text = voce[2]
	var nome: String = voce[1]
	t.pressed.connect(func(): Gioco.apri(nome))
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 6)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 9)
	m.add_child(h)
	var icona := Icone.crea(voce[3], 40)
	icona.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(icona)
	var testi := VBoxContainer.new()
	testi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	testi.alignment = BoxContainer.ALIGNMENT_CENTER
	testi.add_theme_constant_override("separation", 0)
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var titolo := Stile.etichetta(voce[0], 15, Stile.INCHIOSTRO)
	titolo.add_theme_font_override("font", Stile.serif())
	var sotto := Stile.etichetta(voce[2], 11, Stile.INCHIOSTRO_TENUE)
	for l in [titolo, sotto]:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		testi.add_child(l)
	h.add_child(testi)
	t.add_child(m)
	return t


func _preferito() -> Dictionary:
	var cavalli := Gioco.cavalli()
	if cavalli.is_empty():
		return {}
	var id := int(Gioco.s.get("preferito", -1))
	if id >= 0 and not Gioco.cavallo(id).is_empty():
		return Gioco.cavallo(id)
	var migliore: Dictionary = cavalli[0]
	for c in cavalli:
		if int(c.get("legame", 0)) > int(migliore.get("legame", 0)):
			migliore = c
	return migliore


func _aggiorna() -> void:
	_info.text = "Giorno %d   ·   %s monete   ·   %d %s" % [Gioco.oggi(), _migliaia(Gioco.soldi()),
		Gioco.cavalli().size(), "cavallo" if Gioco.cavalli().size() == 1 else "cavalli"]
	var c := _preferito()
	_vista.visible = not c.is_empty()
	_targa_nome.get_parent().get_parent().visible = not c.is_empty()
	if c.is_empty():
		return
	_id_preferito = int(c.id)
	_vista.imposta(c, Gioco.oggi())
	var m := Cavallo.mantello(c, Gioco.oggi())
	_targa_nome.text = String(c.nome)
	_targa_info.text = "%s · %s · %d anni" % [c.razza, m.nome, int(Cavallo.eta_anni(c, Gioco.oggi()))]
	_posiziona_cavallo()


func _posiziona_cavallo() -> void:
	_vista.position = Vector2(_palco.size.x * 0.5 - 4.0, _palco.size.y - 16.0)


func _tocco_palco(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed) or _id_preferito < 0:
		return
	var locale: Vector2 = _vista.transform.affine_inverse() * (e as InputEventMouseButton).position
	if not _vista.contiene(locale):
		return
	_vista.reazione("felice")
	var id := _id_preferito
	get_tree().create_timer(RITARDO_CURA).timeout.connect(_apri_cura.bind(id))


func _apri_cura(id: int) -> void:
	# se nel frattempo si è aperta un'altra schermata, l'hub non c'è più: niente cura
	if is_inside_tree() and not is_queued_for_deletion():
		Gioco.apri("cura", {"id": id})


func _fine_giornata() -> void:
	var msg := Gioco.fine_giornata()
	_messaggi.text = "\n".join(msg) if not msg.is_empty() else "Un nuovo giorno in scuderia."
	_carta_messaggi.visible = true


static func _migliaia(n: int) -> String:
	## 12500 → "12.500" (separatore italiano delle migliaia).
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out
