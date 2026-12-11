extends Control
## Scuderia: le scorte in alto e l'elenco dei cavalli in carte. Tocco su una carta → cura del cavallo.

var arg: Dictionary = {}

const ALTEZZA_CARTA := 168
const RITRATTO := Vector2(116, 112)
const ORDINE_SCORTE := ["fieno", "avena", "carote", "mele", "zollette"]

var _elenco: VBoxContainer


func _ready() -> void:
	Stile.sfondo(self)
	var v := Stile.colonna(self)
	v.add_child(ScuderiaUi.intestazione("Scuderia", "hub"))
	v.add_child(_riquadro_scorte())

	var scorri := ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scorri)
	_elenco = VBoxContainer.new()
	_elenco.add_theme_constant_override("separation", 10)
	scorri.add_child(ScuderiaUi.con_spazio_barra(_elenco))
	for c in Gioco.cavalli():
		_elenco.add_child(_carta(c))

	var mercato := Stile.tasto("Mercato", false)
	mercato.pressed.connect(func(): Gioco.apri("mercato"))
	v.add_child(mercato)


func _riquadro_scorte() -> PanelContainer:
	var p := Stile.pannello()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var testa := HBoxContainer.new()
	v.add_child(testa)
	var l := Stile.etichetta("Scorte", Stile.DIM_PICCOLO, Stile.CUOIO)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testa.add_child(l)
	var soldi := Stile.etichetta("%s monete · giorno %d" % [SchedaCavallo.monete(Gioco.soldi()), Gioco.oggi()],
		Stile.DIM_PICCOLO, Stile.CUOIO)
	soldi.autowrap_mode = TextServer.AUTOWRAP_OFF
	testa.add_child(soldi)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 4)
	v.add_child(riga)
	for k in ORDINE_SCORTE:
		var n := Gioco.scorta(k)
		var cella := VBoxContainer.new()
		cella.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cella.add_theme_constant_override("separation", 0)
		var num := Stile.etichetta(str(n), 20, Stile.ROSSO if n == 0 else Stile.INCHIOSTRO)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cella.add_child(num)
		var nome := Stile.etichetta(MercatoLogica.NOMI_SCORTE[k], 12)
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nome.autowrap_mode = TextServer.AUTOWRAP_OFF
		cella.add_child(nome)
		riga.add_child(cella)
	return p


func _carta(c: Dictionary) -> Button:
	## La carta è un tasto (tutta l'area è tattile); i figli lasciano passare il tocco.
	var oggi := Gioco.oggi()
	var t := Button.new()
	t.custom_minimum_size = Vector2(0, ALTEZZA_CARTA)
	t.mouse_filter = Control.MOUSE_FILTER_PASS
	t.add_theme_stylebox_override("normal", ScuderiaUi.fondo_carta())
	t.add_theme_stylebox_override("hover", ScuderiaUi.fondo_carta(Stile.CARTA_SCURA.lightened(0.05)))
	t.add_theme_stylebox_override("pressed", ScuderiaUi.fondo_carta(Stile.CARTA_SCURA.darkened(0.06)))
	t.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var id := int(c.id)
	t.pressed.connect(func(): Gioco.apri("cura", {"id": id}))

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lato in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + lato, 10)
	t.add_child(m)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	m.add_child(h)

	var sinistra := VBoxContainer.new()
	sinistra.add_theme_constant_override("separation", 2)
	h.add_child(sinistra)
	var rit := ScuderiaRitratto.new(c, oggi, RITRATTO)
	rit.scala_max = 0.42
	sinistra.add_child(rit)
	var mant := Stile.etichetta(String(Cavallo.mantello(c, oggi).nome), 12, Stile.CUOIO)
	mant.custom_minimum_size = Vector2(RITRATTO.x, 0)
	mant.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sinistra.add_child(mant)

	var destra := VBoxContainer.new()
	destra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	destra.add_theme_constant_override("separation", 3)
	h.add_child(destra)
	var testa := HBoxContainer.new()
	testa.add_theme_constant_override("separation", 6)
	destra.add_child(testa)
	var nome := Stile.etichetta(String(c.nome), 21)
	nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.clip_text = true
	testa.add_child(nome)
	for b in SchedaCavallo.badge(c, oggi):
		var badge_box := CenterContainer.new()
		badge_box.add_child(ScuderiaUi.badge(b, Stile.CUOIO if b == "gravida" else Stile.VERDE))
		testa.add_child(badge_box)
	destra.add_child(Stile.etichetta(SchedaCavallo.riga(c, oggi), 13))
	var spazio := Control.new()
	spazio.custom_minimum_size = Vector2(0, 2)
	destra.add_child(spazio)
	destra.add_child(ScuderiaUi.griglia_bisogni(c, 2, 11))
	ScuderiaUi.rendi_trasparente(t)
	return t
