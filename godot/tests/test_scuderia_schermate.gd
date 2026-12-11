extends Caso
## Le schermate della scuderia montate davvero (senza fotogrammi): spazzola col dito, coccole sul muso, mercato.

const CURA := "res://scripts/scuderia/cura.gd"
const MERCATO := "res://scripts/scuderia/mercato.gd"


func _monta(percorso: String, arg: Dictionary = {}) -> Control:
	var s: Control = load(percorso).new()
	s.arg = arg
	s.size = Vector2(390, 844)
	Engine.get_main_loop().root.add_child(s)
	return s


func _al_palco(s: Control, punto_vista: Vector2) -> Vector2:
	## Da coordinate locali della vista a coordinate del palco (come un dito sullo schermo).
	return s._palco.get_global_transform().affine_inverse() * (s._vista.get_global_transform() * punto_vista)


func test_spazzola_toglie_tutte_le_macchie() -> void:
	var c: Dictionary = gioco().cavalli()[0]
	c.bisogni.pulizia = 70
	c.bisogni.umore = 50
	var s := _monta(CURA, {"id": int(c.id)})
	uguali(s._sporco.macchie.size(), 3, "tre macchie disegnate")
	s._premi("spazzola")
	vero(s._spazzolando, "modalità spazzola")
	for m in s._sporco.macchie.duplicate():
		vero(s._vista.contiene(m), "macchia sul cavallo")
		s._strofina(_al_palco(s, m))
	uguali(s._sporco.macchie.size(), 0, "nessuna macchia")
	uguali(int(c.bisogni.pulizia), 100, "pulizia piena")
	uguali(int(c.bisogni.umore), 55, "umore +5")
	vero(not s._spazzolando, "spazzola finita")
	s.free()


func test_coccole_sul_muso() -> void:
	var c: Dictionary = gioco().cavalli()[0]
	var s := _monta(CURA)
	var r: Rect2 = s._vista.rettangolo()
	var muso := Vector2.ZERO
	for y in range(int(r.position.y), int(r.position.y + r.size.y * 0.5), 4):
		for x in range(int(r.end.x) - 1, int(r.position.x), -4):
			if s._sul_muso(Vector2(x, y)):
				muso = Vector2(x, y)
				break
		if muso != Vector2.ZERO:
			break
	vero(muso != Vector2.ZERO, "il muso si trova")
	var legame := int(c.legame)
	s._tocca_cavallo(_al_palco(s, muso))
	uguali(int(c.legame), legame + 2, "coccole: legame +2")
	s._tocca_cavallo(_al_palco(s, muso))
	uguali(int(c.legame), legame + 2, "coccole una volta al giorno")
	s.free()


func test_cibo_consuma_scorte() -> void:
	var c: Dictionary = gioco().cavalli()[0]
	c.bisogni.fame = 30
	var s := _monta(CURA)
	var fieno: int = gioco().scorta("fieno")
	s._premi("fieno")
	uguali(gioco().scorta("fieno"), fieno - 1, "un fieno in meno")
	uguali(int(c.bisogni.fame), 70, "sazietà +40")
	s._premi("zollette")
	vero(String(s._messaggio.text).contains("mercato"), "senza zollette: messaggio")
	s.free()


func test_mercato_compra_e_vende() -> void:
	var g := gioco()
	g.guadagna(100000)
	var s := _monta(MERCATO)
	s._compra(0)
	uguali(g.cavalli().size(), 2, "cavallo comprato")
	vero(MercatoLogica.comprata(g.s.mercato, 0), "offerta segnata")
	s._compra(0)
	uguali(g.cavalli().size(), 2, "non si compra due volte")
	var nuovo_id := int(g.cavalli()[1].id)
	var soldi: int = g.soldi()
	s._vendi(nuovo_id)
	uguali(g.cavalli().size(), 2, "primo tocco: solo conferma")
	s._vendi(nuovo_id)
	uguali(g.cavalli().size(), 1, "secondo tocco: venduto")
	vero(g.soldi() > soldi, "incasso")
	s._vendi(int(g.cavalli()[0].id))
	s._vendi(int(g.cavalli()[0].id))
	uguali(g.cavalli().size(), 1, "l'ultimo non si vende")
	s.free()
