extends Control
## Menu delle passeggiate: scelta del cavallo e del sentiero, album dei panorami e dei selvatici incontrati.

var arg: Dictionary = {}

## Le miniature mostrano la scena della passeggiata tra queste quote (pixel del paesaggio a grandezza piena).
const MINI_ALTEZZA_SCENA := 440.0
const MINI_Y_TERRA := 400.0
const MINI_Y_ORIZZONTE := 220.0

var _montabili: Array = []
var _scelto := 0
var _scheda := "sentieri"
var _contenuto: VBoxContainer
var _tasti_schede: HBoxContainer


func _ready() -> void:
	Stile.sfondo(self)
	var v := Stile.colonna(self)
	var testa := HBoxContainer.new()
	testa.add_theme_constant_override("separation", 10)
	v.add_child(testa)
	var indietro := Stile.tasto("‹", false)
	indietro.custom_minimum_size = Vector2(52, 52)
	indietro.pressed.connect(func(): Gioco.apri("hub"))
	testa.add_child(indietro)
	var tit := Stile.titolo("Passeggiate")
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testa.add_child(tit)
	var spazio := Control.new()
	spazio.custom_minimum_size = Vector2(52, 0)
	testa.add_child(spazio)
	_tasti_schede = HBoxContainer.new()
	_tasti_schede.add_theme_constant_override("separation", 8)
	v.add_child(_tasti_schede)
	var scorri := ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scorri)
	_contenuto = VBoxContainer.new()
	_contenuto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contenuto.add_theme_constant_override("separation", 12)
	scorri.add_child(_contenuto)
	for c in Gioco.cavalli():
		if Cavallo.montabile(c, Gioco.oggi()):
			_montabili.append(c)
	var pronto := Sentieri.primo_montabile(_montabili, Gioco.oggi())
	_scelto = maxi(0, _montabili.find(pronto))
	if arg.has("id"):
		for i in _montabili.size():
			if int(_montabili[i].id) == int(arg.id):
				_scelto = i
	_scheda = String(arg.get("scheda", "sentieri"))
	_argomenti_di_prova()
	_ricostruisci()


func _argomenti_di_prova() -> void:
	## Solo per le prove da riga di comando: --scheda=album, --album-pieno (album d'esempio, in memoria).
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--scheda="):
			_scheda = x.trim_prefix("--scheda=")
		elif x == "--album-pieno" and not Gioco.salvataggio_attivo:
			var st := EsitoPasseggiata.stato(Gioco.s)
			var i := 0
			for p in EsitoPasseggiata.tutti_i_panorami():
				if i % 3 != 2:
					st.panorami[p.id] = 1 + i
				i += 1
			EsitoPasseggiata.registra_selvatico(st, "grullo", "montagna", 3, "in scuderia")
			EsitoPasseggiata.registra_selvatico(st, "perlino", "spiaggia", 5, "fuggito")


func _ricostruisci() -> void:
	for t in _tasti_schede.get_children():
		t.queue_free()
	for d in [["sentieri", "Sentieri"], ["album", "Album"]]:
		var t := Stile.tasto(d[1], _scheda == d[0])
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var id: String = d[0]
		t.pressed.connect(func():
			_scheda = id
			_ricostruisci())
		_tasti_schede.add_child(t)
	for f in _contenuto.get_children():
		f.queue_free()
	if _scheda == "album":
		_album()
	else:
		_sentieri()


func _cavallo() -> Dictionary:
	return _montabili[_scelto] if _scelto < _montabili.size() else {}


# ---------------------------------------------------------------- sentieri

func _sentieri() -> void:
	var c := _cavallo()
	_contenuto.add_child(_scheda_cavallo(c))
	for sid in Sentieri.ORDINE:
		_contenuto.add_child(_scheda_sentiero(sid, c))


func _scheda_cavallo(c: Dictionary) -> Control:
	var pan := Stile.pannello()
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 8)
	pan.add_child(riga)
	var meno := Stile.tasto("‹", false)
	meno.custom_minimum_size = Vector2(48, 52)
	meno.disabled = _montabili.size() < 2
	meno.pressed.connect(func(): _cambia_cavallo(-1))
	riga.add_child(meno)
	var testi := VBoxContainer.new()
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testi.add_theme_constant_override("separation", 2)
	riga.add_child(testi)
	if c.is_empty():
		testi.add_child(Stile.etichetta("Nessun cavallo da sella (servono 3 anni).", Stile.DIM_PICCOLO))
	else:
		var nome := Stile.etichetta(String(c.nome), Stile.DIM_TESTO)
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		testi.add_child(nome)
		var info := Stile.etichetta("%s · resistenza %d" % [String(c.razza), int(c.stats.resistenza)], Stile.DIM_PICCOLO, Stile.CUOIO)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		testi.add_child(info)
		var energia := int(c.bisogni.energia)
		testi.add_child(Stile.barra(energia, Stile.VERDE if energia >= Sentieri.ENERGIA_MINIMA else Stile.ROSSO))
		var stato := Sentieri.cavallo_pronto(c, Gioco.oggi())
		var s := Stile.etichetta("Energia %d · %s" % [energia, "pronto a uscire" if stato == "" else stato],
			Stile.DIM_PICCOLO, Stile.INCHIOSTRO if stato == "" else Stile.ROSSO)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		testi.add_child(s)
	var piu := Stile.tasto("›", false)
	piu.custom_minimum_size = Vector2(48, 52)
	piu.disabled = _montabili.size() < 2
	piu.pressed.connect(func(): _cambia_cavallo(1))
	riga.add_child(piu)
	return pan


func _cambia_cavallo(verso: int) -> void:
	if _montabili.is_empty():
		return
	_scelto = posmod(_scelto + verso, _montabili.size())
	_ricostruisci()


func _scheda_sentiero(sid: String, c: Dictionary) -> Control:
	var s: Dictionary = Sentieri.SENTIERI[sid]
	var pan := Stile.pannello()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pan.add_child(v)
	var motivo := Sentieri.requisito(sid, c, Gioco.oggi()) if not c.is_empty() else "Nessun cavallo"
	var mini := _miniatura(sid, "giorno", "", 104.0)
	if motivo != "":
		mini.modulate = Color(0.75, 0.72, 0.68)
	v.add_child(mini)
	var riga := HBoxContainer.new()
	v.add_child(riga)
	var nome := Stile.etichetta(String(s.titolo), Stile.DIM_TESTO)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(nome)
	var durata := Stile.etichetta(Sentieri.testo_durata(sid), Stile.DIM_PICCOLO, Stile.CUOIO)
	durata.autowrap_mode = TextServer.AUTOWRAP_OFF
	riga.add_child(durata)
	v.add_child(Stile.etichetta(String(s.descr), Stile.DIM_PICCOLO))
	var selv := "più frequenti" if Selvatici.probabilita(sid) >= 0.15 else "rari"
	v.add_child(Stile.etichetta("Puoi trovare: %s. Cavalli selvatici: %s." % [String(s.trovi).to_lower(), selv],
		Stile.DIM_PICCOLO, Stile.CUOIO))
	var pronto := Sentieri.cavallo_pronto(c, Gioco.oggi())
	var t: Button
	if motivo != "":
		t = Stile.tasto("Bloccato: " + motivo.to_lower() if motivo.begins_with("Si apre") else motivo, false)
		t.disabled = true
	elif pronto != "":
		t = Stile.tasto(pronto, false)
		t.disabled = true
	else:
		t = Stile.tasto("Parti con %s" % String(c.nome))
		var id := int(c.id)
		t.pressed.connect(func(): Gioco.apri("passeggiata", {"id": id, "sentiero": sid}))
	t.clip_text = true
	v.add_child(t)
	return pan


func _miniatura(sid: String, ora: String, soggetto: String, alto: float) -> Control:
	## Riquadro con il paesaggio del sentiero (statico), eventualmente col soggetto di un panorama al centro.
	var box := Control.new()
	box.custom_minimum_size = Vector2(0, alto)
	box.clip_contents = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := PaesaggioSentiero.new()
	p.sentiero = sid
	p.ora = ora
	p.animato = false
	p.avanzamento = 60.0
	if soggetto != "":
		p.soggetti = [{"id": soggetto, "pos": 60.0}]
	box.add_child(p)
	box.resized.connect(func():
		var sc := box.size.y / MINI_ALTEZZA_SCENA
		p.scale = Vector2(sc, sc)
		p.position = Vector2.ZERO
		p.dimensione = Vector2(box.size.x / sc, MINI_ALTEZZA_SCENA)
		p.y_terra = MINI_Y_TERRA
		p.y_orizzonte = MINI_Y_ORIZZONTE
		p.x_riferimento = p.dimensione.x * 0.5
		p.queue_redraw())
	return box


# ---------------------------------------------------------------- album

func _album() -> void:
	var st := EsitoPasseggiata.stato(Gioco.s)
	var foto: Dictionary = st.panorami
	var tutti := EsitoPasseggiata.tutti_i_panorami()
	_contenuto.add_child(Stile.etichetta("Panorami fotografati: %d su %d" % [foto.size(), tutti.size()], Stile.DIM_TESTO))
	var griglia := GridContainer.new()
	griglia.columns = 2
	griglia.add_theme_constant_override("h_separation", 10)
	griglia.add_theme_constant_override("v_separation", 10)
	_contenuto.add_child(griglia)
	for p in tutti:
		griglia.add_child(_carta_panorama(p, foto))
	_contenuto.add_child(HSeparator.new())
	var incontri: Array = st.selvatici
	_contenuto.add_child(Stile.etichetta("Cavalli selvatici incontrati: %d" % incontri.size(), Stile.DIM_TESTO))
	if incontri.is_empty():
		_contenuto.add_child(Stile.etichetta("Nessun incontro, per ora. Sono rari ovunque, un po' meno in Montagna; " +
			"quando ne vedi uno resta al passo per avvicinarlo.", Stile.DIM_PICCOLO, Stile.CUOIO))
	for i in range(incontri.size() - 1, -1, -1):
		var inc: Dictionary = incontri[i]
		var esito: String = {"avvicinato": "avvicinato", "fuggito": "fuggito", "in scuderia": "ora in scuderia"}.get(String(inc.esito), String(inc.esito))
		var pan := Stile.pannello()
		pan.add_child(Stile.etichetta("%s\n%s · giorno %d · %s" % [String(inc.nome_mantello), Sentieri.nome(String(inc.sentiero)),
			int(inc.giorno), esito], Stile.DIM_PICCOLO))
		_contenuto.add_child(pan)
	_contenuto.add_child(Stile.etichetta("Passeggiate fatte: %d" % int(st.uscite), Stile.DIM_PICCOLO, Stile.CUOIO))


func _carta_panorama(p: Dictionary, foto: Dictionary) -> Control:
	var pan := Stile.pannello()
	pan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	pan.add_child(v)
	if foto.has(p.id):
		v.add_child(_miniatura(String(p.sentiero), "giorno", String(p.id), 96.0))
		v.add_child(Stile.etichetta(String(p.nome), Stile.DIM_PICCOLO))
		v.add_child(Stile.etichetta("giorno %d" % int(foto[p.id]), Stile.DIM_PICCOLO - 2, Stile.CUOIO))
	else:
		var vuoto := ColorRect.new()
		vuoto.color = Stile.CARTA.darkened(0.12)
		vuoto.custom_minimum_size = Vector2(0, 96)
		v.add_child(vuoto)
		var q := Stile.etichetta("?", Stile.DIM_TITOLO, Stile.CARTA)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		q.set_anchors_preset(Control.PRESET_FULL_RECT)
		vuoto.add_child(q)
		v.add_child(Stile.etichetta("Da scoprire", Stile.DIM_PICCOLO))
		v.add_child(Stile.etichetta(Sentieri.SENTIERI[p.sentiero].titolo, Stile.DIM_PICCOLO - 2, Stile.CUOIO))
	return pan
