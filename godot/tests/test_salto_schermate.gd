extends Caso
## Le schermate del salto si costruiscono anche nei casi limite (cavallo stanco, nessun cavallo).


func _apri(percorso: String, arg: Dictionary = {}) -> Control:
	var s: Control = load(percorso).new()
	s.arg = arg
	s.size = Vector2(390, 844)
	Engine.get_main_loop().root.add_child(s)
	return s


func _testi(n: Node) -> String:
	var out := ""
	if n is Label:
		out += (n as Label).text + "\n"
	elif n is Button:
		out += (n as Button).text + "\n"
	for f in n.get_children():
		out += _testi(f)
	return out


func test_menu_con_cavallo_stanco_spiega_perche() -> void:
	var g := gioco()
	g.cavalli()[0].bisogni.energia = 5
	var m := _apri("res://scripts/salto/salto_menu.gd")
	var t := _testi(m)
	vero(t.contains("Nessun cavallo può gareggiare"), "avviso")
	vero(t.contains("energia 5"), "motivo: energia")
	m.free()


func test_menu_senza_cavalli() -> void:
	var g := gioco()
	g.s.cavalli.clear()
	var m := _apri("res://scripts/salto/salto_menu.gd")
	vero(_testi(m).contains("mercato"), "suggerisce il mercato")
	m.free()


func test_menu_normale_mostra_categorie() -> void:
	var m := _apri("res://scripts/salto/salto_menu.gd")
	var t := _testi(m)
	for cat in SaltoRegole.CATEGORIE:
		vero(t.contains(String(cat.nome)), cat.nome)
	vero(t.contains("Aurora"), "cavallo scelto")
	m.free()


func test_gara_senza_cavalli() -> void:
	gioco().s.cavalli.clear()
	var s := _apri("res://scripts/salto/salto_gara.gd")
	vero(_testi(s).contains("Nessun cavallo"), "messaggio")
	s.free()


func test_gara_si_prepara() -> void:
	var id := int(gioco().cavalli()[0].id)
	var s := _apri("res://scripts/salto/salto_gara.gd", {"id": id, "gara": "c120"})
	vero(_testi(s).contains("C 120"), "categoria in alto")
	s.free()
