extends Caso
## Regole del salto: stacco, penalità, tempo, premi, sblocchi, aggiornamento del cavallo.


func _cavallo(salto: int = 70, agilita: int = 70, carattere: int = 60) -> Dictionary:
	var c := Cavallo.crea(rng, {"razza": "Hannoveraner", "eta": 7.0})
	c.stats.salto = salto
	c.stats.agilita = agilita
	c.stats.carattere = carattere
	c.potenziale = 100
	return c


func _verticale(h: int) -> Dictionary:
	return {"tipo": "verticale", "altezza": h, "larghezza": 0, "ideale": 1.7, "x": 10.0, "atterraggio": 1.7}


func test_penalita_tempo_ogni_4_secondi_iniziati() -> void:
	uguali(SaltoRegole.penalita_tempo(70.0, 72.0), 0, "dentro il tempo")
	uguali(SaltoRegole.penalita_tempo(72.0, 72.0), 0, "esattamente il tempo")
	uguali(SaltoRegole.penalita_tempo(72.01, 72.0), 1, "appena oltre")
	uguali(SaltoRegole.penalita_tempo(76.0, 72.0), 1, "4 s esatti")
	uguali(SaltoRegole.penalita_tempo(76.2, 72.0), 2, "4 s e un po'")
	uguali(SaltoRegole.penalita_tempo(84.5, 72.0), 4, "12,5 s oltre")


func test_risultato_giro_ed_eliminazione() -> void:
	var r := SaltoRegole.risultato_giro(8, 1, 75.0, 72.0)
	uguali(int(r.penalita), 9, "8 ostacoli + 1 tempo")
	vero(not r.eliminato, "un rifiuto non elimina")
	vero(SaltoRegole.risultato_giro(4, 2, 60.0, 72.0).eliminato, "secondo rifiuto = eliminato")
	vero(SaltoRegole.risultato_giro(0, 0, 150.0, 72.0).eliminato, "oltre il tempo limite = eliminato")


func test_stacco_perfetto_quasi_sempre_pulito() -> void:
	var c := _cavallo(80, 75)
	var cat := SaltoRegole.categoria("ludica")
	var fin := SaltoRegole.finestre(cat, c)
	var el := _verticale(60)
	var puliti := 0
	for i in 200:
		var e := SaltoRegole.esito_stacco(0.0, el, fin, SaltoRegole.capacita(c), rng)
		if e.esito == "perfetto":
			puliti += 1
	vero(puliti >= 195, "perfetti %d/200" % puliti)


func test_stacco_lontano_abbatte_piu_spesso() -> void:
	var c := _cavallo(60, 60)
	var cat := SaltoRegole.categoria("c120")
	var fin := SaltoRegole.finestre(cat, c)
	var el := _verticale(120)
	var cap := SaltoRegole.capacita(c)
	var p0 := SaltoRegole.prob_errore(0.0, el, fin, cap)
	var p1 := SaltoRegole.prob_errore(float(fin.buono) * 0.9, el, fin, cap)
	var p2 := SaltoRegole.prob_errore(-float(fin.presto) * 0.95, el, fin, cap)
	vero(p0 < p1 and p1 < p2, "probabilità crescenti %.2f %.2f %.2f" % [p0, p1, p2])
	vero(p2 > 0.5, "stacco lontanissimo: quasi sempre abbatte")


func test_cavallo_migliore_sbaglia_meno() -> void:
	var cat := SaltoRegole.categoria("gp")
	var el := _verticale(150)
	var debole := _cavallo(55, 55)
	var forte := _cavallo(95, 90)
	var fin := SaltoRegole.finestre(cat, debole)
	vero(SaltoRegole.prob_errore(0.5, el, fin, SaltoRegole.capacita(forte)) <
		SaltoRegole.prob_errore(0.5, el, fin, SaltoRegole.capacita(debole)), "salto e agilità contano")


func test_troppo_presto_e_rifiuto() -> void:
	var c := _cavallo()
	var fin := SaltoRegole.finestre(SaltoRegole.categoria("b100"), c)
	var e := SaltoRegole.esito_stacco(-float(fin.presto) - 0.1, _verticale(100), fin, 0.7, rng)
	uguali(String(e.esito), "rifiuto", "troppo presto")
	uguali(int(e.penalita), 4, "rifiuto 4 penalità")
	vero(SaltoRegole.esito_mancato(1.65, _verticale(100), fin), "arrivato sotto senza stacco: rifiuto")
	vero(not SaltoRegole.esito_mancato(0.2, _verticale(100), fin), "ancora in tempo")


func test_riviera_piede_in_acqua() -> void:
	var el := {"tipo": "riviera", "altezza": 0, "larghezza": 400, "ideale": 0.7, "x": 10.0, "atterraggio": 0.9}
	var fin := SaltoRegole.finestre(SaltoRegole.categoria("gp"), _cavallo())
	var acqua := 0
	for i in 100:
		var e := SaltoRegole.esito_stacco(-2.0, el, fin, 0.5, rng)
		if e.esito == "acqua":
			acqua += 1
			uguali(int(e.penalita), 4, "piede in acqua 4")
		vero(e.esito != "abbattuto", "in riviera niente barriere")
	vero(acqua > 30, "stacco lontano: spesso in acqua (%d)" % acqua)


func test_finestre_piu_strette_in_alto_e_col_carattere_basso() -> void:
	var c := _cavallo()
	var basso := SaltoRegole.finestre(SaltoRegole.categoria("ludica"), c)
	var alto := SaltoRegole.finestre(SaltoRegole.categoria("gp"), c)
	vero(float(alto.perfetto) < float(basso.perfetto), "GP più difficile")
	var nervoso := _cavallo(70, 70, 20)
	var calmo := _cavallo(70, 70, 90)
	var cat := SaltoRegole.categoria("c120")
	vero(float(SaltoRegole.finestre(cat, nervoso).buono) < float(SaltoRegole.finestre(cat, calmo).buono), "carattere")


func test_premi_e_sblocchi() -> void:
	var gp := SaltoRegole.categoria("gp")
	uguali(SaltoRegole.premio(gp, 1), 3200, "primo GP")
	uguali(SaltoRegole.premio(gp, 3), 900, "terzo GP")
	uguali(SaltoRegole.premio(gp, 4), 0, "quarto niente")
	uguali(SaltoRegole.premio(SaltoRegole.ALLENAMENTO, 1), 0, "allenamento niente")
	var st := SaltoRegole.stato_predefinito()
	vero(SaltoRegole.sbloccata(st, 0), "ludica aperta")
	vero(not SaltoRegole.sbloccata(st, 1), "B 100 chiusa")
	SaltoRegole.registra(st, "ludica", 5, {"penalita": 4, "tempo": 50.0})
	vero(not SaltoRegole.sbloccata(st, 1), "quinto non sblocca")
	var esito := SaltoRegole.registra(st, "ludica", 3, {"penalita": 0, "tempo": 48.5})
	vero(esito.nuovo_piazzamento and esito.nuovo_tempo, "record nuovi")
	vero(SaltoRegole.sbloccata(st, 1), "terzo sblocca B 100")
	var r := SaltoRegole.record(st, "ludica")
	uguali(int(r.gare), 2, "gare contate")
	uguali(int(r.netti), 1, "netti contati")


func test_record_dopo_json() -> void:
	var st := SaltoRegole.stato_predefinito()
	SaltoRegole.registra(st, "ludica", 2, {"penalita": 0, "tempo": 47.0})
	var st2: Dictionary = JSON.parse_string(JSON.stringify(st))
	vero(SaltoRegole.sbloccata(st2, 1), "sblocco letto dopo json (float)")
	SaltoRegole.registra(st2, "ludica", 1, {"penalita": 0, "tempo": 46.0})
	uguali(int(SaltoRegole.record(st2, "ludica").piazzamento), 1, "record aggiornato dopo json")


func test_aggiorna_cavallo_dopo_la_gara() -> void:
	var c := _cavallo(60, 60)
	c.bisogni.energia = 90
	var prima := int(c.stats.salto)
	var r := SaltoRegole.aggiorna_cavallo(c, SaltoRegole.categoria("b100"), 1, true)
	uguali(int(c.bisogni.energia), 60, "energia -30")
	uguali(int(c.gare), 1, "gare")
	uguali(int(c.vittorie), 1, "vittoria")
	uguali(int(c.stats.salto), prima + 2, "allena salto")
	vero(int(c.xp.salto) > 0 and int(r.xp) == int(c.xp.salto), "xp")
	var a := SaltoRegole.aggiorna_cavallo(c, SaltoRegole.ALLENAMENTO, 0, false)
	uguali(int(a.energia), -20, "allenamento -20")
	uguali(int(c.gare), 1, "l'allenamento non è una gara")


func test_cavallo_adatto() -> void:
	var g := gioco()
	var c := _cavallo()
	c.nascita = g.oggi() - 2 * Cavallo.GIORNI_PER_ANNO
	vero(SaltoRegole.adatto(c, g.oggi()) != "", "puledro di 2 anni")
	c.nascita = g.oggi() - 6 * Cavallo.GIORNI_PER_ANNO
	c.bisogni.energia = 10
	vero(SaltoRegole.adatto(c, g.oggi()).contains("energia"), "stanco")
	c.bisogni.energia = 80
	uguali(SaltoRegole.adatto(c, g.oggi()), "", "adatto")
