extends SceneTree
## Foto del foglio di prova dei mantelli o delle andature (scripts/vista/galleria.gd). Serve una finestra vera:
##   Godot --path godot --resolution 1500x1500 -s res://tools/foto_mantelli.gd -- --foglio=mantelli --foto=C:/.../m.png
## --foglio = mantelli | andature


func _initialize() -> void:
	process_frame.connect(_via, CONNECT_ONE_SHOT)


func _via() -> void:
	var a := {}
	for x in OS.get_cmdline_user_args():
		var p := x.trim_prefix("--").split("=", true, 1)
		a[p[0]] = p[1] if p.size() > 1 else "1"
	var g: Control = load("res://scripts/vista/galleria.gd").new()
	g.arg = {"foglio": String(a.get("foglio", "mantelli"))}
	g.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(g)
	await create_timer(float(a.get("dopo", 0.8))).timeout
	await RenderingServer.frame_post_draw
	var percorso := String(a.get("foto", "user://galleria.png"))
	var err := root.get_texture().get_image().save_png(percorso)
	print("FOTO ", percorso, " ", "ok" if err == OK else "errore %d" % err)
	quit()
