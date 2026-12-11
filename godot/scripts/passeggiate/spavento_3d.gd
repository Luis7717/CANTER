class_name Spavento3D
extends Node3D
## Ciò che spaventa il cavallo, visibile nel mondo: cespuglio che fruscia, fagiano o anatre che si alzano,
## gabbiani che passano, ruscello che attraversa il sentiero, onda lunga, marmotta, sasso che rotola.
## Coordinate locali del sentiero (−Z avanti, +X destra); scatta() avvia l'animazione.

const F := preload("res://scripts/passeggiate/forme_3d_sentiero.gd")
const DURATA := 2.6

var causa := "fruscio"
var _t := -1.0
var _cespuglio: Node3D
var _uccelli: Array[Node3D] = []
var _bestia: Node3D
var _onda: Node3D


static func crea(c: String, rng: RandomNumberGenerator, cielo: Color, foglia: Color) -> Spavento3D:
	var s := Spavento3D.new()
	s.causa = c
	s._costruisci(rng, cielo, foglia)
	return s


func scatta() -> void:
	if _t < 0.0:
		_t = 0.0


func _costruisci(rng: RandomNumberGenerator, cielo: Color, foglia: Color) -> void:
	match causa:
		"fruscio", "fagiano":
			_cespuglio = _mesh(F.cespuglio(rng, foglia), Vector3(2.6, 0, -1.0))
			if causa == "fagiano":
				_uccelli.append(_mesh(Panorami3D.uccello(Color(0.55, 0.30, 0.12), 0.9, rng), Vector3(2.4, 0.5, -1.0)))
		"anatre", "gabbiani":
			var col := Color(0.35, 0.40, 0.25) if causa == "anatre" else Color(0.95, 0.95, 0.94)
			for i in 4:
				var u := _mesh(Panorami3D.uccello(col, 0.8, rng), Vector3(5.0 + i * 0.8, 0.0, -1.0 - i * 0.9))
				if causa == "gabbiani":
					u.position = Vector3(-14.0 - i * 2.0, 5.0 + i * 0.5, -2.0 - i * 1.5)
				_uccelli.append(u)
		"ruscello":
			var acqua := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(30.0, 2.2)
			acqua.mesh = pm
			var m := preload("res://scripts/passeggiate/acqua_shader.gd").ruscello(cielo)
			m.set_shader_parameter("direzione", Vector2(1.0, 0.0))
			acqua.material_override = m
			acqua.position = Vector3(0, 0.07, 0)
			add_child(acqua)
			var st := F.nuova()
			for i in 10:
				F.blob(st, Vector3(rng.randf_range(-8, 8), 0.05, rng.randf_range(-1.4, 1.4)), Vector3(0.35, 0.2, 0.3),
					Color(0.6, 0.58, 0.54), Color(0.3, 0.3, 0.28), 0, rng, 0.3)
			_mesh(F.finisci(st, false), Vector3.ZERO)
		"onda":
			var st := F.nuova()
			F.quad(st, Vector3(-1.2, 0, 3), Vector3(1.2, 0, 3), Vector3(1.2, 0, -3), Vector3(-1.2, 0, -3), Color(0.97, 0.98, 0.97))
			_onda = _mesh(F.finisci(st, false, F.materiale_doppio()), Vector3(-9.0, -0.3, 0))
		"marmotta":
			_mesh(F.roccia(rng, Color(0.5, 0.5, 0.48)), Vector3(3.2, 0, -0.5)).scale = Vector3.ONE * 0.9
			var st := F.nuova()
			F.blob(st, Vector3(0, 0.25, 0), Vector3(0.18, 0.28, 0.16), Color(0.55, 0.42, 0.28), Color(0.35, 0.25, 0.15), 0, rng, 0.02)
			F.blob(st, Vector3(0, 0.58, -0.04), Vector3(0.11, 0.1, 0.11), Color(0.55, 0.42, 0.28), Color(0.35, 0.25, 0.15), 0, rng, 0.02)
			_bestia = _mesh(F.finisci(st), Vector3(2.6, -0.7, -0.2))
		"sasso":
			_bestia = _mesh(F.roccia(rng, Color(0.52, 0.5, 0.48), 0.9), Vector3(9.0, 3.0, 0))
			_bestia.scale = Vector3.ONE * 0.45


func _mesh(m: Mesh, p: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = p
	add_child(mi)
	return mi


func _process(delta: float) -> void:
	if _t < 0.0 or _t > DURATA * 2.0:
		return
	_t += delta
	var f := clampf(_t / DURATA, 0.0, 1.0)
	if _cespuglio:
		var scossa := sin(_t * 38.0) * 0.12 * (1.0 - f)
		_cespuglio.rotation = Vector3(scossa, scossa * 0.5, -scossa)
	for i in _uccelli.size():
		var u := _uccelli[i]
		u.scale = Vector3(1.0, 1.0, 1.0) * (0.8 + 0.4 * absf(sin(_t * 18.0 + i)))
		match causa:
			"gabbiani":
				u.position += Vector3(9.0, 0.6, -0.5) * delta
				u.rotation.y = -PI * 0.5
			_:
				u.position += Vector3(1.6 + i * 0.3, 3.2 - f * 1.2, -2.0 - i * 0.4) * delta
				u.rotation.y = -0.6
	if _bestia and causa == "marmotta":
		_bestia.position.y = lerpf(-0.7, 0.05, clampf(_t * 4.0, 0.0, 1.0))
	elif _bestia and causa == "sasso":
		_bestia.position = Vector3(lerpf(9.0, -7.0, f), maxf(0.15, lerpf(3.0, -0.5, f * 1.3)), 0)
		_bestia.rotation.z += delta * 6.0
	if _onda:
		_onda.position.x = lerpf(-9.0, -1.5, sin(f * PI))
		_onda.position.y = -0.3 + 0.32 * sin(f * PI)
