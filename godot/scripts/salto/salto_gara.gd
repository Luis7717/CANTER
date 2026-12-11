extends Control
## Gara di salto ostacoli in 3D, dagli occhi del fantino (VisualeFantino). arg {id: cavallo, gara: id categoria o
## "allenamento"}. Senza arg: primo cavallo adatto, categoria Ludica.
## Il cavallo galoppa da solo lungo la linea del percorso (con curve tra gli ostacoli): trascina il dito a sinistra o a
## destra per tenerla; davanti a ogni ostacolo la conta delle falcate "3… 2… 1…" e un tocco sull'"1" per staccare.
## Le regole (stacco, penalità, tempo, rifiuti, rivali, barrage, premi) sono quelle di SaltoRegole e SaltoRivali.
## Argomenti di prova (dopo --): --bot (tiene la linea e stacca da solo nel punto ideale), --errore=M (il bot stacca M
## metri dopo il punto ideale; negativo = presto), --veloce=N (accelera), --gara=ID (categoria).

var arg: Dictionary = {}

const AVVIO_M := -8.0            ## si parte al galoppo prima della linea di partenza
const PASSO_MAX := 1.0 / 60.0    ## la simulazione va a passi corti anche con --veloce
const ALZO_BASE := 0.15          ## metri di cui si alza il cavallo (la camera) in volo: base + quota dell'altezza
const ALZO_ALTEZZA := 0.6
const ALZO_ABBATTUTO := 0.85
const ALZO_RIVIERA := 0.45
const INCLINAZIONE_SALTO := 12.0 ## gradi: in su allo stacco, in giù verso l'atterraggio
const DECELERAZIONE := 9.0       ## m/s² quando il cavallo si rifiuta
const ARRESTO_DAVANTI_M := 2.8   ## dove si ferma il cavallo davanti al primo piano (la testa resta fuori)
const PAUSA_RIFIUTO := 0.8
const DURATA_GIRO := 1.1         ## secondi per girarsi dopo un rifiuto
const INDIETRO_M := 9.0          ## dopo un rifiuto torna indietro di tanto per riprendere lo slancio
const VEL_INDIETRO := 2.6
const DURATA_RALLENTAMENTO := 1.0
const PERDITA := {"perfetto": 0.0, "buono": 0.3, "abbattuto": 0.5, "acqua": 0.5}
const MOLT_BARRAGE := 1.04
const PAUSA_BOT := 1.5
const RADDRIZZA_LARGO := 0.7     ## secondi per rimettersi in linea dopo un "largo"
const STERZO_TASTI := 1.2        ## rad/s con le frecce (prove su PC)
const SGUARDO_AVANTI := 10.0     ## metri: lo sguardo va dove gira la linea più avanti
const SGUARDO_K := 0.45
const SGUARDO_MAX := 0.45        ## VisualeFantino gira di 0,45 rad a sguardo 1: qui al massimo una decina di gradi
const FRENATA_ARRIVO := 1.4      ## m/s² dopo il traguardo
const VEL_DOPO_ARRIVO := 3.4

var _cav: Dictionary = {}
var _cat: Dictionary = {}
var _perc: Dictionary = {}
var _perc_base: Dictionary = {}
var _tr: Dictionary = {}
var _fin: Dictionary = {}
var _cap := 0.0
var _v_base := 5.0
var _zona := true
var _tag := ""
var _rng: RandomNumberGenerator
var _rng_rivali: RandomNumberGenerator
var _partecipanti: Array = []
var _io: Dictionary = {}
var _barrage := false

var _dito_da := Vector2.INF        ## dove si è appoggiato il dito (INF = nessuno o stacco già dato)
const DELTA_MAX := 0.05             ## s: un frame lungo non fa "saltare" metri di percorso
var _fase := "corsa"             ## corsa | salto | rifiuto | fine
var _s := AVVIO_M                ## metri lungo la linea (0 = partenza): le x del percorso
var _lin := SaltoLinea.nuovo()   ## scarto e direzione rispetto alla linea
var _alto := 0.0                 ## metri sopra terra (volo)
var _giro_y := 0.0               ## rotazione in più (dopo un rifiuto il cavallo si gira)
var _incl := 0.0
var _sguardo := 0.0
var _sterzo := 0.0               ## radianti dal dito, da usare al prossimo passo
var _v_rifiuto := 0.0
var _v_fine := 0.0
var _sub_rifiuto := ""
var _pausa := 0.0
var _s_ripresa := 0.0
var _salto: Dictionary = {}
var _i := 0                      ## prossimo elemento da saltare
var _controllato := -1           ## ultimo elemento di cui si è guardata la linea all'approccio
var _raddrizza := 0.0
var _falcata_fase := 0.0
var _tempo := 0.0
var _in_tempo := false
var _pen := 0
var _rifiuti := 0
var _elim := false
var _rallenta := 0.0
var _perdita := 0.0
var _esiti: Array = []
var _bot := false
var _bot_errore := 0.0           ## prova: errore di stacco voluto (metri, negativo = presto)
var _veloce := 1.0

var _occhi: Node3D               ## il punto degli occhi del fantino (lo crea VisualeFantino)
var _occhi_riposo := Vector3.ZERO
var _peso_salto := 0.0
var _campo: SaltoCampo3D
var _visuale: VisualeFantino
var _ostacoli: Array = []
var _hud: SaltoHud
var _regia: SaltoRegia
var _vp: SubViewport
var _suono: SaltoSuono


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_leggi_arg()
	if _cav.is_empty():
		_nessun_cavallo()
		return
	_fin = SaltoRegole.finestre(_cat, _cav)
	_cap = SaltoRegole.capacita(_cav)
	_v_base = SaltoRegole.velocita(_cav)
	var st: Dictionary = Gioco.s.get_or_add("salto", SaltoRegole.stato_predefinito())
	_zona = SaltoRegole.zona_visibile(_cat, bool(st.get("aiuto_zona", true)))
	_tag = "salto|%s|%d|%d" % [_cat.id, int(_cav.id), int(_cav.get("gare", 0))]
	_perc_base = SaltoPercorso.genera(_cat, Gioco.rng(_tag + "|percorso"))
	_rng = Gioco.rng(_tag + "|stacchi")
	_rng_rivali = Gioco.rng(_tag + "|rivali")
	_io = {"nome": "%s su %s" % ["Tu", String(_cav.nome)], "giocatore": true, "giro": {}, "barrage": {}}
	if not _allenamento():
		_partecipanti = SaltoRivali.genera(_cat, _rng_rivali)
		SaltoRivali.simula_tutti(_partecipanti, _perc_base, _rng_rivali)
	_partecipanti.append(_io)
	_costruisci_scena()
	_hud = SaltoHud.new()
	add_child(_hud)
	_hud.costruisci(func(): Gioco.apri("salto"), _veloce)
	_regia = SaltoRegia.new()
	add_child(_regia)
	_regia.prepara(_vp.find_world_3d(), _veloce)
	_prepara_giro(_perc_base)
	_hud.mostra("Tieni la linea", Stile.CARTA, "trascina il dito di lato per sterzare, scorri verso l'alto sull'1 della conta per staccare")


func _leggi_arg() -> void:
	var prova := {}
	for x in OS.get_cmdline_user_args():
		var p := x.trim_prefix("--").split("=", true, 1)
		prova[p[0]] = p[1] if p.size() > 1 else "1"
	_bot = prova.has("bot")
	_bot_errore = float(prova.get("errore", "0"))
	_veloce = clampf(float(prova.get("veloce", "1")), 0.25, 20.0)
	var id_gara := String(arg.get("gara", prova.get("gara", "ludica")))
	_cat = SaltoRegole.categoria(id_gara)
	if arg.has("id"):
		_cav = Gioco.cavallo(int(arg.id))
		return
	for c in Gioco.cavalli():
		if SaltoRegole.adatto(c, Gioco.oggi()) == "":
			_cav = c
			return
	for c in Gioco.cavalli():
		if Cavallo.montabile(c, Gioco.oggi()):
			_cav = c
			return


func _allenamento() -> bool:
	return _cat.id == SaltoRegole.ALLENAMENTO.id


# ---------------------------------------------------------------- costruzione

func _costruisci_scena() -> void:
	var contenitore := SubViewportContainer.new()
	contenitore.stretch = true
	contenitore.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contenitore.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(contenitore)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.handle_input_locally = false
	contenitore.add_child(_vp)
	_campo = SaltoCampo3D.new()
	_vp.add_child(_campo)
	_visuale = VisualeFantino.new()
	_vp.add_child(_visuale)
	_visuale.imposta(_cav, Gioco.s.get("fantino", {}))
	_suono = SaltoSuono.new()
	add_child(_suono)


func _prepara_giro(perc: Dictionary) -> void:
	_perc = perc
	_tr = SaltoTracciato.costruisci(perc, Gioco.rng(_tag + ("|linea_barrage" if _barrage else "|linea")))
	_ostacoli = _campo.costruisci(_tr, perc, _zona, _fin)
	_esiti = []
	_esiti.resize(perc.elementi.size())
	_esiti.fill("")
	_s = AVVIO_M
	_lin = SaltoLinea.nuovo()
	_alto = 0.0
	_giro_y = 0.0
	_i = 0
	_controllato = -1
	_raddrizza = 0.0
	_tempo = 0.0
	_in_tempo = false
	_pen = 0
	_rifiuti = 0
	_elim = false
	_rallenta = 0.0
	_fase = "corsa"
	_visuale.andatura("galoppo")
	_aggiorna_scena(1.0)
	_aggiorna_hud()


# ---------------------------------------------------------------- ciclo

func _process(delta: float) -> void:
	if _cav.is_empty():
		return
	delta = minf(delta, DELTA_MAX)  # dopo la costruzione della scena o un ritorno dall'app in pausa
	var resto := delta * _veloce
	while resto > 0.0:
		var dt := minf(resto, PASSO_MAX)
		_passo(dt)
		resto -= dt
	_aggiorna_scena(delta)
	_aggiorna_hud()


func _passo(dt: float) -> void:
	if _in_tempo and _fase != "fine":
		_tempo += dt
	match _fase:
		"corsa":
			_corri(dt)
		"salto":
			_vola(dt)
		"rifiuto":
			_rifiuta(dt)
		"fine":
			_dopo_arrivo(dt)


func _velocita() -> float:
	var v := _v_base * (MOLT_BARRAGE if _barrage else 1.0)
	if _rallenta > 0.0:
		v *= 1.0 - _perdita
	return v


func _errore(el: Dictionary) -> float:
	## Metri rispetto al punto di battuta ideale: negativo = presto, positivo = tardi.
	return _s - (float(el.x) - float(el.ideale))


func _corri(dt: float) -> void:
	_rallenta = maxf(0.0, _rallenta - dt)
	var v := _velocita()
	var err_prima := _errore(_perc.elementi[_i]) if _i < _perc.elementi.size() else 0.0
	_avanza_in_linea(v, dt)
	if not _in_tempo and _s >= 0.0 and _tempo == 0.0:
		_in_tempo = true
	if _i >= _perc.elementi.size():
		if _s >= float(_perc.arrivo):
			_fine_giro()
		return
	var el: Dictionary = _perc.elementi[_i]
	var err := _errore(el)
	_battiti(err_prima, err, v, dt)
	if _controlla_linea(err):
		return
	if _bot and err >= _bot_errore:
		_stacca()
	elif SaltoRegole.esito_mancato(err, el, _fin):
		_inizia_rifiuto("sotto")


func _avanza_in_linea(v: float, dt: float) -> void:
	## Il dito (o il bot) sterza, il cavallo segue la linea come può: fuori linea fa più strada.
	var k := SaltoTracciato.curvatura(_tr, _s)
	if _raddrizza > 0.0:
		_lin = SaltoLinea.raddrizza(_lin, dt, _raddrizza)
		_raddrizza = maxf(0.0, _raddrizza - dt)
		_sterzo = 0.0
		_s += v * dt
		return
	var sterzo := _sterzo + Input.get_axis("ui_left", "ui_right") * STERZO_TASTI * dt
	if _bot:
		sterzo = SaltoLinea.sterzo_bot(_lin, k, v, dt)
	_sterzo = 0.0
	var st := SaltoLinea.passo(_lin, k, v, sterzo, dt)
	_lin = {"d": st.d, "e": st.e}
	_s += float(st.ds)


func _controlla_linea(err: float) -> bool:
	## All'ingresso nella zona d'approccio: troppo fuori linea = scarto (rifiuto); un po' largo = tempo perso.
	if _controllato == _i or err < -SaltoRegole.ZONA_APPROCCIO:
		return false
	_controllato = _i
	match SaltoLinea.esito(float(_lin.d)):
		"fuori":
			_inizia_rifiuto("fuori")
			return true
		"largo":
			_rallenta = DURATA_RALLENTAMENTO
			_perdita = SaltoLinea.PERDITA_LARGO
			_raddrizza = RADDRIZZA_LARGO
			_hud.mostra("Largo!", Color(1.0, 0.8, 0.45), "il cavallo si raddrizza: tempo perso")
	return false


func _battiti(err_prima: float, err: float, v: float, dt: float) -> void:
	## La conta "3… 2… 1…" al ritmo delle falcate, col battito degli zoccoli.
	var f := SaltoFalcate.lunghezza(v)
	var passati := SaltoFalcate.battiti_passati(err_prima, err, f)
	for n in passati:
		_suono.conta(n)
		_hud.conta(n, true)
		_falcata_fase = 0.0
	if passati.is_empty():
		_hud.conta(SaltoFalcate.battito(err, f), false)
	_falcata_fase += dt * SaltoFalcate.FREQUENZA
	if _falcata_fase >= 1.0:
		_falcata_fase -= 1.0
		_suono.zoccoli(0.6)


func _unhandled_input(event: InputEvent) -> void:
	# Trascinare di lato sterza; scorrere verso l'alto è lo stacco (una volta per appoggio del dito).
	if event is InputEventScreenTouch:
		_dito_da = event.position if event.pressed and event.position.y > SaltoHud.ALTO else Vector2.INF
	elif event is InputEventScreenDrag:
		if _fase == "corsa":  # in volo, nel rifiuto o a fine giro il dito non sterza
			_sterzo += SaltoLinea.sterzo_da_trascinamento(event.relative.x)
		if _dito_da != Vector2.INF and Gesto.scorre_su(_dito_da, event.position, size.y):
			_dito_da = Vector2.INF
			_tocco()
	elif event.is_action_pressed("ui_accept"):
		_tocco()


func _tocco() -> void:
	## Un tocco nella zona d'approccio è lo stacco; prima, il dito sta solo trascinando (sterzo).
	if _cav.is_empty() or not _perc.has("elementi") or _fase != "corsa" or _i >= _perc.elementi.size():
		return
	if _errore(_perc.elementi[_i]) < -SaltoRegole.ZONA_APPROCCIO:
		return
	_stacca()


func _stacca() -> void:
	var el: Dictionary = _perc.elementi[_i]
	var e := SaltoRegole.esito_stacco(_errore(el), el, _fin, _cap, _rng)
	if e.esito == "rifiuto":
		_inizia_rifiuto("presto")
		return
	var s1 := _s + SaltoPercorso.lunghezza_salto(el)
	var h := ALZO_BASE + float(el.altezza) / 100.0 * ALZO_ALTEZZA
	if el.tipo == "riviera":
		var fine := SaltoPercorso.fine_elemento(el)
		s1 = fine - 0.6 if e.esito == "acqua" else maxf(s1, fine + 0.7)
		h = ALZO_RIVIERA
	elif e.esito == "abbattuto":
		h *= ALZO_ABBATTUTO
	_salto = {"s0": _s, "s1": s1, "h": h, "esito": e, "segnato": false,
		"centro": (float(el.x) + SaltoPercorso.fine_elemento(el)) * 0.5}
	_fase = "salto"
	_raddrizza = 0.0
	_hud.conta(0, false)
	_visuale.salta()


func _vola(dt: float) -> void:
	_s += _velocita() * dt
	_lin = SaltoLinea.raddrizza(_lin, dt, 0.4)
	var s0 := float(_salto.s0)
	var s1 := float(_salto.s1)
	var u := clampf((_s - s0) / (s1 - s0), 0.0, 1.0)
	_alto = 4.0 * float(_salto.h) * u * (1.0 - u)
	_incl = -INCLINAZIONE_SALTO * cos(PI * u)
	if not _salto.segnato and _s >= float(_salto.centro) - 0.3:
		_segna_esito()
	if u >= 1.0:
		_alto = 0.0
		if not _salto.segnato:
			_segna_esito()
		_i += 1
		_fase = "corsa"


func _segna_esito() -> void:
	_salto.segnato = true
	var e: Dictionary = _salto.esito
	var esito := String(e.esito)
	_esiti[_i] = esito
	_pen += int(e.penalita)
	_perdita = float(PERDITA.get(esito, 0.0))
	_rallenta = DURATA_RALLENTAMENTO
	var o: SaltoOstacolo3D = _ostacoli[_i]
	o.segna_fatto()
	var commento := SaltoRegole.giudizio(float(e.errore), _fin)
	match esito:
		"perfetto":
			_hud.mostra("Perfetto!", Color(0.85, 1.0, 0.85))
		"buono":
			# fuori dalla finestra buona ma senza errori: è andata bene, ma va detto
			var salvato := absf(float(e.errore)) > float(_fin.buono)
			_hud.mostra("Salvato!" if salvato else "Buono", Stile.CARTA, "stacco " + commento)
		"abbattuto":
			o.abbatti(float(e.errore) > 0.0)
			_regia.mostra(o)
			_hud.mostra("Barriera!", Color(1.0, 0.55, 0.45), "+4 · stacco " + commento if commento != "" else "+4")
		"acqua":
			o.spruzzo(float(_salto.s1) - float(o.el.x))
			_regia.mostra(o)
			_hud.mostra("Piede in acqua!", Color(0.7, 0.85, 1.0), "+4 · stacco " + commento if commento != "" else "+4")


# ---------------------------------------------------------------- rifiuto

func _inizia_rifiuto(motivo: String) -> void:
	_rifiuti += 1
	_pen += SaltoRegole.PEN_RIFIUTO
	_esiti[_i] = "rifiuto"
	_elim = _rifiuti >= SaltoRegole.RIFIUTI_ELIMINAZIONE
	_fase = "rifiuto"
	_sub_rifiuto = "frena"
	_v_rifiuto = _velocita()
	_pausa = PAUSA_RIFIUTO
	_controllato = -1
	_raddrizza = 0.0
	_hud.conta(0, false)
	var spiega: String = {"presto": "troppo presto", "fuori": "scarto: troppo fuori linea"}.get(motivo, "nessuno stacco")
	if _elim:
		_hud.mostra("Eliminato", Color(1.0, 0.55, 0.45), "secondo rifiuto (" + spiega + ")")
	else:
		_hud.mostra("Rifiuto", Color(1.0, 0.75, 0.4), "+4 · " + spiega)
	# in una combinazione si riparte dal primo elemento (barriere rimesse in sella)
	var primo := SaltoPercorso.primo_del_gruppo(_perc.elementi, _i)
	var el_primo: Dictionary = _perc.elementi[primo]
	_s_ripresa = float(el_primo.x) - float(el_primo.ideale) - INDIETRO_M
	for k in range(primo, _i):
		_ostacoli[k].ripristina()
		_esiti[k] = ""
	_salto["arresto"] = float(_perc.elementi[_i].x) - ARRESTO_DAVANTI_M
	_i = primo


func _rifiuta(dt: float) -> void:
	_lin = SaltoLinea.raddrizza(_lin, dt, 0.8)
	match _sub_rifiuto:
		"frena":
			var arresto := float(_salto.get("arresto", _s))
			var spazio := maxf(arresto - _s, 0.0)
			_v_rifiuto = minf(_v_rifiuto, sqrt(2.0 * DECELERAZIONE * spazio))
			_s = minf(_s + _v_rifiuto * dt, maxf(arresto, _s))
			if _v_rifiuto < 0.2:
				_v_rifiuto = 0.0
				_visuale.andatura("fermo")
				_pausa -= dt
				if _pausa <= 0.0:
					if _elim:
						_fine_giro()
						return
					_sub_rifiuto = "gira"
					_visuale.andatura("passo")
		"gira", "rigira":
			var meta := PI if _sub_rifiuto == "gira" else TAU
			_giro_y = minf(_giro_y + PI * dt / DURATA_GIRO, meta)
			if _giro_y >= meta:
				if _sub_rifiuto == "gira":
					_sub_rifiuto = "indietro"
					_visuale.andatura("trotto")
				else:
					_giro_y = 0.0
					_visuale.andatura("galoppo")
					_fase = "corsa"
		"indietro":
			_s -= VEL_INDIETRO * dt
			if _s <= _s_ripresa:
				_s = _s_ripresa
				_sub_rifiuto = "rigira"
				_visuale.andatura("passo")


# ---------------------------------------------------------------- fine del giro e classifica

func _fine_giro() -> void:
	_fase = "fine"
	_in_tempo = false
	_hud.conta(0, false)
	_v_fine = 0.0 if _elim else minf(_velocita(), VEL_DOPO_ARRIVO + 2.0)
	_visuale.andatura("trotto" if not _elim else "fermo")
	var ris := SaltoRegole.risultato_giro(_pen, _rifiuti, _tempo, float(_perc.tempo_max))
	if _elim:
		ris.eliminato = true
	if _allenamento():
		_io.giro = ris
		_concludi()
		return
	if _barrage:
		_io.barrage = ris
		_concludi()
		return
	_io.giro = ris
	var netti := SaltoRivali.netti(_partecipanti)
	if netti.size() >= 2:
		var bar := SaltoPercorso.barrage(_perc_base, _cat, _rng_rivali)
		var rivali_netti := netti.filter(func(p): return not p.giocatore)
		SaltoRivali.simula_tutti(rivali_netti, bar, _rng_rivali, true)
		if SaltoRivali.netto(ris):
			_annuncia_barrage(bar, netti.size())
			return
	_concludi()


func _dopo_arrivo(dt: float) -> void:
	## Dopo il traguardo il cavallo rallenta al trotto e si ferma.
	_v_fine = move_toward(_v_fine, 0.0, FRENATA_ARRIVO * dt)
	_s += _v_fine * dt
	_lin = SaltoLinea.raddrizza(_lin, dt, 0.6)
	if _v_fine <= 0.0 and _visuale.cavallo3d and _visuale.cavallo3d.andatura_attuale != "fermo":
		_visuale.andatura("fermo")


func _annuncia_barrage(bar: Dictionary, n: int) -> void:
	var v := SaltoUI.pannello_su(SaltoUI.velo(self), false)
	v.add_child(Stile.titolo("Barrage!"))
	v.add_child(Stile.etichetta("Percorso netto in %s s. Siete in %d a zero penalità: si decide sul barrage, %d ostacoli, conta il tempo." %
		[SaltoRegole.testo_tempo(float(_io.giro.tempo)), n, int(bar.numeri)]))
	var tempi := _partecipanti.filter(func(p): return not p.giocatore and not p.barrage.is_empty())
	v.add_child(Stile.etichetta("Già partiti:", Stile.DIM_PICCOLO, Stile.CUOIO))
	for p in tempi:
		v.add_child(Stile.etichetta("%s — %s" % [p.nome, SaltoRegole.testo_risultato(p.barrage)], Stile.DIM_PICCOLO))
	var vai := Stile.tasto("Al barrage")
	var velo_nodo: Node = v.get_parent().get_parent().get_parent()
	var parti := func():
		if not is_instance_valid(velo_nodo):
			return
		velo_nodo.queue_free()
		_barrage = true
		_prepara_giro(bar)
		_hud.mostra("Barrage", Stile.CARTA, "ogni decimo conta")
	vai.pressed.connect(parti)
	v.add_child(vai)
	if _bot:
		get_tree().create_timer(PAUSA_BOT).timeout.connect(parti)


func _concludi() -> void:
	var netto := SaltoRivali.netto(_io.giro)
	var st: Dictionary = Gioco.s.get_or_add("salto", SaltoRegole.stato_predefinito())
	if _allenamento():
		var riep := SaltoRegole.aggiorna_cavallo(_cav, _cat, 0, netto)
		Gioco.salva()
		Gioco.cambiato.emit()
		_pannello_allenamento(riep)
		return
	var classificati := SaltoRivali.classifica(_partecipanti)
	var pos := SaltoRivali.posizione_giocatore(classificati)
	var premio := SaltoRegole.premio(_cat, pos)
	if premio > 0:
		Gioco.guadagna(premio)
	var riep := SaltoRegole.aggiorna_cavallo(_cav, _cat, pos, netto)
	var rec := SaltoRegole.registra(st, _cat.id, pos, _io.giro)
	Gioco.salva()
	Gioco.cambiato.emit()
	_pannello_classifica(classificati, pos, premio, riep, rec)


func _pannello_classifica(classificati: Array, pos: int, premio: int, riep: Dictionary, rec: Dictionary) -> void:
	var v := SaltoUI.pannello_su(SaltoUI.velo(self))
	v.add_child(Stile.titolo("Classifica"))
	var con_barrage := classificati.any(func(p): return not p.barrage.is_empty())
	var sotto := Stile.etichetta("%s · tempo accordato %d s%s" % [_cat.nome, int(_perc_base.tempo_max),
		" · con barrage" if con_barrage else ""], Stile.DIM_PICCOLO, Stile.CUOIO)
	sotto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sotto)
	v.add_child(SaltoUI.intestazione(con_barrage))
	v.add_child(SaltoUI.elenco(classificati, con_barrage))
	var esito := "Eliminato." if pos == 0 else "Ti sei classificato %s." % SaltoUI.ordinale(pos)
	if premio > 0:
		esito += " Premio: %d monete." % premio
	var l := Stile.etichetta(esito, Stile.DIM_TESTO, Stile.VERDE if premio > 0 else Stile.INCHIOSTRO)
	v.add_child(l)
	var righe := "%s: salto +%d, esperienza +%d, energia %d" % [_cav.nome, int(riep.salto), int(riep.xp), int(riep.energia)]
	if rec.get("nuovo_piazzamento", false) and pos >= 1:
		righe += "\nNuovo miglior piazzamento in %s!" % _cat.nome
	if pos >= 1 and pos <= 3:
		var i := SaltoRegole.indice(_cat.id)
		if i + 1 < SaltoRegole.CATEGORIE.size():
			righe += "\n%s è aperta." % SaltoRegole.CATEGORIE[i + 1].nome
	v.add_child(Stile.etichetta(righe, Stile.DIM_PICCOLO))
	_tasti_fine(v)


func _pannello_allenamento(riep: Dictionary) -> void:
	var v := SaltoUI.pannello_su(SaltoUI.velo(self), false)
	v.add_child(Stile.titolo("Allenamento finito"))
	var r: Dictionary = _io.giro
	var testo := "Eliminato dopo due rifiuti." if r.eliminato else "%d penalità in %s s." % [int(r.penalita), SaltoRegole.testo_tempo(float(r.tempo))]
	v.add_child(Stile.etichetta(testo))
	v.add_child(Stile.etichetta(_riassunto_esiti(), Stile.DIM_PICCOLO, Stile.CUOIO))
	v.add_child(Stile.etichetta("%s: salto +%d, esperienza +%d, energia %d" % [_cav.nome, int(riep.salto), int(riep.xp), int(riep.energia)], Stile.DIM_PICCOLO))
	_tasti_fine(v)


func _riassunto_esiti() -> String:
	var conta := {}
	for e in _esiti:
		if e != "":
			conta[e] = int(conta.get(e, 0)) + 1
	return "Stacchi perfetti %d, buoni %d, barriere %d, rifiuti %d" % [int(conta.get("perfetto", 0)),
		int(conta.get("buono", 0)), int(conta.get("abbattuto", 0)) + int(conta.get("acqua", 0)), _rifiuti]


func _tasti_fine(v: VBoxContainer) -> void:
	var t := Stile.tasto("Torna al salto")
	t.pressed.connect(func(): Gioco.apri("salto"))
	v.add_child(t)
	var hub := Stile.tasto("Scuderia", false)
	hub.pressed.connect(func(): Gioco.apri("hub"))
	v.add_child(hub)


# ---------------------------------------------------------------- scena e HUD

func _aggiorna_scena(delta: float) -> void:
	## Mette il cavallo (e la camera) sulla linea: punto del tracciato + scarto, direzione + errore, quota del volo.
	var ps := SaltoTracciato.posa(_tr, _s)
	var phi := float(ps.phi)
	var pos: Vector2 = Vector2(ps.pos) + SaltoTracciato.destra(phi) * float(_lin.d)
	_visuale.transform = SaltoCampo3D.trasforma(pos, phi + float(_lin.e) + _giro_y, _alto)
	var t := 1.0 - exp(-4.0 * delta)
	var guarda := 0.0
	if _fase == "corsa":
		guarda = clampf((SaltoTracciato.svolta(_tr, _s, SGUARDO_AVANTI) - float(_lin.e)) * SGUARDO_K, -SGUARDO_MAX, SGUARDO_MAX)
	_sguardo = lerpf(_sguardo, guarda, t)
	_visuale.sguardo = _sguardo
	if _fase != "salto":
		_incl = lerpf(_incl, 0.0, t)
	_visuale.inclinazione_extra = _incl
	_compensa_salto(delta)


func _compensa_salto(delta: float) -> void:
	## Nell'animazione del salto il corpo del cavallo avanza e si alza dentro il modello: la camera lo seguirebbe solo
	## a metà (VisualeFantino.MOLLEGGIO) e finirebbe dietro la sella. Durante il salto spostiamo il cavallo all'indietro
	## di quanto si muovono gli occhi: il fantino resta in sella, il collo fa la sua bascule davanti a lui; la quota la
	## dà la parabola del volo.
	var c3 := _visuale.cavallo3d
	if c3 == null:
		return
	if _occhi == null:
		_occhi = c3.attacco("Torso2").get_node_or_null("Occhi")
		if _occhi == null:
			return
		_occhi_riposo = _visuale.to_local(_occhi.global_position) - c3.position
	var ora := _visuale.to_local(_occhi.global_position) - c3.position
	var t := 1.0 - exp(-8.0 * delta)
	_peso_salto = lerpf(_peso_salto, 1.0 if c3.in_salto() else 0.0, t)
	if not c3.in_salto():
		_occhi_riposo = _occhi_riposo.lerp(ora, 1.0 - exp(-1.5 * delta))
	c3.position = -(ora - _occhi_riposo) * _peso_salto


func _aggiorna_hud() -> void:
	var fase := "Barrage" if _barrage else ("%d cm" % int(_cat.altezza) if _allenamento() else "Percorso base")
	var etichette := []
	for el in _perc.elementi:
		etichette.append(SaltoPercorso.etichetta(el))
	var numero := int(_perc.numeri) + 1
	var prossimo := "Arrivo" if _fase != "fine" else "Giro concluso"
	if _i < _perc.elementi.size():
		var el: Dictionary = _perc.elementi[_i]
		numero = int(el.num)
		var comb := ""
		if int(el.get("falcate", 0)) > 0:
			comb = " · %d falcat%s" % [int(el.falcate), "a" if int(el.falcate) == 1 else "e"]
		prossimo = "%s  %s%s" % [SaltoPercorso.etichetta(el), SaltoPercorso.descrizione(el), comb]
	_hud.aggiorna({
		"cat": "%s · %s" % [_cat.breve, fase], "tempo": _tempo, "tempo_max": float(_perc.tempo_max),
		"pen": _pen + SaltoRegole.penalita_tempo(_tempo, float(_perc.tempo_max)), "rifiuti": _rifiuti,
		"numero": numero, "numeri": int(_perc.numeri), "prossimo": prossimo, "aiuto": _testo_aiuto(),
		"esiti": _esiti, "etichette": etichette, "i": _i, "fine": _fase == "fine",
		"scarto": float(_lin.d), "linea": SaltoLinea.esito(float(_lin.d)),
		"svolta": SaltoTracciato.svolta(_tr, _s, SGUARDO_AVANTI) if _fase == "corsa" else 0.0,
	})


func _testo_aiuto() -> String:
	if _fase == "rifiuto":
		return "Il cavallo si è fermato: torna indietro e riparte."
	if _bot:
		return "Prova automatica: linea e stacco ideali."
	if _i < _perc.elementi.size() and _fase == "corsa":
		var err := _errore(_perc.elementi[_i])
		if err >= -SaltoFalcate.lunghezza(_velocita()) * 2.5:
			return "Conta le falcate e scorri in su sull'1." + (" La zona chiara è la battuta." if _zona else "")
	if absf(SaltoTracciato.svolta(_tr, _s, SGUARDO_AVANTI)) > 0.12:
		return "Curva: trascina il dito verso dove gira la linea."
	return "Trascina a destra e a sinistra per restare sulla linea battuta."


func _nessun_cavallo() -> void:
	Stile.sfondo(self)
	var v := Stile.colonna(self)
	var h := HBoxContainer.new()
	h.add_child(SaltoUI.tasto_indietro(func(): Gioco.apri("salto")))
	v.add_child(h)
	v.add_child(Stile.titolo("Nessun cavallo in gara"))
	v.add_child(Stile.etichetta("Per gareggiare serve un cavallo di almeno %d anni. Passa dal mercato o aspetta che i puledri crescano." % int(Cavallo.ETA_MONTABILE)))
