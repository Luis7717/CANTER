extends Caso
## Passeggiate in 3D: la linea del sentiero nel mondo (curve morbide, bivio a due rami).


func _rng(seme: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seme
	return r


func test_parte_dall_origine_verso_meno_z() -> void:
	for sid in Sentieri.ORDINE:
		var t := TracciatoSentiero.crea(sid, 250.0, _rng(1))
		vero(t.centro(0.0).length() < 0.001, "parte dall'origine (%s)" % sid)
		var avanti := -t.posa(0.0).basis.z
		vero(avanti.distance_to(Vector3(0, 0, -1)) < 0.01, "guarda verso −Z all'inizio (%s)" % sid)


func test_linea_continua_e_misurata_in_metri() -> void:
	var t := TracciatoSentiero.crea("bosco", 300.0, _rng(2))
	var s := -40.0
	while s < 300.0:
		var d := t.centro(s).distance_to(t.centro(s + 1.0))
		vero(d > 0.97 and d < 1.03, "un metro di ascissa è circa un metro di strada (%.3f a %.0f)" % [d, s])
		s += 7.0


func test_curve_mai_troppo_strette() -> void:
	for sid in Sentieri.ORDINE:
		for seme in 5:
			var t := TracciatoSentiero.crea(sid, 320.0, _rng(seme))
			vero(t.curvatura_massima() <= 1.0 / TracciatoSentiero.RAGGIO_MIN + 0.0005,
				"raggio almeno %d m in %s" % [int(TracciatoSentiero.RAGGIO_MIN), sid])
	var b := TracciatoSentiero.crea("bosco", 320.0, _rng(9))
	var piu := 0.0
	var s := 0.0
	while s < 320.0:
		piu = maxf(piu, absf(b.angolo(s)))
		s += 5.0
	vero(piu > deg_to_rad(5.0), "il bosco ha delle curve vere (%.1f°)" % rad_to_deg(piu))


func test_ripetibile_col_seme() -> void:
	var a := TracciatoSentiero.crea("montagna", 300.0, _rng(4))
	var b := TracciatoSentiero.crea("montagna", 300.0, _rng(4))
	uguali(a.centro(200.0), b.centro(200.0), "stesso seme, stessa strada")


func test_posa_laterale_a_destra() -> void:
	var t := TracciatoSentiero.crea("lago", 200.0, _rng(5))
	for s in [0.0, 60.0, 150.0]:
		var p := t.posa(s, 3.0)
		var c := t.posa(s)
		vero(absf(p.origin.distance_to(c.origin) - 3.0) < 0.001, "3 m di lato")
		vero((p.origin - c.origin).normalized().dot(c.basis.x) > 0.999, "a destra del sentiero")


func test_bivio_due_rami_che_si_riuniscono() -> void:
	var t := TracciatoSentiero.crea("bosco", 300.0, _rng(6), 100.0, 160.0)
	uguali(t.rami(50.0).size(), 1, "un solo sentiero prima del bivio")
	uguali(t.rami(130.0).size(), 2, "due rami dentro il bivio")
	vero(t.scarto_ramo(130.0, 0) < -5.0 and t.scarto_ramo(130.0, 1) > 5.0, "sinistra e destra")
	vero(absf(t.scarto_ramo(100.5, 0)) < 0.5 and absf(t.scarto_ramo(159.5, 1)) < 0.5, "si aprono e si richiudono piano")
	uguali(t.scarto_ramo(200.0, 1), 0.0, "dopo il bivio di nuovo uno")
	vero(t.distanza_dal_sentiero(130.0, 0.0) > 5.0, "tra i due rami c'è spazio (per gli alberi)")
	vero(t.larghezza_piana(130.0, 6.0) > 6.0 + 5.0, "il terreno piano si allarga al bivio")
