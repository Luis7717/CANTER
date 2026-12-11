class_name SaltoOstacolo3D
extends Node3D
## Un elemento del percorso in 3D: ritti con bandiere (rossa a destra, bianca a sinistra), barriere a strisce coi
## colori della livrea, ali, cartello col numero, zona di battuta sulla sabbia (se l'aiuto c'è), barriera che cade
## (caduta con gravità e rimbalzo), spruzzi della riviera. Tipi: verticale (a volte disegnato come muro), oxer,
## triplice, riviera: gli stessi di SaltoPercorso, le regole non cambiano.
##
## Origine: a terra sulla linea, al primo piano dell'ostacolo; il cavallo arriva da +Z e va verso −Z (come Cavallo3D).

const LARGHEZZA := 3.6           ## metri: lunghezza delle barriere
const RAGGIO_BARRIERA := 0.05
const RITTO := 0.11
const ALA_LARGA := 1.0
const SIEPE := 0.4
const LARGO_ACQUA := 4.4
const GRAVITA := 9.8
const RIMBALZO := 0.3
const DURATA_SPRUZZO := 1.1
const BIANCO := Color(0.96, 0.95, 0.91)
const ROSSO_BANDIERA := Color(0.80, 0.12, 0.10)
const ACQUA := Color(0.22, 0.48, 0.70, 0.92)
const SIEPE_VERDE := Color(0.20, 0.38, 0.20)
const MATTONE := Color(0.70, 0.34, 0.24)
const ZONA_BUONA := Color(1.0, 0.97, 0.80, 0.28)
const ZONA_PERFETTA := Color(1.0, 0.98, 0.85, 0.5)
## Colori della livrea (stessi indici di SaltoPercorso.N_COLORI): barriere e ali.
const LIVREE := [
	{"a": Color(0.78, 0.17, 0.15), "ala": Color(0.20, 0.36, 0.27)},
	{"a": Color(0.17, 0.33, 0.66), "ala": Color(0.17, 0.33, 0.66)},
	{"a": Color(0.22, 0.52, 0.32), "ala": Color(0.55, 0.35, 0.20)},
	{"a": Color(0.92, 0.62, 0.16), "ala": Color(0.24, 0.24, 0.30)},
	{"a": Color(0.47, 0.26, 0.56), "ala": Color(0.80, 0.63, 0.25)},
]

static var _materiali := {}
static var _strisce := {}

var el: Dictionary = {}
var _barriere_alte: Array = []   ## per piano: il nodo che cade (barriera alta o fila alta del muro)
var _cadute: Array = []          ## [{nodo, riposo: Transform3D, v: Vector3, w: float, t}]
var _zona: Node3D
var _spruzzo: CPUParticles3D


static func aspetto(e: Dictionary) -> String:
	## Come si disegna: un verticale isolato ogni tanto è un muro (per le regole resta un verticale).
	if String(e.tipo) == "verticale" and String(e.lettera) == "" and int(e.num) % 4 == 3:
		return "muro"
	return String(e.tipo)


static func piani(e: Dictionary) -> Array:
	## Piani dell'ostacolo: [{z: metri dopo il primo piano, h: altezza in metri}].
	var h := float(e.altezza) / 100.0
	var f := float(e.get("altezza_fronte", e.altezza)) / 100.0
	var w := float(e.larghezza) / 100.0
	match String(e.tipo):
		"oxer":
			return [{"z": 0.0, "h": f}, {"z": w, "h": h}]
		"triplice":
			return [{"z": 0.0, "h": f}, {"z": w * 0.5, "h": (f + h) * 0.5}, {"z": w, "h": h}]
		"riviera":
			return []
	return [{"z": 0.0, "h": h}]


func imposta(elemento: Dictionary, zona: bool, fin: Dictionary) -> void:
	el = elemento
	var liv: Dictionary = LIVREE[int(el.get("colore", 0)) % LIVREE.size()]
	match aspetto(el):
		"riviera":
			_costruisci_riviera()
		"muro":
			_costruisci_muro(liv)
		_:
			for p in piani(el):
				_costruisci_piano(float(p.z), float(p.h), liv)
	_costruisci_cartello()
	if zona:
		_costruisci_zona(fin)
	set_process(false)


func segna_fatto() -> void:
	if _zona:
		_zona.visible = false


func abbatti(davanti: bool) -> void:
	## Cade la barriera alta del primo piano (stacco tardi: anteriori) o dell'ultimo (stacco presto: posteriori).
	if _barriere_alte.is_empty():
		return
	var n: Node3D = _barriere_alte[0 if davanti else _barriere_alte.size() - 1]
	for c in _cadute:
		if c.nodo == n:
			return
	var lato := 1.0 if (hash(el.num) % 2 == 0) else -1.0
	_cadute.append({"nodo": n, "riposo": n.transform, "v": Vector3(0.35 * lato, 0.6, -1.3), "w": 2.2 * lato, "t": 0.0,
		"rot": 0.0})
	set_process(true)


func spruzzo(z_locale: float) -> void:
	if _spruzzo == null:
		_spruzzo = CPUParticles3D.new()
		_spruzzo.one_shot = true
		_spruzzo.emitting = false
		_spruzzo.amount = 40
		_spruzzo.lifetime = DURATA_SPRUZZO
		_spruzzo.explosiveness = 0.9
		_spruzzo.direction = Vector3.UP
		_spruzzo.spread = 35.0
		_spruzzo.initial_velocity_min = 1.8
		_spruzzo.initial_velocity_max = 3.6
		_spruzzo.scale_amount_min = 0.5
		var m := SphereMesh.new()
		m.radius = 0.05
		m.height = 0.1
		m.radial_segments = 6
		m.rings = 3
		m.material = _materiale(Color(0.8, 0.9, 1.0, 0.85))
		_spruzzo.mesh = m
		add_child(_spruzzo)
	_spruzzo.position = Vector3(0, 0.05, -z_locale)
	_spruzzo.restart()


func ripristina() -> void:
	## Dopo un rifiuto in una combinazione le barriere tornano sui ritti.
	for c in _cadute:
		c.nodo.transform = c.riposo
	_cadute.clear()
	set_process(false)
	if _zona:
		_zona.visible = true


func _process(delta: float) -> void:
	var ferme := true
	for c in _cadute:
		c.t += delta
		var n: Node3D = c.nodo
		var v: Vector3 = c.v
		v.y -= GRAVITA * delta
		var pos := n.position + v * delta
		var terra := RAGGIO_BARRIERA
		if pos.y <= terra:
			pos.y = terra
			v.y = -v.y * RIMBALZO if absf(v.y) > 0.6 else 0.0
			v.x *= 0.6
			v.z *= 0.6
			c.w = float(c.w) * 0.6
		c.rot = float(c.rot) + float(c.w) * delta
		n.position = pos
		# una punta tocca terra prima: la barriera si inclina e poi si posa piatta
		var incl := sin(clampf(float(c.t) * 2.5, 0.0, PI)) * 0.25 * signf(float(c.w))
		n.rotation = Vector3(float(c.rot), 0.0, incl)
		c.v = v
		if v.length() > 0.05 or float(c.t) < 1.2:
			ferme = false
	if ferme:
		set_process(false)


# ---------------------------------------------------------------- costruzione

func _costruisci_piano(z: float, h: float, liv: Dictionary) -> void:
	var colore: Color = liv.a
	var alto := h + 0.25
	for lato: float in [-1.0, 1.0]:
		var x := (LARGHEZZA * 0.5 + RITTO * 0.5) * lato
		_box(Vector3(RITTO, alto, RITTO), Vector3(x, alto * 0.5, -z), BIANCO)
		_box(Vector3(RITTO * 1.25, 0.3, RITTO * 1.25), Vector3(x, 0.15, -z), colore)
		if z == 0.0:
			_ala(lato, h, liv)
	# barriere: quella alta (che può cadere) e le altre sotto, la più bassa a 30-40 cm
	var alta := _barriera(colore, Vector3(0, h, -z))
	_barriere_alte.append(alta)
	var sotto := int(clampf(round((h - 0.35) / 0.4), 0, 3))
	for i in sotto:
		var y := h - (h - 0.3) * float(i + 1) / float(sotto)
		if y > 0.18:
			_barriera(colore, Vector3(0, y, -z))


func _costruisci_muro(liv: Dictionary) -> void:
	var h := float(el.altezza) / 100.0
	var corpo := maxf(h - 0.2, 0.2)
	_box(Vector3(LARGHEZZA, corpo, 0.45), Vector3(0, corpo * 0.5, -0.1), MATTONE)
	# fughe bianche finte: due listelli orizzontali
	for f in [0.33, 0.66]:
		_box(Vector3(LARGHEZZA + 0.01, 0.025, 0.46), Vector3(0, corpo * f, -0.1), MATTONE.lightened(0.35))
	# la fila alta: blocchi appoggiati che cadono come una barriera
	var fila := Node3D.new()
	fila.position = Vector3(0, corpo, -0.1)
	add_child(fila)
	for i in 4:
		var b := _mesh_box(Vector3(LARGHEZZA / 4.0 - 0.02, 0.2, 0.42), MATTONE.darkened(0.08 * float(i % 2)))
		b.position = Vector3(-LARGHEZZA * 0.375 + LARGHEZZA / 4.0 * i, 0.1, 0)
		fila.add_child(b)
	_barriere_alte.append(fila)
	for lato: float in [-1.0, 1.0]:
		var x := (LARGHEZZA * 0.5 + 0.2) * lato
		_box(Vector3(0.4, h + 0.15, 0.6), Vector3(x, (h + 0.15) * 0.5, -0.1), MATTONE.darkened(0.15))
		_ala(lato, h, liv)


func _costruisci_riviera() -> void:
	var w := float(el.larghezza) / 100.0
	var acqua := _mesh_box(Vector3(LARGO_ACQUA, 0.02, w), ACQUA)
	acqua.position = Vector3(0, 0.012, -w * 0.5)
	acqua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(acqua)
	# siepe bassa sul lato dello stacco, listello bianco sul lato dell'atterraggio (dove si guarda il piede)
	_box(Vector3(LARGO_ACQUA, SIEPE, 0.5), Vector3(0, SIEPE * 0.5, 0.25), SIEPE_VERDE)
	_box(Vector3(LARGO_ACQUA, 0.04, 0.12), Vector3(0, 0.02, -w - 0.06), BIANCO)
	for lato: float in [-1.0, 1.0]:
		var x := (LARGO_ACQUA * 0.5 + 0.15) * lato
		var bandiera := ROSSO_BANDIERA if lato > 0.0 else BIANCO
		_box(Vector3(0.06, 1.2, 0.06), Vector3(x, 0.6, 0.1), BIANCO)
		_box(Vector3(0.02, 0.22, 0.32), Vector3(x, 1.08, -0.05), bandiera)


func _ala(lato: float, h: float, liv: Dictionary) -> void:
	## Ala a pannello accanto al ritto (verso l'esterno), con la bandiera in cima al ritto: rossa a destra.
	var x0 := (LARGHEZZA * 0.5 + RITTO) * lato
	var alta := h + 0.35
	var pannello := _mesh_box(Vector3(ALA_LARGA, alta * 0.8, 0.06), liv.ala)
	pannello.position = Vector3(x0 + (ALA_LARGA * 0.5 + 0.02) * lato, alta * 0.4, 0)
	add_child(pannello)
	_box(Vector3(0.09, alta + 0.1, 0.09), Vector3(x0 + (ALA_LARGA + 0.05) * lato, (alta + 0.1) * 0.5, 0), BIANCO)
	var bandiera := ROSSO_BANDIERA if lato > 0.0 else BIANCO
	_box(Vector3(0.02, 0.22, 0.32), Vector3(x0 + (ALA_LARGA + 0.05) * lato, alta + 0.02, -0.17), bandiera)


func _costruisci_cartello() -> void:
	## Cartello col numero accanto all'ala destra, girato verso chi arriva.
	var x := LARGHEZZA * 0.5 + ALA_LARGA + 0.7
	_box(Vector3(0.06, 1.0, 0.06), Vector3(x, 0.5, 0.3), BIANCO)
	_box(Vector3(0.62, 0.5, 0.04), Vector3(x, 1.15, 0.3), BIANCO)
	var l := Label3D.new()
	l.double_sided = false   # da dietro non si legge al contrario
	l.text = SaltoPercorso.etichetta(el)
	l.font_size = 96
	l.outline_size = 0
	l.pixel_size = 0.0035
	l.modulate = Color(0.12, 0.10, 0.09)
	l.position = Vector3(x, 1.15, 0.33)
	l.shaded = false
	add_child(l)


func _costruisci_zona(fin: Dictionary) -> void:
	## Zona di battuta sulla sabbia: finestra buona chiara, perfetta più chiara, centrata sul punto ideale.
	_zona = Node3D.new()
	add_child(_zona)
	var ideale := float(el.ideale)
	var buono := float(fin.buono)
	var perfetto := float(fin.perfetto)
	_zona.add_child(_striscia(ideale + buono, maxf(ideale - buono, 0.2), ZONA_BUONA, 0.004))
	_zona.add_child(_striscia(ideale + perfetto, maxf(ideale - perfetto, 0.2), ZONA_PERFETTA, 0.006))


func _striscia(z_da: float, z_a: float, colore: Color, y: float) -> MeshInstance3D:
	var m := _mesh_box(Vector3(2.2, 0.002, absf(z_da - z_a)), colore)
	m.position = Vector3(0, y, (z_da + z_a) * 0.5)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _barriera(colore: Color, pos: Vector3) -> Node3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = RAGGIO_BARRIERA
	c.bottom_radius = RAGGIO_BARRIERA
	c.height = LARGHEZZA
	c.radial_segments = 8
	c.rings = 0
	mi.mesh = c
	mi.material_override = _materiale_strisce(colore)
	mi.rotation = Vector3(0, 0, PI * 0.5)
	# rotazione in un nodo a parte: così la caduta ruota il contenitore senza perdere l'orientamento della barriera
	var nodo := Node3D.new()
	nodo.position = pos
	mi.position = Vector3.ZERO
	nodo.add_child(mi)
	add_child(nodo)
	return nodo


func _box(misura: Vector3, pos: Vector3, colore: Color) -> MeshInstance3D:
	var mi := _mesh_box(misura, colore)
	mi.position = pos
	add_child(mi)
	return mi


static func _mesh_box(misura: Vector3, colore: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = misura
	mi.mesh = b
	mi.material_override = _materiale(colore)
	return mi


static func _materiale(colore: Color) -> StandardMaterial3D:
	var chiave := colore.to_html()
	if _materiali.has(chiave):
		return _materiali[chiave]
	var m := StandardMaterial3D.new()
	m.albedo_color = colore
	m.roughness = 0.8
	if colore.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if colore.a < 0.6 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	_materiali[chiave] = m
	return m


static func _materiale_strisce(colore: Color) -> StandardMaterial3D:
	## Barriera a strisce bianche e colorate: una texture di 1×8 pixel lungo la barriera.
	var chiave := colore.to_html()
	if _strisce.has(chiave):
		return _strisce[chiave]
	var img := Image.create(1, 8, false, Image.FORMAT_RGB8)
	for i in 8:
		img.set_pixel(0, i, colore if i % 2 == 0 else BIANCO)
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 0.55
	_strisce[chiave] = m
	return m
