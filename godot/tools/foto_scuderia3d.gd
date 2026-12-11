extends SceneTree
## Foto di prova delle rifiniture del cavallo 3D (criniera a ciocche, sella, briglia) attaccate a un Cavallo3D vero,
## prima che Cavallo3D le usi da sé. Non va nel gioco (tools/ è escluso dall'export).
## godot --path godot -s res://tools/foto_scuderia3d.gd -- --modo=lato|mantelli|prima_persona|testa|dietro
##       [--andatura=fermo] [--dopo=1.2] [--out=C:/percorso/foto.png] [--nuda] [--mantello=palomino_tobiano]

const MANTELLI := [
	["baio", {"E": ["E", "e"], "A": ["A", "a"]}],
	["palomino_tobiano", {"E": ["e", "e"], "Cr": ["Cr", "n"], "TO": ["TO", "n"]}],
	["sauro_lavato", {"E": ["e", "e"], "F": ["f", "f"]}],
	["morello_argento", {"E": ["E", "e"], "A": ["a", "a"], "Z": ["Z", "n"]}],
	["grigio", {"E": ["E", "e"], "A": ["A", "a"], "G": ["G", "g"]}],
	["morello", {"E": ["E", "E"], "A": ["a", "a"]}],
]

var _gioco: Node


func _init() -> void:
	create_timer(60.0).timeout.connect(quit)
	_avvia.call_deferred()


func _argomento(nome: String, predefinito: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % nome):
			return a.split("=", true, 1)[1]
		if a == "--" + nome:
			return "1"
	return predefinito


func _cavallo(nome_mantello: String, id: int) -> Dictionary:
	var geni := Genetica.geni_casuali(_gioco.rng("foto%d" % id), {})
	for k in ["TO", "LP", "G", "D", "Cr", "Z", "PATN"]:
		geni[k] = [Genetica.LOCI[k][1], Genetica.LOCI[k][1]]
	geni["F"] = ["F", "F"]
	for m in MANTELLI:
		if m[0] == nome_mantello:
			for k in m[1]:
				geni[k] = m[1][k]
	return {"id": id, "nascita": _gioco.oggi() - 6 * Cavallo.GIORNI_PER_ANNO, "geni": geni,
		"segni": {"testa": "stella", "calze": [1, 0, 0, 0]}}


func _rifinisci(c3: Node3D) -> void:
	## Le righe che Cavallo3D avrà: criniera sempre, sella e briglia a richiesta.
	c3.add_child(load("res://scripts/vista3d/criniera_3d.gd").new())
	if _argomento("nuda", "") == "":
		var f: Dictionary = _gioco.s.fantino
		var sella = load("res://scripts/vista3d/sella_3d.gd").crea(c3, Fantino.colore(f, "sottosella"))
		c3.attacco("Torso2").add_child(sella)
		c3.attacco("Head").add_child(load("res://scripts/vista3d/briglia_3d.gd").crea(c3))


func _avvia() -> void:
	_gioco = root.get_node("/root/Gioco")
	_gioco.salvataggio_attivo = false
	_gioco.nuova_partita(7)
	var out := _argomento("out", "user://foto_scuderia3d.png")
	var modo := _argomento("modo", "lato")
	var mondo := Node3D.new()
	root.add_child(mondo)
	_luci(mondo)
	var cam := Camera3D.new()
	mondo.add_child(cam)
	cam.current = true
	if modo == "mantelli":
		root.size = Vector2i(1500, 900)
		for i in MANTELLI.size():
			var c3 = _nuovo(mondo, _cavallo(MANTELLI[i][0], i + 1))
			c3.position = Vector3((i % 3 - 1) * 3.4, 0, (i / 3) * 4.2 - 2.0)
			c3.rotation.y = deg_to_rad(-70)
		cam.position = Vector3(0.0, 5.2, 9.2)
		cam.look_at(Vector3(0, 0.8, 0.2))
		cam.fov = 50
	elif modo == "prima_persona":
		root.size = Vector2i(390, 844)
		cam.queue_free()
		_paletti(mondo)
		var v = load("res://scripts/vista3d/visuale_fantino.gd").new()
		mondo.add_child(v)
		v.imposta(_cavallo(_argomento("mantello", "baio"), 1), _gioco.s.fantino)
		await process_frame
		v.cavallo3d.add_child(load("res://scripts/vista3d/criniera_3d.gd").new())
		var vecchia: Node = v.cavallo3d.attacco("Torso2").get_node_or_null("Sella")
		if vecchia:
			vecchia.free()
		v.cavallo3d.attacco("Torso2").add_child(load("res://scripts/vista3d/sella_3d.gd").crea(v.cavallo3d, Fantino.colore(_gioco.s.fantino, "sottosella")))
		v.cavallo3d.attacco("Head").add_child(load("res://scripts/vista3d/briglia_3d.gd").crea(v.cavallo3d))
		v.andatura(_argomento("andatura", "fermo"))
		if _argomento("avanti", "") != "":
			var tw: Tween = v.create_tween().set_loops()
			tw.tween_property(v, "position:z", -200.0, 200.0 / 7.5).as_relative()
	else:
		root.size = Vector2i(1200, 800)
		var c3 = _nuovo(mondo, _cavallo(_argomento("mantello", "baio"), 1))
		var viste := {"lato": [Vector3(4.6, 2.0, -0.3), Vector3(0, 1.3, -0.1), 45.0],
			"testa": [Vector3(1.3, 2.2, -2.4), Vector3(0, 1.85, -1.35), 40.0],
			"dietro": [Vector3(-2.6, 2.1, 3.4), Vector3(0, 1.2, 0.3), 45.0],
			"destra": [Vector3(-4.6, 2.0, -0.3), Vector3(0, 1.3, -0.1), 45.0],
			"alto": [Vector3(1.2, 3.6, 0.8), Vector3(0, 1.6, -0.6), 50.0]}
		var vv: Array = viste.get(modo, viste.lato)
		cam.position = vv[0]
		cam.look_at(vv[1])
		cam.fov = vv[2]
	await create_timer(float(_argomento("dopo", "1.2"))).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("FOTO ", out)
	quit()


func _nuovo(mondo: Node3D, c: Dictionary) -> Node3D:
	var c3 = load("res://scripts/vista3d/cavallo_3d.gd").new()
	mondo.add_child(c3)
	c3.imposta(c)
	c3.andatura(_argomento("andatura", "fermo"))
	_rifinisci(c3)
	if _argomento("riposo", "") != "":
		c3.find_children("*", "AnimationPlayer", true, false)[0].stop()
		FormaCavallo.scheletro(c3).reset_bone_poses()
	return c3


func _paletti(mondo: Node3D) -> void:
	for i in 40:
		var p := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.12, 1.2, 0.12)
		p.mesh = b
		p.position = Vector3(-3.0 if i % 2 == 0 else 3.0, 0.6, -float(i / 2) * 4.0)
		mondo.add_child(p)


func _luci(mondo: Node3D) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.93, 0.89, 0.80)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.82, 0.84, 0.95)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	mondo.add_child(env)
	var sole := DirectionalLight3D.new()
	sole.light_color = Color(1.0, 0.93, 0.82)
	sole.light_energy = 1.25
	sole.shadow_enabled = true
	sole.rotation_degrees = Vector3(-42, 30, 0)
	mondo.add_child(sole)
	var suolo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	suolo.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.60, 0.68, 0.44)
	suolo.material_override = sm
	mondo.add_child(suolo)
