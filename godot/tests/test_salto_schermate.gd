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


func _corri(s: Control, secondi: float) -> void:
	## Fa avanzare la gara a passi di 1/60 s (senza aspettare il tempo vero).
	var t := 0.0
	while t < secondi and String(s._fase) != "fine":
		s._process(1.0 / 60.0)
		t += 1.0 / 60.0


func test_gara_3d_col_bot_arriva_in_fondo() -> void:
	## Il bot tiene la linea (con le curve) e stacca sull'1: nessun rifiuto, nessuno scarto, giro chiuso.
	var id := int(gioco().cavalli()[0].id)
	var s := _apri("res://scripts/salto/salto_gara.gd", {"id": id, "gara": "allenamento"})
	s._bot = true
	_corri(s, 120.0)
	uguali(String(s._fase), "fine", "giro finito")
	uguali(int(s._rifiuti), 0, "nessun rifiuto")
	vero(not s._io.giro.is_empty() and not bool(s._io.giro.eliminato), "classificato")
	vero(_testi(s).contains("Allenamento finito"), "pannello finale")
	s.free()


func test_gara_3d_senza_stacco_due_rifiuti_eliminato() -> void:
	## Nessun tocco: il cavallo arriva sotto il primo ostacolo e si ferma, torna indietro, riprova, secondo rifiuto.
	var id := int(gioco().cavalli()[0].id)
	var s := _apri("res://scripts/salto/salto_gara.gd", {"id": id, "gara": "allenamento"})
	_corri(s, 60.0)
	uguali(int(s._rifiuti), 2, "due rifiuti")
	vero(bool(s._elim), "eliminato")
	vero(_testi(s).contains("Eliminato"), "lo dice")
	s.free()


func test_gara_3d_fuori_linea_scarta() -> void:
	## Troppo fuori linea all'ingresso della zona d'approccio = scarto (rifiuto con le sue penalità).
	var id := int(gioco().cavalli()[0].id)
	var s := _apri("res://scripts/salto/salto_gara.gd", {"id": id, "gara": "allenamento"})
	var el: Dictionary = s._perc.elementi[0]
	s._s = float(el.x) - float(el.ideale) - SaltoRegole.ZONA_APPROCCIO - 0.3
	s._lin = {"d": 2.5, "e": 0.0}
	_corri(s, 0.5)
	vero(int(s._rifiuti) >= 1, "scarto contato come rifiuto")
	vero(int(s._pen) >= SaltoRegole.PEN_RIFIUTO, "penalità del rifiuto")
	s.free()
