extends Caso
## Passeggiate in 3D: spaventi lungo il sentiero e la carezza sul collo che calma il cavallo.

const SCHERMO := Vector2(390, 844)


func _rng(seme: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seme
	return r


func _carezza(da: Vector2, a: Vector2, passi: int = 12) -> Array:
	var punti := []
	for i in passi + 1:
		punti.append(da.lerp(a, float(i) / passi))
	return punti


func test_spaventi_ripetibili_e_lontani_dagli_altri_eventi() -> void:
	for sid in Sentieri.ORDINE:
		for seme in 25:
			var p := Sentieri.genera(sid, _rng(seme), {"forza_selvatico": seme % 2 == 0})
			var s := Spaventi.genera(p, _rng(500 + seme))
			uguali(JSON.stringify(s), JSON.stringify(Spaventi.genera(p, _rng(500 + seme))), "stesso seme, stessi spaventi")
			vero(s.size() >= 1 and s.size() <= Spaventi.QUANTI_MAX, "da 1 a 3 spaventi (%s: %d)" % [sid, s.size()])
			for e in s:
				vero(String(e.causa) in Spaventi.cause(sid), "causa del sentiero")
				vero(float(e.pos) > Sentieri.INIZIO and float(e.pos) < float(p.lunghezza) - Sentieri.FINE, "dentro il sentiero")
				for o in p.eventi:
					var d := absf(float(o.pos) - float(e.pos))
					if String(o.tipo) in Sentieri.OSTACOLI:
						vero(d >= Spaventi.LIBERO_OSTACOLI, "lontano da tronchi e rami")
					elif String(o.tipo) == "bivio":
						vero(float(e.pos) < float(o.pos) - 12.0 or float(e.pos) > float(o.fine) + 8.0, "fuori dal bivio")
					elif String(o.tipo) == "selvatico":
						vero(float(e.pos) < float(o.pos) - 8.0 or float(e.pos) > float(o.pos) + Sentieri.QUIETE_SELVATICO,
							"niente spaventi mentre ci si avvicina al selvatico")


func test_quasi_sempre_almeno_due_spaventi() -> void:
	var due := 0
	for seme in 60:
		var p := Sentieri.genera("bosco", _rng(seme))
		if Spaventi.genera(p, _rng(seme + 7)).size() >= Spaventi.QUANTI_MIN:
			due += 1
	vero(due >= 50, "almeno due spaventi in quasi tutte le passeggiate (%d su 60)" % due)


func test_il_percorso_non_cambia() -> void:
	var p := Sentieri.genera("montagna", _rng(3))
	var prima := JSON.stringify(p)
	Spaventi.genera(p, _rng(4))
	uguali(JSON.stringify(p), prima, "gli spaventi sono a parte: il percorso delle regole resta uguale")


func test_finestra_piu_corta_alle_andature_veloci() -> void:
	vero(Spaventi.finestra("passo") > Spaventi.finestra("trotto"), "al passo più tempo che al trotto")
	vero(Spaventi.finestra("trotto") > Spaventi.finestra("galoppo"), "al trotto più tempo che al galoppo")
	vero(Spaventi.finestra("galoppo") >= 1.0, "anche al galoppo si fa in tempo")


func test_senza_carezza_scarta() -> void:
	var s := Spaventi.nuovo("fagiano", "trotto")
	var passi := int(ceil(Spaventi.finestra("trotto") / 0.1)) + 1
	for i in passi:
		s = Spaventi.aggiorna(s, 0.1)
	uguali(s.esito, "scarto", "finestra scaduta: scarta")
	uguali(Spaventi.calma(s).esito, "scarto", "una carezza dopo non cambia l'esito")


func test_carezza_in_tempo_calma() -> void:
	var s := Spaventi.nuovo("fruscio", "galoppo")
	s = Spaventi.aggiorna(s, 0.5)
	uguali(s.esito, "", "ancora in tempo")
	vero(Spaventi.rimasto(s) > 0.0 and Spaventi.rimasto(s) < 1.0, "anello del tempo che cala")
	var c := Spaventi.calma(s)
	uguali(c.esito, "calmato", "calmato")
	uguali(s.esito, "", "lo stato vecchio non cambia")
	uguali(Spaventi.aggiorna(c, 10.0).esito, "calmato", "calmato resta calmato")


func test_carezza_sul_collo_e_non_altrove() -> void:
	var z := Spaventi.zona(SCHERMO)
	vero(z.position.y > SCHERMO.y * 0.4 and z.end.y < SCHERMO.y * 0.9, "il collo è in basso nello schermo")
	var centro := z.get_center()
	var lungo := _carezza(centro + Vector2(0, -60), centro + Vector2(0, 60))
	vero(Spaventi.carezza_valida(lungo, SCHERMO), "scorrere lungo il collo vale")
	var corto := _carezza(centro, centro + Vector2(0, 30))
	vero(not Spaventi.carezza_valida(corto, SCHERMO), "un tocco breve no")
	var in_cielo := _carezza(Vector2(195, 100), Vector2(195, 260))
	vero(not Spaventi.carezza_valida(in_cielo, SCHERMO), "sul cielo non vale")
	var di_lato := _carezza(Vector2(20, centro.y - 60), Vector2(20, centro.y + 60))
	vero(not Spaventi.carezza_valida(di_lato, SCHERMO), "fuori dal collo non vale")
	var avanti_indietro := []
	for i in 6:
		avanti_indietro.append(centro + Vector2(0, -20 if i % 2 == 0 else 20))
	vero(Spaventi.carezza_valida(avanti_indietro, SCHERMO), "anche avanti e indietro, come una carezza vera")


func test_carezze_danno_legame_alla_fine() -> void:
	var c := Cavallo.crea(rng, {"razza": "Maremmano", "eta": 6.0, "giorno": 1})
	var base := {"sentiero": "bosco", "frazione": 1.0, "secondi": {"trotto": 60.0}, "inciampi": 0}
	var senza := EsitoPasseggiata.effetti(c, base)
	var con_carezze := base.duplicate()
	con_carezze["carezze"] = 2
	var con := EsitoPasseggiata.effetti(c, con_carezze)
	uguali(int(con.legame) - int(senza.legame), 2 * Spaventi.LEGAME_CAREZZA, "+1 legame per ogni spavento calmato")
	uguali(int(con.umore), int(senza.umore), "l'umore non cambia")
	# uno scarto conta come un inciampo: perde il bonus di legame senza inciampi e toglie umore
	var scarto := base.duplicate()
	scarto["inciampi"] = 1
	scarto["umore_delta"] = EsitoPasseggiata.UMORE_INCIAMPO
	var e := EsitoPasseggiata.effetti(c, scarto)
	uguali(int(senza.legame) - int(e.legame), EsitoPasseggiata.LEGAME_SENZA_INCIAMPI, "lo scarto toglie il bonus")
	vero(int(e.umore) < int(senza.umore), "e un po' d'umore")
