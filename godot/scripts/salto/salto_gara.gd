extends Control
## Gara di salto ostacoli vista di lato. arg {id: cavallo, gara: id categoria o "allenamento"}.
## Senza arg: primo cavallo adatto, categoria Ludica. Il cavallo galoppa da solo; il tocco è lo stacco.
## Argomenti di prova (dopo --): --bot (stacca da solo nel punto ideale), --errore=M (il bot stacca M metri dopo
## il punto ideale; negativo = presto), --veloce=N (accelera), --gara=ID (categoria).

var arg: Dictionary = {}

const PX_M := SaltoOstacoloVista.PX_M
const CM_PX := SaltoOstacoloVista.CM_PX
const X_CAVALLO := 0.28          ## posizione del cavallo sullo schermo (frazione della larghezza)
const Y_TERRA := 0.67            ## linea del galoppo (frazione dell'altezza)
const SCALA_CAVALLO := 0.55
const AVVIO_M := -8.0            ## si parte al galoppo prima della linea di partenza
const HUD_ALTO := 108.0          ## i tocchi qui sopra non sono stacchi
const ALZO_PX := 18.0            ## margine sopra la barriera al culmine della parabola
const ALZO_ABBATTUTO_PX := 2.0
const ALZO_RIVIERA_PX := 30.0
const DECELERAZIONE := 9.0       ## m/s² quando il cavallo si rifiuta
const ARRESTO_DAVANTI_M := 1.5   ## dove si ferma l'origine del cavallo davanti al primo piano
const PAUSA_RIFIUTO := 0.8
const INDIETRO_M := 9.0          ## dopo un rifiuto torna indietro di tanto per riprendere lo slancio
const VEL_INDIETRO := 2.6
const DURATA_RALLENTAMENTO := 1.0
const PERDITA := {"perfetto": 0.0, "buono": 0.3, "abbattuto": 0.5, "acqua": 0.5}
const MOLT_BARRAGE := 1.04
const PAUSA_BOT := 1.5
const Z_HUD := 5                 ## indicatori sopra il campo (ritti vicini e cavallo usano z 1-3)
const COLORE_ESITO := {"perfetto": Color(0.20, 0.55, 0.30), "buono": Color(0.55, 0.70, 0.35),
	"abbattuto": Color(0.75, 0.20, 0.15), "acqua": Color(0.20, 0.45, 0.80), "rifiuto": Color(0.90, 0.55, 0.15)}

var _cav: Dictionary = {}
var _cat: Dictionary = {}
var _perc: Dictionary = {}
var _perc_base: Dictionary = {}
var _fin: Dictionary = {}
var _cap := 0.0
var _v_base := 5.0
var _zona := true
var _rng: RandomNumberGenerator
var _rng_rivali: RandomNumberGenerator
var _partecipanti: Array = []
var _io: Dictionary = {}
var _barrage := false

var _fase := "corsa"             ## corsa | salto | rifiuto | fine
var _x := AVVIO_M                ## metri, origine del cavallo (0 = linea di partenza)
var _alto := 0.0                 ## pixel sopra terra
var _v_rifiuto := 0.0
var _sub_rifiuto := ""
var _pausa := 0.0
var _x_ripresa := 0.0
var _salto: Dictionary = {}
var _i := 0                      ## prossimo elemento da saltare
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

var _campo: SaltoCampo
var _mondo: Node2D
var _ombra: Node2D
var _vista: CavalloVista
var _ostacoli: Array = []
var _lbl_cat: Label
var _lbl_tempo: Label
var _lbl_pen: Label
var _lbl_rif: Label
var _messaggio: Label
var _sotto_msg: Label
var _lbl_prossimo: Label
var _lbl_aiuto: Label
var _progresso: Control
var _freccia: Node2D
var _tween_msg: Tween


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
	var tag := "salto|%s|%d|%d" % [_cat.id, int(_cav.id), int(_cav.get("gare", 0))]
	_perc_base = SaltoPercorso.genera(_cat, Gioco.rng(tag + "|percorso"))
	_rng = Gioco.rng(tag + "|stacchi")
	_rng_rivali = Gioco.rng(tag + "|rivali")
	_io = {"nome": "%s su %s" % ["Tu", String(_cav.nome)], "giocatore": true, "giro": {}, "barrage": {}}
	if not _allenamento():
		_partecipanti = SaltoRivali.genera(_cat, _rng_rivali)
		SaltoRivali.simula_tutti(_partecipanti, _perc_base, _rng_rivali)
	_partecipanti.append(_io)
	_costruisci_scena()
	_costruisci_hud()
	_prepara_giro(_perc_base)
	_mostra("Tocca per staccare", Stile.CARTA, "quando il cavallo entra nella zona chiara" if _zona else "a occhio: la zona di battuta qui non c'è")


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
	_campo = SaltoCampo.new()
	add_child(_campo)
	_mondo = Node2D.new()
	add_child(_mondo)
	_ombra = Node2D.new()
	_ombra.z_index = 1
	_ombra.draw.connect(_disegna_ombra)
	_mondo.add_child(_ombra)
	_vista = CavalloVista.new()
	_vista.z_index = 2
	_vista.scale = Vector2(SCALA_CAVALLO, SCALA_CAVALLO)
	_vista.imposta(_cav, Gioco.oggi())
	_vista.imposta_andatura("galoppo")
	_mondo.add_child(_vista)


func _costruisci_hud() -> void:
	var barra := ColorRect.new()
	barra.color = Color(Stile.CARTA, 0.92)
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.set_anchors_preset(Control.PRESET_TOP_WIDE)
	barra.custom_minimum_size = Vector2(0, HUD_ALTO)
	barra.z_index = Z_HUD
	add_child(barra)
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_TOP_WIDE)
	h.offset_left = 12
	h.offset_right = -14
	h.offset_top = 46
	h.add_theme_constant_override("separation", 12)
	h.z_index = Z_HUD
	add_child(h)
	var indietro := SaltoUI.tasto_indietro(func(): Gioco.apri("salto"))
	indietro.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(indietro)
	var sx := VBoxContainer.new()
	sx.add_theme_constant_override("separation", -2)
	sx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sx)
	_lbl_cat = Stile.etichetta("", Stile.DIM_PICCOLO, Stile.CUOIO)
	sx.add_child(_lbl_cat)
	_lbl_tempo = Stile.etichetta("", 22)
	sx.add_child(_lbl_tempo)
	var dx := VBoxContainer.new()
	dx.add_theme_constant_override("separation", -2)
	dx.custom_minimum_size = Vector2(96, 0)
	h.add_child(dx)
	_lbl_rif = Stile.etichetta("", Stile.DIM_PICCOLO, Stile.CUOIO)
	_lbl_rif.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dx.add_child(_lbl_rif)
	_lbl_pen = Stile.etichetta("", 22, Stile.ROSSO)
	_lbl_pen.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dx.add_child(_lbl_pen)
	for l in [_lbl_cat, _lbl_tempo, _lbl_rif, _lbl_pen]:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
	_lbl_cat.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_cat.clip_text = true
	_costruisci_messaggi()
	_costruisci_basso()
	_freccia = Node2D.new()
	_freccia.z_index = Z_HUD
	_freccia.draw.connect(_disegna_freccia)
	add_child(_freccia)


func _costruisci_messaggi() -> void:
	_messaggio = Stile.etichetta("", 36, Stile.CARTA)
	_messaggio.autowrap_mode = TextServer.AUTOWRAP_OFF
	_messaggio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_messaggio.add_theme_constant_override("outline_size", 10)
	_messaggio.add_theme_color_override("font_outline_color", Color(0.15, 0.11, 0.08, 0.85))
	_messaggio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_messaggio.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_messaggio.z_index = Z_HUD
	add_child(_messaggio)
	_sotto_msg = Stile.etichetta("", 17, Stile.CARTA)
	_sotto_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sotto_msg.add_theme_constant_override("outline_size", 6)
	_sotto_msg.add_theme_color_override("font_outline_color", Color(0.15, 0.11, 0.08, 0.85))
	_sotto_msg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sotto_msg.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_sotto_msg.z_index = Z_HUD
	add_child(_sotto_msg)


func _costruisci_basso() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", SaltoUI.riquadro(Color(Stile.CARTA, 0.88)))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	p.offset_left = 12
	p.offset_right = -12
	p.offset_bottom = -26
	p.offset_top = -132
	p.z_index = Z_HUD
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	_progresso = Control.new()
	_progresso.custom_minimum_size = Vector2(0, 26)
	_progresso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progresso.draw.connect(_disegna_progresso)
	v.add_child(_progresso)
	_lbl_prossimo = Stile.etichetta("", Stile.DIM_TESTO)
	v.add_child(_lbl_prossimo)
	_lbl_aiuto = Stile.etichetta("", Stile.DIM_PICCOLO, Stile.CUOIO)
	v.add_child(_lbl_aiuto)


func _prepara_giro(perc: Dictionary) -> void:
	_perc = perc
	for o in _ostacoli:
		o.queue_free()
	_ostacoli.clear()
	for el in perc.elementi:
		var o := SaltoOstacoloVista.new()
		o.position = Vector2(float(el.x) * PX_M, 0)
		o.imposta(el, _zona, _fin)
		_mondo.add_child(o)
		_ostacoli.append(o)
	_campo.linee = [{"x": 0.0, "testo": "PARTENZA"}, {"x": float(perc.arrivo) * PX_M, "testo": "ARRIVO"}]
	_esiti = []
	_esiti.resize(perc.elementi.size())
	_esiti.fill("")
	_x = AVVIO_M
	_alto = 0.0
	_i = 0
	_tempo = 0.0
	_in_tempo = false
	_pen = 0
	_rifiuti = 0
	_elim = false
	_rallenta = 0.0
	_fase = "corsa"
	_vista.guarda_sinistra = false
	_vista.imposta_andatura("galoppo")
	var fase := "Barrage" if _barrage else ("%d cm" % int(_cat.altezza) if _allenamento() else "Percorso base")
	_lbl_cat.text = "%s · %s" % [_cat.breve, fase]
	_aggiorna_hud()


# ---------------------------------------------------------------- ciclo

func _process(delta: float) -> void:
	if _cav.is_empty():
		return
	var dt := delta * _veloce
	if _in_tempo and _fase != "fine":
		_tempo += dt
	match _fase:
		"corsa":
			_corri(dt)
		"salto":
			_vola(dt)
		"rifiuto":
			_rifiuta(dt)
	_aggiorna_scena(delta)
	_aggiorna_hud()


func _velocita() -> float:
	var v := _v_base * (MOLT_BARRAGE if _barrage else 1.0)
	if _rallenta > 0.0:
		v *= 1.0 - _perdita
	return v


func _errore(el: Dictionary) -> float:
	## Metri rispetto al punto di battuta ideale: negativo = presto, positivo = tardi.
	return _x - (float(el.x) - float(el.ideale))


func _corri(dt: float) -> void:
	_rallenta = maxf(0.0, _rallenta - dt)
	_x += _velocita() * dt
	if not _in_tempo and _x >= 0.0 and _tempo == 0.0:
		_in_tempo = true
	if _i < _perc.elementi.size():
		var el: Dictionary = _perc.elementi[_i]
		var err := _errore(el)
		if _bot and err >= _bot_errore:
			_stacca()
		elif SaltoRegole.esito_mancato(err, el, _fin):
			_inizia_rifiuto("sotto")
	elif _x >= float(_perc.arrivo):
		_fine_giro()


func _unhandled_input(event: InputEvent) -> void:
	var tocco: bool = event is InputEventScreenTouch and event.pressed and event.position.y > HUD_ALTO
	if tocco or event.is_action_pressed("ui_accept"):
		_tocco()


func _tocco() -> void:
	# senza cavallo (arg vuoto o id inesistente) il percorso non c'è
	if _cav.is_empty() or not _perc.has("elementi") or _fase != "corsa" or _i >= _perc.elementi.size():
		return
	if _errore(_perc.elementi[_i]) < -SaltoRegole.ZONA_APPROCCIO:
		return   # nessun ostacolo in avvicinamento: il tocco non conta
	_stacca()


func _stacca() -> void:
	var el: Dictionary = _perc.elementi[_i]
	var e := SaltoRegole.esito_stacco(_errore(el), el, _fin, _cap, _rng)
	if e.esito == "rifiuto":
		_inizia_rifiuto("presto")
		return
	var x1 := _x + SaltoPercorso.lunghezza_salto(el)
	var h := float(el.altezza) * CM_PX + ALZO_PX
	if el.tipo == "riviera":
		var fine := SaltoPercorso.fine_elemento(el)
		x1 = fine - 0.6 if e.esito == "acqua" else maxf(x1, fine + 0.7)
		h = ALZO_RIVIERA_PX
	elif e.esito == "abbattuto":
		h = float(el.altezza) * CM_PX + ALZO_ABBATTUTO_PX
	_salto = {"x0": _x, "x1": x1, "h": h, "esito": e, "segnato": false,
		"centro": (float(el.x) + SaltoPercorso.fine_elemento(el)) * 0.5}
	_fase = "salto"
	_vista.salta((x1 - _x) / _velocita() / _veloce)


func _vola(dt: float) -> void:
	_x += _velocita() * dt
	var x0 := float(_salto.x0)
	var x1 := float(_salto.x1)
	var s := clampf((_x - x0) / (x1 - x0), 0.0, 1.0)
	_alto = 4.0 * float(_salto.h) * s * (1.0 - s)
	if not _salto.segnato and _x >= float(_salto.centro) - 0.3:
		_segna_esito()
	if s >= 1.0:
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
	var o: SaltoOstacoloVista = _ostacoli[_i]
	o.fatto = true
	o.queue_redraw()
	var commento := SaltoRegole.giudizio(float(e.errore), _fin)
	match esito:
		"perfetto":
			_mostra("Perfetto!", Color(0.85, 1.0, 0.85))
		"buono":
			# fuori dalla finestra buona ma senza errori: è andata bene, ma va detto
			var salvato := absf(float(e.errore)) > float(_fin.buono)
			_mostra("Salvato!" if salvato else "Buono", Stile.CARTA, "stacco " + commento)
		"abbattuto":
			o.abbatti(float(e.errore) > 0.0)
			_mostra("Barriera!", Color(1.0, 0.55, 0.45), "+4 · stacco " + commento if commento != "" else "+4")
		"acqua":
			o.spruzzo(float(_salto.x1) - float(o.el.x))
			_mostra("Piede in acqua!", Color(0.7, 0.85, 1.0), "+4 · stacco " + commento if commento != "" else "+4")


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
	var spiega := "troppo presto" if motivo == "presto" else "nessuno stacco"
	if _elim:
		_mostra("Eliminato", Color(1.0, 0.55, 0.45), "secondo rifiuto (" + spiega + ")")
	else:
		_mostra("Rifiuto", Color(1.0, 0.75, 0.4), "+4 · " + spiega)
	# in una combinazione si riparte dal primo elemento (barriere rimesse in sella)
	var primo := SaltoPercorso.primo_del_gruppo(_perc.elementi, _i)
	var el_primo: Dictionary = _perc.elementi[primo]
	_x_ripresa = float(el_primo.x) - float(el_primo.ideale) - INDIETRO_M
	for k in range(primo, _i):
		_ostacoli[k].ripristina()
		_esiti[k] = ""
	_salto["arresto"] = float(_perc.elementi[_i].x) - ARRESTO_DAVANTI_M
	_i = primo


func _rifiuta(dt: float) -> void:
	match _sub_rifiuto:
		"frena":
			var arresto := float(_salto.get("arresto", _x))
			var spazio := maxf(arresto - _x, 0.0)
			_v_rifiuto = minf(_v_rifiuto, sqrt(2.0 * DECELERAZIONE * spazio))
			_x = minf(_x + _v_rifiuto * dt, maxf(arresto, _x))
			if _v_rifiuto < 0.2:
				_v_rifiuto = 0.0
				_vista.imposta_andatura("fermo")
				_pausa -= dt
				if _pausa <= 0.0:
					if _elim:
						_fine_giro()
						return
					_sub_rifiuto = "indietro"
					_vista.guarda_sinistra = true
					_vista.imposta_andatura("trotto")
		"indietro":
			_x -= VEL_INDIETRO * dt
			if _x <= _x_ripresa:
				_x = _x_ripresa
				_vista.guarda_sinistra = false
				_vista.imposta_andatura("galoppo")
				_fase = "corsa"


# ---------------------------------------------------------------- fine del giro e classifica

func _fine_giro() -> void:
	_fase = "fine"
	_in_tempo = false
	_vista.imposta_andatura("trotto" if not _elim else "fermo")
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
		_mostra("Barrage", Stile.CARTA, "ogni decimo conta")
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


# ---------------------------------------------------------------- disegno e HUD

func _terra() -> float:
	return size.y * Y_TERRA


func _aggiorna_scena(delta: float) -> void:
	var cam_x := _x * PX_M - size.x * X_CAVALLO
	_campo.aggiorna(cam_x, size, _terra(), delta)
	_mondo.position = Vector2(-cam_x, _terra())
	_vista.position = Vector2(_x * PX_M, -_alto)
	_ombra.queue_redraw()
	_freccia.queue_redraw()
	_messaggio.position.y = _terra() - 250.0
	_sotto_msg.position.y = _terra() - 200.0


func _disegna_ombra() -> void:
	var k := clampf(1.0 - _alto / 140.0, 0.4, 1.0)
	_ombra.draw_set_transform(Vector2(_x * PX_M, 2.0), 0.0, Vector2(1.0, 0.22))
	_ombra.draw_circle(Vector2.ZERO, 62.0 * k, Color(0.25, 0.18, 0.1, 0.22 * k))
	_ombra.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _disegna_freccia() -> void:
	## Prossimo ostacolo ancora fuori dallo schermo: cartellino sul bordo destro con numero e distanza.
	if _fase == "fine" or _i >= _perc.elementi.size():
		return
	var el: Dictionary = _perc.elementi[_i]
	var sx := (float(el.x) - _x) * PX_M + size.x * X_CAVALLO
	if sx < size.x + 10.0:
		return
	var metri := int(round(float(el.x) - _x))
	var r := Rect2(size.x - 92.0, _terra() - 150.0, 80.0, 30.0)
	_freccia.draw_rect(r, Color(Stile.CARTA, 0.85))
	var font := ThemeDB.fallback_font
	_freccia.draw_string(font, r.position + Vector2(6, 21), "%s · %d m" % [SaltoPercorso.etichetta(el), metri],
		HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 18.0, 14, Stile.INCHIOSTRO)
	var p := r.position + Vector2(r.size.x - 4.0, r.size.y * 0.5)
	_freccia.draw_colored_polygon(PackedVector2Array([p + Vector2(-9, -7), p, p + Vector2(-9, 7)]), Stile.VERDE)


func _aggiorna_hud() -> void:
	_lbl_tempo.text = "%s s  /  %d" % [("%.1f" % _tempo).replace(".", ","), int(_perc.tempo_max)]
	if _in_tempo and _tempo > float(_perc.tempo_max):
		_lbl_tempo.add_theme_color_override("font_color", Stile.ROSSO)
	else:
		_lbl_tempo.add_theme_color_override("font_color", Stile.INCHIOSTRO)
	var pen_t := SaltoRegole.penalita_tempo(_tempo, float(_perc.tempo_max))
	_lbl_pen.text = "%d pen." % (_pen + pen_t)
	_lbl_pen.add_theme_color_override("font_color", Stile.VERDE if _pen + pen_t == 0 else Stile.ROSSO)
	_lbl_rif.text = "Rifiuti %d/2" % _rifiuti if _rifiuti > 0 else "Penalità"
	if _i < _perc.elementi.size():
		var el: Dictionary = _perc.elementi[_i]
		var comb := ""
		if int(el.get("falcate", 0)) > 0:
			comb = " · %d falcat%s" % [int(el.falcate), "a" if int(el.falcate) == 1 else "e"]
		_lbl_prossimo.text = "%s  %s%s" % [SaltoPercorso.etichetta(el), SaltoPercorso.descrizione(el), comb]
	else:
		_lbl_prossimo.text = "Arrivo" if _fase != "fine" else "Giro concluso"
	_lbl_aiuto.text = _testo_aiuto()
	_progresso.queue_redraw()


func _testo_aiuto() -> String:
	if _fase == "rifiuto":
		return "Il cavallo si è fermato: torna indietro e riparte."
	if _bot:
		return "Prova automatica: stacco nel punto ideale."
	if _zona:
		return "Tocca quando il cavallo entra nella zona chiara."
	return "Tocca per staccare: qui si salta a occhio."


func _disegna_progresso() -> void:
	var n := _esiti.size()
	if n == 0:
		return
	var w := _progresso.size.x
	var passo := w / float(n)
	var font := ThemeDB.fallback_font
	for k in n:
		var c := Vector2(passo * (k + 0.5), 13.0)
		var e := String(_esiti[k])
		var col: Color = COLORE_ESITO.get(e, Stile.CARTA_SCURA)
		_progresso.draw_circle(c, 10.0 if k == _i and _fase != "fine" else 8.0, col)
		if k == _i and _fase != "fine":
			_progresso.draw_arc(c, 12.0, 0.0, TAU, 24, Stile.INCHIOSTRO, 1.5)
		var etichetta := SaltoPercorso.etichetta(_perc.elementi[k])
		if passo >= 22.0:
			_progresso.draw_string(font, c + Vector2(-12, 4), etichetta, HORIZONTAL_ALIGNMENT_CENTER, 24, 9,
				Stile.CARTA if e != "" else Stile.INCHIOSTRO)


func _mostra(testo: String, colore: Color, sotto: String = "") -> void:
	_messaggio.text = testo
	_messaggio.add_theme_color_override("font_color", colore)
	_sotto_msg.text = sotto
	if _tween_msg:
		_tween_msg.kill()
	_messaggio.modulate.a = 1.0
	_sotto_msg.modulate.a = 1.0
	_messaggio.pivot_offset = Vector2(size.x * 0.5, 22)
	_messaggio.scale = Vector2(1.25, 1.25)
	_tween_msg = create_tween()
	_tween_msg.tween_property(_messaggio, "scale", Vector2.ONE, 0.18)
	_tween_msg.tween_interval(1.1 / _veloce)
	_tween_msg.tween_property(_messaggio, "modulate:a", 0.0, 0.4)
	_tween_msg.parallel().tween_property(_sotto_msg, "modulate:a", 0.0, 0.4)


func _nessun_cavallo() -> void:
	Stile.sfondo(self)
	var v := Stile.colonna(self)
	var h := HBoxContainer.new()
	h.add_child(SaltoUI.tasto_indietro(func(): Gioco.apri("salto")))
	v.add_child(h)
	v.add_child(Stile.titolo("Nessun cavallo in gara"))
	v.add_child(Stile.etichetta("Per gareggiare serve un cavallo di almeno %d anni. Passa dal mercato o aspetta che i puledri crescano." % int(Cavallo.ETA_MONTABILE)))
