extends SceneTree
## Foto di prova del fantino 3D (non va nel gioco: tools/ è escluso dall'export).
## godot --path godot -s res://tools/foto_fantino.gd -- --modo=galleria|sella|sella_davanti|scheda --out=C:/percorso/foto.png
## --modo=scheda --scheda=N: la schermata di creazione (390×844) aperta sulla scheda N (0 Corpo … 3 Scuderia).

## [corpo, viso, capelli, colore_capelli, pelle, casco visibile, giacca, pantaloni]
const GALLERIA := [
	["donna", 0, 3, 2, 1, true, 0, 4], ["uomo", 1, 0, 0, 3, true, 1, 5], ["donna", 2, 1, 4, 0, false, 2, 4],
	["donna", 0, 2, 5, 2, false, 3, 5], ["uomo", 2, 4, 1, 5, false, 0, 4], ["uomo", 0, 5, 6, 1, false, 7, 6],
]


func _init() -> void:
	create_timer(40.0).timeout.connect(quit)  # non resta mai appeso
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
	var out := _argomento("out", "user://foto_fantino.png")
	var modo := _argomento("modo", "galleria")
	if modo == "scheda":
		root.size = Vector2i(390, 844)
		var sc: Control = load("res://scripts/fantino/crea_fantino.gd").new()
		sc.arg = {"primo": false}
		sc.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(sc)
		sc._mostra_scheda(int(_argomento("scheda", "0")))
		await create_timer(1.5).timeout
		root.get_texture().get_image().save_png(out)
		print("FOTO ", out)
		quit()
		return
	var mondo := Node3D.new()
	root.add_child(mondo)
	_luci(mondo)
	var cam := Camera3D.new()
	mondo.add_child(cam)
	var F3: Script = load("res://scripts/vista3d/fantino_3d.gd")
	if modo == "galleria":
		root.size = Vector2i(1500, 760)
		for i in GALLERIA.size():
			var g: Array = GALLERIA[i]
			var f := {"corpo": g[0], "viso": g[1], "capelli": g[2], "colore_capelli": g[3], "pelle": g[4], "giacca": g[6],
				"pantaloni": g[7], "casco": i % 4, "guanti": 3, "stivali": i % 3}
			var f3: Node3D = F3.new()
			mondo.add_child(f3)
			f3.imposta(f)
			f3.mostra_casco(g[5])
			f3.position = Vector3((i - 2.5) * 0.85, 0, 0)
			f3.rotation.y = deg_to_rad([0, 25, 160, 200, 90, -30][i])
		cam.fov = 34
		cam.position = Vector3(0, 1.0, -6.6)
		cam.look_at(Vector3(0, 0.9, 0))
	else:
		root.size = Vector2i(1200, 900)
		var c3 = load("res://scripts/vista3d/cavallo_3d.gd").new()
		mondo.add_child(c3)
		c3.imposta(gioco.cavalli()[0])
		c3.andatura(_argomento("andatura", "fermo"))
		var f3: Node3D = F3.new()
		f3.imposta(gioco.s.fantino)
		mondo.add_child(f3)
		await f3.monta(c3)
		cam.fov = 40
		if modo == "sella":
			cam.position = Vector3(-5.2, 2.0, -0.6)
		else:
			cam.position = Vector3(-1.6, 2.4, -4.6)
		cam.look_at(Vector3(0, 1.5, -0.2))
	if _argomento("cam", "") != "":  # --cam=x,y,z --guarda=x,y,z --fov=N per i primi piani
		var c := _argomento("cam", "").split_floats(",")
		var g := _argomento("guarda", "0,1.5,0").split_floats(",")
		cam.position = Vector3(c[0], c[1], c[2])
		cam.look_at(Vector3(g[0], g[1], g[2]))
		cam.fov = float(_argomento("fov", "20"))
	await create_timer(float(_argomento("dopo", "1.0"))).timeout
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
	env.environment = e
	mondo.add_child(env)
	var sole := DirectionalLight3D.new()
	sole.light_color = Color(1.0, 0.93, 0.82)
	sole.light_energy = 1.2
	sole.shadow_enabled = true
	sole.rotation_degrees = Vector3(-40, 200, 0)
	mondo.add_child(sole)
	var suolo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	suolo.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.60, 0.68, 0.44)
	suolo.material_override = sm
	mondo.add_child(suolo)
