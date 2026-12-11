extends Caso
## Rifiniture del cavallo 3D (criniera a ciocche, sella, briglia/capezza) e pezzi della cura 3D (macchie, gamba,
## camera). Montati davvero, senza fotogrammi.

const C3 := preload("res://scripts/vista3d/cavallo_3d.gd")


func _cavallo3d(c: Dictionary = {}) -> Node3D:
	var c3: Node3D = C3.new()
	Engine.get_main_loop().root.add_child(c3)
	c3.imposta(c if not c.is_empty() else gioco().cavalli()[0])
	return c3


func _materiale_ciocche(c3: Node3D) -> ShaderMaterial:
	var mi: MeshInstance3D = c3.find_children("Ciocche", "MeshInstance3D", true, false)[0]
	return mi.material_override


func test_criniera_a_ciocche_sopra_il_blocco_dei_crini() -> void:
	var c3 := _cavallo3d()
	# la criniera la mette già Cavallo3D in _ready; un frame per prendere i colori del mantello
	(c3.get_children().filter(func(n): return n is Criniera3D)[0] as Node)._process(0.016)
	var trovate := c3.find_children("Ciocche", "MeshInstance3D", true, false)
	uguali(trovate.size(), 1, "una mesh di ciocche")
	var ciocche: MeshInstance3D = trovate[0]
	vero(ciocche.skin != null and ciocche.get_parent() is Skeleton3D, "ciocche sulle ossa del cavallo")
	vero(ciocche.mesh.get_faces().size() / 3 < 12000, "ciocche leggere (%d triangoli)" % (ciocche.mesh.get_faces().size() / 3))
	var corpo := FormaCavallo.mesh(c3)
	var vecchio := corpo.get_surface_override_material(MeshCavallo.parti().find("crini"))
	vero(not (vecchio is ShaderMaterial), "il blocco dei crini resta sotto le ciocche (da sopra non si vede attraverso)")
	uguali(_materiale_ciocche(c3).get_shader_parameter("colore"), c3.mantello.crini, "colore dei crini dal mantello")
	c3.free()


func test_criniera_bianca_nel_tobiano_e_nuovo_colore() -> void:
	var c: Dictionary = gioco().cavalli()[0].duplicate(true)
	c.geni["TO"] = ["TO", "n"]
	var c3 := _cavallo3d(c)
	# la criniera la mette già Cavallo3D in _ready; un frame per prendere i colori del mantello
	(c3.get_children().filter(func(n): return n is Criniera3D)[0] as Node)._process(0.016)
	vero(float(_materiale_ciocche(c3).get_shader_parameter("bianco")) > 0.0, "tobiano: ciocche bianche")
	var altro: Dictionary = gioco().cavalli()[0].duplicate(true)
	altro.geni["TO"] = ["n", "n"]
	altro.geni["E"] = ["e", "e"]
	altro.geni["F"] = ["f", "f"]
	c3.imposta(altro)
	(c3.get_children().filter(func(n): return n is Criniera3D)[0] as Node)._process(0.016)
	uguali(_materiale_ciocche(c3).get_shader_parameter("colore"), c3.mantello.crini, "cambia mantello: cambia colore")
	uguali(float(_materiale_ciocche(c3).get_shader_parameter("bianco")), 0.0, "senza tobiano niente bianco")
	c3.free()


func test_sella_con_staffe_e_sottosella_colorato() -> void:
	var c3 := _cavallo3d()
	var colore := Fantino.TESSUTI[2].colore
	var s := Sella3D.crea(c3, colore)
	c3.attacco("Torso2").add_child(s)
	uguali(s.name, "Sella", "si chiama Sella (come quella di Cavallo3D)")
	for pezzo in ["Sottosella", "Seggio", "Quartieri", "Cinghie", "Staffe", "Bordino"]:
		vero(s.has_node(pezzo), "pezzo " + pezzo)
	uguali((s.get_node("Sottosella") as MeshInstance3D).material_override.albedo_color, colore, "sottosella della scuderia")
	c3.free()


func test_briglia_e_capezza() -> void:
	var c3 := _cavallo3d()
	var b := Briglia3D.crea(c3)
	var k := Briglia3D.crea(c3, true, Color.RED)
	c3.attacco("Head").add_child(b)
	vero(b.has_node("Morso") and b.has_node("Cinghie"), "briglia con il morso")
	vero(not k.has_node("Morso"), "la capezza non ha il morso")
	uguali((k.get_node("Cinghie") as MeshInstance3D).material_override.albedo_color, Color.RED, "capezza colorata")
	k.free()
	c3.free()


func test_gambe_della_zampa_alzata() -> void:
	var z := ZampaAlzata.new()
	uguali(z.ossa_della_gamba(2)[0][0], "FrontUpperLeg.L", "anteriore sinistra")
	uguali(z.ossa_della_gamba(1)[1][0], "BackLowerLeg.R", "posteriore destra")
	z.free()


func test_camera_orbita_resta_nei_limiti() -> void:
	var cam := CameraOrbita.new()
	Engine.get_main_loop().root.add_child(cam)
	cam.avvicina(100.0)
	uguali(cam.distanza, CameraOrbita.DISTANZA_MIN, "non entra nel cavallo")
	cam.avvicina(0.001)
	uguali(cam.distanza, CameraOrbita.DISTANZA_MAX, "non esce troppo")
	cam.ruota(Vector2(0, 100000))
	vero(cam.altezza <= deg_to_rad(CameraOrbita.ALTEZZA_MAX) + 0.001, "non va sopra la testa")
	cam.free()


func test_macchie_di_fango_lontane_e_sul_corpo() -> void:
	var cc := CavalloCura3D.new()
	Engine.get_main_loop().root.add_child(cc)
	cc.imposta(gioco().cavalli()[0], 0, Color.BLUE)
	cc.prepara_macchie(Cure.MACCHIE_MAX, 7)
	uguali(cc.macchie.size(), Cure.MACCHIE_MAX, "tutte le macchie trovano posto")
	cc.aggiorna_ossa()
	for i in cc.macchie.size():
		vero(cc.macchie[i].global_position.y < 1.4, "macchia in basso (gambe, pancia)")
	cc.prepara_macchie(2, 7)
	uguali(cc.macchie.size(), 2, "si possono rifare")
	cc.free()
