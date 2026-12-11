extends Control
## Foglio di prova del modulo Art (non registrato nell'app): un cavallo per ogni colore di Genetica.COLORI, i motivi,
## puledro e stallone (foglio "mantelli"), oppure le pose delle andature e del salto (foglio "andature").
## Si apre con lo strumento tools/foto_mantelli.gd, che ne salva una foto PNG.

var arg: Dictionary = {}

const BASE := {"E": ["E", "e"], "A": ["A", "a"], "Cr": ["n", "n"], "D": ["nd", "nd"], "G": ["g", "g"],
	"Z": ["n", "n"], "F": ["F", "F"], "TO": ["n", "n"], "LP": ["n", "n"], "PATN": ["n", "n"]}
## Genotipi che danno ogni colore di Genetica.COLORI (sovrascrivono BASE).
const GENI_COLORE := {
	"sauro": {"E": ["e", "e"]},
	"sauro_lavato": {"E": ["e", "e"], "F": ["f", "f"]},
	"baio": {},
	"morello": {"A": ["a", "a"]},
	"palomino": {"E": ["e", "e"], "Cr": ["Cr", "n"]},
	"isabella": {"Cr": ["Cr", "n"]},
	"morello_fume": {"A": ["a", "a"], "Cr": ["Cr", "n"]},
	"cremello": {"E": ["e", "e"], "Cr": ["Cr", "Cr"]},
	"perlino": {"Cr": ["Cr", "Cr"]},
	"smoky_cream": {"A": ["a", "a"], "Cr": ["Cr", "Cr"]},
	"falbo_rosso": {"E": ["e", "e"], "D": ["D", "nd"]},
	"falbo": {"D": ["D", "nd"]},
	"grullo": {"A": ["a", "a"], "D": ["D", "nd"]},
	"dunalino": {"E": ["e", "e"], "Cr": ["Cr", "n"], "D": ["D", "nd"]},
	"dunskin": {"Cr": ["Cr", "n"], "D": ["D", "nd"]},
	"grullo_fume": {"A": ["a", "a"], "Cr": ["Cr", "n"], "D": ["D", "nd"]},
	"morello_argento": {"A": ["a", "a"], "Z": ["Z", "n"]},
	"baio_argento": {"Z": ["Z", "n"]},
}
const SEGNI := ["", "stella", "lista", "lista larga", "fiore", "muso bianco"]


func _ready() -> void:
	Stile.sfondo(self)
	var foglio := String(arg.get("foglio", "mantelli"))
	if foglio == "andature":
		_foglio_andature()
	elif foglio == "grande":
		_foglio_grande()
	elif foglio == "vivo":
		_foglio_vivo()
	elif foglio == "piccoli":
		_foglio_piccoli()
	elif foglio == "icona":
		_foglio_icona()
	elif foglio == "testa":
		_foglio_zoom(Vector2(95, -170), 4.0)
	elif foglio == "gambe":
		_foglio_zoom(Vector2(-20, -70), 3.0)
	elif foglio == "sella":
		_foglio_zoom(Vector2(10, -130), 3.0, true)
	else:
		_foglio_mantelli()


static func geni(colore: String, extra: Dictionary = {}) -> Dictionary:
	var g := BASE.duplicate(true)
	var over: Dictionary = GENI_COLORE.get(colore, {})
	for k in over:
		g[k] = over[k]
	for k in extra:
		g[k] = extra[k]
	return g


static func cavallo_prova(colore: String, extra: Dictionary = {}, opz: Dictionary = {}) -> Dictionary:
	## Cavallo d'esempio con il colore e i geni richiesti. opz: eta, sesso, testa, calze, nome.
	var eta := float(opz.get("eta", 6.0))
	return {
		"id": int(opz.get("id", colore.hash() % 1000)), "nome": String(opz.get("nome", colore)),
		"razza": "Hannoveraner", "sesso": String(opz.get("sesso", "F")),
		"nascita": 1 - int(round(eta * Cavallo.GIORNI_PER_ANNO)),
		"geni": geni(colore, extra),
		"segni": {"testa": String(opz.get("testa", "")), "calze": opz.get("calze", [0, 0, 0, 0])},
	}


func _voci_mantelli() -> Array:
	var v := []
	var i := 0
	for col in Genetica.COLORI:
		v.append([Genetica.COLORI[col].nome, cavallo_prova(col, {}, {"testa": SEGNI[i % SEGNI.size()],
			"calze": [i % 3, 0, (i + 1) % 3, (i / 3) % 2], "sesso": ["F", "S", "C"][i % 3]})])
		i += 1
	v.append(["Tobiano (baio)", cavallo_prova("baio", {"TO": ["TO", "n"]}, {"testa": "lista"})])
	v.append(["Tobiano (morello)", cavallo_prova("morello", {"TO": ["TO", "n"]}, {"id": 7})])
	v.append(["Leopardato", cavallo_prova("baio", {"LP": ["LP", "n"], "PATN": ["P", "n"]})])
	v.append(["Coperta (morello)", cavallo_prova("morello", {"LP": ["LP", "n"]}, {"testa": "stella"})])
	v.append(["Fewspot", cavallo_prova("sauro", {"LP": ["LP", "LP"], "PATN": ["P", "n"]})])
	v.append(["Grigio pomellato", cavallo_prova("morello", {"G": ["G", "g"]}, {"eta": 4.0})])
	v.append(["Grigio", cavallo_prova("baio", {"G": ["G", "g"]}, {"eta": 10.0})])
	v.append(["Puledro (1 anno)", cavallo_prova("sauro", {}, {"eta": 0.6, "testa": "stella", "calze": [1, 0, 0, 0]})])
	v.append(["Puledro (2 anni)", cavallo_prova("baio", {}, {"eta": 1.6, "testa": "lista"})])
	v.append(["Stallone", cavallo_prova("morello", {}, {"sesso": "S", "eta": 8.0})])
	return v


func _foglio_mantelli() -> void:
	var voci := _voci_mantelli()
	var dim := get_viewport_rect().size
	var colonne := 5
	var righe := int(ceil(voci.size() / float(colonne)))
	var cella := Vector2(dim.x / colonne, (dim.y - 10) / righe)
	var scala := minf(cella.x / 270.0, (cella.y - 18) / 240.0)
	for i in voci.size():
		var origine := Vector2((i % colonne) * cella.x, 10 + (i / colonne) * cella.y)
		_metti(voci[i][1], origine + Vector2(cella.x * 0.5, cella.y - 6), scala, "fermo", 0.0)
		_etichetta(voci[i][0], origine, cella.x)


func _foglio_andature() -> void:
	var c := cavallo_prova("baio", {}, {"testa": "lista", "calze": [1, 0, 2, 0], "sesso": "C"})
	var righe := [
		["Passo", "passo", [0.0, 0.25, 0.5, 0.75]],
		["Trotto", "trotto", [0.0, 0.2, 0.5, 0.7]],
		["Galoppo", "galoppo", [0.0, 0.2, 0.4, 0.7]],
		["Salto", "salto", [0.1, 0.35, 0.6, 0.85]],
		["Varie", "varie", [0.0, 1.0, 2.0, 3.0]],
	]
	var dim := get_viewport_rect().size
	var cella := Vector2(dim.x / 4.0, (dim.y - 10) / righe.size())
	var scala := minf(cella.x / 270.0, (cella.y - 18) / 240.0)
	for r in righe.size():
		var riga: Array = righe[r]
		for k in 4:
			var origine := Vector2(k * cella.x, 10 + r * cella.y)
			var piede := origine + Vector2(cella.x * 0.5, cella.y - 8)
			var f: float = riga[2][k]
			var testo := "%s %.2f" % [riga[0], f]
			if riga[1] == "varie":
				testo = ["Sella e briglia", "Bruca", "Sporco", "Felice"][k]
				_varie(c, k, piede, scala)
			else:
				_metti(c, piede, scala, riga[1], f)
			_etichetta(testo, origine, cella.x)


func _varie(c: Dictionary, k: int, piede: Vector2, scala: float) -> void:
	var v := _metti(c, piede, scala, "fermo", 0.0)
	match k:
		0:
			v.sella = true
			v.briglia = true
		1:
			v.testa_bassa = 1.0
			v._tb = 1.0
		2:
			v.sporco = 0.8
		3:
			v.reazione("felice")
			v._reaz_t = 0.6
	v.mostra_fase("fermo", 0.0)


func _metti(c: Dictionary, piede: Vector2, scala: float, andatura: String, fase: float) -> CavalloVista:
	var v := CavalloVista.new()
	add_child(v)
	v.imposta(c, 1)
	v.position = piede
	v.scale = Vector2(scala, scala)
	if andatura == "salto":
		v.mostra_salto(fase)
	else:
		v.mostra_fase(andatura, fase)
	return v


func _etichetta(testo: String, origine: Vector2, larghezza: float) -> void:
	var l := Stile.etichetta(testo, 12, Stile.INCHIOSTRO)
	l.position = origine + Vector2(4, 0)
	l.size = Vector2(larghezza - 8, 16)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(l)


func _foglio_grande() -> void:
	## Due cavalli grandi per controllare l'anatomia da vicino.
	var dim := get_viewport_rect().size
	var scala := minf(dim.x / 280.0, dim.y * 0.5 / 245.0)
	var a := cavallo_prova("baio", {}, {"testa": "lista", "calze": [1, 0, 2, 0], "sesso": "C"})
	var b := cavallo_prova("sauro", {}, {"testa": "stella", "sesso": "S", "eta": 9.0})
	_metti(a, Vector2(dim.x * 0.5, dim.y * 0.5 - 10), scala, "fermo", 0.0)
	_metti(b, Vector2(dim.x * 0.5, dim.y - 10), scala, "trotto", 0.2)


func _foglio_zoom(centro: Vector2, scala: float, finimenti: bool = false) -> void:
	## Ingrandimento di un dettaglio (testa o gambe) di due cavalli, uno sopra l'altro.
	var dim := get_viewport_rect().size
	var a := cavallo_prova("baio", {}, {"testa": "lista", "calze": [1, 0, 2, 0], "sesso": "C"})
	var b := cavallo_prova("sauro", {}, {"testa": "stella", "sesso": "S", "eta": 9.0})
	for v in [_metti(a, Vector2(dim.x * 0.5, dim.y * 0.25) - centro * scala, scala, "fermo", 0.0),
			_metti(b, Vector2(dim.x * 0.5, dim.y * 0.75) - centro * scala, scala, "trotto", 0.3)]:
		v.sella = finimenti
		v.briglia = finimenti
		v.queue_redraw()


func _foglio_icona() -> void:
	## L'icona dell'app grande e piccola (come sulla schermata home).
	var tex: Texture2D = load("res://icon.svg")
	for d in [[Vector2(20, 20), 600.0], [Vector2(640, 20), 180.0], [Vector2(640, 220), 60.0], [Vector2(720, 220), 40.0]]:
		var r := TextureRect.new()
		r.texture = tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.position = d[0]
		r.size = Vector2(d[1], d[1])
		add_child(r)


func _foglio_piccoli() -> void:
	## Come appaiono nelle liste (scala 0.35) e nella cura (scala 1.3), alla risoluzione vera del telefono.
	var voci := _voci_mantelli()
	for i in 16:
		var v: Dictionary = voci[(i * 3) % voci.size()][1]
		_metti(v, Vector2(52 + (i % 4) * 96, 100 + (i / 4) * 92), 0.35, "fermo", 0.0)
	_metti(voci[2][1], Vector2(195, 830), 1.3, "fermo", 0.0)


func _foglio_vivo() -> void:
	## Animazione dal vivo: cambi d'andatura, salti ripetuti, reazioni, testa bassa, specchiato con sella.
	var dim := get_viewport_rect().size
	var c := cavallo_prova("grullo", {"TO": ["TO", "n"]}, {"testa": "stella"})
	var a := _vivo(c, Vector2(dim.x * 0.3, dim.y * 0.3))
	var b := _vivo(c, Vector2(dim.x * 0.75, dim.y * 0.3))
	var d := _vivo(cavallo_prova("palomino", {}, {"eta": 0.8}), Vector2(dim.x * 0.3, dim.y * 0.8))
	var e := _vivo(cavallo_prova("morello", {"LP": ["LP", "n"]}), Vector2(dim.x * 0.75, dim.y * 0.8))
	e.guarda_sinistra = true
	e.sella = true
	e.briglia = true
	e.imposta_andatura("galoppo")
	d.imposta_andatura("trotto")
	b.salto_finito.connect(func(): b.salta(0.7))
	b.imposta_andatura("galoppo")
	b.salta(0.7)
	var andature := ["passo", "trotto", "galoppo", "fermo"]
	var timer := Timer.new()
	timer.wait_time = 0.6
	timer.autostart = true
	add_child(timer)
	var giro := [0]
	timer.timeout.connect(func():
		giro[0] += 1
		a.imposta_andatura(andature[giro[0] % andature.size()])
		a.reazione(["felice", "nitrito", "triste", "scontento", "annusa"][giro[0] % 5])
		a.testa_bassa = 1.0 if giro[0] % 3 == 0 else 0.0
		a.sporco = 0.5
		a.pulisci(Vector2(0, -110), 30.0))


func _vivo(c: Dictionary, piede: Vector2) -> CavalloVista:
	var v := CavalloVista.new()
	add_child(v)
	v.imposta(c, 1)
	v.position = piede
	v.scale = Vector2(0.9, 0.9)
	return v
