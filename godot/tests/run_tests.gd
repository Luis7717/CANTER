extends SceneTree
## Esegue tutti i test: Godot --headless --path godot -s res://tests/run_tests.gd [-- --solo=test_genetica]
## Esce con codice 1 se un test fallisce (il workflow dell'IPA si ferma).


func _initialize() -> void:
	# aspetta un fotogramma: così l'autoload Gioco è pronto
	process_frame.connect(_esegui, CONNECT_ONE_SHOT)


func _esegui() -> void:
	var solo := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--solo="):
			solo = a.trim_prefix("--solo=")
	var file := []
	for f in DirAccess.get_files_at("res://tests"):
		if f.begins_with("test_") and f.ends_with(".gd") and (solo == "" or f.begins_with(solo)):
			file.append(f)
	file.sort()
	var fatti := 0
	var falliti := 0
	for f in file:
		var script: Script = load("res://tests/" + f)
		# un file che non compila non deve passare in silenzio come "0 test"
		if script == null or not script.can_instantiate():
			print("  NO   ", f, " :: lo script non si carica o non compila")
			falliti += 1
			continue
		for m in script.get_script_method_list():
			var nome: String = m.name
			if not nome.begins_with("test_"):
				continue
			var caso = script.new()
			caso.prepara()
			caso.call(nome)
			fatti += 1
			if caso.errori.is_empty():
				print("  ok   ", f, " :: ", nome)
			else:
				falliti += 1
				print("  NO   ", f, " :: ", nome)
				for e in caso.errori:
					print("         ", e)
	print("TEST: %d eseguiti, %d falliti" % [fatti, falliti])
	quit(1 if falliti > 0 else 0)
