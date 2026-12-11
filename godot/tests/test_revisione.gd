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


func test_fantino_con_valori_strani_dal_salvataggio() -> void:
	var f := Fantino.valido({"nome": ["x"], "corpo": 3, "viso": [1, 2], "capelli": {"a": 1}, "giacca": "rosso", "casco": 2.0})
	uguali(f.nome, "", "nome non testo: vuoto")
	uguali(f.corpo, Fantino.predefinito().corpo, "corpo non testo: predefinito")
	uguali(f.viso, Fantino.predefinito().viso, "viso lista: predefinito")
	uguali(f.capelli, Fantino.predefinito().capelli, "capelli dizionario: predefinito")
	uguali(f.giacca, Fantino.predefinito().giacca, "giacca testo: predefinito")
	uguali(f.casco, 2, "numero del JSON reso intero")
