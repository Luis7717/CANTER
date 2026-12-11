class_name Eventi3D
extends RefCounted
## I nodi 3D degli eventi del percorso (oggetti da toccare, tronchi, rami bassi, cartello del bivio, panorami,
## spaventi), messi lungo il TracciatoSentiero. Le regole restano in Sentieri/Spaventi: qui solo l'aspetto.

const ALTEZZA_OGGETTI := 1.35       ## metri: a portata di mano dalla sella
const LATO_OGGETTI := 1.5           ## metri di lato dal centro del sentiero
const ANTICIPO_PANORAMA := 40.0     ## metri: il soggetto sta oltre il punto dell'evento (lo si vede arrivare)
const AVANTI_SPAVENTO := 3.5        ## metri: la causa dello spavento è appena davanti al cavallo
const CARTELLO_BIVIO := 0.16        ## frazione del tratto del bivio dove sta il cartello
const F := preload("res://scripts/passeggiate/forme_3d_sentiero.gd")

static var _mesh_oggetti := {}
static var _alone: GradientTexture2D


static func lato(ev: Dictionary) -> float:
	## Sinistra o destra, fisso per evento (dipende solo dalla posizione).
	return -1.0 if int(float(ev.pos) * 7.0) % 2 == 0 else 1.0


static func crea(ev: Dictionary, rng: RandomNumberGenerator, mondo: MondoSentiero) -> Node3D:
	var tipo := String(ev.tipo)
	if tipo in Sentieri.OGGETTI:
		return _oggetto(tipo, rng, mondo.sid)
	match tipo:
		"tronco":
			return _mesh(F.tronco_a_terra(rng))
		"ramo":
			return _mesh(F.ramo_basso(rng, MondoSentiero.LUOGHI[mondo.sid].foglia, lato(ev)))
		"bivio":
			return _cartello(ev)
		"panorama":
			return Panorami3D.crea(String(ev.id), rng, mondo.colore_orizzonte())
		"spavento":
			return Spavento3D.crea(String(ev.causa), rng, mondo.colore_orizzonte(), MondoSentiero.LUOGHI[mondo.sid].foglia)
	return null


static func posa(ev: Dictionary, t: TracciatoSentiero, mondo: MondoSentiero, scala: float, ramo: int) -> Transform3D:
	## Dove va il nodo dell'evento (ramo: -1 sul sentiero principale, 0/1 sui rami del bivio).
	var tipo := String(ev.tipo)
	var s := float(ev.pos) * scala
	var base := t.scarto_ramo(s, ramo) if ramo >= 0 else 0.0
	match tipo:
		"panorama":
			s += ANTICIPO_PANORAMA
			var x := Panorami3D.laterale(String(ev.id))
			var y := MondoSentiero.LIVELLO_ACQUA if Panorami3D.sull_acqua(String(ev.id)) else mondo.altezza(s, x)
			return t.posa(s, x, y)
		"spavento":
			return t.posa(s + AVANTI_SPAVENTO, base)
		"bivio":
			# tra i due rami, dove si sono già aperti: il cavallo ci passa accanto
			return t.posa(lerpf(t.bivio_da, t.bivio_a, CARTELLO_BIVIO), 0.0)
		"tronco", "ramo":
			return t.posa(s, base)
	return t.posa(s, base + LATO_OGGETTI * lato(ev), ALTEZZA_OGGETTI)


static func _mesh(m: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	return mi


static func _oggetto(tipo: String, rng: RandomNumberGenerator, sid: String) -> Node3D:
	## L'oggetto con un alone dorato dietro (si nota anche tra le felci) e un'ombra tenue a terra.
	var chiave := tipo + sid
	if not _mesh_oggetti.has(chiave):
		_mesh_oggetti[chiave] = F.oggetto(tipo, rng, sid)
	var n := Node3D.new()
	var corpo := _mesh(_mesh_oggetti[chiave])
	corpo.name = "Corpo"
	corpo.scale = Vector3.ONE * 2.0
	n.add_child(corpo)
	var alone := Sprite3D.new()
	alone.texture = _texture_alone()
	alone.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	alone.shaded = false
	alone.pixel_size = 0.014
	alone.modulate = Color(1.0, 0.88, 0.5, 0.75)
	alone.position = Vector3(0, 0, 0.05)
	alone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(alone)
	return n


static func _texture_alone() -> GradientTexture2D:
	if _alone == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.9))
		g.set_color(1, Color(1, 1, 1, 0.0))
		_alone = GradientTexture2D.new()
		_alone.gradient = g
		_alone.fill = GradientTexture2D.FILL_RADIAL
		_alone.fill_from = Vector2(0.5, 0.5)
		_alone.fill_to = Vector2(0.5, 0.0)
		_alone.width = 64
		_alone.height = 64
	return _alone


static func _cartello(ev: Dictionary) -> Node3D:
	var n := Node3D.new()
	var st := F.nuova()
	F.cartello(st)
	n.add_child(_mesh(F.finisci(st, false, F.materiale_doppio())))
	var o: Array = ev.opzioni
	for i in 2:
		var l := Label3D.new()
		l.text = ("‹ %s" if i == 0 else "%s ›") % String(o[i].nome)
		l.font_size = 40
		l.pixel_size = 0.0055
		l.outline_size = 10
		l.modulate = Color(1.0, 0.96, 0.86)
		l.outline_modulate = Color(0.22, 0.14, 0.08)
		l.position = Vector3(-0.62 if i == 0 else 0.62, 1.95 if i == 0 else 1.6, 0.09)
		l.double_sided = false
		n.add_child(l)
	return n
