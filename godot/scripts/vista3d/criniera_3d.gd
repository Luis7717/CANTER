class_name Criniera3D
extends Node3D
## Criniera, ciuffo e coda a ciocche al posto del blocco piatto del modello. Si mette come figlio di un Cavallo3D
## (dopo il suo _ready):   c3.add_child(Criniera3D.new())
##
## Le ciocche sono una mesh "skinnata" sulle stesse ossa del cavallo (pesi copiati dal vecchio blocco dei crini), così
## seguono collo, testa e coda in ogni animazione; due molle (criniera e coda) danno il ritardo e l'ondeggiare quando il
## cavallo si muove nel mondo o cambia andatura. Colore = mantello.crini (lavati, argentati, grigi compresi); nel tobiano
## alcune ciocche vicino al garrese e nella coda sono bianche. La superficie "crini" del modello viene nascosta.

const SHADER := preload("res://shaders/crini.gdshader")

const CIOCCHE_CRINIERA := 48
const CIOCCHE_CIUFFO := 6
const CIOCCHE_CODA := 36
const PASSI_CRINIERA := 6
const PASSI_CODA := 10
const INIZIO_CRINIERA := -0.48   # z del garrese (metri, locali del cavallo)
const FINE_CRINIERA := -1.16     # z della nuca
const LATO_CRINIERA := 1.0       # +X = lato destro del cavallo: la criniera cade a destra, come si usa
const FONDO_CODA := 0.56         # metri da terra: la punta della coda arriva poco sotto il garretto
const BIANCO_TOBIANO := 0.45

## Molle: rigidità, smorzamento, spostamento massimo delle punte (metri).
const MOLLA := {"criniera": [70.0, 11.0, 0.07], "coda": [26.0, 5.0, 0.32]}
## Ondeggiare alla punta (metri) per andatura.
const ONDEGGIO := {"fermo": 0.006, "mangia": 0.006, "testa_bassa": 0.006, "passo": 0.014, "trotto": 0.028, "galoppo": 0.045}
const FREQUENZA := {"fermo": 1.1, "mangia": 1.1, "testa_bassa": 1.1, "passo": 2.0, "trotto": 3.4, "galoppo": 4.2}

static var _mesh_cache: ArrayMesh = null

var _c3: Node3D
var _scheletro: Skeleton3D
var _mi: MeshInstance3D
var _mat: ShaderMaterial
var _mantello: Dictionary = {}
var _ancore := {}    ## gruppo → Node3D che segue l'osso
var _molle := {}     ## gruppo → [posizione, velocità]


func _ready() -> void:
	_c3 = get_parent() as Node3D
	if _c3 == null or not _c3.has_method("attacco"):
		push_warning("Criniera3D: va messa dentro un Cavallo3D")
		return
	if not _c3.is_node_ready():
		await _c3.ready
	var mi := FormaCavallo.mesh(_c3)
	var sk := FormaCavallo.scheletro(_c3)
	_scheletro = sk
	_nascondi_blocco(mi)
	if _mesh_cache == null:
		_mesh_cache = _costruisci(_c3)
	_mi = MeshInstance3D.new()
	_mi.name = "Ciocche"
	_mi.mesh = _mesh_cache
	_mi.skin = mi.skin
	_mi.extra_cull_margin = 1.0
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mi.material_override = _mat
	sk.add_child(_mi)
	_mi.skeleton = _mi.get_path_to(sk)
	_ancore.criniera = _ancora("Neck2", Vector3(0.0, 1.86, -0.86))
	_ancore.coda = _ancora("Tail4", Vector3(0.0, 1.0, 1.0))
	_colora()


func _ancora(osso: String, dove: Vector3) -> Node3D:
	var n := Node3D.new()
	FormaCavallo.riposo(_c3, osso).add_child(n)
	n.position = dove
	return n


func _nascondi_blocco(mi: MeshInstance3D) -> void:
	var idx := MeshCavallo.parti().find("crini")
	if idx < 0:
		return
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded;\nvoid vertex() { POSITION = vec4(2.0, 2.0, 2.0, 1.0); }\n"
	var m := ShaderMaterial.new()
	m.shader = sh
	mi.set_surface_override_material(idx, m)


func _colora() -> void:
	_mantello = _c3.mantello
	if _mantello.is_empty():
		return
	_mat.set_shader_parameter("colore", _mantello.get("crini", Color.BLACK))
	_mat.set_shader_parameter("bianco", BIANCO_TOBIANO if bool(_mantello.get("tobiano", false)) else 0.0)
	_mat.set_shader_parameter("seme", float(int(_c3.cavallo.get("id", 0)) % 97))


func _process(delta: float) -> void:
	if _mat == null:
		return
	if not is_same(_c3.mantello, _mantello):
		_colora()
	var dt := minf(delta, 1.0 / 30.0)
	var inv := _scheletro.global_transform.basis.inverse()
	for gruppo in _ancore:
		var off := _molla(gruppo, dt)
		_mat.set_shader_parameter("spinta_" + gruppo, inv * off)
	_mat.set_shader_parameter("lato", inv * _c3.global_transform.basis.x.normalized())
	var a := String(_c3.get("andatura_attuale"))
	_mat.set_shader_parameter("ondeggio", float(ONDEGGIO.get(a, 0.01)))
	_mat.set_shader_parameter("frequenza", float(FREQUENZA.get(a, 1.4)))


func _molla(gruppo: String, dt: float) -> Vector3:
	## Una massa che insegue l'ancora: torna il ritardo (metri, mondo), limitato.
	var a: Vector3 = (_ancore[gruppo] as Node3D).global_position
	var par: Array = MOLLA[gruppo]
	if not _molle.has(gruppo):
		_molle[gruppo] = [a, Vector3.ZERO]
	var st: Array = _molle[gruppo]
	var v: Vector3 = st[1] + ((a - st[0]) * float(par[0]) - st[1] * float(par[1])) * dt
	var p: Vector3 = st[0] + v * dt
	var off := (p - a).limit_length(float(par[2]))
	_molle[gruppo] = [a + off, v]
	return off


# ---------------------------------------------------------------- costruzione della mesh (una volta sola)

static func _costruisci(c3: Node3D) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2207  # forma delle ciocche: grafica, uguale per tutti i cavalli
	var dati := {"pos": PackedVector3Array(), "nor": PackedVector3Array(), "col": PackedColorArray(),
		"ossa": PackedInt32Array(), "pesi": PackedFloat32Array(), "idx": PackedInt32Array()}
	var cresta := _cresta(c3)
	_criniera(c3, rng, cresta, dati)
	_ciuffo(c3, rng, cresta, dati)
	_coda(c3, rng, dati)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var verso_mesh := FormaCavallo.da_scheletro(c3).affine_inverse()
	var base := verso_mesh.basis.orthonormalized()
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	for i in dati.pos.size():
		pos.append(verso_mesh * dati.pos[i])
		nor.append((base * dati.nor[i]).normalized())
	a[Mesh.ARRAY_VERTEX] = pos
	a[Mesh.ARRAY_NORMAL] = nor
	a[Mesh.ARRAY_COLOR] = dati.col
	a[Mesh.ARRAY_BONES] = dati.ossa
	a[Mesh.ARRAY_WEIGHTS] = dati.pesi
	a[Mesh.ARRAY_INDEX] = dati.idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


static func _cresta(c3: Node3D) -> Array[Vector2]:
	## Tre punti (z, y) della linea superiore del collo: garrese (dal corpo), metà collo e nuca (a metà del vecchio
	## blocco dei crini, che sta sopra il collo: lì sotto il corpo è aperto). In mezzo una parabola liscia.
	var crini := FormaCavallo.vertici(c3, "crini")
	var corpo := FormaCavallo.vertici(c3, "corpo")
	var garrese := 0.0
	for p in corpo.pos:
		if absf(p.x) < 0.08 and absf(p.z - INIZIO_CRINIERA) < 0.04:
			garrese = maxf(garrese, p.y)
	var punti: Array[Vector2] = [Vector2(INIZIO_CRINIERA, garrese)]
	for z in [-0.85, FINE_CRINIERA]:
		var somma := 0.0
		var quanti := 0
		for p in crini.pos:
			if p.z < 0.3 and absf(p.z - z) < 0.08:
				somma += p.y
				quanti += 1
		punti.append(Vector2(z, somma / maxi(quanti, 1)))
	return punti


static func _y_cresta(cresta: Array[Vector2], z: float) -> float:
	# parabola per i tre punti (Lagrange)
	var a := cresta[0]
	var b := cresta[1]
	var c := cresta[2]
	return a.y * (z - b.x) * (z - c.x) / ((a.x - b.x) * (a.x - c.x)) \
		+ b.y * (z - a.x) * (z - c.x) / ((b.x - a.x) * (b.x - c.x)) \
		+ c.y * (z - a.x) * (z - b.x) / ((c.x - a.x) * (c.x - b.x))


static func _criniera(c3: Node3D, rng: RandomNumberGenerator, cresta: Array[Vector2], dati: Dictionary) -> void:
	# base: una striscia di crini lungo la cresta (copre l'apertura del collo dove stava il vecchio blocco)
	var base: Array[Vector3] = []
	for k in 13:
		var z := lerpf(INIZIO_CRINIERA + 0.02, FINE_CRINIERA - 0.02, float(k) / 12.0)
		base.append(Vector3(0.012, _y_cresta(cresta, z) - 0.004, z))
	_ciocca(c3, base, Vector3.RIGHT, 0.085, 0.012, 0.0, 0.5, 0.0, dati, false, false)
	for i in CIOCCHE_CRINIERA:
		var u := (float(i) + rng.randf_range(-0.35, 0.35)) / float(CIOCCHE_CRINIERA - 1)
		u = clampf(u, 0.0, 1.0)
		var z := lerpf(INIZIO_CRINIERA, FINE_CRINIERA, u)
		var lato := LATO_CRINIERA
		var radice := Vector3(lato * 0.01, _y_cresta(cresta, z) - 0.002, z)
		var lungo := rng.randf_range(0.20, 0.26) * lerpf(1.0, 0.8, u) * lerpf(0.45, 1.0, smoothstep(0.0, 0.18, u))
		var dir := Vector3(lato * 0.95, 0.12, 0.08).normalized()
		var verso := Vector3(lato * 0.1, -1.0, 0.14).normalized()
		var punti: Array[Vector3] = [radice]
		var p := radice
		for k in PASSI_CRINIERA:
			dir = dir.lerp(verso, 0.5).normalized()
			p = FormaCavallo.fuori_dal_corpo(c3, p + dir * lungo / PASSI_CRINIERA, 0.010 + 0.002 * k)
			punti.append(p)
		# larga lungo il collo (tangente della cresta), così le ciocche vicine si sovrappongono senza scalini
		var pendenza := (_y_cresta(cresta, z - 0.02) - _y_cresta(cresta, z + 0.02)) / 0.04
		var lungo_collo := Vector3(0, -pendenza, 1).normalized()
		var largo := rng.randf_range(0.045, 0.06)
		_ciocca(c3, punti, lungo_collo, largo, 0.008, 0.0, rng.randf(), 1.0 if z > -0.78 else 0.0, dati, true)


static func _ciuffo(c3: Node3D, rng: RandomNumberGenerator, cresta: Array[Vector2], dati: Dictionary) -> void:
	## Il ciuffo: dalla nuca, tra le orecchie, scende in avanti sulla fronte seguendone il profilo.
	var profilo := _profilo_fronte(c3)
	for i in CIOCCHE_CIUFFO:
		var x := lerpf(-0.03, 0.03, float(i) / (CIOCCHE_CIUFFO - 1)) + rng.randf_range(-0.005, 0.005)
		var lungo := rng.randf_range(0.15, 0.20)
		var punti: Array[Vector3] = []
		for k in PASSI_CRINIERA + 1:
			var z := FINE_CRINIERA - 0.03 - lungo * float(k) / PASSI_CRINIERA
			var y := _su_profilo(profilo, z) + 0.012 + 0.006 * float(k) / PASSI_CRINIERA
			if k == 0:
				y = maxf(y, _y_cresta(cresta, FINE_CRINIERA) - 0.01)
			punti.append(Vector3(x * (1.0 + 0.8 * float(k) / PASSI_CRINIERA), y, z))
		_ciocca(c3, punti, Vector3(1, 0, 0), rng.randf_range(0.024, 0.032), 0.009, 0.0, rng.randf(), 0.0, dati, true)


static func _profilo_fronte(c3: Node3D) -> Dictionary:
	## Linea superiore della testa al centro (z in centimetri → y): fronte e nasale, senza le orecchie.
	var out := {}
	for parte in ["corpo", "fronte", "faccia"]:
		for p in FormaCavallo.vertici(c3, parte).pos:
			# vicino alla nuca il centro della testa è aperto (c'era il vecchio ciuffo): via i punti della gola
			if absf(p.x) < 0.045 and p.z < -1.1 and (p.z < -1.45 or p.y > 1.95):
				var zc := int(round(p.z * 100.0))
				out[zc] = maxf(float(out.get(zc, 0.0)), p.y)
	return out


static func _su_profilo(profilo: Dictionary, z: float) -> float:
	## Interpola tra le due misure più vicine (davanti e dietro).
	var zc := z * 100.0
	var prima := Vector2(-INF, 0.0)
	var dopo := Vector2(INF, 0.0)
	for k in profilo:
		var kf := float(k)
		if kf <= zc and kf > prima.x:
			prima = Vector2(kf, profilo[k])
		if kf >= zc and kf < dopo.x:
			dopo = Vector2(kf, profilo[k])
	if prima.x == -INF:
		return dopo.y
	if dopo.x == INF or dopo.x == prima.x:
		return prima.y
	return lerpf(prima.y, dopo.y, (zc - prima.x) / (dopo.x - prima.x))


static func _linea_coda(c3: Node3D) -> Array[Vector3]:
	## Le ossa della coda a riposo (da Tail1 alla punta) più un tratto fino a FONDO_CODA.
	var sk := FormaCavallo.scheletro(c3)
	var t := FormaCavallo.da_scheletro(c3)
	var linea: Array[Vector3] = []
	for n in range(1, 8):
		linea.append(t * sk.get_bone_global_rest(sk.find_bone("Tail%d" % n)).origin)
	var ultimo: Vector3 = linea[-1]
	linea.append(Vector3(ultimo.x, FONDO_CODA, ultimo.z + 0.05))
	return linea


static func _sulla_linea(linea: Array[Vector3], s: float) -> Array:
	## Punto e direzione a una frazione s (0..1) della lunghezza.
	var lunghezze: Array[float] = []
	var tot := 0.0
	for i in linea.size() - 1:
		var l := linea[i].distance_to(linea[i + 1])
		lunghezze.append(l)
		tot += l
	var resto := clampf(s, 0.0, 1.0) * tot
	for i in lunghezze.size():
		if resto <= lunghezze[i] or i == lunghezze.size() - 1:
			var f := clampf(resto / maxf(lunghezze[i], 0.0001), 0.0, 1.0)
			return [linea[i].lerp(linea[i + 1], f), (linea[i + 1] - linea[i]).normalized()]
		resto -= lunghezze[i]
	return [linea[-1], Vector3.DOWN]


static func _coda(c3: Node3D, rng: RandomNumberGenerator, dati: Dictionary) -> void:
	var linea := _linea_coda(c3)
	for i in CIOCCHE_CODA:
		var s0 := rng.randf_range(0.0, 0.3)
		var fi := rng.randf_range(-1.9, 1.9)
		var fine := 1.0 - rng.randf_range(0.0, 0.10)
		var allarga := rng.randf_range(0.04, 0.09)
		var punti: Array[Vector3] = []
		for k in PASSI_CODA + 1:
			var f := float(k) / PASSI_CODA
			var s := lerpf(s0, fine, f)
			var ld := _sulla_linea(linea, s)
			var tang: Vector3 = ld[1]
			var nrm := tang.cross(Vector3.RIGHT).normalized()
			var radiale := (nrm * cos(fi) + Vector3.RIGHT * sin(fi)).normalized()
			var r := 0.04 + allarga * f * (1.0 - 0.35 * f)
			punti.append(ld[0] + radiale * r)
		_ciocca(c3, punti, Vector3.ZERO, rng.randf_range(0.04, 0.055), 0.02, 1.0, rng.randf(), 1.0, dati)


static func _ciocca(c3: Node3D, punti: Array[Vector3], piatto: Vector3, largo: float, spesso: float, coda: float,
		caso: float, zona_bianca: float, dati: Dictionary, pesi_radice: bool = false, ondeggia: bool = true) -> void:
	## Un "nastro spesso" (sezione a rombo) lungo i punti, che si assottiglia in punta. `piatto`: direzione in cui la
	## ciocca è larga (ZERO = di lato rispetto al centro della coda).
	var crini := FormaCavallo.vertici(c3, "crini")
	var filtro := func(q: Vector3) -> bool: return (q.z > 0.3) == (coda > 0.5)
	var primo: int = dati.pos.size()
	var n := punti.size()
	for k in n:
		var t := float(k) / float(n - 1)
		var tang := (punti[mini(k + 1, n - 1)] - punti[maxi(k - 1, 0)]).normalized()
		var lato := piatto
		if lato == Vector3.ZERO:
			lato = Vector3.RIGHT if absf(punti[k].x) < 0.01 else Vector3(signf(punti[k].x), 0, 0)
			lato = (lato - Vector3(0, 0, 1) * 0.0).normalized()
		lato = (lato - tang * lato.dot(tang)).normalized()
		var su := tang.cross(lato).normalized()
		var w := largo * (1.0 - 0.82 * t * t) * (0.85 + 0.3 * sin(t * PI))
		var h := spesso * (1.0 - 0.7 * t)
		var vi := FormaCavallo.vicino(c3, "crini", punti[0 if pesi_radice else k], filtro)
		var col := Color(t if ondeggia else 0.0, coda, caso, zona_bianca)
		for j in 4:
			var dir: Vector3 = [lato, su, -lato, -su][j]
			var misura: float = w if j % 2 == 0 else h
			dati.pos.append(punti[k] + dir * misura)
			dati.nor.append(dir)
			dati.col.append(col)
			for b in 4:
				dati.ossa.append(crini.ossa[vi * crini.k + b] if vi >= 0 else 0)
				dati.pesi.append(crini.pesi[vi * crini.k + b] if vi >= 0 else (1.0 if b == 0 else 0.0))
	for k in n - 1:
		for j in 4:
			var a: int = primo + k * 4 + j
			var b: int = primo + k * 4 + (j + 1) % 4
			var c: int = primo + (k + 1) * 4 + (j + 1) % 4
			var d: int = primo + (k + 1) * 4 + j
			_triangolo(dati, a, b, c)
			_triangolo(dati, a, c, d)


static func _triangolo(dati: Dictionary, a: int, b: int, c: int) -> void:
	# Godot vuole le facce davanti in senso orario viste da fuori: controlla con la normale media
	var pa: Vector3 = dati.pos[a]
	var n: Vector3 = dati.nor[a] + dati.nor[b] + dati.nor[c]
	if (dati.pos[b] - pa).cross(dati.pos[c] - pa).dot(n) > 0.0:
		dati.idx.append_array([a, c, b])
	else:
		dati.idx.append_array([a, b, c])
