extends Caso
## Test del modulo Art: geometria e animazione di CavalloVista (senza schermo), Stile, hub.

const Galleria := preload("res://scripts/vista/galleria.gd")


func _vista(c: Dictionary, giorno: int = 1) -> CavalloVista:
	var v := CavalloVista.new()
	v.imposta(c, giorno)
	return v


func _adulto() -> Dictionary:
	return Galleria.cavallo_prova("baio", {}, {"testa": "lista", "calze": [1, 0, 2, 0]})


func _finito(p: Vector2) -> bool:
	return is_finite(p.x) and is_finite(p.y)


func test_contiene_centro_e_lontano() -> void:
	var v := _vista(_adulto())
	vero(v.contiene(Vector2(-5, -120)), "centro del corpo")
	vero(v.contiene(v._th * Vector2(15, 25)), "guancia")
	vero(v.contiene(v._cresta[6].lerp(v._sotto[6], 0.5)), "collo")
	vero(not v.contiene(Vector2(0, -300)), "sopra il cavallo")
	vero(not v.contiene(Vector2(200, -60)), "davanti, lontano")
	vero(not v.contiene(Vector2(-5, -40)), "sotto la pancia, tra le gambe")
	v.free()


func test_contiene_specchiato() -> void:
	var v := _vista(_adulto())
	var guancia: Vector2 = v._th * Vector2(15, 25)
	v.guarda_sinistra = true
	vero(v.contiene(Vector2(5, -120)), "centro del corpo specchiato")
	vero(v.contiene(Vector2(-guancia.x, guancia.y)), "guancia specchiata")
	vero(not v.contiene(guancia), "la guancia non è più a destra")
	v.free()


func test_rettangolo_contiene_la_sagoma() -> void:
	var v := _vista(_adulto())
	uguali(v.rettangolo(), Rect2(-130, -230, 260, 230), "rettangolo")
	var r := v.rettangolo().grow(12.0)
	for p in v._corpo:
		vero(r.has_point(v._tr * p), "corpo dentro il rettangolo %s" % str(v._tr * p))
	for p in v._testa:
		vero(r.has_point(v._th * p), "testa dentro il rettangolo %s" % str(v._th * p))
	vero(_a_terra(v) >= 3, "a riposo gli zoccoli toccano terra (uno può riposare in punta)")
	v.free()


func test_ogni_mantello_ha_geometria_valida() -> void:
	var casi := []
	for col in Genetica.COLORI:
		casi.append(Galleria.cavallo_prova(col))
	casi.append(Galleria.cavallo_prova("baio", {"TO": ["TO", "n"]}))
	casi.append(Galleria.cavallo_prova("baio", {"LP": ["LP", "n"], "PATN": ["P", "n"]}))
	casi.append(Galleria.cavallo_prova("morello", {"LP": ["LP", "n"]}))
	casi.append(Galleria.cavallo_prova("sauro", {"LP": ["LP", "LP"], "PATN": ["P", "n"]}))
	casi.append(Galleria.cavallo_prova("morello", {"G": ["G", "g"]}, {"eta": 4.0}))
	casi.append(Galleria.cavallo_prova("baio", {}, {"eta": 0.3, "testa": "muso bianco"}))
	casi.append(Galleria.cavallo_prova("sauro", {}, {"sesso": "S", "testa": "lista larga", "calze": [2, 2, 2, 2]}))
	for c in casi:
		var v := _vista(c)
		vero(not Geometry2D.triangulate_polygon(v._corpo).is_empty(), "corpo triangolabile: %s" % c.nome)
		vero(not Geometry2D.triangulate_polygon(v._testa).is_empty(), "testa triangolabile: %s" % c.nome)
		uguali(v._c.gambe.size(), 4, "colori delle 4 gambe: %s" % c.nome)
		for mc in v._c.macchie:
			vero(not Geometry2D.triangulate_polygon(mc.poly).is_empty(), "macchia triangolabile: %s" % c.nome)
		for g in v._gambe:
			vero(_finito(g.m) and _finito(g.f) and _finito(g.h), "gambe finite: %s" % c.nome)
		v.free()


func test_motivi_preparati() -> void:
	var tob := _vista(Galleria.cavallo_prova("baio", {"TO": ["TO", "n"]}))
	vero(not tob._c.macchie.is_empty(), "tobiano: macchie bianche sul corpo")
	for i in 4:
		uguali(int(tob._c.gambe[i].calza), 2, "tobiano: gamba %d bianca" % i)
	var leo := _vista(Galleria.cavallo_prova("baio", {"LP": ["LP", "n"], "PATN": ["P", "n"]}))
	vero(leo._c.puntini.size() > 30, "leopardato: tante macchie")
	uguali(leo._c.base, Manto().BIANCO, "leopardato: fondo bianco")
	var segni := _vista(Galleria.cavallo_prova("baio", {}, {"testa": "stella"}))
	vero(not segni._c.testa_segni.is_empty(), "stella disegnata")
	for v in [tob, leo, segni]:
		v.free()


static func Manto() -> GDScript:
	return load("res://scripts/vista/mantello_disegno.gd")


func test_appoggi_di_passo_e_trotto() -> void:
	## Passo: sempre almeno due piedi a terra. Trotto: a metà appoggio la diagonale è a terra.
	var v := _vista(_adulto())
	for k in 20:
		v.mostra_fase("passo", k / 20.0)
		vero(_a_terra(v) >= 2, "passo fase %.2f: %d piedi a terra" % [k / 20.0, _a_terra(v)])
	for f in [0.05, 0.15, 0.25, 0.35, 0.55, 0.65, 0.75, 0.85]:
		v.mostra_fase("trotto", f)
		vero(_a_terra(v) >= 2, "trotto fase %.2f: %d piedi a terra" % [f, _a_terra(v)])
	v.free()


func _a_terra(v: CavalloVista) -> int:
	var n := 0
	for g in v._gambe:
		if absf((g.h as Vector2).y) < 1.5:
			n += 1
	return n


func test_galoppo_ha_sospensione() -> void:
	var v := _vista(_adulto())
	var sospeso := false
	for k in 40:
		v.mostra_fase("galoppo", k / 40.0)
		var a_terra := 0
		for g in v._gambe:
			if (g.h as Vector2).y > -2.5:
				a_terra += 1
		if a_terra == 0:
			sospeso = true
	vero(sospeso, "nel galoppo c'è un momento con i quattro piedi in aria")
	v.free()


func test_velocita_suolo() -> void:
	var v := _vista(_adulto())
	uguali(v.velocita_suolo(), 0.0, "fermo")
	var prima := 0.0
	for a in ["passo", "trotto", "galoppo"]:
		v.imposta_andatura(a)
		vero(v.velocita_suolo() > prima, "%s più veloce dell'andatura prima" % a)
		prima = v.velocita_suolo()
	v.free()


func test_salto_finisce_e_avvisa() -> void:
	var v := _vista(_adulto())
	var avvisi := []
	v.salto_finito.connect(func(): avvisi.append(1))
	v.salta(0.5)
	vero(v.in_salto(), "in salto")
	for i in 8:
		v._process(0.1)
	vero(not v.in_salto(), "salto finito")
	uguali(avvisi.size(), 1, "segnale salto_finito una volta")
	v.free()


func test_sporco_e_spazzola() -> void:
	var v := _vista(_adulto())
	v.sporco = 1.0
	vero(v._fango.size() > 15, "fango disegnato")
	uguali(v.sporco_rimasto(), 1.0, "tutto sporco")
	var tolte := 0
	for i in 60:
		if v._fango.is_empty():
			break
		tolte += v.pulisci(v._pos_fango(v._fango[0]), 6.0)
	uguali(v.sporco_rimasto(), 0.0, "spazzolato tutto")
	vero(tolte > 15, "pulisci conta le macchie tolte")
	v.sporco = 0.0
	uguali(v._fango.size(), 0, "pulito")
	v.free()


func test_puledro_proporzioni() -> void:
	var adulto := _vista(_adulto())
	var puledro := _vista(Galleria.cavallo_prova("baio", {}, {"eta": 0.4}))
	var largo_a := _larghezza(adulto._corpo)
	var largo_p := _larghezza(puledro._corpo)
	vero(largo_p < largo_a * 0.8, "corpo del puledro più corto")
	var gamba_a := float(adulto._k.kg) / float(adulto._k.kx)
	var gamba_p := float(puledro._k.kg) / float(puledro._k.kx)
	vero(gamba_p > gamba_a * 1.15, "gambe lunghe in proporzione")
	vero(bool(puledro._k.puledro), "criniera a spazzola")
	adulto.free()
	puledro.free()


func _larghezza(poly: PackedVector2Array) -> float:
	var a := INF
	var b := -INF
	for p in poly:
		a = minf(a, p.x)
		b = maxf(b, p.x)
	return b - a


func test_reazioni_e_testa_bassa() -> void:
	var v := _vista(_adulto())
	var nuca_prima: Vector2 = v._th.origin
	v.reazione("sconosciuta")
	v.reazione("felice")
	for i in 4:
		v._process(0.1)
	vero(v._th.origin.y < nuca_prima.y, "felice: testa più alta")
	v.testa_bassa = 1.0
	for i in 40:
		v._process(0.1)
	vero(v._th.origin.y > -100.0, "bruca: la nuca scende")
	v.free()


func test_stile_misure_tattili() -> void:
	var t := Stile.tasto("Prova")
	vero(t.custom_minimum_size.y >= 52, "tasto alto almeno 52")
	var i := Stile.tasto_indietro()
	vero(i.custom_minimum_size.x >= 44 and i.custom_minimum_size.y >= 44, "tasto indietro 44×44")
	uguali(i.text, "‹", "simbolo")
	var h := Stile.intestazione("Titolo")
	uguali(h.get_child_count(), 3, "intestazione: indietro, titolo, spazio")
	for n in [t, i, h]:
		n.free()


func test_hub_migliaia() -> void:
	var hub: GDScript = load("res://scripts/ui/hub.gd")
	uguali(hub._migliaia(0), "0", "zero")
	uguali(hub._migliaia(1500), "1.500", "mille")
	uguali(hub._migliaia(1234567), "1.234.567", "milioni")
	uguali(hub._migliaia(-2500), "-2.500", "negativo")
