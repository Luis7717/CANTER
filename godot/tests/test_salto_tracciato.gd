extends Caso
## Linea del percorso sul campo: continua, con curve tra gli ostacoli, dritta davanti a ogni salto, ripetibile.


func _rng(seme: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seme
	return r


func _percorso(cat_id: String, seme: int) -> Dictionary:
	return SaltoPercorso.genera(SaltoRegole.categoria(cat_id), _rng(seme))


func test_stesso_seme_stessa_linea() -> void:
	var p := _percorso("c120", 4)
	var a := SaltoTracciato.costruisci(p, _rng(9))
	var b := SaltoTracciato.costruisci(p, _rng(9))
	uguali(var_to_str(a), var_to_str(b), "ripetibile")


func test_linea_continua_e_lunga_giusta() -> void:
	## Camminando sulla linea a passi di 0,25 m si fa davvero 0,25 m (niente salti né buchi tra i tratti).
	for seme in 6:
		var tr := SaltoTracciato.costruisci(_percorso("gp", seme), _rng(seme + 100))
		var s := float(tr.s_inizio)
		var prima := SaltoTracciato.punto(tr, s)
		var phi_prima := float(SaltoTracciato.posa(tr, s).phi)
		while s < float(tr.s_fine):
			s += 0.25
			var q := SaltoTracciato.punto(tr, s)
			var phi := float(SaltoTracciato.posa(tr, s).phi)
			var passo := q.distance_to(prima)
			vero(passo > 0.24 and passo < 0.2501, "passo %.4f a s=%.2f" % [passo, s])
			vero(absf(phi - phi_prima) < 0.25 * 1.0 / SaltoTracciato.RAGGIO_MIN + 0.0001, "direzione continua a s=%.2f" % s)
			prima = q
			phi_prima = phi


func test_ci_sono_curve_ma_dritto_davanti_agli_ostacoli() -> void:
	for seme in 10:
		var p := _percorso("c135", seme)
		var tr := SaltoTracciato.costruisci(p, _rng(seme))
		var curve := 0
		for t in tr.tratti:
			if absf(float(t.k)) > 0.0:
				curve += 1
				vero(1.0 / absf(float(t.k)) >= SaltoTracciato.RAGGIO_MIN - 0.001, "raggio minimo")
		vero(curve >= 3, "curve tra gli ostacoli (%d)" % curve)
		for el in p.elementi:
			var da := float(el.x) - float(el.ideale) - SaltoRegole.ZONA_APPROCCIO
			var a := SaltoPercorso.fine_elemento(el) + float(el.atterraggio)
			var s := da
			while s <= a:
				uguali(SaltoTracciato.curvatura(tr, s), 0.0, "dritto davanti a %s (s=%.1f)" % [SaltoPercorso.etichetta(el), s])
				s += 0.5


func test_anche_il_barrage_ha_la_sua_linea() -> void:
	var cat := SaltoRegole.categoria("c120")
	var p := SaltoPercorso.genera(cat, _rng(11))
	var b := SaltoPercorso.barrage(p, cat, _rng(12))
	var tr := SaltoTracciato.costruisci(b, _rng(13))
	vero(float(tr.s_fine) > float(b.arrivo), "oltre l'arrivo")
	for el in b.elementi:
		uguali(SaltoTracciato.curvatura(tr, float(el.x)), 0.0, "dritto sull'ostacolo")


func test_ostacoli_distanti_tra_loro() -> void:
	## Le curve non posano un ostacolo addosso a un altro (numeri diversi).
	for cat in SaltoRegole.CATEGORIE:
		for seme in 8:
			var p := SaltoPercorso.genera(cat, _rng(seme))
			var tr := SaltoTracciato.costruisci(p, _rng(seme * 3 + 1))
			var els: Array = p.elementi
			for i in els.size():
				for j in range(i + 1, els.size()):
					if int(els[i].num) == int(els[j].num):
						continue
					var d := SaltoTracciato.punto(tr, float(els[i].x)).distance_to(SaltoTracciato.punto(tr, float(els[j].x)))
					vero(d > 5.0, "%s e %s a %.1f m (%s seme %d)" % [SaltoPercorso.etichetta(els[i]), SaltoPercorso.etichetta(els[j]), d, cat.id, seme])


func test_percorso_raccolto_nel_campo() -> void:
	for seme in 8:
		var tr := SaltoTracciato.costruisci(_percorso("gp", seme), _rng(seme))
		var m: Vector2 = tr.mezza
		vero(m.x < 90.0 and m.y < 90.0, "campo ragionevole %s" % str(m))


func test_scarto_a_destra() -> void:
	var tr := SaltoTracciato.costruisci(_percorso("ludica", 1), _rng(1))
	var ps := SaltoTracciato.posa(tr, 0.0)
	var q := SaltoTracciato.punto(tr, 0.0, 1.0)
	uguali(q.distance_to(ps.pos), 1.0, "un metro")
	var avanti := SaltoTracciato.avanti(float(ps.phi))
	vero(absf(avanti.dot(q - Vector2(ps.pos))) < 0.0001, "di lato")
	# destra del cavaliere = avanti × su (con y del piano = z del mondo)
	var dx3 := Vector3(avanti.x, 0, avanti.y).cross(Vector3.UP)
	vero(Vector2(dx3.x, dx3.z).distance_to(q - Vector2(ps.pos)) < 0.0001, "destra coerente col 3D")
