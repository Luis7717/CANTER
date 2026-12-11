class_name Cavallo3D
extends Node3D
## Cavallo 3D animato con il mantello della genetica: lo usano scuderia, gare e passeggiate.
## Guarda verso −Z (avanti di Godot), sinistra del cavallo = −X, zoccoli a y = 0, orecchie a ALTEZZA_ORECCHIE.
##
## Uso:  var c3 := Cavallo3D.new(); add_child(c3); c3.imposta(cavallo_dict); c3.andatura("galoppo")
## Andature: fermo, passo, trotto, galoppo, mangia, testa_bassa. salta() fa un salto e torna al galoppo.

signal salto_finito

const SCENA := preload("res://assets/cavallo/cavallo.glb")
const SHADER := preload("res://shaders/mantello.gdshader")

const ALTEZZA_ORECCHIE := 2.3  # metri: garrese a circa 1,5 m
## Animazione del modello e velocità dell'animazione per ogni andatura.
const ANDATURE := {
	"fermo": ["Idle", 1.0], "passo": ["Walk", 1.0], "trotto": ["Walk", 1.85], "galoppo": ["Gallop", 1.0],
	"mangia": ["Eating", 1.0], "testa_bassa": ["Idle_Headlow", 1.0],
}
## Metri al secondo per far scorrere il terreno senza che gli zoccoli scivolino (circa).
const VELOCITA := {"fermo": 0.0, "mangia": 0.0, "testa_bassa": 0.0, "passo": 1.6, "trotto": 3.6, "galoppo": 7.5}
const PARTI_SHADER := {"corpo": 0, "faccia": 1, "fronte": 2, "muso": 3, "zoccoli": 4}
const TESTA_ID := {"": 0, "stella": 1, "lista": 2, "lista larga": 3, "fiore": 4, "muso bianco": 5}
const LEOPARD_ID := {"": 0, "leopardato": 1, "coperta": 2, "fewspot": 3}
const DURATA_SALTO := 1.2

var cavallo: Dictionary = {}
var mantello: Dictionary = {}
var andatura_attuale := "fermo"
## 0..1: fango su gambe e pancia.
var sporco := 0.0:
	set(v):
		sporco = clampf(v, 0.0, 1.0)
		_per_materiali("sporco", sporco)

var _modello: Node3D
var _mesh: MeshInstance3D
var _scheletro: Skeleton3D
var _anim: AnimationPlayer
var _materiali: Array[ShaderMaterial] = []
var _crini: StandardMaterial3D
var _in_salto := false


func _ready() -> void:
	_modello = SCENA.instantiate()
	add_child(_modello)
	_mesh = _modello.find_children("*", "MeshInstance3D", true, false)[0]
	_scheletro = _modello.find_children("*", "Skeleton3D", true, false)[0]
	_anim = _modello.find_children("*", "AnimationPlayer", true, false)[0]
	_mesh.mesh = MeshCavallo.smussata(_mesh.mesh)
	_prepara_materiali()
	_scala_e_orienta()
	for a in ["Idle", "Walk", "Gallop", "Eating", "Idle_Headlow", "Idle_2"]:
		if _anim.has_animation(a):
			_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_anim.animation_finished.connect(_fine_animazione)
	if not cavallo.is_empty():
		_applica_mantello()
	andatura(andatura_attuale)


func imposta(c: Dictionary, oggi: int = -1) -> void:
	## Mantello e segni del cavallo (dizionario del salvataggio). oggi < 0 = Gioco.oggi().
	cavallo = c
	var giorno := oggi if oggi >= 0 else int(Gioco.oggi())
	mantello = Cavallo.mantello(c, giorno)
	if is_node_ready():
		_applica_mantello()


func andatura(nome: String, fusione: float = 0.25) -> void:
	if not ANDATURE.has(nome):
		push_warning("Cavallo3D: andatura sconosciuta %s" % nome)
		return
	andatura_attuale = nome
	if _anim == null or _in_salto:
		return
	var a: Array = ANDATURE[nome]
	_anim.play(String(a[0]), fusione, float(a[1]))


func salta() -> void:
	## Salto in galoppo; emette salto_finito e torna all'andatura di prima.
	if _anim == null or _in_salto:
		return
	_in_salto = true
	_anim.play("Gallop_Jump", 0.12, _anim.get_animation("Gallop_Jump").length / DURATA_SALTO)


func in_salto() -> bool:
	return _in_salto


func velocita_suolo() -> float:
	return float(VELOCITA.get(andatura_attuale, 0.0))


func attacco(osso: String) -> BoneAttachment3D:
	## Un nodo che segue l'osso (es. "Torso2" per la sella, "Head" per la testa). Creato la prima volta.
	var nome := "Attacco_" + osso.replace(".", "_")
	var gia := _scheletro.get_node_or_null(nome)
	if gia:
		return gia
	var b := BoneAttachment3D.new()
	b.name = nome
	b.bone_name = osso
	_scheletro.add_child(b)
	return b


func scala_modello() -> float:
	## Metri per unità del modello originale (utile per posizionare oggetti attaccati alle ossa).
	return _modello.scale.x


func punto(osso: String, nel_modello: Vector3, nome: String = "") -> Marker3D:
	## Un punto che segue l'osso, messo dove sta `nel_modello` (coordinate del modello originale: y in alto,
	## testa verso +z, es. bocca = PUNTO_BOCCA) con il cavallo a riposo.
	var att := attacco(osso)
	if nome != "" and att.has_node(nome):
		return att.get_node(nome)
	var m := Marker3D.new()
	if nome != "":
		m.name = nome
	att.add_child(m)
	m.transform = _locale_all_osso(osso, _modello_a_mondo(nel_modello))
	return m


func sella(visibile: bool, sottosella: Color = Color(0.16, 0.30, 0.22)) -> void:
	## Sella inglese stilizzata con sottosella colorato (i colori della scuderia del fantino).
	var att := attacco("Torso2")
	var vecchia := att.get_node_or_null("Sella")
	if vecchia:
		vecchia.queue_free()
	if not visibile:
		return
	var s := Node3D.new()
	s.name = "Sella"
	att.add_child(s)
	s.transform = _locale_all_osso("Torso2", _modello_a_mondo(PUNTO_SELLA))
	s.add_child(_pezzo(BoxMesh, Vector3(0.72, 0.035, 0.74), Vector3(0, -0.03, 0), sottosella, 0.9))      # sottosella
	s.add_child(_pezzo(BoxMesh, Vector3(0.40, 0.07, 0.50), Vector3(0, 0.03, 0.02), COLORE_CUOIO, 0.45))  # seduta
	s.add_child(_pezzo(BoxMesh, Vector3(0.34, 0.12, 0.08), Vector3(0, 0.08, -0.23), COLORE_CUOIO, 0.45)) # arcione
	s.add_child(_pezzo(BoxMesh, Vector3(0.36, 0.10, 0.07), Vector3(0, 0.07, 0.26), COLORE_CUOIO, 0.45))  # paletta
	for lato in [-1.0, 1.0]:
		s.add_child(_pezzo(BoxMesh, Vector3(0.03, 0.40, 0.26), Vector3(0.355 * lato, -0.2, -0.02), COLORE_CUOIO, 0.5))  # quartieri


const PUNTO_SELLA := Vector3(0.0, 3.46, 0.05)    # sul dorso, coordinate del modello originale
const PUNTO_BOCCA := Vector3(0.0, 3.47, 3.22)    # dove va il morso
const PUNTO_OCCHI := Vector3(0.0, 5.35, -0.12)   # occhi del fantino seduto in sella
const COLORE_CUOIO := Color(0.36, 0.21, 0.11)


func _locale_all_osso(osso: String, nel_mondo: Vector3) -> Transform3D:
	# trasformazione locale (figlio dell'attacco dell'osso) che mette un oggetto in `nel_mondo`, dritto come il cavallo
	# e in metri: l'inversa della posa dell'osso toglie anche la scala del modello.
	var posa: Transform3D = _scheletro.global_transform * _scheletro.get_bone_global_pose(_scheletro.find_bone(osso))
	return posa.affine_inverse() * Transform3D(global_transform.basis.orthonormalized(), nel_mondo)


func _modello_a_mondo(p: Vector3) -> Vector3:
	# il modello importato ha la radice ruotata/scalata: le coordinate "del modello" sono quelle del suo nodo radice
	return _modello.global_transform * p


func _pezzo(tipo, misura: Vector3, pos: Vector3, colore: Color, ruvido: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m: PrimitiveMesh = tipo.new()
	m.size = misura
	mi.mesh = m
	mi.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colore
	mat.roughness = ruvido
	mi.material_override = mat
	return mi


# ---------------------------------------------------------------- interni

func _scala_e_orienta() -> void:
	var bb: AABB = _mesh.global_transform * _mesh.mesh.get_aabb()
	var s := ALTEZZA_ORECCHIE / maxf(bb.size.y, 0.001)
	_modello.scale = Vector3.ONE * s
	_modello.rotation.y = PI  # il modello guarda verso +Z: lo giriamo verso −Z


func _prepara_materiali() -> void:
	var parti := MeshCavallo.parti()
	for i in _mesh.mesh.get_surface_count():
		var p: String = parti[i] if i < parti.size() else "corpo"
		if PARTI_SHADER.has(p):
			var m := ShaderMaterial.new()
			m.shader = SHADER
			m.set_shader_parameter("parte", PARTI_SHADER[p])
			_materiali.append(m)
			_mesh.set_surface_override_material(i, m)
		elif p == "crini":
			_crini = StandardMaterial3D.new()
			_crini.roughness = 0.75
			_crini.rim_enabled = true
			_crini.rim = 0.2
			_mesh.set_surface_override_material(i, _crini)


func _applica_mantello() -> void:
	if mantello.is_empty():
		return
	var segni: Dictionary = cavallo.get("segni", {})
	var calze: Array = segni.get("calze", [0, 0, 0, 0])
	var v := Vector4.ZERO
	for i in mini(4, calze.size()):
		v[i] = float(int(calze[i]))
	var valori := {
		"corpo": mantello.get("corpo", Color(0.45, 0.24, 0.12)), "crini": mantello.get("crini", Color.BLACK),
		"punti_neri": bool(mantello.get("punti_neri", false)), "grigio": float(mantello.get("grigio", 0.0)),
		"dun": bool(mantello.get("dun", false)), "tobiano": bool(mantello.get("tobiano", false)),
		"leopard": int(LEOPARD_ID.get(String(mantello.get("leopard", "")), 0)),
		"testa": int(TESTA_ID.get(String(segni.get("testa", "")), 0)), "calze": v,
		"seme": float(int(cavallo.get("id", 0)) % 97) * 1.37, "sporco": sporco,
	}
	for k in valori:
		_per_materiali(k, valori[k])
	if _crini:
		_crini.albedo_color = mantello.get("crini", Color.BLACK)


func _per_materiali(chiave: String, valore: Variant) -> void:
	for m in _materiali:
		m.set_shader_parameter(chiave, valore)


func _fine_animazione(nome: StringName) -> void:
	if nome == &"Gallop_Jump" and _in_salto:
		_in_salto = false
		andatura(andatura_attuale, 0.15)
		salto_finito.emit()
