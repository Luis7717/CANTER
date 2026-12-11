extends Caso
## Regole dei gesti della cura: cibo nel posto giusto.


func test_fieno_e_avena_vanno_nella_mangiatoia() -> void:
	uguali(GestiCura.esito_consegna("fieno", "", "mangiatoia"), "ok", "fieno nella mangiatoia")
	uguali(GestiCura.esito_consegna("avena", "", "mangiatoia"), "ok", "avena nella mangiatoia")
	uguali(GestiCura.esito_consegna("fieno", "muso", ""), "sbagliato", "fieno al muso: no")


func test_premi_si_danno_al_muso() -> void:
	for cibo in ["carote", "mele", "zollette"]:
		uguali(GestiCura.esito_consegna(cibo, "muso", ""), "ok", "%s al muso" % cibo)
		uguali(GestiCura.esito_consegna(cibo, "", "mangiatoia"), "sbagliato", "%s nella mangiatoia: no" % cibo)
		uguali(GestiCura.esito_consegna(cibo, "corpo", ""), "sbagliato", "%s sul corpo: no" % cibo)


func test_lasciato_nel_vuoto_non_conta() -> void:
	uguali(GestiCura.esito_consegna("mele", "", ""), "fuori", "nel vuoto")


func test_carezze_solo_su_muso_e_collo() -> void:
	vero(GestiCura.zona_di_carezza("muso") and GestiCura.zona_di_carezza("collo"), "muso e collo")
	vero(not GestiCura.zona_di_carezza("corpo"), "il corpo si spazzola, non si accarezza")
