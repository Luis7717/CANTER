class_name Panorami3D
extends RefCounted
## I soggetti dei punti panoramici (uno per ogni panorama di Sentieri) costruiti in 3D low-poly.
## Coordinate locali: −Z avanti lungo il sentiero, +X a destra; il nodo si mette a POSTO[id] dal sentiero.

## [laterale (metri, + destra), sull'acqua (quota = livello dell'acqua)]
const POSTO := {
	"bosco_quercia": [15.0, false], "bosco_cervo": [-13.0, false], "bosco_ruscello": [11.0, false],
	"lago_isolotto": [48.0, true], "lago_airone": [13.0, true], "lago_pontile": [7.0, true],
	"spiaggia_faro": [-95.0, true], "spiaggia_scogli": [-34.0, true], "spiaggia_veliero": [-70.0, true],
	"montagna_rifugio": [20.0, false], "montagna_cascata": [-16.0, false], "montagna_aquila": [12.0, false],
}

const F := preload("res://scripts/passeggiate/forme_3d_sentiero.gd")


static func laterale(id: String) -> float:
	return float(POSTO.get(id, [14.0, false])[0])


static func sull_acqua(id: String) -> bool:
	return bool(POSTO.get(id, [14.0, false])[1])


static func crea(id: String, rng: RandomNumberGenerator, cielo: Color) -> Node3D:
	var n := Node3D.new()
	n.name = "Panorama_" + id
	var st := F.nuova()
	match id:
		"bosco_quercia":
			F.cilindro(st, Vector3.ZERO, Vector3(0, 5.0, 0), 1.1, 0.75, 8, F.CORTECCIA, F.CORTECCIA.lightened(0.1))
			for i in 5:
				var a := TAU * i / 5.0
				var d := Vector3(cos(a), 0.0, sin(a))
				F.cilindro(st, Vector3(0, 4.5, 0), d * 5.0 + Vector3(0, 8.0, 0), 0.5, 0.2, 5, F.CORTECCIA)
				F.blob(st, d * 5.5 + Vector3(0, 9.5, 0), Vector3(4.2, 3.0, 4.2), Color(0.42, 0.58, 0.22), Color(0.18, 0.30, 0.10), 1, rng)
			F.blob(st, Vector3(0, 11.5, 0), Vector3(5.5, 3.8, 5.5), Color(0.45, 0.62, 0.25), Color(0.2, 0.32, 0.12), 1, rng)
		"bosco_cervo":
			_quadrupede(st, Color(0.52, 0.34, 0.20), 1.0, rng)
			for lato: float in [-1.0, 1.0]:  # palchi
				var base := Vector3(0.12 * lato, 2.05, -1.05)
				F.cilindro(st, base, base + Vector3(0.35 * lato, 0.6, 0.15), 0.035, 0.02, 4, Color(0.80, 0.72, 0.58))
				F.cilindro(st, base + Vector3(0.2 * lato, 0.35, 0.08), base + Vector3(0.25 * lato, 0.6, -0.2), 0.025, 0.015, 4, Color(0.80, 0.72, 0.58))
			n.rotation.y = 0.9
			n.scale = Vector3.ONE * 1.5
		"bosco_ruscello":
			_ponticello(st)
			n.add_child(_acqua_striscia(Vector2(3.2, 60.0), cielo, Vector3(0, 0.05, 0)))
			for i in 8:
				F.blob(st, Vector3(rng.randf_range(-2.2, 2.2), 0.1, rng.randf_range(-25, 25)), Vector3(0.5, 0.3, 0.45),
					Color(0.55, 0.55, 0.52), Color(0.3, 0.3, 0.28), 0, rng, 0.3)
		"lago_isolotto":
			F.blob(st, Vector3(0, -0.6, 0), Vector3(12.0, 1.8, 9.0), Color(0.42, 0.55, 0.24), Color(0.35, 0.30, 0.2), 1, rng, 0.08)
			for k in 3:
				var p := Vector3(rng.randf_range(-5, 5), 0.6, rng.randf_range(-4, 4))
				F.cilindro(st, p, p + Vector3(0, 4.5, 0), 0.3, 0.2, 5, F.CORTECCIA)
				F.blob(st, p + Vector3(0, 5.5, 0), Vector3(3.0, 2.6, 3.0), Color(0.60, 0.70, 0.35), Color(0.32, 0.42, 0.18), 1, rng)
		"lago_airone":
			var grigio := Color(0.62, 0.64, 0.68)
			F.blob(st, Vector3(0, 1.05, 0), Vector3(0.22, 0.24, 0.45), grigio.lightened(0.2), grigio.darkened(0.25), 1, rng, 0.02)
			F.cilindro(st, Vector3(0, 1.2, -0.3), Vector3(0, 1.75, -0.42), 0.06, 0.045, 5, Color(0.9, 0.9, 0.9))
			F.blob(st, Vector3(0, 1.8, -0.46), Vector3(0.08, 0.07, 0.1), Color(0.95, 0.95, 0.95), Color(0.2, 0.2, 0.2), 0, rng, 0.0)
			F.cilindro(st, Vector3(0, 1.8, -0.55), Vector3(0, 1.76, -0.82), 0.025, 0.004, 4, Color(0.92, 0.72, 0.2))
			for lato: float in [-1.0, 1.0]:
				F.cilindro(st, Vector3(0.07 * lato, 0.85, 0.05), Vector3(0.09 * lato, -0.3, 0.05), 0.02, 0.018, 4, Color(0.55, 0.45, 0.3))
			n.rotation.y = -1.2
			n.scale = Vector3.ONE * 2.4
		"lago_pontile":
			var legno := Color(0.50, 0.38, 0.26)
			for i in 14:
				var z := -1.0 + i * 0.0
				var x := i * 1.6
				F.cilindro(st, Vector3(x, -1.2, -1.2), Vector3(x, 0.7, -1.2), 0.1, 0.1, 5, legno.darkened(0.2))
				F.cilindro(st, Vector3(x, -1.2, 1.2), Vector3(x, 0.7, 1.2), 0.1, 0.1, 5, legno.darkened(0.2))
				F.quad(st, Vector3(x - 0.8, 0.55, z - 0.4), Vector3(x + 0.8, 0.55, z - 0.4), Vector3(x + 0.8, 0.55, z + 2.4),
					Vector3(x - 0.8, 0.55, z + 2.4), legno.lightened(0.08 * (i % 2)))
			var barca := Vector3(18.0, 0.1, 3.0)
			F.blob(st, barca, Vector3(0.9, 0.35, 2.2), Color(0.85, 0.82, 0.74), Color(0.25, 0.32, 0.45), 0, rng, 0.0)
		"spiaggia_faro":
			F.blob(st, Vector3(0, 2.0, 0), Vector3(30.0, 14.0, 24.0), Color(0.58, 0.55, 0.45), Color(0.35, 0.32, 0.28), 1, rng, 0.12)
			for k in 6:
				var c := Color(0.95, 0.95, 0.92) if k % 2 == 0 else Color(0.78, 0.15, 0.12)
				F.cilindro(st, Vector3(0, 14.0 + k * 3.0, 0), Vector3(0, 17.0 + k * 3.0, 0), 2.2 - k * 0.15, 2.05 - k * 0.15, 10, c)
			F.cilindro(st, Vector3(0, 32.0, 0), Vector3(0, 34.5, 0), 1.3, 1.3, 8, Color(1.0, 0.92, 0.6))
			F.cono(st, Vector3(0, 34.5, 0), 2.2, 1.6, 8, Color(0.25, 0.25, 0.28), Color(0.2, 0.2, 0.2))
		"spiaggia_scogli":
			var roccia := Color(0.48, 0.44, 0.40)
			F.blob(st, Vector3(-6, 3.0, 0), Vector3(3.5, 6.0, 4.0), roccia.lightened(0.15), roccia.darkened(0.3), 1, rng, 0.2)
			F.blob(st, Vector3(6, 3.0, 0), Vector3(3.5, 6.5, 4.0), roccia.lightened(0.15), roccia.darkened(0.3), 1, rng, 0.2)
			F.blob(st, Vector3(0, 9.0, 0), Vector3(9.0, 2.6, 4.0), roccia.lightened(0.2), roccia.darkened(0.25), 1, rng, 0.15)
			F.blob(st, Vector3(14, 1.0, 6), Vector3(2.5, 3.0, 2.5), roccia, roccia.darkened(0.3), 0, rng, 0.25)
		"spiaggia_veliero":
			F.blob(st, Vector3(0, 0.3, 0), Vector3(1.6, 0.9, 6.5), Color(0.40, 0.26, 0.16), Color(0.22, 0.14, 0.08), 1, rng, 0.02)
			F.cilindro(st, Vector3(0, 0.8, -0.6), Vector3(0, 11.0, -0.6), 0.12, 0.08, 5, Color(0.35, 0.25, 0.15))
			var vela := Color(0.97, 0.95, 0.88)
			F.tri(st, Vector3(0, 1.8, -0.4), Vector3(0, 1.8, 4.6), Vector3(0, 10.5, -0.4), vela)
			F.tri(st, Vector3(0, 1.8, -0.9), Vector3(0, 9.0, -0.9), Vector3(0, 1.8, -5.5), vela.darkened(0.05))
			n.rotation.y = 0.5
		"montagna_rifugio":
			var muro := Color(0.62, 0.55, 0.46)
			var tetto := Color(0.36, 0.22, 0.16)
			_scatola(st, Vector3(0, 1.6, 0), Vector3(6.0, 3.2, 4.4), muro)
			for lato: float in [-1.0, 1.0]:  # falde del tetto
				F.quad(st, Vector3(-3.4, 3.0, 2.6 * lato), Vector3(3.4, 3.0, 2.6 * lato), Vector3(3.4, 5.0, 0), Vector3(-3.4, 5.0, 0), tetto, tetto.lightened(0.1))
				F.tri(st, Vector3(3.0 * lato, 3.2, -2.2), Vector3(3.0 * lato, 3.2, 2.2), Vector3(3.0 * lato, 4.8, 0), muro.darkened(0.08))
			_scatola(st, Vector3(1.8, 4.6, 0.8), Vector3(0.6, 1.6, 0.6), Color(0.45, 0.42, 0.4))
			_scatola(st, Vector3(-1.2, 1.4, -2.21), Vector3(1.0, 1.0, 0.05), Color(0.35, 0.5, 0.65))
			_scatola(st, Vector3(1.2, 1.0, -2.21), Vector3(0.9, 2.0, 0.05), tetto)
			n.rotation.y = -0.4
		"montagna_cascata":
			var roccia := Color(0.50, 0.49, 0.47)
			F.blob(st, Vector3(-4, 7.0, 4), Vector3(6.0, 9.0, 4.5), roccia.lightened(0.12), roccia.darkened(0.25), 1, rng, 0.18)
			F.blob(st, Vector3(4, 6.0, 4), Vector3(5.5, 8.0, 4.5), roccia.lightened(0.12), roccia.darkened(0.25), 1, rng, 0.18)
			var cascata := _acqua_striscia(Vector2(2.6, 13.0), cielo, Vector3(0, 6.6, 1.4))
			cascata.rotation.x = PI * 0.5
			n.add_child(cascata)
			n.add_child(_acqua_striscia(Vector2(7.0, 5.0), cielo, Vector3(0, 0.1, -1.0)))
		"montagna_aquila":
			var perno := Node3D.new()
			perno.position = Vector3(0, 22.0, 0)
			n.add_child(perno)
			var aq := MeshInstance3D.new()
			aq.mesh = _uccello(Color(0.35, 0.24, 0.14), 2.2, rng)
			aq.position = Vector3(9.0, 0, 0)
			aq.rotation.z = -0.25
			perno.add_child(aq)
			perno.ready.connect(func():
				var tw := perno.create_tween().set_loops()
				tw.tween_property(perno, "rotation:y", TAU, 16.0).as_relative())
			return n
	var mi := MeshInstance3D.new()
	mi.mesh = F.finisci(st, false, F.materiale_doppio())
	n.add_child(mi)
	return n


# ---------------------------------------------------------------- pezzi

static func _scatola(st: SurfaceTool, c: Vector3, m: Vector3, col: Color) -> void:
	var h := m * 0.5
	var v := []
	for k in 8:
		v.append(c + Vector3(h.x * (1 if k & 1 else -1), h.y * (1 if k & 2 else -1), h.z * (1 if k & 4 else -1)))
	for f in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
		F.quad(st, v[f[0]], v[f[1]], v[f[2]], v[f[3]], col.darkened(0.05), col)


static func _quadrupede(st: SurfaceTool, col: Color, s: float, rng: RandomNumberGenerator) -> void:
	## Cervo stilizzato (guarda verso −Z): corpo, collo, testa, quattro zampe sottili.
	F.blob(st, Vector3(0, 1.25, 0) * s, Vector3(0.36, 0.38, 0.85) * s, col.lightened(0.1), col.darkened(0.25), 1, rng, 0.03)
	F.cilindro(st, Vector3(0, 1.4, -0.65) * s, Vector3(0, 1.9, -0.95) * s, 0.16 * s, 0.11 * s, 6, col)
	F.blob(st, Vector3(0, 1.95, -1.1) * s, Vector3(0.13, 0.14, 0.26) * s, col, col.darkened(0.3), 0, rng, 0.02)
	for k in 4:
		var x := (0.18 if k % 2 == 0 else -0.18) * s
		var z := (-0.55 if k < 2 else 0.55) * s
		F.cilindro(st, Vector3(x, 1.1 * s, z), Vector3(x, 0.0, z + 0.05 * s), 0.07 * s, 0.035 * s, 4, col.darkened(0.15))


static func _ponticello(st: SurfaceTool) -> void:
	var legno := Color(0.50, 0.38, 0.26)
	for i in 7:
		var z := -1.2 + i * 0.4
		F.quad(st, Vector3(-2.4, 0.45, z), Vector3(2.4, 0.45, z), Vector3(2.4, 0.45, z + 0.34), Vector3(-2.4, 0.45, z + 0.34), legno.lightened(0.05 * (i % 2)))
	for lato: float in [-1.0, 1.0]:
		F.cilindro(st, Vector3(-2.4, 1.0, 1.3 * lato), Vector3(2.4, 1.0, 1.3 * lato), 0.05, 0.05, 4, legno)
		for x: float in [-2.3, 0.0, 2.3]:
			F.cilindro(st, Vector3(x, 0.0, 1.3 * lato), Vector3(x, 1.05, 1.3 * lato), 0.06, 0.06, 4, legno.darkened(0.15))


static func _acqua_striscia(misura: Vector2, cielo: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = misura
	mi.mesh = pm
	var m := preload("res://scripts/passeggiate/acqua_shader.gd").ruscello(cielo)
	m.set_shader_parameter("direzione", Vector2(0.0, 1.0))
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _uccello(col: Color, apertura: float, rng: RandomNumberGenerator) -> ArrayMesh:
	## Uccello in volo (guarda verso −Z): corpo e due ali piatte.
	var st := F.nuova()
	F.blob(st, Vector3.ZERO, Vector3(0.12, 0.1, 0.35) * apertura * 0.5, col.lightened(0.15), col.darkened(0.2), 0, rng, 0.0)
	for lato: float in [-1.0, 1.0]:
		F.tri(st, Vector3(0.05 * lato, 0, -0.1) * apertura, Vector3(0.5 * lato, 0.05, 0.05) * apertura,
			Vector3(0.05 * lato, 0, 0.1) * apertura, col, col.darkened(0.15))
	return F.finisci(st, false, F.materiale_doppio())


static func uccello(col: Color, apertura: float, rng: RandomNumberGenerator) -> ArrayMesh:
	return _uccello(col, apertura, rng)
