extends Caso
## Le schermate della scuderia montate davvero (senza fotogrammi): cura 3D (spazzola sulle macchie, coccole sul muso,
## zoccoli, cibo e limiti) e mercato.

const CURA := "res://scripts/scuderia/cura.gd"
const MERCATO := "res://scripts/scuderia/mercato.gd"


func _monta(percorso: String, arg: Dictionary = {}) -> Control:
	var s: Control = load(percorso).new()
	s.arg = arg
	s.size = Vector2(390, 844)
	Engine.get_main_loop().root.add_child(s)
	return s


func _pronta(s: Control) -> void:
	## Senza fotogrammi: camera e attacchi alle ossa al loro posto, come dopo il primo disegno.
	s._camera.subito()
	s._cavallo.aggiorna_ossa()


func _sullo_schermo(s: Control, p: Vector3) -> Vector2:
	## Da un punto 3D alla posizione del dito sulla schermata.
	return s._vista.position + s._camera.unproject_position(p)


func test_spazzola_toglie_tutte_le_macchie() -> void:
	var c: Dictionary = gioco().cavalli()[0]
	c.bisogni.pulizia = 70
	c.bisogni.umore = 50
	var s := _monta(CURA, {"id": int(c.id)})
	_pronta(s)
	uguali(s._cavallo.macchie.size(), 3, "tre macchie di fango sul cavallo")
	s._premi("spazzola")
	vero(s._spazzolando, "modalità spazzola")
	for m in s._cavallo.macchie.duplicate():
		# gira la camera dalla parte della macchia, poi ci passa il dito sopra
		s._camera.mira(m.global_position + m.global_basis.y * 2.0, 3.5, 12.0)
		s._camera.subito()
		vero(s._cavallo.macchia_visibile(m, s._camera), "macchia dalla parte della camera")
		s._strofina(_sullo_schermo(s, m.global_position))
	uguali(s._cavallo.macchie.size(), 0, "nessuna macchia")
	uguali(int(c.bisogni.pulizia), 100, "pulizia piena")
	uguali(int(c.bisogni.umore), 55, "umore +5")
	vero(not s._spazzolando, "spazzola finita")
	vero(s._cavallo.c3.sporco < 0.01, "fango dello shader sparito")
	s.free()


func test_strofinare_lontano_non_toglie_niente() -> void:
	var c: Dictionary = gioco().cavalli()[0]
	c.bisogni.pulizia = 50
	var s := _monta(CURA, {"id": int(c.id)})
	_pronta(s)
	var prima: int = s._cavallo.macchie.size()
	s._premi("spazzola")
	s._strofina(Vector2(5, 5))
	uguali(s._cavallo.macchie.size(), prima, "nessuna macchia tolta in un angolo")
	uguali(int(c.bisogni.pulizia), 50, "pulizia invariata")
	s.free()


func test_coccole_sul_muso() -> void:
	var c: Dictionary = gioco().cavalli()[0]
	var s := _monta(CURA)
	_pronta(s)
	var muso := _sullo_schermo(s, s._cavallo.posizione_zona("muso"))
	var r: Array = s._raggio(muso)
	uguali(s._cavallo.zona(r[0], r[1]), "muso", "il dito sul muso tocca il muso")
	var legame := int(c.legame)
	s._tocca(muso)
	uguali(int(c.legame), legame + 2, "coccole: legame +2")
	s._tocca(muso)
	uguali(int(c.legame), legame + 2, "coccole una volta al giorno")
	s.free()


func test_zoccolo_toccato_alza_la_gamba() -> void:
	var c: Dictionary = gioco().cavalli()[0]
	var s := _monta(CURA)
	_pronta(s)
	s._camera.mira(s._cavallo.to_global(Vector3(-3, 0, -0.5)), 4.0, 10.0)
	s._camera.subito()
	var zoccolo := _sullo_schermo(s, s._cavallo.posizione_zona("zoccolo2"))
	var r: Array = s._raggio(zoccolo)
	vero(String(s._cavallo.zona(r[0], r[1])).begins_with("zoccolo"), "il dito sullo zoccolo tocca uno zoccolo")
	var umore := int(c.bisogni.umore)
	s._tocca(zoccolo)
	uguali(Cure.conta(c, "zoccoli", gioco().oggi()), 1, "zoccoli puliti")
	vero(int(c.bisogni.umore) >= umore, "umore non cala")
	s._premi("zoccoli")
	uguali(Cure.conta(c, "zoccoli", gioco().oggi()), 1, "una volta al giorno")
	s.free()


func test_cibo_consuma_scorte() -> void:
	var c: Dictionary = gioco().cavalli()[0]
	c.bisogni.fame = 30
	var s := _monta(CURA)
	_pronta(s)
	var fieno: int = gioco().scorta("fieno")
	s._premi("fieno")
	uguali(gioco().scorta("fieno"), fieno - 1, "un fieno in meno")
	uguali(int(c.bisogni.fame), 70, "sazietà +40")
	s._premi("zollette")
	vero(String(s._messaggio.text).contains("mercato"), "senza zollette: messaggio")
	s.free()


func test_avena_al_massimo_due_al_giorno() -> void:
	var c: Dictionary = gioco().cavalli()[0]
	c.bisogni.fame = 10
	c.bisogni.energia = 10
	gioco().aggiungi_scorta("avena", 5)
	var s := _monta(CURA)
	_pronta(s)
	var avena: int = gioco().scorta("avena")
	for i in 3:
		s._premi("avena")
	uguali(gioco().scorta("avena"), avena - 2, "solo due avene consumate")
	uguali(Cure.conta(c, "avena", gioco().oggi()), 2, "avena segnata due volte")
	s.free()


func test_acqua_riempie_il_secchio() -> void:
	var c: Dictionary = gioco().cavalli()[0]
	c.bisogni.sete = 20
	var s := _monta(CURA)
	_pronta(s)
	s._premi("acqua")
	uguali(int(c.bisogni.sete), 100, "ha bevuto")
	s.free()


func test_cura_senza_cavalli_non_si_rompe() -> void:
	gioco().s.cavalli = []
	var s := _monta(CURA)
	vero(s.get_child_count() > 0, "schermata costruita anche vuota")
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
