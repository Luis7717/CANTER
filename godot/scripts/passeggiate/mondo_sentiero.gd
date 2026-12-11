class_name MondoSentiero
extends Node3D
## Il paesaggio 3D di un sentiero lungo un TracciatoSentiero: cielo e sole dell'ora del giorno, nebbia, terreno,
## il sentiero di terra (due rami al bivio), vegetazione in MultiMesh a blocchi (con distanza di visibilità),
## acqua animata (lago, mare), cime lontane. Niente luci oltre il sole; ombre solo vicino.
##
## Uso: var m := MondoSentiero.new(); add_child(m); m.costruisci(sid, ora, tracciato, rng)

const OMBRE_FINO := 40.0            ## metri delle ombre del sole
const BLOCCO := 20.0                ## metri di sentiero per ogni blocco di MultiMesh
const PASSO_TERRENO := 4.0
const COLONNE := [-70.0, -50.0, -36.0, -26.0, -18.0, -12.0, -8.0, -5.0, -3.0, -1.6, 0.0, 1.6, 3.0, 5.0, 8.0, 12.0,
	18.0, 26.0, 36.0, 50.0, 70.0]
const PIANO := 4.5                  ## metri di terreno piano attorno al sentiero
const LARGHEZZA_SENTIERO := 2.6
const OLTRE := 130.0                ## metri di paesaggio oltre la fine (si vede in lontananza)
const LIVELLO_ACQUA := -0.35
const ACQUA_SHADER := preload("res://scripts/passeggiate/acqua_shader.gd")

## Ora del giorno: cielo, sole (colore, forza, altezza e direzione in gradi: 0 = davanti, + a destra), luce ambiente.
const ORE := {
	"alba": {"cielo": Color(0.36, 0.50, 0.78), "orizzonte": Color(0.98, 0.78, 0.62), "sole": Color(1.0, 0.80, 0.58),
		"forza": 0.95, "altezza": 13.0, "direzione": 55.0, "ambiente": 0.55, "terra": Color(0.42, 0.36, 0.34)},
	"giorno": {"cielo": Color(0.26, 0.50, 0.86), "orizzonte": Color(0.76, 0.86, 0.95), "sole": Color(1.0, 0.96, 0.88),
		"forza": 1.3, "altezza": 52.0, "direzione": 140.0, "ambiente": 0.7, "terra": Color(0.40, 0.42, 0.38)},
	"tramonto": {"cielo": Color(0.28, 0.30, 0.54), "orizzonte": Color(1.0, 0.60, 0.36), "sole": Color(1.0, 0.56, 0.30),
		"forza": 0.85, "altezza": 7.0, "direzione": -18.0, "ambiente": 0.45, "terra": Color(0.36, 0.28, 0.28)},
}
## Sentiero: colori del terreno e della terra battuta, nebbia (densità), foglie.
const LUOGHI := {
	"bosco": {"erba": Color(0.27, 0.34, 0.15), "erba2": Color(0.38, 0.30, 0.17), "via": Color(0.50, 0.40, 0.28),
		"nebbia": 0.011, "foglia": Color(0.28, 0.46, 0.18), "ombra_nebbia": Color(0.42, 0.52, 0.40)},
	"lago": {"erba": Color(0.40, 0.52, 0.22), "erba2": Color(0.48, 0.55, 0.28), "via": Color(0.64, 0.57, 0.44),
		"nebbia": 0.007, "foglia": Color(0.40, 0.55, 0.24), "ombra_nebbia": Color(0.70, 0.78, 0.82)},
	"spiaggia": {"erba": Color(0.86, 0.78, 0.60), "erba2": Color(0.78, 0.70, 0.52), "via": Color(0.74, 0.65, 0.49),
		"nebbia": 0.005, "foglia": Color(0.52, 0.58, 0.32), "ombra_nebbia": Color(0.80, 0.85, 0.88)},
	"montagna": {"erba": Color(0.38, 0.52, 0.22), "erba2": Color(0.47, 0.55, 0.28), "via": Color(0.56, 0.51, 0.45),
		"nebbia": 0.004, "foglia": Color(0.20, 0.34, 0.20), "ombra_nebbia": Color(0.72, 0.80, 0.88)},
}

var sid := "bosco"
var ora := "giorno"
var tracciato: TracciatoSentiero
var ambiente: Environment
var sole: DirectionalLight3D
var _rumore := FastNoiseLite.new()
var _luogo: Dictionary
var _ora: Dictionary
var _rng: RandomNumberGenerator
var _acqua_mat: ShaderMaterial


func costruisci(sentiero: String, ora_del_giorno: String, t: TracciatoSentiero, rng: RandomNumberGenerator) -> void:
	sid = sentiero if LUOGHI.has(sentiero) else "bosco"
	ora = ora_del_giorno if ORE.has(ora_del_giorno) else "giorno"
	tracciato = t
	_rng = rng
	_luogo = LUOGHI[sid]
	_ora = ORE[ora]
	_rumore.seed = rng.randi()
	_rumore.frequency = 0.035
	_atmosfera()
	_terreno()
	_sentiero()
	VegetazioneSentiero.pianta(self, rng)
	if sid in ["lago", "spiaggia"]:
		_acqua()
	_lontananze()


# ---------------------------------------------------------------- cielo, sole, nebbia

func colore_orizzonte() -> Color:
	return _ora.orizzonte


func _atmosfera() -> void:
	var cielo := ProceduralSkyMaterial.new()
	cielo.sky_top_color = _ora.cielo
	cielo.sky_horizon_color = _ora.orizzonte
	cielo.ground_horizon_color = _ora.orizzonte.darkened(0.1)
	cielo.ground_bottom_color = _ora.terra
	cielo.sun_angle_max = 22.0
	cielo.sky_curve = 0.12
	var sky := Sky.new()
	sky.sky_material = cielo
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	ambiente = Environment.new()
	ambiente.background_mode = Environment.BG_SKY
	ambiente.sky = sky
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	ambiente.ambient_light_energy = float(_ora.ambiente)
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiente.fog_enabled = true
	ambiente.fog_light_color = (_ora.orizzonte as Color).lerp(_luogo.ombra_nebbia, 0.55 if ora == "giorno" else 0.25)
	ambiente.fog_density = float(_luogo.nebbia)
	ambiente.fog_sky_affect = 0.0
	ambiente.fog_sun_scatter = 0.25
	var we := WorldEnvironment.new()
	we.environment = ambiente
	add_child(we)
	sole = DirectionalLight3D.new()
	sole.light_color = _ora.sole
	sole.light_energy = float(_ora.forza)
	sole.shadow_enabled = true
	sole.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sole.directional_shadow_max_distance = OMBRE_FINO
	sole.shadow_blur = 1.5
	var verso_sole := direzione_sole()
	sole.basis = Basis.looking_at(-verso_sole, Vector3.UP if absf(verso_sole.y) < 0.99 else Vector3.FORWARD)
	add_child(sole)


func direzione_sole() -> Vector3:
	## Dal suolo verso il sole (direzione 0 = davanti alla partenza, cioè verso −Z).
	var a := deg_to_rad(float(_ora.direzione))
	var e := deg_to_rad(float(_ora.altezza))
	return Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e)).normalized()


# ---------------------------------------------------------------- terreno

func altezza(s: float, x: float) -> float:
	## Quota del terreno a ascissa s, laterale x. Piano attorno al sentiero (e tra i rami del bivio).
	var piano := tracciato.larghezza_piana(s, PIANO)
	var e := maxf(0.0, absf(x) - piano)
	if e <= 0.0:
		return 0.0
	var n := _rumore.get_noise_2d(s, x) * minf(e / 8.0, 1.0)
	match sid:
		"lago":
			if x > 0.0:
				return -minf(e * 0.12, 1.4) + n * 0.15
			return e * 0.05 + n * 1.4
		"spiaggia":
			if x < 0.0:
				return -minf(e * 0.065, 1.8) + n * 0.05
			return minf(e * 0.22, 2.6) + (n + 0.4) * 1.6 * minf(e / 6.0, 1.0)
		"montagna":
			if x < 0.0:
				return e * 0.32 + n * 3.0 * minf(e / 10.0, 1.0)
			return -minf(e * 0.16, 7.0) + n * 1.6
	return e * 0.045 + n * 1.6


func _colore_terreno(s: float, x: float, h: float) -> Color:
	var n := _rumore.get_noise_2d(s * 2.3 + 50.0, x * 2.3) * 0.5 + 0.5
	var c: Color = (_luogo.erba as Color).lerp(_luogo.erba2, n)
	match sid:
		"spiaggia":
			if h < -0.1:
				c = c.darkened(clampf(-h * 0.35, 0.0, 0.35))  # sabbia bagnata
			elif x > 6.0:
				c = c.lerp(Color(0.62, 0.62, 0.40), clampf((h - 0.8) * 0.3, 0.0, 0.45))
		"lago":
			if h < -0.15:
				c = c.lerp(Color(0.52, 0.46, 0.34), 0.7)
		"montagna":
			if x < 0.0 and h > 6.0:
				c = c.lerp(Color(0.52, 0.50, 0.48), clampf((h - 6.0) / 8.0, 0.0, 0.8))
	if tracciato.distanza_dal_sentiero(s, x) < 1.7:
		c = c.lerp(_luogo.via, 0.6)
	return c


func _terreno() -> void:
	var st := Forme3DSentiero.nuova()
	var s0 := -TracciatoSentiero.PRIMA + 4.0
	var s1 := tracciato.lunghezza - 2.0
	var righe := int((s1 - s0) / PASSO_TERRENO)
	var prec := []
	for r in righe + 1:
		var s := s0 + r * PASSO_TERRENO
		var riga := []
		for x in COLONNE:
			var y := altezza(s, x)
			if tracciato.distanza_dal_sentiero(s, x) < 1.7:
				y -= 0.06  # sotto il nastro del sentiero: niente sfarfallio
			riga.append([tracciato.posa(s, x, y).origin, _colore_terreno(s, x, y)])
		if r > 0:
			for k in COLONNE.size() - 1:
				var a: Array = prec[k]
				var b: Array = prec[k + 1]
				var c: Array = riga[k + 1]
				var d: Array = riga[k]
				Forme3DSentiero.tri(st, a[0], c[0], d[0], a[1], c[1], d[1])
				Forme3DSentiero.tri(st, a[0], b[0], c[0], a[1], b[1], c[1])
		prec = riga
	var mi := MeshInstance3D.new()
	mi.mesh = Forme3DSentiero.finisci(st, true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# oltre la striscia: un grande piano un po' più in basso, del colore dell'erba lontana
	var lontano := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3000, 3000)
	lontano.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = (_luogo.erba as Color).darkened(0.1)
	m.roughness = 1.0
	lontano.material_override = m
	lontano.position = tracciato.centro(tracciato.lunghezza * 0.5) + Vector3(0, -2.0 if sid != "montagna" else -8.0, 0)
	lontano.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lontano)


func _sentiero() -> void:
	## Nastro di terra battuta (più chiaro al centro), sopra il terreno; due nastri al bivio.
	var st := Forme3DSentiero.nuova()
	var via: Color = _luogo.via
	var bordo := via.darkened(0.12)
	var centro := via.lightened(0.08)
	var s := -TracciatoSentiero.PRIMA + 6.0
	var passo := 2.0
	while s < tracciato.lunghezza - 4.0:
		var r0 := tracciato.rami(s)
		var r1 := tracciato.rami(s + passo)
		if r0.size() == r1.size():
			for i in r0.size():
				_striscia(st, s, s + passo, float(r0[i]), float(r1[i]), bordo, centro)
		s += passo
	var mi := MeshInstance3D.new()
	mi.mesh = Forme3DSentiero.finisci(st, false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _striscia(st: SurfaceTool, sa: float, sb: float, xa: float, xb: float, bordo: Color, centro: Color) -> void:
	var w := LARGHEZZA_SENTIERO * 0.5
	var y := 0.03
	var pa := [tracciato.posa(sa, xa - w, y).origin, tracciato.posa(sa, xa, y + 0.005).origin, tracciato.posa(sa, xa + w, y).origin]
	var pb := [tracciato.posa(sb, xb - w, y).origin, tracciato.posa(sb, xb, y + 0.005).origin, tracciato.posa(sb, xb + w, y).origin]
	for k in 2:
		var ca := bordo if k == 0 else centro
		var cb := centro if k == 0 else bordo
		Forme3DSentiero.tri(st, pa[k], pb[k + 1], pb[k], ca, cb, ca)
		Forme3DSentiero.tri(st, pa[k], pa[k + 1], pb[k + 1], ca, cb, cb)


# ---------------------------------------------------------------- acqua e lontananze

func _acqua() -> void:
	## Un grande piano d'acqua al livello del lago/mare: si vede solo dove il terreno scende sotto.
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400, 1400)
	mi.mesh = pm
	_acqua_mat = ACQUA_SHADER.materiale(sid == "spiaggia", _ora.cielo, _ora.orizzonte)
	var lato := -1.0 if sid == "spiaggia" else 1.0
	var verso_riva := tracciato.posa(tracciato.lunghezza * 0.5).basis.x * -lato
	_acqua_mat.set_shader_parameter("direzione", Vector2(verso_riva.x, verso_riva.z).normalized())
	mi.material_override = _acqua_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = tracciato.centro(tracciato.lunghezza * 0.5) + Vector3(0, LIVELLO_ACQUA, 0)
	add_child(mi)


func _lontananze() -> void:
	## Cime o colline lontane (fuori dalla nebbia: colore già mescolato con l'orizzonte).
	var quante := int({"montagna": 14, "lago": 8, "bosco": 0, "spiaggia": 3}.get(sid, 0))
	if quante == 0:
		return
	var roccia := Color(0.42, 0.42, 0.48) if sid == "montagna" else Color(0.32, 0.42, 0.28)
	var neve := Color(0.96, 0.96, 0.98) if sid == "montagna" else roccia.lightened(0.15)
	var mesh := Forme3DSentiero.cima(_rng, roccia, neve)
	var mat := Forme3DSentiero.materiale().duplicate() as StandardMaterial3D
	mat.disable_fog = true
	mat.albedo_color = Color.WHITE.lerp(_ora.orizzonte, 0.35)
	var mezzo := tracciato.centro(tracciato.lunghezza * 0.6)
	for i in quante:
		var a := deg_to_rad(_rng.randf_range(-80.0, 80.0))
		if sid == "lago":
			a = deg_to_rad(_rng.randf_range(20.0, 110.0))  # oltre il lago, a destra
		elif sid == "spiaggia":
			a = deg_to_rad(_rng.randf_range(-70.0, -40.0))
		var dist := _rng.randf_range(380.0, 620.0)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		var alt := _rng.randf_range(90.0, 210.0) if sid == "montagna" else _rng.randf_range(25.0, 55.0)
		mi.scale = Vector3(alt * _rng.randf_range(1.1, 1.8), alt, alt * _rng.randf_range(1.1, 1.6))
		mi.position = mezzo + Vector3(sin(a), 0, -cos(a)) * dist + Vector3(0, -10.0, 0)
		mi.rotation.y = _rng.randf() * TAU
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
