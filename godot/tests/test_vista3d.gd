extends Caso
## Fondamenta 3D: dati del fantino, mesh smussata del cavallo, mantello nello shader, visuale in prima persona.

const C3 := preload("res://scripts/vista3d/cavallo_3d.gd")
const VF := preload("res://scripts/vista3d/visuale_fantino.gd")


func _nuovo_cavallo3d() -> Node3D:
	var c3: Node3D = C3.new()
	Engine.get_main_loop().root.add_child(c3)
	return c3


func test_fantino_predefinito_e_valido() -> void:
	var f := Fantino.predefinito()
	uguali(Fantino.valido(f), f, "il predefinito è già valido")
	vero(gioco().s.fantino is Dictionary and gioco().s.has("fantino_creato"), "la partita nuova ha il fantino")


func test_fantino_dal_json_diventa_sicuro() -> void:
	# dopo JSON i numeri sono float; valori fuori tavolozza o sbagliati tornano dentro
	var dal_json: Variant = JSON.parse_string(JSON.stringify({"nome": "  Giulia Rossi con un nome lunghissimo  ",
		"corpo": "drago", "pelle": 99.0, "giacca": 2.0, "capelli": -3}))
	var f := Fantino.valido(dal_json)
	uguali(f.corpo, "donna", "corpo sconosciuto")
	uguali(f.pelle, Fantino.PELLE.size() - 1, "pelle oltre la tavolozza")
	uguali(typeof(f.giacca), TYPE_INT, "indice intero")
	uguali(f.giacca, 2, "giacca")
	uguali(f.capelli, 0, "capelli negativi")
	vero(f.nome.length() <= Fantino.NOME_MAX and not f.nome.begins_with(" "), "nome accorciato e pulito")
	vero(Fantino.valido(null).has("guanti"), "null = predefinito")


func test_colore_del_fantino() -> void:
	var f := Fantino.predefinito()
	f.giacca = 2
	uguali(Fantino.colore(f, "giacca"), Fantino.TESSUTI[2].colore, "colore giacca")
	uguali(Fantino.nome_colore(f, "giacca"), "Bordeaux", "nome colore")
	uguali(Fantino.colore(f, "pelle"), Fantino.PELLE[f.pelle], "pelle da tavolozza di Color")


func test_mesh_smussata_tiene_ossa_e_posizione_a_riposo() -> void:
	var c3 := _nuovo_cavallo3d()
	var mi: MeshInstance3D = c3.find_children("*", "MeshInstance3D", true, false)[0]
	var m: ArrayMesh = mi.mesh
	uguali(m.get_surface_count(), MeshCavallo.parti().size(), "una parte per superficie")
	var a := m.surface_get_arrays(0)
	vero(a[Mesh.ARRAY_BONES] != null and a[Mesh.ARRAY_WEIGHTS] != null, "ossa e pesi rimasti (animazioni)")
	vero(a[Mesh.ARRAY_CUSTOM0] != null, "posizione a riposo per lo shader")
	c3.free()


func test_cavallo3d_altezza_e_materiali() -> void:
	var c3 := _nuovo_cavallo3d()
	c3.imposta(gioco().cavalli()[0])
	var mi: MeshInstance3D = c3.find_children("*", "MeshInstance3D", true, false)[0]
	var bb: AABB = mi.global_transform * mi.mesh.get_aabb()
	vero(absf(bb.size.y - C3.ALTEZZA_ORECCHIE) < 0.05, "alto %.2f m" % bb.size.y)
	var corpo: ShaderMaterial = mi.get_surface_override_material(MeshCavallo.parti().find("corpo"))
	vero(corpo != null, "corpo con lo shader del mantello")
	var mant: Dictionary = c3.mantello
	uguali(corpo.get_shader_parameter("corpo"), mant.corpo, "colore del corpo dalla genetica")
	uguali(corpo.get_shader_parameter("punti_neri"), bool(mant.punti_neri), "punti neri")
	c3.sporco = 2.0
	uguali(corpo.get_shader_parameter("sporco"), 1.0, "sporco limitato a 1")
	c3.free()


func test_segni_bianchi_arrivano_allo_shader() -> void:
	var c: Dictionary = gioco().cavalli()[0].duplicate(true)
	c.segni = {"testa": "lista larga", "calze": [2.0, 0.0, 1.0, 0.0]}  # float come dopo il JSON
	var c3 := _nuovo_cavallo3d()
	c3.imposta(c)
	var mi: MeshInstance3D = c3.find_children("*", "MeshInstance3D", true, false)[0]
	var mat: ShaderMaterial = mi.get_surface_override_material(0)
	uguali(mat.get_shader_parameter("testa"), 3, "lista larga")
	uguali(mat.get_shader_parameter("calze"), Vector4(2, 0, 1, 0), "calze per gamba")
	c3.free()


func test_andature_e_velocita() -> void:
	var c3 := _nuovo_cavallo3d()
	for a in C3.ANDATURE:
		c3.andatura(a)
		uguali(c3.andatura_attuale, a, "andatura " + a)
	c3.andatura("galoppo")
	vero(c3.velocita_suolo() > 5.0, "il galoppo va veloce")
	c3.free()


func test_visuale_fantino_si_crea_con_camera_e_sella() -> void:
	var v: Node3D = VF.new()
	Engine.get_main_loop().root.add_child(v)
	v.imposta(gioco().cavalli()[0], gioco().s.fantino)
	vero(v.camera is Camera3D and v.camera.current, "camera attiva")
	vero(v.cavallo3d.find_children("Sella", "", true, false).size() == 1, "sellato")
	v.andatura("trotto")
	uguali(v.cavallo3d.andatura_attuale, "trotto", "andatura passata al cavallo")
	v.free()
