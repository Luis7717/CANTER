class_name MeshCavallo
extends RefCounted
## Prepara la mesh del cavallo 3D (modello CC0 di Quaternius, assets/cavallo/cavallo.glb):
## - smussa le pieghe del low-poly (vertici saldati e normali medie), senza toccare ossa e pesi, quindi le animazioni restano;
## - salva in CUSTOM0 la posizione "a riposo" di ogni vertice (×1000, cioè in "unità modello"), che lo shader del
##   mantello usa per disegnare calze, lista, riga mulina, pezzature e macchie attaccate al corpo anche quando si muove.
##
## Unità modello (posizione a riposo ×1000): x = lato (+ sinistra del cavallo, −7..7), y = lunghezza (testa verso −34,
## coda verso +22), z = altezza (0 zoccoli, ~48 punta delle orecchie). Le stesse costanti sono nello shader.

const SCALA_RIPOSO := 1000.0

## Superfici del modello (nome del materiale originale) → parte del mantello.
const PARTI := {
	"Main": "corpo", "Main_Dark": "faccia", "Main_Light": "fronte", "Muzzle": "muso",
	"Hair": "crini", "Hooves": "zoccoli", "Eye_Black": "occhio", "Eye_White": "occhio_bianco",
}

static var _cache: ArrayMesh = null
static var _parti_cache: Array[String] = []


static func smussata(originale: ArrayMesh) -> ArrayMesh:
	## La mesh smussata (calcolata una volta sola e poi condivisa da tutti i cavalli).
	if _cache == null:
		_cache = _costruisci(originale)
	return _cache


static func parti() -> Array[String]:
	## Parte del mantello di ogni superficie della mesh smussata (stesso ordine delle superfici).
	return _parti_cache


static func _costruisci(originale: ArrayMesh) -> ArrayMesh:
	var nuova := ArrayMesh.new()
	_parti_cache.clear()
	for s in originale.get_surface_count():
		var mat := originale.surface_get_material(s)
		var nome := mat.resource_name if mat else ""
		_parti_cache.append(String(PARTI.get(nome, "corpo")))
		_superficie(originale.surface_get_arrays(s), nuova)
		nuova.surface_set_material(nuova.get_surface_count() - 1, mat)
	return nuova


static func _superficie(a: Array, dest: ArrayMesh) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if idx.is_empty():
		idx = PackedInt32Array(range(v.size()))
	var ossa = a[Mesh.ARRAY_BONES]
	var pesi = a[Mesh.ARRAY_WEIGHTS]
	var k := 4
	if pesi != null and v.size() > 0 and pesi.size() == v.size() * 8:
		k = 8
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if k == 8:
		st.set_skin_weight_count(SurfaceTool.SKIN_8_WEIGHTS)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for i in idx:
		var p: Vector3 = v[i]
		var r := p * SCALA_RIPOSO
		st.set_custom(0, Color(r.x, r.y, r.z, 0.0))
		if ossa != null and pesi != null:
			var b := PackedInt32Array()
			var w := PackedFloat32Array()
			for j in k:
				b.append(int(ossa[i * k + j]))
				w.append(float(pesi[i * k + j]))
			st.set_bones(b)
			st.set_weights(w)
		st.set_smooth_group(0)
		st.add_vertex(p)
	st.index()             # salda i vertici uguali: spariscono gli spigoli delle facce
	st.generate_normals()  # normali medie: superficie liscia
	st.commit(dest)
