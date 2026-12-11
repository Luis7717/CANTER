extends Caso
## Logica pura delle passeggiate: percorso, requisiti, selvatici, ricompense ed effetti sul cavallo.


func _rng(seme: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seme
	return r


func _cavallo(resistenza: int = 60) -> Dictionary:
	var c := Cavallo.crea(rng, {"razza": "Maremmano", "eta": 6.0, "giorno": 1})
	c.stats.resistenza = resistenza
	c.potenziale = 95
	return c


func test_percorso_ripetibile_col_seme() -> void:
	for sid in Sentieri.ORDINE:
		var a := Sentieri.genera(sid, _rng(77))
		var b := Sentieri.genera(sid, _rng(77))
		uguali(JSON.stringify(a), JSON.stringify(b), "stesso seme, stesso percorso (%s)" % sid)
		var c := Sentieri.genera(sid, _rng(78))
		vero(JSON.stringify(a) != JSON.stringify(c), "seme diverso, percorso diverso (%s)" % sid)


func test_eventi_in_ordine_e_dentro_il_sentiero() -> void:
	for sid in Sentieri.ORDINE:
		for seme in 20:
			var p := Sentieri.genera(sid, _rng(seme))
			var ev: Array = p.eventi
			vero(ev.size() >= 12, "abbastanza eventi (%s)" % sid)
			for i in ev.size():
				vero(float(ev[i].pos) > 0.0 and float(ev[i].pos) < float(p.lunghezza), "dentro il sentiero")
				if i > 0:
					vero(float(ev[i].pos) >= float(ev[i - 1].pos), "in ordine di posizione")
			var tipi := ev.map(func(e): return String(e.tipo))
			uguali(tipi.count("bivio"), 1, "un bivio")
			uguali(tipi.count("panorama"), 1, "un panorama")
			vero(p.ora in Sentieri.ORE, "ora del giorno valida")


func test_bivio_ha_due_rami_diversi() -> void:
	var p := Sentieri.genera("bosco", _rng(5))
	var bivio: Dictionary = {}
	for e in p.eventi:
		if e.tipo == "bivio":
			bivio = e
	uguali(bivio.opzioni.size(), 2, "due opzioni")
	var ferri := [0, 0]
	for i in 2:
		for e in bivio.opzioni[i].eventi:
			vero(float(e.pos) > float(bivio.pos) and float(e.pos) <= float(bivio.fine), "eventi del ramo dentro il ramo")
			if e.tipo == "ferro":
				ferri[i] += 1
		var con := Sentieri.con_ramo(p.eventi, bivio, i)
		uguali(con.size(), p.eventi.size() + bivio.opzioni[i].eventi.size(), "il ramo si aggiunge")
		for j in range(1, con.size()):
			vero(float(con[j].pos) >= float(con[j - 1].pos), "ancora in ordine")
	vero(ferri[1] >= ferri[0], "il vecchio mulino ha più ferri della faggeta")
	# il sentiero principale non ha eventi dentro il tratto del bivio
	for e in p.eventi:
		if e.tipo != "bivio" and e.tipo != "panorama" and e.tipo != "selvatico":
			vero(float(e.pos) < float(bivio.pos) - 9.0 or float(e.pos) > float(bivio.fine), "niente doppioni nel tratto del bivio")


func test_spiaggia_senza_rami_bassi() -> void:
	for seme in 30:
		for e in Sentieri.genera("spiaggia", _rng(seme)).eventi:
			vero(e.tipo != "ramo", "niente alberi in spiaggia")


func test_requisiti_dei_sentieri() -> void:
	var debole := _cavallo(50)
	var forte := _cavallo(75)
	uguali(Sentieri.requisito("bosco", debole, 1), "", "bosco sempre aperto")
	vero(Sentieri.requisito("lago", debole, 1) != "", "lago chiuso con resistenza 50")
	uguali(Sentieri.requisito("lago", forte, 1), "", "lago aperto con resistenza 75")
	vero(Sentieri.requisito("spiaggia", forte, 2) != "", "spiaggia chiusa il giorno 2")
	uguali(Sentieri.requisito("spiaggia", debole, 3), "", "spiaggia aperta dal giorno 3")
	vero(Sentieri.requisito("montagna", _cavallo(69), 9) != "", "montagna chiusa con 69")
	uguali(Sentieri.requisito("montagna", _cavallo(70), 9), "", "montagna aperta con 70")


func test_cavallo_pronto() -> void:
	var c := _cavallo()
	uguali(Sentieri.cavallo_pronto(c, 1), "", "adulto riposato")
	c.bisogni.energia = 19
	vero(Sentieri.cavallo_pronto(c, 1) != "", "stanco")
	var puledro := Cavallo.crea(rng, {"eta": 1.5, "giorno": 1})
	vero(Sentieri.cavallo_pronto(puledro, 1) != "", "puledro")
	uguali(Sentieri.cavalli_adatti([puledro, c], 1).size(), 0, "nessuno adatto")
	c.bisogni.energia = 80
	uguali(Sentieri.primo_montabile([puledro, c], 1), c, "il primo montabile")


func test_durata_tra_60_e_90_secondi() -> void:
	for sid in Sentieri.ORDINE:
		var d := Sentieri.durata_stimata(sid)
		vero(d >= 60 and d <= 90, "durata di %s: %d s" % [sid, d])


func test_tronco_e_ramo() -> void:
	uguali(Sentieri.esito_tocco_tronco(5.0), "salto", "tocco nella finestra")
	uguali(Sentieri.esito_tocco_tronco(20.0), "presto", "troppo lontano")
	uguali(Sentieri.esito_tocco_tronco(0.5), "tardi", "troppo tardi")
	vero(Sentieri.ramo_ok("passo"), "al passo sotto il ramo")
	vero(not Sentieri.ramo_ok("galoppo"), "al galoppo no")


func test_selvatico_raro_ma_possibile_piu_in_montagna() -> void:
	var conti := {}
	var prove := 600
	for sid in Sentieri.ORDINE:
		var n := 0
		for seme in prove:
			for e in Sentieri.genera(sid, _rng(1000 + seme)).eventi:
				if e.tipo == "selvatico":
					n += 1
		conti[sid] = n
		vero(n > 0, "possibile in %s" % sid)
		vero(float(n) / prove < 0.3, "raro in %s (%d su %d)" % [sid, n, prove])
	for sid in ["bosco", "lago", "spiaggia"]:
		vero(int(conti.montagna) > int(conti[sid]), "più frequente in montagna che in %s" % sid)


func test_selvatico_escluso_e_forzato() -> void:
	for seme in 40:
		var p := Sentieri.genera("montagna", _rng(seme), {"niente_selvatico": true})
		for e in p.eventi:
			vero(e.tipo != "selvatico", "già incontrato oggi: niente selvatico")
	var forzato := Sentieri.genera("bosco", _rng(3), {"forza_selvatico": true})
	var trovato := false
	for e in forzato.eventi:
		if e.tipo == "selvatico":
			trovato = true
			vero(Selvatici.RARI.has(e.mantello), "mantello raro noto")
	vero(trovato, "selvatico forzato")


func test_niente_ostacoli_mentre_ci_si_avvicina() -> void:
	var p := Sentieri.genera("montagna", _rng(9), {"forza_selvatico": true})
	var pos := 0.0
	for e in p.eventi:
		if e.tipo == "selvatico":
			pos = float(e.pos)
	for e in p.eventi:
		if e.tipo in Sentieri.OSTACOLI:
			vero(float(e.pos) < pos - 6.0 or float(e.pos) > pos + Sentieri.QUIETE_SELVATICO, "ostacolo nella zona del selvatico")


func test_geni_dei_selvatici_danno_il_mantello_raro() -> void:
	for chiave in Selvatici.RARI:
		var r: Dictionary = Selvatici.RARI[chiave]
		vero(Cavallo.RAZZE.has(r.razza), "razza esistente per %s" % chiave)
		var m := Genetica.mantello(Selvatici.geni(chiave), 5.0)
		uguali(m.colore_id, r.colore, "colore di %s" % chiave)
		if String(r.motivo) != "":
			vero(r.motivo in m.motivi, "motivo %s presente" % r.motivo)
		else:
			uguali(m.motivi.size(), 0, "nessun motivo in %s" % chiave)
		var c := Selvatici.crea(rng, chiave, 4, "montagna")
		uguali(Cavallo.mantello(c, 4).colore_id, r.colore, "il cavallo creato ha il mantello previsto (%s)" % chiave)
		vero(Cavallo.montabile(c, 4), "selvatico adulto")
		uguali(String(c.razza), String(r.razza), "razza del selvatico")


func test_mantelli_rari_tipici_del_sentiero() -> void:
	var r := _rng(4)
	var grulli := 0
	for i in 400:
		var k := Selvatici.scegli(r, "montagna")
		vero(Selvatici.RARI.has(k), "chiave valida")
		if k == "grullo":
			grulli += 1
	vero(grulli > 400 / Selvatici.RARI.size(), "in montagna il grullo è più comune della media (%d)" % grulli)


func test_avvicinamento_al_passo() -> void:
	var s := Selvatici.stato_iniziale()
	for i in 45:
		s = Selvatici.avvicina(s, "passo", 0.1)
	uguali(s.esito, "avvicinato", "4 secondi e mezzo al passo")
	var g := Selvatici.avvicina(Selvatici.stato_iniziale(), "galoppo", 0.1)
	uguali(g.esito, "fuggito", "al galoppo fugge")
	var t := Selvatici.stato_iniziale()
	for i in 120:
		t = Selvatici.avvicina(t, "trotto", 0.1)
	uguali(t.esito, "fuggito", "al trotto non si avvicina e alla fine se ne va")
	var prima := Selvatici.stato_iniziale()
	var dopo := Selvatici.avvicina(prima, "passo", 1.0)
	uguali(float(prima.calma), 0.0, "lo stato vecchio non cambia")
	vero(float(dopo.calma) > 0.0, "lo stato nuovo sì")


func test_ricompense() -> void:
	var r := EsitoPasseggiata.ricompense({"mela": 2, "carota": 1, "ferro": 3, "fiore": 4}, "bosco")
	uguali(r.monete, 3 * int(Sentieri.SENTIERI.bosco.monete_ferro), "monete dai ferri")
	uguali(r.mele, 2, "mele")
	uguali(r.carote, 1, "carote")
	uguali(r.fiori, 4, "fiori")
	var m := EsitoPasseggiata.ricompense({"ferro": 3}, "montagna")
	vero(int(m.monete) > int(r.monete), "in montagna i ferri valgono di più")


func test_energia_di_piu_col_galoppo() -> void:
	var passo := EsitoPasseggiata.costo_energia({"passo": 84.0}, 1.0)
	var trotto := EsitoPasseggiata.costo_energia({"trotto": 60.0}, 1.0)
	var galoppo := EsitoPasseggiata.costo_energia({"galoppo": 42.0}, 1.0)
	uguali(passo, 25, "passeggiata al passo: -25")
	vero(trotto >= 25 and trotto < galoppo, "il galoppo stanca di più (%d / %d)" % [trotto, galoppo])
	vero(EsitoPasseggiata.costo_energia({"passo": 20.0}, 0.25) < passo, "rientro anticipato costa meno")


func test_effetti_sul_cavallo() -> void:
	var c := _cavallo(60)
	c.bisogni.energia = 90
	c.bisogni.umore = 50
	c.legame = 20
	var e := EsitoPasseggiata.effetti(c, {"sentiero": "montagna", "frazione": 1.0, "secondi": {"trotto": 86.0},
		"fiori": 2, "umore_delta": 0, "inciampi": 0, "foto": 1, "selvatico": true})
	var reali := EsitoPasseggiata.applica(c, e)
	vero(int(c.bisogni.energia) <= 65, "energia almeno -25")
	vero(int(c.bisogni.umore) > 50, "umore su")
	vero(int(c.legame) > 20, "legame su")
	vero(int(c.stats.resistenza) > 60, "resistenza allenata")
	vero(int(c.xp.passeggiate) > 0, "esperienza delle passeggiate")
	uguali(int(reali.resistenza), int(c.stats.resistenza) - 60, "aumento reale della resistenza")
	# inciampi e rami tolgono umore; il potenziale resta il tetto
	var d := _cavallo(60)
	d.potenziale = 60
	d.bisogni.umore = 50
	var e2 := EsitoPasseggiata.effetti(d, {"sentiero": "bosco", "frazione": 1.0, "secondi": {}, "fiori": 0,
		"umore_delta": EsitoPasseggiata.UMORE_INCIAMPO * 3, "inciampi": 3})
	EsitoPasseggiata.applica(d, e2)
	vero(int(d.bisogni.umore) < 50, "tre inciampi: umore giù")
	uguali(int(d.stats.resistenza), 60, "non oltre il potenziale")


func test_effetti_dopo_json() -> void:
	var c: Dictionary = JSON.parse_string(JSON.stringify(_cavallo(60)))
	var e := EsitoPasseggiata.effetti(c, {"sentiero": "lago", "frazione": 1.0, "secondi": {"passo": 90.0}})
	EsitoPasseggiata.applica(c, e)
	vero(int(c.xp.passeggiate) > 0, "funziona coi numeri float del salvataggio")


func test_album_e_incontri() -> void:
	var g := gioco()
	var st := EsitoPasseggiata.stato(g.s)
	vero(EsitoPasseggiata.registra_foto(st, "lago_airone", 2), "foto nuova")
	vero(not EsitoPasseggiata.registra_foto(st, "lago_airone", 3), "foto già nell'album")
	uguali(int(st.panorami.lago_airone), 2, "giorno della prima foto")
	vero(not EsitoPasseggiata.gia_incontrato_oggi(st, "montagna", 4), "nessun incontro")
	EsitoPasseggiata.registra_selvatico(st, "grullo", "montagna", 4, "avvicinato")
	vero(EsitoPasseggiata.gia_incontrato_oggi(st, "montagna", 4), "incontrato oggi")
	vero(not EsitoPasseggiata.gia_incontrato_oggi(st, "montagna", 5), "domani di nuovo possibile")
	EsitoPasseggiata.aggiorna_esito_selvatico(st, "in scuderia")
	uguali(st.selvatici[0].esito, "in scuderia", "esito aggiornato")
	uguali(EsitoPasseggiata.tutti_i_panorami().size(), 12, "dodici panorami")
	# lo stato regge il giro nel JSON
	var di_nuovo: Dictionary = JSON.parse_string(JSON.stringify(g.s))
	var st2 := EsitoPasseggiata.stato(di_nuovo)
	vero(EsitoPasseggiata.gia_incontrato_oggi(st2, "montagna", 4), "dopo il JSON")


func test_selvatico_in_scuderia() -> void:
	var g := gioco()
	var n: int = g.cavalli().size()
	var c := Selvatici.crea(rng, "fewspot", g.oggi(), "lago")
	g.aggiungi_cavallo(c)
	uguali(g.cavalli().size(), n + 1, "un cavallo in più")
	vero(g.s.scoperte.motivi.has("fewspot"), "fewspot in collezione")
