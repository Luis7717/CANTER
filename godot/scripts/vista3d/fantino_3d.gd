class_name Fantino3D
extends Node3D
## Il fantino del giocatore in 3D: figura low-poly smussata costruita in codice (nessun modello esterno), proporzioni
## adulte (donna 1,68 m, uomo 1,80 m), 3 visi, 6 tagli di capelli, casco da equitazione, giacca da concorso con revers e
## bottoni, colletto bianco, pantaloni, stivali alti, guanti. Colori da Fantino.colore(f, campo).
## Guarda verso −Z (come Cavallo3D), destra = +X. In piedi: piedi a y = 0, con un leggero respiro.
##
## API
##   imposta(fantino_dict)        aspetto e colori (passa da Fantino.valido); ricostruisce solo se cambiano corpo/viso/capelli
##   in_sella(bool)               posa seduta (gambe lungo i fianchi, mani avanti alle redini) o in piedi.
##                                Seduto: l'origine è il punto della sella (le anche stanno SEDUTA più in alto)
##   seduto() -> bool
##   monta(cavallo3d, subito=false)  lo mette in sella: figlio di cavallo3d.punto("Torso2", Cavallo3D.PUNTO_SELLA),
##                                segue il dorso; mette anche la sella col sottosella del fantino. Senza `subito` aspetta un
##                                fotogramma (scheletro del cavallo già in posa); con `subito` il cavallo deve essere nell'albero
##   scendi()                     lo toglie dal cavallo (resta senza genitore: lo riattacca chi lo usa) e lo rimette in piedi
##   mostra_casco(bool)           il casco (la schermata di creazione lo toglie per far vedere i capelli)
##   altezza() -> float           metri, in piedi
##   giunto(nome) -> Node3D       bacino, busto, testa, spalla_sx/dx, gomito_sx/dx, polso_sx/dx, anca_sx/dx,
##                                ginocchio_sx/dx, caviglia_sx/dx (es. polso_dx per le redini)
##   materiale(campo) -> StandardMaterial3D   pelle, colore_capelli, casco, giacca, pantaloni, stivali, guanti
##   respiro: bool                il leggero movimento del petto (solo grafica)

const Forme := preload("res://scripts/vista3d/fantino_forme.gd")

const ALTEZZE := {"donna": 1.68, "uomo": 1.80}
const ALTEZZA_BASE := 1.70           # la figura è disegnata per 1,70 m e poi scalata
const ANCA := 0.90                   # altezza delle anche nella figura base
const COSCIA := 0.42
const STINCO := 0.40
const BRACCIO := 0.29
const AVAMBRACCIO := 0.25
const VITA := 0.13                   # dalle anche al giunto del busto
const SEDUTA := 0.15                 # quanto stanno le anche sopra il punto della sella
const AVANTI_SELLA := 0.04           # il bacino un po' avanti rispetto al centro della sella (verso −Z)
const RESPIRO_PERIODO := 4.2         # secondi
const RESPIRO_PETTO := 0.018
const CAMPI := ["pelle", "colore_capelli", "casco", "giacca", "pantaloni", "stivali", "guanti"]
const RUVIDEZZA := {"pelle": 0.62, "colore_capelli": 0.72, "casco": 0.42, "giacca": 0.82, "pantaloni": 0.86,
	"stivali": 0.28, "guanti": 0.6}
const CAMICIA := Color(0.97, 0.96, 0.93)
const BOTTONI := Color(0.83, 0.68, 0.32)
const OCCHI := Color(0.12, 0.09, 0.07)
const CINGHIE := Color(0.10, 0.09, 0.09)

## Misure del corpo (metri, figura base): larghezze (semiassi) di spalle, petto, vita, fianchi, collo, braccio, coscia.
const MISURE := {
	"donna": {"spalle": 0.168, "petto": 0.150, "seno": 0.124, "vita": 0.122, "fianchi": 0.172, "collo": 0.042,
		"braccio": 0.044, "coscia": 0.084, "testa": 1.0},
	"uomo": {"spalle": 0.205, "petto": 0.180, "seno": 0.118, "vita": 0.150, "fianchi": 0.160, "collo": 0.054,
		"braccio": 0.054, "coscia": 0.088, "testa": 1.04},
}
## Raggi della testa e della mascella per ogni viso (Fantino.VISI).
const TESTE := {
	"ovale": {"testa": Vector3(0.086, 0.117, 0.100), "mascella": Vector3(0.066, 0.070, 0.078)},
	"tondo": {"testa": Vector3(0.094, 0.110, 0.100), "mascella": Vector3(0.080, 0.068, 0.080)},
	"affilato": {"testa": Vector3(0.082, 0.120, 0.098), "mascella": Vector3(0.056, 0.082, 0.072)},
}
## Direzioni dei segmenti (nel riferimento della figura, sinistra = −X; il numero in x va moltiplicato per il lato).
## busto e testa puntano in su, gli arti in giù.
const POSE := {
	"in_piedi": {
		"busto": Vector3(0, 1, 0), "testa": Vector3(0, 1, 0.01),
		"spalla": Vector3(0.17, -1, 0.03), "gomito": Vector3(0.07, -1, -0.13), "polso": Vector3(0.04, -1, -0.10),
		"anca": Vector3(0.03, -1, 0.0), "ginocchio": Vector3(0.015, -1, 0.02), "caviglia": Vector3(0.0, -1, 0.0),
	},
	"in_sella": {
		"busto": Vector3(0, 1, -0.10), "testa": Vector3(0, 1, 0.04),
		"spalla": Vector3(0.12, -0.9, -0.34), "gomito": Vector3(-0.24, -0.55, -1.0), "polso": Vector3(-0.18, -0.25, -1.0),
		"anca": Vector3(0.55, -0.72, -0.52), "ginocchio": Vector3(0.12, -1, 0.42), "caviglia": Vector3(0.02, -1, -0.38),
	},
}
const ORDINE_GIUNTI := ["busto", "testa", "spalla", "gomito", "polso", "anca", "ginocchio", "caviglia"]

var fantino: Dictionary = {}
var respiro := true

var _seduto := false
var _casco_visibile := true
var _forma := ""
var _corpo: Node3D
var _giunti := {}
var _materiali := {}
var _petto: MeshInstance3D
var _spalle_y := 0.0
var _tempo := 0.0


func _init() -> void:
	for campo in CAMPI:
		var m := StandardMaterial3D.new()
		m.roughness = float(RUVIDEZZA[campo])
		_materiali[campo] = m
	_materiali["revers"] = StandardMaterial3D.new()
	_materiali["labbra"] = StandardMaterial3D.new()
	_materiali["camicia"] = _materiale_fisso(CAMICIA, 0.7)
	_materiali["bottoni"] = _materiale_fisso(BOTTONI, 0.3, 0.8)
	_materiali["occhi"] = _materiale_fisso(OCCHI, 0.3)
	_materiali["cinghie"] = _materiale_fisso(CINGHIE, 0.5)
	fantino = Fantino.predefinito()


func _ready() -> void:
	if _corpo == null:
		imposta(fantino)


func _process(delta: float) -> void:
	if not respiro or _petto == null:
		return
	_tempo += delta
	var r := sin(_tempo * TAU / RESPIRO_PERIODO)
	_petto.scale = Vector3(1.0 + RESPIRO_PETTO * 0.5 * r, 1.0, 1.0 + RESPIRO_PETTO * r)
	for lato in ["sx", "dx"]:
		(_giunti["spalla_" + lato] as Node3D).position.y = _spalle_y + 0.004 * r
	if not _seduto:
		_corpo.rotation.z = 0.008 * sin(_tempo * 0.45)  # il peso che passa piano da un piede all'altro


# ---------------------------------------------------------------- API

func imposta(f: Dictionary) -> void:
	fantino = Fantino.valido(f)
	var forma := "%s|%d|%d" % [fantino.corpo, int(fantino.viso), int(fantino.capelli)]
	if forma != _forma or _corpo == null:
		_costruisci()
		_forma = forma
	_colora()


func in_sella(si: bool) -> void:
	_seduto = si
	_applica_posa()


func seduto() -> bool:
	return _seduto


func monta(c3: Cavallo3D, subito: bool = false) -> void:
	if c3 == null or not c3.is_inside_tree():
		push_warning("Fantino3D.monta: il cavallo deve essere nell'albero")
		return
	in_sella(true)
	if not subito:
		await c3.get_tree().process_frame  # lo scheletro del cavallo prende la posa dell'animazione
		if not is_instance_valid(c3):
			return
	var punto := c3.punto("Torso2", Cavallo3D.PUNTO_SELLA, "SellaFantino")
	if get_parent():
		get_parent().remove_child(self)
	punto.add_child(self)
	transform = Transform3D.IDENTITY
	c3.sella(true, Fantino.colore(fantino, "sottosella"))


func scendi() -> void:
	if get_parent():
		get_parent().remove_child(self)
	in_sella(false)


func mostra_casco(si: bool) -> void:
	_casco_visibile = si
	var casco := _corpo.find_child("Casco", true, false) if _corpo else null
	if casco:
		casco.visible = si


func altezza() -> float:
	return float(ALTEZZE.get(fantino.get("corpo", "donna"), ALTEZZA_BASE))


func giunto(nome: String) -> Node3D:
	return _giunti.get(nome)


func materiale(campo: String) -> StandardMaterial3D:
	return _materiali.get(campo)


# ---------------------------------------------------------------- colori

func _materiale_fisso(c: Color, ruvido: float, metallo: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = ruvido
	m.metallic = metallo
	return m


func _colora() -> void:
	for campo in CAMPI:
		(_materiali[campo] as StandardMaterial3D).albedo_color = Fantino.colore(fantino, campo)
	var giacca := Fantino.colore(fantino, "giacca")
	_materiali.revers.albedo_color = giacca.darkened(0.14) if giacca.v > 0.25 else giacca.lightened(0.1)
	_materiali.revers.roughness = 0.6
	var pelle := Fantino.colore(fantino, "pelle")
	var rosa := Color(0.72, 0.36, 0.38) if fantino.corpo == "donna" else Color(0.60, 0.38, 0.34)
	_materiali.labbra.albedo_color = pelle.lerp(rosa, 0.45).darkened(0.08)
	_materiali.labbra.roughness = 0.5


# ---------------------------------------------------------------- costruzione

func _costruisci() -> void:
	if _corpo:
		remove_child(_corpo)
		_corpo.free()
	_giunti.clear()
	_corpo = Node3D.new()
	_corpo.name = "Corpo"
	add_child(_corpo)
	var m: Dictionary = MISURE[fantino.corpo]
	var bacino := _giunto("bacino", _corpo, Vector3(0, ANCA, 0))
	_bacino(bacino, m)
	var busto := _giunto("busto", bacino, Vector3(0, VITA, 0))
	_busto(busto, m)
	var testa := _giunto("testa", busto, Vector3(0, 0.47, 0.008))
	_testa(testa, m)
	for lato: float in [-1.0, 1.0]:
		_braccio(busto, m, lato)
		_gamba(bacino, m, lato)
	_spalle_y = (_giunti.spalla_sx as Node3D).position.y
	mostra_casco(_casco_visibile)
	_applica_posa()


func _senza_ombra(n: Node) -> void:
	# i dettagli piccoli del viso e del casco non fanno ombra (niente macchie scure sulla faccia)
	(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _giunto(nome: String, padre: Node3D, pos: Vector3) -> Node3D:
	var g := Node3D.new()
	g.name = nome
	g.position = pos
	padre.add_child(g)
	_giunti[nome] = g
	return g


func _parte(padre: Node3D, mesh: Mesh, campo: String, pos: Vector3 = Vector3.ZERO, scala: Vector3 = Vector3.ONE,
		rot: Vector3 = Vector3.ZERO, nome: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _materiali[campo]
	mi.position = pos
	mi.rotation = rot
	mi.scale = scala
	if nome != "":
		mi.name = nome
	padre.add_child(mi)
	return mi


func _ovale(padre: Node3D, campo: String, pos: Vector3, raggi: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return _parte(padre, Forme.sfera(), campo, pos, raggi, rot)


func _barra(padre: Node3D, campo: String, da: Vector3, a: Vector3, raggio: float) -> MeshInstance3D:
	var mi := _parte(padre, Forme.cilindro(), campo)
	mi.transform = Forme.trasformazione_barra(da, a, raggio)
	return mi


func _bacino(g: Node3D, m: Dictionary) -> void:
	var f: float = m.fianchi
	var v: float = m.vita
	# resta tutto dentro la giacca dalla vita in su (niente pantaloni che "bucano" le falde)
	_parte(g, Forme.tubo([Vector4(-0.10, f * 0.5, 0.07, 0.0), Vector4(-0.06, f * 0.9, 0.09, 0.0),
		Vector4(0.0, f * 0.97, 0.096, 0.004), Vector4(0.06, (f + v) * 0.47, 0.088, 0.0), Vector4(0.11, v * 0.9, 0.08, 0.0)]),
		"pantaloni", Vector3.ZERO, Vector3.ONE, Vector3.ZERO, "Bacino")


func _busto(g: Node3D, m: Dictionary) -> void:
	var f: float = m.fianchi
	var v: float = m.vita
	var p: float = m.petto
	var s: float = m.spalle
	var c: float = m.collo
	var seno: float = m.seno
	# giacca da concorso: falde sui fianchi, vita segnata, spalle morbide
	_petto = _parte(g, Forme.tubo([
		Vector4(-0.19, f * 1.08, 0.132, 0.004), Vector4(-0.09, f * 1.0, 0.118, 0.0), Vector4(0.0, v * 1.02, 0.096, 0.0),
		Vector4(0.09, (v + p) * 0.5, 0.102, -0.006), Vector4(0.18, p, seno, -0.014), Vector4(0.27, s * 0.95, 0.104, -0.004),
		Vector4(0.335, s, 0.088, 0.006), Vector4(0.375, s * 0.74, 0.072, 0.008), Vector4(0.405, c * 1.5, 0.052, 0.01)]),
		"giacca", Vector3.ZERO, Vector3.ONE, Vector3.ZERO, "Giacca")
	# collo della camicia (stock bianco), collo, revers, sparato e bottoni
	_parte(g, Forme.tubo([Vector4(0.36, c * 1.32, c * 1.32, 0.008), Vector4(0.44, c * 1.2, c * 1.2, 0.006)], 12),
		"camicia")
	_parte(g, Forme.tubo([Vector4(0.38, c, c * 1.02, 0.008), Vector4(0.52, c * 0.95, c, 0.006)], 12), "pelle")
	var fronte := -seno - 0.004
	_ovale(g, "camicia", Vector3(0, 0.305, fronte + 0.012), Vector3(0.03, 0.06, 0.012))
	for lato: float in [-1.0, 1.0]:
		_ovale(g, "revers", Vector3(0.038 * lato, 0.285, fronte + 0.01), Vector3(0.011, 0.066, 0.006),
			Vector3(0, 0, 0.42 * lato))
	for y in [0.135, 0.055]:
		_ovale(g, "bottoni", Vector3(0, y, -0.1 - 0.012 * (y / 0.1)), Vector3(0.009, 0.009, 0.006))


func _testa(g: Node3D, m: Dictionary) -> void:
	var t: Dictionary = TESTE[Fantino.VISI[int(fantino.viso)]]
	var k: float = m.testa
	var r: Vector3 = t.testa * k
	var mas: Vector3 = t.mascella * k
	if fantino.corpo == "uomo":
		mas.x *= 1.12
	var cranio := Node3D.new()
	cranio.name = "Cranio"
	cranio.position = Vector3(0, 0.085 * k, 0)
	g.add_child(cranio)
	_ovale(cranio, "pelle", Vector3.ZERO, r)
	_ovale(cranio, "pelle", Vector3(0, -0.042 * k, -0.018), mas)
	if fantino.viso == Fantino.VISI.find("affilato"):
		_ovale(cranio, "pelle", Vector3(0, -0.098 * k, -0.05), Vector3(0.03, 0.026, 0.03) * k)
	_viso(cranio, r, k)
	_capelli(cranio, r, k)
	_casco(cranio, r, k, mas)


func _viso(cranio: Node3D, r: Vector3, k: float) -> void:
	var prima := cranio.get_child_count()
	for lato: float in [-1.0, 1.0]:
		var x := 0.033 * lato * k
		_ovale(cranio, "occhi", Vector3(x, 0.012 * k, Forme.davanti(r, x, 0.012 * k) + 0.003),
			Vector3(0.011, 0.008, 0.006) * k)
		_ovale(cranio, "colore_capelli", Vector3(x * 1.05, 0.034 * k, Forme.davanti(r, x, 0.034 * k) + 0.001),
			Vector3(0.019, 0.0045, 0.006) * k, Vector3(0, 0, -0.12 * lato))
		_ovale(cranio, "pelle", Vector3(r.x * 0.97 * lato, -0.002, 0.008), Vector3(0.012, 0.026, 0.018) * k)
	_ovale(cranio, "pelle", Vector3(0, -0.014 * k, Forme.davanti(r, 0, -0.014 * k) - 0.008),
		Vector3(0.011, 0.021, 0.014) * k, Vector3(-0.25, 0, 0))
	_ovale(cranio, "labbra", Vector3(0, -0.056 * k, -0.094 * k), Vector3(0.019, 0.0055, 0.008) * k)
	for i in range(prima, cranio.get_child_count()):
		_senza_ombra(cranio.get_child(i))


func _capelli(cranio: Node3D, r: Vector3, k: float) -> void:
	var taglio: String = Fantino.CAPELLI[int(fantino.capelli)]
	var nodo := Node3D.new()
	nodo.name = "Capelli_" + taglio
	cranio.add_child(nodo)
	var volume := {"rasati": 1.02, "ricci": 1.13}.get(taglio, 1.075) as float
	_parte(nodo, Forme.calotta(), "colore_capelli", Vector3(0, 0.006, 0.01), r * volume, Vector3(0.62, 0, 0))
	if taglio == "rasati":
		return
	# nuca: i capelli che si vedono sotto il casco
	_ovale(nodo, "colore_capelli", Vector3(0, -0.03 * k, 0.04 * k), Vector3(r.x * 0.98, 0.06 * k, r.z * 0.68))
	match taglio:
		"coda":
			var coda := Node3D.new()
			coda.position = Vector3(0, -0.005 * k, 0.1 * k)
			coda.rotation.x = -0.28
			nodo.add_child(coda)
			_ovale(coda, "colore_capelli", Vector3.ZERO, Vector3(0.022, 0.018, 0.022) * k)
			_parte(coda, Forme.tubo([Vector4(-0.30, 0.006, 0.006, 0.0), Vector4(-0.22, 0.026, 0.02, 0.0),
				Vector4(-0.10, 0.036, 0.028, 0.0), Vector4(-0.02, 0.026, 0.022, 0.0), Vector4(0.0, 0.016, 0.016, 0.0)], 10),
				"colore_capelli")
		"treccia":
			var treccia := Node3D.new()
			treccia.position = Vector3(0, -0.04 * k, 0.088 * k)
			treccia.rotation.x = -0.16
			nodo.add_child(treccia)
			for i in 7:
				var lato := -1.0 if i % 2 == 0 else 1.0
				var grande := 1.0 - i * 0.07
				_ovale(treccia, "colore_capelli", Vector3(0.006 * lato, -0.038 * i, 0),
					Vector3(0.024, 0.03, 0.02) * grande, Vector3(0, 0, 0.35 * lato))
		"chignon":
			_ovale(nodo, "colore_capelli", Vector3(0, -0.035 * k, 0.108 * k), Vector3(0.05, 0.045, 0.04) * k)
		"ricci":
			for i in 9:
				var a := lerpf(-1.9, 1.9, i / 8.0)
				_ovale(nodo, "colore_capelli", Vector3(sin(a) * r.x * 0.95, -0.045 * k - absf(a) * 0.006, cos(a) * r.z * 0.75),
					Vector3(0.04, 0.04, 0.036) * k)


func _casco(cranio: Node3D, r: Vector3, k: float, mas: Vector3) -> void:
	var casco := Node3D.new()
	casco.name = "Casco"
	cranio.add_child(casco)
	var calotta := r * Vector3(1.2, 1.1, 1.18)
	_parte(casco, Forme.calotta(), "casco", Vector3(0, 0.012 * k, 0.006), calotta, Vector3(0.22, 0, 0))
	# visiera sopra gli occhi, un po' piegata in giù
	_ovale(casco, "casco", Vector3(0, 0.037 * k, -calotta.z * 0.98 - 0.018), Vector3(0.072, 0.0075, 0.042) * k,
		Vector3(-0.14, 0, 0))
	# sottogola: dalla tempia, davanti all'orecchio, lungo la mascella fin sotto il mento
	var mento := Vector3(0, -0.042 * k - mas.y * 1.0, -0.03)
	for lato: float in [-1.0, 1.0]:
		var tempia := Vector3(r.x * 1.0 * lato, 0.01 * k, -0.012)
		var angolo := Vector3(mas.x * 1.02 * lato, -0.068 * k, -0.02)
		_barra(casco, "cinghie", tempia, angolo, 0.0038)
		_barra(casco, "cinghie", angolo, mento + Vector3(0.012 * lato, 0, 0), 0.0038)
	for c in casco.get_children():
		_senza_ombra(c)


func _braccio(busto: Node3D, m: Dictionary, lato: float) -> void:
	var n := "_sx" if lato < 0 else "_dx"
	var b: float = m.braccio
	var spalla := _giunto("spalla" + n, busto, Vector3((m.spalle - 0.036) * lato, 0.335, 0.006))
	_parte(spalla, Forme.tubo([Vector4(-BRACCIO - 0.01, b * 0.8, b * 0.8, 0), Vector4(-0.15, b * 0.93, b * 0.93, 0),
		Vector4(-0.02, b, b, 0), Vector4(0.03, b * 0.82, b * 0.85, 0), Vector4(0.055, b * 0.3, b * 0.3, 0)], 12), "giacca")
	var gomito := _giunto("gomito" + n, spalla, Vector3(0, -BRACCIO, 0))
	_parte(gomito, Forme.tubo([Vector4(-AVAMBRACCIO + 0.02, b * 0.7, b * 0.68, 0), Vector4(-0.12, b * 0.78, b * 0.76, 0),
		Vector4(0.02, b * 0.84, b * 0.84, 0)], 12), "giacca")
	_parte(gomito, Forme.tubo([Vector4(-AVAMBRACCIO - 0.002, b * 0.66, b * 0.64, 0),
		Vector4(-AVAMBRACCIO + 0.03, b * 0.72, b * 0.7, 0)], 12), "camicia")
	var polso := _giunto("polso" + n, gomito, Vector3(0, -AVAMBRACCIO, 0))
	# mano chiusa a pugno col pollice in avanti (in sella diventa "pollice in su" sulle redini)
	_ovale(polso, "guanti", Vector3(0, -0.048, 0.004), Vector3(0.023, 0.052, 0.040))
	_ovale(polso, "guanti", Vector3(-0.006 * lato, -0.03, -0.036), Vector3(0.013, 0.028, 0.013), Vector3(0.3, 0, 0))


func _gamba(bacino: Node3D, m: Dictionary, lato: float) -> void:
	var n := "_sx" if lato < 0 else "_dx"
	var c: float = m.coscia
	var anca := _giunto("anca" + n, bacino, Vector3(m.fianchi * 0.5 * lato, 0, 0))
	_parte(anca, Forme.tubo([Vector4(-COSCIA - 0.01, 0.05, 0.053, 0), Vector4(-0.36, 0.057, 0.062, 0),
		Vector4(-0.2, c * 0.84, c * 0.9, 0), Vector4(-0.05, c * 0.95, c * 0.95, 0), Vector4(0.06, c * 0.8, c * 0.8, 0)]),
		"pantaloni")
	var ginocchio := _giunto("ginocchio" + n, anca, Vector3(0, -COSCIA, 0))
	# stivale alto da concorso: arriva sopra il ginocchio davanti
	_parte(ginocchio, Forme.tubo([Vector4(-STINCO - 0.005, 0.038, 0.048, -0.004), Vector4(-0.355, 0.036, 0.041, 0),
		Vector4(-0.26, 0.043, 0.048, 0.002), Vector4(-0.12, 0.054, 0.06, 0.006), Vector4(-0.02, 0.057, 0.06, 0.0),
		Vector4(0.035, 0.061, 0.066, -0.008)]), "stivali")
	var caviglia := _giunto("caviglia" + n, ginocchio, Vector3(0, -STINCO, 0))
	# piede: tubo disteso in avanti (y del tubo → −Z, z del tubo → +Y)
	_parte(caviglia, Forme.tubo([Vector4(-0.065, 0.022, 0.028, -0.038), Vector4(-0.045, 0.035, 0.042, -0.035),
		Vector4(0.03, 0.041, 0.04, -0.045), Vector4(0.12, 0.042, 0.028, -0.056), Vector4(0.185, 0.03, 0.02, -0.062),
		Vector4(0.205, 0.012, 0.012, -0.066)], 12), "stivali", Vector3.ZERO, Vector3.ONE, Vector3(-PI / 2.0, 0, 0))


# ---------------------------------------------------------------- pose

func _applica_posa() -> void:
	if _corpo == null:
		return
	var s: float = altezza() / ALTEZZA_BASE
	_corpo.scale = Vector3.ONE * s
	_corpo.rotation = Vector3.ZERO
	_corpo.position = Vector3(0, SEDUTA - ANCA * s, -AVANTI_SELLA) if _seduto else Vector3.ZERO
	var posa: Dictionary = POSE["in_sella" if _seduto else "in_piedi"]
	for nome in ORDINE_GIUNTI:
		var lati := [""] if nome in ["busto", "testa"] else ["_sx", "_dx"]
		for n in lati:
			var dir: Vector3 = posa[nome]
			if n != "":
				dir.x *= -1.0 if n == "_sx" else 1.0
			_punta(_giunti[nome + n], dir.normalized(), Vector3.UP if n == "" else Vector3.DOWN)


func _punta(g: Node3D, dir: Vector3, asse: Vector3) -> void:
	## Ruota il giunto perché il suo asse (su per busto e testa, giù per gli arti) segua `dir` nel riferimento della figura.
	var padre := Basis.IDENTITY
	var p := g.get_parent() as Node3D
	while p != null and p != _corpo:
		padre = p.transform.basis.orthonormalized() * padre
		p = p.get_parent() as Node3D
	var locale := (padre.inverse() * dir).normalized()
	g.basis = Basis(Quaternion(asse, locale))
