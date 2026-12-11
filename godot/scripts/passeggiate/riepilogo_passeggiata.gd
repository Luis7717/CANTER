class_name RiepilogoPasseggiata
extends RefCounted
## Il pannello di fine passeggiata (costruito da codice con Stile). Solo interfaccia: i conti li fa EsitoPasseggiata.


static func testo_raccolto(r: Dictionary) -> String:
	## r: {mele, carote, fiori} → "3 mele · 1 carota · 4 fiori"
	var parti := []
	for voce in [["mele", "mela", "mele"], ["carote", "carota", "carote"], ["fiori", "fiore", "fiori"]]:
		var n := int(r.get(voce[0], 0))
		if n > 0:
			parti.append("%d %s" % [n, voce[1] if n == 1 else voce[2]])
	return " · ".join(parti) if not parti.is_empty() else "Niente da portare a casa"


static func testo_effetti(nome: String, e: Dictionary) -> String:
	var parti := ["energia %+d" % int(e.energia), "umore %+d" % int(e.umore), "legame %+d" % int(e.legame)]
	if int(e.resistenza) > 0:
		parti.append("resistenza %+d" % int(e.resistenza))
	parti.append("esperienza %+d" % int(e.xp))
	return "%s: %s" % [nome, " · ".join(parti)]


static func costruisci(dati: Dictionary, porta_a_casa: Callable, torna: Callable) -> Control:
	## dati: titolo, sottotitolo, righe (Array di String), selvatico ({} oppure {cavallo, testo, avvicinato}), oggi.
	var velo := ColorRect.new()
	velo.color = Color(0.08, 0.06, 0.04, 0.45)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lato in ["left", "right"]:
		m.add_theme_constant_override("margin_" + lato, Stile.MARGINE)
	m.add_theme_constant_override("margin_top", 70)
	m.add_theme_constant_override("margin_bottom", 34)
	velo.add_child(m)
	var pan := Stile.pannello()
	pan.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m.add_child(pan)
	var scorri := ScrollContainer.new()
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scorri.custom_minimum_size = Vector2(0, 120)
	pan.add_child(scorri)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	scorri.add_child(v)
	v.add_child(Stile.titolo(String(dati.titolo)))
	var sotto := Stile.etichetta(String(dati.sottotitolo), Stile.DIM_PICCOLO, Stile.CUOIO)
	sotto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sotto)
	for riga in dati.righe:
		v.add_child(Stile.etichetta(String(riga), Stile.DIM_TESTO - 2))
	var selv: Dictionary = dati.get("selvatico", {})
	if not selv.is_empty():
		v.add_child(HSeparator.new())
		v.add_child(Stile.etichetta(String(selv.testo), Stile.DIM_TESTO - 2, Stile.CUOIO if bool(selv.avvicinato) else Stile.INCHIOSTRO))
		if bool(selv.avvicinato):
			var palco := Control.new()
			palco.custom_minimum_size = Vector2(0, 150)
			v.add_child(palco)
			var vista := CavalloVista.new()
			vista.imposta(selv.cavallo, int(dati.oggi))
			vista.imposta_andatura("fermo")
			vista.scale = Vector2(0.62, 0.62)
			palco.add_child(vista)
			palco.resized.connect(func(): vista.position = Vector2(palco.size.x * 0.5, palco.size.y - 4.0))
			var t := Stile.tasto("Porta %s in scuderia" % String(selv.cavallo.nome))
			v.add_child(t)
			var esito := Stile.etichetta("", Stile.DIM_PICCOLO, Stile.VERDE)
			esito.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(esito)
			t.pressed.connect(func():
				esito.text = String(porta_a_casa.call())
				t.disabled = true)
	var fine := Stile.tasto("Torna ai sentieri")
	fine.pressed.connect(func(): torna.call())
	v.add_child(fine)
	# il pannello non supera lo schermo: oltre, scorre
	velo.resized.connect(func():
		scorri.custom_minimum_size.y = minf(v.get_combined_minimum_size().y + 4.0, velo.size.y - 130.0))
	v.minimum_size_changed.connect(func():
		scorri.custom_minimum_size.y = minf(v.get_combined_minimum_size().y + 4.0, maxf(velo.size.y - 130.0, 200.0)))
	return velo
