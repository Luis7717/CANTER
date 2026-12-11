extends Caso
## Regressioni trovate dalla revisione del codice unito.


func test_passeggiata_interrotta_subito_non_da_legame() -> void:
	var c: Dictionary = gioco().cavalli()[0]
	var e := EsitoPasseggiata.effetti(c, {"sentiero": "bosco", "frazione": 0.0, "secondi": {}})
	uguali(int(e.legame), 0, "legame uscendo subito")
	var piena := EsitoPasseggiata.effetti(c, {"sentiero": "bosco", "frazione": 1.0, "secondi": {}})
	vero(int(piena.legame) >= 5, "la passeggiata intera dà ancora legame")


func test_avena_al_massimo_due_al_giorno() -> void:
	var c: Dictionary = gioco().cavalli()[0]
	c.bisogni.fame = 100
	c.bisogni.energia = 10
	var scorte := {"avena": 10}
	for i in 2:
		uguali(Cure.motivo_no(c, "avena", 1, scorte), "", "avena %d" % (i + 1))
		Cure.segna(c, "avena", 1)
	vero(Cure.motivo_no(c, "avena", 1, scorte) != "", "terza avena rifiutata")
