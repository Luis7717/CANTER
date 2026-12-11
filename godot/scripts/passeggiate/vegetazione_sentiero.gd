class_name VegetazioneSentiero
extends RefCounted
## Alberi, felci, erba, canne, rocce e fiori lungo il sentiero, in MultiMesh divise in blocchi di BLOCCO metri:
## ogni blocco ha la sua distanza di visibilità (le piante piccole spariscono presto, nascoste dalla nebbia) e
## solo gli alberi fanno ombra. Mai sul sentiero (distanza minima `libero` da ogni ramo).

## Specie: mesh, quante per metro di sentiero, laterale da/a (metri), lati (-1 sinistra, 1 destra, 0 entrambi),
## libero (metri dal sentiero), scala, variazione di tinta, distanza di visibilità, ombre, quota minima del terreno.
const LATI_ENTRAMBI := 0


static func pianta(mondo: MondoSentiero, rng: RandomNumberGenerator) -> int:
	## Torna il numero di istanze piantate (per le prove).
	var tot := 0
	for sp in specie(mondo.sid, rng):
		tot += _semina(mondo, sp, rng)
	tot += _staccionata(mondo)
	return tot


static func specie(sid: String, rng: RandomNumberGenerator) -> Array:
	var F := preload("res://scripts/passeggiate/forme_3d_sentiero.gd")
	var foglia: Color = MondoSentiero.LUOGHI[sid].foglia
	var erba := Color(0.30, 0.42, 0.16)
	var erba_chiara := Color(0.55, 0.62, 0.30)
	var fiori_prato := [Color(0.95, 0.85, 0.25), Color(0.96, 0.96, 0.92), Color(0.62, 0.45, 0.85), Color(0.90, 0.40, 0.35)]
	match sid:
		"lago":
			return [
				_sp(F.latifoglia(rng, foglia, 4.2), 0.35, 6.0, 50.0, -1, 4.0, [0.9, 1.5], 0.2, 150.0, true),
				_sp(F.latifoglia(rng, foglia.lerp(Color(0.6, 0.65, 0.3), 0.3), 3.6), 0.12, 5.0, 9.0, 1, 3.5, [0.8, 1.2], 0.15, 150.0, true, -0.1),
				_sp(F.canne(rng), 1.0, 5.0, 11.0, 1, 2.2, [0.8, 1.3], 0.15, 60.0, false, -1.0),
				_sp(F.ciuffo(rng, erba, erba_chiara), 3.0, 1.5, 16.0, 0, 1.5, [0.8, 1.5], 0.25, 35.0, false, -0.05),
				_sp(F.fiori(rng, fiori_prato), 1.2, 2.0, 20.0, -1, 1.6, [0.8, 1.4], 0.05, 40.0, false),
				_sp(F.cespuglio(rng, foglia), 0.25, 3.0, 25.0, -1, 2.5, [0.6, 1.2], 0.2, 90.0, true),
			]
		"spiaggia":
			return [
				_sp(F.ciuffo(rng, Color(0.50, 0.54, 0.30), Color(0.80, 0.76, 0.50), 7, 0.8), 3.0, 3.5, 34.0, 1, 2.0, [0.8, 1.6], 0.2, 70.0, false),
				_sp(F.ciuffo(rng, Color(0.50, 0.54, 0.30), Color(0.80, 0.76, 0.50), 5, 0.5), 0.6, 2.0, 6.0, -1, 1.6, [0.6, 1.1], 0.2, 40.0, false, -0.2),
				_sp(F.roccia(rng, Color(0.50, 0.47, 0.44)), 0.12, 9.0, 40.0, -1, 3.0, [0.6, 2.2], 0.1, 160.0, true, -5.0),
				_sp(F.cespuglio(rng, foglia), 0.3, 8.0, 30.0, 1, 3.0, [0.5, 1.0], 0.2, 90.0, true),
			]
		"montagna":
			return [
				_sp(F.conifera(rng, foglia), 0.55, 6.0, 55.0, -1, 4.0, [0.9, 1.7], 0.18, 160.0, true),
				_sp(F.conifera(rng, foglia.lightened(0.08)), 0.35, 7.0, 40.0, 1, 4.0, [0.9, 1.6], 0.18, 160.0, true),
				_sp(F.roccia(rng, Color(0.52, 0.51, 0.50)), 0.45, 3.0, 50.0, 0, 2.6, [0.4, 2.4], 0.12, 140.0, true),
				_sp(F.ciuffo(rng, erba, erba_chiara), 3.0, 1.5, 16.0, 0, 1.5, [0.8, 1.5], 0.25, 35.0, false),
				_sp(F.fiori(rng, fiori_prato), 1.8, 1.8, 24.0, 0, 1.6, [0.8, 1.4], 0.05, 40.0, false),
			]
	return [  # bosco
		_sp(F.latifoglia(rng, foglia, 5.6), 0.6, 4.6, 46.0, 0, 4.0, [1.0, 1.6], 0.22, 115.0, true),
		_sp(F.latifoglia(rng, foglia.lerp(Color(0.45, 0.50, 0.15), 0.35), 6.4), 0.42, 5.0, 46.0, 0, 4.0, [1.0, 1.5], 0.2, 115.0, true),
		_sp(F.conifera(rng, Color(0.16, 0.30, 0.18)), 0.16, 8.0, 50.0, 0, 5.0, [1.1, 1.8], 0.15, 115.0, true),
		_sp(F.felce(rng, Color(0.30, 0.52, 0.18)), 2.6, 1.9, 18.0, 0, 1.7, [0.8, 1.7], 0.25, 45.0, false),
		_sp(F.ciuffo(rng, erba, erba_chiara), 2.0, 1.5, 12.0, 0, 1.5, [0.8, 1.4], 0.25, 30.0, false),
		_sp(F.cespuglio(rng, foglia.darkened(0.1)), 0.5, 3.0, 26.0, 0, 2.6, [0.6, 1.3], 0.2, 90.0, true),
		_sp(F.roccia(rng, Color(0.46, 0.46, 0.42)), 0.15, 3.0, 30.0, 0, 2.4, [0.4, 1.1], 0.1, 90.0, true),
	]


static func _sp(mesh: Mesh, densita: float, da: float, a: float, lati: int, libero: float, scala: Array,
		tinta: float, vista: float, ombre: bool, quota_min := -0.25) -> Dictionary:
	return {"mesh": mesh, "densita": densita, "da": da, "a": a, "lati": lati, "libero": libero, "scala": scala,
		"tinta": tinta, "vista": vista, "ombre": ombre, "quota_min": quota_min}


static func _semina(mondo: MondoSentiero, sp: Dictionary, rng: RandomNumberGenerator) -> int:
	var t := mondo.tracciato
	var s0 := -TracciatoSentiero.PRIMA + 6.0
	var s1 := t.lunghezza - 6.0
	var quante := int((s1 - s0) * float(sp.densita))
	var blocchi := {}
	for i in quante:
		var s := rng.randf_range(s0, s1)
		var lato := int(sp.lati) if int(sp.lati) != LATI_ENTRAMBI else (1 if rng.randf() < 0.5 else -1)
		var x := lato * rng.randf_range(float(sp.da), float(sp.a))
		var sc := rng.randf_range(float(sp.scala[0]), float(sp.scala[1]))
		var yaw := rng.randf() * TAU
		var tinta := rng.randf_range(-float(sp.tinta), float(sp.tinta))
		if t.distanza_dal_sentiero(s, x) < float(sp.libero):
			continue
		var y := mondo.altezza(s, x)
		if y < float(sp.quota_min):
			continue
		var tr := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), t.posa(s, x, y - 0.05).origin)
		var b := int((s - s0) / MondoSentiero.BLOCCO)
		blocchi.get_or_add(b, []).append([tr, Color(1.0 + tinta, 1.0 + tinta * 0.6, 1.0 - tinta * 0.3)])
	var n := 0
	for b in blocchi:
		n += _multimesh(mondo, sp, blocchi[b])
	return n


static func _multimesh(mondo: Node3D, sp: Dictionary, istanze: Array) -> int:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = sp.mesh
	mm.instance_count = istanze.size()
	for i in istanze.size():
		mm.set_instance_transform(i, istanze[i][0])
		mm.set_instance_color(i, istanze[i][1])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.visibility_range_end = float(sp.vista)
	mmi.visibility_range_end_margin = 6.0
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(sp.ombre) \
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mondo.add_child(mmi)
	return istanze.size()


static func _staccionata(mondo: MondoSentiero) -> int:
	## Spiaggia: paletti di legno lungo le dune, a destra del sentiero.
	if mondo.sid != "spiaggia":
		return 0
	var t := mondo.tracciato
	var istanze := []
	var s := -TracciatoSentiero.PRIMA + 6.0
	while s < t.lunghezza - 6.0:
		var x := 5.4 + sin(s * 0.05) * 0.4
		if t.distanza_dal_sentiero(s, x) > 2.0:
			var tr := Transform3D(Basis(Vector3.UP, s).rotated(Vector3.FORWARD, sin(s) * 0.08), t.posa(s, x, mondo.altezza(s, x) - 0.1).origin)
			istanze.append([tr, Color.WHITE])
		s += 2.6
	return _multimesh(mondo, {"mesh": Forme3DSentiero.paletto(), "vista": 80.0, "ombre": true}, istanze)
