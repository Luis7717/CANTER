extends SceneTree
## Foto di prova del cavallo 3D (non va nel gioco: tools/ è escluso dall'export).
## godot --path godot -s res://tools/foto_3d.gd -- --out=C:/percorso/foto.png [--andatura=passo]

const MANTELLI := [
	["Baio, stella, 2 balzane", {"E": ["E", "e"], "A": ["A", "a"]}, {"testa": "stella", "calze": [1, 1, 0, 0]}],
	["Palomino tobiano", {"E": ["e", "e"], "Cr": ["Cr", "n"], "TO": ["TO", "n"]}, {"testa": "lista", "calze": [0, 0, 0, 0]}],
	["Leopardato", {"E": ["E", "e"], "A": ["A", "a"], "LP": ["LP", "n"], "PATN": ["P", "n"]}, {"testa": "", "calze": [0, 0, 0, 0]}],
	["Grigio pomellato", {"E": ["E", "e"], "A": ["a", "a"], "G": ["G", "g"]}, {"testa": "", "calze": [0, 0, 0, 0]}],
	["Falbo (riga mulina)", {"E": ["E", "e"], "A": ["A", "A"], "D": ["D", "n"]}, {"testa": "", "calze": [0, 0, 0, 0]}],
	["Sauro, muso bianco, calze, fango", {"E": ["e", "e"]}, {"testa": "muso bianco", "calze": [2, 2, 1, 2]}],
]


func _init() -> void:
	create_timer(40.0).timeout.connect(quit)  # non resta mai appeso se qualcosa va storto
	_avvia.call_deferred()


func _argomento(nome: String, predefinito: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % nome):
			return a.split("=", true, 1)[1]
	return predefinito


func _avvia() -> void:
	var gioco: Node = root.get_node("/root/Gioco")
	gioco.salvataggio_attivo = false
	gioco.nuova_partita(7)
	var out := _argomento("out", "user://foto_3d.png")
	var modo := _argomento("modo", "mantelli")
	var mondo := Node3D.new()
	root.add_child(mondo)
	_luci(mondo)
	if modo != "mantelli":
		await _foto_singola(mondo, modo, out, gioco)
		return
	root.size = Vector2i(1500, 900)
	var cam := Camera3D.new()
	mondo.add_child(cam)
	for i in MANTELLI.size():
		var m: Array = MANTELLI[i]
		var geni := Genetica.geni_casuali(gioco.rng("foto%d" % i), {})
		for k in ["TO", "LP", "G", "D", "Cr", "Z", "PATN"]:
			geni[k] = [Genetica.LOCI[k][1], Genetica.LOCI[k][1]]
		geni["F"] = ["F", "F"]
		for k in m[1]:
			geni[k] = m[1][k]
		var c := {"id": i + 1, "nascita": gioco.oggi() - 5 * Cavallo.GIORNI_PER_ANNO, "geni": geni, "segni": m[2]}
		var c3 = load("res://scripts/vista3d/cavallo_3d.gd").new()  # caricato qui: in -s gli autoload arrivano dopo la compilazione
		mondo.add_child(c3)
		c3.imposta(c)
		if i == 5:
			c3.sporco = 0.8
		c3.position = Vector3((i % 3 - 1) * 3.4, 0, (i / 3) * 4.2 - 2.0)
		c3.rotation.y = deg_to_rad(-70)
		c3.andatura(_argomento("andatura", "fermo"))
		print(i, " ", c3.mantello.get("nome", "?"))
	cam.position = Vector3(0.0, 5.2, 9.2)
	cam.look_at(Vector3(0, 0.8, 0.2))
	cam.fov = 50
	for i in 30:
		await process_frame
	root.get_texture().get_image().save_png(out)
	print("FOTO ", out)
	quit()


func _foto_singola(mondo: Node3D, modo: String, out: String, gioco: Node) -> void:
	# "prima_persona": dagli occhi del fantino (verticale come l'iPhone); "sella": il cavallo sellato di lato
	var c: Dictionary = gioco.cavalli()[0]
	var dopo := float(_argomento("dopo", "1.2"))
	for i in 40:  # paletti per vedere la profondità
		var p := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.12, 1.2, 0.12)
		p.mesh = b
		p.position = Vector3(-3.0 if i % 2 == 0 else 3.0, 0.6, -float(i / 2) * 4.0)
		mondo.add_child(p)
	if modo == "prima_persona":
		root.size = Vector2i(390, 844)
		var v = load("res://scripts/vista3d/visuale_fantino.gd").new()
		mondo.add_child(v)
		v.imposta(c, gioco.s.fantino)
		v.andatura(_argomento("andatura", "fermo"))
	else:
		root.size = Vector2i(1200, 800)
		var c3 = load("res://scripts/vista3d/cavallo_3d.gd").new()
		mondo.add_child(c3)
		c3.imposta(c)
		c3.andatura(_argomento("andatura", "fermo"))
		await process_frame
		c3.sella(true, Fantino.colore(gioco.s.fantino, "sottosella"))
		var cam := Camera3D.new()
		mondo.add_child(cam)
		cam.position = Vector3(4.6, 2.2, -0.4)
		cam.look_at(Vector3(0, 1.3, -0.1))
		cam.fov = 45
	await create_timer(dopo).timeout
	root.get_texture().get_image().save_png(out)
	print("FOTO ", out)
	quit()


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
	pm.size = Vector2(60, 60)
	suolo.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.60, 0.68, 0.44)
	suolo.material_override = sm
	mondo.add_child(suolo)
