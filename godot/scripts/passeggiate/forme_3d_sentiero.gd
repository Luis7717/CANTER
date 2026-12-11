class_name Forme3DSentiero
extends RefCounted
## Mesh low-poly smussate dei sentieri, costruite nel codice con i colori nei vertici (un solo materiale):
## alberi, conifere, felci, erba, canne, rocce, fiori e gli oggetti da raccogliere. Usate dalle MultiMesh di
## MondoSentiero e dagli eventi della passeggiata. Pochi triangoli: l'iPhone deve stare sotto i 60k in vista.

const CORTECCIA := Color(0.33, 0.24, 0.17)
const CORTECCIA_CHIARA := Color(0.55, 0.50, 0.44)

static var _mat_pieno: StandardMaterial3D
static var _mat_doppio: StandardMaterial3D
static var _mat_metallo: StandardMaterial3D
static var _ico_cache := {}


static func materiale() -> StandardMaterial3D:
	## Colore dai vertici (e dalle istanze delle MultiMesh), opaco.
	if _mat_pieno == null:
		_mat_pieno = StandardMaterial3D.new()
		_mat_pieno.vertex_color_use_as_albedo = true
		_mat_pieno.vertex_color_is_srgb = true
		_mat_pieno.roughness = 0.92
	return _mat_pieno


static func materiale_doppio() -> StandardMaterial3D:
	## Come materiale() ma visibile da entrambe le facce (foglie, fili d'erba, vele).
	if _mat_doppio == null:
		_mat_doppio = materiale().duplicate()
		_mat_doppio.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mat_doppio


static func materiale_metallo() -> StandardMaterial3D:
	if _mat_metallo == null:
		_mat_metallo = materiale().duplicate()
		_mat_metallo.metallic = 0.75
		_mat_metallo.roughness = 0.35
		_mat_metallo.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mat_metallo


static func nuova() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func finisci(st: SurfaceTool, liscia := true, mat: Material = null) -> ArrayMesh:
	## liscia: vertici condivisi e normali smussate; altrimenti facce piatte (rocce, cime).
	if liscia:
		st.index()
	st.generate_normals()
	st.set_material(mat if mat else materiale())
	return st.commit()


static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color = ca, cc: Color = ca) -> void:
	# ordine antiorario visto dalla faccia (Godot: faccia frontale in senso orario visto dalla camera → b e c scambiati)
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cc)
	st.add_vertex(c)
	st.set_color(cb)
	st.add_vertex(b)


static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cc: Color = ca) -> void:
	## a-b in basso, d-c in alto (a, b, c, d in senso antiorario visti dalla faccia).
	tri(st, a, b, c, ca, ca, cc)
	tri(st, a, c, d, ca, cc, cc)


# ---------------------------------------------------------------- primitive

static func _icosaedro(sud: int) -> Array:
	## [vertici unitari, facce (Vector3i)], suddiviso `sud` volte. In cache.
	if _ico_cache.has(sud):
		return _ico_cache[sud]
	var t := (1.0 + sqrt(5.0)) / 2.0
	var v: Array[Vector3] = []
	for p in [[-1, t, 0], [1, t, 0], [-1, -t, 0], [1, -t, 0], [0, -1, t], [0, 1, t], [0, -1, -t], [0, 1, -t],
			[t, 0, -1], [t, 0, 1], [-t, 0, -1], [-t, 0, 1]]:
		v.append(Vector3(p[0], p[1], p[2]).normalized())
	var f: Array[Vector3i] = []
	for q in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2],
			[10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11],
			[6, 2, 10], [8, 6, 7], [9, 8, 1]]:
		f.append(Vector3i(q[0], q[1], q[2]))
	for k in sud:
		var medi := {}
		var nf: Array[Vector3i] = []
		for fa in f:
			var m := [_medio(v, medi, fa.x, fa.y), _medio(v, medi, fa.y, fa.z), _medio(v, medi, fa.z, fa.x)]
			nf.append(Vector3i(fa.x, m[0], m[2]))
			nf.append(Vector3i(fa.y, m[1], m[0]))
			nf.append(Vector3i(fa.z, m[2], m[1]))
			nf.append(Vector3i(m[0], m[1], m[2]))
		f = nf
	_ico_cache[sud] = [v, f]
	return _ico_cache[sud]


static func _medio(v: Array[Vector3], medi: Dictionary, a: int, b: int) -> int:
	var chiave := Vector2i(mini(a, b), maxi(a, b))
	if medi.has(chiave):
		return medi[chiave]
	v.append(((v[a] + v[b]) * 0.5).normalized())
	medi[chiave] = v.size() - 1
	return v.size() - 1


static func blob(st: SurfaceTool, centro: Vector3, raggio: Vector3, alto: Color, basso: Color, sud: int,
		rng: RandomNumberGenerator, irregolare := 0.16) -> void:
	## Una "palla" irregolare (chioma, roccia, cespuglio) col colore che sfuma dal basso all'alto.
	var ico := _icosaedro(sud)
	var vv: Array[Vector3] = ico[0]
	var spinte := []
	for p in vv:
		spinte.append(1.0 + rng.randf_range(-irregolare, irregolare))
	for fa: Vector3i in ico[1]:
		var p := []
		var c := []
		for i in [fa.x, fa.y, fa.z]:
			var u: Vector3 = vv[i]
			p.append(centro + u * raggio * float(spinte[i]))
			c.append(basso.lerp(alto, clampf(u.y * 0.5 + 0.5, 0.0, 1.0)))
		tri(st, p[0], p[1], p[2], c[0], c[1], c[2])


static func cilindro(st: SurfaceTool, base: Vector3, cima: Vector3, r0: float, r1: float, lati: int, c0: Color,
		c1: Color = c0, tappo := false) -> void:
	var asse := (cima - base).normalized()
	var u := asse.cross(Vector3.FORWARD if absf(asse.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var w := asse.cross(u)
	for i in lati:
		var a0 := TAU * i / lati
		var a1 := TAU * (i + 1) / lati
		var d0 := u * cos(a0) + w * sin(a0)
		var d1 := u * cos(a1) + w * sin(a1)
		quad(st, base + d0 * r0, base + d1 * r0, cima + d1 * r1, cima + d0 * r1, c0, c1)
		if tappo:
			tri(st, cima, cima + d0 * r1, cima + d1 * r1, c1)


static func disco(st: SurfaceTool, centro: Vector3, normale: Vector3, r: float, lati: int, c: Color) -> void:
	var u := normale.cross(Vector3.UP if absf(normale.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := normale.cross(u)
	for i in lati:
		var a0 := TAU * i / lati
		var a1 := TAU * (i + 1) / lati
		tri(st, centro, centro + (u * cos(a1) + w * sin(a1)) * r, centro + (u * cos(a0) + w * sin(a0)) * r, c)


static func cono(st: SurfaceTool, base: Vector3, altezza: float, r: float, lati: int, c0: Color, c1: Color,
		rng: RandomNumberGenerator = null) -> void:
	var cima := base + Vector3.UP * altezza
	for i in lati:
		var a0 := TAU * i / lati
		var a1 := TAU * (i + 1) / lati
		var j0 := 1.0 if rng == null else rng.randf_range(0.85, 1.12)
		var p0 := base + Vector3(cos(a0), 0, sin(a0)) * r * j0
		var p1 := base + Vector3(cos(a1), 0, sin(a1)) * r * (j0 if i == lati - 1 or rng == null else 1.0)
		tri(st, p1, p0, cima, c0, c0, c1)
		tri(st, p0, p1, base + Vector3.UP * altezza * 0.08, c0.darkened(0.25))


static func lama(st: SurfaceTool, base: Vector3, dir: Vector3, larghezza: float, altezza: float, c0: Color, c1: Color,
		segmenti := 1, piega := 0.0) -> void:
	## Una foglia/filo d'erba: striscia che si stringe in punta e si piega verso `dir`.
	var lato := dir.cross(Vector3.UP).normalized() * larghezza * 0.5
	var prev_a := base - lato
	var prev_b := base + lato
	for k in segmenti:
		var t := float(k + 1) / segmenti
		var centro := base + Vector3.UP * altezza * t + dir * (piega * t * t + altezza * 0.15 * t)
		var col := c0.lerp(c1, t)
		var col_p := c0.lerp(c1, float(k) / segmenti)
		if k == segmenti - 1:
			tri(st, prev_a, prev_b, centro, col_p, col_p, col)
		else:
			var l := lato * (1.0 - t * 0.6)
			quad(st, prev_a, prev_b, centro + l, centro - l, col_p, col)
			prev_a = centro - l
			prev_b = centro + l


# ---------------------------------------------------------------- vegetazione (per MultiMesh)

static func latifoglia(rng: RandomNumberGenerator, foglia: Color, alto := 5.4) -> ArrayMesh:
	## Faggio/quercia: tronco alto e chioma ampia (circa 120 triangoli).
	var st := nuova()
	cilindro(st, Vector3.ZERO, Vector3(0.15, alto, 0.05), 0.34, 0.2, 6, CORTECCIA, CORTECCIA.lightened(0.1))
	cilindro(st, Vector3(0.1, alto * 0.7, 0), Vector3(1.3, alto * 1.0, 0.3), 0.12, 0.07, 4, CORTECCIA)
	blob(st, Vector3(0.1, alto + 1.8, 0.0), Vector3(2.9, 2.3, 2.8), foglia.lightened(0.18), foglia.darkened(0.35), 1, rng)
	blob(st, Vector3(1.4, alto + 0.6, 0.5), Vector3(1.8, 1.4, 1.7), foglia.lightened(0.08), foglia.darkened(0.4), 0, rng)
	return finisci(st)


static func conifera(rng: RandomNumberGenerator, ago: Color) -> ArrayMesh:
	## Abete: tre coni sovrapposti (circa 70 triangoli).
	var st := nuova()
	cilindro(st, Vector3.ZERO, Vector3(0, 1.4, 0), 0.24, 0.18, 5, CORTECCIA)
	var y := 1.0
	var r := 2.1
	var h := 3.6
	for i in 3:
		cono(st, Vector3(0, y, 0), h, r, 7, ago.darkened(0.3), ago.lightened(0.12 * i), rng)
		y += h * 0.48
		r *= 0.74
		h *= 0.82
	return finisci(st, false)


static func felce(rng: RandomNumberGenerator, verde: Color) -> ArrayMesh:
	var st := nuova()
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf_range(-0.3, 0.3)
		var dir := Vector3(cos(a), 0, sin(a))
		lama(st, Vector3.ZERO, dir, 0.32, 0.55, verde.darkened(0.35), verde.lightened(0.15), 2, 0.55)
	return finisci(st, true, materiale_doppio())


static func ciuffo(rng: RandomNumberGenerator, c0: Color, c1: Color, fili := 5, alto := 0.45) -> ArrayMesh:
	var st := nuova()
	for i in fili:
		var a := TAU * i / float(fili) + rng.randf_range(-0.4, 0.4)
		var dir := Vector3(cos(a), 0, sin(a))
		lama(st, dir * 0.05, dir, 0.07, alto * rng.randf_range(0.7, 1.2), c0, c1, 1, 0.12)
	return finisci(st, false, materiale_doppio())


static func canne(rng: RandomNumberGenerator) -> ArrayMesh:
	var st := nuova()
	for i in 6:
		var p := Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))
		var dir := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized()
		lama(st, p, dir, 0.06, rng.randf_range(1.6, 2.4), Color(0.36, 0.42, 0.20), Color(0.72, 0.68, 0.42), 2, 0.25)
		if i % 2 == 0:  # pannocchia
			cilindro(st, p + Vector3.UP * 1.5, p + Vector3.UP * 1.8, 0.04, 0.04, 4, Color(0.36, 0.22, 0.12))
	return finisci(st, false, materiale_doppio())


static func fiori(rng: RandomNumberGenerator, colori: Array) -> ArrayMesh:
	## Un ciuffo di fiori di prato: steli e corolle a croce, colori diversi.
	var st := nuova()
	for i in colori.size():
		var p := Vector3(rng.randf_range(-0.25, 0.25), 0, rng.randf_range(-0.25, 0.25))
		var h := rng.randf_range(0.25, 0.45)
		lama(st, p, Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU), 0.03, h, Color(0.25, 0.4, 0.15), Color(0.3, 0.5, 0.2))
		var c: Color = colori[i]
		var top := p + Vector3.UP * h
		for k in 2:
			var d := Vector3(0.07, 0, 0).rotated(Vector3.UP, PI * 0.5 * k + 0.3)
			quad(st, top - d + Vector3(0, -0.02, 0), top + d + Vector3(0, -0.02, 0), top + d + Vector3(0, 0.05, 0),
				top - d + Vector3(0, 0.05, 0), c, c.lightened(0.2))
	return finisci(st, false, materiale_doppio())


static func roccia(rng: RandomNumberGenerator, colore: Color, schiacciata := 0.6) -> ArrayMesh:
	var st := nuova()
	blob(st, Vector3(0, 0.35 * schiacciata, 0), Vector3(1.0, schiacciata, 0.85), colore.lightened(0.12),
		colore.darkened(0.3), 0, rng, 0.28)
	return finisci(st, false)


static func cespuglio(rng: RandomNumberGenerator, foglia: Color) -> ArrayMesh:
	var st := nuova()
	blob(st, Vector3(0, 0.55, 0), Vector3(1.0, 0.7, 0.9), foglia.lightened(0.12), foglia.darkened(0.35), 0, rng)
	blob(st, Vector3(0.6, 0.4, 0.3), Vector3(0.6, 0.5, 0.6), foglia.lightened(0.06), foglia.darkened(0.4), 0, rng)
	return finisci(st)


static func paletto() -> ArrayMesh:
	var st := nuova()
	cilindro(st, Vector3.ZERO, Vector3(0, 1.1, 0), 0.06, 0.05, 5, Color(0.55, 0.47, 0.38), Color(0.66, 0.6, 0.52), true)
	return finisci(st, false)


static func cima(rng: RandomNumberGenerator, roccia_c: Color, neve: Color) -> ArrayMesh:
	## Montagna lontana: un cono irregolare con la neve in cima (alto 1, raggio 1: si scala).
	var st := nuova()
	var lati := 9
	var cima_p := Vector3(rng.randf_range(-0.1, 0.1), 1.0, 0)
	var spalla := []
	for i in lati:
		var a := TAU * i / lati
		spalla.append(Vector3(cos(a) * 0.5, rng.randf_range(0.48, 0.62), sin(a) * 0.5))
	for i in lati:
		var a0 := TAU * i / lati
		var a1 := TAU * (i + 1) / lati
		var b0 := Vector3(cos(a0), 0, sin(a0)) * rng.randf_range(0.9, 1.1)
		var b1 := Vector3(cos(a1), 0, sin(a1))
		var s0: Vector3 = spalla[i]
		var s1: Vector3 = spalla[(i + 1) % lati]
		quad(st, b1, b0, s0, s1, roccia_c.darkened(0.2), roccia_c.lerp(neve, 0.35))
		tri(st, s1, s0, cima_p, neve.darkened(0.05), neve.darkened(0.05), neve)
	return finisci(st, false)


# ---------------------------------------------------------------- oggetti da raccogliere

static func oggetto(tipo: String, rng: RandomNumberGenerator, sid := "") -> ArrayMesh:
	var st := nuova()
	match tipo:
		"mela":
			blob(st, Vector3.ZERO, Vector3(0.17, 0.15, 0.17), Color(0.92, 0.22, 0.16), Color(0.62, 0.08, 0.06), 1, rng, 0.03)
			cilindro(st, Vector3(0, 0.12, 0), Vector3(0.02, 0.22, 0), 0.012, 0.01, 4, Color(0.3, 0.2, 0.1))
			lama(st, Vector3(0.02, 0.19, 0), Vector3.RIGHT, 0.07, 0.1, Color(0.25, 0.5, 0.15), Color(0.35, 0.6, 0.2))
		"carota":
			cilindro(st, Vector3(0, -0.22, 0), Vector3(0, 0.14, 0), 0.012, 0.07, 6, Color(0.88, 0.42, 0.08),
				Color(0.98, 0.55, 0.15), true)
			for i in 4:
				var d := Vector3(cos(i * 1.6), 0, sin(i * 1.6))
				lama(st, Vector3(0, 0.13, 0), d, 0.05, 0.2, Color(0.2, 0.45, 0.12), Color(0.35, 0.62, 0.2))
		"ferro":
			_ferro(st)
			return finisci(st, false, materiale_metallo())
		"fiore":
			var colore := Color(0.97, 0.95, 0.88) if sid == "spiaggia" else Color(0.72, 0.42, 0.85)
			cilindro(st, Vector3(0, -0.25, 0), Vector3(0, 0.05, 0), 0.012, 0.012, 4, Color(0.25, 0.45, 0.15))
			for i in 6:
				var d := Vector3(cos(TAU * i / 6.0), 0.35, sin(TAU * i / 6.0))
				lama(st, Vector3(0, 0.05, 0), d.normalized(), 0.09, 0.14, colore.darkened(0.1), colore.lightened(0.1))
			blob(st, Vector3(0, 0.07, 0), Vector3.ONE * 0.035, Color(0.98, 0.82, 0.2), Color(0.9, 0.65, 0.1), 0, rng, 0.0)
	return finisci(st, true, materiale_doppio())


static func _ferro(st: SurfaceTool) -> void:
	## Ferro di cavallo: un arco a U di sezione quadrata, in piedi.
	var acciaio := Color(0.62, 0.62, 0.66)
	var passi := 10
	var r := 0.16
	var s := 0.028
	for i in passi:
		var a0 := lerpf(-0.15 * PI, 1.15 * PI, float(i) / passi)
		var a1 := lerpf(-0.15 * PI, 1.15 * PI, float(i + 1) / passi)
		var c0 := Vector3(cos(a0) * r, sin(a0) * r * 1.1, 0)
		var c1 := Vector3(cos(a1) * r, sin(a1) * r * 1.1, 0)
		var n0 := c0.normalized() * s
		var n1 := c1.normalized() * s
		var z := Vector3(0, 0, s * 0.7)
		quad(st, c0 - n0 - z, c1 - n1 - z, c1 + n1 - z, c0 + n0 - z, acciaio)
		quad(st, c0 + n0 + z, c1 + n1 + z, c1 - n1 + z, c0 - n0 + z, acciaio)
		quad(st, c0 + n0 - z, c1 + n1 - z, c1 + n1 + z, c0 + n0 + z, acciaio.lightened(0.15))
		quad(st, c0 - n0 + z, c1 - n1 + z, c1 - n1 - z, c0 - n0 - z, acciaio.darkened(0.2))


static func tronco_a_terra(rng: RandomNumberGenerator) -> ArrayMesh:
	## Tronco caduto di traverso sul sentiero (lungo l'asse X), con due monconi.
	var st := nuova()
	cilindro(st, Vector3(-2.0, 0.3, 0), Vector3(2.0, 0.28, 0.1), 0.3, 0.26, 8, CORTECCIA, CORTECCIA.lightened(0.15), true)
	disco(st, Vector3(-2.0, 0.3, 0), Vector3.LEFT, 0.3, 8, CORTECCIA_CHIARA)
	cilindro(st, Vector3(-0.8, 0.45, 0), Vector3(-1.0, 0.95, -0.2), 0.08, 0.04, 4, CORTECCIA)
	cilindro(st, Vector3(0.9, 0.4, 0.05), Vector3(1.3, 0.7, 0.3), 0.07, 0.03, 4, CORTECCIA)
	blob(st, Vector3(-1.0, 1.0, -0.2), Vector3(0.3, 0.22, 0.3), Color(0.32, 0.45, 0.18), Color(0.2, 0.3, 0.1), 0, rng)
	return finisci(st, false)


static func ramo_basso(rng: RandomNumberGenerator, foglia: Color, lato: float) -> ArrayMesh:
	## Un albero a lato (laterale 4,5 · lato) col ramo che attraversa il sentiero a 2,7 m.
	var st := nuova()
	var tronco := Vector3(4.5 * lato, 0, 0)
	cilindro(st, tronco, tronco + Vector3(0, 6.0, 0), 0.32, 0.2, 6, CORTECCIA)
	var attacco := tronco + Vector3(-0.1 * lato, 3.1, 0)
	var punta := Vector3(-2.2 * lato, 2.65, 0.2)
	cilindro(st, attacco, punta, 0.13, 0.05, 5, CORTECCIA)
	for k in 3:
		var p := attacco.lerp(punta, 0.4 + 0.25 * k) + Vector3(0, 0.2, 0)
		blob(st, p, Vector3(0.65, 0.5, 0.6), foglia.lightened(0.1), foglia.darkened(0.3), 0, rng)
	blob(st, tronco + Vector3(0, 7.2, 0), Vector3(2.6, 2.0, 2.4), foglia.lightened(0.15), foglia.darkened(0.35), 1, rng)
	return finisci(st, true)


static func cartello(st: SurfaceTool) -> void:
	## Palo e due frecce di legno (sinistra e destra): i nomi li mette un Label3D.
	var legno := Color(0.50, 0.36, 0.22)
	cilindro(st, Vector3.ZERO, Vector3(0, 2.2, 0), 0.07, 0.06, 5, legno.darkened(0.2), legno, true)
	for lato: float in [-1.0, 1.0]:
		var y := 1.95 if lato < 0 else 1.6
		var x0 := 0.05 * lato
		var x1 := 1.05 * lato
		var z := 0.05
		var c := legno.lightened(0.12)
		quad(st, Vector3(x0, y - 0.14, z), Vector3(x1, y - 0.14, z), Vector3(x1, y + 0.14, z), Vector3(x0, y + 0.14, z), c)
		tri(st, Vector3(x1, y - 0.2, z), Vector3(x1 + 0.25 * lato, y, z), Vector3(x1, y + 0.2, z), c)
