extends RefCounted
## Forme del fantino 3D (le usa Fantino3D): tubi a sezione ellittica con normali morbide (busto, gambe, braccia,
## stivali, coda di cavallo), ellissoidi e calotte condivise, barrette tra due punti. Misure in metri.
## Nessuno stato: solo funzioni statiche e tre mesh di base condivise da tutte le figure.

const SEGMENTI := 14
const SEGMENTI_SFERA := 16
const ANELLI_SFERA := 9

static var _sfera: SphereMesh
static var _calotta: SphereMesh
static var _cilindro: CylinderMesh


static func tubo(sezioni: Array, segmenti: int = SEGMENTI) -> ArrayMesh:
	## sezioni: Vector4(y, raggio_x, raggio_z, spostamento_z), dal basso verso l'alto. Chiuso sopra e sotto.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in sezioni.size() - 1:
		for k in segmenti:
			var a0 := TAU * k / segmenti
			var a1 := TAU * (k + 1) / segmenti
			var giro := [[i, a0], [i, a1], [i + 1, a1], [i, a0], [i + 1, a1], [i + 1, a0]]
			for v in giro:
				st.set_normal(_normale(sezioni, v[0], v[1]))
				st.add_vertex(_punto(sezioni[v[0]], v[1]))
	_tappo(st, sezioni[0], segmenti, -1.0)
	_tappo(st, sezioni[sezioni.size() - 1], segmenti, 1.0)
	return st.commit()


static func _punto(s: Vector4, a: float) -> Vector3:
	return Vector3(s.y * cos(a), s.x, s.z * sin(a) + s.w)


static func _normale(sezioni: Array, i: int, a: float) -> Vector3:
	# normale dell'ellisse più la pendenza del tubo (raggio medio che cresce o cala lungo y)
	var s: Vector4 = sezioni[i]
	var prima: Vector4 = sezioni[maxi(i - 1, 0)]
	var dopo: Vector4 = sezioni[mini(i + 1, sezioni.size() - 1)]
	var dy := dopo.x - prima.x
	var pendenza := 0.0 if absf(dy) < 0.0001 else ((dopo.y + dopo.z) - (prima.y + prima.z)) * 0.5 / dy
	var piana := Vector3(cos(a) / maxf(s.y, 0.001), 0.0, sin(a) / maxf(s.z, 0.001)).normalized()
	return (piana + Vector3(0.0, -pendenza, 0.0)).normalized()


static func _tappo(st: SurfaceTool, s: Vector4, segmenti: int, verso: float) -> void:
	var centro := Vector3(0.0, s.x, s.w)
	for k in segmenti:
		var p0 := _punto(s, TAU * k / segmenti)
		var p1 := _punto(s, TAU * (k + 1) / segmenti)
		var giro := [centro, p0, p1] if verso > 0.0 else [centro, p1, p0]
		for p in giro:
			st.set_normal(Vector3(0.0, verso, 0.0))
			st.add_vertex(p)


static func sfera() -> SphereMesh:
	## Sfera di raggio 1 (la scala del MeshInstance3D la rende un ellissoide).
	if _sfera == null:
		_sfera = SphereMesh.new()
		_sfera.radius = 1.0
		_sfera.height = 2.0
		_sfera.radial_segments = SEGMENTI_SFERA
		_sfera.rings = ANELLI_SFERA
	return _sfera


static func calotta() -> SphereMesh:
	## Mezza sfera di raggio 1, aperta in basso (capelli, casco).
	if _calotta == null:
		_calotta = SphereMesh.new()
		_calotta.radius = 1.0
		_calotta.height = 1.0
		_calotta.is_hemisphere = true
		_calotta.radial_segments = SEGMENTI_SFERA + 4
		_calotta.rings = ANELLI_SFERA - 2
	return _calotta


static func cilindro() -> CylinderMesh:
	## Cilindro di raggio 1 e altezza 1 centrato nell'origine (cinghie, barrette).
	if _cilindro == null:
		_cilindro = CylinderMesh.new()
		_cilindro.top_radius = 1.0
		_cilindro.bottom_radius = 1.0
		_cilindro.height = 1.0
		_cilindro.radial_segments = 8
		_cilindro.rings = 1
	return _cilindro


static func trasformazione_barra(da: Vector3, a: Vector3, raggio: float) -> Transform3D:
	## Mette cilindro() tra due punti con lo spessore dato.
	var dir := a - da
	var lung := maxf(dir.length(), 0.0001)
	var rot := Basis(Quaternion(Vector3.UP, dir / lung))
	return Transform3D(rot * Basis.from_scale(Vector3(raggio, lung, raggio)), (da + a) * 0.5)


static func davanti(raggi: Vector3, x: float, y: float) -> float:
	## z della faccia anteriore (verso −Z) di un ellissoide con questi raggi, nel punto (x, y).
	var q := 1.0 - pow(x / raggi.x, 2.0) - pow(y / raggi.y, 2.0)
	return -raggi.z * sqrt(maxf(q, 0.0))


static func triangoli(nodo: Node) -> int:
	## Triangoli disegnati da tutte le mesh visibili sotto `nodo` (per tenere d'occhio le prestazioni).
	var n := 0
	for mi in nodo.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).is_visible_in_tree() or not nodo.is_inside_tree():
			n += (mi as MeshInstance3D).mesh.get_faces().size() / 3
	return n
