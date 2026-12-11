extends Control
## Schermata "allevamento": gravidanze in corso, scelta di fattrice e stallone (tuo o a noleggio, con test genetico),
## poi la conferma con i due cavalli, i genotipi e le probabilità dei mantelli del puledro.
## Argomento di prova: --monta=1 (apre la conferma con il primo stallone a noleggio testato), --monta=stima (non testato).

var arg: Dictionary = {}

const ALTO_CARTA := 74.0
const ALTO_CONFERMA := 118.0

var _catalogo: Array = []
var _fattrice_id := -1
var _stallone_id := -1      ## cavallo tuo
var _noleggio := -1         ## indice nel catalogo
var _avviso := ""
var _avviso_ok := true
var _radice: Control


func _ready() -> void:
	Stile.sfondo(self)
	_catalogo = Allevamento.catalogo(Gioco)
	var fatt := _fattrici_pronte()
	if not fatt.is_empty():
		_fattrice_id = int(fatt[0].id)
	var tuoi := Allevamento.stalloni_tuoi(Gioco.cavalli(), Gioco.oggi())
	if not tuoi.is_empty():
		_stallone_id = int(tuoi[0].id)
	elif not _catalogo.is_empty():
		_noleggio = 0
	var prova := ""
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--monta="):
			prova = x.trim_prefix("--monta=")
	if prova != "" and _fattrice_id >= 0 and not _catalogo.is_empty():
		_noleggio = 0
		if not prova.ends_with("stima"):
			Allevamento.fai_test(Gioco, 0)
		_conferma()
	else:
		_menu()


func _fattrici_pronte() -> Array:
	return Allevamento.fattrici(Gioco.cavalli()).filter(
		func(c): return Allevamento.motivo_fattrice_no(c, Gioco.oggi()) == "")


func _stallone_scelto() -> Dictionary:
	if _noleggio >= 0 and _noleggio < _catalogo.size():
		return _catalogo[_noleggio]
	return Gioco.cavallo(_stallone_id) if _stallone_id >= 0 else {}


func _noto(st: Dictionary) -> bool:
	## Genotipo noto: stalloni tuoi sempre, a noleggio solo se testati oggi.
	return not st.get("noleggio", false) or Allevamento.testato(Gioco, _catalogo.find(st))


func _nuova_colonna(titolo: String, indietro: Callable) -> VBoxContainer:
	if _radice:
		_radice.queue_free()
	_radice = Control.new()
	_radice.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_radice)
	var col := Stile.colonna(_radice)
	var soldi := UiAllevamento.testata(col, titolo, indietro)
	soldi.text = "%d monete" % Gioco.soldi()
	return col


# ---------------------------------------------------------------- menu

func _menu() -> void:
	var col := _nuova_colonna("Allevamento", func(): Gioco.apri("hub"))
	var v := UiAllevamento.scorrimento(col)
	_sezione_gravidanze(v)
	_sezione_fattrici(v)
	_sezione_stalloni(v)
	if _avviso != "":
		col.add_child(Stile.etichetta(_avviso, Stile.DIM_PICCOLO, Stile.VERDE if _avviso_ok else Stile.ROSSO))
	var avanti := Stile.tasto("Vedi le probabilità")
	avanti.disabled = _fattrice_id < 0 or _stallone_scelto().is_empty()
	avanti.pressed.connect(_conferma)
	col.add_child(avanti)


func _sezione_gravidanze(v: VBoxContainer) -> void:
	v.add_child(UiAllevamento.sezione("Gravidanze in corso"))
	var lista := Allevamento.gravide(Gioco.cavalli())
	if lista.is_empty():
		v.add_child(Stile.etichetta("Nessuna fattrice gravida.", Stile.DIM_PICCOLO))
	for c in lista:
		var gr: Dictionary = c.gravida
		var giorni := Allevamento.giorni_al_parto(c, Gioco.oggi())
		var quando := "parto alla prossima giornata" if giorni <= 1 else "parto tra %d giornate" % giorni
		var riga := _riga_cavallo(c, "%s × %s" % [c.nome, gr.get("padre_nome", "?")],
			"%s · %s" % [String(gr.get("padre_razza", "")), quando])
		var p := UiAllevamento.carta()
		p.add_child(riga)
		v.add_child(p)


func _sezione_fattrici(v: VBoxContainer) -> void:
	v.add_child(UiAllevamento.sezione("Scegli la fattrice"))
	var tutte := Allevamento.fattrici(Gioco.cavalli())
	if tutte.is_empty():
		v.add_child(Stile.etichetta("Non hai fattrici: comprane una al mercato.", Stile.DIM_PICCOLO))
	for c in tutte:
		var no := Allevamento.motivo_fattrice_no(c, Gioco.oggi())
		var m := Cavallo.mantello(c, Gioco.oggi())
		var sotto := "%s · %s · %s" % [c.razza, UiAllevamento.eta_testo(c, Gioco.oggi()), m.nome]
		if no != "":
			sotto += "\nNon disponibile: " + no
		var id := int(c.id)
		var p := UiAllevamento.carta_tattile(id == _fattrice_id, no == "", func():
			_fattrice_id = id
			_menu())
		p.add_child(_riga_cavallo(c, c.nome, sotto))
		v.add_child(p)


func _sezione_stalloni(v: VBoxContainer) -> void:
	v.add_child(UiAllevamento.sezione("Scegli lo stallone"))
	var tuoi := Allevamento.stalloni_tuoi(Gioco.cavalli(), Gioco.oggi())
	if tuoi.is_empty():
		v.add_child(Stile.etichetta("Non hai stalloni adulti: scegline uno a noleggio.", Stile.DIM_PICCOLO))
	for c in tuoi:
		var id := int(c.id)
		var sotto := "%s · %s\n%s · monta gratuita\n%s" % [c.razza, UiAllevamento.eta_testo(c, Gioco.oggi()),
			Cavallo.mantello(c, Gioco.oggi()).nome, Probabilita.genotipo_testo(c.geni)]
		var p := UiAllevamento.carta_tattile(id == _stallone_id and _noleggio < 0, true, func():
			_stallone_id = id
			_noleggio = -1
			_menu())
		p.add_child(_riga_cavallo(c, c.nome, sotto))
		v.add_child(p)
	v.add_child(UiAllevamento.sezione("Stalloni a noleggio di oggi"))
	for i in _catalogo.size():
		v.add_child(_carta_noleggio(i))


func _carta_noleggio(i: int) -> PanelContainer:
	var st: Dictionary = _catalogo[i]
	var testato := Allevamento.testato(Gioco, i)
	var gen := Probabilita.genotipo_testo(st.geni) if testato else "Genotipo: non testato"
	var sotto := "%s · %d anni\n%s · monta %d\n%s" % [st.razza, int(Cavallo.eta_anni(st, Gioco.oggi())),
		Cavallo.mantello(st, Gioco.oggi()).nome, int(st.prezzo_monta), gen]
	var p := UiAllevamento.carta_tattile(_noleggio == i, true, func():
		_noleggio = i
		_stallone_id = -1
		_menu())
	var riga := _riga_cavallo(st, st.nome, sotto)
	if not testato:
		var t := Stile.tasto("Test\n%d" % CatalogoStalloni.TEST_GENETICO, false)
		t.add_theme_font_size_override("font_size", Stile.DIM_PICCOLO)
		t.custom_minimum_size = Vector2(64, 52)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		t.disabled = Gioco.soldi() < CatalogoStalloni.TEST_GENETICO
		t.pressed.connect(func(): _test(i, _menu))
		riga.add_child(t)
	p.add_child(riga)
	return p


func _riga_cavallo(c: Dictionary, titolo: String, sotto: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(UiAllevamento.ritratto(c, Gioco.oggi(), ALTO_CARTA))
	h.add_child(UiAllevamento.riga_testo(titolo, sotto))
	return h


func _test(i: int, poi: Callable) -> void:
	_avviso_ok = Allevamento.fai_test(Gioco, i)
	if _avviso_ok:
		_avviso = "Test genetico di %s: il genotipo resta noto per oggi." % _catalogo[i].nome
	else:
		_avviso = "Non hai abbastanza monete per il test."
	poi.call()


# ---------------------------------------------------------------- conferma

func _conferma() -> void:
	var f: Dictionary = Gioco.cavallo(_fattrice_id)
	var st := _stallone_scelto()
	if f.is_empty() or st.is_empty():
		_menu()
		return
	var col := _nuova_colonna("La monta", func():
		_avviso = ""
		_menu())
	var v := UiAllevamento.scorrimento(col)
	v.add_child(_coppia(f, st))
	var noto := _noto(st)
	v.add_child(_genotipi(f, st, noto))
	v.add_child(UiAllevamento.sezione("Il puledro: mantello alla nascita"))
	var r := Probabilita.puledro(st.geni, f.geni) if noto \
		else Probabilita.puledro_stima(st.razza, Cavallo.mantello(st, Gioco.oggi()), f.geni)
	v.add_child(_tabella(r))
	if not noto:
		_nota_stima(v, st)
	var razza := Nascita.razza_puledro(f.razza, st.razza)
	var costo := Allevamento.costo_monta(st)
	var info := "Razza del puledro: %s%s\nParto tra %d giornate · Costo della monta: %s" % [razza,
		" (genitori di razze diverse)" if razza == Nascita.METICCIO else "", Allevamento.GIORNI_GRAVIDANZA,
		"gratis" if costo == 0 else "%d monete" % costo]
	v.add_child(Stile.etichetta(info, Stile.DIM_PICCOLO))
	if _avviso != "":
		col.add_child(Stile.etichetta(_avviso, Stile.DIM_PICCOLO, Stile.VERDE if _avviso_ok else Stile.ROSSO))
	var ok := Stile.tasto("Conferma la monta" + ("" if costo == 0 else " · %d" % costo))
	ok.disabled = Gioco.soldi() < costo
	ok.pressed.connect(func(): _fai_monta(f, st))
	col.add_child(ok)


func _coppia(f: Dictionary, st: Dictionary) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 4)
	for x in [[f, false], [st, true]]:
		var c: Dictionary = x[0]
		var colonna := VBoxContainer.new()
		colonna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		colonna.add_theme_constant_override("separation", 0)
		var rit := UiAllevamento.ritratto(c, Gioco.oggi(), ALTO_CONFERMA, x[1])
		rit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		colonna.add_child(rit)
		var nome := Stile.etichetta(c.nome, Stile.DIM_TESTO)
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		colonna.add_child(nome)
		var m := Stile.etichetta(Cavallo.mantello(c, Gioco.oggi()).nome, Stile.DIM_PICCOLO, Stile.CUOIO)
		m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		colonna.add_child(m)
		h.add_child(colonna)
		if not x[1]:
			var per := Stile.etichetta("×", Stile.DIM_TITOLO, Stile.CUOIO)
			per.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(per)
	return h


func _genotipi(f: Dictionary, st: Dictionary, noto: bool) -> PanelContainer:
	var p := UiAllevamento.carta()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.add_child(UiAllevamento.sezione("Genotipi"))
	v.add_child(Stile.etichetta("%s: %s" % [f.nome, Probabilita.genotipo_testo(f.geni)], Stile.DIM_PICCOLO))
	var gs := Probabilita.genotipo_testo(st.geni) if noto else "? (non testato)"
	v.add_child(Stile.etichetta("%s: %s" % [st.nome, gs], Stile.DIM_PICCOLO))
	var nota := Stile.etichetta("I loci non scritti sono senza l'allele attivo (n/n).", 12,
		Stile.INCHIOSTRO.lerp(Stile.CARTA, 0.4))
	v.add_child(nota)
	p.add_child(v)
	return p


func _tabella(r: Dictionary) -> VBoxContainer:
	var t := VBoxContainer.new()
	t.add_theme_constant_override("separation", 6)
	var segno := "≈ " if r.stima else ""
	for e in r.esiti:
		var riga := HBoxContainer.new()
		riga.add_theme_constant_override("separation", 10)
		var camp := CampioneMantello.new(e.colore_id, e.motivi)
		camp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		riga.add_child(camp)
		var mezzo := VBoxContainer.new()
		mezzo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mezzo.add_theme_constant_override("separation", 3)
		mezzo.add_child(Stile.etichetta(e.nome, Stile.DIM_PICCOLO + 1))
		var b := Stile.barra(float(e.p) * 100.0, Stile.CUOIO)
		b.custom_minimum_size = Vector2(0, 6)
		mezzo.add_child(b)
		riga.add_child(mezzo)
		var pc := Stile.etichetta(segno + Probabilita.percento(e.p), Stile.DIM_TESTO)
		pc.autowrap_mode = TextServer.AUTOWRAP_OFF
		pc.custom_minimum_size = Vector2(72, 0)
		pc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		riga.add_child(pc)
		t.add_child(riga)
	if r.grigio > 0.0:
		var g := "Diventerà grigio: %s%s. Nasce del colore indicato e schiarisce ogni anno fino al bianco." % [
			segno, Probabilita.percento(r.grigio)]
		t.add_child(Stile.etichetta(g, Stile.DIM_PICCOLO, Stile.VERDE))
	return t


func _nota_stima(v: VBoxContainer, st: Dictionary) -> void:
	var p := UiAllevamento.carta()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var testo := ("Stima: il genotipo di %s non è testato. Le percentuali tengono conto solo del mantello " +
		"che si vede e di quanto ogni gene è comune nella razza %s. Il test genetico le rende esatte.") % [st.nome, st.razza]
	var l := Stile.etichetta(testo, Stile.DIM_PICCOLO)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var i := _catalogo.find(st)
	var t := Stile.tasto("Test\n%d" % CatalogoStalloni.TEST_GENETICO)
	t.add_theme_font_size_override("font_size", Stile.DIM_PICCOLO)
	t.custom_minimum_size = Vector2(64, 52)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.disabled = Gioco.soldi() < CatalogoStalloni.TEST_GENETICO
	t.pressed.connect(func(): _test(i, _conferma))
	h.add_child(t)
	p.add_child(h)
	v.add_child(p)


func _fai_monta(f: Dictionary, st: Dictionary) -> void:
	var errore := Allevamento.monta(Gioco, f, st)
	_avviso_ok = errore == ""
	if errore != "":
		_avviso = errore
		_conferma()
		return
	_avviso = "%s è gravida di %s: parto tra %d giornate." % [f.nome, st.nome, Allevamento.GIORNI_GRAVIDANZA]
	_fattrice_id = -1
	var pronte := _fattrici_pronte()
	if not pronte.is_empty():
		_fattrice_id = int(pronte[0].id)
	_menu()
