class_name FormePaesaggio
extends RefCounted
## Gli strati di ogni sentiero (dal più lontano al più vicino) e le forme che li compongono: alberi, abeti, felci,
## canne, ciuffi d'erba, sassi. Disegna sul PaesaggioSentiero `p` (che dà parallasse, rumore e tinta dell'ora).

var p: PaesaggioSentiero


func _init(paesaggio: PaesaggioSentiero) -> void:
	p = paesaggio


# ---------------------------------------------------------------- bosco

func bosco() -> void:
	var yo := p.y_orizzonte
	var yt := p.y_terra
	p.riempi_sotto(p.profilo(0.05, yo - 10.0, 46.0, 260.0, 11), p.tinta(Color(0.36, 0.48, 0.44), 0.62))
	p.riempi_sotto(p.profilo(0.12, yo + 26.0, 30.0, 34.0, 21, false, 4.0), p.tinta(Color(0.20, 0.34, 0.24), 0.42))
	# alberi del piano medio
	p.per_ogni(0.32, 74.0, 90.0, 31, func(i: int, x: float) -> void:
		var alto := 260.0 + 140.0 * p.h(i, 32)
		latifoglia(Vector2(x, yt - 52.0), alto, 9.0 + 5.0 * p.h(i, 33), 0.26, i))
	# lame di luce filtrata
	p.per_ogni(0.22, 150.0, 260.0, 41, func(i: int, x: float) -> void:
		if p.h(i, 42) < 0.45:
			return
		var w := 22.0 + 30.0 * p.h(i, 43)
		var dx := 150.0
		var col := Color(PaesaggioSentiero.ORE[p.ora].sole, 0.075 + 0.03 * sin(p.tempo() * 0.7 + i))
		p.draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + w, 0),
			Vector2(x + w + dx, yt), Vector2(x + dx - w * 0.4, yt)]), col))
	# sottobosco e terreno
	p.banda(yt - 58.0, p.dimensione.y + 4.0, p.tinta(Color(0.22, 0.30, 0.16), 0.15), p.tinta(Color(0.18, 0.15, 0.09)))
	p.disegna_soggetti()
	p.per_ogni(0.62, 46.0, 60.0, 51, func(i: int, x: float) -> void:
		felce(Vector2(x, yt - 26.0), 26.0 + 22.0 * p.h(i, 52), p.tinta(Color(0.24, 0.44, 0.20).lerp(Color(0.40, 0.52, 0.20), p.h(i, 53)), 0.08), i))
	# grandi tronchi vicini che incorniciano la scena
	p.per_ogni(0.82, 290.0, 80.0, 61, func(i: int, x: float) -> void:
		tronco_grande(Vector2(x, yt - 6.0), 30.0 + 14.0 * p.h(i, 62), i))
	_volta_di_foglie(0.7)
	sentiero_terra(Color(0.50, 0.38, 0.24), Color(0.42, 0.33, 0.22))


func _volta_di_foglie(k: float) -> void:
	## Chiome in alto, sopra il cielo: il bosco "chiude" lo schermo e la luce passa tra le foglie.
	p.per_ogni(k, 38.0, 60.0, 71, func(i: int, x: float) -> void:
		var y := 18.0 + 70.0 * p.h(i, 72)
		var r := 34.0 + 26.0 * p.h(i, 73)
		var base := Color(0.14, 0.28, 0.14).lerp(Color(0.22, 0.38, 0.16), p.h(i, 74))
		p.draw_circle(Vector2(x, y), r, p.tinta(base))
		p.draw_circle(Vector2(x + r * 0.3, y + r * 0.25), r * 0.55, p.tinta(base.lightened(0.18))))


# ---------------------------------------------------------------- lago

func lago() -> void:
	var yo := p.y_orizzonte
	var yt := p.y_terra
	var monti := p.profilo(0.04, yo + 4.0, 190.0, 150.0, 101, true)
	var col_monti := p.tinta(Color(0.36, 0.42, 0.56), 0.55)
	p.riempi_sotto(monti, col_monti)
	_neve(monti, yo - 70.0, 0.55)
	var riva := p.profilo(0.1, yo + 2.0, 14.0, 26.0, 111, false, 4.0)
	p.riempi_sotto(riva, p.tinta(Color(0.18, 0.30, 0.22), 0.45))
	# acqua
	var y_riva := yt - 30.0
	var o: Dictionary = PaesaggioSentiero.ORE[p.ora]
	p.banda(yo + 2.0, y_riva, p.tinta(Color(o.basso, 1.0).lerp(Color(0.40, 0.55, 0.66), 0.35), 0.1), p.tinta(Color(0.16, 0.32, 0.40)))
	# riflesso dei monti e della riva
	var rifl := PackedVector2Array()
	for q in monti:
		rifl.append(Vector2(q.x, yo + 2.0 + (yo + 2.0 - q.y) * 0.7))
	rifl.append(Vector2(monti[monti.size() - 1].x, yo + 2.0))
	rifl.append(Vector2(monti[0].x, yo + 2.0))
	p.draw_colored_polygon(rifl, Color(col_monti.darkened(0.15), 0.32))
	# riflesso del sole e increspature
	var sp: Vector2 = o.sole_pos
	var xs := sp.x * p.dimensione.x
	for r in 14:
		var t := float(r) / 13.0
		var y := lerpf(yo + 6.0, y_riva - 6.0, t * t)
		var w := lerpf(16.0, 60.0, t) * (0.6 + 0.4 * sin(p.tempo() * 1.3 + r * 1.7))
		p.draw_line(Vector2(xs - w, y), Vector2(xs + w, y), Color(o.sole, 0.45 * (1.0 - t * 0.6)), 2.0)
	for r in 9:
		var t := float(r + 1) / 10.0
		var y := lerpf(yo + 8.0, y_riva - 4.0, t * t)
		var k := 0.1 + 0.5 * t
		p.per_ogni(k, 60.0, 40.0, 120 + r, func(i: int, x: float) -> void:
			var l := 10.0 + 26.0 * p.h(i, 130 + r) * t
			p.draw_line(Vector2(x, y), Vector2(x + l, y), Color(1, 1, 1, 0.10 + 0.18 * t), 1.5), p.tempo() * 4.0 * t)
	p.disegna_soggetti()
	# canneto lungo la riva
	p.per_ogni(0.55, 34.0, 40.0, 141, func(i: int, x: float) -> void:
		if p.h(i, 142) < 0.35:
			return
		for j in 5:
			canna(Vector2(x + j * 7.0, y_riva + 6.0), 60.0 + 50.0 * p.h(i * 5 + j, 143), i * 5 + j))
	# riva erbosa e sentiero di ghiaia
	var prato := p.profilo(0.7, y_riva + 4.0, 6.0, 40.0, 151, false, 8.0)
	p.riempi_sotto(prato, p.tinta(Color(0.36, 0.50, 0.24)))
	p.per_ogni(0.7, 22.0, 30.0, 152, func(i: int, x: float) -> void:
		ciuffo(Vector2(x, yt - 12.0), 12.0 + 12.0 * p.h(i, 153), p.tinta(Color(0.30, 0.46, 0.20)), i))
	sentiero_terra(Color(0.74, 0.68, 0.56), Color(0.62, 0.57, 0.48))


# ---------------------------------------------------------------- spiaggia

func spiaggia() -> void:
	var yo := p.y_orizzonte
	var yt := p.y_terra
	var o: Dictionary = PaesaggioSentiero.ORE[p.ora]
	# promontorio lontano
	var costa := p.profilo(0.03, yo + 2.0, 70.0, 220.0, 201)
	for i in costa.size():
		var q := costa[i]
		var quanto := clampf((p.crinale(q.x + p.scorri(0.03), 300.0, 205) - 0.45) * 4.0, 0.0, 1.0)
		costa[i] = Vector2(q.x, minf(yo + 2.0, lerpf(yo + 2.0, q.y, quanto)))
	p.riempi_sotto(costa, p.tinta(Color(0.38, 0.46, 0.44), 0.6))
	# mare
	var y_bagnasciuga := yt - 46.0
	p.banda(yo + 1.0, y_bagnasciuga, p.tinta(Color(o.basso, 1.0).lerp(Color(0.25, 0.52, 0.64), 0.55), 0.05), p.tinta(Color(0.10, 0.42, 0.50)))
	var xs: float = o.sole_pos.x * p.dimensione.x
	for r in 16:
		var t := float(r) / 15.0
		var y := lerpf(yo + 4.0, y_bagnasciuga - 8.0, t * t)
		var w := lerpf(10.0, 50.0, t) * (0.5 + 0.5 * sin(p.tempo() * 2.0 + r * 2.3))
		p.draw_line(Vector2(xs - w, y), Vector2(xs + w * 0.7, y), Color(o.sole, 0.5 * (1.0 - t * 0.5)), 2.0)
	# onde: creste di schiuma che avanzano
	for r in 7:
		var t := float(r + 1) / 8.0
		var y := lerpf(yo + 8.0, y_bagnasciuga - 6.0, t * t) + sin(p.tempo() * 0.9 + r) * 2.0
		p.per_ogni(0.08 + 0.5 * t, 90.0, 80.0, 210 + r, func(i: int, x: float) -> void:
			var l := 24.0 + 70.0 * p.h(i, 220 + r) * t
			var pts := PackedVector2Array()
			for s in 7:
				var u := float(s) / 6.0
				pts.append(Vector2(x + u * l, y - sin(u * PI) * 3.0 * t))
			p.draw_polyline(pts, Color(1, 1, 1, 0.22 + 0.4 * t), 1.0 + 2.0 * t), p.tempo() * 10.0 * t)
	p.disegna_soggetti()
	# battigia: sabbia bagnata e velo d'acqua che va e viene
	p.banda(y_bagnasciuga, yt + 20.0, p.tinta(Color(0.70, 0.62, 0.48)), p.tinta(Color(0.80, 0.71, 0.54)))
	var onda := 0.5 + 0.5 * sin(p.tempo() * 0.8)
	var velo := PackedVector2Array()
	var schiuma := PackedVector2Array()
	var x := -10.0
	while x <= p.dimensione.x + 10.0:
		var y := y_bagnasciuga + 4.0 + 14.0 * onda + 5.0 * sin((x + p.scorri(0.85)) * 0.03 + p.tempo())
		schiuma.append(Vector2(x, y))
		x += 10.0
	velo.append_array(schiuma)
	velo.append(Vector2(p.dimensione.x + 10.0, y_bagnasciuga - 2.0))
	velo.append(Vector2(-10.0, y_bagnasciuga - 2.0))
	p.draw_colored_polygon(velo, Color(p.tinta(Color(0.55, 0.75, 0.78)), 0.55))
	p.draw_polyline(schiuma, Color(1, 1, 1, 0.85), 3.0)
	# gabbiani
	for g in 3:
		var gx := fmod(p.tempo() * (14.0 + g * 5.0) + g * 150.0, p.dimensione.x + 80.0) - 40.0
		var gy := yo * (0.35 + 0.12 * g) + sin(p.tempo() * 1.5 + g) * 6.0
		var ali := 5.0 + 3.0 * sin(p.tempo() * 5.0 + g * 2.0)
		p.draw_polyline(PackedVector2Array([Vector2(gx - 9, gy - ali), Vector2(gx - 3, gy - 1), Vector2(gx, gy + 1),
			Vector2(gx + 3, gy - 1), Vector2(gx + 9, gy - ali)]), p.tinta(Color(0.25, 0.25, 0.28), 0.3), 1.6)
	sentiero_sabbia()


# ---------------------------------------------------------------- montagna

func montagna() -> void:
	var yo := p.y_orizzonte
	var yt := p.y_terra
	var cime := p.profilo(0.03, yo - 10.0, 250.0, 170.0, 301, true, 5.0)
	p.riempi_sotto(cime, p.tinta(Color(0.42, 0.46, 0.58), 0.55))
	_neve(cime, yo - 105.0, 0.45)
	var seconde := p.profilo(0.07, yo + 30.0, 150.0, 120.0, 311, true, 5.0)
	p.riempi_sotto(seconde, p.tinta(Color(0.30, 0.36, 0.44), 0.4))
	_neve(seconde, yo - 40.0, 0.3)
	# collina con l'abetaia
	var k_bosco := 0.18
	var colle := p.profilo(k_bosco, yo + 70.0, 46.0, 200.0, 321)
	p.riempi_sotto(colle, p.tinta(Color(0.20, 0.32, 0.24), 0.3))
	p.per_ogni(k_bosco, 13.0, 20.0, 322, func(i: int, x: float) -> void:
		var y := yo + 70.0 - 46.0 * p.crinale(x + p.scorri(k_bosco), 200.0, 321)
		abete(Vector2(x, y + 8.0 + 14.0 * p.h(i, 323)), 34.0 + 26.0 * p.h(i, 324), p.tinta(Color(0.12, 0.24, 0.18), 0.32)))
	p.disegna_soggetti()
	# prato d'alpeggio con fiori
	var prato := p.profilo(0.4, yt - 48.0, 22.0, 160.0, 331)
	p.riempi_sotto(prato, p.tinta(Color(0.44, 0.60, 0.28)))
	p.banda(yt - 30.0, p.dimensione.y + 4.0, Color(0, 0, 0, 0), p.tinta(Color(0.30, 0.44, 0.18)))
	var colori_fiori := [Color(0.95, 0.92, 0.85), Color(0.95, 0.80, 0.25), Color(0.62, 0.45, 0.80), Color(0.90, 0.40, 0.45)]
	p.per_ogni(0.45, 9.0, 10.0, 332, func(i: int, x: float) -> void:
		var y := yt - 40.0 + 30.0 * p.h(i, 333)
		p.draw_circle(Vector2(x, y), 1.6 + 1.2 * p.h(i, 334), p.tinta(colori_fiori[i % 4])))
	p.per_ogni(0.62, 260.0, 80.0, 341, func(i: int, x: float) -> void:
		if p.h(i, 342) < 0.3:
			return
		abete(Vector2(x, yt - 34.0), 150.0 + 80.0 * p.h(i, 343), p.tinta(Color(0.10, 0.22, 0.15), 0.05)))
	p.per_ogni(0.72, 120.0, 40.0, 351, func(i: int, x: float) -> void:
		if p.h(i, 352) < 0.5:
			return
		sasso(Vector2(x, yt - 16.0), 14.0 + 12.0 * p.h(i, 353), p.tinta(Color(0.52, 0.50, 0.48))))
	sentiero_terra(Color(0.56, 0.50, 0.42), Color(0.46, 0.42, 0.37))


func _neve(linea: PackedVector2Array, quota: float, ondulazione: float) -> void:
	## Cappucci di neve: la parte del monte sopra la quota (bordo inferiore frastagliato), a strisce verticali.
	var col := p.tinta(Color(0.97, 0.97, 1.0), 0.2)
	var colori := PackedColorArray([col, col, col, col])
	var sc := p.scorri(0.04)
	for i in range(linea.size() - 1):
		var a := linea[i]
		var b := linea[i + 1]
		var sa := quota + 26.0 * ondulazione * sin((a.x + sc) * 0.05) + 9.0 * cos((a.x + sc) * 0.23)
		var sb := quota + 26.0 * ondulazione * sin((b.x + sc) * 0.05) + 9.0 * cos((b.x + sc) * 0.23)
		if a.y >= sa and b.y >= sb:
			continue
		p.draw_primitive(PackedVector2Array([a, b, Vector2(b.x, maxf(b.y, sb)), Vector2(a.x, maxf(a.y, sa))]),
			colori, PackedVector2Array())


# ---------------------------------------------------------------- sentiero e primo piano

func sentiero_terra(chiaro: Color, scuro: Color) -> void:
	var yt := p.y_terra
	var bordo_su := PackedVector2Array()
	var x := -10.0
	while x <= p.dimensione.x + 10.0:
		bordo_su.append(Vector2(x, yt - 12.0 + 3.0 * p.rumore((x + p.scorri(1.0)) / 30.0, 401)))
		x += 10.0
	p.riempi_sotto(bordo_su, p.tinta(scuro))
	p.banda(yt - 8.0, yt + 18.0, p.tinta(chiaro), p.tinta(scuro))
	p.per_ogni(1.0, 26.0, 20.0, 402, func(i: int, x2: float) -> void:
		var y := yt - 6.0 + 22.0 * p.h(i, 403)
		p.ellisse(Vector2(x2, y), 3.0 + 4.0 * p.h(i, 404), 2.0 + 1.5 * p.h(i, 405), p.tinta(scuro.darkened(0.25))))


func sentiero_sabbia() -> void:
	var yt := p.y_terra
	p.banda(yt - 10.0, yt + 20.0, p.tinta(Color(0.88, 0.80, 0.63)), p.tinta(Color(0.84, 0.75, 0.58)))
	p.per_ogni(1.0, 18.0, 20.0, 411, func(i: int, x: float) -> void:
		var y := yt - 6.0 + 22.0 * p.h(i, 412)
		p.draw_line(Vector2(x, y), Vector2(x + 8.0 + 8.0 * p.h(i, 413), y + 1.0), p.tinta(Color(0.74, 0.65, 0.49)), 1.5))


func primo_piano() -> void:
	## Davanti al cavallo: sotto il sentiero, piante scure che passano veloci.
	var yt := p.y_terra
	var k := 1.3
	match p.sentiero:
		"spiaggia":
			var duna := p.profilo(k, yt + 80.0, 50.0, 200.0, 501)
			p.riempi_sotto(duna, p.tinta(Color(0.86, 0.77, 0.58)))
			var ombra := p.profilo(k, yt + 110.0, 40.0, 200.0, 502)
			p.riempi_sotto(ombra, p.tinta(Color(0.76, 0.66, 0.48)))
			p.per_ogni(k, 70.0, 60.0, 503, func(i: int, x: float) -> void:
				var y := yt + 80.0 - 50.0 * p.crinale(x + p.scorri(k), 200.0, 501)
				ammofila(Vector2(x, y + 4.0), 34.0 + 24.0 * p.h(i, 504), i))
		"lago":
			p.banda(yt + 26.0, p.dimensione.y + 4.0, p.tinta(Color(0.24, 0.36, 0.16)), p.tinta(Color(0.14, 0.22, 0.10)))
			p.per_ogni(k, 40.0, 60.0, 511, func(i: int, x: float) -> void:
				if p.h(i, 512) < 0.5:
					canna(Vector2(x, yt + 110.0), 120.0 + 40.0 * p.h(i, 513), i + 900, 0.25)
				else:
					ciuffo(Vector2(x, yt + 70.0), 30.0 + 20.0 * p.h(i, 514), p.tinta(Color(0.18, 0.30, 0.12)), i))
		"montagna":
			p.banda(yt + 26.0, p.dimensione.y + 4.0, p.tinta(Color(0.30, 0.42, 0.18)), p.tinta(Color(0.18, 0.26, 0.12)))
			p.per_ogni(k, 52.0, 60.0, 521, func(i: int, x: float) -> void:
				if p.h(i, 522) < 0.25:
					sasso(Vector2(x, yt + 64.0), 22.0 + 14.0 * p.h(i, 523), p.tinta(Color(0.40, 0.39, 0.37)))
				else:
					ciuffo(Vector2(x, yt + 60.0), 26.0 + 18.0 * p.h(i, 524), p.tinta(Color(0.22, 0.34, 0.14)), i))
		_:
			p.banda(yt + 24.0, p.dimensione.y + 4.0, p.tinta(Color(0.20, 0.16, 0.10)), p.tinta(Color(0.10, 0.10, 0.06)))
			p.per_ogni(k, 58.0, 70.0, 531, func(i: int, x: float) -> void:
				felce(Vector2(x, yt + 86.0), 46.0 + 30.0 * p.h(i, 532), p.tinta(Color(0.12, 0.24, 0.10)), i + 700))


# ---------------------------------------------------------------- forme

func latifoglia(base: Vector2, alto: float, largo: float, profondita: float, i: int) -> void:
	var col_t := p.tinta(Color(0.24, 0.19, 0.14), profondita)
	var cima := base + Vector2(0, -alto)
	p.draw_colored_polygon(PackedVector2Array([base + Vector2(-largo, 0), base + Vector2(largo, 0),
		cima + Vector2(largo * 0.4, 0), cima + Vector2(-largo * 0.4, 0)]), col_t)
	var verde := Color(0.17, 0.33, 0.17).lerp(Color(0.28, 0.42, 0.18), p.h(i, 34))
	var c_scuro := p.tinta(verde, profondita)
	var c_chiaro := p.tinta(verde.lightened(0.2), profondita)
	var r := 42.0 + 18.0 * p.h(i, 35)
	for j in 6:
		var a := TAU * j / 6.0 + p.h(i, 36 + j)
		p.draw_circle(cima + Vector2(cos(a) * r * 0.75, sin(a) * r * 0.5), r * (0.6 + 0.3 * p.h(i, 40 + j)), c_scuro)
	p.draw_circle(cima + Vector2(r * 0.25, -r * 0.2), r * 0.55, c_chiaro)


func tronco_grande(base: Vector2, largo: float, i: int) -> void:
	var col := p.tinta(Color(0.20, 0.15, 0.11))
	var top := Vector2(base.x + 6.0 * (p.h(i, 63) - 0.5), -10.0)
	p.draw_colored_polygon(PackedVector2Array([base + Vector2(-largo * 1.4, 0), base + Vector2(-largo * 0.8, -40),
		top + Vector2(-largo * 0.8, 0), top + Vector2(largo * 0.8, 0), base + Vector2(largo * 0.8, -40),
		base + Vector2(largo * 1.5, 0)]), col)
	# corteccia e bordo in luce
	var luce := p.tinta(Color(0.38, 0.30, 0.20))
	p.draw_colored_polygon(PackedVector2Array([base + Vector2(largo * 0.35, -40), base + Vector2(largo * 0.8, -40),
		top + Vector2(largo * 0.8, 0), top + Vector2(largo * 0.45, 0)]), Color(luce, 0.55))
	for j in 6:
		var y := base.y - 60.0 - j * 70.0 - 30.0 * p.h(i, 64 + j)
		var xx := base.x - largo * 0.4 + largo * 0.8 * p.h(i, 70 + j)
		p.draw_line(Vector2(xx, y), Vector2(xx + 2.0, y - 26.0), p.tinta(Color(0.13, 0.10, 0.08)), 2.0)


func abete(base: Vector2, alto: float, col: Color) -> void:
	var largo := alto * 0.36
	p.draw_rect(Rect2(base.x - alto * 0.03, base.y - alto * 0.12, alto * 0.06, alto * 0.12), col.darkened(0.3))
	for j in 4:
		var t := float(j) / 4.0
		var yb := base.y - alto * (0.08 + t * 0.72)
		var w := largo * (1.0 - t * 0.68)
		p.draw_colored_polygon(PackedVector2Array([Vector2(base.x - w, yb), Vector2(base.x + w, yb),
			Vector2(base.x, yb - alto * 0.38)]), col)


func felce(base: Vector2, lung: float, col: Color, i: int) -> void:
	var oscilla := sin(p.tempo() * 1.1 + i) * 0.04
	for j in 7:
		var a := -PI * 0.5 + (j - 3) * 0.34 + oscilla + (p.h(i, 54 + j) - 0.5) * 0.2
		var l := lung * (1.0 - absf(j - 3) * 0.12)
		_fronda(base, a, l, l * 0.13, 0.9 if j >= 3 else -0.9, col)


func _fronda(base: Vector2, angolo: float, lung: float, largo: float, piega: float, col: Color) -> void:
	## Foglia allungata che si curva verso il basso in punta.
	var sx := PackedVector2Array()
	var dx := PackedVector2Array()
	var n := 7
	for s in n + 1:
		var t := float(s) / n
		var a := angolo + piega * t * t * 0.6
		var punto := base + Vector2(cos(angolo), sin(angolo)) * lung * t * 0.6 + Vector2(cos(a), sin(a)) * lung * t * 0.4
		var nrm := Vector2(-sin(a), cos(a)) * largo * sin(PI * t) * (1.0 - t * 0.4)
		sx.append(punto + nrm)
		dx.append(punto - nrm)
	dx.reverse()
	sx.append_array(dx)
	p.draw_colored_polygon(sx, col)


func canna(base: Vector2, alto: float, i: int, spessore := 0.0) -> void:
	var o := sin(p.tempo() * 1.4 + i * 0.7) * 5.0
	var cima := base + Vector2(o, -alto)
	var col := p.tinta(Color(0.42, 0.50, 0.26).lerp(Color(0.56, 0.54, 0.30), p.h(i, 144)))
	if spessore > 0.0:
		col = p.tinta(Color(0.16, 0.24, 0.10))
	p.draw_line(base, cima, col, 2.0 + spessore * 8.0)
	_fronda(base + Vector2(0, -alto * 0.2), -PI * 0.5 - 0.4, alto * 0.6, 3.0 + spessore * 10.0, -0.8, col)
	if p.h(i, 145) > 0.4:
		p.draw_line(cima + Vector2(0, 8), cima + Vector2(o * 0.1, 26), p.tinta(Color(0.36, 0.22, 0.12)) if spessore == 0.0 else col.darkened(0.2), 5.0 + spessore * 10.0)


func ciuffo(base: Vector2, alto: float, col: Color, i: int) -> void:
	var o := sin(p.tempo() * 1.6 + i) * 3.0
	for j in 6:
		var dx := (j - 2.5) * alto * 0.12
		var cima := base + Vector2(dx * 1.8 + o, -alto * (0.6 + 0.4 * p.h(i, 160 + j)))
		p.draw_colored_polygon(PackedVector2Array([base + Vector2(dx - 2.0, 0), base + Vector2(dx + 2.0, 0), cima]), col)


func ammofila(base: Vector2, alto: float, i: int) -> void:
	var col := p.tinta(Color(0.55, 0.58, 0.34).lerp(Color(0.70, 0.66, 0.42), p.h(i, 505)))
	var o := sin(p.tempo() * 1.8 + i) * 4.0
	for j in 8:
		var a := -PI * 0.5 + (j - 3.5) * 0.18
		var cima := base + Vector2(cos(a) * alto + o, sin(a) * alto)
		p.draw_line(base, cima, col, 2.0)


func sasso(base: Vector2, r: float, col: Color) -> void:
	p.draw_colored_polygon(PackedVector2Array([base + Vector2(-r, 0), base + Vector2(-r * 0.8, -r * 0.6),
		base + Vector2(-r * 0.2, -r * 0.9), base + Vector2(r * 0.6, -r * 0.7), base + Vector2(r, 0)]), col)
	p.draw_colored_polygon(PackedVector2Array([base + Vector2(-r * 0.2, -r * 0.9), base + Vector2(r * 0.6, -r * 0.7),
		base + Vector2(r * 0.3, -r * 0.4)]), col.lightened(0.15))
