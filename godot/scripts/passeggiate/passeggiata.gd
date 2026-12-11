extends Control
## Passeggiata: vista di lato, paesaggio in parallasse, il cavallo al 35% della larghezza.
## arg {id, sentiero}; senza arg: primo cavallo montabile, Bosco.
## Argomenti di prova (dopo `--`): --sentiero=lago --ora=tramonto --bot --selvatico --andatura=galoppo
##   --ramo=1 --veloce=4 (tempo accelerato) --parti-da=200 (metri)

var arg: Dictionary = {}

const X_CAVALLO := 0.35
const Y_ORIZZONTE := 0.50
const Y_TERRA := 0.71
const SCALA_CAVALLO := 0.72
const ACCELERAZIONE := 6.0         ## m/s² nel cambio d'andatura
const SPAVENTO := 0.9              ## secondi fermo dopo un inciampo
const SALTO_ALTEZZA := 62.0
const AVVISO_RAMO := 22.0          ## metri
const AVVISO_BIVIO := 42.0
const APPARE_SELVATICO := 12.0
const RAGGIO_TOCCO := 36.0
const Y_OGGETTI := 92.0            ## pixel sopra il terreno
const MARGINE_FOTO := 40.0
const DURATA_SCRITTE := 1.5        ## secondi delle scritte fluttuanti ("+1 mela")
const DIM_SCRITTE := 22

var _cav: Dictionary = {}
var _sid := "bosco"
var _percorso: Dictionary = {}
var _eventi: Array = []
var _lung := 420.0
var _dist := 0.0
var _vel := 0.0
var _andatura := "passo"
var _spavento := 0.0
var _secondi := {"passo": 0.0, "trotto": 0.0, "galoppo": 0.0}
var _raccolti := {"mela": 0, "carota": 0, "ferro": 0, "fiore": 0}
var _umore_delta := 0
var _inciampi := 0
var _salti := 0
var _tronchi := 0
var _foto: Array = []
var _foto_nuove: Array = []
var _scelte: Array = []
var _salto := {}                   ## {t, durata} mentre è in aria
var _tronco_prenotato: Dictionary = {}
var _bivio: Dictionary = {}        ## bivio in vista, non ancora deciso
var _panorama: Dictionary = {}     ## panorama fotografabile adesso
var _selv: Dictionary = {}         ## {ev, stato, cavallo, vista}
var _finito := false
var _galleggianti: Array = []
var _prova := {}
var _st: Dictionary = {}
var _tempo := 0.0

var _fondo: PaesaggioSentiero
var _davanti: PaesaggioSentiero
var _dietro: Node2D
var _sopra: Node2D
var _vista: CavalloVista
var _barra: ProgressBar
var _titolo: Label
var _conti: Label
var _msg: Label
var _azioni: HBoxContainer
var _riga_andature: HBoxContainer
var _azioni_chiave := ""


func _ready() -> void:
	_prova = _leggi_prova()
	_st = EsitoPasseggiata.stato(Gioco.s)
	_scegli_cavallo_e_sentiero()
	if _cav.is_empty():
		_senza_cavallo()
		return
	var opz := {"niente_selvatico": EsitoPasseggiata.gia_incontrato_oggi(_st, _sid, Gioco.oggi()),
		"forza_selvatico": _prova.has("selvatico")}
	if _prova.has("selvatico"):
		opz.niente_selvatico = false
	_percorso = Sentieri.genera(_sid, Gioco.rng("passeggiata_" + _sid), opz)
	_eventi = _percorso.eventi.duplicate()
	_lung = float(_percorso.lunghezza)
	if _prova.has("ora"):
		_percorso.ora = String(_prova.ora)
	if _prova.has("parti-da"):
		_dist = clampf(float(_prova["parti-da"]), 0.0, _lung - 5.0)
		for ev in _eventi:
			if float(ev.pos) < _dist - 2.0:
				ev["fatto"] = true
	if _prova.has("veloce"):
		Engine.time_scale = clampf(float(_prova.veloce), 0.1, 30.0)
	_costruisci_scena()
	_costruisci_interfaccia()
	_imposta_andatura(String(_prova.get("andatura", "trotto")) if _prova.has("bot") else "passo")
	_msg.text = "%s, %s. Tocca gli oggetti per raccoglierli." % [Sentieri.SENTIERI[_sid].titolo, _testo_ora()]


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _leggi_prova() -> Dictionary:
	var a := {}
	for x in OS.get_cmdline_user_args():
		var p := x.trim_prefix("--").split("=", true, 1)
		a[p[0]] = p[1] if p.size() > 1 else "1"
	return a


func _scegli_cavallo_e_sentiero() -> void:
	_sid = String(arg.get("sentiero", _prova.get("sentiero", "bosco")))
	if not Sentieri.SENTIERI.has(_sid):
		_sid = "bosco"
	if arg.has("id"):
		_cav = Gioco.cavallo(int(arg.id))
	if _cav.is_empty():
		_cav = Sentieri.primo_montabile(Gioco.cavalli(), Gioco.oggi())


func _testo_ora() -> String:
	return {"alba": "all'alba", "giorno": "in pieno giorno", "tramonto": "al tramonto"}.get(String(_percorso.ora), "")


# ---------------------------------------------------------------- costruzione

func _costruisci_scena() -> void:
	_fondo = _nuovo_paesaggio("fondo")
	for ev in _eventi:
		if String(ev.tipo) == "panorama":
			_fondo.soggetti.append({"id": ev.id, "pos": float(ev.pos)})
	_dietro = Node2D.new()
	_dietro.draw.connect(_disegna_dietro)
	add_child(_dietro)
	_vista = CavalloVista.new()
	_vista.imposta(_cav, Gioco.oggi())
	_vista.scale = Vector2(SCALA_CAVALLO, SCALA_CAVALLO)
	var luce: Color = PaesaggioSentiero.ORE[_percorso.ora].luce
	_vista.modulate = luce.lerp(Color.WHITE, 0.45)
	add_child(_vista)
	_davanti = _nuovo_paesaggio("davanti")
	_sopra = Node2D.new()
	_sopra.draw.connect(_disegna_sopra)
	add_child(_sopra)
	resized.connect(_disponi)
	_disponi()


func _nuovo_paesaggio(piano: String) -> PaesaggioSentiero:
	var p := PaesaggioSentiero.new()
	p.sentiero = _sid
	p.ora = String(_percorso.ora)
	p.piano = piano
	add_child(p)
	return p


func _disponi() -> void:
	var s := size if size.x > 0.0 else Vector2(390, 844)
	for p in [_fondo, _davanti]:
		p.dimensione = s
		p.y_orizzonte = s.y * Y_ORIZZONTE
		p.y_terra = s.y * Y_TERRA
		p.x_riferimento = s.x * X_CAVALLO
		p.avanzamento = _dist
	_vista.position = Vector2(s.x * X_CAVALLO, s.y * Y_TERRA)


func _costruisci_interfaccia() -> void:
	# in alto: indietro, titolo, conti, avanzamento
	var alto := Stile.pannello()
	alto.set_anchors_preset(Control.PRESET_TOP_WIDE)
	alto.offset_left = 10
	alto.offset_right = -10
	alto.offset_top = 40
	alto.modulate = Color(1, 1, 1, 0.94)
	add_child(alto)
	var va := VBoxContainer.new()
	va.add_theme_constant_override("separation", 6)
	alto.add_child(va)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 10)
	va.add_child(riga)
	var indietro := Stile.tasto("‹", false)
	indietro.custom_minimum_size = Vector2(52, 52)
	indietro.pressed.connect(_indietro)
	riga.add_child(indietro)
	var testi := VBoxContainer.new()
	testi.add_theme_constant_override("separation", 0)
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(testi)
	_titolo = Stile.etichetta("%s · %s" % [Sentieri.nome(_sid), String(_cav.nome)], Stile.DIM_TESTO)
	testi.add_child(_titolo)
	_conti = Stile.etichetta("", Stile.DIM_PICCOLO, Stile.CUOIO)
	testi.add_child(_conti)
	_barra = Stile.barra(0.0)
	va.add_child(_barra)
	# in basso: messaggio, azioni del momento, andature
	var basso := Stile.pannello()
	basso.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	basso.offset_left = 10
	basso.offset_right = -10
	basso.offset_bottom = -22
	basso.grow_vertical = Control.GROW_DIRECTION_BEGIN
	basso.modulate = Color(1, 1, 1, 0.95)
	add_child(basso)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	basso.add_child(vb)
	_msg = Stile.etichetta("", Stile.DIM_PICCOLO)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.custom_minimum_size = Vector2(0, 38)
	_msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vb.add_child(_msg)
	_azioni = HBoxContainer.new()
	_azioni.add_theme_constant_override("separation", 8)
	_azioni.custom_minimum_size = Vector2(0, Stile.TASTO_ALTEZZA)
	vb.add_child(_azioni)
	_riga_andature = HBoxContainer.new()
	_riga_andature.add_theme_constant_override("separation", 8)
	vb.add_child(_riga_andature)
	_aggiorna_conti()


func _senza_cavallo() -> void:
	Stile.sfondo(self)
	var v := Stile.colonna(self)
	v.add_child(Stile.titolo("Passeggiata"))
	v.add_child(Stile.etichetta("Nessun cavallo può uscire: servono almeno 3 anni d'età."))
	var t := Stile.tasto("Torna ai sentieri")
	t.pressed.connect(func(): Gioco.apri("passeggiate"))
	v.add_child(t)


func _imposta_andatura(a: String) -> void:
	_andatura = a
	for figlio in _riga_andature.get_children():
		figlio.queue_free()
	for nome in Sentieri.ANDATURE:
		var t := Stile.tasto(Sentieri.NOMI_ANDATURE[nome], nome == a)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.custom_minimum_size = Vector2(0, 56)
		var n: String = nome
		t.pressed.connect(func():
			if not _finito and _andatura != n:
				_imposta_andatura(n))
		_riga_andature.add_child(t)


func _mostra_azioni(chiave: String, tasti: Array) -> void:
	## tasti: [[testo, Callable], ...]. Ricostruisce solo se cambia la chiave.
	if chiave == _azioni_chiave:
		return
	_azioni_chiave = chiave
	for figlio in _azioni.get_children():
		figlio.queue_free()
	for d in tasti:
		var t := Stile.tasto(String(d[0]), true)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.clip_text = true
		t.add_theme_font_size_override("font_size", Stile.DIM_PICCOLO + 1)
		var f: Callable = d[1]
		t.pressed.connect(func(): f.call())
		_azioni.add_child(t)


# ---------------------------------------------------------------- tempo

func _process(delta: float) -> void:
	if _cav.is_empty():
		return
	_tempo += delta
	_aggiorna_galleggianti(delta)
	if _finito:
		_anima_selvatico(delta)
		_dietro.queue_redraw()
		_sopra.queue_redraw()
		return
	if _prova.has("bot"):
		_bot()
	if _spavento > 0.0:
		_spavento -= delta
	var eff := _andatura_effettiva()
	_vel = move_toward(_vel, float(Sentieri.VELOCITA[eff]), ACCELERAZIONE * delta)
	_dist += _vel * delta
	if _secondi.has(eff):
		_secondi[eff] = float(_secondi[eff]) + delta
	_vista.imposta_andatura(eff if _vel > 0.3 or eff == "fermo" else "fermo")
	_aggiorna_salto(delta)
	_controlla_eventi()
	_aggiorna_selvatico(delta)
	_anima_selvatico(delta)
	_fondo.avanzamento = _dist
	_davanti.avanzamento = _dist
	_barra.value = 100.0 * _dist / _lung
	_dietro.queue_redraw()
	_sopra.queue_redraw()
	if _dist >= _lung:
		_fine(false)


func _andatura_effettiva() -> String:
	return "fermo" if _spavento > 0.0 else _andatura


func _distanza(ev: Dictionary) -> float:
	return float(ev.pos) - _dist


func _x(ev: Dictionary) -> float:
	return _fondo.x_riferimento + _distanza(ev) * PaesaggioSentiero.PX_M


# ---------------------------------------------------------------- eventi

func _controlla_eventi() -> void:
	var avviso := ""
	var bivio_vicino: Dictionary = {}
	var pano_vicino: Dictionary = {}
	for ev in _eventi.duplicate():
		if bool(ev.get("fatto", false)):
			continue
		var d := _distanza(ev)
		match String(ev.tipo):
			"tronco":
				if d < Sentieri.TRONCO_URTO:
					_passa_tronco(ev)
				elif _x(ev) < size.x - 10.0 and not bool(ev.get("saltato", false)):
					avviso = "Un tronco! Tocca per saltare."
			"ramo":
				if d < 0.5:
					_passa_ramo(ev)
				elif d < AVVISO_RAMO:
					avviso = "Ramo basso: rallenta al passo."
			"bivio":
				if d < 0.0:
					_scegli_ramo(ev, 0)
				elif d < AVVISO_BIVIO:
					bivio_vicino = ev
			"panorama":
				var xs := _fondo.x_soggetto(float(ev.pos))
				if xs < MARGINE_FOTO * 0.5:
					ev.fatto = true
				elif xs < size.x * 0.82 and not ev.id in _foto:
					pano_vicino = ev
			"selvatico":
				if d < APPARE_SELVATICO:
					ev.fatto = true
					_inizia_selvatico(ev)
			_:
				if d < -9.0:
					ev.fatto = true
	if _tronco_prenotato.is_empty() == false and _salto.is_empty():
		var d := _distanza(_tronco_prenotato)
		if d <= _decollo():
			_salta()
	_bivio = bivio_vicino
	_panorama = pano_vicino
	if not _bivio.is_empty():
		var o: Array = _bivio.opzioni
		_mostra_azioni("bivio%d" % int(_bivio.pos), [
			["‹ %s" % o[0].nome, func(): _scegli_ramo(_bivio, 0)],
			["%s ›" % o[1].nome, func(): _scegli_ramo(_bivio, 1)]])
		avviso = "Bivio: %s (%s) o %s (%s)?" % [o[0].nome, o[0].descr, o[1].nome, o[1].descr]
	elif not _panorama.is_empty():
		_mostra_azioni("foto" + String(_panorama.id), [["Fotografa: %s" % _panorama.nome, _fotografa]])
		if avviso == "":
			avviso = "Punto panoramico!"
	else:
		_mostra_azioni("", [])
	if not _selv.is_empty() and String(_selv.stato.esito) == "":
		avviso = "Selvatico: resta al passo per avvicinarlo (%d%%)" % int(100.0 * Selvatici.progresso(_selv.stato))
	if avviso != "":
		_msg.text = avviso


func _passa_tronco(ev: Dictionary) -> void:
	ev.fatto = true
	_tronchi += 1
	if bool(ev.get("saltato", false)):
		_salti += 1
		_galleggia("Salto pulito", Stile.VERDE.lightened(0.5))
		_msg.text = "Bel salto."
		if is_same(_tronco_prenotato, ev):
			_tronco_prenotato = {}
		return
	_inciampi += 1
	_umore_delta += EsitoPasseggiata.UMORE_INCIAMPO
	_spavento = SPAVENTO
	_vel = 0.0
	if _andatura != "passo":
		_imposta_andatura("passo")
	_galleggia("%d umore" % EsitoPasseggiata.UMORE_INCIAMPO, Stile.ROSSO.lightened(0.3))
	_msg.text = "Inciampo! %s si è spaventat%s." % [String(_cav.nome), "a" if String(_cav.sesso) == "F" else "o"]


func _passa_ramo(ev: Dictionary) -> void:
	ev.fatto = true
	if Sentieri.ramo_ok(_andatura_effettiva()):
		_msg.text = "Sotto il ramo, con calma."
		return
	_umore_delta += EsitoPasseggiata.UMORE_RAMO
	_galleggia("%d umore" % EsitoPasseggiata.UMORE_RAMO, Stile.ROSSO.lightened(0.3))
	_msg.text = "Il ramo vi ha frustati: sotto i rami si va al passo."


func _scegli_ramo(ev: Dictionary, i: int) -> void:
	if bool(ev.get("fatto", false)):
		return
	ev.fatto = true
	_eventi = Sentieri.con_ramo(_eventi, ev, i)
	var o: Dictionary = ev.opzioni[i]
	_scelte.append(String(o.nome))
	_msg.text = "Verso: %s." % o.nome
	_bivio = {}
	_mostra_azioni("", [])


func _fotografa() -> void:
	if _panorama.is_empty() or _panorama.id in _foto:
		return
	var id := String(_panorama.id)
	_foto.append(id)
	_panorama.fatto = true
	if EsitoPasseggiata.registra_foto(_st, id, Gioco.oggi()):
		_foto_nuove.append(id)
		_msg.text = "Foto nell'album: %s (nuova)." % _panorama.nome
	else:
		_msg.text = "Foto: %s." % _panorama.nome
	_galleggia("Clic!", Stile.ORO, Vector2(size.x * 0.5, size.y * 0.3))
	_panorama = {}
	_mostra_azioni("", [])


func _raccogli(ev: Dictionary) -> void:
	ev.fatto = true
	ev["preso"] = true
	var tipo := String(ev.tipo)
	_raccolti[tipo] = int(_raccolti[tipo]) + 1
	var testo: String = {"mela": "+1 mela", "carota": "+1 carota", "fiore": "+1 fiore"}.get(tipo,
		"+%d monete" % int(Sentieri.SENTIERI[_sid].monete_ferro))
	_galleggia(testo, Stile.ORO.lightened(0.25) if tipo == "ferro" else Color(1.0, 0.97, 0.90), Vector2(_x(ev), _fondo.y_terra - Y_OGGETTI))
	_aggiorna_conti()


func _aggiorna_conti() -> void:
	_conti.text = "Mele %d · Carote %d · Fiori %d · Ferri %d" % [_raccolti.mela, _raccolti.carota, _raccolti.fiore, _raccolti.ferro]


# ---------------------------------------------------------------- tocchi e salto

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_tocco(event.position)
		accept_event()


func _tocco(p: Vector2) -> void:
	if _finito or _cav.is_empty():
		return
	for ev in _eventi:
		if bool(ev.get("fatto", false)) or not String(ev.tipo) in Sentieri.OGGETTI:
			continue
		if p.distance_to(Vector2(_x(ev), _fondo.y_terra - Y_OGGETTI)) <= RAGGIO_TOCCO:
			_raccogli(ev)
			return
	for ev in _eventi:
		if String(ev.tipo) != "tronco" or bool(ev.get("fatto", false)) or bool(ev.get("saltato", false)):
			continue
		var d := _distanza(ev)
		match Sentieri.esito_tocco_tronco(d):
			"salto":
				ev["saltato"] = true
				_tronco_prenotato = ev
				if d <= _decollo():
					_salta()
			"presto":
				if d < Sentieri.TRONCO_FINESTRA_MAX + 6.0:
					_msg.text = "Ancora un attimo..."
		return


func _durata_salto() -> float:
	return maxf(0.55, 4.8 / maxf(_vel, 1.0))


func _decollo() -> float:
	## Metri dal tronco a cui staccare, per essere in aria mentre il tronco passa sotto.
	return maxf(Sentieri.TRONCO_URTO + 0.2, -0.4 + _vel * _durata_salto() * 0.5)


func _salta() -> void:
	if not _salto.is_empty():
		return
	_salto = {"t": 0.0, "durata": _durata_salto()}
	_vista.salta(float(_salto.durata))


func _aggiorna_salto(delta: float) -> void:
	var base := Vector2(size.x * X_CAVALLO, size.y * Y_TERRA)
	if _salto.is_empty():
		var scossa := sin(_tempo * 50.0) * 3.0 if _spavento > 0.0 else 0.0
		_vista.position = base + Vector2(scossa, 0)
		return
	_salto.t = float(_salto.t) + delta
	var f := clampf(float(_salto.t) / float(_salto.durata), 0.0, 1.0)
	_vista.position = base + Vector2(0, -sin(f * PI) * SALTO_ALTEZZA)
	if f >= 1.0:
		_salto = {}


# ---------------------------------------------------------------- selvatico

func _inizia_selvatico(ev: Dictionary) -> void:
	var c := Selvatici.crea(Gioco.rng("selvatico_" + _sid), String(ev.mantello), Gioco.oggi(), _sid)
	var v := CavalloVista.new()
	v.imposta(c, Gioco.oggi())
	v.guarda_sinistra = true
	v.imposta_andatura("passo")
	v.scale = Vector2(0.40, 0.40)
	v.position = Vector2(size.x + 80.0, _fondo.y_terra - 52.0)
	v.modulate = _vista.modulate
	add_child(v)
	move_child(v, _fondo.get_index() + 1)
	_selv = {"ev": ev, "stato": Selvatici.stato_iniziale(), "cavallo": c, "vista": v, "fuga_t": 0.0}
	_galleggia("Un cavallo selvatico!", Stile.ORO, Vector2(size.x * 0.62, _fondo.y_terra - 150.0))


func _aggiorna_selvatico(delta: float) -> void:
	if _selv.is_empty() or String(_selv.stato.esito) != "":
		return
	_selv.stato = Selvatici.avvicina(_selv.stato, _andatura_effettiva(), delta)
	var esito := String(_selv.stato.esito)
	if esito == "":
		return
	var nome_m := Selvatici.nome_mantello(String(_selv.ev.mantello))
	EsitoPasseggiata.registra_selvatico(_st, String(_selv.ev.mantello), _sid, Gioco.oggi(), esito)
	if esito == "avvicinato":
		_msg.text = "Si è lasciato avvicinare: %s. Ti seguirà fino a casa." % nome_m
		_galleggia("Si fida di te", Stile.VERDE.lightened(0.5), Vector2(size.x * 0.6, _fondo.y_terra - 150.0))
	else:
		_msg.text = "Il selvatico (%s) è fuggito." % nome_m


func _anima_selvatico(delta: float) -> void:
	if _selv.is_empty():
		return
	var v: CavalloVista = _selv.vista
	if not is_instance_valid(v):
		return
	var yt := _fondo.y_terra
	match String(_selv.stato.esito):
		"":
			var pr := Selvatici.progresso(_selv.stato)
			var bersaglio := Vector2(lerpf(size.x * 0.84, size.x * X_CAVALLO + 150.0, pr), yt - lerpf(52.0, 18.0, pr))
			v.position = v.position.move_toward(bersaglio, 120.0 * delta)
			var sc := lerpf(0.40, 0.56, pr)
			v.scale = Vector2(sc, sc)
			v.imposta_andatura("passo" if v.position.distance_to(bersaglio) > 2.0 else "fermo")
		"fuggito":
			v.guarda_sinistra = false
			v.imposta_andatura("galoppo")
			v.position.x += 260.0 * delta
			if v.position.x > size.x + 200.0:
				v.queue_free()
		"avvicinato":
			# cammina dietro al tuo cavallo
			v.guarda_sinistra = false
			var dietro := Vector2(size.x * X_CAVALLO - 120.0, yt - 22.0)
			v.position = v.position.move_toward(dietro, 140.0 * delta)
			v.scale = v.scale.move_toward(Vector2(0.56, 0.56), delta)
			v.imposta_andatura(_vista.andatura if v.position.distance_to(dietro) < 4.0 else "trotto")


func _porta_a_casa() -> String:
	var c: Dictionary = _selv.cavallo
	if bool(_selv.get("in_scuderia", false)):
		return "%s è già in scuderia." % String(c.nome)
	_selv["in_scuderia"] = true
	var nuove := Gioco.scopri(c)
	Gioco.aggiungi_cavallo(c)
	EsitoPasseggiata.aggiorna_esito_selvatico(_st, "in scuderia")
	Gioco.salva()
	var t := "%s è in scuderia." % String(c.nome)
	if not nuove.is_empty():
		t += " Nuovo in collezione: %s." % ", ".join(nuove)
	return t


# ---------------------------------------------------------------- fine

func _indietro() -> void:
	if _finito:
		Gioco.apri("passeggiate")
	else:
		_fine(true)


func _fine(anticipata: bool) -> void:
	if _finito:
		return
	_finito = true
	_vista.imposta_andatura("fermo")
	_mostra_azioni("", [])
	if not _selv.is_empty() and String(_selv.stato.esito) == "":
		_selv.stato = Selvatici.avvicina(_selv.stato, "galoppo", 0.0)
		EsitoPasseggiata.registra_selvatico(_st, String(_selv.ev.mantello), _sid, Gioco.oggi(), "fuggito")
	var frazione := clampf(_dist / _lung, 0.0, 1.0)
	var ric := EsitoPasseggiata.ricompense(_raccolti, _sid)
	if int(ric.monete) > 0:
		Gioco.guadagna(int(ric.monete))
	if int(ric.mele) > 0:
		Gioco.aggiungi_scorta("mele", int(ric.mele))
	if int(ric.carote) > 0:
		Gioco.aggiungi_scorta("carote", int(ric.carote))
	var avvicinato := not _selv.is_empty() and String(_selv.stato.esito) == "avvicinato"
	var eff := EsitoPasseggiata.effetti(_cav, {"sentiero": _sid, "frazione": frazione, "secondi": _secondi,
		"fiori": int(ric.fiori), "umore_delta": _umore_delta, "inciampi": _inciampi, "foto": _foto.size(),
		"selvatico": avvicinato})
	var reali := EsitoPasseggiata.applica(_cav, eff)
	_st.uscite = int(_st.get("uscite", 0)) + 1
	Gioco.salva()
	Gioco.cambiato.emit()
	_mostra_riepilogo(anticipata, ric, reali, avvicinato)


func _mostra_riepilogo(anticipata: bool, ric: Dictionary, reali: Dictionary, avvicinato: bool) -> void:
	var righe := ["Raccolto: " + RiepilogoPasseggiata.testo_raccolto(ric)]
	if int(_raccolti.ferro) > 0:
		righe.append("Ferri di cavallo: %d, cioè %d monete" % [int(_raccolti.ferro), int(ric.monete)])
	if _tronchi > 0:
		righe.append("Salti puliti: %d su %d" % [_salti, _tronchi])
	if not _scelte.is_empty():
		righe.append("Al bivio: " + ", ".join(_scelte))
	for id in _foto:
		var nuova := " (nuova nell'album)" if id in _foto_nuove else ""
		righe.append("Foto: %s%s" % [_nome_panorama(id), nuova])
	righe.append(RiepilogoPasseggiata.testo_effetti(String(_cav.nome), reali))
	var selv := {}
	if not _selv.is_empty():
		var c: Dictionary = _selv.cavallo
		var nome_m := Selvatici.nome_mantello(String(_selv.ev.mantello))
		if avvicinato:
			var eta := int(floor(Cavallo.eta_anni(c, Gioco.oggi())))
			var chi := "giumenta" if String(c.sesso) == "F" else "stallone"
			selv = {"avvicinato": true, "cavallo": c, "testo": "Selvatico avvicinato: %s, %s %s di %d anni, tipo %s." % [
				String(c.nome), chi, nome_m.to_lower(), eta, String(c.razza)]}
		else:
			selv = {"avvicinato": false, "cavallo": c, "testo": "Un selvatico %s è fuggito. Per avvicinarlo resta al passo." % nome_m.to_lower()}
	var pan := RiepilogoPasseggiata.costruisci({
		"titolo": "Rientro anticipato" if anticipata else "Passeggiata conclusa",
		"sottotitolo": "%s · %s" % [Sentieri.SENTIERI[_sid].titolo, String(_cav.nome)],
		"righe": righe, "selvatico": selv, "oggi": Gioco.oggi()},
		_porta_a_casa, func(): Gioco.apri("passeggiate"))
	add_child(pan)
	if _prova.has("bot") and avvicinato and _prova.has("porta"):
		_porta_a_casa()


func _nome_panorama(id: String) -> String:
	for p in EsitoPasseggiata.tutti_i_panorami():
		if p.id == id:
			return String(p.nome)
	return id


# ---------------------------------------------------------------- disegno degli eventi

func _disegna_dietro() -> void:
	## Tronchi e cartelli: a terra, dietro al cavallo.
	var yt := _fondo.y_terra
	var font := ThemeDB.fallback_font
	for ev in _eventi:
		var x := _x(ev)
		if x < -140.0 or x > size.x + 140.0:
			continue
		match String(ev.tipo):
			"tronco":
				if bool(ev.get("fatto", false)) and _distanza(ev) < -12.0:
					continue
				var d := _distanza(ev)
				var attivo := not bool(ev.get("saltato", false)) and Sentieri.esito_tocco_tronco(d) == "salto"
				DisegniPasseggiata.tronco(_dietro, Vector2(x, yt + 4.0), attivo, _tempo)
			"bivio":
				var o: Array = ev.opzioni
				DisegniPasseggiata.cartello(_dietro, Vector2(x, yt - 8.0), o[0].nome, o[1].nome, font)


func _disegna_sopra() -> void:
	## Oggetti da toccare, rami bassi e scritte: davanti a tutto.
	var yt := _fondo.y_terra
	for ev in _eventi:
		var x := _x(ev)
		if x < -140.0 or x > size.x + 140.0:
			continue
		var tipo := String(ev.tipo)
		if tipo in Sentieri.OGGETTI and not bool(ev.get("fatto", false)):
			DisegniPasseggiata.oggetto(_sopra, tipo, Vector2(x, yt - Y_OGGETTI), _tempo)
		elif tipo == "ramo":
			DisegniPasseggiata.ramo(_sopra, Vector2(x - 20.0, yt - 150.0), size.y)
	var font := ThemeDB.fallback_font
	for g in _galleggianti:
		var a := clampf((DURATA_SCRITTE - float(g.t)) / 0.5, 0.0, 1.0)
		var p: Vector2 = g.pos + Vector2(0, -36.0 * float(g.t))
		var w := font.get_string_size(String(g.testo), HORIZONTAL_ALIGNMENT_LEFT, -1, DIM_SCRITTE).x
		_sopra.draw_string_outline(font, p - Vector2(w * 0.5, 0), String(g.testo), HORIZONTAL_ALIGNMENT_LEFT, -1,
			DIM_SCRITTE, 9, Color(0.16, 0.11, 0.07, a * 0.9))
		_sopra.draw_string(font, p - Vector2(w * 0.5, 0), String(g.testo), HORIZONTAL_ALIGNMENT_LEFT, -1, DIM_SCRITTE,
			Color(g.col, a))


func _galleggia(testo: String, col: Color, pos := Vector2.ZERO) -> void:
	if pos == Vector2.ZERO:
		pos = Vector2(size.x * X_CAVALLO, size.y * Y_TERRA - 190.0)
	_galleggianti.append({"testo": testo, "col": col, "pos": pos, "t": 0.0})


func _aggiorna_galleggianti(delta: float) -> void:
	for g in _galleggianti:
		g.t = float(g.t) + delta
	_galleggianti = _galleggianti.filter(func(g): return float(g.t) < DURATA_SCRITTE)


# ---------------------------------------------------------------- guida automatica (solo prove: --bot)

func _bot() -> void:
	var base := String(_prova.get("andatura", "trotto"))
	var voglio := base
	for ev in _eventi:
		if bool(ev.get("fatto", false)):
			continue
		var d := _distanza(ev)
		match String(ev.tipo):
			"ramo":
				if d < 18.0:
					voglio = "passo"
			"selvatico":
				if d < 30.0:
					voglio = "passo"
			"tronco":
				if d < 9.0 and d > 2.5 and not bool(ev.get("saltato", false)):
					_tocco(Vector2(size.x * X_CAVALLO, size.y * Y_TERRA - 80.0))
			"mela", "carota", "ferro", "fiore":
				if d < 6.0 and d > 1.0:
					_tocco(Vector2(_x(ev), _fondo.y_terra - Y_OGGETTI))
	if not _selv.is_empty() and String(_selv.stato.esito) == "":
		voglio = "passo"
	if not _bivio.is_empty() and _distanza(_bivio) < 20.0:
		_scegli_ramo(_bivio, clampi(int(_prova.get("ramo", "0")), 0, 1))
	if not _panorama.is_empty() and _fondo.x_soggetto(float(_panorama.pos)) < size.x * 0.6:
		_fotografa()
	if voglio != _andatura and _spavento <= 0.0:
		_imposta_andatura(voglio)
