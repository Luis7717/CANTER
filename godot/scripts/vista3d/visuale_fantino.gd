class_name VisualeFantino
extends Node3D
## Il cavallo con la camera agli occhi del fantino: davanti si vedono collo, orecchie e criniera, le mani con i guanti,
## le maniche della giacca e le redini fino al morso. La camera segue il dorso (molleggia con l'andatura) ma smorzata.
## Lo usano gare (salto) e passeggiate: muovono questo nodo nel mondo, la visuale fa il resto.
##
## Uso:  var v := VisualeFantino.new(); add_child(v); v.imposta(cavallo_dict, Gioco.s.fantino); v.andatura("trotto")
## Il cavallo guarda verso −Z di questo nodo. v.camera è la Camera3D attiva.

const MORBIDEZZA := 10.0         # quanto in fretta la camera insegue il dorso (più alto = più rigida)
const MOLLEGGIO := 0.55          # quota del molleggio del dorso che arriva alla camera
const INCLINAZIONE := -11.0      # gradi: si guarda un po' in basso, verso la testa del cavallo
const LARGHEZZA_REDINI := 0.011
const CEDIMENTO_REDINI := 0.05   # quanto pendono a metà

var cavallo3d: Cavallo3D
var camera: Camera3D
## −1..1: piega lo sguardo a sinistra/destra (curve, sterzate). Lo imposta il modulo.
var sguardo := 0.0
## Gradi in più verso il basso (es. durante lo stacco del salto).
var inclinazione_extra := 0.0

var _occhi: Marker3D
var _bocca: Marker3D
var _mani: Array[Node3D] = []
var _redini: MeshInstance3D
var _redini_mesh := ImmediateMesh.new()
var _riposo_occhi := Vector3.ZERO
var _camera_locale := Transform3D.IDENTITY
var _pronta := false


func _ready() -> void:
	cavallo3d = Cavallo3D.new()
	add_child(cavallo3d)
	camera = Camera3D.new()
	camera.top_level = true
	camera.fov = 82.0  # verticale (KEEP_HEIGHT): in un iPhone in verticale sono circa 45° in orizzontale
	camera.near = 0.05
	add_child(camera)
	camera.current = true
	_crea_mani()
	_redini = MeshInstance3D.new()
	_redini.mesh = _redini_mesh
	_redini.top_level = true
	var mr := StandardMaterial3D.new()
	mr.albedo_color = Cavallo3D.COLORE_CUOIO
	mr.roughness = 0.6
	mr.cull_mode = BaseMaterial3D.CULL_DISABLED
	_redini.material_override = mr
	add_child(_redini)
	_prepara.call_deferred()


func imposta(c: Dictionary, fantino: Dictionary) -> void:
	if not is_node_ready():
		await ready
	cavallo3d.imposta(c)
	var f := Fantino.valido(fantino)
	cavallo3d.sella(true, Fantino.colore(f, "sottosella"))
	cavallo3d.briglia(true)
	_colora_mani(f)


func andatura(nome: String) -> void:
	cavallo3d.andatura(nome)


func salta() -> void:
	cavallo3d.salta()


func velocita_suolo() -> float:
	return cavallo3d.velocita_suolo()


func _prepara() -> void:
	# i punti si creano dopo il primo frame del cavallo (scheletro già in posa)
	_occhi = cavallo3d.punto("Torso2", Cavallo3D.PUNTO_OCCHI, "Occhi")
	_bocca = cavallo3d.punto("Head", Cavallo3D.PUNTO_BOCCA, "Bocca")
	_riposo_occhi = to_local(_occhi.global_position)
	_camera_locale = _bersaglio_locale()
	camera.global_transform = _a_mondo(_camera_locale)
	_pronta = true


func _bersaglio_locale() -> Transform3D:
	# Nel sistema di questo nodo (che il modulo muove nel mondo): così la camera non resta indietro quando si corre.
	# Posizione: quella "a riposo" più una parte del molleggio del dorso (tutto, durante il salto: segue gli occhi in volo).
	var ora := to_local(_occhi.global_position)
	var quota := 1.0 if cavallo3d.in_salto() else MOLLEGGIO
	var base := Basis(Vector3.UP, -sguardo * 0.45) * Basis(Vector3.RIGHT, deg_to_rad(INCLINAZIONE - inclinazione_extra))
	return Transform3D(base, _riposo_occhi.lerp(ora, quota))


func _a_mondo(locale: Transform3D) -> Transform3D:
	var g := global_transform.orthonormalized()
	return g * locale


func _process(delta: float) -> void:
	if not _pronta:
		return
	var b := _bersaglio_locale()
	var t := 1.0 - exp(-MORBIDEZZA * delta)
	_camera_locale = Transform3D(_camera_locale.basis.slerp(b.basis, t).orthonormalized(),
		_camera_locale.origin.lerp(b.origin, t))
	camera.global_transform = _a_mondo(_camera_locale)
	_aggiorna_redini()


# ---------------------------------------------------------------- mani e redini

func _crea_mani() -> void:
	for lato in [-1.0, 1.0]:
		var mano := Node3D.new()
		mano.position = Vector3(0.10 * lato, -0.36, -0.68)
		camera.add_child(mano)
		# pugno chiuso sulle redini: capsula di traverso (le nocche) inclinata in avanti, più il pollice sopra
		var guanto := MeshInstance3D.new()
		var pugno := CapsuleMesh.new()
		pugno.radius = 0.024
		pugno.height = 0.085
		guanto.mesh = pugno
		guanto.rotation = Vector3(deg_to_rad(-25), deg_to_rad(18 * lato), deg_to_rad(90))
		guanto.scale = Vector3(1.0, 1.0, 1.25)
		guanto.name = "Guanto"
		mano.add_child(guanto)
		var pollice := MeshInstance3D.new()
		var cp := CapsuleMesh.new()
		cp.radius = 0.011
		cp.height = 0.045
		pollice.mesh = cp
		pollice.position = Vector3(-0.012 * lato, 0.022, -0.006)
		pollice.rotation = Vector3(deg_to_rad(-60), 0, deg_to_rad(20 * lato))
		guanto.add_child(pollice)
		var manica := MeshInstance3D.new()
		var cil := CylinderMesh.new()
		cil.top_radius = 0.034
		cil.bottom_radius = 0.046
		cil.height = 0.42
		manica.mesh = cil
		manica.name = "Manica"
		# dal polso verso il basso-dietro, fuori dallo schermo
		manica.position = Vector3(0.035 * lato, -0.12, 0.2)
		manica.rotation = Vector3(deg_to_rad(62), 0, deg_to_rad(-12 * lato))
		mano.add_child(manica)
		_mani.append(mano)


func _colora_mani(f: Dictionary) -> void:
	for mano in _mani:
		var guanto: MeshInstance3D = mano.get_node("Guanto")
		_colore_a(guanto, Fantino.colore(f, "guanti"), 0.7)
		_colore_a(guanto.get_child(0), Fantino.colore(f, "guanti"), 0.7)  # pollice
		_colore_a(mano.get_node("Manica"), Fantino.colore(f, "giacca"), 0.85)


func _colore_a(mi: MeshInstance3D, c: Color, ruvido: float) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = ruvido
	mi.material_override = m


func _aggiorna_redini() -> void:
	_redini_mesh.clear_surfaces()
	if _bocca == null:
		return
	_redini_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in _mani.size():
		var lato := -1.0 if i == 0 else 1.0
		var da: Vector3 = _mani[i].global_position
		var a: Vector3 = _bocca.global_position + global_transform.basis.x * 0.09 * lato
		_nastro(da, a)
	_redini_mesh.surface_end()


func _nastro(da: Vector3, a: Vector3) -> void:
	# una striscia piatta che pende un po' a metà
	const PASSI := 10
	var su := global_transform.basis.y
	var punti: Array[Vector3] = []
	for k in PASSI + 1:
		var t := float(k) / PASSI
		punti.append(da.lerp(a, t) - su * CEDIMENTO_REDINI * 4.0 * t * (1.0 - t))
	for k in PASSI:
		var dir := (punti[k + 1] - punti[k]).normalized()
		var lato := dir.cross(su).normalized() * LARGHEZZA_REDINI
		var p0 := punti[k] - lato
		var p1 := punti[k] + lato
		var p2 := punti[k + 1] + lato
		var p3 := punti[k + 1] - lato
		for p in [p0, p1, p2, p0, p2, p3]:
			_redini_mesh.surface_set_normal(su)
			_redini_mesh.surface_add_vertex(p)
