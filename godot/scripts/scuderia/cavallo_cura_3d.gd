class_name CavalloCura3D
extends Node3D
## Il cavallo nel box (schermata cura): Cavallo3D con criniera a ciocche e capezza, macchie di fango 3D attaccate alle
## ossa (si tolgono strofinando), zone da toccare (muso, zoccoli, corpo), gamba che si alza, passeggiata fino alla
## mangiatoia o al secchio per mangiare. La logica (Cure) resta nella schermata: qui solo ciò che si vede.

signal arrivato   ## è arrivato alla mangiatoia/secchio

const RAGGIO_MACCHIA_PX := 46.0     # quanto vicino al dito deve essere una macchia per toglierla
const DISTANZA_MACCHIE := 0.24      # metri tra due macchie
const PORTATA := 1.75               # dal centro del cavallo al muso che mangia a terra
const TEMPO_PASSO := 1.3
const FANGO := Color(0.33, 0.24, 0.15)
const FANGO_CHIARO := Color(0.45, 0.34, 0.22)

## Zone da toccare: nome, osso, centro (metri, cavallo a riposo), raggio.
const ZONE := [
	["muso", "Head", Vector3(0.0, 1.80, -1.46), 0.17], ["muso", "Head", Vector3(0.0, 2.0, -1.28), 0.14],
	["collo", "Neck2", Vector3(0.0, 1.72, -0.88), 0.22], ["corpo", "Torso3", Vector3(0.0, 1.33, -0.48), 0.32],
	["corpo", "Torso2", Vector3(0.0, 1.30, -0.05), 0.36], ["corpo", "Back", Vector3(0.0, 1.33, 0.45), 0.36],
]

var c3: Cavallo3D
var macchie: Array[Node3D] = []
var _zone: Array = []           ## [nome, Node3D, raggio]
var _zampa: ZampaAlzata
var _tw: Tween
var _tw_zampa: Tween
var _materiale_fango: StandardMaterial3D
var _materiale_fango_chiaro: StandardMaterial3D


func _ready() -> void:
	c3 = Cavallo3D.new()
	add_child(c3)
	_zampa = ZampaAlzata.new()
	var sk := FormaCavallo.scheletro(c3)
	sk.add_child(_zampa)
	_zampa.asse_laterale = (FormaCavallo.da_scheletro(c3).basis.inverse() * Vector3.RIGHT).normalized()
	_crea_zone()


func imposta(c: Dictionary, oggi: int, colore_capezza: Color) -> void:
	c3.imposta(c, oggi)
	c3.attacco("Head").add_child(Briglia3D.crea(c3, true, colore_capezza))
	aggiorna_sporco(int(c.get("bisogni", {}).get("pulizia", 100)))


func aggiorna_sporco(pulizia: int) -> void:
	## Il fango dello shader (gambe e pancia) cala man mano che si spazzola.
	c3.sporco = clampf((100.0 - pulizia) / 100.0 * 1.3, 0.0, 1.0)


# ---------------------------------------------------------------- zone

func _crea_zone() -> void:
	for z in ZONE:
		_zone.append([z[0], _punto(z[1], z[2]), z[3]])
	# zoccoli: dal centro dei vertici degli zoccoli di ogni gamba, attaccati all'osso che li muove
	var d := FormaCavallo.vertici(c3, "zoccoli")
	for g in 4:
		var somma := Vector3.ZERO
		var quanti := 0
		var indice := -1
		for i in d.pos.size():
			var p: Vector3 = d.pos[i]
			if _gamba_di(p) == g:
				somma += p
				quanti += 1
				indice = i
		if quanti == 0:
			continue
		var centro := somma / quanti
		var osso := FormaCavallo.osso_principale(c3, "zoccoli", indice)
		_zone.append(["zoccolo%d" % g, _punto(osso, centro + Vector3(0, 0.06, 0)), 0.13])
		_zone.append(["zoccolo%d" % g, _punto(osso, centro + Vector3(0, 0.26, 0)), 0.1])


static func _gamba_di(p: Vector3) -> int:
	## Come le calze dello shader: 0 post. sx, 1 post. dx, 2 ant. sx, 3 ant. dx (sinistra del cavallo = −X).
	return (0 if p.z > 0.0 else 2) + (0 if p.x < 0.0 else 1)


func _punto(osso: String, dove: Vector3) -> Node3D:
	var n := Node3D.new()
	FormaCavallo.riposo(c3, osso).add_child(n)
	n.position = dove
	return n


func zona(origine: Vector3, direzione: Vector3) -> String:
	## Quale parte del cavallo tocca il raggio (mondo): "muso", "collo", "corpo", "zoccolo0".."zoccolo3" o "".
	var migliore := ""
	var t_min := INF
	var dir := direzione.normalized()
	for z in _zone:
		var c: Vector3 = (z[1] as Node3D).global_position
		var r: float = z[2]
		var oc := origine - c
		var b := oc.dot(dir)
		var disc := b * b - (oc.length_squared() - r * r)
		if disc < 0.0:
			continue
		var t := -b - sqrt(disc)
		if t > 0.0 and t < t_min:
			t_min = t
			migliore = z[0]
	return migliore


func aggiorna_ossa() -> void:
	## Rimette subito gli attacchi sulle ossa (senza aspettare un fotogramma: serve alle prove).
	for b in FormaCavallo.scheletro(c3).find_children("*", "BoneAttachment3D", false, false):
		(b as BoneAttachment3D).on_skeleton_update()


func posizione_zona(nome: String) -> Vector3:
	## Centro (mondo) della prima zona con quel nome: per le scritte e per mirare con la camera.
	for z in _zone:
		if z[0] == nome:
			return (z[1] as Node3D).global_position
	return global_position + Vector3(0, 1.2, 0)


# ---------------------------------------------------------------- fango

func prepara_macchie(quante: int, seme: int) -> void:
	for m in macchie:
		m.queue_free()
	macchie.clear()
	if _materiale_fango == null:
		_materiale_fango = Cinghie3D.materiale(FANGO, 1.0)
		_materiale_fango_chiaro = Cinghie3D.materiale(FANGO_CHIARO, 1.0)
	var rng := RandomNumberGenerator.new()  # posizione delle macchie: grafica, ripetibile per cavallo e giorno
	rng.seed = seme
	var d := FormaCavallo.vertici(c3, "corpo")
	var scelti: Array[Vector3] = []
	var prove := 0
	while scelti.size() < quante and prove < 600:
		prove += 1
		var i := rng.randi_range(0, d.pos.size() - 1)
		var p: Vector3 = d.pos[i]
		var n: Vector3 = d.nor[i]
		# gambe, pancia e fianchi bassi, sulle facce che guardano fuori; niente testa, dorso e sotto la pancia
		if p.y > 1.25 or p.z < -1.0 or n.y > 0.6 or n.y < -0.45 or n.x * signf(p.x) < -0.15:
			continue
		var vicina := false
		for q in scelti:
			if q.distance_to(p) < DISTANZA_MACCHIE:
				vicina = true
		if vicina:
			continue
		scelti.append(p)
		macchie.append(_macchia(FormaCavallo.osso_principale(c3, "corpo", i), p, n, rng))


func _macchia(osso: String, p: Vector3, n: Vector3, rng: RandomNumberGenerator) -> Node3D:
	var m := Node3D.new()
	m.name = "Macchia"
	FormaCavallo.riposo(c3, osso).add_child(m)
	var su := n.normalized()
	var lato := su.cross(Vector3.UP if absf(su.y) < 0.9 else Vector3.RIGHT).normalized()
	m.transform = Transform3D(Basis(lato, su, lato.cross(su)), p + su * 0.004)
	var sfera := SphereMesh.new()
	sfera.radius = 0.5
	sfera.height = 1.0
	sfera.radial_segments = 8
	sfera.rings = 4
	for k in 4:
		var b := MeshInstance3D.new()
		b.mesh = sfera
		b.material_override = _materiale_fango_chiaro if k == 3 else _materiale_fango
		var s := rng.randf_range(0.045, 0.075) * (0.6 if k == 3 else 1.0)
		b.scale = Vector3(s * rng.randf_range(1.0, 1.6), 0.018, s)
		b.position = Vector3(rng.randf_range(-0.03, 0.03), 0.004 * k, rng.randf_range(-0.03, 0.03))
		b.rotation.y = rng.randf_range(0.0, PI)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.add_child(b)
	return m


func macchia_visibile(m: Node3D, cam: Camera3D) -> bool:
	## Dalla parte della camera (non dietro il cavallo).
	var verso_cam := (cam.global_position - m.global_position).normalized()
	return m.global_basis.y.normalized().dot(verso_cam) > -0.05 and not cam.is_position_behind(m.global_position)


func togli_macchie(cam: Camera3D, pos_schermo: Vector2, raggio_px: float = RAGGIO_MACCHIA_PX) -> Array[Vector2]:
	## Toglie le macchie vicine al dito (coordinate della vista 3D). Torna dove erano sullo schermo.
	var tolte: Array[Vector2] = []
	for i in range(macchie.size() - 1, -1, -1):
		var m := macchie[i]
		if not macchia_visibile(m, cam):
			continue
		var s := cam.unproject_position(m.global_position)
		if s.distance_to(pos_schermo) <= raggio_px:
			tolte.append(s)
			macchie.remove_at(i)
			_sparisci(m)
	return tolte


func _sparisci(m: Node3D) -> void:
	if not m.is_inside_tree():
		m.free()
		return
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3(0.2, 1.0, 0.2), 0.25)
	tw.tween_callback(m.queue_free)


# ---------------------------------------------------------------- movimenti

func alza_zampa(g: int, tieni: float = 1.6) -> void:
	## Alza la gamba g e la tiene su per `tieni` secondi (poi la riappoggia da sola).
	if _tw_zampa and _tw_zampa.is_valid():
		_tw_zampa.kill()
	_zampa.gamba = g
	_zampa.alzata = 0.0
	_tw_zampa = create_tween()
	_tw_zampa.tween_property(_zampa, "alzata", 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tw_zampa.tween_interval(tieni)
	_tw_zampa.tween_property(_zampa, "alzata", 0.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func abbassa_zampa() -> void:
	if _tw_zampa and _tw_zampa.is_valid():
		_tw_zampa.kill()
	if not is_inside_tree():
		_zampa.alzata = 0.0
		return
	_tw_zampa = create_tween()
	_tw_zampa.tween_property(_zampa, "alzata", 0.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func zampa_alzata() -> float:
	return _zampa.alzata


func per_un_po(andatura: String, durata: float) -> void:
	## Un'andatura per qualche secondo (testa bassa per le coccole, mangia…), poi di nuovo fermo.
	c3.andatura(andatura)
	get_tree().create_timer(durata).timeout.connect(func():
		if is_instance_valid(c3) and c3.andatura_attuale == andatura:
			c3.andatura("fermo"))


func scuoti_testa() -> void:
	## "No": scuote la testa (animazione del modello), poi torna fermo.
	var ap: AnimationPlayer = c3.find_children("*", "AnimationPlayer", true, false)[0]
	if ap.has_animation("Idle_HitReact_Left"):
		ap.play("Idle_HitReact_Left", 0.15)
		ap.queue("Idle")


func vai_a_mangiare(bersaglio: Vector3, durata: float, origine_box: Vector3) -> void:
	## Cammina finché il muso arriva al bersaglio (mondo, a terra), mangia per `durata` secondi e resta lì.
	if _tw and _tw.is_valid():
		_tw.kill()
	var da := global_position
	var verso := Vector3(bersaglio.x - origine_box.x, 0.0, bersaglio.z - origine_box.z).normalized()
	if verso == Vector3.ZERO:
		verso = Vector3.FORWARD
	var arrivo := Vector3(bersaglio.x, da.y, bersaglio.z) - verso * PORTATA
	var giro := atan2(-verso.x, -verso.z)
	var angolo := rotation.y + wrapf(giro - rotation.y, -PI, PI)
	c3.andatura("passo")
	_tw = create_tween().set_parallel(true)
	var tempo := clampf(da.distance_to(arrivo) / 1.1, 0.4, 2.4)
	_tw.tween_property(self, "global_position", arrivo, tempo).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tw.tween_property(self, "rotation:y", angolo, minf(tempo, 0.9)).set_trans(Tween.TRANS_SINE)
	_tw.chain().tween_callback(func():
		c3.andatura("mangia")
		arrivato.emit())
	_tw.tween_interval(durata)
	_tw.chain().tween_callback(func(): c3.andatura("fermo"))
