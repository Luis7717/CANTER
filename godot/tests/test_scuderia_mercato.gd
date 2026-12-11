extends Caso
## Mercato e scheda: offerte deterministiche, prezzi, regole di vendita, testi.


func test_offerte_deterministiche() -> void:
	var g := gioco()
	var a := MercatoLogica.offerte(g.rng("mercato"), g.oggi())
	var b := MercatoLogica.offerte(g.rng("mercato"), g.oggi())
	uguali(a.size(), MercatoLogica.N_OFFERTE, "quattro offerte")
	for i in a.size():
		uguali(a[i].nome, b[i].nome, "stesso nome")
		uguali(a[i].razza, b[i].razza, "stessa razza")
		uguali(a[i].stats, b[i].stats, "stesse stats")


func test_offerte_cambiano_col_giorno() -> void:
	var g := gioco()
	var a := MercatoLogica.offerte(g.rng("mercato"), g.oggi())
	g.fine_giornata()
	var b := MercatoLogica.offerte(g.rng("mercato"), g.oggi())
	var diverse := false
	for i in a.size():
		if a[i].razza != b[i].razza or a[i].stats != b[i].stats:
			diverse = true
	vero(diverse, "giorno nuovo, offerte nuove")


func test_offerte_varie() -> void:
	var g := gioco()
	var a := MercatoLogica.offerte(g.rng("mercato"), g.oggi())
	var razze := {}
	var puledri := 0
	for c in a:
		razze[c.razza] = true
		vero(Cavallo.RAZZE.has(c.razza), "razza valida")
		if SchedaCavallo.puledro(c, g.oggi()):
			puledri += 1
	uguali(razze.size(), MercatoLogica.N_OFFERTE, "razze diverse")
	uguali(puledri, 1, "un puledro tra le offerte")


func test_prezzi() -> void:
	var c := Cavallo.crea(rng, {"giorno": 1})
	uguali(MercatoLogica.prezzo_vendita(c, 1), Cavallo.valore(c, 1), "vendita al valore")
	uguali(MercatoLogica.prezzo_acquisto(c, 1), int(round(Cavallo.valore(c, 1) * 1.2)), "acquisto ×1,2")
	uguali(MercatoLogica.costo_scorta("avena", 5), 60, "5 avena")
	uguali(MercatoLogica.costo_scorta("zollette", 1), 15, "zolletta")
	uguali(MercatoLogica.PREZZI_SCORTE, {"fieno": 5, "avena": 12, "carote": 8, "mele": 10, "zollette": 15}, "listino")


func test_stato_del_giorno() -> void:
	var st := {"giorno": 3.0, "comprate": [1.0, 2.0]}
	MercatoLogica.stato_del_giorno(st, 3)
	vero(MercatoLogica.comprata(st, 1), "comprata (float dal JSON)")
	vero(not MercatoLogica.comprata(st, 0), "non comprata")
	MercatoLogica.stato_del_giorno(st, 4)
	uguali(st.comprate, [], "giorno nuovo: tutto di nuovo in vendita")


func test_mai_l_ultimo_cavallo() -> void:
	var g := gioco()
	var uno: Array = g.cavalli()
	vero(MercatoLogica.motivo_no_vendita(uno, int(uno[0].id)) != "", "unico cavallo")
	g.aggiungi_cavallo(Cavallo.crea(rng, {"giorno": 1}))
	uguali(MercatoLogica.motivo_no_vendita(g.cavalli(), int(uno[0].id)), "", "con due si vende")


func test_avviso_gravida() -> void:
	var c := Cavallo.crea(rng, {"sesso": "F", "giorno": 1})
	uguali(MercatoLogica.avviso_vendita(c), "", "non gravida")
	c.gravida = {"termine": 5}
	vero(MercatoLogica.avviso_vendita(c).contains("gravida"), "gravida: avviso")
	vero("gravida" in SchedaCavallo.badge(c, 1), "badge gravida")


func test_scheda_testi() -> void:
	var c := Cavallo.crea(rng, {"sesso": "F", "eta": 6.0, "giorno": 1})
	uguali(SchedaCavallo.eta_testo(c, 1), "6 anni", "età")
	uguali(SchedaCavallo.sesso_testo(c, 1), "Fattrice", "sesso")
	var p := Cavallo.crea(rng, {"sesso": "F", "eta": 0.5, "giorno": 1})
	uguali(SchedaCavallo.eta_testo(p, 1), "6 mesi", "mesi")
	uguali(SchedaCavallo.sesso_testo(p, 1), "Puledra", "puledra")
	vero("puledra" in SchedaCavallo.badge(p, 1), "badge puledra")
	var u := Cavallo.crea(rng, {"eta": 1.0, "giorno": 1})
	uguali(SchedaCavallo.eta_testo(u, 1), "1 anno", "singolare")


func test_monete() -> void:
	uguali(SchedaCavallo.monete(0), "0", "zero")
	uguali(SchedaCavallo.monete(950), "950", "centinaia")
	uguali(SchedaCavallo.monete(12500), "12.500", "migliaia")
	uguali(SchedaCavallo.monete(1234567), "1.234.567", "milioni")
