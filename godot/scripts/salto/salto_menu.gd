extends Control
## Menu del salto ostacoli: scelta del cavallo (montabile, energia ≥ 20), categorie con quota, premi, sblocco e
## record personali, allenamento gratuito, aiuto "zona di battuta".

var arg: Dictionary = {}

const ALTEZZA_RITRATTO := 118
const SCALA_RITRATTO := 0.46

var _scelto := -1
var _contenuto: VBoxContainer


func _ready() -> void:
	Stile.sfondo(self)
	var v := Stile.colonna(self)
	var testa := HBoxContainer.new()
	testa.add_theme_constant_override("separation", 10)
	testa.add_child(SaltoUI.tasto_indietro(func(): Gioco.apri("hub")))
	var t := Stile.titolo("Salto ostacoli")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testa.add_child(t)
	var spazio := Control.new()
	spazio.custom_minimum_size = Vector2(52, 0)
	testa.add_child(spazio)
	v.add_child(testa)
	var scorri := ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scorri)
	_contenuto = VBoxContainer.new()
	_contenuto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contenuto.add_theme_constant_override("separation", 10)
	scorri.add_child(_contenuto)
	var st := _stato()
	_scelto = int(st.get("ultimo_cavallo", -1))
	if _cavallo().is_empty() or SaltoRegole.adatto(_cavallo(), Gioco.oggi()) != "":
		var adatti := _adatti()
		_scelto = int(adatti[0].id) if not adatti.is_empty() else -1
	_costruisci()


func _stato() -> Dictionary:
	return Gioco.s.get_or_add("salto", SaltoRegole.stato_predefinito())


func _adatti() -> Array:
	return Gioco.cavalli().filter(func(c): return SaltoRegole.adatto(c, Gioco.oggi()) == "")


func _cavallo() -> Dictionary:
	return Gioco.cavallo(_scelto) if _scelto >= 0 else {}


func _costruisci() -> void:
	for f in _contenuto.get_children():
		f.queue_free()
	_contenuto.add_child(Stile.etichetta("Monete: %d" % Gioco.soldi(), Stile.DIM_PICCOLO, Stile.CUOIO))
	_sezione_cavallo()
	_contenuto.add_child(_titoletto("Gare"))
	for i in SaltoRegole.CATEGORIE.size():
		_contenuto.add_child(_carta_categoria(i))
	_contenuto.add_child(_titoletto("Allenamento"))
	_contenuto.add_child(_carta_allenamento())
	_contenuto.add_child(_tasto_aiuto())


func _titoletto(testo: String) -> Label:
	return Stile.etichetta(testo.to_upper(), Stile.DIM_PICCOLO, Stile.VERDE)


# ---------------------------------------------------------------- cavallo

func _sezione_cavallo() -> void:
	_contenuto.add_child(_titoletto("Il tuo cavallo"))
	var adatti := _adatti()
	if adatti.is_empty():
		_contenuto.add_child(_nessuno_adatto())
		return
	if adatti.size() > 1:
		var scelte := HFlowContainer.new()
		scelte.add_theme_constant_override("h_separation", 8)
		scelte.add_theme_constant_override("v_separation", 8)
		for c in adatti:
			var b := Stile.tasto(String(c.nome), int(c.id) == _scelto)
			var id := int(c.id)
			b.pressed.connect(func(): _scegli(id))
			scelte.add_child(b)
		_contenuto.add_child(scelte)
	_contenuto.add_child(_carta_cavallo(_cavallo()))
	var non := _non_adatti()
	if non != "":
		_contenuto.add_child(Stile.etichetta(non, Stile.DIM_PICCOLO, Stile.CUOIO))


func _scegli(id: int) -> void:
	_scelto = id
	_stato().ultimo_cavallo = id
	_costruisci()


func _carta_cavallo(c: Dictionary) -> Control:
	var p := Stile.pannello()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	var palco := Control.new()
	palco.custom_minimum_size = Vector2(124, ALTEZZA_RITRATTO)
	palco.clip_contents = true
	h.add_child(palco)
	var vista := CavalloVista.new()
	vista.imposta(c, Gioco.oggi())
	vista.scale = Vector2(SCALA_RITRATTO, SCALA_RITRATTO)
	vista.position = Vector2(62, ALTEZZA_RITRATTO - 6)
	palco.add_child(vista)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(info)
	info.add_child(Stile.etichetta(String(c.nome), Stile.DIM_TESTO))
	info.add_child(Stile.etichetta("%s · %d anni" % [c.razza, int(Cavallo.eta_anni(c, Gioco.oggi()))], 12, Stile.CUOIO))
	var st: Dictionary = c.stats
	info.add_child(Stile.etichetta("Forma %d%% · Energia %d" % [int(round(Cavallo.forma(c) * 100)), int(c.bisogni.energia)], 13))
	info.add_child(Stile.barra(float(c.bisogni.energia), Stile.VERDE if int(c.bisogni.energia) >= 50 else Stile.ORO))
	info.add_child(Stile.etichetta("Salto %d · Agilità %d" % [int(st.salto), int(st.agilita)], 13))
	info.add_child(Stile.etichetta("Velocità %d · Carattere %d" % [int(st.velocita), int(st.carattere)], 13))
	info.add_child(Stile.etichetta("Gare %d · Vittorie %d" % [int(c.get("gare", 0)), int(c.get("vittorie", 0))], 12, Stile.CUOIO))
	return p


func _non_adatti() -> String:
	var righe := []
	for c in Gioco.cavalli():
		var motivo := SaltoRegole.adatto(c, Gioco.oggi())
		if motivo != "":
			righe.append("%s %s" % [c.nome, motivo])
	return "Non disponibili: " + "; ".join(righe) + "." if not righe.is_empty() else ""


func _nessuno_adatto() -> Control:
	var p := Stile.pannello()
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(Stile.etichetta("Nessun cavallo può gareggiare oggi.", Stile.DIM_TESTO, Stile.ROSSO))
	if Gioco.cavalli().is_empty():
		v.add_child(Stile.etichetta("Non hai cavalli: passa dal mercato.", Stile.DIM_PICCOLO))
	for c in Gioco.cavalli():
		v.add_child(Stile.etichetta("%s %s." % [c.nome, SaltoRegole.adatto(c, Gioco.oggi())], Stile.DIM_PICCOLO))
	v.add_child(Stile.etichetta("Serve un cavallo di almeno %d anni con energia %d o più: l'energia torna dormendo (Fine giornata), l'avena aiuta." %
		[int(Cavallo.ETA_MONTABILE), SaltoRegole.ENERGIA_MINIMA], Stile.DIM_PICCOLO, Stile.CUOIO))
	return p


# ---------------------------------------------------------------- categorie

func _carta_categoria(i: int) -> Control:
	var cat: Dictionary = SaltoRegole.CATEGORIE[i]
	var aperta := SaltoRegole.sbloccata(_stato(), i)
	var p := Stile.pannello()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 8)
	v.add_child(riga)
	var nomi := VBoxContainer.new()
	nomi.add_theme_constant_override("separation", 0)
	nomi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(nomi)
	nomi.add_child(Stile.etichetta(String(cat.nome), Stile.DIM_TESTO, Stile.INCHIOSTRO if aperta else Stile.CUOIO))
	nomi.add_child(Stile.etichetta("%d cm · %d ostacoli%s" % [int(cat.altezza), int(cat.ostacoli), _speciali(cat)], 12, Stile.CUOIO))
	var t := Stile.tasto("Iscriviti · %d" % int(cat.quota), aperta)
	t.custom_minimum_size = Vector2(140, Stile.TASTO_ALTEZZA)
	var cav := _cavallo()
	t.disabled = not aperta or cav.is_empty() or Gioco.soldi() < int(cat.quota)
	t.pressed.connect(func(): _iscriviti(cat))
	riga.add_child(t)
	var premi: Array = cat.premi
	v.add_child(Stile.etichetta("Premi %d / %d / %d" % [int(premi[0]), int(premi[1]), int(premi[2])], 13, Stile.INCHIOSTRO))
	if not aperta:
		v.add_child(Stile.etichetta("Si apre con un piazzamento (1°-3°) in %s." % SaltoRegole.CATEGORIE[i - 1].nome, 12, Stile.ROSSO))
	elif Gioco.soldi() < int(cat.quota):
		v.add_child(Stile.etichetta("Non hai abbastanza monete per la quota.", 12, Stile.ROSSO))
	var rec := _testo_record(SaltoRegole.record(_stato(), cat.id))
	if rec != "":
		v.add_child(Stile.etichetta(rec, 12, Stile.VERDE))
	return p


func _speciali(cat: Dictionary) -> String:
	var parti := []
	for comb in cat.combinazioni:
		parti.append("gabbia tripla" if comb == "tripla" else "gabbia doppia")
	if cat.triplice:
		parti.append("triplice")
	if int(cat.riviera) > 0:
		parti.append("riviera")
	if not cat.zona:
		parti.append("senza zona di battuta")
	return "" if parti.is_empty() else " · " + ", ".join(parti)


func _testo_record(r: Dictionary) -> String:
	if r.is_empty():
		return ""
	var parti := ["Record: %d gare" % int(r.get("gare", 0))]
	if int(r.get("piazzamento", 0)) > 0:
		parti.append("miglior piazzamento %d°" % int(r.piazzamento))
	if int(r.get("vittorie", 0)) > 0:
		parti.append("%d vittorie" % int(r.vittorie))
	if float(r.get("tempo_netto", 0.0)) > 0.0:
		parti.append("netto più veloce %s s" % SaltoRegole.testo_tempo(float(r.tempo_netto)))
	return " · ".join(parti)


func _iscriviti(cat: Dictionary) -> void:
	var c := _cavallo()
	if c.is_empty() or not Gioco.spendi(int(cat.quota)):
		return
	_stato().ultimo_cavallo = int(c.id)
	Gioco.salva()
	Gioco.apri("salto_gara", {"id": int(c.id), "gara": cat.id})


func _carta_allenamento() -> Control:
	var p := Stile.pannello()
	var v := VBoxContainer.new()
	p.add_child(v)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 8)
	v.add_child(riga)
	var testo := Stile.etichetta("Percorso a %d cm, gratis e senza rivali. Salto +1-2, energia −%d." %
		[int(SaltoRegole.ALLENAMENTO.altezza), SaltoRegole.ENERGIA_ALLENAMENTO], 13)
	testo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(testo)
	var t := Stile.tasto("Allenati")
	t.custom_minimum_size = Vector2(120, Stile.TASTO_ALTEZZA)
	t.disabled = _cavallo().is_empty()
	t.pressed.connect(func(): Gioco.apri("salto_gara", {"id": _scelto, "gara": SaltoRegole.ALLENAMENTO.id}))
	riga.add_child(t)
	return p


func _tasto_aiuto() -> Control:
	var aiuto := bool(_stato().get("aiuto_zona", true))
	var t := Stile.tasto("Zona di battuta: %s" % ("visibile" if aiuto else "nascosta"), false)
	t.pressed.connect(func():
		_stato().aiuto_zona = not aiuto
		Gioco.salva()
		_costruisci())
	var v := VBoxContainer.new()
	v.add_child(t)
	v.add_child(Stile.etichetta("La zona chiara a terra indica dove staccare. In C 135 e Gran Premio non c'è mai.", 12, Stile.CUOIO))
	return v
