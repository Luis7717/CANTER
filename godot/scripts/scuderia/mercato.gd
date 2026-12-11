extends Control
## Mercato: offerte del giorno (4 cavalli), vendita dei propri (conferma a due tocchi), scorte.
## Logica e prezzi in MercatoLogica; stato delle offerte comprate in Gioco.s.mercato.

var arg: Dictionary = {}

const SEZIONI := [["offerte", "Cavalli"], ["vendi", "Vendi"], ["scorte", "Scorte"]]
const RITRATTO := Vector2(112, 100)
const ORDINE_SCORTE := ["fieno", "avena", "carote", "mele", "zollette"]
const PACCO := 5

var _sezione := "offerte"
var _soldi: Label
var _tasti_sezione := {}
var _contenuto: VBoxContainer
var _scorri: ScrollContainer
var _messaggio: Label
var _offerte: Array = []
var _da_confermare := -1


func _ready() -> void:
	if String(arg.get("sezione", "")) in ["offerte", "vendi", "scorte"]:
		_sezione = String(arg.sezione)
	var oggi := Gioco.oggi()
	_offerte = MercatoLogica.offerte(Gioco.rng("mercato"), oggi)
	_stato()
	Stile.sfondo(self)
	var v := Stile.colonna(self)
	v.add_child(ScuderiaUi.intestazione("Mercato", "hub"))
	_soldi = Stile.etichetta("", Stile.DIM_PICCOLO, Stile.CUOIO)
	_soldi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_soldi)
	var schede := HBoxContainer.new()
	schede.add_theme_constant_override("separation", 6)
	v.add_child(schede)
	for s in SEZIONI:
		var t := Stile.tasto(s[1], false)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nome: String = s[0]
		t.pressed.connect(func(): _mostra(nome))
		_tasti_sezione[nome] = t
		schede.add_child(t)
	_scorri = ScrollContainer.new()
	_scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_scorri)
	_contenuto = VBoxContainer.new()
	_contenuto.add_theme_constant_override("separation", 10)
	_scorri.add_child(ScuderiaUi.con_spazio_barra(_contenuto))
	_messaggio = Stile.etichetta("", 15, Stile.CUOIO)
	_messaggio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_messaggio.custom_minimum_size = Vector2(0, 40)
	v.add_child(_messaggio)
	_mostra(_sezione)


func _stato() -> Dictionary:
	var st: Dictionary = Gioco.s.get_or_add("mercato", {"giorno": Gioco.oggi(), "comprate": []})
	return MercatoLogica.stato_del_giorno(st, Gioco.oggi())


func _mostra(sezione: String) -> void:
	_sezione = sezione
	_da_confermare = -1
	_di("")
	_ricostruisci()
	_scorri.scroll_vertical = 0


func _ricostruisci() -> void:
	_soldi.text = "%s monete  ·  giorno %d" % [SchedaCavallo.monete(Gioco.soldi()), Gioco.oggi()]
	for nome in _tasti_sezione:
		var t: Button = _tasti_sezione[nome]
		var attivo: bool = nome == _sezione
		var fondo := Stile.VERDE if attivo else Stile.CARTA_SCURA
		for stato in ["normal", "hover", "pressed"]:
			var sb := t.get_theme_stylebox(stato) as StyleBoxFlat
			if sb:
				sb.bg_color = fondo if stato == "normal" else (fondo.lightened(0.08) if stato == "hover" else fondo.darkened(0.15))
		for col in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			t.add_theme_color_override(col, Stile.CARTA if attivo else Stile.INCHIOSTRO)
	for f in _contenuto.get_children():
		f.queue_free()
	match _sezione:
		"offerte":
			_costruisci_offerte()
		"vendi":
			_costruisci_vendita()
		"scorte":
			_costruisci_scorte()


func _di(testo: String, errore: bool = false) -> void:
	_messaggio.text = testo
	_messaggio.add_theme_color_override("font_color", Stile.ROSSO if errore else Stile.CUOIO)


# ---------------------------------------------------------------- carte dei cavalli

func _carta(c: Dictionary, riga_extra: String, tasto: Button) -> PanelContainer:
	var oggi := Gioco.oggi()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ScuderiaUi.fondo_carta())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	var rit := ScuderiaRitratto.new(c, oggi, RITRATTO)
	rit.scala_max = 0.4
	h.add_child(rit)
	var d := VBoxContainer.new()
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d.add_theme_constant_override("separation", 2)
	h.add_child(d)
	var testa := HBoxContainer.new()
	d.add_child(testa)
	var nome := Stile.etichetta(String(c.nome), 20)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.clip_text = true
	testa.add_child(nome)
	for b in SchedaCavallo.badge(c, oggi):
		var cc := CenterContainer.new()
		cc.add_child(ScuderiaUi.badge(b, Stile.CUOIO if b == "gravida" else Stile.VERDE))
		testa.add_child(cc)
	d.add_child(Stile.etichetta(SchedaCavallo.riga(c, oggi), 12))
	d.add_child(Stile.etichetta(String(Cavallo.mantello(c, oggi).nome), 13, Stile.CUOIO))
	d.add_child(Stile.etichetta(riga_extra, 12))
	v.add_child(tasto)
	return p


func _riga_stats(c: Dictionary) -> String:
	var s: Dictionary = c.stats
	return "Vel %d · Res %d · Salto %d · Agi %d · Car %d · Pot. %d" % [int(s.velocita), int(s.resistenza),
		int(s.salto), int(s.agilita), int(s.carattere), int(c.potenziale)]


# ---------------------------------------------------------------- offerte

func _costruisci_offerte() -> void:
	var st := _stato()
	var oggi := Gioco.oggi()
	var mostrate := 0
	for i in _offerte.size():
		if MercatoLogica.comprata(st, i):
			continue
		var c: Dictionary = _offerte[i]
		var prezzo := MercatoLogica.prezzo_acquisto(c, oggi)
		var basta := prezzo <= Gioco.soldi()
		var t := Stile.tasto(("Compra · %s monete" if basta else "%s monete · non bastano") % SchedaCavallo.monete(prezzo), basta)
		if not basta:
			ScuderiaUi.su_carta(t)
		var indice := i
		t.pressed.connect(func(): _compra(indice))
		_contenuto.add_child(_carta(c, _riga_stats(c), t))
		mostrate += 1
	if mostrate == 0:
		_contenuto.add_child(Stile.etichetta("Per oggi il mercato è vuoto: domani arrivano nuovi cavalli."))


func _compra(i: int) -> void:
	var st := _stato()
	if MercatoLogica.comprata(st, i) or i >= _offerte.size():
		return
	var c: Dictionary = _offerte[i]
	var prezzo := MercatoLogica.prezzo_acquisto(c, Gioco.oggi())
	if not Gioco.spendi(prezzo):
		_di("Non bastano le monete: servono %s." % SchedaCavallo.monete(prezzo), true)
		return
	st.comprate.append(i)
	Gioco.aggiungi_cavallo(c.duplicate(true))
	Gioco.salva()
	_ricostruisci()
	_di("%s entra nella tua scuderia." % c.nome)


# ---------------------------------------------------------------- vendita

func _costruisci_vendita() -> void:
	var oggi := Gioco.oggi()
	var cavalli := Gioco.cavalli()
	for c in cavalli:
		var id := int(c.id)
		var prezzo := MercatoLogica.prezzo_vendita(c, oggi)
		var no := MercatoLogica.motivo_no_vendita(cavalli, id)
		var testo := "Vendi · %s monete" % SchedaCavallo.monete(prezzo)
		if no != "":
			testo = "Unico cavallo: non si vende"
		elif id == _da_confermare:
			testo = "Tocca ancora per vendere · %s" % SchedaCavallo.monete(prezzo)
		var t := Stile.tasto(testo, id == _da_confermare)
		if no != "":
			ScuderiaUi.su_carta(t).modulate.a = 0.7
		elif id != _da_confermare:
			ScuderiaUi.su_carta(t)
		if id == _da_confermare:
			for stato in ["normal", "hover", "pressed"]:
				var sb := t.get_theme_stylebox(stato) as StyleBoxFlat
				if sb:
					sb.bg_color = Stile.ROSSO
		t.pressed.connect(func(): _vendi(id))
		var extra := "Vittorie %d su %d gare · legame %d" % [int(c.get("vittorie", 0)), int(c.get("gare", 0)), int(c.get("legame", 0))]
		_contenuto.add_child(_carta(c, extra, t))


func _vendi(id: int) -> void:
	var no := MercatoLogica.motivo_no_vendita(Gioco.cavalli(), id)
	if no != "":
		_di(no, true)
		return
	var c: Dictionary = Gioco.cavallo(id)
	if _da_confermare != id:
		_da_confermare = id
		var avviso := MercatoLogica.avviso_vendita(c)
		_ricostruisci()
		_di(avviso if avviso != "" else "Sicuro? Tocca di nuovo per vendere %s." % c.nome, avviso != "")
		return
	var prezzo := MercatoLogica.prezzo_vendita(c, Gioco.oggi())
	Gioco.rimuovi_cavallo(id)
	Gioco.guadagna(prezzo)
	Gioco.salva()
	_da_confermare = -1
	_ricostruisci()
	_di("%s è stato venduto per %s monete." % [c.nome, SchedaCavallo.monete(prezzo)])


# ---------------------------------------------------------------- scorte

func _costruisci_scorte() -> void:
	for k in ORDINE_SCORTE:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", ScuderiaUi.fondo_carta())
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		p.add_child(v)
		var testa := HBoxContainer.new()
		v.add_child(testa)
		var nome := Stile.etichetta(MercatoLogica.NOMI_SCORTE[k], 20)
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		testa.add_child(nome)
		var hai := Stile.etichetta("ne hai %d" % Gioco.scorta(k), 15, Stile.CUOIO)
		hai.autowrap_mode = TextServer.AUTOWRAP_OFF
		testa.add_child(hai)
		v.add_child(Stile.etichetta("%s · %d monete l'una" % [MercatoLogica.DESCR_SCORTE[k], int(MercatoLogica.PREZZI_SCORTE[k])], 13))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		v.add_child(h)
		for n in [1, PACCO]:
			var t := Stile.tasto("+%d · %d" % [n, MercatoLogica.costo_scorta(k, n)], n == PACCO)
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if n != PACCO:
				ScuderiaUi.su_carta(t)
			var cosa: String = k
			var quante: int = n
			t.pressed.connect(func(): _compra_scorta(cosa, quante))
			h.add_child(t)
		_contenuto.add_child(p)


func _compra_scorta(cosa: String, quante: int) -> void:
	var costo := MercatoLogica.costo_scorta(cosa, quante)
	if not Gioco.spendi(costo):
		_di("Non bastano le monete.", true)
		return
	Gioco.aggiungi_scorta(cosa, quante)
	Gioco.salva()
	var y := _scorri.scroll_vertical
	_ricostruisci()
	_di("+%d %s nel magazzino." % [quante, String(MercatoLogica.NOMI_SCORTE[cosa]).to_lower()])
	await get_tree().process_frame
	_scorri.scroll_vertical = y
