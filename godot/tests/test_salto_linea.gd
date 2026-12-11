extends Caso
## Tenere la linea col dito: chi non sterza in curva esce, chi sterza bene resta in linea; scarto davanti all'ostacolo.

const DT := 1.0 / 60.0


func _curva(st: Dictionary, k: float, v: float, secondi: float, bot: bool) -> Dictionary:
	var s := st
	var t := 0.0
	while t < secondi:
		var sterzo := SaltoLinea.sterzo_bot(s, k, v, DT) if bot else 0.0
		s = SaltoLinea.passo(s, k, v, sterzo, DT)
		t += DT
	return s


func test_senza_sterzare_in_curva_si_esce() -> void:
	# curva di 60° con raggio 8 m a 5,4 m/s, poi 1,2 s di rettilineo
	var k := 1.0 / 8.0
	var v := 5.4
	var st := _curva(SaltoLinea.nuovo(), k, v, (PI / 3.0) / k / v, false)
	st = _curva(st, 0.0, v, 1.2, false)
	vero(float(st.d) < -SaltoLinea.LARGO, "finisce fuori dalla curva, a sinistra (%.2f)" % float(st.d))


func test_sterzando_bene_si_resta_in_linea() -> void:
	var k := 1.0 / 8.0
	var v := 5.4
	var st := _curva(SaltoLinea.nuovo(), k, v, (PI / 3.0) / k / v, true)
	st = _curva(st, 0.0, v, 1.2, true)
	vero(absf(float(st.d)) < 0.3, "in linea (%.2f)" % float(st.d))
	uguali(SaltoLinea.esito(float(st.d)), "dritto", "davanti all'ostacolo")


func test_trascinare_a_destra_gira_a_destra() -> void:
	var st := SaltoLinea.passo(SaltoLinea.nuovo(), 0.0, 5.0, SaltoLinea.sterzo_da_trascinamento(60.0), DT)
	vero(float(st.e) > 0.0, "direzione a destra")
	st = _curva(st, 0.0, 5.0, 0.5, false)
	vero(float(st.d) > 0.0, "si sposta a destra")


func test_fuori_linea_si_fa_piu_strada() -> void:
	var dritto := SaltoLinea.passo(SaltoLinea.nuovo(), 0.0, 5.0, 0.0, 1.0)
	var storto := SaltoLinea.passo({"d": 0.0, "e": 0.5}, 0.0, 5.0, 0.0, 1.0)
	vero(float(storto.ds) < float(dritto.ds), "meno metri lungo la linea: più tempo")


func test_esito_davanti_all_ostacolo() -> void:
	uguali(SaltoLinea.esito(0.2), "dritto", "dritto")
	uguali(SaltoLinea.esito(-1.0), "largo", "largo")
	uguali(SaltoLinea.esito(2.0), "fuori", "fuori = scarto")
	uguali(SaltoLinea.esito(-2.0), "fuori", "anche a sinistra")


func test_raddrizza() -> void:
	var st := {"d": 1.0, "e": 0.3}
	for i in 120:
		st = SaltoLinea.raddrizza(st, DT, 0.3)
	vero(absf(float(st.d)) < 0.01 and absf(float(st.e)) < 0.01, "di nuovo in linea")
