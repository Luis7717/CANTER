extends Control
## Schermata "collezione": Mantelli, Motivi e Razze a schede, in una griglia che scorre.
## Voce scoperta = cavallo d'esempio con quel mantello, nome e giorno; non scoperta = sagoma e indizio genetico.
## arg {scheda: "mantelli"|"motivi"|"razze"}; argomento di prova --scheda=NOME.

var arg: Dictionary = {}

const SCHEDE := [["mantelli", "Mantelli"], ["motivi", "Motivi"], ["razze", "Razze"]]
const COLONNE := 2
const ALTO_RITRATTO := 92.0
const COLORE_INDIZIO := Color(0.42, 0.36, 0.30)

var _scheda := "mantelli"
var _radice: Control


func _ready() -> void:
	Stile.sfondo(self)
	_scheda = String(arg.get("scheda", "mantelli"))
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--scheda="):
			_scheda = x.trim_prefix("--scheda=")
	_costruisci()


static func voci(scheda: String) -> Array:
	## Id delle voci di una scheda, nell'ordine della collezione.
	match scheda:
		"motivi":
			return Genetica.MOTIVI.keys()
		"razze":
			return Cavallo.RAZZE.keys()
	return Genetica.COLORI.keys()


static func conta(scoperte: Dictionary, scheda: String) -> Vector2i:
	## (scoperte, totale) di una scheda: conta solo le voci della collezione (il Meticcio no).
	var fatte := 0
	var tutte := voci(scheda)
	for id in tutte:
		if scoperte.get(scheda, {}).has(id):
			fatte += 1
	return Vector2i(fatte, tutte.size())


func _costruisci() -> void:
	if _radice:
		_radice.queue_free()
	_radice = Control.new()
	_radice.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_radice)
	var col := Stile.colonna(_radice)
	var destra := UiAllevamento.testata(col, "Collezione", func(): Gioco.apri("hub"))
	var sc: Dictionary = Gioco.s.scoperte
	var fatte := 0
	var tot := 0
	for s in SCHEDE:
		var n := conta(sc, s[0])
		fatte += n.x
		tot += n.y
	destra.text = "%d%%" % int(roundf(100.0 * fatte / maxf(1, tot)))
	destra.add_theme_font_size_override("font_size", Stile.DIM_TITOLO - 4)
	var tot_l := Stile.etichetta("%d voci scoperte su %d" % [fatte, tot], Stile.DIM_PICCOLO, Stile.CUOIO)
	col.add_child(tot_l)
	var barra := Stile.barra(100.0 * fatte / maxf(1, tot), Stile.ORO)
	col.add_child(barra)
	col.add_child(_schede(sc))
	var v := UiAllevamento.scorrimento(col)
	var griglia := GridContainer.new()
	griglia.columns = COLONNE
	griglia.add_theme_constant_override("h_separation", 10)
	griglia.add_theme_constant_override("v_separation", 10)
	griglia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(griglia)
	for id in voci(_scheda):
		griglia.add_child(_voce(String(id), sc.get(_scheda, {})))


func _schede(sc: Dictionary) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for s in SCHEDE:
		var n := conta(sc, s[0])
		var t := Stile.tasto("%s\n%d/%d" % [s[1], n.x, n.y], s[0] == _scheda)
		t.add_theme_font_size_override("font_size", Stile.DIM_PICCOLO + 1)
		t.custom_minimum_size = Vector2(0, 58)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var id: String = s[0]
		t.pressed.connect(func():
			_scheda = id
			_costruisci())
		h.add_child(t)
	return h


func _voce(id: String, scoperte: Dictionary) -> PanelContainer:
	var trovata := scoperte.has(id)
	var p := UiAllevamento.carta(false, trovata)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var rit := UiAllevamento.ritratto(_esempio(id), Gioco.oggi(), ALTO_RITRATTO, false, not trovata)
	rit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(rit)
	var nome := Stile.etichetta(_nome(id) if trovata else "?  " + _nome(id), Stile.DIM_PICCOLO + 1,
		Stile.INCHIOSTRO if trovata else COLORE_INDIZIO)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nome)
	var sotto := "Scoperto il giorno %d" % int(float(scoperte[id])) if trovata else _indizio(id)
	var l := Stile.etichetta(sotto, 12, Stile.CUOIO if trovata else COLORE_INDIZIO)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	p.add_child(v)
	return p


func _esempio(id: String) -> Dictionary:
	match _scheda:
		"motivi":
			return EsempiMantello.cavallo_esempio(EsempiMantello.genotipo_motivo(id), Gioco.oggi())
		"razze":
			return EsempiMantello.cavallo_razza(id, Gioco.oggi())
	return EsempiMantello.cavallo_esempio(EsempiMantello.genotipo_colore(id), Gioco.oggi())


func _nome(id: String) -> String:
	match _scheda:
		"motivi":
			return Genetica.MOTIVI[id]
		"razze":
			return id
	return Genetica.COLORI[id].nome


func _indizio(id: String) -> String:
	match _scheda:
		"motivi":
			return EsempiMantello.indizio_motivo(id)
		"razze":
			return EsempiMantello.indizio_razza(id)
	return EsempiMantello.indizio_colore(id)
