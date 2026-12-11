extends Caso
## Cure in scuderia: effetti, limiti giornalieri, spazzola, allenamento in piano.

const OGGI := 5


func _cavallo(bisogni: Dictionary = {}) -> Dictionary:
	var c := Cavallo.crea(rng, {"eta": 6.0, "giorno": OGGI, "nome": "Prova"})
	c.bisogni = {"fame": 50, "sete": 50, "pulizia": 50, "energia": 50, "umore": 50}
	for k in bisogni:
		c.bisogni[k] = bisogni[k]
	c.legame = 10
	return c


func _json(c: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(c))


func test_effetti_dei_cibi() -> void:
	var c := _cavallo()
	uguali(Cure.applica(c, "fieno", OGGI), {"fame": 40}, "fieno")
	var d := Cure.applica(c, "carote", OGGI)
	uguali(d, {"fame": 5, "umore": 15, "legame": 3}, "carote")
	uguali(Cure.applica(c, "mele", OGGI), {"umore": 20, "legame": 3}, "mele")
	var c2 := _cavallo()
	uguali(Cure.applica(c2, "avena", OGGI), {"fame": 25, "energia": 15}, "avena")


func test_tetto_a_cento() -> void:
	var c := _cavallo({"fame": 90})
	uguali(Cure.applica(c, "fieno", OGGI), {"fame": 10}, "solo fino a 100")
	uguali(int(c.bisogni.fame), 100, "fame al massimo")
	vero(Cure.motivo_no(c, "fieno", OGGI, {"fieno": 3}) != "", "sazio: rifiuta il fieno")


func test_acqua_riempie() -> void:
	var c := _cavallo({"sete": 12})
	uguali(Cure.applica(c, "acqua", OGGI), {"sete": 88}, "acqua")
	vero(Cure.motivo_no(c, "acqua", OGGI) != "", "ha già bevuto")


func test_scorta_mancante() -> void:
	var c := _cavallo()
	vero(Cure.motivo_no(c, "avena", OGGI, {"avena": 0}).contains("mercato"), "senza avena")
	uguali(Cure.motivo_no(c, "avena", OGGI, {"avena": 1}), "", "con avena")


func test_zollette_troppo_zucchero() -> void:
	var c := _cavallo({"umore": 40})
	var sc := {"zollette": 9}
	uguali(Cure.applica(c, "zollette", OGGI), {"umore": 25, "legame": 5}, "prima zolletta")
	uguali(Cure.applica(c, "zollette", OGGI), {"umore": 25, "legame": 5}, "seconda zolletta")
	uguali(Cure.motivo_no(c, "zollette", OGGI, sc), "", "la terza si può dare")
	uguali(Cure.applica(c, "zollette", OGGI), {"umore": Cure.TROPPO_ZUCCHERO}, "troppo zucchero")
	uguali(Cure.motivo_no(c, "zollette", OGGI, sc), "Ha già mangiato abbastanza zollette oggi.", "quarta: no")
	uguali(Cure.motivo_no(c, "zollette", OGGI + 1, sc), "", "il giorno dopo di nuovo")


func test_zoccoli_e_coccole_una_volta() -> void:
	var c := _cavallo()
	uguali(Cure.applica(c, "zoccoli", OGGI), {"umore": 5, "legame": 1}, "zoccoli")
	vero(Cure.motivo_no(c, "zoccoli", OGGI) != "", "zoccoli: una volta")
	uguali(Cure.motivo_no(c, "coccole", OGGI), "", "coccole possibili")
	Cure.applica(c, "coccole", OGGI)
	vero(Cure.motivo_no(c, "coccole", OGGI) != "", "coccole: una volta")
	uguali(Cure.motivo_no(c, "coccole", OGGI + 1), "", "domani di nuovo")


func test_registro_dopo_json() -> void:
	var c := _cavallo()
	Cure.applica(c, "zoccoli", OGGI)
	var c2 := _json(c)
	uguali(Cure.conta(c2, "zoccoli", OGGI), 1, "il registro regge il JSON")
	vero(Cure.motivo_no(c2, "zoccoli", OGGI) != "", "limite anche dopo il JSON")
	Cure.applica(c2, "fieno", OGGI)
	uguali(Cure.conta(c2, "zoccoli", OGGI), 1, "registro intatto")


func test_macchie_secondo_pulizia() -> void:
	uguali(Cure.macchie_iniziali(100), 0, "pulito")
	uguali(Cure.macchie_iniziali(95), 1, "quasi pulito")
	uguali(Cure.macchie_iniziali(70), 3, "70")
	uguali(Cure.macchie_iniziali(0), Cure.MACCHIE_MAX, "sporchissimo")


func test_spazzola_fino_in_fondo() -> void:
	var c := _cavallo({"pulizia": 72, "umore": 50})
	var n := Cure.macchie_iniziali(72)
	uguali(n, 3, "tre macchie")
	uguali(Cure.togli_macchia(c, 2, OGGI), {"pulizia": 10}, "prima macchia")
	Cure.togli_macchia(c, 1, OGGI)
	var ultima := Cure.togli_macchia(c, 0, OGGI)
	uguali(int(c.bisogni.pulizia), 100, "pulizia piena")
	uguali(int(ultima.get("umore", 0)), 5, "umore +5 alla fine")
	uguali(int(ultima.get("legame", 0)), 2, "legame +2 alla fine")
	vero(Cure.motivo_no(c, "spazzola", OGGI) != "", "già lucido")


func test_spazzola_premio_una_volta_al_giorno() -> void:
	var c := _cavallo({"pulizia": 95})
	Cure.togli_macchia(c, 0, OGGI)
	c.bisogni.pulizia = 95
	var d := Cure.togli_macchia(c, 0, OGGI)
	uguali(d, {"pulizia": 5}, "niente secondo premio oggi")


func test_punti_allenamento() -> void:
	uguali(Cure.punti_allenamento(0.6), 1, "forma bassa")
	uguali(Cure.punti_allenamento(0.85), 2, "forma media")
	uguali(Cure.punti_allenamento(1.05), 3, "forma ottima")


func test_allenamento_in_piano() -> void:
	var c := _cavallo({"energia": 60})
	c.potenziale = 100
	var v0 := int(c.stats.velocita)
	uguali(Cure.motivo_no(c, "allenamento", OGGI), "", "si può allenare")
	var r := Cure.allena_in_piano(c, "velocita", OGGI)
	uguali(int(r.energia), -Cure.ENERGIA_ALLENAMENTO, "energia −20")
	vero(int(r.punti) >= 1 and int(r.punti) <= 3, "1-3 punti")
	uguali(int(c.stats.velocita), v0 + int(r.punti), "stat aumentata")
	vero(Cure.motivo_no(c, "allenamento", OGGI) != "", "una volta al giorno")


func test_allenamento_rifiutato() -> void:
	var stanco := _cavallo({"energia": 10})
	vero(Cure.motivo_no(stanco, "allenamento", OGGI).contains("stanc"), "troppo stanco")
	var puledro := Cavallo.crea(rng, {"eta": 1.0, "giorno": OGGI})
	vero(Cure.motivo_no(puledro, "allenamento", OGGI).contains("giovane"), "puledro")


func test_descrivi() -> void:
	uguali(Cure.descrivi({"umore": 15, "legame": 3}), ["+15 umore", "+3 legame"], "scritte")
	uguali(Cure.descrivi({"energia": -20}), ["-20 energia"], "negativo")
