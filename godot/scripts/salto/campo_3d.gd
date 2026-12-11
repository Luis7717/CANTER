class_name SaltoCampo3D
extends Node3D
## Il campo di gara in 3D: cielo, sole (ombre solo vicino), nebbia leggera, sabbia rastrellata con la linea battuta,
## steccato bianco, siepi fiorite, tribune col pubblico, alberi intorno, partenza e arrivo, ostacoli.
## Pubblico, paletti, siepi, fiori e alberi sono MultiMesh (un disegno per tipo): pochi triangoli per l'iPhone.
##
## Uso: var c := SaltoCampo3D.new(); add_child(c); var ostacoli := c.costruisci(tracciato, percorso, zona, finestre)
## (si richiama per il barrage: rifà la scena del giro).

const MARGINE := 9.0             ## metri tra la linea e lo steccato
const MISURA_MIN := Vector2(18.0, 14.0)
const SABBIA := Color(0.86, 0.75, 0.58)
const SABBIA_LINEA := Color(0.76, 0.64, 0.47)
const ERBA := Color(0.42, 0.56, 0.30)
const BIANCO := Color(0.95, 0.94, 0.90)
const SIEPE := Color(0.22, 0.40, 0.22)
const FIORI := [Color(0.85, 0.20, 0.25), Color(0.98, 0.85, 0.30), Color(0.95, 0.95, 0.95), Color(0.75, 0.40, 0.80),
	Color(0.98, 0.55, 0.25)]
const MAGLIE := [Color(0.80, 0.25, 0.20), Color(0.20, 0.35, 0.65), Color(0.95, 0.95, 0.92), Color(0.25, 0.25, 0.28),
	Color(0.90, 0.70, 0.25), Color(0.35, 0.55, 0.35), Color(0.60, 0.35, 0.55), Color(0.55, 0.75, 0.85)]
const PELLE := [Color(0.95, 0.80, 0.68), Color(0.80, 0.60, 0.45), Color(0.55, 0.38, 0.27), Color(0.92, 0.75, 0.60)]
const TRIBUNA_LUNGA := 42.0
const FILE := 5
const POSTO := 0.62
const PIENO := 0.72              ## quota di posti occupati
const ALBERI := 70
const PASSO_PALETTI := 2.5
const OMBRE_FINO_A := 32.0       ## metri: oltre niente ombre (renderer Mobile)

var _arena: Node3D
var _rng := RandomNumberGenerator.new()   # solo per la grafica (pubblico, alberi): fisso, così le foto si somigliano


func _ready() -> void:
	_cielo_e_sole()


func costruisci(tr: Dictionary, perc: Dictionary, zona: bool, fin: Dictionary) -> Array:
	## Rifà sabbia, steccato, tribune e ostacoli per il giro (percorso base o barrage). Torna gli ostacoli 3D.
	if _arena:
		_arena.queue_free()
	_arena = Node3D.new()
	_arena.name = "Arena"
	add_child(_arena)
	_rng.seed = 2024
	var c: Vector2 = tr.centro
	var m := Vector2(maxf(float(tr.mezza.x) + MARGINE, MISURA_MIN.x), maxf(float(tr.mezza.y) + MARGINE, MISURA_MIN.y))
	_terreno(c, m)
	_linea_battuta(tr, perc)
	_steccato(c, m)
	_siepi(c, m)
	_tribune(c, m)
	_alberi(c, m)
	_traguardo(tr, 0.0, "PARTENZA")
	_traguardo(tr, float(perc.arrivo), "ARRIVO")
	var out := []
	for el in perc.elementi:
		var o := SaltoOstacolo3D.new()
		var ps := SaltoTracciato.posa(tr, float(el.x))
		o.transform = trasforma(ps.pos, float(ps.phi))
		_arena.add_child(o)
		o.imposta(el, zona, fin)
		out.append(o)
	return out


static func trasforma(p: Vector2, phi: float, y: float = 0.0) -> Transform3D:
	## Dal piano del tracciato al mondo: posizione (x, z) e direzione φ; avanti = −Z locale (come Cavallo3D).
	var f := SaltoTracciato.avanti(phi)
	return Transform3D(Basis(Vector3.UP, atan2(-f.x, -f.y)), Vector3(p.x, y, p.y))


# ---------------------------------------------------------------- cielo e luce

func _cielo_e_sole() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var cielo := ProceduralSkyMaterial.new()
	cielo.sky_top_color = Color(0.36, 0.56, 0.82)
	cielo.sky_horizon_color = Color(0.78, 0.85, 0.90)
	cielo.ground_horizon_color = Color(0.70, 0.74, 0.66)
	cielo.ground_bottom_color = Color(0.35, 0.42, 0.28)
	cielo.sun_angle_max = 20.0
	var sky := Sky.new()
	sky.sky_material = cielo
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color(0.78, 0.84, 0.90)
	e.fog_density = 0.006
	e.fog_sky_affect = 0.0
	env.environment = e
	add_child(env)
	var sole := DirectionalLight3D.new()
	sole.light_color = Color(1.0, 0.95, 0.86)
	sole.light_energy = 1.2
	sole.rotation_degrees = Vector3(-48, -35, 0)
	sole.shadow_enabled = true
	sole.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sole.directional_shadow_max_distance = OMBRE_FINO_A
	add_child(sole)


# ---------------------------------------------------------------- terreno

func _terreno(c: Vector2, m: Vector2) -> void:
	var erba := MeshInstance3D.new()
	var pe := PlaneMesh.new()
	pe.size = Vector2(500, 500)
	erba.mesh = pe
	erba.position = Vector3(c.x, -0.02, c.y)
	erba.material_override = _opaco(ERBA, 1.0)
	erba.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arena.add_child(erba)
	var sabbia := MeshInstance3D.new()
	var ps := PlaneMesh.new()
	ps.size = m * 2.0
	sabbia.mesh = ps
	sabbia.position = Vector3(c.x, 0.0, c.y)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _texture_sabbia()
	mat.uv1_scale = Vector3(m.x * 2.0 / 4.0, m.y * 2.0 / 4.0, 1.0)
	mat.roughness = 1.0
	sabbia.material_override = mat
	sabbia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arena.add_child(sabbia)


func _texture_sabbia() -> ImageTexture:
	## Sabbia rastrellata: righe leggere e granelli (4 m per ripetizione).
	var n := 64
	var img := Image.create(n, n, true, Image.FORMAT_RGB8)
	for y in n:
		var riga := 0.04 * sin(float(y) / float(n) * TAU * 10.0)
		for x in n:
			var k := 1.0 + riga + _rng.randf_range(-0.035, 0.035)
			img.set_pixel(x, y, Color(SABBIA.r * k, SABBIA.g * k, SABBIA.b * k))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _linea_battuta(tr: Dictionary, perc: Dictionary) -> void:
	## La linea del percorso sulla sabbia, un po' più scura (dove passano tutti i cavalli): aiuta a tenerla.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := -6.0
	var fine := float(perc.arrivo) + 4.0
	var passo := 1.0
	while s < fine:
		var a := SaltoTracciato.posa(tr, s)
		var b := SaltoTracciato.posa(tr, s + passo)
		var da := SaltoTracciato.destra(float(a.phi)) * 0.55
		var db := SaltoTracciato.destra(float(b.phi)) * 0.55
		var pa: Vector2 = a.pos
		var pb: Vector2 = b.pos
		var q := [pa - da, pa + da, pb + db, pb - db]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(q[i].x, 0.003, q[i].y))
		s += passo
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := _opaco(SABBIA_LINEA, 1.0)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arena.add_child(mi)


# ---------------------------------------------------------------- steccato, siepi, alberi

func _steccato(c: Vector2, m: Vector2) -> void:
	for lato: float in [-1.0, 1.0]:
		for h in [0.55, 1.0]:
			_box(Vector3(m.x * 2.0, 0.08, 0.05), Vector3(c.x, h, c.y + m.y * lato), BIANCO)
			_box(Vector3(0.05, 0.08, m.y * 2.0), Vector3(c.x + m.x * lato, h, c.y), BIANCO)
	var punti: Array[Transform3D] = []
	for x in range(int(m.x * 2.0 / PASSO_PALETTI) + 1):
		for lato: float in [-1.0, 1.0]:
			punti.append(Transform3D(Basis(), Vector3(c.x - m.x + x * PASSO_PALETTI, 0.6, c.y + m.y * lato)))
	for z in range(int(m.y * 2.0 / PASSO_PALETTI) + 1):
		for lato: float in [-1.0, 1.0]:
			punti.append(Transform3D(Basis(), Vector3(c.x + m.x * lato, 0.6, c.y - m.y + z * PASSO_PALETTI)))
	var b := BoxMesh.new()
	b.size = Vector3(0.1, 1.2, 0.1)
	_multi(b, punti, [], _opaco(BIANCO, 0.7), false)


func _siepi(c: Vector2, m: Vector2) -> void:
	## Siepi basse appena dentro lo steccato, a tratti, con fiori sopra.
	var siepi: Array[Transform3D] = []
	var fiori: Array[Transform3D] = []
	var colori: Array[Color] = []
	var giri := [[Vector2(-m.x, -m.y + 0.8), Vector2(m.x, -m.y + 0.8)], [Vector2(-m.x, m.y - 0.8), Vector2(m.x, m.y - 0.8)],
		[Vector2(-m.x + 0.8, -m.y), Vector2(-m.x + 0.8, m.y)], [Vector2(m.x - 0.8, -m.y), Vector2(m.x - 0.8, m.y)]]
	for g in giri:
		var a: Vector2 = c + g[0]
		var b: Vector2 = c + g[1]
		var lungo := a.distance_to(b)
		var dir := (b - a) / lungo
		var ang := atan2(-dir.y, dir.x)
		var t := 3.0
		while t < lungo - 3.0:
			if _rng.randf() < 0.6:
				var p := a + dir * t
				siepi.append(Transform3D(Basis(Vector3.UP, ang), Vector3(p.x, 0.3, p.y)))
				for k in 4:
					var q := p + dir * _rng.randf_range(-0.8, 0.8)
					fiori.append(Transform3D(Basis(), Vector3(q.x + _rng.randf_range(-0.15, 0.15), 0.65, q.y + _rng.randf_range(-0.15, 0.15))))
					colori.append(FIORI[_rng.randi() % FIORI.size()])
			t += 2.2
	var bs := BoxMesh.new()
	bs.size = Vector3(2.0, 0.6, 0.7)
	_multi(bs, siepi, [], _opaco(SIEPE, 1.0), true)
	var sf := SphereMesh.new()
	sf.radius = 0.16
	sf.height = 0.24
	sf.radial_segments = 5
	sf.rings = 2
	_multi(sf, fiori, colori, _opaco(Color.WHITE, 0.9, true), false)


func _alberi(c: Vector2, m: Vector2) -> void:
	var chiome: Array[Transform3D] = []
	var colori: Array[Color] = []
	for i in ALBERI:
		var ang := float(i) / ALBERI * TAU + _rng.randf_range(-0.04, 0.04)
		var dir := Vector2(cos(ang), sin(ang))
		# sul bordo di un rettangolo più grande del campo
		var k := minf((m.x + 16.0) / maxf(absf(dir.x), 0.001), (m.y + 16.0) / maxf(absf(dir.y), 0.001))
		var p := c + dir * (k + _rng.randf_range(0.0, 14.0))
		var s := _rng.randf_range(0.8, 1.5)
		chiome.append(Transform3D(Basis().scaled(Vector3(s, s * _rng.randf_range(0.9, 1.4), s)), Vector3(p.x, 3.0 * s, p.y)))
		colori.append(Color(0.20, 0.36, 0.20).lerp(Color(0.32, 0.46, 0.24), _rng.randf()))
	var cono := CylinderMesh.new()
	cono.top_radius = 0.0
	cono.bottom_radius = 2.0
	cono.height = 6.0
	cono.radial_segments = 7
	cono.rings = 0
	_multi(cono, chiome, colori, _opaco(Color.WHITE, 1.0, true), false)


# ---------------------------------------------------------------- tribune e pubblico

func _tribune(c: Vector2, m: Vector2) -> void:
	## Due tribune sui lati lunghi (fuori dallo steccato) e il pubblico seduto sui gradoni.
	var lungo_x := m.x >= m.y
	var corpi: Array[Transform3D] = []
	var teste: Array[Transform3D] = []
	var maglie: Array[Color] = []
	var pelli: Array[Color] = []
	for lato: float in [-1.0, 1.0]:
		var lunghezza := minf(TRIBUNA_LUNGA, (m.x if lungo_x else m.y) * 1.6)
		var asse := Vector3(1, 0, 0) if lungo_x else Vector3(0, 0, 1)
		var fuori := Vector3(0, 0, lato) if lungo_x else Vector3(lato, 0, 0)
		var bordo := (m.y if lungo_x else m.x) + 2.5
		var base := Vector3(c.x, 0, c.y) + fuori * bordo
		var ang := 0.0 if lungo_x else PI * 0.5
		for f in FILE:
			var y := 0.35 + f * 0.45
			var centro := base + fuori * (f * 0.85 + 0.4)
			var gradone := _box(Vector3(lunghezza, y, 0.85), centro + Vector3(0, y * 0.5, 0), Color(0.84, 0.82, 0.78).darkened(0.05 * (f % 2)))
			gradone.rotation.y = ang
			var n := int(lunghezza / POSTO)
			for i in n:
				if _rng.randf() > PIENO:
					continue
				var p := centro + asse * (-lunghezza * 0.5 + (i + 0.5) * POSTO) + Vector3(0, y, 0)
				corpi.append(Transform3D(Basis(Vector3.UP, ang), p + Vector3(0, 0.3, 0)))
				teste.append(Transform3D(Basis(Vector3.UP, ang), p + Vector3(0, 0.72, 0)))
				maglie.append(MAGLIE[_rng.randi() % MAGLIE.size()])
				pelli.append(PELLE[_rng.randi() % PELLE.size()])
		# schienale e tettoia verde
		var dietro := base + fuori * (FILE * 0.85 + 0.5)
		var muro := _box(Vector3(lunghezza, 3.4, 0.2), dietro + Vector3(0, 1.7, 0), Color(0.78, 0.76, 0.72))
		muro.rotation.y = ang
		var tetto := _box(Vector3(lunghezza + 1.0, 0.15, FILE * 0.85 + 1.6), base + fuori * (FILE * 0.85 * 0.5 + 0.2) + Vector3(0, 4.3, 0), Color(0.20, 0.36, 0.27))
		tetto.rotation.y = ang
	var corpo := BoxMesh.new()
	corpo.size = Vector3(0.44, 0.6, 0.3)
	_multi(corpo, corpi, maglie, _opaco(Color.WHITE, 0.9, true), false)
	var testa := BoxMesh.new()
	testa.size = Vector3(0.22, 0.24, 0.22)
	_multi(testa, teste, pelli, _opaco(Color.WHITE, 0.9, true), false)


# ---------------------------------------------------------------- partenza e arrivo

func _traguardo(tr: Dictionary, s: float, testo: String) -> void:
	## Due paletti con le bandiere (rossa a destra, bianca a sinistra) e un cartello.
	var ps := SaltoTracciato.posa(tr, s)
	var nodo := Node3D.new()
	nodo.transform = trasforma(ps.pos, float(ps.phi))
	_arena.add_child(nodo)
	for lato: float in [-1.0, 1.0]:
		var palo := _mesh(_box_mesh(Vector3(0.08, 1.6, 0.08)), BIANCO)
		palo.position = Vector3(3.0 * lato, 0.8, 0)
		nodo.add_child(palo)
		var bandiera := _mesh(_box_mesh(Vector3(0.02, 0.3, 0.45)), SaltoOstacolo3D.ROSSO_BANDIERA if lato > 0.0 else BIANCO)
		bandiera.position = Vector3(3.0 * lato, 1.45, -0.24)
		nodo.add_child(bandiera)
	var l := Label3D.new()
	l.double_sided = false   # da dietro non si legge al contrario
	l.text = testo
	l.font_size = 64
	l.pixel_size = 0.006
	l.modulate = Color(0.95, 0.93, 0.88)
	l.outline_modulate = Color(0.15, 0.12, 0.1)
	l.outline_size = 12
	l.position = Vector3(3.0, 1.95, 0)
	nodo.add_child(l)


# ---------------------------------------------------------------- aiuti

func _box(misura: Vector3, pos: Vector3, colore: Color) -> MeshInstance3D:
	var mi := _mesh(_box_mesh(misura), colore)
	mi.position = pos
	_arena.add_child(mi)
	return mi


static func _box_mesh(misura: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = misura
	return b


func _mesh(m: Mesh, colore: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _opaco(colore, 0.85)
	return mi


func _multi(mesh: Mesh, trasf: Array[Transform3D], colori: Array, mat: Material, ombre: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colori.is_empty()
	mm.mesh = mesh
	mm.instance_count = trasf.size()
	for i in trasf.size():
		mm.set_instance_transform(i, trasf[i])
		if mm.use_colors:
			mm.set_instance_color(i, colori[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombre else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arena.add_child(mi)


static func _opaco(colore: Color, ruvido: float, colori_istanza: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colore
	m.roughness = ruvido
	m.vertex_color_use_as_albedo = colori_istanza
	return m
