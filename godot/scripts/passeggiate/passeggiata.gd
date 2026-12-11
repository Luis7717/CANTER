extends Control
## Passeggiata in prima persona, dagli occhi del fantino (VisualeFantino), sul sentiero 3D (MondoSentiero).
## arg {id, sentiero}; senza arg: primo cavallo montabile, Bosco. Le regole sono quelle di Sentieri, Selvatici,
## EsitoPasseggiata e Spaventi (logica pura, testata): qui si vede e si gioca col dito.
##   tocco su un oggetto vicino = lo raccogli · tocco altrove = salto del tronco · trascina = guardati intorno e
##   sterza un po' · scorri sul collo (in basso) quando si spaventa = lo calmi.
## Argomenti di prova (dopo `--`): --sentiero=lago --ora=tramonto --bot --selvatico --andatura=galoppo
##   --ramo=1 --veloce=4 (tempo accelerato) --parti-da=200 (metri, o selvatico|bivio|panorama) --porta --spavento[=causa] (uno spavento subito)

var arg: Dictionary = {}

const ACCELERAZIONE := 6.0         ## m/s² nel cambio d'andatura
const SPAVENTO := 0.9              ## secondi fermo dopo un inciampo o uno scarto
const SALTO_ALTEZZA := 0.85        ## metri
const AVVISO_RAMO := 22.0          ## metri (delle regole)
const AVVISO_BIVIO := 42.0
const APPARE_SELVATICO := 12.0
const DISTANZA_SPAVENTO := 6.5     ## metri (delle regole) prima della causa: il cavallo si irrigidisce
const RAGGIO_TOCCO := 58.0         ## pixel attorno all'oggetto
const PORTATA := 12.0              ## metri del mondo: più lontano non si arriva a prenderlo
const LATERALE_MAX := 1.0          ## metri di sterzata sul sentiero
const SOGLIA_TRASCINA := 14.0      ## pixel: oltre è un trascinamento, non un tocco
const PANORAMA_VISTA := 150.0      ## metri del mondo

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
var _carezze := 0
var _spaventi_visti := 0
var _foto: Array = []
var _foto_nuove: Array = []
var _scelte: Array = []
var _ramo := -1                    ## ramo del bivio scelto (-1 finché non si sceglie)
var _salto := {}                   ## {t, durata} mentre è in aria
var _tronco_prenotato: Dictionary = {}
var _bivio: Dictionary = {}
var _panorama: Dictionary = {}
var _paura: Dictionary = {}        ## spavento in corso: {ev, stato} (stato di Spaventi)
var _selv: Dictionary = {}         ## {ev, stato, cavallo, nodo}
var _finito := false
var _prova := {}
var _st: Dictionary = {}
var _tempo := 0.0
var _scala := 0.5
var _sguardo := 0.0
var _laterale := 0.0
var _scarto := 0.0                 ## secondi dello scarto laterale (scossa)
var _scarto_lato := 1.0
var _dito := {}                    ## {da, modo: "tocco"|"sguardo"|"carezza", punti, sguardo0}
var _bot_carezza := 0.0           ## solo prove: secondi di carezza del bot (BotPasseggiata)

var _vp: SubViewport
var _mondo: MondoSentiero
var _tracciato: TracciatoSentiero
var _visuale: VisualeFantino
var _hud: HudPasseggiata
var _rng_mesh: RandomNumberGenerator


static func scala_mondo() -> float:
	## Metri del mondo per ogni metro delle regole: al trotto il terreno scorre alla velocita_suolo() del cavallo.
	return float(Cavallo3D.VELOCITA.trotto) / float(Sentieri.VELOCITA.trotto)


func _ready() -> void:
	_prova = _leggi_prova()
	_st = EsitoPasseggiata.stato(Gioco.s)
	_scegli_cavallo_e_sentiero()
	if _cav.is_empty():
		_senza_cavallo()
		return
	_prepara_percorso()
	_costruisci_3d()
	_hud = HudPasseggiata.new()
	add_child(_hud)
	_hud.costruisci("%s · %s" % [Sentieri.nome(_sid), String(_cav.nome)])
	_hud.indietro.connect(_indietro)
	_hud.andatura_scelta.connect(func(n: String):
		if not _finito and _andatura != n:
			_imposta_andatura(n))
	_hud.conti(_raccolti)
	_imposta_andatura(String(_prova.get("andatura", "trotto")) if _prova.has("bot") else "passo")
	_hud.messaggio("%s, %s. Tocca gli oggetti vicini per raccoglierli." % [Sentieri.SENTIERI[_sid].titolo, _testo_ora()])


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


func _prepara_percorso() -> void:
	var opz := {"niente_selvatico": EsitoPasseggiata.gia_incontrato_oggi(_st, _sid, Gioco.oggi()),
		"forza_selvatico": _prova.has("selvatico")}
	if _prova.has("selvatico"):
		opz.niente_selvatico = false
	_percorso = Sentieri.genera(_sid, Gioco.rng("passeggiata_" + _sid), opz)
	_eventi = _percorso.eventi.duplicate()
	_lung = float(_percorso.lunghezza)
	if _prova.has("ora") and String(_prova.ora) in Sentieri.ORE:
		_percorso.ora = String(_prova.ora)
	var spaventi := Spaventi.genera(_percorso, Gioco.rng("spaventi_" + _sid))
	if _prova.has("spavento"):
		var causa := String(_prova.spavento) if String(_prova.spavento) in Spaventi.TESTI else String(Spaventi.cause(_sid)[1])
		spaventi.push_front({"pos": _partenza_di_prova(String(_prova.get("parti-da", "0"))) + Sentieri.INIZIO * 0.5,
			"tipo": "spavento", "causa": causa})
	_eventi.append_array(spaventi)
	Sentieri.ordina(_eventi)
	if _prova.has("parti-da"):
		_dist = clampf(_partenza_di_prova(String(_prova["parti-da"])), 0.0, _lung - 5.0)
		for ev in _eventi:
			if float(ev.pos) < _dist - 2.0:
				ev["fatto"] = true
	if _prova.has("veloce"):
		Engine.time_scale = clampf(float(_prova.veloce), 0.1, 30.0)


func _partenza_di_prova(v: String) -> float:
	## --parti-da=METRI, oppure =selvatico / =bivio / =panorama: poco prima di quell'evento.
	for ev in _eventi:
		if String(ev.tipo) == v:
			return float(ev.pos) - (16.0 if v == "selvatico" else 30.0)
	return float(v)


func _testo_ora() -> String:
	return {"alba": "all'alba", "giorno": "in pieno giorno", "tramonto": "al tramonto"}.get(String(_percorso.ora), "")


# ---------------------------------------------------------------- costruzione del 3D

func _costruisci_3d() -> void:
	_scala = scala_mondo()
	var contenitore := SubViewportContainer.new()
	contenitore.stretch = true
	contenitore.set_anchors_preset(Control.PRESET_FULL_RECT)
	contenitore.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(contenitore)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.size = Vector2i(maxi(int(size.x), 2), maxi(int(size.y), 2))
	contenitore.add_child(_vp)
	var bivio := _evento_bivio()
	_tracciato = TracciatoSentiero.crea(_sid, _lung * _scala + MondoSentiero.OLTRE, Gioco.rng("tracciato_" + _sid),
		float(bivio.get("pos", -1.0)) * _scala, float(bivio.get("fine", -1.0)) * _scala)
	_mondo = MondoSentiero.new()
	_vp.add_child(_mondo)
	_mondo.costruisci(_sid, String(_percorso.ora), _tracciato, Gioco.rng("mondo_" + _sid))
	_visuale = VisualeFantino.new()
	_vp.add_child(_visuale)
	_visuale.camera.far = 1200.0
	_visuale.imposta(_cav, Gioco.s.get("fantino", {}))
	_rng_mesh = Gioco.rng("oggetti3d_" + _sid)
	for ev in _eventi:
		_metti_nodo(ev, -1)
	if not bivio.is_empty():
		for i in 2:
			for ev in bivio.opzioni[i].eventi:
				_metti_nodo(ev, i)
	_posiziona_cavaliere(0.0)


func _evento_bivio() -> Dictionary:
	for ev in _eventi:
		if String(ev.tipo) == "bivio":
			return ev
	return {}


func _metti_nodo(ev: Dictionary, ramo: int) -> void:
	var n := Eventi3D.crea(ev, _rng_mesh, _mondo)
	if n == null:
		return
	_mondo.add_child(n)
	n.global_transform = Eventi3D.posa(ev, _tracciato, _mondo, _scala, ramo)
	ev["nodo"] = n
	if bool(ev.get("fatto", false)) and String(ev.tipo) in Sentieri.OGGETTI:
		n.visible = false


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
	_hud.imposta_andatura(a)


# ---------------------------------------------------------------- tempo

func _process(delta: float) -> void:
	if _cav.is_empty():
		return
	delta = minf(delta, 0.05)  # dopo la costruzione del sentiero o un ritorno dall'app in pausa: niente metri "saltati"
	_tempo += delta
	if _vp and size.x > 0.0 and Vector2i(size) != _vp.size:
		_vp.size = Vector2i(size)
	if _finito:
		_aggiorna_selvatico(delta)
		_posiziona_cavaliere(delta)
		return
	if _prova.has("bot"):
		BotPasseggiata.guida(self, delta)
	if _spavento > 0.0:
		_spavento -= delta
	_aggiorna_paura(delta)
	var eff := _andatura_effettiva()
	_vel = move_toward(_vel, float(Sentieri.VELOCITA[eff]), ACCELERAZIONE * delta)
	_dist += _vel * delta
	if _secondi.has(eff):
		_secondi[eff] = float(_secondi[eff]) + delta
	var anim := eff if _vel > 0.3 or eff == "fermo" else "fermo"
	if _visuale.cavallo3d.andatura_attuale != anim and _visuale.cavallo3d.andatura_attuale != "testa_bassa":
		_visuale.andatura(anim)
	_controlla_eventi()
	_aggiorna_selvatico(delta)
	_anima_oggetti()
	_posiziona_cavaliere(delta)
	_hud.progresso(100.0 * _dist / _lung)
	if _prova.has("triangoli"):
		BotPasseggiata.stampa_triangoli(self)
	if _dist >= _lung:
		_fine(false)


func _andatura_effettiva() -> String:
	if _spavento > 0.0 or (not _paura.is_empty() and String(_paura.stato.esito) == ""):
		return "fermo"
	return _andatura


func _distanza(ev: Dictionary) -> float:
	return float(ev.pos) - _dist


func _posiziona_cavaliere(delta: float) -> void:
	## Il nodo della visuale sul sentiero (o sul ramo scelto), con la sterzata del dito e il salto.
	if not _dito.has("modo") or String(_dito.modo) != "sguardo":
		_sguardo = move_toward(_sguardo, 0.0, 0.7 * delta)
	_laterale = move_toward(_laterale, _sguardo * LATERALE_MAX, 0.9 * delta)
	var s := _dist * _scala
	var y := 0.0
	if not _salto.is_empty():
		_salto.t = float(_salto.t) + delta
		var f := clampf(float(_salto.t) / float(_salto.durata), 0.0, 1.0)
		y = sin(f * PI) * SALTO_ALTEZZA
		_visuale.inclinazione_extra = 7.0 * sin(f * TAU)
		if f >= 1.0:
			_salto = {}
			_visuale.inclinazione_extra = 0.0
	var scossa := 0.0
	if _scarto > 0.0:
		_scarto -= delta
		scossa = _scarto_lato * sin(clampf(_scarto / 0.5, 0.0, 1.0) * PI) * 0.9
	elif not _paura.is_empty() and String(_paura.stato.esito) == "":
		scossa = sin(_tempo * 31.0) * 0.025
		_visuale.inclinazione_extra = -3.0 + sin(_tempo * 23.0) * 0.6
	var ramo := maxi(_ramo, 0)
	var lat := _tracciato.scarto_ramo(s, ramo) + _laterale + scossa
	var lat_avanti := _tracciato.scarto_ramo(s + 2.0, ramo) + _laterale
	var a := _tracciato.posa(s, lat).origin
	var b := _tracciato.posa(s + 2.0, lat_avanti).origin
	_visuale.global_transform = Transform3D(Basis.looking_at(b - a, Vector3.UP), a + Vector3(0, y, 0))
	_visuale.sguardo = _sguardo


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
				elif d < Sentieri.TRONCO_FINESTRA_MAX + 14.0 and not bool(ev.get("saltato", false)):
					avviso = "Un tronco! Tocca lo schermo per saltare."
			"ramo":
				if d < 0.5:
					_passa_ramo(ev)
				elif d < AVVISO_RAMO:
					avviso = "Ramo basso: rallenta al passo."
			"bivio":
				if d < 0.0:
					_scegli_ramo(ev, _ramo_dallo_sguardo())
				elif d < AVVISO_BIVIO:
					bivio_vicino = ev
			"panorama":
				var vis := _panorama_in_vista(ev)
				if vis == "passato":
					ev.fatto = true
				elif vis == "si" and not ev.id in _foto:
					pano_vicino = ev
			"selvatico":
				if d < APPARE_SELVATICO:
					ev.fatto = true
					_inizia_selvatico(ev)
			"spavento":
				if d < DISTANZA_SPAVENTO:
					ev.fatto = true
					_inizia_paura(ev)
			_:
				if d < -6.0:
					ev.fatto = true
					if ev.has("nodo"):
						(ev.nodo as Node3D).visible = false
	if not _tronco_prenotato.is_empty() and _salto.is_empty():
		if _distanza(_tronco_prenotato) <= _decollo():
			_salta()
	_bivio = bivio_vicino
	_panorama = pano_vicino
	_aggiorna_azioni(avviso)


func _aggiorna_azioni(avviso: String) -> void:
	if not _bivio.is_empty():
		var o: Array = _bivio.opzioni
		_hud.mostra_azioni("bivio%d" % int(_bivio.pos), [
			["‹ %s" % o[0].nome, func(): _scegli_ramo(_bivio, 0)],
			["%s ›" % o[1].nome, func(): _scegli_ramo(_bivio, 1)]])
		avviso = "Bivio: %s (%s) o %s (%s)?" % [o[0].nome, o[0].descr, o[1].nome, o[1].descr]
	elif not _panorama.is_empty():
		_hud.mostra_azioni("foto" + String(_panorama.id), [["◉  Fotografa: %s" % _panorama.nome, _fotografa]])
		if avviso == "":
			avviso = "Punto panoramico!"
	else:
		_hud.mostra_azioni("", [])
	if not _selv.is_empty() and String(_selv.stato.esito) == "":
		avviso = "Un selvatico! Resta al passo per avvicinarlo (%d%%)" % int(100.0 * Selvatici.progresso(_selv.stato))
	if not _paura.is_empty() and String(_paura.stato.esito) == "":
		avviso = "%s! Scorri il dito sul collo per calmarlo." % Spaventi.testo(String(_paura.stato.causa))
	if avviso != "":
		_hud.messaggio(avviso)


func _panorama_in_vista(ev: Dictionary) -> String:
	## "si" (fotografabile adesso), "no", "passato".
	var n: Node3D = ev.get("nodo")
	if n == null:
		return "no"
	var s_sogg := float(ev.pos) * _scala + Eventi3D.ANTICIPO_PANORAMA
	if _dist * _scala > s_sogg + 4.0:
		return "passato"
	var cam := _visuale.camera
	var p := n.global_position + Vector3(0, 2.0, 0)
	if cam.is_position_behind(p) or cam.global_position.distance_to(p) > PANORAMA_VISTA:
		return "no"
	var x := cam.unproject_position(p).x
	return "si" if x > size.x * 0.04 and x < size.x * 0.96 else "no"


func _ramo_dallo_sguardo() -> int:
	return 1 if _sguardo > 0.3 else 0


func _passa_tronco(ev: Dictionary) -> void:
	ev.fatto = true
	_tronchi += 1
	if bool(ev.get("saltato", false)):
		_salti += 1
		_hud.galleggia("Salto pulito", Stile.VERDE.lightened(0.5), Vector2(size.x * 0.5, size.y * 0.42))
		_hud.messaggio("Bel salto.")
		if is_same(_tronco_prenotato, ev):
			_tronco_prenotato = {}
		return
	_inciampa("Inciampo! %s si è spaventat%s." % [String(_cav.nome), _desinenza()])


func _inciampa(testo: String) -> void:
	## Regola esistente: inciampo = umore giù, fermo un attimo, si torna al passo.
	_inciampi += 1
	_umore_delta += EsitoPasseggiata.UMORE_INCIAMPO
	_spavento = SPAVENTO
	_vel = 0.0
	if _andatura != "passo":
		_imposta_andatura("passo")
	_hud.galleggia("%d umore" % EsitoPasseggiata.UMORE_INCIAMPO, Stile.ROSSO.lightened(0.3), Vector2(size.x * 0.5, size.y * 0.42))
	_hud.messaggio(testo)


func _desinenza() -> String:
	return "a" if String(_cav.sesso) == "F" else "o"


func _passa_ramo(ev: Dictionary) -> void:
	ev.fatto = true
	if Sentieri.ramo_ok(_andatura_effettiva()):
		_hud.messaggio("Sotto il ramo, con calma.")
		return
	_umore_delta += EsitoPasseggiata.UMORE_RAMO
	_hud.galleggia("%d umore" % EsitoPasseggiata.UMORE_RAMO, Stile.ROSSO.lightened(0.3), Vector2(size.x * 0.5, size.y * 0.42))
	_hud.messaggio("Il ramo vi ha frustati: sotto i rami si va al passo.")


func _scegli_ramo(ev: Dictionary, i: int) -> void:
	if bool(ev.get("fatto", false)):
		return
	ev.fatto = true
	_ramo = i
	_eventi = Sentieri.con_ramo(_eventi, ev, i)
	var o: Dictionary = ev.opzioni[i]
	_scelte.append(String(o.nome))
	_hud.messaggio("Verso: %s." % o.nome)
	# gli oggetti dell'altro ramo restano là, ma non si possono più prendere: li togliamo
	for e in ev.opzioni[1 - i].eventi:
		if e.has("nodo") and is_instance_valid(e.nodo):
			(e.nodo as Node3D).queue_free()
	_bivio = {}
	_hud.mostra_azioni("", [])


func _fotografa() -> void:
	if _panorama.is_empty() or _panorama.id in _foto:
		return
	var id := String(_panorama.id)
	_foto.append(id)
	_panorama.fatto = true
	if EsitoPasseggiata.registra_foto(_st, id, Gioco.oggi()):
		_foto_nuove.append(id)
		_hud.messaggio("Foto nell'album: %s (nuova)." % _panorama.nome)
	else:
		_hud.messaggio("Foto: %s." % _panorama.nome)
	_hud.galleggia("Clic!", Stile.ORO, Vector2(size.x * 0.5, size.y * 0.3))
	_panorama = {}
	_hud.mostra_azioni("", [])


# ---------------------------------------------------------------- oggetti

func _anima_oggetti() -> void:
	var vicini := []
	for ev in _eventi:
		if bool(ev.get("fatto", false)) or not String(ev.tipo) in Sentieri.OGGETTI or not ev.has("nodo"):
			continue
		var n: Node3D = ev.nodo
		var corpo := n.get_node("Corpo") as Node3D
		corpo.rotation.y = _tempo * 1.6 + float(ev.pos)
		corpo.position.y = sin(_tempo * 2.4 + float(ev.pos)) * 0.06
		var sp := _schermo_oggetto(ev)
		if sp.x > -1.0:
			vicini.append(sp)
	_hud.evidenzia = vicini


func _schermo_oggetto(ev: Dictionary) -> Vector2:
	## Posizione sullo schermo dell'oggetto se è a portata (davanti, entro PORTATA metri), altrimenti (-9, -9).
	var n: Node3D = ev.get("nodo")
	if n == null or not n.visible:
		return Vector2(-9, -9)
	var cam := _visuale.camera
	var p := n.global_position
	if cam.is_position_behind(p) or cam.global_position.distance_to(p) > PORTATA:
		return Vector2(-9, -9)
	return cam.unproject_position(p)


func _raccogli(ev: Dictionary, dove: Vector2) -> void:
	ev.fatto = true
	ev["preso"] = true
	if ev.has("nodo"):
		(ev.nodo as Node3D).visible = false
	var tipo := String(ev.tipo)
	_raccolti[tipo] = int(_raccolti[tipo]) + 1
	var testo: String = {"mela": "+1 mela", "carota": "+1 carota", "fiore": "+1 fiore"}.get(tipo,
		"+%d monete" % int(Sentieri.SENTIERI[_sid].monete_ferro))
	_hud.galleggia(testo, Stile.ORO.lightened(0.25) if tipo == "ferro" else Color(1.0, 0.97, 0.90), dove)
	_hud.conti(_raccolti)


# ---------------------------------------------------------------- dito: tocchi, sguardo, carezza

func _gui_input(event: InputEvent) -> void:
	if _finito or _cav.is_empty():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dito_giu(event.position)
		else:
			_dito_su(event.position)
		accept_event()
	elif event is InputEventMouseMotion and not _dito.is_empty():
		_dito_muove(event.position)
		accept_event()


func _dito_giu(p: Vector2) -> void:
	var modo := "tocco"
	if _paura_attiva() and Spaventi.zona(size).has_point(p):
		modo = "carezza"
	_dito = {"da": p, "modo": modo, "punti": [p], "sguardo0": _sguardo}


func _dito_muove(p: Vector2) -> void:
	_dito.punti.append(p)
	match String(_dito.modo):
		"carezza":
			_traccia(p)
			if Spaventi.carezza_valida(_dito.punti, size):
				_calma()
		"tocco":
			if p.distance_to(_dito.da) > SOGLIA_TRASCINA:
				_dito.modo = "sguardo"
		"sguardo":
			_sguardo = clampf(float(_dito.sguardo0) + (p.x - (_dito.da as Vector2).x) / (size.x * 0.45), -1.0, 1.0)


func _dito_su(p: Vector2) -> void:
	if not _dito.is_empty() and String(_dito.modo) == "tocco":
		_tocco(p)
	_dito = {}


func _traccia(p: Vector2) -> void:
	_hud.traccia.append({"p": p, "t": 0.0})


func _tocco(p: Vector2) -> void:
	if _finito or _cav.is_empty():
		return
	for ev in _eventi:
		if bool(ev.get("fatto", false)) or not String(ev.tipo) in Sentieri.OGGETTI:
			continue
		var sp := _schermo_oggetto(ev)
		if sp.x > -1.0 and p.distance_to(sp) <= RAGGIO_TOCCO:
			_raccogli(ev, sp)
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
					_hud.messaggio("Ancora un attimo...")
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
	_visuale.salta()


# ---------------------------------------------------------------- spaventi e carezza

func _paura_attiva() -> bool:
	return not _paura.is_empty() and String(_paura.stato.esito) == ""


func _inizia_paura(ev: Dictionary) -> void:
	if _paura_attiva():
		return
	_spaventi_visti += 1
	_paura = {"ev": ev, "stato": Spaventi.nuovo(String(ev.causa), _andatura)}
	_bot_carezza = 0.0
	if ev.has("nodo") and ev.nodo is Spavento3D:
		(ev.nodo as Spavento3D).scatta()
	_visuale.andatura("fermo")
	_hud.galleggia("!", Stile.ROSSO.lightened(0.2), Vector2(size.x * 0.5, size.y * 0.36))


func _aggiorna_paura(delta: float) -> void:
	if _paura.is_empty():
		_hud.segnale = {}
		return
	var esito_prima := String(_paura.stato.esito)
	_paura.stato = Spaventi.aggiorna(_paura.stato, delta)
	if esito_prima == "" and String(_paura.stato.esito) == "scarto":
		_scarto = 0.5
		_scarto_lato = -1.0 if int(_tempo * 10.0) % 2 == 0 else 1.0
		_inciampa("%s ha scartato di lato. La prossima volta accarezzal%s sul collo." % [String(_cav.nome), _desinenza()])
	if _paura_attiva():
		_hud.segnale = {"rimasto": Spaventi.rimasto(_paura.stato), "zona": Spaventi.zona(size)}
	else:
		_hud.segnale = {}
		_paura = {}
		_visuale.inclinazione_extra = 0.0


func _calma() -> void:
	if not _paura_attiva():
		return
	_paura.stato = Spaventi.calma(_paura.stato)
	_carezze += 1
	_dito = {}
	_hud.galleggia("+%d legame" % Spaventi.LEGAME_CAREZZA, Stile.VERDE.lightened(0.55), Vector2(size.x * 0.5, size.y * 0.56))
	_hud.messaggio("Brav%s, tranquill%s. %s si è calmat%s." % [_desinenza(), _desinenza(), String(_cav.nome), _desinenza()])
	_hud.segnale = {}
	_paura = {}
	_visuale.inclinazione_extra = 0.0
	# abbassa la testa un attimo, sollevato: poi riparte
	_visuale.andatura("testa_bassa")
	get_tree().create_timer(0.8).timeout.connect(func():
		if is_instance_valid(_visuale) and _visuale.cavallo3d.andatura_attuale == "testa_bassa":
			_visuale.andatura("fermo"))


# ---------------------------------------------------------------- selvatico

func _inizia_selvatico(ev: Dictionary) -> void:
	var c := Selvatici.crea(Gioco.rng("selvatico_" + _sid), String(ev.mantello), Gioco.oggi(), _sid)
	var n := Selvatico3D.new()
	_mondo.add_child(n)
	n.prepara(c, Gioco.oggi(), _tracciato, _mondo, _dist * _scala)
	_selv = {"ev": ev, "stato": Selvatici.stato_iniziale(), "cavallo": c, "nodo": n}
	_hud.galleggia("Un cavallo selvatico!", Stile.ORO, Vector2(size.x * 0.5, size.y * 0.36))


func _aggiorna_selvatico(delta: float) -> void:
	if _selv.is_empty():
		return
	var n: Selvatico3D = _selv.nodo
	if is_instance_valid(n) and String(_selv.stato.esito) != "" and n.global_position.distance_to(_visuale.global_position) > 90.0:
		n.queue_free()  # fuggito o salutato e ormai lontano: non serve più farlo galoppare
	elif is_instance_valid(n):
		n.aggiorna(delta, String(_selv.stato.esito), Selvatici.progresso(_selv.stato), _dist * _scala,
			_visuale.cavallo3d.andatura_attuale)
	if _finito or String(_selv.stato.esito) != "":
		return
	_selv.stato = Selvatici.avvicina(_selv.stato, _andatura_effettiva(), delta)
	var esito := String(_selv.stato.esito)
	if esito == "":
		return
	var nome_m := Selvatici.nome_mantello(String(_selv.ev.mantello))
	EsitoPasseggiata.registra_selvatico(_st, String(_selv.ev.mantello), _sid, Gioco.oggi(), esito)
	if esito == "avvicinato":
		_hud.messaggio("Si è lasciato avvicinare: %s. Ti seguirà fino a casa." % nome_m)
		_hud.galleggia("Si fida di te", Stile.VERDE.lightened(0.5), Vector2(size.x * 0.62, size.y * 0.4))
	else:
		_hud.messaggio("Il selvatico (%s) è fuggito." % nome_m)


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
	_visuale.andatura("fermo")
	_hud.mostra_azioni("", [])
	_hud.segnale = {}
	_hud.evidenzia = []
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
		"selvatico": avvicinato, "carezze": _carezze})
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
	if _spaventi_visti > 0:
		righe.append("Spaventi calmati con una carezza: %d su %d" % [_carezze, _spaventi_visti])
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
