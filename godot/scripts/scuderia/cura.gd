extends Control
## Cura di un cavallo (arg {id}; senza arg il primo): spazzola, cibo, acqua, zoccoli, coccole, allenamento in piano.
## La logica (effetti e limiti) è in Cure; qui ci sono disegno, tocchi e risposte del cavallo.

var arg: Dictionary = {}

const ALTEZZA_PALCO := 262
const SCALA_MAX := 0.95
const RAGGIO_SPAZZOLA := 26.0
const ALTEZZA_AZIONE := 56
const NOME_MAX := 18
const AZIONI := [
	["spazzola", "Spazzola"], ["acqua", "Acqua"], ["zoccoli", "Zoccoli"],
	["fieno", "Fieno"], ["avena", "Avena"], ["carote", "Carote"],
	["mele", "Mele"], ["zollette", "Zollette"], ["allenamento", "Allenamento"],
]
## Risposte del cavallo, scritte (scelta grafica: casualità libera).
const RISPOSTE := {
	"fieno": ["Mastica il fieno con calma.", "Affonda il muso nella rastrelliera."],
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
var _info: Label
var _riga_nome: HBoxContainer
var _riga_rinomina: HBoxContainer
var _campo_nome: LineEdit
var _titolo: Label
var _palco: Control
var _vista: CavalloVista
var _sporco: ScuderiaSporco
var _segno: ScuderiaSpazzola
var _pannello: VBoxContainer
var _azioni: GridContainer
var _tasti := {}
var _scelta_allenamento: VBoxContainer
var _messaggio: Label
var _spazzolando := false
var _premuto := false
var _base_vista := Vector2.ZERO
var _tw: Tween


func _ready() -> void:
	_c = Gioco.cavallo(int(arg.get("id", -1)))
	if _c.is_empty() and not Gioco.cavalli().is_empty():
		_c = Gioco.cavalli()[0]
	Stile.sfondo(self)
	var v := Stile.colonna(self)
	var testa := ScuderiaUi.intestazione(String(_c.get("nome", "Cura")), "scuderia")
	_titolo = testa.get_child(1)
	v.add_child(testa)
	if _c.is_empty():
		v.add_child(Stile.etichetta("Nessun cavallo in scuderia."))
		return
	_costruisci_nome(v)
	_costruisci_palco(v)
	_pannello = VBoxContainer.new()
	var p := Stile.pannello()
	p.add_child(_pannello)
	v.add_child(p)
	_costruisci_azioni(v)
	_costruisci_allenamento(v)
	_messaggio = Stile.etichetta("Tocca il muso per le coccole.", 15, Stile.CUOIO)
	_messaggio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_messaggio.custom_minimum_size = Vector2(0, 42)
	v.add_child(_messaggio)
	_aggiorna()


# ---------------------------------------------------------------- costruzione

func _costruisci_nome(v: VBoxContainer) -> void:
	_riga_nome = HBoxContainer.new()
	_riga_nome.add_theme_constant_override("separation", 8)
	v.add_child(_riga_nome)
	_info = Stile.etichetta("", 13, Stile.CUOIO)
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_riga_nome.add_child(_info)
	var rin := Stile.tasto("Rinomina", false)
	rin.add_theme_font_size_override("font_size", 14)
	rin.custom_minimum_size = Vector2(96, 44)
	rin.pressed.connect(_apri_rinomina)
	_riga_nome.add_child(rin)

	_riga_rinomina = HBoxContainer.new()
	_riga_rinomina.add_theme_constant_override("separation", 8)
	_riga_rinomina.visible = false
	v.add_child(_riga_rinomina)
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


func _costruisci_palco(v: VBoxContainer) -> void:
	_palco = Control.new()
	_palco.custom_minimum_size = Vector2(0, ALTEZZA_PALCO)
	_palco.clip_contents = true
	_palco.mouse_filter = Control.MOUSE_FILTER_STOP
	_palco.gui_input.connect(_tocco_palco)
	v.add_child(_palco)
	var fondo := Panel.new()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := ScuderiaUi.fondo_carta(Stile.CARTA_SCURA.lerp(Stile.CARTA, 0.45))
	fondo.add_theme_stylebox_override("panel", sb)
	_palco.add_child(fondo)
	var paglia := ColorRect.new()
	paglia.color = Color(0.86, 0.76, 0.52, 0.55)
	paglia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_palco.add_child(paglia)

	_vista = CavalloVista.new()
	_vista.imposta(_c, Gioco.oggi())
	_palco.add_child(_vista)
	_sporco = ScuderiaSporco.new()
	_vista.add_child(_sporco)
	_sporco.prepara(_vista, Cure.macchie_iniziali(int(_c.bisogni.get("pulizia", 0))), hash([int(_c.id), Gioco.oggi()]))
	_segno = ScuderiaSpazzola.new()
	_segno.visible = false
	_palco.add_child(_segno)
	_palco.resized.connect(func():
		var r := _vista.rettangolo()
		var sc := minf(SCALA_MAX, (_palco.size.y - 24.0) / r.size.y)
		_vista.scale = Vector2(sc, sc)
		_base_vista = Vector2(_palco.size.x * 0.5 - (r.position.x + r.size.x * 0.5) * sc, _palco.size.y - 16.0)
		_vista.position = _base_vista
		paglia.position = Vector2(0, _palco.size.y - 22.0)
		paglia.size = Vector2(_palco.size.x, 22.0))


func _costruisci_azioni(v: VBoxContainer) -> void:
	_azioni = GridContainer.new()
	_azioni.columns = 3
	_azioni.add_theme_constant_override("h_separation", 6)
	_azioni.add_theme_constant_override("v_separation", 6)
	v.add_child(_azioni)
	for a in AZIONI:
		var azione: String = a[0]
		var t := _tasto_azione(a[1], azione in ["spazzola", "allenamento"])
		t.pressed.connect(func(): _premi(azione))
		_tasti[azione] = t
		_azioni.add_child(t)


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
			sb.content_margin_top = 4
			sb.content_margin_bottom = 4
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
	_info.text = "%s\n%s" % [SchedaCavallo.riga(_c, oggi), Cavallo.mantello(_c, oggi).nome]
	for f in _pannello.get_children():
		f.queue_free()
	_pannello.add_child(ScuderiaUi.griglia_bisogni(_c, 3, 13))
	var forma := Stile.etichetta("Forma di oggi %d%%   ·   Vel %d  Agi %d  Res %d" % [
		int(round(Cavallo.forma(_c) * 100)), int(_c.stats.velocita), int(_c.stats.agilita), int(_c.stats.resistenza)],
		12, Stile.CUOIO)
	forma.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pannello.add_child(forma)
	for a in AZIONI:
		var azione: String = a[0]
		var t: Button = _tasti[azione]
		t.text = "%s\n%s" % [a[1], _dettaglio(azione)]
		var possibile := Cure.motivo_no(_c, azione, oggi, Gioco.s.scorte) == ""
		t.modulate.a = 1.0 if possibile else 0.55
	if _spazzolando:
		_tasti.spazzola.text = "Fine\nspazzola"
		_tasti.spazzola.modulate.a = 1.0


func _dettaglio(azione: String) -> String:
	if Cure.SCORTA.has(azione):
		return "%d in scorta" % Gioco.scorta(Cure.SCORTA[azione])
	match azione:
		"spazzola":
			var n := _sporco.macchie.size()
			return "lucido" if n == 0 else "%d macchi%s" % [n, "a" if n == 1 else "e"]
		"acqua":
			return "secchio"
		"zoccoli":
			return "fatto" if Cure.conta(_c, "zoccoli", Gioco.oggi()) > 0 else "1 al giorno"
		"allenamento":
			return "fatto" if Cure.conta(_c, "allenamento", Gioco.oggi()) > 0 else "−20 energia"
	return ""


func _di(testo: String, errore: bool = false) -> void:
	_messaggio.text = testo
	_messaggio.add_theme_color_override("font_color", Stile.ROSSO if errore else Stile.CUOIO)


# ---------------------------------------------------------------- azioni

func _premi(azione: String) -> void:
	var oggi := Gioco.oggi()
	if azione == "spazzola":
		_attiva_spazzola(not _spazzolando)
		return
	_attiva_spazzola(false)
	var no := Cure.motivo_no(_c, azione, oggi, Gioco.s.scorte)
	if no != "":
		_di(no, true)
		_muovi("no")
		return
	if azione == "allenamento":
		_mostra_allenamento(true)
		return
	if Cure.SCORTA.has(azione) and not Gioco.usa_scorta(Cure.SCORTA[azione]):
		_di("Scorta finita.", true)
		return
	var troppo := azione == "zollette" and Cure.conta(_c, "zollette", oggi) >= Cure.ZOLLETTE_BUONE
	var delta := Cure.applica(_c, azione, oggi)
	_fatto(delta, "troppo" if troppo else azione)
	_muovi("no" if troppo else ("mangia" if Cure.SCORTA.has(azione) or azione == "acqua" else "contento"))


func _fatto(delta: Dictionary, chiave_risposta: String) -> void:
	Gioco.salva()
	var righe := Cure.descrivi(delta)
	var origine := _palco.get_global_rect().position - get_global_rect().position
	for i in righe.size():
		var col := Stile.ROSSO if String(righe[i]).begins_with("-") else Stile.VERDE
		ScuderiaUi.scritta_fluttuante(self, righe[i], origine + Vector2(_palco.size.x * (0.35 + 0.3 * (i % 2)), 70 + i * 8), col, i * 0.22)
	var lista: Array = RISPOSTE.get(chiave_risposta, [""])
	_di(String(lista[randi() % lista.size()]))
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
	var delta := {"energia": int(r.energia)}
	_fatto(delta, "allenamento")
	var nome_stat: String = Cavallo.NOMI_STATS[stat]
	var origine := _palco.get_global_rect().position - get_global_rect().position
	if int(r.punti) > 0:
		ScuderiaUi.scritta_fluttuante(self, "+%d %s" % [int(r.punti), nome_stat.to_lower()], origine + Vector2(_palco.size.x * 0.5, 40), Stile.ORO, 0.3)
	else:
		_di("%s ha raggiunto il suo potenziale in %s." % [_c.nome, nome_stat.to_lower()])
	_muovi("contento")


# ---------------------------------------------------------------- spazzola e coccole

func _attiva_spazzola(si: bool) -> void:
	if si:
		var no := Cure.motivo_no(_c, "spazzola", Gioco.oggi())
		if no != "" or _sporco.macchie.is_empty():
			_di(no if no != "" else "Il mantello è già lucido.", true)
			return
		_di("Strofina il mantello col dito per togliere lo sporco.")
	_spazzolando = si
	_segno.visible = false
	_premuto = false
	_aggiorna()


func _tocco_palco(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_premuto = ev.pressed
		if _spazzolando:
			_segno.visible = ev.pressed
			_segno.position = ev.position
			if ev.pressed:
				_strofina(ev.position)
		elif ev.pressed:
			_tocca_cavallo(ev.position)
	elif ev is InputEventMouseMotion and _premuto and _spazzolando:
		_segno.position = ev.position
		_strofina(ev.position)


func _locale(pos_palco: Vector2) -> Vector2:
	return _vista.to_local(_palco.get_global_transform() * pos_palco)


func _strofina(pos_palco: Vector2) -> void:
	var p := _locale(pos_palco)
	if not _vista.contiene(p):
		return
	var tolte := _sporco.togli_vicino(p, RAGGIO_SPAZZOLA)
	if tolte == 0:
		return
	var origine := _palco.get_global_rect().position - get_global_rect().position
	for i in tolte:
		var delta := Cure.togli_macchia(_c, _sporco.macchie.size(), Gioco.oggi())
		var righe := Cure.descrivi(delta)
		for j in righe.size():
			ScuderiaUi.scritta_fluttuante(self, righe[j], origine + pos_palco + Vector2(0, -20 - j * 6), Stile.VERDE, j * 0.2)
	Gioco.salva()
	if _sporco.macchie.is_empty():
		_spazzolando = false
		_segno.visible = false
		var lista: Array = RISPOSTE.spazzola
		_di(String(lista[randi() % lista.size()]))
		_muovi("contento")
	_aggiorna()


func _sul_muso(p: Vector2) -> bool:
	## Testa = parte alta e anteriore dell'ingombro (il cavallo guarda a destra).
	var r := _vista.rettangolo()
	var x := -p.x if _vista.guarda_sinistra else p.x
	return _vista.contiene(p) and x > r.position.x + r.size.x * 0.62 and p.y < r.position.y + r.size.y * 0.5


func _tocca_cavallo(pos_palco: Vector2) -> void:
	var p := _locale(pos_palco)
	if not _vista.contiene(p):
		return
	if not _sul_muso(p):
		_di("Sbuffa tranquillo. Per le coccole, tocca il muso.")
		_muovi("orecchie")
		return
	var no := Cure.motivo_no(_c, "coccole", Gioco.oggi())
	if no != "":
		_di(no, true)
		_muovi("orecchie")
		return
	var delta := Cure.applica(_c, "coccole", Gioco.oggi())
	_fatto(delta, "coccole")
	_muovi("coccole")


func _apri_rinomina() -> void:
	_campo_nome.text = String(_c.nome)
	_riga_nome.visible = false
	_riga_rinomina.visible = true
	_campo_nome.grab_focus()


func _salva_nome() -> void:
	var nuovo := _campo_nome.text.strip_edges().left(NOME_MAX)
	if nuovo != "":
		_c.nome = nuovo
		Gioco.salva()
		Gioco.cambiato.emit()
	_riga_rinomina.visible = false
	_riga_nome.visible = true
	_aggiorna()


# ---------------------------------------------------------------- movimento del cavallo

func _muovi(tipo: String) -> void:
	## Piccolo movimento del nodo (la vista anima solo il corpo); usa le aggiunte di CavalloVista se ci sono.
	if _tw and _tw.is_valid():
		_tw.kill()
	_vista.position = _base_vista
	_vista.rotation = 0.0
	if "testa_bassa" in _vista and tipo in ["mangia", "coccole"]:
		_vista.set("testa_bassa", true)
		get_tree().create_timer(1.2).timeout.connect(func():
			if is_instance_valid(_vista):
				_vista.set("testa_bassa", false))
	if _vista.has_method("reagisci"):
		_vista.call("reagisci", tipo)
	_tw = create_tween()
	match tipo:
		"mangia":
			_tw.tween_property(_vista, "position:y", _base_vista.y + 4.0, 0.25)
			_tw.tween_property(_vista, "position:y", _base_vista.y, 0.35)
		"contento":
			_tw.tween_property(_vista, "position:y", _base_vista.y - 12.0, 0.16).set_ease(Tween.EASE_OUT)
			_tw.tween_property(_vista, "position:y", _base_vista.y, 0.22).set_ease(Tween.EASE_IN)
		"coccole":
			_tw.tween_property(_vista, "rotation", -0.04, 0.3)
			_tw.tween_property(_vista, "rotation", 0.0, 0.4)
		"no":
			for dx in [-6.0, 6.0, -4.0, 0.0]:
				_tw.tween_property(_vista, "position:x", _base_vista.x + dx, 0.06)
		_:
			_tw.tween_property(_vista, "rotation", 0.02, 0.12)
			_tw.tween_property(_vista, "rotation", 0.0, 0.12)
