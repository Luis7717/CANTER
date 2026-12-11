extends RefCounted
## Disegno delle parti del cavallo (gambe, testa, finimenti) per CavalloVista: funzioni statiche chiamate dentro il
## suo _draw (disegnano sul nodo passato). Si carica con preload.

const Forme := preload("res://scripts/vista/forme.gd")
const Manto := preload("res://scripts/vista/mantello_disegno.gd")

const CUOIO := Color(0.33, 0.18, 0.09)
const CUOIO_CHIARO := Color(0.47, 0.28, 0.14)
const METALLO := Color(0.80, 0.80, 0.78)
const SOTTOSELLA := Color(0.96, 0.95, 0.91)
const OCCHIO_SCURO := Color(0.09, 0.06, 0.05)


static func quad(v: Node2D, a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	v.draw_primitive(PackedVector2Array([a, b, c, d]), PackedColorArray([col, col, col, col]), PackedVector2Array())


static func poligono(v: Node2D, pts: PackedVector2Array, cols: PackedColorArray) -> void:
	## Poligono con colori per vertice; se è degenerato (gamba molto piegata) ripiega su un ventaglio di triangoli.
	if pts.size() < 3:
		return
	if not Geometry2D.triangulate_polygon(pts).is_empty():
		v.draw_polygon(pts, cols)
		return
	for i in range(1, pts.size() - 1):
		v.draw_primitive(PackedVector2Array([pts[0], pts[i], pts[i + 1]]),
			PackedColorArray([cols[0], cols[i], cols[i + 1]]), PackedVector2Array())


# ---------------------------------------------------------------- gambe

static func gamba(v: Node2D, g: Dictionary, info: Dictionary, c: Dictionary, k: Dictionary, lw: float,
		lontana: bool, col_cima: Color) -> void:
	## col_cima: colore del corpo dove la gamba vi entra (raccordo senza cuciture).
	var scuro := 0.24 if lontana else 0.0
	var ant: bool = g.ant
	var kw := float(k.kg) * lerpf(0.8, 1.0, float(k.crescita))
	var L: Array = Forme.LARG_ANT if ant else Forme.LARG_POST
	var a: Vector2 = g.a
	var m: Vector2 = g.m
	var f: Vector2 = g.f
	var h: Vector2 = g.h
	var rot := float(g.rot)
	var cor := h + Vector2(-1.0, -9.0).rotated(rot) * float(k.kg)
	var d1 := (m - a).normalized()
	var n1 := d1.orthogonal()
	var n2 := (f - m).normalized().orthogonal()
	var n3 := (cor - f).normalized().orthogonal()
	var wm := float(L[0]) * kw * 0.5
	var ws := float(L[1]) * kw * 0.5
	var wf := float(L[2]) * kw * 0.5
	var wp := float(L[3]) * kw * 0.5
	var wc := float(L[4]) * kw * 0.5
	var alto: Color = (info.alto as Color).darkened(scuro)
	var basso: Color = (info.basso as Color).darkened(scuro)
	var bianco := Manto.BIANCO.darkened(scuro * 0.8)
	var cont: Color = (c.contorno as Color).darkened(scuro * 0.5)
	var e := lw
	# contorno delle parti basse: la stessa sagoma un poco più larga, sotto
	quad(v, m + n2 * (ws + e), f + n2 * (wf + e), f - n2 * (wf + e), m - n2 * (ws + e), cont)
	quad(v, f + n3 * (wp + e), cor + n3 * (wc + e), cor - n3 * (wc + e), f - n3 * (wp + e), cont)
	v.draw_circle(m - n1 * (0.0 if ant else 1.5), wm * (0.88 if ant else 0.8) + e, cont)
	v.draw_circle(f - n2 * 1.2, wf + e, cont)
	# avambraccio o gamba: sagoma muscolosa che sfuma verso il colore basso (punti neri) vicino all'articolazione
	var verso_basso := alto.lerp(basso, 0.55 if bool(c.punti_neri) else 0.2)
	var sagoma := _sagoma_alta(g, d1, n1, wm, kw)
	var cols := PackedColorArray()
	var raccordo := col_cima.darkened(scuro)
	for i in sagoma.punti.size():
		var q := float(sagoma.quota[i])
		cols.append(raccordo.lerp(alto, smoothstep(0.0, 0.45, q)).lerp(verso_basso, smoothstep(0.35, 1.0, q)))
	poligono(v, sagoma.punti, cols)
	var dav: PackedVector2Array = sagoma.davanti
	var die: PackedVector2Array = sagoma.dietro
	v.draw_polyline(dav.slice(1), cont, e, true)
	v.draw_polyline(die.slice(0, die.size() - 2), cont, e, true)
	if bool(c.dun):
		for j in 3:
			var p := a.lerp(m, 0.6 + 0.12 * j)
			v.draw_line(p + n1 * wm * 1.1, p - n1 * wm * 0.7, Color(c.riga, 0.5), 1.3, true)
	quad(v, m + n2 * ws, f + n2 * wf, f - n2 * wf, m - n2 * ws, basso)
	v.draw_circle(m - n1 * (0.0 if ant else 1.5), wm * (0.88 if ant else 0.8), verso_basso.lerp(basso, 0.5))
	v.draw_circle(f - n2 * 1.2, wf, basso)
	quad(v, f + n3 * wp, cor + n3 * wc, cor - n3 * wc, f - n3 * wp, basso)
	var calza := int(info.calza)
	if calza > 0:
		var cima := f.lerp(m, 0.24 if calza == 1 else 0.88)
		var wcima := lerpf(wf, ws, 0.5 if calza == 1 else 1.0)
		quad(v, cima + n2 * wcima, f + n2 * wf, f - n2 * wf, cima - n2 * wcima, bianco)
		v.draw_circle(cima + n2 * 0.5, wcima * 0.98, bianco)
		v.draw_circle(f - n2 * 1.2, wf, bianco)
		quad(v, f + n3 * wp, cor + n3 * wc, cor - n3 * wc, f - n3 * wp, bianco)
	for pt in info.puntini:
		var t := float(pt[0])
		var p := a.lerp(m, t / 0.5) if t < 0.5 else m.lerp(f, (t - 0.5) / 0.5)
		v.draw_circle(p + n2 * float(pt[1]) * wm, float(pt[2]) * kw, (c.corpo as Color).darkened(scuro))
	zoccolo(v, h, rot, info, scuro, cont, float(k.kg) * lerpf(0.85, 1.0, float(k.crescita)), lw)


static func _sagoma_alta(g: Dictionary, d1: Vector2, n1: Vector2, wm: float, kw: float) -> Dictionary:
	## Avambraccio (anteriori) o gamba con il garretto (posteriori): bordo davanti e dietro curvi come i muscoli.
	var td: Vector2 = g.td
	var tb: Vector2 = g.tb
	var m: Vector2 = g.m
	var davanti_basso := m + n1 * wm
	var dietro_basso := m - n1 * wm
	var gonfio := 3.5 * kw
	var cav := 2.0 * kw
	if not g.ant:
		# punta del garretto, più in alto e indietro; tendine concavo fino alla natica
		dietro_basso = m - n1 * (wm + 2.5 * kw) - d1 * 3.0 * kw
		gonfio = 5.0 * kw
		cav = 7.0 * kw
	var c1 := td.lerp(davanti_basso, 0.42) + n1 * gonfio
	var c2 := dietro_basso.lerp(tb, 0.5) + n1 * cav
	var davanti := Forme.curva(td, c1, davanti_basso, 6)
	var dietro := Forme.curva(dietro_basso, c2, tb, 6)
	var punti := PackedVector2Array()
	var quota := []
	for i in davanti.size():
		punti.append(davanti[i])
		quota.append(float(i) / (davanti.size() - 1))
	for i in dietro.size():
		punti.append(dietro[i])
		quota.append(1.0 - float(i) / (dietro.size() - 1))
	return {"punti": punti, "quota": quota, "davanti": davanti, "dietro": dietro}


static func zoccolo(v: Node2D, h: Vector2, rot: float, info: Dictionary, scuro: float, cont: Color, k: float,
		lw: float) -> void:
	var pts := PackedVector2Array()
	for p in [Vector2(-6.0, 0.0), Vector2(7.0, 0.0), Vector2(2.8, -9.5), Vector2(-5.5, -8.5)]:
		pts.append(h + (p * k).rotated(rot))
	var col: Color = (info.zoccolo as Color).darkened(scuro)
	v.draw_colored_polygon(pts, col)
	if bool(info.striato):
		for s in [0.3, 0.6]:
			v.draw_line(pts[0].lerp(pts[1], s), pts[3].lerp(pts[2], s), col.darkened(0.35), 1.1, true)
	var chiuso := pts.duplicate()
	chiuso.append(pts[0])
	v.draw_polyline(chiuso, cont, lw * 0.9, true)
	v.draw_line(pts[3], pts[2], col.lightened(0.3), 1.2, true)


# ---------------------------------------------------------------- testa

static func testa(v: Node2D, s: Dictionary) -> void:
	## s: testa, testa_col, muso (poligoni), c (colori), k (proporzioni), orecchie (Vector2), bocca, occhio_chiuso,
	## lw, t, vento, briglia, col_testa.
	var c: Dictionary = s.c
	var k: Dictionary = s.k
	var lw: float = s.lw / float(k.kt)
	var col_testa: Color = s.col_testa
	var orecchie: Vector2 = s.orecchie
	orecchio(v, Vector2(-3.5, 1.0), orecchie.y, col_testa.darkened(0.25), true, c, lw)
	var profilo: PackedVector2Array = s.testa
	v.draw_polygon(profilo, s.testa_col)
	var pelle := Manto.PELLE_MUSO
	pelle.a = 0.35
	for poly in s.muso:
		v.draw_polygon(poly, Manto.sfumatura(poly, Color(pelle, 0.0), pelle, 40.0, 54.0))
	for poly in c.testa_segni:
		v.draw_polygon(poly, Manto.sfumatura(poly, Manto.BIANCO, Manto.BIANCO.lerp(Manto.BIANCO_OMBRA, 0.45), 0.0, 58.0))
	for pt in c.testa_puntini:
		v.draw_circle(pt[0], pt[1], pt[2])
	var ombra: Color = c.ombra
	# ganascia e cresta zigomatica
	v.draw_polyline(Forme.curva(Vector2(-2, 14), Vector2(-1, 37), Vector2(16, 42.5), 8), Color(ombra, 0.5), 1.1 * lw, true)
	v.draw_polyline(Forme.curva(Vector2(5, 22), Vector2(13, 24), Vector2(21, 34), 6), Color(ombra, 0.14), 1.0 * lw, true)
	occhio(v, c, k, bool(s.occhio_chiuso))
	# narice: virgola aperta in avanti, con l'ala sopra
	var n := Forme.NARICE
	v.draw_polyline(Forme.curva(n + Vector2(-3, -2.5), n + Vector2(2.5, -3.5), n + Vector2(1.5, 3.5), 6),
		Color(OCCHIO_SCURO, 0.85), 1.7, true)
	v.draw_polyline(Forme.curva(n + Vector2(-5, -4), n + Vector2(0, -7.5), n + Vector2(4, -4), 5), Color(ombra, 0.4), 1.0, true)
	var bocca := float(s.bocca)
	if bocca > 0.05:
		v.draw_colored_polygon(PackedVector2Array([Vector2(36.5, 52.5), Vector2(27, 51.5), Vector2(35.5, 52.5 + 4.5 * bocca)]),
			Color(0.25, 0.1, 0.1))
	v.draw_polyline(Forme.curva(Vector2(36.5, 52.5), Vector2(32, 53), Vector2(27.5, 51.5), 4), Color(OCCHIO_SCURO, 0.75), 1.1, true)
	v.draw_polyline(Forme.curva(Vector2(26, 56), Vector2(29, 54), Vector2(32.5, 55), 4), Color(ombra, 0.6), 1.0, true)
	v.draw_polyline(profilo.slice(0, Forme.I_FINE_GANASCIA * 3 + 1), c.contorno, lw, true)
	orecchio(v, Vector2.ZERO, orecchie.x, col_testa, false, c, lw)
	ciuffo(v, c, bool(k.puledro), float(s.t), float(s.vento))
	if bool(s.briglia):
		testiera(v)


static func occhio(v: Node2D, c: Dictionary, k: Dictionary, chiuso: bool) -> void:
	var o := Forme.OCCHIO
	var s := 1.0 + (1.0 - float(k.crescita)) * 0.3
	if chiuso:
		v.draw_polyline(Forme.curva(o + Vector2(-3.8, 0) * s, o + Vector2(0, 2.4) * s, o + Vector2(4.2, 0) * s, 5),
			OCCHIO_SCURO, 1.5, true)
		return
	var pts := PackedVector2Array()
	for p in [Vector2(-3.8, 0.4), Vector2(-1.4, -2.2), Vector2(2.3, -2.3), Vector2(4.5, 0.1), Vector2(1.6, 2.2), Vector2(-2.2, 1.9)]:
		pts.append(o + p * s)
	v.draw_colored_polygon(pts, OCCHIO_SCURO)
	if String(c.leopard) != "":
		v.draw_circle(o + Vector2(-2.9, 0.6) * s, 1.0 * s, Color(0.95, 0.93, 0.9))
	v.draw_circle(o + Vector2(0.6, -0.3) * s, 1.8 * s, Color(0.24, 0.14, 0.08))
	v.draw_circle(o + Vector2(1.5, -1.0) * s, 0.75 * s, Color(1, 1, 1, 0.9))
	v.draw_polyline(Forme.curva(o + Vector2(-4.6, 0.2) * s, o + Vector2(0, -4.6) * s, o + Vector2(5.0, -0.3) * s, 6),
		c.contorno, 1.0, true)
	v.draw_polyline(Forme.curva(o + Vector2(-3.5, -3.6) * s, o + Vector2(1, -6.5) * s, o + Vector2(4.8, -3.8) * s, 5),
		Color(c.ombra, 0.4), 0.9, true)


static func orecchio(v: Node2D, scarto: Vector2, angolo: float, col: Color, lontano: bool, c: Dictionary, lw: float) -> void:
	var base := Forme.BASE_ORECCHIO + scarto
	var pts := PackedVector2Array()
	var dentro := PackedVector2Array()
	for p in Forme.ORECCHIO:
		var q := p as Vector2
		pts.append(base + q.rotated(angolo - 0.1))
		dentro.append(base + Vector2(q.x * 0.5 + 0.7, q.y * 0.75 - 1.0).rotated(angolo - 0.1))
	v.draw_colored_polygon(pts, col)
	if not lontano:
		v.draw_colored_polygon(dentro, (c.ombra as Color).darkened(0.3))
	var bordo: Color = c.contorno
	if bool(c.punti_neri):
		v.draw_colored_polygon(PackedVector2Array([pts[2], pts[3], pts[4]]), Manto.NERO_PUNTI)
		bordo = Manto.NERO_PUNTI
	var chiuso := pts.duplicate()
	chiuso.append(pts[0])
	v.draw_polyline(chiuso, bordo, lw, true)


static func ciuffo(v: Node2D, c: Dictionary, puledro: bool, t: float, vento: float) -> void:
	## Ciuffo: ciocche che dalla nuca ricadono sulla fronte, tra gli occhi.
	var k := 0.5 if puledro else 1.0
	var onda := sin(t * 2.0) * 0.8 + vento * 3.0
	var pts := PackedVector2Array([Vector2(-3, -2), Vector2(4, -3), Vector2(9, 1) * k, Vector2(13 - onda, 8) * k,
		Vector2(15 - onda * 1.5, 14) * k, Vector2(11 - onda, 11.5) * k, Vector2(6, 7.5) * k, Vector2(0, 4)])
	v.draw_colored_polygon(pts, c.crini)
	v.draw_polyline(pts, Color(c.crini_scuro, 0.7), 1.0, true)
	v.draw_line(Vector2(3, 0), Vector2(11 - onda, 10) * k, Color(c.crini_luce, 0.6), 0.9, true)


static func testiera(v: Node2D) -> void:
	var w := 1.7
	v.draw_polyline(PackedVector2Array([Vector2(1, -1), Vector2(3, 17), Vector2(11, 36), Vector2(30, 51)]), CUOIO, w, true)
	v.draw_line(Vector2(3, 3), Vector2(11, 4.5), CUOIO, w, true)
	v.draw_polyline(Forme.curva(Vector2(31, 33), Vector2(25, 40), Vector2(16, 43), 5), CUOIO, w * 1.4, true)
	v.draw_polyline(Forme.curva(Vector2(0, 3), Vector2(-4, 14), Vector2(-1, 26), 5), CUOIO, w * 0.8, true)
	v.draw_arc(Forme.MORSO, 2.4, 0.0, TAU, 12, METALLO, 1.2, true)


# ---------------------------------------------------------------- finimenti

static func sella(v: Node2D, k: Dictionary) -> void:
	## Nel telaio del corpo: sottosella sagomato, sottopancia, sella da salto (paletta, seggio, troussequin),
	## quartiere, staffile e staffa.
	var pad := Forme.spline_chiusa(_punti(k, [Vector2(40, -158), Vector2(10, -150), Vector2(-24, -151), Vector2(-31, -136),
		Vector2(-26, -116), Vector2(16, -113), Vector2(42, -120), Vector2(47, -142)]), 4)
	v.draw_colored_polygon(pad, SOTTOSELLA)
	var chiuso := pad.duplicate()
	chiuso.append(pad[0])
	v.draw_polyline(chiuso, Color(0.62, 0.52, 0.40), 1.3, true)
	v.draw_polyline(Forme.scosta(chiuso, 3.5), Color(0.70, 0.60, 0.46, 0.6), 1.0, true)
	v.draw_line(Forme.nel_corpo(Vector2(20, -124), k), Forme.nel_corpo(Vector2(27, -87), k), Color(0.22, 0.17, 0.13), 6.0)
	var seduta := Forme.spline_chiusa(_punti(k, [Vector2(35, -159), Vector2(29, -164), Vector2(18, -158), Vector2(2, -155),
		Vector2(-14, -158), Vector2(-23, -164), Vector2(-29, -160), Vector2(-24, -150), Vector2(32, -150)]), 4)
	v.draw_colored_polygon(seduta, CUOIO)
	var bordo := seduta.duplicate()
	bordo.append(seduta[0])
	v.draw_polyline(bordo, CUOIO.darkened(0.35), 1.0, true)
	var quartiere := Forme.spline_chiusa(_punti(k, [Vector2(32, -150), Vector2(6, -152), Vector2(-12, -150), Vector2(-14, -134),
		Vector2(-6, -122), Vector2(18, -120), Vector2(33, -132)]), 4)
	v.draw_colored_polygon(quartiere, CUOIO_CHIARO)
	var q2 := quartiere.duplicate()
	q2.append(quartiere[0])
	v.draw_polyline(q2, CUOIO.darkened(0.3), 1.2, true)
	v.draw_polyline(Forme.scosta(q2, 2.5), Color(CUOIO_CHIARO.lightened(0.25), 0.7), 0.8, true)
	var su := Forme.nel_corpo(Vector2(4, -150), k)
	var giu := Forme.nel_corpo(Vector2(6, -110), k)
	v.draw_line(su, giu, CUOIO, 2.4)
	v.draw_polyline(PackedVector2Array([giu + Vector2(-5, 0), giu + Vector2(-6.5, 8), giu + Vector2(6.5, 8), giu + Vector2(5, 0),
		giu + Vector2(-5, 0)]), METALLO, 1.8, true)


static func _punti(k: Dictionary, lista: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in lista:
		out.append(Forme.nel_corpo(p, k))
	return out


static func redini(v: Node2D, morso: Vector2, mano: Vector2) -> void:
	var c := (morso + mano) * 0.5 + Vector2(0, 14)
	v.draw_polyline(Forme.curva(morso, c, mano, 10), CUOIO, 1.8, true)
