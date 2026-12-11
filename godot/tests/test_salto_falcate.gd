extends Caso
## La conta delle falcate "3… 2… 1…": l'"1" cade sul punto di battuta ideale, la finestra è quella delle regole.


func _cavallo(velocita: int, carattere: int = 60) -> Dictionary:
	var c := Cavallo.crea(rng, {"razza": "Hannoveraner", "eta": 7.0})
	c.stats.velocita = velocita
	c.stats.carattere = carattere
	return c


func test_falcata_dal_galoppo() -> void:
	var f := SaltoFalcate.lunghezza(5.4)
	vero(f > 2.8 and f < 3.4, "falcata di galoppo da campo ostacoli %.2f m" % f)
	vero(SaltoFalcate.lunghezza(6.0) > f, "più veloce = falcata più lunga")


func test_battiti_tre_due_uno() -> void:
	var f := 3.2
	uguali(SaltoFalcate.battito(-7.0, f), 0, "prima della conta")
	uguali(SaltoFalcate.battito(-6.4, f), 3, "3 due falcate prima")
	uguali(SaltoFalcate.battito(-5.0, f), 3, "resta 3 fino al battito dopo")
	uguali(SaltoFalcate.battito(-3.2, f), 2, "2 una falcata prima")
	uguali(SaltoFalcate.battito(0.0, f), 1, "1 sul punto ideale")
	uguali(SaltoFalcate.battito(1.0, f), 1, "1 ancora per poco")
	uguali(SaltoFalcate.battito(2.0, f), 0, "poi sparisce")
	uguali(SaltoFalcate.errore_del_battito(1, f), 0.0, "toccare sull'1 = stacco ideale")


func test_battiti_passati_tra_due_istanti() -> void:
	var f := 3.0
	uguali(SaltoFalcate.battiti_passati(-6.5, -5.9, f), [3], "passa il 3")
	uguali(SaltoFalcate.battiti_passati(-3.1, -2.9, f), [2], "passa il 2")
	uguali(SaltoFalcate.battiti_passati(-0.1, 0.05, f), [1], "passa l'1")
	uguali(SaltoFalcate.battiti_passati(-2.0, -1.0, f), [], "nessuno")
	uguali(SaltoFalcate.battiti_passati(-7.0, 0.5, f), [3, 2, 1], "tutti (passo lungo)")


func test_toccare_sull_uno_e_perfetto_sul_due_no() -> void:
	## Per ogni categoria e cavallo (lento o veloce, calmo o nervoso): sull'1 perfetto, sul 2 fuori dalla finestra.
	for cat in SaltoRegole.CATEGORIE:
		for vel in [10, 50, 95]:
			for car in [15, 90]:
				var c := _cavallo(vel, car)
				var f := SaltoFalcate.lunghezza(SaltoRegole.velocita(c))
				var fin := SaltoRegole.finestre(cat, c)
				uguali(SaltoFalcate.esito_atteso(1, fin, f), "perfetto", "%s vel %d: sull'1" % [cat.id, vel])
				vero(SaltoFalcate.esito_atteso(2, fin, f) in ["rischio", "rifiuto"], "%s vel %d: sul 2 troppo presto" % [cat.id, vel])
				uguali(SaltoFalcate.esito_atteso(3, fin, f), "rifiuto", "%s: sul 3 rifiuto" % cat.id)


func test_finestra_in_falcate_e_secondi() -> void:
	var c := _cavallo(50)
	var v := SaltoRegole.velocita(c)
	var f := SaltoFalcate.lunghezza(v)
	var fin := SaltoRegole.finestre(SaltoRegole.categoria("c120"), c)
	var ff := SaltoFalcate.finestra(fin, f)
	vero(absf(float(ff.perfetto) * f - float(fin.perfetto)) < 0.0001, "stessa finestra, in falcate")
	vero(float(ff.buono) < 0.5, "la finestra buona è meno di mezza falcata: bisogna andare a tempo")
	var fs := SaltoFalcate.finestra_secondi(fin, v)
	vero(float(fs.perfetto) > 0.05 and float(fs.perfetto) < 0.2, "perfetto entro ±%.2f s dal battito" % float(fs.perfetto))
	var gp := SaltoFalcate.finestra(SaltoRegole.finestre(SaltoRegole.categoria("gp"), c), f)
	vero(float(gp.perfetto) < float(ff.perfetto), "nel Gran Premio la finestra è più stretta")


func test_l_uno_cade_dove_la_zona_di_battuta_delle_regole() -> void:
	## Il bot che tocca sull'1 stacca con errore 0: esito_stacco lo giudica perfetto (o buono se sbaglia l'altezza).
	var c := _cavallo(50)
	var cat := SaltoRegole.categoria("ludica")
	var fin := SaltoRegole.finestre(cat, c)
	var el := {"tipo": "verticale", "altezza": 60, "larghezza": 0, "ideale": 1.5, "x": 10.0, "atterraggio": 1.6}
	var e := SaltoRegole.esito_stacco(SaltoFalcate.errore_del_battito(1, 3.1), el, fin, 0.8, rng)
	vero(String(e.esito) in ["perfetto", "abbattuto"], "stacco sull'1: %s" % e.esito)
	uguali(float(e.errore), 0.0, "errore zero")
