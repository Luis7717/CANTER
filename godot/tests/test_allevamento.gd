extends Caso
## Allevamento: probabilità esatte, genotipi d'esempio, catalogo, nascita.


func _g(over: Dictionary) -> Dictionary:
	var g := {"E": ["E", "e"], "A": ["A", "a"], "Cr": ["n", "n"], "D": ["nd", "nd"], "G": ["g", "g"],
		"Z": ["n", "n"], "F": ["F", "F"], "TO": ["n", "n"], "LP": ["n", "n"], "PATN": ["n", "n"]}
	for k in over:
		g[k] = over[k]
	return g


func _p(r: Dictionary, nome: String) -> float:
	## Somma delle probabilità degli esiti con quel nome.
	var s := 0.0
	for e in r.esiti:
		if e.nome == nome:
			s += float(e.p)
	return s


func _somma(r: Dictionary) -> float:
	var s := 0.0
	for e in r.esiti:
		s += float(e.p)
	return s


func _vicino(a: float, b: float, msg: String) -> void:
	vero(absf(a - b) < 1e-6, "%s: atteso %f, trovato %f" % [msg, b, a])


# ---------------------------------------------------------------- probabilità

func test_baio_per_sauro() -> void:
	# Ee Aa × ee aa: E 1/2, A 1/2 → sauro 50%, baio 25%, morello 25%
	var r := Probabilita.puledro(_g({}), _g({"E": ["e", "e"], "A": ["a", "a"]}))
	_vicino(_p(r, "Sauro"), 0.5, "sauro")
	_vicino(_p(r, "Baio"), 0.25, "baio")
	_vicino(_p(r, "Morello"), 0.25, "morello")
	_vicino(_somma(r), 1.0, "somma")
	_vicino(r.grigio, 0.0, "niente grigio")
	vero(not r.stima, "esatto")
	uguali(r.esiti[0].nome, "Sauro", "il più probabile in cima")


func test_palomino_per_palomino() -> void:
	var pal := _g({"E": ["e", "e"], "Cr": ["Cr", "n"]})
	var r := Probabilita.puledro(pal, pal)
	_vicino(_p(r, "Sauro"), 0.25, "sauro")
	_vicino(_p(r, "Palomino"), 0.5, "palomino")
	_vicino(_p(r, "Cremello"), 0.25, "cremello")


func test_cremello_per_morello_omozigote() -> void:
	var r := Probabilita.puledro(_g({"E": ["e", "e"], "Cr": ["Cr", "Cr"]}), _g({"E": ["E", "E"], "A": ["a", "a"]}))
	# Ee, A da cremello (A/a nel neutro) × aa → 50% morello fumé, 50% isabella
	_vicino(_p(r, "Morello fumé"), 0.5, "morello fumé")
	_vicino(_p(r, "Isabella"), 0.5, "isabella")


func test_grigio_a_parte() -> void:
	var r := Probabilita.puledro(_g({"E": ["E", "E"], "A": ["A", "A"], "G": ["G", "g"]}), _g({"E": ["E", "E"], "A": ["A", "A"]}))
	_vicino(r.grigio, 0.5, "metà grigi")
	_vicino(_p(r, "Baio"), 1.0, "nasce sempre baio")
	var omo := Probabilita.puledro(_g({"G": ["G", "G"]}), _g({}))
	_vicino(omo.grigio, 1.0, "G/G: tutti grigi")


func test_tobiano_e_leopard() -> void:
	var to := _g({"E": ["E", "E"], "A": ["A", "A"], "TO": ["TO", "n"]})
	var r := Probabilita.puledro(to, to)
	_vicino(_p(r, "Baio tobiano"), 0.75, "TO/n × TO/n")
	var padre := _g({"E": ["E", "E"], "A": ["A", "A"], "LP": ["LP", "n"], "PATN": ["P", "n"]})
	var madre := _g({"E": ["E", "E"], "A": ["A", "A"], "LP": ["LP", "n"]})
	var l := Probabilita.puledro(padre, madre)
	_vicino(_p(l, "Baio leopardato"), 0.25, "LP/n + P")
	_vicino(_p(l, "Baio fewspot"), 0.125, "LP/LP + P")
	_vicino(_p(l, "Baio coperta maculata"), 0.375, "LP senza P")
	_vicino(_p(l, "Baio"), 0.25, "niente LP")


func test_dun_silver_flaxen() -> void:
	var r := Probabilita.puledro(_g({"E": ["e", "e"], "F": ["F", "f"], "D": ["D", "nd"]}), _g({"E": ["e", "e"], "F": ["f", "f"]}))
	_vicino(_p(r, "Falbo rosso"), 0.5, "D/nd")
	_vicino(_p(r, "Sauro crini lavati"), 0.25, "ff senza dun")
	_vicino(_p(r, "Sauro"), 0.25, "Ff senza dun")
	var s := Probabilita.puledro(_g({"E": ["E", "E"], "A": ["a", "a"], "Z": ["Z", "n"]}), _g({"E": ["E", "E"], "A": ["a", "a"]}))
	_vicino(_p(s, "Morello argentato"), 0.5, "silver")


func test_coerente_con_genetica_figlio() -> void:
	# le frequenze simulate con Genetica.figlio si avvicinano alle probabilità esatte
	var padre := _g({"Cr": ["Cr", "n"], "D": ["D", "nd"], "TO": ["TO", "n"]})
	var madre := _g({"E": ["e", "e"], "A": ["a", "a"], "Cr": ["Cr", "n"]})
	var r := Probabilita.puledro(padre, madre)
	var conta := {}
	var n := 4000
	for i in n:
		var f := Genetica.figlio(padre, madre, rng)
		var m := Genetica.mantello(f, 0.0)
		var nome := Probabilita.nome_esito(m.colore_id, m.motivi)
		conta[nome] = int(conta.get(nome, 0)) + 1
	for e in r.esiti:
		var oss := float(conta.get(e.nome, 0)) / n
		vero(absf(oss - float(e.p)) < 0.03, "%s: esatto %f, simulato %f" % [e.nome, e.p, oss])


func test_stima_da_fenotipo() -> void:
	# stallone sauro non testato: è per forza e/e, n/n crema, nd/nd → con una fattrice sauro solo sauri (lavati o no)
	var sauro := _g({"E": ["e", "e"], "F": ["F", "f"]})
	var r := Probabilita.puledro_stima("Maremmano", Genetica.mantello(sauro, 6.0), sauro)
	vero(r.stima, "è una stima")
	_vicino(_somma(r), 1.0, "somma")
	_vicino(_p(r, "Sauro") + _p(r, "Sauro crini lavati"), 1.0, "solo sauri")
	# Frisone: genotipo forzato E/E a/a, quindi la stima è certa sul colore
	var sauro_aa := _g({"E": ["e", "e"], "A": ["a", "a"]})
	var fr := Probabilita.puledro_stima("Frisone", Genetica.mantello(_g({"E": ["E", "E"], "A": ["a", "a"]})), sauro_aa)
	_vicino(_p(fr, "Morello"), 1.0, "frisone × sauro a/a")
	var fr2 := Probabilita.puledro_stima("Frisone", Genetica.mantello(_g({"E": ["E", "E"], "A": ["a", "a"]})), sauro)
	_vicino(_p(fr2, "Baio"), 0.5, "frisone × sauro A/a")


func test_stima_grigio_bianco_nasconde_il_colore() -> void:
	var grigio := _g({"E": ["e", "e"], "G": ["G", "g"]})
	var r := Probabilita.puledro_stima("Andaluso (PRE)", Genetica.mantello(grigio, 12.0), _g({"E": ["e", "e"]}))
	vero(r.grigio >= 0.5, "almeno metà grigi")
	vero(_p(r, "Baio") > 0.0, "il colore nascosto può essere baio")


func test_percento() -> void:
	uguali(Probabilita.percento(0.25), "25%", "intero")
	uguali(Probabilita.percento(0.125), "12,5%", "decimale")
	uguali(Probabilita.percento(0.0004), "<0,1%", "piccolo")
	uguali(Probabilita.genotipo_testo(_g({"E": ["e", "E"]})), "E/e A/a", "testo essenziale")
	uguali(Probabilita.genotipo_testo(_g({"A": ["a", "a"], "Cr": ["n", "Cr"], "F": ["F", "f"], "TO": ["TO", "TO"]})),
		"E/e a/a Cr/n F/f TO/TO", "testo con crema, flaxen e tobiano")
	uguali(Probabilita.genotipo_testo(_g({"LP": ["n", "LP"], "PATN": ["n", "P"]})), "E/e A/a LP/n PATN1/n", "leopard e pattern-1")


# ---------------------------------------------------------------- esempi della collezione

func test_esempi_colori() -> void:
	for cid in Genetica.COLORI:
		var g := EsempiMantello.genotipo_colore(cid)
		uguali(Genetica.colore_id(g), cid, "esempio di " + cid)
		uguali(Genetica.motivi(g), [], "nessun motivo in " + cid)
		vero(EsempiMantello.indizio_colore(cid) != "", "indizio " + cid)


func test_esempi_motivi() -> void:
	for mot in Genetica.MOTIVI:
		var g := EsempiMantello.genotipo_motivo(mot)
		uguali(Genetica.motivi(g), [mot], "esempio di " + mot)
		vero(EsempiMantello.indizio_motivo(mot) != "", "indizio " + mot)
	for razza in Cavallo.RAZZE:
		vero(EsempiMantello.indizio_razza(razza).contains(razza), "indizio " + razza)
		uguali(EsempiMantello.cavallo_razza(razza, 1).razza, razza, "esempio di razza")


# ---------------------------------------------------------------- catalogo

func test_catalogo_deterministico() -> void:
	var g := gioco()
	var a := Allevamento.catalogo(g)
	var b := Allevamento.catalogo(g)
	uguali(a.size(), 3, "tre stalloni")
	var razze := {}
	for i in a.size():
		uguali(a[i].nome, b[i].nome, "stesso nome")
		uguali(a[i].geni, b[i].geni, "stessi geni")
		uguali(a[i].sesso, "S", "stallone")
		vero(int(a[i].prezzo_monta) >= 300 and int(a[i].prezzo_monta) <= 1500, "prezzo")
		razze[a[i].razza] = true
	uguali(razze.size(), 3, "razze diverse")
	g.s.giorno = 2
	var c := Allevamento.catalogo(g)
	vero(c[0].geni != a[0].geni or c[0].razza != a[0].razza, "un altro giorno, altri stalloni")


func test_test_genetico_vale_per_il_giorno() -> void:
	var g := gioco()
	var s0: int = g.soldi()
	vero(Allevamento.fai_test(g, 1), "test pagato")
	vero(Allevamento.fai_test(g, 1), "già fatto: gratis")
	uguali(g.soldi(), s0 - CatalogoStalloni.TEST_GENETICO, "pagato una volta")
	vero(Allevamento.testato(g, 1) and not Allevamento.testato(g, 0), "solo quello")
	g.s = JSON.parse_string(JSON.stringify(g.s))
	vero(Allevamento.testato(g, 1), "dopo il JSON")
	g.s.giorno = 2
	vero(not Allevamento.testato(g, 1), "il giorno dopo non vale più")


# ---------------------------------------------------------------- nascita

func _stallone(g: Node, geni: Dictionary) -> Dictionary:
	var st := Cavallo.crea(rng, {"razza": "Maremmano", "sesso": "S", "eta": 7.0, "giorno": g.oggi(), "nome": "Zefiro"})
	st.geni = geni
	g.aggiungi_cavallo(st)
	return st


func test_fattrice_adatta() -> void:
	var g := gioco()
	var aurora: Dictionary = g.cavalli()[0]
	uguali(Allevamento.motivo_fattrice_no(aurora, g.oggi()), "", "Aurora può")
	aurora.bisogni.energia = 10
	vero(Allevamento.motivo_fattrice_no(aurora, g.oggi()) != "", "stanca")
	aurora.bisogni.energia = 90
	var st := _stallone(g, _g({}))
	vero(Allevamento.motivo_fattrice_no(st, g.oggi()) != "", "uno stallone non è fattrice")
	uguali(Allevamento.stalloni_tuoi(g.cavalli(), g.oggi()).size(), 1, "uno stallone tuo")


func test_monta_e_nascita() -> void:
	var g := gioco()
	var aurora: Dictionary = g.cavalli()[0]
	aurora.geni = _g({"E": ["e", "e"], "Cr": ["n", "n"]})
	var st := _stallone(g, _g({"E": ["e", "e"], "Cr": ["Cr", "Cr"]}))
	uguali(Allevamento.monta(g, aurora, st), "", "monta riuscita")
	vero(aurora.gravida is Dictionary, "gravida")
	uguali(int(aurora.gravida.termine), g.oggi() + Allevamento.GIORNI_GRAVIDANZA, "termine")
	vero(Allevamento.monta(g, aurora, st) != "", "non due volte")
	# salvataggio e ricarica: termine e geni diventano float/array generici
	g.s = JSON.parse_string(JSON.stringify(g.s))
	var soldi0: int = g.soldi()
	var msg := []
	for i in Allevamento.GIORNI_GRAVIDANZA:
		for c in g.cavalli():
			c.bisogni.fame = 100
			c.bisogni.sete = 100
		msg.append_array(g.fine_giornata())
	uguali(g.cavalli().size(), 3, "è nato il puledro")
	var p: Dictionary = g.cavalli()[2]
	uguali(Cavallo.mantello(p, g.oggi()).colore_id, "palomino", "e/e n/n × e/e Cr/Cr = palomino")
	uguali(int(p.nascita), g.oggi(), "nato oggi")
	uguali(p.razza, "Maremmano", "stessa razza")
	vero(g.cavalli()[0].gravida == null, "non più gravida")
	vero(g.s.scoperte.mantelli.has("palomino"), "scoperto")
	uguali(g.soldi(), soldi0 + Nascita.PREMIO_VOCE, "premio per la voce nuova")
	var testo := "\n".join(msg)
	vero(testo.contains("ha partorito") and testo.contains("Palomino (+100)"), testo)


func test_puledro_valido_e_salvabile() -> void:
	var g := gioco()
	var madre: Dictionary = g.cavalli()[0]
	var st := Cavallo.crea(rng, {"razza": "Frisone", "sesso": "S", "giorno": 1})
	madre.gravida = Allevamento.dati_gravidanza(st, 1)
	var p := Nascita.puledro(madre, rng, 5, ["Aurora"])
	uguali(p.razza, Nascita.METICCIO, "razze diverse = meticcio")
	vero(p.sesso in ["F", "S"], "sesso")
	vero(p.nome != "Aurora", "nome nuovo")
	for k in Cavallo.STATS:
		vero(int(p.stats[k]) >= 15 and int(p.stats[k]) <= int(p.potenziale), "stat " + k)
	vero(Genetica.COLORI.has(Cavallo.mantello(p, 5).colore_id), "mantello")
	var j = JSON.parse_string(JSON.stringify(p))
	vero(j is Dictionary, "json")
	vero(Cavallo.valore(j, 6) > 0, "valore del meticcio")
	vero(Cavallo.forma(j) > 0.5, "forma")
	vero(Genetica.COLORI.has(Cavallo.mantello(j, 6).colore_id), "mantello dopo json")
	# il meticcio non conta come voce della collezione
	for v in Nascita.voci_nuove(g.s.scoperte, p, 5):
		vero(v.tipo != "razza", "meticcio non è una razza da collezione")


func test_descrizione_al_femminile() -> void:
	var c := EsempiMantello.cavallo_esempio(_g({"E": ["E", "E"], "A": ["A", "A"], "TO": ["TO", "n"], "G": ["G", "g"]}), 1)
	c.sesso = "F"
	c.nascita = 1
	uguali(Nascita.descrizione(c, 1), "una puledra baia pezzata tobiano (diventerà grigia)", "femminile")
	c.sesso = "S"
	uguali(Nascita.descrizione(c, 1), "un puledro baio pezzato tobiano (diventerà grigio)", "maschile")


func test_collezione_conta_solo_voci_vere() -> void:
	var col: Script = load("res://scripts/allevamento/collezione.gd")
	var sc := {"mantelli": {"baio": 1}, "motivi": {}, "razze": {"Maremmano": 1, "Meticcio": 5}}
	uguali(col.conta(sc, "razze"), Vector2i(1, Cavallo.RAZZE.size()), "il Meticcio non conta")
	uguali(col.conta(sc, "mantelli"), Vector2i(1, Genetica.COLORI.size()), "mantelli")
	uguali(col.conta(sc, "motivi"), Vector2i(0, Genetica.MOTIVI.size()), "motivi")
