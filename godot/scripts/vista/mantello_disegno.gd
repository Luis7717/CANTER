extends RefCounted
## Prepara una volta sola (in CavalloVista.imposta) colori e motivi del mantello: macchie tobiano, leopard, pomellature,
## segni bianchi della testa, balzane. Tutto in coordinate dei telai (corpo, collo come (t, s), testa), così il disegno
## di ogni fotogramma deve solo trasformare. Si carica con preload.
##
## Segni (da Cavallo.segni): testa "stella" | "lista" | "lista larga" | "fiore" | "muso bianco";
## calze[4] con 0 niente, 1 balzana bassa (pastorale e nodello), 2 balzana alta (fino al ginocchio/garretto).
## Indice delle calze: 0 posteriore sinistro, 1 posteriore destro, 2 anteriore sinistro, 3 anteriore destro
## (il lato sinistro è quello vicino, che si vede quando il cavallo guarda a destra).

const Forme := preload("res://scripts/vista/forme.gd")

const BIANCO := Color(0.97, 0.96, 0.93)
const BIANCO_OMBRA := Color(0.78, 0.77, 0.75)
const ZOCCOLO := Color(0.23, 0.20, 0.18)
const ZOCCOLO_CHIARO := Color(0.80, 0.72, 0.58)
const PELLE_MUSO := Color(0.16, 0.13, 0.13)
const NERO_PUNTI := Color(0.09, 0.075, 0.07)


static func prepara(m: Dictionary, segni: Dictionary, seme: int, corpo: PackedVector2Array,
		testa: PackedVector2Array, k: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seme
	var c := _colori(m)
	c["macchie"] = []        # poligoni bianchi o colorati nel telaio del corpo: {poly, base}
	c["puntini"] = []        # cerchi nel telaio del corpo: [centro, raggio, colore]
	c["collo_puntini"] = []  # [t, s, raggio, colore] sul collo
	c["collo_bianco"] = 0.0  # tobiano: quanto della base del collo è bianca (0..1 lungo il collo)
	c["testa_segni"] = []    # poligoni bianchi nel telaio della testa
	c["testa_puntini"] = []  # [centro, raggio, colore]
	c["testa_scura"] = false
	c["gambe"] = []          # per gamba: {alto, basso, calza (0,1,2), zoccolo, puntini}
	var leo := String(m.get("leopard", ""))
	if bool(m.get("tobiano", false)):
		_tobiano(c, corpo, k, rng)
	match leo:
		"leopardato":
			_leopardato(c, corpo, rng, 70, 2.6, 5.2)
		"fewspot":
			_fewspot(c, corpo, rng)
		"coperta":
			_coperta(c, corpo, k, rng)
	var g := float(m.get("grigio", 0.0))
	if g > 0.12 and g < 0.88:
		_pomellature(c, corpo, g, rng)
	_segni_testa(c, String(segni.get("testa", "")), testa, rng)
	_gambe(c, m, segni.get("calze", [0, 0, 0, 0]), rng)
	return c


static func _colori(m: Dictionary) -> Dictionary:
	var corpo: Color = m.get("corpo", Color(0.45, 0.24, 0.12))
	var crini: Color = m.get("crini", corpo.darkened(0.3))
	var lum := corpo.get_luminance()
	var luce := corpo.lightened(0.16) if lum > 0.12 else corpo.lerp(Color(0.42, 0.44, 0.50), 0.32)
	var leo := String(m.get("leopard", ""))
	var base := corpo
	if leo == "leopardato" or leo == "fewspot":
		base = BIANCO
	var g := float(m.get("grigio", 0.0))
	var gamba := corpo.darkened(0.08)
	if g > 0.0:
		gamba = corpo.darkened(0.32 * (1.0 - g))
	return {
		"corpo": corpo, "base": base, "luce": luce if base == corpo else BIANCO.lightened(0.3),
		"ombra": corpo.darkened(0.32) if base == corpo else BIANCO_OMBRA,
		"crini": crini, "crini_scuro": crini.darkened(0.35), "crini_luce": crini.lightened(0.18),
		"punti": NERO_PUNTI if bool(m.get("punti_neri", false)) else gamba,
		"punti_neri": bool(m.get("punti_neri", false)),
		"gamba": gamba if base == corpo else BIANCO,
		"contorno": corpo.darkened(0.55) if lum > 0.2 else corpo.darkened(0.7).lerp(Color.BLACK, 0.4),
		"dun": bool(m.get("dun", false)),
		"riga": crini.darkened(0.15) if bool(m.get("punti_neri", false)) else corpo.darkened(0.38),
		"grigio": g,
		"leopard": leo,
		"tobiano": bool(m.get("tobiano", false)),
	}


static func sfumatura(poly: PackedVector2Array, luce: Color, ombra: Color, y0: float, y1: float) -> PackedColorArray:
	## Colori per vertice: chiaro in alto (y0), scuro in basso (y1). Lineare in y: esatto anche dopo la triangolazione.
	var out := PackedColorArray()
	for p in poly:
		out.append(luce.lerp(ombra, clampf((p.y - y0) / (y1 - y0), 0.0, 1.0)))
	return out


static func _clip(c: Dictionary, blob: PackedVector2Array, corpo: PackedVector2Array, base: Color) -> void:
	for poly in Geometry2D.intersect_polygons(blob, corpo):
		c.macchie.append({"poly": poly, "base": base})


static func _tobiano(c: Dictionary, corpo: PackedVector2Array, k: Dictionary, rng: RandomNumberGenerator) -> void:
	## Grandi macchie bianche dai bordi netti che attraversano il dorso; gambe bianche; base del collo spesso bianca.
	var kx := float(k.kx)
	var ky := float(k.ky)
	var y := Forme.Y_ATTACCO * float(k.kg)
	var cx := rng.randf_range(-35.0, 0.0) * kx
	_clip(c, Forme.macchia(Vector2(cx, y - 45.0 * ky), Vector2(rng.randf_range(32, 46) * kx, 50.0 * ky), rng, 30, 0.24),
		corpo, BIANCO)
	if rng.randf() < 0.75:
		_clip(c, Forme.macchia(Vector2(-88.0 * kx, y - 30.0 * ky), Vector2(24 * kx, 30 * ky), rng, 24, 0.26), corpo, BIANCO)
	if rng.randf() < 0.6:
		_clip(c, Forme.macchia(Vector2(62.0 * kx, y - 34.0 * ky), Vector2(24 * kx, 28 * ky), rng, 24, 0.26), corpo, BIANCO)
		c.collo_bianco = rng.randf_range(0.2, 0.45)


static func _puntini_in(c: Dictionary, area: PackedVector2Array, n: int, r0: float, r1: float, col: Color,
		rng: RandomNumberGenerator) -> void:
	var r := Rect2(area[0], Vector2.ZERO)
	for p in area:
		r = r.expand(p)
	var messi := 0
	var prove := 0
	while messi < n and prove < n * 8:
		prove += 1
		var p := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
		if Geometry2D.is_point_in_polygon(p, area):
			c.puntini.append([p, rng.randf_range(r0, r1), col])
			messi += 1


static func _leopardato(c: Dictionary, corpo: PackedVector2Array, rng: RandomNumberGenerator, n: int,
		r0: float, r1: float) -> void:
	var col: Color = c.corpo
	_puntini_in(c, corpo, n, r0, r1, col, rng)
	for i in 14:
		c.collo_puntini.append([rng.randf_range(0.05, 0.95), rng.randf_range(0.1, 0.9), rng.randf_range(r0, r1) * 0.9, col])
	for i in 5:
		c.testa_puntini.append([Vector2(rng.randf_range(4, 22), rng.randf_range(8, 36)), rng.randf_range(1.5, 3.0), col])


static func _fewspot(c: Dictionary, corpo: PackedVector2Array, rng: RandomNumberGenerator) -> void:
	## Quasi tutto bianco: restano poche macchie e un po' di colore sulla testa e alle ginocchia.
	_puntini_in(c, corpo, 9, 2.0, 3.6, c.corpo, rng)
	for i in 3:
		c.collo_puntini.append([rng.randf_range(0.1, 0.9), rng.randf_range(0.2, 0.8), 2.4, c.corpo])
	c.testa_puntini.append([Vector2(12, 15), 6.5, (c.corpo as Color).lerp(BIANCO, 0.25)])
	c.testa_puntini.append([Vector2(30, 46), 5.5, (c.corpo as Color).lerp(BIANCO, 0.35)])


static func _coperta(c: Dictionary, corpo: PackedVector2Array, k: Dictionary, rng: RandomNumberGenerator) -> void:
	## Coperta bianca sulla groppa e sui reni, con macchie del colore di base dentro.
	var kx := float(k.kx)
	var ky := float(k.ky)
	var y := Forme.Y_ATTACCO * float(k.kg)
	var blob := Forme.macchia(Vector2(-64.0 * kx, y - 50.0 * ky), Vector2(50.0 * kx, 32.0 * ky), rng, 28, 0.12)
	var prima: int = c.macchie.size()
	_clip(c, blob, corpo, BIANCO)
	for i in range(prima, c.macchie.size()):
		_puntini_in(c, c.macchie[i].poly, 14, 1.8, 3.6, c.corpo, rng)


static func _pomellature(c: Dictionary, corpo: PackedVector2Array, g: float, rng: RandomNumberGenerator) -> void:
	## Grigio a metà strada: pomelli chiari e morbidi (due cerchi sovrapposti) sparsi su groppa, costato e spalla,
	## separati da una rete più scura; pochi sul ventre.
	var forza := sin(PI * clampf((g - 0.12) / 0.76, 0.0, 1.0))
	var chiaro: Color = (c.corpo as Color).lerp(BIANCO, 0.6)
	var r := Rect2(corpo[0], Vector2.ZERO)
	for p in corpo:
		r = r.expand(p)
	var scala := clampf(r.size.x / 190.0, 0.6, 1.0)
	var messi := []
	var prove := 0
	while messi.size() < 60 and prove < 900:
		prove += 1
		var p := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y - r.size.y * 0.22))
		if not Geometry2D.is_point_in_polygon(p, corpo):
			continue
		var raggio := rng.randf_range(3.2, 6.0) * scala
		var libero := true
		for q in messi:
			if p.distance_to(q[0]) < (raggio + float(q[1])) * 1.05:
				libero = false
				break
		if libero:
			messi.append([p, raggio])
	for q in messi:
		var ombra_y := clampf((q[0].y - r.position.y) / r.size.y, 0.0, 1.0)
		var a := 0.5 * forza * (1.0 - 0.6 * ombra_y)
		c.puntini.append([q[0], q[1], Color(chiaro, a)])
		c.puntini.append([q[0], q[1] * 0.62, Color(chiaro, a)])
	c["pomelli_forza"] = forza


static func _segni_testa(c: Dictionary, segno: String, testa: PackedVector2Array, rng: RandomNumberGenerator) -> void:
	var blob := PackedVector2Array()
	match segno:
		"stella":
			blob = Forme.macchia(Vector2(16, 9), Vector2(5.0, 4.2), rng, 12, 0.25)
		"lista":
			blob = _lista(4.0, 2.6, 41.0)
		"lista larga":
			blob = _lista(9.0, 5.5, 54.0)
		"fiore":
			blob = Forme.macchia(Vector2(36, 44), Vector2(4.0, 3.6), rng, 12, 0.2)
		"muso bianco":
			blob = Forme.macchia(Vector2(35, 51), Vector2(9.0, 8.0), rng, 16, 0.12)
	if blob.is_empty():
		return
	for poly in Geometry2D.intersect_polygons(blob, testa):
		c.testa_segni.append(poly)


static func _lista(larga: float, stretta: float, fino_a: float) -> PackedVector2Array:
	## Striscia lungo il profilo del muso, dalla fronte a quota fino_a (più larga in alto).
	var fuori := PackedVector2Array()
	var dentro := PackedVector2Array()
	for idx in Forme.FRONTE:
		var p: Vector2 = Forme.TESTA[idx]
		if p.y > fino_a:
			break
		var a: Vector2 = Forme.TESTA[maxi(idx - 1, 0)]
		var b: Vector2 = Forme.TESTA[idx + 1]
		var t := (b - a).normalized()
		var n := Vector2(-t.y, t.x)  # verso l'interno della testa
		var w := lerpf(larga, stretta, clampf(p.y / fino_a, 0.0, 1.0))
		if p.y < 8.0:
			w *= 0.7
		fuori.append(p - n * 4.0)
		dentro.append(p + n * w)
	if fino_a > 48.0:
		fuori.append(Vector2(41, 57))
		dentro.append(Vector2(30, 52))
	dentro.reverse()
	fuori.append_array(dentro)
	return fuori


static func _gambe(c: Dictionary, m: Dictionary, calze: Array, rng: RandomNumberGenerator) -> void:
	var leo: String = c.leopard
	var tobiano: bool = c.tobiano
	for i in 4:
		var calza := int(calze[i]) if i < calze.size() else 0
		if tobiano:
			calza = maxi(calza, 2)
		var alto: Color = c.gamba
		var basso: Color = c.punti
		if leo == "leopardato" or leo == "fewspot":
			alto = BIANCO
			basso = BIANCO if leo == "fewspot" else BIANCO.lerp(c.corpo, 0.08)
		var puntini := []
		if leo == "leopardato":
			for j in 3:
				puntini.append([rng.randf_range(0.15, 0.9), rng.randf_range(-0.3, 0.3), rng.randf_range(1.8, 3.2)])
		var zoccolo := ZOCCOLO_CHIARO if calza > 0 else ZOCCOLO
		c.gambe.append({"alto": alto, "basso": basso, "calza": calza, "zoccolo": zoccolo, "puntini": puntini,
			"striato": leo != ""})
