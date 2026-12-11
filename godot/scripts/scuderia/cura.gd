extends Control
## Cura di un cavallo in 3D (arg {id}; senza arg il primo): il box della scuderia con il cavallo vero al centro.
## Trascina per girargli intorno, pizzica (o +/−) per avvicinarti. Spazzola = strofina sulle macchie di fango;
## tocca uno zoccolo per pulirlo (alza la gamba), il muso per le coccole; cibo e acqua vanno nella mangiatoia e nel
## secchio e il cavallo ci va a mangiare. Barre e tasti nel pannello in basso.
## La logica (effetti e limiti giornalieri) è in Cure; qui ci sono scena, tocchi e risposte del cavallo.

var arg: Dictionary = {}

const ALTEZZA_AZIONE := 54
const NOME_MAX := 18
const SOGLIA_TOCCO := 14.0      # punti: sotto questo spostamento un tocco non è un trascinamento
const TEMPO_TOCCO := 450        # ms
const DURATA_PASTO := 3.2
const POSTO_FANTINO := Vector3(-1.35, 0.0, -1.75)
const DISTANZA_FANTINO := 0.7   # metri dalla linea di vista sotto cui il fantino non si mostra   # vicino alla testa, dal lato sinistro
## Attrezzi da prendere (poi si usa il dito sul cavallo) e cibo da trascinare dove va.
const ATTREZZI := [["spazzola", "Spazzola"], ["curasnetta", "Curasnetta"], ["allenamento", "Allenamento"]]
const CIBI := [["fieno", "Fieno"], ["avena", "Avena"], ["carote", "Carota"], ["mele", "Mela"], ["zollette", "Zolletta"]]
const SPIEGA := "Accarezza il muso col dito. Trascina il cibo dove va. Tieni premuto sul secchio per l'acqua."
## Risposte del cavallo, scritte (scelta grafica: casualità libera).
const RISPOSTE := {
	"fieno": ["Mastica il fieno con calma.", "Affonda il muso nella mangiatoia."],
	"avena": ["Sbuffa e finisce l'avena in un attimo.", "Raspa contento con l'anteriore."],
	"carote": ["Crunch. Orecchie dritte verso di te.", "Allunga il collo per la carota."],
	"mele": ["Prende la mela con le labbra, delicato.", "Un nitrito basso, soddisfatto."],
	"zollette": ["Ti cerca le tasche con il muso.", "Orecchie avanti: ne vorrebbe un'altra."],
	"troppo": ["Troppo zucchero: scuote la testa, nervoso."],
	"acqua": ["Beve a lunghi sorsi.", "Gioca con l'acqua e ti schizza."],
	"zoccoli": ["Alza il piede da sé, paziente.", "Zoccoli puliti, ferri a posto."],
	"coccole": ["Abbassa la testa e chiude gli occhi.", "Un nitrito sommesso: si fida di te."],
	"spazzola": ["Il mantello brilla. Si scrolla soddisfatto.", "Lucido come per un concorso."],
	"allenamento": ["Lavoro in piano: transizioni e circoli.", "Sudato ma attento: buona sessione."],
}

var _c: Dictionary = {}
var _vista: SubViewportContainer
var _camera: CameraOrbita
var _box: ScuderiaBox3D
var _cavallo: CavalloCura3D
var _fantino: Node3D
var _scia: ScuderiaScia
var _segno: ScuderiaSpazzola
var _titolo: Label
var _info: Label
var _campo_nome: LineEdit
var _riga_rinomina: HBoxContainer
var _pannello: VBoxContainer
var _fondo: PanelContainer
var _azioni: GridContainer
var _tasti := {}
var _scelta_allenamento: VBoxContainer
var _messaggio: Label
var _strumento := ""       ## "" (mani), "spazzola", "curasnetta"
var _spazzolando: bool:
	get:
		return _strumento == "spazzola"
var _trasporto := ""       ## il cibo che il dito sta trascinando
var _fantasma: PanelContainer
var _carezza := 0.0        ## punti di dito già passati sul muso/collo
var _zoccolo := -1         ## gamba alzata per pulirla con la curasnetta
var _strofinio := 0.0
var _riempimento := 0.0    ## secchio sotto il dito: 0..1
var _acqua_prima := 0.0
var _dita := {}            ## indice del dito → posizione
var _trascina := ""        ## "ruota", "spazzola", "pizzica"
var _mosso := 0.0
var _inizio := 0
var _pizzico := 0.0


func _ready() -> void:
	_c = Gioco.cavallo(int(arg.get("id", -1)))
	if _c.is_empty() and not Gioco.cavalli().is_empty():
		_c = Gioco.cavalli()[0]
	Stile.sfondo(self)
	if _c.is_empty():
		var v := Stile.colonna(self)
		v.add_child(ScuderiaUi.intestazione("Cura", "scuderia"))
		v.add_child(Stile.etichetta("Nessun cavallo in scuderia."))
		return
	_costruisci_3d()
	_costruisci_tocco()
	_costruisci_hud()
	_aggiorna()
	get_tree().create_timer(0.4).timeout.connect(_azione_di_prova)


func _process(delta: float) -> void:
	if _cavallo == null:
		return
	if _trascina == "secchio":
		_riempi_secchio(delta)
	_camera.bersaglio = _cavallo.global_position + Vector3(0, 1.05, 0)
	_box.aggiorna_pareti(_camera.global_position)
	# il fantino si scansa (sparisce) quando sta tra la camera e il cavallo
	var a := _camera.global_position
	var b := _camera.bersaglio
	var p := _fantino.global_position + Vector3(0, 1.0, 0)
	var t := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.001), 0.0, 1.0)
	_fantino.visible = p.distance_to(a.lerp(b, t)) > DISTANZA_FANTINO


# ---------------------------------------------------------------- scena 3D

func _costruisci_3d() -> void:
	_vista = SubViewportContainer.new()
	_vista.stretch = true
	_vista.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vista)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	_vista.add_child(vp)
	_box = ScuderiaBox3D.new()
	vp.add_child(_box)
	_box.nome_targa(String(_c.nome))
	_box.livello_acqua(float(_c.bisogni.get("sete", 0)) / 100.0)
	var f := Fantino.valido(Gioco.s.get("fantino", {}))
	_cavallo = CavalloCura3D.new()
	vp.add_child(_cavallo)
	_cavallo.imposta(_c, Gioco.oggi(), Fantino.colore(f, "sottosella"))
	_cavallo.prepara_macchie(Cure.macchie_iniziali(int(_c.bisogni.get("pulizia", 0))), hash([int(_c.id), Gioco.oggi()]))
	# il fantino in piedi accanto al cavallo, girato verso di lui (Fantino3D quando il modulo Fantino è unito)
	_fantino = FantinoSegnaposto.crea(f)
	vp.add_child(_fantino)
	_fantino.position = POSTO_FANTINO
	_fantino.rotation.y = atan2(POSTO_FANTINO.x, POSTO_FANTINO.z) + PI
	_camera = CameraOrbita.new()
	vp.add_child(_camera)
	_camera.current = true


func _costruisci_tocco() -> void:
	var t := Control.new()
	t.name = "Tocco"
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.mouse_filter = Control.MOUSE_FILTER_STOP
	t.gui_input.connect(_input_tocco)
	add_child(t)
	_scia = ScuderiaScia.new()
	add_child(_scia)
	_segno = ScuderiaSpazzola.new()
	_segno.visible = false
	add_child(_segno)
	_fantasma = Stile.pannello()
	_fantasma.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fantasma.top_level = true
	_fantasma.visible = false
	_fantasma.z_index = 10
	var l := Stile.etichetta("", 16, Stile.INCHIOSTRO)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.name = "Testo"
	_fantasma.add_child(l)
	add_child(_fantasma)


# ---------------------------------------------------------------- HUD

func _costruisci_hud() -> void:
	var v := Stile.colonna(self, 44)
	v.get_parent().mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 8)
	v.add_child(_testata())
	var spazio := Control.new()
	spazio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spazio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(spazio)
	_zoom(spazio)
	_messaggio = Stile.etichetta(SPIEGA, 15, Stile.INCHIOSTRO)
	_messaggio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_messaggio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vetro := _vetro()
	vetro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vetro.add_child(_messaggio)
	v.add_child(vetro)
	_fondo = Stile.pannello()
	_fondo.mouse_filter = Control.MOUSE_FILTER_STOP
	var dentro := VBoxContainer.new()
	dentro.add_theme_constant_override("separation", 8)
	_fondo.add_child(dentro)
	_pannello = VBoxContainer.new()
	dentro.add_child(_pannello)
	_costruisci_azioni(dentro)
	_costruisci_allenamento(dentro)
	v.add_child(_fondo)
	_fondo.item_rect_changed.connect(_adatta_vista)


func _vetro() -> PanelContainer:
	## Pannello crema semitrasparente sopra la scena (testo leggibile anche sul legno scuro).
	var p := PanelContainer.new()
	var sb := ScuderiaUi.fondo_carta(Color(Stile.CARTA, 0.88), 12)
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	return p


func _testata() -> PanelContainer:
	var p := _vetro()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	p.add_child(col)
	var testa := ScuderiaUi.intestazione(String(_c.nome), "scuderia")
	_titolo = testa.get_child(1)
	var vuoto: Control = testa.get_child(2)
	var rin := Stile.tasto("Nome", false)
	rin.add_theme_font_size_override("font_size", 13)
	rin.custom_minimum_size = vuoto.custom_minimum_size + Vector2(0, ScuderiaUi.LATO_INDIETRO)
	rin.pressed.connect(_apri_rinomina)
	testa.remove_child(vuoto)
	vuoto.queue_free()
	testa.add_child(rin)
	col.add_child(testa)
	_info = Stile.etichetta("", 13, Stile.CUOIO_SCURO)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_info)
	_riga_rinomina = HBoxContainer.new()
	_riga_rinomina.add_theme_constant_override("separation", 8)
	_riga_rinomina.visible = false
	col.add_child(_riga_rinomina)
	_campo_nome = LineEdit.new()
	_campo_nome.max_length = NOME_MAX
	_campo_nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_campo_nome.custom_minimum_size = Vector2(0, 44)
	_campo_nome.add_theme_font_size_override("font_size", 18)
	_campo_nome.text_submitted.connect(func(_t): _salva_nome())
	_riga_rinomina.add_child(_campo_nome)
	var ok := Stile.tasto("Salva")
	ok.custom_minimum_size = Vector2(88, 44)
	ok.pressed.connect(_salva_nome)
	_riga_rinomina.add_child(ok)
	return p


func _zoom(spazio: Control) -> void:
	## "+" e "−" sul bordo destro, per chi non pizzica.
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	col.position = Vector2(-Stile.TASTO_ALTEZZA, -Stile.TASTO_ALTEZZA)
	col.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	spazio.add_child(col)
	for coppia in [["+", 1.25], ["−", 0.8]]:
		var t := Stile.tasto(coppia[0], false)
		t.custom_minimum_size = Vector2(Stile.TASTO_ALTEZZA, Stile.TASTO_ALTEZZA)
		t.add_theme_font_size_override("font_size", 26)
		var f: float = coppia[1]
		t.pressed.connect(func(): _camera.avvicina(f))
		col.add_child(t)


func _adatta_vista() -> void:
	## La scena 3D finisce poco sotto il bordo del pannello: meno pixel da disegnare e il cavallo resta al centro.
	var fondo := _fondo.get_global_rect().position.y - get_global_rect().position.y
	_vista.offset_bottom = -(size.y - fondo - 24.0)


func _costruisci_azioni(v: VBoxContainer) -> void:
	_azioni = GridContainer.new()
	_azioni.columns = 1
	_azioni.add_theme_constant_override("v_separation", 6)
	v.add_child(_azioni)
	var attrezzi := HBoxContainer.new()
	attrezzi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	attrezzi.add_theme_constant_override("separation", 6)
	_azioni.add_child(attrezzi)
	for a in ATTREZZI:
		var azione: String = a[0]
		var t := _tasto_azione(a[1], azione == "allenamento")
		t.pressed.connect(func(): _premi(azione))
		_tasti[azione] = t
		attrezzi.add_child(t)
	var cibi := HBoxContainer.new()
	cibi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cibi.add_theme_constant_override("separation", 5)
	_azioni.add_child(cibi)
	for a in CIBI:
		var cibo: String = a[0]
		var t := _tasto_azione(a[1], false)
		t.add_theme_font_size_override("font_size", 13)
		t.button_down.connect(func(): _prendi_cibo(cibo))  # si trascina: si lascia nel box (vedi _input)
		_tasti[cibo] = t
		cibi.add_child(t)


func _tasto_azione(testo: String, principale: bool) -> Button:
	var t := Stile.tasto(testo, principale)
	t.custom_minimum_size = Vector2(0, ALTEZZA_AZIONE)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_font_size_override("font_size", 15)
	t.clip_text = true
	for stato in ["normal", "hover", "pressed", "disabled"]:
		var sb := t.get_theme_stylebox(stato)
		if sb:
			sb.content_margin_left = 4
			sb.content_margin_right = 4
			sb.content_margin_top = 3
			sb.content_margin_bottom = 3
	return t


func _costruisci_allenamento(v: VBoxContainer) -> void:
	_scelta_allenamento = VBoxContainer.new()
	_scelta_allenamento.visible = false
	_scelta_allenamento.add_theme_constant_override("separation", 6)
	v.add_child(_scelta_allenamento)
	var l := Stile.etichetta("", 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.name = "Spiega"
	_scelta_allenamento.add_child(l)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	_scelta_allenamento.add_child(h)
	for stat in Cure.STATS_PIANO:
		var t := _tasto_azione(Cavallo.NOMI_STATS[stat], true)
		t.name = stat
		var s: String = stat
		t.pressed.connect(func(): _allena(s))
		h.add_child(t)
	var annulla := Stile.tasto("Annulla", false)
	annulla.pressed.connect(func(): _mostra_allenamento(false))
	_scelta_allenamento.add_child(annulla)


# ---------------------------------------------------------------- aggiornamento

func _aggiorna() -> void:
	var oggi := Gioco.oggi()
	_titolo.text = String(_c.nome)
	_info.text = "%s · %s" % [SchedaCavallo.riga(_c, oggi), Cavallo.mantello(_c, oggi).nome]
	for f in _pannello.get_children():
		f.queue_free()
	_pannello.add_child(ScuderiaUi.griglia_bisogni(_c, 3, 13))
	var forma := Stile.etichetta("Forma di oggi %d%%   ·   Vel %d  Agi %d  Res %d" % [
		int(round(Cavallo.forma(_c) * 100)), int(_c.stats.velocita), int(_c.stats.agilita), int(_c.stats.resistenza)],
		12, Stile.CUOIO)
	forma.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pannello.add_child(forma)
	for a in ATTREZZI + CIBI:
		var azione: String = a[0]
		var t: Button = _tasti[azione]
		var sotto := str(Gioco.scorta(Cure.SCORTA[azione])) if Cure.SCORTA.has(azione) else _dettaglio(azione)
		t.text = "%s\n%s" % [a[1], sotto]
		var possibile := Cure.motivo_no(_c, "zoccoli" if azione == "curasnetta" else azione, oggi, Gioco.s.scorte) == ""
		t.modulate.a = 1.0 if possibile else 0.55
	for nome in ["spazzola", "curasnetta"]:
		if _strumento == nome:
			_tasti[nome].text = "Posa\n" + String(_tasti[nome].text).get_slice("\n", 0).to_lower()
			_tasti[nome].modulate.a = 1.0
	_cavallo.aggiorna_sporco(int(_c.bisogni.get("pulizia", 0)))


func _dettaglio(azione: String) -> String:
	if Cure.SCORTA.has(azione):
		return "%d in scorta" % Gioco.scorta(Cure.SCORTA[azione])
	match azione:
		"spazzola":
			var n := _cavallo.macchie.size()
			return "lucido" if n == 0 else "%d macchi%s" % [n, "a" if n == 1 else "e"]
		"acqua":
			return "secchio"
		"curasnetta":
			return "fatto" if Cure.conta(_c, "zoccoli", Gioco.oggi()) > 0 else "zoccoli"
		"allenamento":
			return "fatto" if Cure.conta(_c, "allenamento", Gioco.oggi()) > 0 else "−20 energia"
	return ""


func _di(testo: String, errore: bool = false) -> void:
	_messaggio.text = testo
	_messaggio.add_theme_color_override("font_color", Stile.ROSSO if errore else Stile.INCHIOSTRO)


func _schermo(p: Vector3) -> Vector2:
	## Da un punto 3D a coordinate di questa schermata (per le scritte fluttuanti).
	return _vista.position + _camera.unproject_position(p)


func _scritte(delta: Dictionary, dove: Vector2) -> void:
	var righe := Cure.descrivi(delta)
	for i in righe.size():
		var col := Stile.ROSSO if String(righe[i]).begins_with("-") else Stile.VERDE
		ScuderiaUi.scritta_fluttuante(self, righe[i], dove + Vector2(-16 + 32 * (i % 2), -10 - i * 28), col, i * 0.22)


func _rispondi(chiave: String) -> void:
	var lista: Array = RISPOSTE.get(chiave, [""])
	_di(String(lista[randi() % lista.size()]))


# ---------------------------------------------------------------- tocchi: girare, pizzicare, strofinare, toccare

func _input_tocco(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		_dito(ev.index, ev.position, ev.pressed)
	elif ev is InputEventScreenDrag:
		_trascinato(ev.index, ev.position, ev.relative)
	elif ev is InputEventMagnifyGesture:
		_camera.avvicina(ev.factor)
	elif ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			_camera.avvicina(1.1)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_camera.avvicina(1.0 / 1.1)


func _dito(indice: int, pos: Vector2, giu: bool) -> void:
	if giu:
		_dita[indice] = pos
		if _dita.size() == 1:
			_mosso = 0.0
			_inizio = Time.get_ticks_msec()
			_trascina = _gesto_iniziale(pos)
			if _trascina == "spazzola":
				_strofina(pos)
		elif _dita.size() == 2:
			_trascina = "pizzica"
			_pizzico = _distanza_dita()
		return
	var breve := _dita.size() == 1 and _mosso < SOGLIA_TOCCO and Time.get_ticks_msec() - _inizio < TEMPO_TOCCO
	var era_tocco := breve and _trascina in ["ruota", "carezza", "zoccolo"]
	if _trascina == "secchio" and _riempimento < 1.0:
		_box.livello_acqua(_acqua_prima, true)
		_di("Tieni il dito sul secchio finché è pieno.")
	_dita.erase(indice)
	if era_tocco:
		_tocca(pos)
	if _dita.is_empty():
		_trascina = ""
		_segno.visible = false
		_scia.interrompi()


func _trascinato(indice: int, pos: Vector2, rel: Vector2) -> void:
	_dita[indice] = pos
	_mosso += rel.length()
	match _trascina:
		"pizzica":
			var d := _distanza_dita()
			if _pizzico > 1.0 and d > 1.0:
				_camera.avvicina(d / _pizzico)
			_pizzico = d
		"spazzola":
			_strofina(pos)
		"carezza":
			_accarezza(pos, rel)
		"zoccolo":
			_pulisci_zoccolo(pos, rel)
		"ruota":
			_camera.ruota(rel)


func _distanza_dita() -> float:
	var p: Array = _dita.values()
	return (p[0] as Vector2).distance_to(p[1]) if p.size() >= 2 else 0.0


func _raggio(pos: Vector2) -> Array:
	## [origine, direzione] del raggio della camera sotto il dito (coordinate della schermata).
	var locale := pos - _vista.position
	return [_camera.project_ray_origin(locale), _camera.project_ray_normal(locale)]


func _sul_cavallo(pos: Vector2) -> bool:
	var r := _raggio(pos)
	return _cavallo.zona(r[0], r[1]) != ""


func _tocca(pos: Vector2) -> void:
	## Un tocco breve sulla scena: muso = coccole, zoccolo = pulizia, secchio = acqua.
	var r := _raggio(pos)
	var z := _cavallo.zona(r[0], r[1])
	if z == "":
		match _box.zona(r[0], r[1]):
			"secchio":
				_di("Tieni premuto sul secchio per riempirlo.")
			"mangiatoia":
				_di("La mangiatoia: trascinaci il fieno o l'avena da qui sotto.")
		return
	if GestiCura.zona_di_carezza(z):
		_di("Accarezzalo: passa il dito avanti e indietro sul muso.")
	elif z.begins_with("zoccolo"):
		if _strumento != "curasnetta":
			_di("Prendi la curasnetta qui sotto, poi tocca lo zoccolo.")
	else:
		_di("Sbuffa tranquillo. " + SPIEGA)


func _strofina(pos: Vector2) -> void:
	## Il dito passa sul cavallo con la spazzola: le macchie vicine vengono via.
	_segno.visible = true
	_segno.position = pos
	_scia.aggiungi(pos)
	var tolte := _cavallo.togli_macchie(_camera, pos - _vista.position)
	if tolte.is_empty():
		return
	for s in tolte:
		var dove: Vector2 = s + _vista.position
		_scia.stacca(dove)
		var delta := Cure.togli_macchia(_c, _cavallo.macchie.size(), Gioco.oggi())
		_scritte(delta, dove)
	Gioco.salva()
	if _cavallo.macchie.is_empty():
		_strumento = ""
		_segno.visible = false
		_rispondi("spazzola")
		_cavallo.per_un_po("testa_bassa", 1.2)
	_aggiorna()


# ---------------------------------------------------------------- azioni

func _premi(azione: String, dalla_mano: bool = false) -> void:
	var oggi := Gioco.oggi()
	if azione == "spazzola":
		_attiva_spazzola(not _spazzolando)
		return
	if azione == "curasnetta":
		_attiva_curasnetta(_strumento != "curasnetta")
		return
	_attiva_spazzola(false)
	if azione == "zoccoli":
		_zoccoli(2)
		return
	var no := Cure.motivo_no(_c, azione, oggi, Gioco.s.scorte)
	if no != "":
		_di(no, true)
		_cavallo.scuoti_testa()
		return
	if azione == "allenamento":
		_mostra_allenamento(true)
		return
	if Cure.SCORTA.has(azione) and not Gioco.usa_scorta(Cure.SCORTA[azione]):
		_di("Scorta finita.", true)
		return
	var troppo := azione == "zollette" and Cure.conta(_c, "zollette", oggi) >= Cure.ZOLLETTE_BUONE
	var delta := Cure.applica(_c, azione, oggi)
	Gioco.salva()
	_rispondi("troppo" if troppo else azione)
	if troppo:
		_cavallo.scuoti_testa()
		_scritte(delta, _schermo(_cavallo.posizione_zona("muso")))
	elif dalla_mano:
		_cavallo.per_un_po("mangia", 1.6)  # lo prende dalla mano
		_scritte(delta, _schermo(_cavallo.posizione_zona("muso")))
	else:
		_va_a_mangiare(azione, delta)
	_aggiorna()


func _va_a_mangiare(azione: String, delta: Dictionary) -> void:
	var secchio := azione == "acqua"
	var punto := _box.punto_secchio() if secchio else _box.punto_mangiatoia()
	if secchio:
		_box.livello_acqua(1.0, true)
	else:
		_box.riempi(azione)
	_cavallo.vai_a_mangiare(punto, DURATA_PASTO, _box.global_position)
	_scritte(delta, _schermo(punto + Vector3(0, 0.5, 0)))
	# un pasto alla volta: se il precedente non è arrivato, il suo collegamento va tolto
	for c in _cavallo.arrivato.get_connections():
		_cavallo.arrivato.disconnect(c.callable)
	_cavallo.arrivato.connect(func():
		if not secchio:
			_box.svuota(DURATA_PASTO), CONNECT_ONE_SHOT)


func _coccole() -> void:
	var no := Cure.motivo_no(_c, "coccole", Gioco.oggi())
	if no != "":
		_di(no, true)
		return
	var delta := Cure.applica(_c, "coccole", Gioco.oggi())
	Gioco.salva()
	_rispondi("coccole")
	_cavallo.per_un_po("testa_bassa", 1.8)
	_scritte(delta, _schermo(_cavallo.posizione_zona("muso")))
	_aggiorna()


func _zoccoli(gamba: int) -> void:
	var no := Cure.motivo_no(_c, "zoccoli", Gioco.oggi())
	if no != "":
		_di(no, true)
		return
	var delta := Cure.applica(_c, "zoccoli", Gioco.oggi())
	Gioco.salva()
	_rispondi("zoccoli")
	if _zoccolo == gamba:
		_cavallo.abbassa_zampa()
		_zoccolo = -1
		_strumento = ""
	else:
		_cavallo.alza_zampa(gamba)
	var dove := _cavallo.posizione_zona("zoccolo%d" % gamba)
	# la camera va di lato, dalla parte della gamba, per vederla alzarsi
	var lato := -1.0 if gamba % 2 == 0 else 1.0
	_camera.mira(_cavallo.to_global(Vector3(lato * 3.0, 0.0, -0.5 if gamba >= 2 else 0.6)), 4.2, 10.0)
	_scritte(delta, _schermo(dove + Vector3(0, 0.6, 0)))
	_aggiorna()


func _mostra_allenamento(si: bool) -> void:
	_azioni.visible = not si
	_scelta_allenamento.visible = si
	if si:
		var punti := Cure.punti_allenamento(Cavallo.forma(_c))
		(_scelta_allenamento.get_node("Spiega") as Label).text = \
			"Allenamento in piano: −20 energia, fino a +%d punti (forma di oggi)." % punti
		for stat in Cure.STATS_PIANO:
			var t: Button = _scelta_allenamento.get_child(1).get_node(stat)
			var valore := int(_c.stats[stat])
			var tetto := int(_c.potenziale)
			t.text = "%s\n%s" % [Cavallo.NOMI_STATS[stat], ("%d · al limite" % valore) if valore >= tetto else ("%d / %d" % [valore, tetto])]


func _allena(stat: String) -> void:
	_mostra_allenamento(false)
	var no := Cure.motivo_no_allenamento(_c, Gioco.oggi())
	if no != "":
		_di(no, true)
		return
	var r := Cure.allena_in_piano(_c, stat, Gioco.oggi())
	Gioco.salva()
	_rispondi("allenamento")
	var testa := _schermo(_cavallo.posizione_zona("collo"))
	_scritte({"energia": int(r.energia)}, testa)
	var nome_stat: String = Cavallo.NOMI_STATS[stat]
	if int(r.punti) > 0:
		ScuderiaUi.scritta_fluttuante(self, "+%d %s" % [int(r.punti), nome_stat.to_lower()], testa + Vector2(0, -40), Stile.ORO, 0.3)
	else:
		_di("%s ha raggiunto il suo potenziale in %s." % [_c.nome, nome_stat.to_lower()])
	_cavallo.per_un_po("testa_bassa", 1.0)
	_aggiorna()


func _attiva_spazzola(si: bool) -> void:
	if si:
		var no := Cure.motivo_no(_c, "spazzola", Gioco.oggi())
		if no != "" or _cavallo.macchie.is_empty():
			_di(no if no != "" else "Il mantello è già lucido.", true)
			return
		_di("Strofina col dito sulle macchie di fango. Gira intorno al cavallo per trovarle tutte.")
		if _zoccolo >= 0:
			_cavallo.abbassa_zampa()
			_zoccolo = -1
	_strumento = "spazzola" if si else ("" if _strumento == "spazzola" else _strumento)
	_segno.visible = false
	_aggiorna()


func _attiva_curasnetta(si: bool) -> void:
	if si:
		var no := Cure.motivo_no(_c, "zoccoli", Gioco.oggi())
		if no != "":
			_di(no, true)
			return
		_strumento = "curasnetta"
		_di("Tocca uno zoccolo per fargli alzare il piede, poi strofinalo col dito.")
	else:
		if _zoccolo >= 0:
			_cavallo.abbassa_zampa()
		_zoccolo = -1
		if _strumento == "curasnetta":
			_strumento = ""
	_aggiorna()


# ---------------------------------------------------------------- gesti sul cavallo

func _gesto_iniziale(pos: Vector2) -> String:
	## Che cosa fa il dito appoggiato qui: spazzola, zoccolo, carezza, secchio o girare la camera.
	var r := _raggio(pos)
	var z := _cavallo.zona(r[0], r[1])
	if _strumento == "spazzola" and z != "":
		return "spazzola"
	if _strumento == "curasnetta":
		if _zoccolo >= 0 and pos.distance_to(_schermo(_cavallo.posizione_zona("zoccolo%d" % _zoccolo))) <= GestiCura.RAGGIO_ZOCCOLO_PX:
			return "zoccolo"
		if z.begins_with("zoccolo"):
			_alza_per_pulire(int(z.right(1)))
			return "zoccolo"
	if _strumento == "" and GestiCura.zona_di_carezza(z):
		_carezza = 0.0
		return "carezza"
	if z == "" and _box.zona(r[0], r[1]) == "secchio":
		var no := Cure.motivo_no(_c, "acqua", Gioco.oggi(), Gioco.s.scorte)
		if no != "":
			_di(no, true)
			return "ruota"
		_riempimento = 0.0
		_acqua_prima = float(_c.bisogni.get("sete", 0)) / 100.0
		_di("Riempi il secchio...")
		return "secchio"
	return "ruota"


func _accarezza(pos: Vector2, rel: Vector2) -> void:
	_traccia_dito(pos)
	_carezza += rel.length()
	if _carezza >= GestiCura.CAREZZA_PX:
		_trascina = "fatto"
		_coccole()


func _alza_per_pulire(gamba: int) -> void:
	if _zoccolo == gamba:
		return
	if _zoccolo >= 0:
		_cavallo.abbassa_zampa()
	_zoccolo = gamba
	_strofinio = 0.0
	_cavallo.alza_zampa(gamba, 60.0)
	var lato := -1.0 if gamba % 2 == 0 else 1.0
	# di lato e un po' da lontano: si vede tutta la gamba alzata e lo zoccolo da strofinare
	_camera.mira(_cavallo.to_global(Vector3(lato * 3.0, 0.0, -0.5 if gamba >= 2 else 0.6)), 6.0, 8.0)
	_di("Alza il piede. Strofina lo zoccolo col dito per pulirlo.")


func _pulisci_zoccolo(pos: Vector2, rel: Vector2) -> void:
	if _zoccolo < 0:
		return
	var dove := _schermo(_cavallo.posizione_zona("zoccolo%d" % _zoccolo))
	if pos.distance_to(dove) > GestiCura.RAGGIO_ZOCCOLO_PX:
		return
	_traccia_dito(pos)
	_strofinio += rel.length()
	if _strofinio >= GestiCura.STROFINIO_ZOCCOLO_PX:
		_trascina = "fatto"
		_zoccoli(_zoccolo)
	else:
		_di("Pulisci lo zoccolo... %d%%" % int(_strofinio / GestiCura.STROFINIO_ZOCCOLO_PX * 100.0))


func _riempi_secchio(delta: float) -> void:
	_riempimento = minf(_riempimento + delta / GestiCura.SECCHIO_SECONDI, 1.0)
	_box.livello_acqua(lerpf(_acqua_prima, 1.0, _riempimento))
	if _riempimento >= 1.0:
		_trascina = "fatto"
		_premi("acqua")


func _traccia_dito(pos: Vector2) -> void:
	_segno.visible = false
	_scia.aggiungi(pos)


# ---------------------------------------------------------------- cibo trascinato

func _prendi_cibo(cibo: String) -> void:
	var no := Cure.motivo_no(_c, cibo, Gioco.oggi(), Gioco.s.scorte)
	if no != "":
		_di(no, true)
		return
	_attiva_spazzola(false)
	_trasporto = cibo
	(_fantasma.get_node("Testo") as Label).text = String(_tasti[cibo].text).get_slice("\n", 0)
	_fantasma.reset_size()
	_di(GestiCura.consiglio(cibo))
	_muovi_fantasma(get_global_mouse_position())


func _muovi_fantasma(p: Vector2) -> void:
	_fantasma.visible = true
	_fantasma.global_position = p - Vector2(_fantasma.size.x * 0.5, GestiCura.ALZO_FANTASMA)


func _input(event: InputEvent) -> void:
	# il cibo segue il dito ovunque (anche fuori dal tasto) e si lascia dove si alza il dito
	if _trasporto == "":
		return
	if event is InputEventScreenDrag or event is InputEventMouseMotion:
		_muovi_fantasma(event.position)
	elif (event is InputEventScreenTouch or event is InputEventMouseButton) and not event.pressed:
		var cibo := _trasporto
		_trasporto = ""
		_fantasma.visible = false
		_consegna(cibo, event.position)


func _consegna(cibo: String, pos: Vector2) -> void:
	## Il cibo lasciato qui: nella mangiatoia (fieno, avena) o al muso (premi) lo mangia, altrove no.
	if _fondo.get_global_rect().has_point(pos):
		_di(GestiCura.consiglio(cibo))
		return
	var r := _raggio(pos)
	var esito := GestiCura.esito_consegna(cibo, _cavallo.zona(r[0], r[1]), _box.zona(r[0], r[1]))
	match esito:
		"ok":
			_premi(cibo, GestiCura.dove_va(cibo) == "muso")
		_:
			_di(GestiCura.consiglio(cibo), esito == "sbagliato")


func _apri_rinomina() -> void:
	_campo_nome.text = String(_c.nome)
	_info.visible = false
	_riga_rinomina.visible = true
	_campo_nome.grab_focus()


func _salva_nome() -> void:
	var nuovo := _campo_nome.text.strip_edges().left(NOME_MAX)
	if nuovo != "":
		_c.nome = nuovo
		Gioco.salva()
		Gioco.cambiato.emit()
		_box.nome_targa(nuovo)
	_riga_rinomina.visible = false
	_info.visible = true
	_aggiorna()


func _azione_di_prova() -> void:
	## Solo per le foto di prova: -- --azione=spazzola|zoccoli|coccole|fieno|acqua  --giro=GRADI  --vicino=FATTORE
	var a := {}
	for x in OS.get_cmdline_user_args():
		var p := x.trim_prefix("--").split("=", true, 1)
		a[p[0]] = p[1] if p.size() > 1 else "1"
	if a.has("giro"):
		_camera.giro = deg_to_rad(float(a.giro))
	if a.has("vicino"):
		_camera.avvicina(float(a.vicino))
	if a.has("conta"):
		get_tree().create_timer(1.0).timeout.connect(func():
			var vp := _vista.get_child(0) as SubViewport
			print("CURA triangoli: ", vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
				" + ombre ", vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
				" disegni ", vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)))
	match String(a.get("azione", "")):
		"spazzola":
			_premi("spazzola")
			if not _cavallo.macchie.is_empty():
				var m := _cavallo.macchie[0]
				for x in _cavallo.macchie:
					if x.global_position.y > m.global_position.y:
						m = x
				_camera.mira(m.global_position + m.global_basis.y * 2.0, 3.6, 14.0)
				_camera.subito()
				var s := _camera.unproject_position(m.global_position) + _vista.position
				for k in 6:
					_strofina(s + Vector2(-40 + k * 14, sin(k) * 8))
		"zoccoli":
			_zoccoli(2)
		"curasnetta":
			_premi("curasnetta")
			_alza_per_pulire(2)
		"trasporto":
			_prendi_cibo("carote")
			_muovi_fantasma(_schermo(_cavallo.posizione_zona("collo")))
		"coccole":
			_coccole()
		"fieno", "acqua", "carote":
			_premi(String(a.azione))
