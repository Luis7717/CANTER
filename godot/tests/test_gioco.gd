extends Caso


func test_partita_nuova_ha_un_cavallo() -> void:
	var g := gioco()
	uguali(g.cavalli().size(), 1, "un cavallo all'inizio")
	uguali(String(g.cavalli()[0].nome), "Aurora", "nome")
	vero(g.soldi() > 0, "soldi iniziali")
	vero(g.s.scoperte.razze.has("Maremmano"), "razza scoperta")


func test_razze_coerenti() -> void:
	for razza in Cavallo.RAZZE:
		var c := Cavallo.crea(rng, {"razza": razza})
		vero(Genetica.COLORI.has(Cavallo.mantello(c, 1).colore_id), razza)
	for i in 20:
		uguali(Cavallo.mantello(Cavallo.crea(rng, {"razza": "Frisone"}), 1).colore_id, "morello", "frisone sempre morello")
		vero(Cavallo.mantello(Cavallo.crea(rng, {"razza": "Haflinger"}), 1).colore_id in ["sauro_lavato", "palomino"], "haflinger")


func test_giornata_cala_i_bisogni() -> void:
	var g := gioco()
	var c: Dictionary = g.cavalli()[0]
	var prima := int(c.bisogni.fame)
	g.fine_giornata()
	uguali(g.oggi(), 2, "giorno avanzato")
	vero(int(c.bisogni.fame) < prima, "la fame cala")


func test_soldi() -> void:
	var g := gioco()
	var s0: int = g.soldi()
	vero(not g.spendi(s0 + 1), "non spende più di quanto ha")
	vero(g.spendi(100), "spende")
	uguali(g.soldi(), s0 - 100, "soldi dopo la spesa")


func test_allena_rispetta_il_potenziale() -> void:
	var c := Cavallo.crea(rng)
	c.potenziale = int(c.stats.salto) + 2
	Cavallo.allena(c, "salto", 10)
	uguali(int(c.stats.salto), int(c.potenziale), "non oltre il potenziale")


func test_salvataggio_json_andata_e_ritorno() -> void:
	var g := gioco()
	var testo := JSON.stringify(g.s)
	var di_nuovo = JSON.parse_string(testo)
	vero(di_nuovo is Dictionary, "json valido")
	var c: Dictionary = di_nuovo.cavalli[0]
	# dopo il JSON i numeri sono float: le funzioni devono reggere
	vero(Cavallo.forma(c) > 0.5, "forma leggibile dopo json")
	vero(Genetica.COLORI.has(Cavallo.mantello(c, 1).colore_id), "mantello leggibile dopo json")
