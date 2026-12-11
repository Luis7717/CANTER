extends Caso
## Percorso del salto: ripetibile col seme, numeri e combinazioni coerenti con la categoria, barrage.


func _rng(seme: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seme
	return r


func test_stesso_seme_stesso_percorso() -> void:
	var cat := SaltoRegole.categoria("c135")
	var a := SaltoPercorso.genera(cat, _rng(7))
	var b := SaltoPercorso.genera(cat, _rng(7))
	uguali(JSON.stringify(a), JSON.stringify(b), "ripetibile")
	var c := SaltoPercorso.genera(cat, _rng(8))
	vero(JSON.stringify(a) != JSON.stringify(c), "seme diverso, percorso diverso")


func test_numeri_e_tipi_per_categoria() -> void:
	for cat in SaltoRegole.CATEGORIE:
		for seme in 10:
			var p := SaltoPercorso.genera(cat, _rng(seme))
			uguali(int(p.numeri), int(cat.ostacoli), "numeri %s" % cat.id)
			vero(int(p.numeri) >= 8 and int(p.numeri) <= 12, "8-12 ostacoli")
			var tipi := {}
			for el in p.elementi:
				tipi[el.tipo] = true
				if el.tipo != "riviera":
					vero(int(el.altezza) <= int(cat.altezza) and int(el.altezza) >= int(cat.altezza) - 10, "altezza %s" % cat.id)
			uguali(tipi.has("riviera"), int(cat.riviera) > 0, "riviera solo in C 135 e GP")
			uguali(tipi.has("triplice"), bool(cat.triplice), "triplice %s" % cat.id)
			uguali(SaltoPercorso.gruppi_di(p.elementi).size(), int(cat.ostacoli), "gruppi = numeri")


func test_numerazione_crescente_e_lettere() -> void:
	var p := SaltoPercorso.genera(SaltoRegole.categoria("gp"), _rng(3))
	var atteso := 1
	for g in SaltoPercorso.gruppi_di(p.elementi):
		uguali(int(g[0].num), atteso, "numero")
		if g.size() > 1:
			uguali(String(g[0].lettera), "A", "prima lettera")
			uguali(String(g[-1].lettera), "ABC"[g.size() - 1], "ultima lettera")
		atteso += 1
	uguali(SaltoPercorso.gruppi_di(p.elementi).filter(func(g): return g.size() == 3).size(), 1, "una tripla in GP")


func test_distanze_delle_combinazioni() -> void:
	for seme in 20:
		var p := SaltoPercorso.genera(SaltoRegole.categoria("gp"), _rng(seme))
		var els: Array = p.elementi
		for i in range(1, els.size()):
			var d := float(els[i].x) - SaltoPercorso.fine_elemento(els[i - 1])
			if int(els[i].num) == int(els[i - 1].num):
				vero(d >= 7.2 and d <= 11.1, "distanza interna %.1f" % d)
				vero(int(els[i].falcate) in [1, 2], "falcate")
				if int(els[i].falcate) == 1:
					vero(d <= 8.1, "una falcata %.1f" % d)
			else:
				vero(d >= SaltoPercorso.DISTANZA_MIN - 0.1, "tra ostacoli %.1f" % d)


func test_tempo_massimo_ragionevole() -> void:
	for cat in SaltoRegole.CATEGORIE:
		var p := SaltoPercorso.genera(cat, _rng(1))
		vero(int(p.tempo_max) >= 30 and int(p.tempo_max) <= 110, "tempo %s %d" % [cat.id, int(p.tempo_max)])
		vero(float(p.arrivo) > SaltoPercorso.fine_elemento(p.elementi[-1]), "arrivo dopo l'ultimo")


func test_barrage_piu_corto_stessi_numeri() -> void:
	var cat := SaltoRegole.categoria("c120")
	var p := SaltoPercorso.genera(cat, _rng(11))
	var b := SaltoPercorso.barrage(p, cat, _rng(12))
	vero(b.barrage, "segnato come barrage")
	vero(float(b.lunghezza) < float(p.lunghezza), "più corto")
	vero(int(b.numeri) >= 6 and int(b.numeri) <= 7, "6-7 ostacoli")
	var numeri := {}
	for el in p.elementi:
		numeri[int(el.num)] = true
	for el in b.elementi:
		vero(numeri.has(int(el.num)), "numero dal percorso base")
	vero(float(b.elementi[0].x) != 0.0, "x assegnate")
	uguali(float(p.elementi[0].x), SaltoPercorso.PRIMO_OSTACOLO_M, "il percorso base non è toccato")


func test_primo_del_gruppo() -> void:
	var els := [{"num": 1}, {"num": 2}, {"num": 2}, {"num": 2}, {"num": 3}]
	uguali(SaltoPercorso.primo_del_gruppo(els, 3), 1, "torna alla A")
	uguali(SaltoPercorso.primo_del_gruppo(els, 4), 4, "singolo")


func test_etichette() -> void:
	uguali(SaltoPercorso.etichetta({"num": 7, "lettera": "B"}), "7B", "etichetta")
	vero(SaltoPercorso.descrizione({"tipo": "oxer", "altezza": 120, "larghezza": 130}).begins_with("Oxer"), "oxer")
	uguali(SaltoPercorso.descrizione({"tipo": "riviera", "altezza": 0, "larghezza": 350}), "Riviera 3,5 m", "riviera")
