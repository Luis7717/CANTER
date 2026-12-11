extends Caso
## Rivali simulati, classifica e barrage.


func _rng(seme: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seme
	return r


func _p(nome: String, pen: int, tempo: float, barrage: Dictionary = {}, elim: bool = false) -> Dictionary:
	return {"nome": nome, "giocatore": false, "giro": {"penalita": pen, "tempo": tempo, "eliminato": elim},
		"barrage": barrage}


func test_rivali_ripetibili_e_numerosi() -> void:
	var cat := SaltoRegole.categoria("b100")
	var a := SaltoRivali.genera(cat, _rng(5))
	var b := SaltoRivali.genera(cat, _rng(5))
	uguali(JSON.stringify(a), JSON.stringify(b), "stessi rivali col seme")
	vero(a.size() >= 7 and a.size() <= 11, "7-11 rivali")
	var nomi := {}
	for r in a:
		nomi[r.nome] = true
		vero(String(r.nome).contains(" su "), "binomio cavaliere su cavallo")
	uguali(nomi.size(), a.size(), "nomi diversi")


func test_percentuale_di_netti_realistica() -> void:
	for cat in SaltoRegole.CATEGORIE:
		var r := _rng(99)
		var perc := SaltoPercorso.genera(cat, r)
		var netti := 0
		var prove := 0
		for k in 30:
			for riv in SaltoRivali.genera(cat, r):
				prove += 1
				if SaltoRivali.netto(SaltoRivali.simula_giro(riv, perc, r)):
					netti += 1
		var quota := float(netti) / prove
		vero(quota > 0.15 and quota < 0.7, "netti in %s: %.2f" % [cat.id, quota])


func test_tempi_dei_rivali_vicini_al_tempo_accordato() -> void:
	var cat := SaltoRegole.categoria("c120")
	var r := _rng(4)
	var perc := SaltoPercorso.genera(cat, r)
	for riv in SaltoRivali.genera(cat, r):
		var g := SaltoRivali.simula_giro(riv, perc, r)
		if not g.eliminato:
			vero(float(g.tempo) > float(perc.tempo_max) * 0.6 and float(g.tempo) < float(perc.tempo_max) * 1.4, "tempo %.1f" % float(g.tempo))


func test_classifica_percorso_base() -> void:
	var ps := [_p("C", 4, 50.0), _p("A", 0, 60.0), _p("B", 0, 55.0), _p("E", 0, 0.0, {}, true), _p("D", 4, 49.0)]
	var cl := SaltoRivali.classifica(ps)
	uguali(cl.map(func(p): return p.nome), ["B", "A", "D", "C", "E"], "ordine")
	uguali(int(cl[0].posizione), 1, "primo")
	uguali(int(cl[-1].posizione), 0, "eliminato senza posizione")


func test_classifica_con_barrage() -> void:
	var ps := [
		_p("A", 0, 60.0, {"penalita": 4, "tempo": 38.0, "eliminato": false}),
		_p("B", 0, 62.0, {"penalita": 0, "tempo": 41.0, "eliminato": false}),
		_p("C", 0, 55.0, {"penalita": 0, "tempo": 40.0, "eliminato": false}),
		_p("D", 1, 70.0),
	]
	vero(SaltoRivali.serve_barrage(ps), "tre netti: barrage")
	var cl := SaltoRivali.classifica(ps)
	uguali(cl.map(func(p): return p.nome), ["C", "B", "A", "D"], "barrage: penalità poi tempo")


func test_serve_barrage() -> void:
	vero(not SaltoRivali.serve_barrage([_p("A", 0, 50.0), _p("B", 4, 40.0)]), "un solo netto: vince lui")
	vero(SaltoRivali.serve_barrage([_p("A", 0, 50.0), _p("B", 0, 52.0)]), "due netti")


func test_barrage_dei_rivali() -> void:
	var cat := SaltoRegole.categoria("c135")
	var r := _rng(21)
	var perc := SaltoPercorso.genera(cat, r)
	var rivali := SaltoRivali.genera(cat, r)
	SaltoRivali.simula_tutti(rivali, perc, r)
	var bar := SaltoPercorso.barrage(perc, cat, r)
	var netti := SaltoRivali.netti(rivali)
	SaltoRivali.simula_tutti(netti, bar, r, true)
	for p in netti:
		vero(not p.barrage.is_empty(), "i netti corrono il barrage")
	var cl := SaltoRivali.classifica(rivali)
	if netti.size() > 0:
		vero(not cl[0].barrage.is_empty(), "il vincitore è uscito dal barrage")
	uguali(SaltoRivali.posizione_giocatore(cl), 0, "nessun giocatore")
