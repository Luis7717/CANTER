class_name FantinoSegnaposto
extends RefCounted
## Il fantino in piedi nel box. Se c'è Fantino3D (modulo Fantino, scripts/vista3d/fantino_3d.gd) usa quello;
## altrimenti una figura semplice con i colori della scuderia (casco, giacca, pantaloni, stivali, pelle).

const FANTINO_3D := "res://scripts/vista3d/fantino_3d.gd"
const ALTEZZA := 1.68


static func crea(f: Dictionary) -> Node3D:
	var dati := Fantino.valido(f)
	if ResourceLoader.exists(FANTINO_3D):
		var vero: Node3D = load(FANTINO_3D).new()
		if vero.has_method("imposta"):
			vero.call_deferred("imposta", dati)
		return vero
	return _figura(dati)


static func _figura(f: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.name = "Fantino"
	var donna: bool = f.corpo == "donna"
	var spalle := 0.19 if donna else 0.22
	for lato in [-1.0, 1.0]:
		_pezzo(n, _capsula(0.075, 0.5), Vector3(0.1 * lato, 0.62, 0), Fantino.colore(f, "pantaloni"))   # cosce e gambe
		_pezzo(n, _capsula(0.07, 0.42), Vector3(0.1 * lato, 0.22, 0.01), Fantino.colore(f, "stivali"))   # stivali alti
		var braccio := _pezzo(n, _capsula(0.055, 0.56), Vector3((spalle + 0.04) * lato, 1.18, 0.0), Fantino.colore(f, "giacca"))
		braccio.rotation.z = deg_to_rad(8.0 * lato)
		_pezzo(n, _sfera(0.05), Vector3((spalle + 0.08) * lato, 0.9, 0.0), Fantino.colore(f, "guanti"))
	_pezzo(n, _capsula(0.13 if donna else 0.15, 0.48), Vector3(0, 0.88, 0), Fantino.colore(f, "pantaloni"))  # bacino
	var busto := _pezzo(n, _capsula(spalle, 0.62), Vector3(0, 1.22, 0), Fantino.colore(f, "giacca"))
	busto.scale = Vector3(1.0, 1.0, 0.62)
	_pezzo(n, _capsula(0.05, 0.14), Vector3(0, 1.52, 0), Fantino.colore(f, "pelle"))   # collo
	_pezzo(n, _sfera(0.105), Vector3(0, 1.62, 0), Fantino.colore(f, "pelle"))         # testa
	var casco := _pezzo(n, _sfera(0.122), Vector3(0, 1.66, 0.008), Fantino.colore(f, "casco"))
	casco.scale = Vector3(1.0, 0.82, 1.05)
	var visiera := _pezzo(n, _cilindro(0.07, 0.012), Vector3(0, 1.66, -0.11), Fantino.colore(f, "casco"))
	visiera.rotation.x = deg_to_rad(80)
	if String(Fantino.CAPELLI[int(f.capelli)]) in ["coda", "treccia", "chignon"]:
		_pezzo(n, _sfera(0.06), Vector3(0, 1.56, 0.12), Fantino.colore(f, "colore_capelli"))
	return n


static func _pezzo(padre: Node3D, mesh: Mesh, pos: Vector3, colore: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = Cinghie3D.materiale(colore, 0.75)
	padre.add_child(mi)
	return mi


static func _capsula(r: float, alto: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(alto, r * 2.0)
	c.radial_segments = 10
	c.rings = 3
	return c


static func _sfera(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	return s


static func _cilindro(r: float, alto: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = alto
	c.radial_segments = 10
	return c
