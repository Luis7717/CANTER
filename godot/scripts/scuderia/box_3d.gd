class_name ScuderiaBox3D
extends Node3D
## Il box della scuderia in 3D: pavimento di paglia, pareti di assi, finestra con la luce calda del pomeriggio,
## lanterna, mangiatoia bassa, secchio dell'acqua, balla di fieno, forca, spazzole sulla mensola, targhetta col nome.
## Le pareti dal lato della camera spariscono (si vede dentro come in una casa delle bambole) ma fanno ancora ombra.
##
## Luci (iPhone): un sole direzionale con ombre vicine + una OmniLight senza ombre. Pochi triangoli, niente texture.

const LARGO := 6.0            # x
const PROFONDO := 7.0         # z
const ALTO := 2.7
const FINESTRA := Rect2(0.3, 1.35, 1.5, 0.95)    # sulla parete sud (lungo la parete da 0,3 m per 1,5; y da 1,35)
const MANGIATOIA := Vector3(2.45, 0.0, -1.9)    # bassa, lungo la parete est
const SECCHIO := Vector3(2.5, 0.0, 1.15)
const LEGNO := Color(0.50, 0.33, 0.19)
const LEGNO_SCURO := Color(0.34, 0.21, 0.12)
const FERRO := Color(0.42, 0.44, 0.46)
const ACQUA := Color(0.32, 0.47, 0.52)
const LUCE_SOLE := Color(1.0, 0.80, 0.56)
const LUCE_LANTERNA := Color(1.0, 0.72, 0.42)
const SHADER_PAGLIA := preload("res://shaders/paglia.gdshader")
const SHADER_LEGNO := preload("res://shaders/legno.gdshader")

var _pareti := {}            ## nome → [Node3D, piano (normale verso dentro), distanza]
var _contenuto: Node3D
var _acqua: MeshInstance3D
var _targa: Label3D
var _mat_legno: ShaderMaterial
var _mat_legno_scuro: ShaderMaterial


func _ready() -> void:
	_mat_legno = _legno(LEGNO, 0.0)
	_mat_legno_scuro = _legno(LEGNO_SCURO, 3.0)
	_ambiente()
	_pavimento()
	_crea_pareti()
	_mangiatoia()
	_secchio()
	_attrezzi()


# ---------------------------------------------------------------- luce e ambiente

func _ambiente() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.13, 0.10, 0.08)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.52, 0.42)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.05
	env.environment = e
	add_child(env)
	var sole := DirectionalLight3D.new()
	sole.name = "Sole"
	sole.light_color = LUCE_SOLE
	sole.light_energy = 1.7
	sole.shadow_enabled = true
	sole.directional_shadow_max_distance = 14.0
	sole.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sole.basis = Basis.looking_at(Vector3(0.3, -0.62, -1.0).normalized())
	add_child(sole)
	var lanterna := OmniLight3D.new()
	lanterna.name = "Lanterna"
	lanterna.light_color = LUCE_LANTERNA
	lanterna.light_energy = 1.1
	lanterna.omni_range = 6.0
	lanterna.shadow_enabled = false
	lanterna.position = Vector3(-2.5, 2.05, -0.6)
	add_child(lanterna)


func _legno(colore: Color, seme: float, verticali: bool = false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_LEGNO
	m.set_shader_parameter("colore", colore)
	m.set_shader_parameter("seme", seme)
	m.set_shader_parameter("verticali", verticali)
	return m


func _paglia(mondo: bool = true) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_PAGLIA
	m.set_shader_parameter("mondo", mondo)
	return m


func _scatola(misura: Vector3, pos: Vector3, mat: Material, padre: Node3D = null) -> MeshInstance3D:
	if padre == null:
		padre = self
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = misura
	mi.mesh = b
	mi.position = pos
	mi.material_override = mat
	padre.add_child(mi)
	return mi


func _cilindro(r_alto: float, r_basso: float, alto: float, pos: Vector3, mat: Material, padre: Node3D = null) -> MeshInstance3D:
	if padre == null:
		padre = self
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r_alto
	c.bottom_radius = r_basso
	c.height = alto
	c.radial_segments = 14
	c.rings = 1
	mi.mesh = c
	mi.position = pos
	mi.material_override = mat
	padre.add_child(mi)
	return mi


# ---------------------------------------------------------------- pavimento e pareti

func _pavimento() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(LARGO, PROFONDO)
	mi.mesh = pm
	mi.material_override = _paglia()
	mi.name = "Paglia"
	add_child(mi)
	# fuori dal box: pavimento di pietra scura, se la camera guarda oltre le pareti
	var fuori := MeshInstance3D.new()
	var pf := PlaneMesh.new()
	pf.size = Vector2(30, 30)
	fuori.mesh = pf
	fuori.position.y = -0.01
	fuori.material_override = Cinghie3D.materiale(Color(0.24, 0.21, 0.18), 0.95)
	add_child(fuori)


func _crea_pareti() -> void:
	var mx := LARGO * 0.5
	var mz := PROFONDO * 0.5
	_parete("nord", Vector3(0, 0, -mz), Vector3.BACK, LARGO)
	_parete("sud", Vector3(0, 0, mz), Vector3.FORWARD, LARGO, FINESTRA)
	_parete("est", Vector3(mx, 0, 0), Vector3.LEFT, PROFONDO)
	_parete("ovest", Vector3(-mx, 0, 0), Vector3.RIGHT, PROFONDO)
	var targa := _scatola(Vector3(0.62, 0.2, 0.03), Vector3(1.3, 1.85, mz - 0.03), _mat_legno_scuro, _pareti.sud[0])
	targa.name = "Targa"
	_targa = Label3D.new()
	_targa.font_size = 48
	_targa.pixel_size = 0.0022
	_targa.modulate = Color(0.95, 0.86, 0.60)
	_targa.outline_size = 0
	_targa.position = Vector3(1.3, 1.85, mz - 0.05)
	_targa.rotation.y = PI
	_pareti.sud[0].add_child(_targa)


func _parete(nome: String, centro: Vector3, dentro: Vector3, lunghezza: float, buco := Rect2()) -> void:
	## Parete di assi rivolta verso l'interno. Con `buco` (in metri lungo la parete e in altezza) lascia la finestra.
	var g := Node3D.new()
	g.name = "Parete_" + nome
	add_child(g)
	_pareti[nome] = [g, dentro, centro.dot(dentro)]
	var lato := Vector3.UP.cross(dentro).normalized()   # lungo la parete
	var pezzi: Array = []   # [da, a] lungo, [basso, alto]
	if buco.size == Vector2.ZERO:
		pezzi.append([-lunghezza * 0.5, lunghezza * 0.5, 0.0, ALTO])
	else:
		var a := buco.position.x
		var b := buco.position.x + buco.size.x
		pezzi.append([-lunghezza * 0.5, a, 0.0, ALTO])
		pezzi.append([b, lunghezza * 0.5, 0.0, ALTO])
		pezzi.append([a, b, 0.0, buco.position.y])
		pezzi.append([a, b, buco.end.y, ALTO])
	var st := Cinghie3D.nuovo()
	for p in pezzi:
		var v0: Vector3 = centro + lato * float(p[0]) + Vector3.UP * float(p[2])
		var v1: Vector3 = centro + lato * float(p[1]) + Vector3.UP * float(p[2])
		var v2: Vector3 = centro + lato * float(p[1]) + Vector3.UP * float(p[3])
		var v3: Vector3 = centro + lato * float(p[0]) + Vector3.UP * float(p[3])
		Cinghie3D.quad(st, v0, v1, v2, v3, dentro)
	var mi := Cinghie3D.istanza(st, _mat_legno, "Assi")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	g.add_child(mi)
	# zoccolatura scura e trave in cima
	var su_parete := Vector3(absf(lato.x) * lunghezza + absf(dentro.x) * 0.06, 0.32, absf(lato.z) * lunghezza + absf(dentro.z) * 0.06)
	_scatola(su_parete, centro + dentro * 0.03 + Vector3.UP * 0.16, _mat_legno_scuro, g)
	var trave := Vector3(absf(lato.x) * lunghezza + absf(dentro.x) * 0.16, 0.16, absf(lato.z) * lunghezza + absf(dentro.z) * 0.16)
	_scatola(trave, centro + dentro * 0.08 + Vector3.UP * (ALTO - 0.08), _mat_legno_scuro, g)
	for k in [-1.0, 1.0]:   # montanti negli angoli
		_scatola(Vector3(0.14, ALTO, 0.14), centro + lato * (lunghezza * 0.5 - 0.07) * k + dentro * 0.07 + Vector3.UP * ALTO * 0.5, _mat_legno_scuro, g)
	if buco.size != Vector2.ZERO:
		_finestra(g, centro, lato, dentro, buco)


func _finestra(g: Node3D, centro: Vector3, lato: Vector3, dentro: Vector3, buco: Rect2) -> void:
	var mezzo := centro + lato * (buco.position.x + buco.size.x * 0.5) + Vector3.UP * (buco.position.y + buco.size.y * 0.5)
	# il "fuori": luce calda del pomeriggio
	var cielo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(buco.size.x + 0.4, buco.size.y + 0.4)
	cielo.mesh = q
	cielo.position = mezzo - dentro * 0.5
	cielo.basis = Basis.looking_at(-dentro)   # guarda dentro il box
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.86, 0.58)
	cielo.material_override = m
	cielo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(cielo)
	# cornice e crociera
	var spessa := 0.07
	var orizz := Vector3(absf(lato.x) * (buco.size.x + 0.14) + absf(dentro.x) * 0.1, spessa, absf(lato.z) * (buco.size.x + 0.14) + absf(dentro.z) * 0.1)
	var vert := Vector3(absf(lato.x) * spessa + absf(dentro.x) * 0.1, buco.size.y, absf(lato.z) * spessa + absf(dentro.z) * 0.1)
	for y in [-1.0, 1.0]:
		_scatola(orizz, mezzo + Vector3.UP * (buco.size.y * 0.5 + spessa * 0.5) * y, _mat_legno_scuro, g)
	for x in [-1.0, 0.0, 1.0]:
		var v := vert if x != 0.0 else vert * Vector3(0.6, 1, 0.6)
		_scatola(v, mezzo + lato * (buco.size.x * 0.5 + spessa * 0.5) * x, _mat_legno_scuro, g)
	_scatola(orizz * Vector3(1, 0.6, 1), mezzo, _mat_legno_scuro, g)
	_scatola(orizz * Vector3(1, 0.8, 2.6), mezzo - Vector3.UP * (buco.size.y * 0.5 + spessa) + dentro * 0.08, _mat_legno, g)  # davanzale


var _pareti_dietro := {}
var _pareti_pezzi := {}


func aggiorna_pareti(camera_pos: Vector3) -> void:
	## Le pareti tra la camera e il cavallo restano solo come ombra (la luce della finestra non cambia).
	for nome in _pareti:
		var p: Array = _pareti[nome]
		var dietro: bool = camera_pos.dot(p[1]) < float(p[2]) + 0.15
		if _pareti_dietro.get(nome) == dietro:
			continue  # niente da cambiare: si tocca la parete solo quando la camera passa dall'altra parte
		_pareti_dietro[nome] = dietro
		if not _pareti_pezzi.has(nome):
			_pareti_pezzi[nome] = (p[0] as Node3D).find_children("*", "GeometryInstance3D", true, false)
		for mi in _pareti_pezzi[nome]:
			if mi is Label3D:
				(mi as Label3D).visible = not dietro
				continue
			var gi := mi as GeometryInstance3D
			if gi.name == "Assi":
				gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if dietro else GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			else:
				gi.visible = not dietro


func nome_targa(testo: String) -> void:
	_targa.text = testo


# ---------------------------------------------------------------- mangiatoia, secchio, attrezzi

func _mangiatoia() -> void:
	var g := Node3D.new()
	g.name = "Mangiatoia"
	g.position = MANGIATOIA
	g.rotation.y = PI * 0.5
	add_child(g)
	var l := 1.1
	var p := 0.55
	var h := 0.42
	_scatola(Vector3(l, 0.05, p), Vector3(0, 0.1, 0), _mat_legno, g)
	for s in [-1.0, 1.0]:
		_scatola(Vector3(l + 0.08, h, 0.05), Vector3(0, h * 0.5, p * 0.5 * s), _mat_legno, g)
		_scatola(Vector3(0.05, h, p), Vector3(l * 0.5 * s, h * 0.5, 0), _mat_legno, g)
		_scatola(Vector3(0.08, h + 0.04, 0.08), Vector3((l * 0.5 + 0.02) * s, (h + 0.04) * 0.5, p * 0.5), _mat_legno_scuro, g)
	_contenuto = Node3D.new()
	_contenuto.name = "Contenuto"
	_contenuto.position = Vector3(0, 0.13, 0)
	g.add_child(_contenuto)


func _secchio() -> void:
	var g := Node3D.new()
	g.name = "Secchio"
	g.position = SECCHIO
	add_child(g)
	var ferro := Cinghie3D.materiale(Color(0.30, 0.42, 0.50), 0.4, true, 0.55)
	var s := _cilindro(0.19, 0.15, 0.36, Vector3(0, 0.18, 0), ferro, g)
	(s.mesh as CylinderMesh).cap_top = false
	_cilindro(0.192, 0.192, 0.02, Vector3(0, 0.355, 0), Cinghie3D.materiale(FERRO, 0.35, false, 0.7), g)
	_acqua = _cilindro(0.17, 0.17, 0.01, Vector3(0, 0.3, 0), Cinghie3D.materiale(ACQUA, 0.08, false, 0.1), g)
	var st := Cinghie3D.nuovo()
	var manico: Array[Vector3] = []
	for k in 11:
		var a := PI * k / 10.0
		manico.append(Vector3(cos(a) * 0.19, 0.36 + sin(a) * 0.17, 0))
	Cinghie3D.tubo(st, manico, 0.007, 5)
	g.add_child(Cinghie3D.istanza(st, Cinghie3D.materiale(FERRO, 0.35, false, 0.7)))


func livello_acqua(frazione: float, animato: bool = false) -> void:
	var y := lerpf(0.05, 0.33, clampf(frazione, 0.0, 1.0))
	if animato and is_inside_tree():
		create_tween().tween_property(_acqua, "position:y", y, 0.8).set_trans(Tween.TRANS_SINE)
	else:
		_acqua.position.y = y


func _attrezzi() -> void:
	# balla di fieno con due spaghi
	var balla := _scatola(Vector3(0.95, 0.45, 0.5), Vector3(2.25, 0.225, 2.7), _paglia(false))
	balla.rotation.y = 0.25
	for k in [-0.22, 0.22]:
		_scatola(Vector3(0.02, 0.46, 0.51), Vector3(k, 0, 0), Cinghie3D.materiale(Color(0.55, 0.20, 0.14), 0.8), balla)
	var est: Node3D = _pareti.est[0]
	var ovest: Node3D = _pareti.ovest[0]
	# forca appoggiata alla parete ovest
	var forca := Node3D.new()
	forca.position = Vector3(-2.8, 0.0, 1.9)
	forca.rotation = Vector3(0, 0, deg_to_rad(-12))
	ovest.add_child(forca)
	_cilindro(0.018, 0.018, 1.45, Vector3(0, 0.95, 0), _mat_legno, forca)
	_scatola(Vector3(0.05, 0.03, 0.26), Vector3(0, 0.2, 0), Cinghie3D.materiale(FERRO, 0.4, false, 0.7), forca)
	for k in 4:
		_cilindro(0.006, 0.006, 0.2, Vector3(0, 0.1, -0.11 + k * 0.073), Cinghie3D.materiale(FERRO, 0.4, false, 0.7), forca)
	# mensola con brusca, striglia e nettapiedi
	var mensola := _scatola(Vector3(0.22, 0.04, 0.9), Vector3(2.88, 1.25, -0.4), _mat_legno_scuro, est)
	var brusca := _scatola(Vector3(0.09, 0.05, 0.2), Vector3(-0.02, 0.05, -0.25), _mat_legno, mensola)
	_scatola(Vector3(0.08, 0.025, 0.18), Vector3(0, -0.035, 0), Cinghie3D.materiale(Color(0.18, 0.15, 0.12), 0.9), brusca)
	_cilindro(0.06, 0.06, 0.03, Vector3(0, 0.035, 0.05), Cinghie3D.materiale(Color(0.62, 0.15, 0.13), 0.6), mensola)
	_scatola(Vector3(0.03, 0.02, 0.16), Vector3(0, 0.03, 0.3), Cinghie3D.materiale(Color(0.20, 0.40, 0.30), 0.5), mensola)
	# lanterna appesa (la luce è la OmniLight)
	var vetro := StandardMaterial3D.new()
	vetro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vetro.albedo_color = Color(1.0, 0.82, 0.5)
	_cilindro(0.07, 0.07, 0.16, Vector3(-2.7, 2.05, -0.6), vetro, ovest)
	_cilindro(0.02, 0.09, 0.06, Vector3(-2.7, 2.16, -0.6), Cinghie3D.materiale(Color(0.12, 0.11, 0.10), 0.5, false, 0.6), ovest)
	_scatola(Vector3(0.36, 0.03, 0.03), Vector3(-2.82, 2.2, -0.6), Cinghie3D.materiale(Color(0.12, 0.11, 0.10), 0.5, false, 0.6), ovest)


# ---------------------------------------------------------------- cibo

func riempi(cibo: String) -> void:
	## Mette il cibo nella mangiatoia (fieno, avena, carote, mele, zollette).
	if _tw_svuota and _tw_svuota.is_valid():
		_tw_svuota.kill()  # il pasto di prima non deve far sparire il cibo nuovo
	for f in _contenuto.get_children():
		f.queue_free()
	_contenuto.scale = Vector3.ONE
	var rng := RandomNumberGenerator.new()  # grafica
	rng.seed = hash(cibo)
	match cibo:
		"fieno":
			var mucchio := MeshInstance3D.new()
			var sf := SphereMesh.new()
			sf.radius = 0.42
			sf.height = 0.32
			sf.radial_segments = 10
			sf.rings = 5
			mucchio.mesh = sf
			mucchio.position.y = 0.06
			mucchio.material_override = _paglia(false)
			_contenuto.add_child(mucchio)
			_steli(rng)
		"avena":
			var a := _cilindro(0.38, 0.42, 0.08, Vector3(0, 0.04, 0), Cinghie3D.materiale(Color(0.80, 0.68, 0.45), 0.9), _contenuto)
			a.scale.z = 0.95
		"carote":
			for k in 5:
				var c := _cilindro(0.0, 0.03, 0.2, Vector3(rng.randf_range(-0.3, 0.3), 0.04, rng.randf_range(-0.12, 0.12)),
					Cinghie3D.materiale(Color(0.92, 0.45, 0.12), 0.6), _contenuto)
				c.rotation = Vector3(PI * 0.5, rng.randf_range(0.0, TAU), 0)
		"mele":
			for k in 4:
				var s := MeshInstance3D.new()
				var m := SphereMesh.new()
				m.radius = 0.045
				m.height = 0.085
				m.radial_segments = 10
				m.rings = 6
				s.mesh = m
				s.position = Vector3(rng.randf_range(-0.3, 0.3), 0.045, rng.randf_range(-0.12, 0.12))
				s.material_override = Cinghie3D.materiale(Color(0.75, 0.12, 0.10).lerp(Color(0.85, 0.7, 0.2), rng.randf() * 0.3), 0.35)
				_contenuto.add_child(s)
		"zollette":
			for k in 4:
				var z := _scatola(Vector3(0.035, 0.035, 0.035), Vector3(rng.randf_range(-0.2, 0.2), 0.02, rng.randf_range(-0.1, 0.1)),
					Cinghie3D.materiale(Color(0.97, 0.96, 0.93), 0.7), _contenuto)
				z.rotation.y = rng.randf_range(0.0, PI)


func _steli(rng: RandomNumberGenerator) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var b := BoxMesh.new()
	b.size = Vector3(0.28, 0.008, 0.012)
	mm.mesh = b
	mm.instance_count = 70
	for k in mm.instance_count:
		var t := Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0, TAU), rng.randf_range(-0.4, 0.4))),
			Vector3(rng.randf_range(-0.42, 0.42), rng.randf_range(0.05, 0.2), rng.randf_range(-0.2, 0.2)))
		mm.set_instance_transform(k, t)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Cinghie3D.materiale(Color(0.82, 0.70, 0.42), 0.9)
	_contenuto.add_child(mmi)


var _tw_svuota: Tween


func svuota(durata: float) -> void:
	## Il cibo cala mentre il cavallo mangia.
	if not is_inside_tree():
		return
	if _tw_svuota and _tw_svuota.is_valid():
		_tw_svuota.kill()
	_tw_svuota = create_tween()
	var tw := _tw_svuota
	tw.tween_property(_contenuto, "scale", Vector3(0.9, 0.15, 0.9), durata).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		for f in _contenuto.get_children():
			f.queue_free())


func punto_mangiatoia() -> Vector3:
	return to_global(MANGIATOIA + Vector3(0, 0.2, 0))


func punto_secchio() -> Vector3:
	return to_global(SECCHIO + Vector3(0, 0.3, 0))


func zona(origine: Vector3, direzione: Vector3) -> String:
	## "mangiatoia", "secchio" o "" (sfere attorno agli oggetti).
	var dir := direzione.normalized()
	for coppia in [["mangiatoia", punto_mangiatoia(), 0.6], ["secchio", punto_secchio(), 0.32]]:
		var oc: Vector3 = origine - coppia[1]
		var b := oc.dot(dir)
		var r: float = coppia[2]
		if b * b - (oc.length_squared() - r * r) >= 0.0 and b < 0.0:
			return coppia[0]
	return ""
