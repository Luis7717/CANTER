extends Caso


func _g(over: Dictionary) -> Dictionary:
	## Genotipo "neutro" baio (E/e A/a, niente diluizioni) con le coppie richieste sovrascritte.
	var g := {"E": ["E", "e"], "A": ["A", "a"], "Cr": ["n", "n"], "D": ["nd", "nd"], "G": ["g", "g"],
		"Z": ["n", "n"], "F": ["F", "F"], "TO": ["n", "n"], "LP": ["n", "n"], "PATN": ["n", "n"]}
	for k in over:
		g[k] = over[k]
	return g


func test_colori_base() -> void:
	uguali(Genetica.colore_id(_g({})), "baio", "E_ A_")
	uguali(Genetica.colore_id(_g({"A": ["a", "a"]})), "morello", "E_ aa")
	uguali(Genetica.colore_id(_g({"E": ["e", "e"]})), "sauro", "ee")
	uguali(Genetica.colore_id(_g({"E": ["e", "e"], "F": ["f", "f"]})), "sauro_lavato", "ee ff")


func test_crema_dose() -> void:
	uguali(Genetica.colore_id(_g({"E": ["e", "e"], "Cr": ["Cr", "n"]})), "palomino", "sauro + 1 crema")
	uguali(Genetica.colore_id(_g({"Cr": ["Cr", "n"]})), "isabella", "baio + 1 crema")
	uguali(Genetica.colore_id(_g({"A": ["a", "a"], "Cr": ["Cr", "n"]})), "morello_fume", "morello + 1 crema")
	uguali(Genetica.colore_id(_g({"E": ["e", "e"], "Cr": ["Cr", "Cr"]})), "cremello", "sauro + 2 crema")
	uguali(Genetica.colore_id(_g({"Cr": ["Cr", "Cr"]})), "perlino", "baio + 2 crema")
	uguali(Genetica.colore_id(_g({"A": ["a", "a"], "Cr": ["Cr", "Cr"]})), "smoky_cream", "morello + 2 crema")


func test_dun_e_silver() -> void:
	uguali(Genetica.colore_id(_g({"D": ["D", "nd"]})), "falbo", "baio dun")
	uguali(Genetica.colore_id(_g({"A": ["a", "a"], "D": ["D", "nd"]})), "grullo", "morello dun")
	uguali(Genetica.colore_id(_g({"E": ["e", "e"], "D": ["D", "D"]})), "falbo_rosso", "sauro dun")
	uguali(Genetica.colore_id(_g({"A": ["a", "a"], "Z": ["Z", "n"]})), "morello_argento", "morello silver")
	uguali(Genetica.colore_id(_g({"E": ["e", "e"], "Z": ["Z", "Z"]})), "sauro", "silver nascosto sul sauro")


func test_motivi_e_grigio() -> void:
	var g := _g({"G": ["G", "g"], "TO": ["TO", "n"]})
	uguali(Genetica.motivi(g), ["grigio", "tobiano"], "grigio + tobiano")
	var giovane := Genetica.mantello(g, 1.0)
	var vecchio := Genetica.mantello(g, 10.0)
	vero(vecchio.grigio > giovane.grigio, "il grigio schiarisce con l'età")
	vero(vecchio.corpo.v > giovane.corpo.v, "corpo più chiaro da vecchio")
	uguali(Genetica.motivi(_g({"LP": ["LP", "n"], "PATN": ["P", "n"]})), ["leopardato"], "LP + PATN")
	uguali(Genetica.motivi(_g({"LP": ["LP", "LP"], "PATN": ["P", "n"]})), ["fewspot"], "LP/LP + PATN")
	uguali(Genetica.motivi(_g({"LP": ["LP", "n"]})), ["coperta"], "LP senza PATN")


func test_figlio_mendel() -> void:
	# sauro × sauro dà sempre sauro; cremello × morello dà sempre una dose di crema
	var sauro := _g({"E": ["e", "e"]})
	for i in 50:
		uguali(Genetica.dosi(Genetica.figlio(sauro, sauro, rng), "E"), 0, "ee × ee")
	var cremello := _g({"E": ["e", "e"], "Cr": ["Cr", "Cr"]})
	var morello := _g({"E": ["E", "E"], "A": ["a", "a"]})
	for i in 50:
		var f := Genetica.figlio(cremello, morello, rng)
		uguali(Genetica.dosi(f, "Cr"), 1, "Cr/Cr × n/n")
		uguali(Genetica.dosi(f, "E"), 1, "ee × EE = Ee")


func test_tutti_i_colori_hanno_un_nome() -> void:
	for i in 400:
		var g := Genetica.geni_casuali(rng, {"Cr": 0.4, "D": 0.4, "Z": 0.4, "G": 0.3, "TO": 0.3, "LP": 0.3})
		var m := Genetica.mantello(g, rng.randf_range(0.0, 15.0))
		vero(Genetica.COLORI.has(m.colore_id), "colore %s" % m.colore_id)
		vero(String(m.nome) != "", "nome vuoto")
