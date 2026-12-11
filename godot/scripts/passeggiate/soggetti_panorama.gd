class_name SoggettiPanorama
extends RefCounted
## I soggetti dei punti panoramici (quelli che si fotografano): uno per id di Sentieri.SENTIERI.*.panorami.
## Disegnati sul piano medio del PaesaggioSentiero, centrati in x.


static func disegna(p: PaesaggioSentiero, id: String, x: float) -> void:
	if id.begins_with("bosco_"):
		# radura: luce morbida dietro al soggetto, così si stacca dal bosco
		var sole: Color = PaesaggioSentiero.ORE[p.ora].sole
		for i in 6:
			p.ellisse(Vector2(x, p.y_terra - 150.0), 70.0 + i * 26.0, 110.0 + i * 20.0, Color(sole, 0.07))
	match id:
		"bosco_quercia": _quercia(p, x)
		"bosco_cervo": _cervo(p, x)
		"bosco_ruscello": _ruscello(p, x)
		"lago_isolotto": _isolotto(p, x)
		"lago_airone": _airone(p, x)
		"lago_pontile": _pontile(p, x)
		"spiaggia_faro": _faro(p, x)
		"spiaggia_scogli": _scogli(p, x)
		"spiaggia_veliero": _veliero(p, x)
		"montagna_rifugio": _rifugio(p, x)
		"montagna_cascata": _cascata(p, x)
		"montagna_aquila": _aquila(p, x)


static func _poli(p: PaesaggioSentiero, punti: Array, c: Color) -> void:
	p.draw_colored_polygon(PackedVector2Array(punti), c)


# ---------------------------------------------------------------- bosco

static func _quercia(p: PaesaggioSentiero, x: float) -> void:
	## Quercia secolare: tronco largo e contorto, chioma ampia con la luce sul lato del sole.
	var b := Vector2(x, p.y_terra - 46.0)
	p.ellisse(b + Vector2(0, 4), 150.0, 14.0, p.tinta(Color(0.16, 0.22, 0.10), 0.05))
	var t := p.tinta(Color(0.30, 0.22, 0.14), 0.05)
	_poli(p, [b + Vector2(-46, 0), b + Vector2(-22, -50), b + Vector2(-20, -170), b + Vector2(-96, -240),
		b + Vector2(-84, -250), b + Vector2(-8, -195), b + Vector2(12, -270), b + Vector2(26, -268),
		b + Vector2(22, -186), b + Vector2(92, -232), b + Vector2(100, -222), b + Vector2(24, -140),
		b + Vector2(26, -50), b + Vector2(52, 0)], t)
	p.draw_line(b + Vector2(-10, -20), b + Vector2(-8, -160), t.darkened(0.25), 3.0)
	p.draw_line(b + Vector2(10, -30), b + Vector2(12, -150), t.lightened(0.15), 3.0)
	var verde := Color(0.22, 0.38, 0.14)
	var centro := b + Vector2(0, -290)
	for j in 18:
		var a := TAU * j / 18.0
		var r := 125.0 + 22.0 * sin(j * 2.7)
		var c := centro + Vector2(cos(a) * r * 1.1, sin(a) * r * 0.5)
		p.draw_circle(c, 54.0 + 12.0 * cos(j * 1.9), p.tinta(verde.darkened(0.12 * (j % 3)), 0.05))
	p.draw_circle(centro, 100.0, p.tinta(verde, 0.05))
	var luce := p.tinta(Color(0.46, 0.58, 0.22), 0.0)
	for j in 5:
		p.draw_circle(centro + Vector2(40 + j * 22.0, -40 + (j % 2) * 30.0), 34.0 - j * 3.0, luce)


static func _cervo(p: PaesaggioSentiero, x: float) -> void:
	var b := Vector2(x, p.y_terra - 60.0)
	p.ellisse(b + Vector2(0, 2), 90.0, 10.0, p.tinta(Color(0.50, 0.60, 0.26), 0.2))
	var c := p.tinta(Color(0.48, 0.32, 0.20), 0.18)
	for gx in [-22.0, -14.0, 16.0, 24.0]:
		p.draw_line(b + Vector2(gx, -30), b + Vector2(gx + 1.0, 0), c, 3.0)
	p.ellisse(b + Vector2(0, -38), 34.0, 13.0, c)
	_poli(p, [b + Vector2(20, -44), b + Vector2(30, -76), b + Vector2(40, -74), b + Vector2(34, -38)], c)
	_poli(p, [b + Vector2(30, -78), b + Vector2(52, -70), b + Vector2(50, -64), b + Vector2(32, -66)], c)
	var palco := p.tinta(Color(0.36, 0.26, 0.18), 0.18)
	p.draw_polyline(PackedVector2Array([b + Vector2(34, -78), b + Vector2(28, -96), b + Vector2(20, -108)]), palco, 2.0)
	p.draw_polyline(PackedVector2Array([b + Vector2(36, -78), b + Vector2(42, -98), b + Vector2(50, -110)]), palco, 2.0)
	p.draw_line(b + Vector2(29, -92), b + Vector2(22, -96), palco, 2.0)
	p.draw_line(b + Vector2(41, -94), b + Vector2(48, -98), palco, 2.0)
	p.draw_circle(b + Vector2(-34, -44), 4.0, p.tinta(Color(0.9, 0.86, 0.8), 0.18))


static func _ruscello(p: PaesaggioSentiero, x: float) -> void:
	## Ruscello che scende dalle colline e attraversa il sottobosco, con sassi e riflessi.
	var y0 := p.y_orizzonte + 20.0
	var y1 := p.y_terra - 20.0
	var sx := PackedVector2Array()
	var dx := PackedVector2Array()
	for s in 13:
		var t := float(s) / 12.0
		var cx := x + sin(t * 6.0) * 40.0 * t
		var w := lerpf(5.0, 90.0, t * t)
		sx.append(Vector2(cx - w, lerpf(y0, y1, t)))
		dx.append(Vector2(cx + w, lerpf(y0, y1, t)))
	dx.reverse()
	var argine := sx.duplicate()
	argine.append_array(dx)
	p.draw_colored_polygon(argine, p.tinta(Color(0.30, 0.26, 0.18), 0.1))
	var acqua := PackedVector2Array()
	var acqua_dx := PackedVector2Array()
	for s in 13:
		var t := float(s) / 12.0
		var cx := x + sin(t * 6.0) * 40.0 * t
		var w := maxf(lerpf(5.0, 90.0, t * t) - 6.0, 1.5)
		acqua.append(Vector2(cx - w, lerpf(y0, y1, t)))
		acqua_dx.append(Vector2(cx + w, lerpf(y0, y1, t)))
	acqua_dx.reverse()
	acqua.append_array(acqua_dx)
	p.draw_colored_polygon(acqua, p.tinta(Color(0.48, 0.66, 0.74), 0.1))
	for j in 10:
		var t := fmod(p.tempo() * 0.12 + j / 10.0, 1.0)
		var cx := x + sin(t * 6.0) * 40.0 * t
		var w := lerpf(5.0, 80.0, t * t) * 0.5
		var y := lerpf(y0, y1, t)
		p.draw_line(Vector2(cx - w, y), Vector2(cx + w * 0.6, y), Color(1, 1, 1, 0.6), 1.5)
	for j in 7:
		var t := 0.45 + j * 0.08
		var cx := x + sin(t * 6.0) * 40.0 * t + (j % 2 * 2 - 1) * lerpf(5.0, 90.0, t * t) * 0.9
		p.ellisse(Vector2(cx, lerpf(y0, y1, t)), 7.0 + j, 4.0 + j * 0.5, p.tinta(Color(0.56, 0.54, 0.50), 0.05))


# ---------------------------------------------------------------- lago

static func _isolotto(p: PaesaggioSentiero, x: float) -> void:
	var y := p.y_orizzonte + 40.0
	p.ellisse(Vector2(x, y + 8.0), 80.0, 8.0, Color(0.10, 0.18, 0.14, 0.25))
	p.ellisse(Vector2(x, y), 74.0, 10.0, p.tinta(Color(0.22, 0.32, 0.18), 0.3))
	var t := p.tinta(Color(0.24, 0.20, 0.16), 0.3)
	p.draw_line(Vector2(x - 6, y), Vector2(x, y - 60), t, 5.0)
	var foglia := p.tinta(Color(0.38, 0.52, 0.26), 0.28)
	p.draw_circle(Vector2(x, y - 64), 28.0, foglia)
	for j in 12:
		var a := PI + PI * j / 11.0
		var c := Vector2(x, y - 64) + Vector2(cos(a), sin(a) * 0.5) * 28.0
		var o := sin(p.tempo() * 1.2 + j) * 2.0
		p.draw_line(c, c + Vector2(o + cos(a) * 6.0, 46.0 - absf(cos(a)) * 16.0), foglia, 3.0)
	p.draw_circle(Vector2(x + 34, y - 18), 14.0, foglia.darkened(0.1))


static func _airone(p: PaesaggioSentiero, x: float) -> void:
	var b := Vector2(x, p.y_terra - 44.0)
	p.ellisse(b + Vector2(0, 2), 22.0, 4.0, Color(1, 1, 1, 0.3))
	var c := p.tinta(Color(0.60, 0.62, 0.66), 0.12)
	p.draw_line(b + Vector2(-4, 0), b + Vector2(-2, -34), p.tinta(Color(0.45, 0.40, 0.30), 0.12), 2.0)
	p.draw_line(b + Vector2(4, 0), b + Vector2(2, -34), p.tinta(Color(0.45, 0.40, 0.30), 0.12), 2.0)
	_poli(p, [b + Vector2(-24, -42), b + Vector2(-6, -54), b + Vector2(14, -50), b + Vector2(10, -36), b + Vector2(-8, -34)], c)
	p.draw_polyline(PackedVector2Array([b + Vector2(10, -50), b + Vector2(18, -62), b + Vector2(12, -74), b + Vector2(18, -86)]), c, 4.0)
	p.draw_circle(b + Vector2(19, -87), 4.5, c)
	p.draw_line(b + Vector2(22, -87), b + Vector2(36, -84), p.tinta(Color(0.85, 0.65, 0.25), 0.1), 2.0)
	p.draw_line(b + Vector2(16, -90), b + Vector2(6, -92), p.tinta(Color(0.1, 0.1, 0.12), 0.1), 1.5)


static func _pontile(p: PaesaggioSentiero, x: float) -> void:
	var y := p.y_terra - 66.0
	var legno := p.tinta(Color(0.42, 0.30, 0.20), 0.15)
	p.draw_rect(Rect2(x - 120, y, 190, 7), legno)
	for j in 7:
		var px := x - 112 + j * 30.0
		p.draw_rect(Rect2(px, y + 5, 5, 26), legno.darkened(0.2))
		p.draw_rect(Rect2(px - 1, y + 31, 7, 4), Color(1, 1, 1, 0.25))
	p.draw_line(Vector2(x + 66, y), Vector2(x + 66, y - 18), legno, 3.0)
	# barca a remi ormeggiata
	var by := y + 24.0
	_poli(p, [Vector2(x - 40, by), Vector2(x + 30, by), Vector2(x + 20, by + 10), Vector2(x - 32, by + 10)], p.tinta(Color(0.30, 0.42, 0.52), 0.15))
	p.draw_line(Vector2(x - 40, by), Vector2(x + 30, by), p.tinta(Color(0.90, 0.88, 0.80), 0.15), 2.0)
	p.draw_line(Vector2(x + 20, by + 10), Vector2(x - 32, by + 10), Color(1, 1, 1, 0.3), 2.0)


# ---------------------------------------------------------------- spiaggia

static func _faro(p: PaesaggioSentiero, x: float) -> void:
	var y := p.y_orizzonte + 4.0
	var roccia := p.tinta(Color(0.36, 0.38, 0.34), 0.35)
	_poli(p, [Vector2(x - 110, y), Vector2(x - 70, y - 26), Vector2(x - 20, y - 46), Vector2(x + 30, y - 50),
		Vector2(x + 70, y - 30), Vector2(x + 120, y)], roccia)
	var b := Vector2(x + 6, y - 48)
	var bianco := p.tinta(Color(0.95, 0.94, 0.90), 0.25)
	var rosso := p.tinta(Color(0.74, 0.22, 0.18), 0.25)
	_poli(p, [b + Vector2(-9, 0), b + Vector2(9, 0), b + Vector2(6, -62), b + Vector2(-6, -62)], bianco)
	for j in 2:
		var y0 := -14.0 - j * 24.0
		_poli(p, [b + Vector2(-8.5 + j, y0), b + Vector2(8.5 - j, y0), b + Vector2(8.0 - j, y0 - 10), b + Vector2(-8.0 + j, y0 - 10)], rosso)
	p.draw_rect(Rect2(b.x - 7, b.y - 72, 14, 10), p.tinta(Color(0.20, 0.20, 0.22), 0.25))
	_poli(p, [b + Vector2(-9, -72), b + Vector2(9, -72), b + Vector2(0, -82)], rosso)
	var luce := 0.5 + 0.5 * sin(p.tempo() * 2.2)
	p.draw_circle(b + Vector2(0, -67), 4.0 + 10.0 * luce, Color(1.0, 0.95, 0.70, 0.35 * luce + 0.2))


static func _scogli(p: PaesaggioSentiero, x: float) -> void:
	var y := p.y_orizzonte + 54.0
	var c := p.tinta(Color(0.38, 0.32, 0.28), 0.25)
	_poli(p, [Vector2(x - 80, y), Vector2(x - 74, y - 60), Vector2(x - 50, y - 92), Vector2(x + 10, y - 100),
		Vector2(x + 56, y - 80), Vector2(x + 70, y - 40), Vector2(x + 76, y), Vector2(x + 44, y),
		Vector2(x + 36, y - 40), Vector2(x + 10, y - 58), Vector2(x - 24, y - 50), Vector2(x - 38, y)], c)
	_poli(p, [Vector2(x - 50, y - 92), Vector2(x + 10, y - 100), Vector2(x + 56, y - 80), Vector2(x + 4, y - 86)], c.lightened(0.15))
	var onda := sin(p.tempo() * 1.5) * 4.0
	p.draw_line(Vector2(x - 86, y + onda * 0.3), Vector2(x - 34, y + onda * 0.3), Color(1, 1, 1, 0.7), 3.0)
	p.draw_line(Vector2(x + 40, y - onda * 0.3), Vector2(x + 84, y - onda * 0.3), Color(1, 1, 1, 0.7), 3.0)


static func _veliero(p: PaesaggioSentiero, x: float) -> void:
	var xx := x + sin(p.tempo() * 0.3) * 6.0
	var y := p.y_orizzonte + 10.0 + sin(p.tempo() * 1.1) * 1.0
	var scafo := p.tinta(Color(0.22, 0.18, 0.16), 0.35)
	_poli(p, [Vector2(xx - 40, y - 8), Vector2(xx + 46, y - 8), Vector2(xx + 34, y), Vector2(xx - 32, y)], scafo)
	var vela := p.tinta(Color(0.97, 0.95, 0.90), 0.25)
	p.draw_line(Vector2(xx - 6, y - 8), Vector2(xx - 6, y - 74), scafo, 2.0)
	p.draw_line(Vector2(xx + 20, y - 8), Vector2(xx + 20, y - 56), scafo, 2.0)
	_poli(p, [Vector2(xx - 8, y - 72), Vector2(xx - 8, y - 14), Vector2(xx - 36, y - 14)], vela)
	_poli(p, [Vector2(xx - 4, y - 70), Vector2(xx + 16, y - 14), Vector2(xx - 4, y - 14)], vela.darkened(0.06))
	_poli(p, [Vector2(xx + 22, y - 54), Vector2(xx + 42, y - 14), Vector2(xx + 22, y - 14)], vela)


# ---------------------------------------------------------------- montagna

static func _rifugio(p: PaesaggioSentiero, x: float) -> void:
	var b := Vector2(x, p.y_terra - 64.0)
	var legno := p.tinta(Color(0.46, 0.32, 0.20), 0.2)
	var pietra := p.tinta(Color(0.62, 0.60, 0.56), 0.2)
	p.draw_rect(Rect2(b.x - 40, b.y - 14, 80, 14), pietra)
	p.draw_rect(Rect2(b.x - 36, b.y - 44, 72, 30), legno)
	for j in 4:
		p.draw_line(Vector2(b.x - 36, b.y - 20 - j * 7.0), Vector2(b.x + 36, b.y - 20 - j * 7.0), legno.darkened(0.2), 1.0)
	_poli(p, [b + Vector2(-50, -42), b + Vector2(50, -42), b + Vector2(0, -78)], p.tinta(Color(0.30, 0.28, 0.28), 0.2))
	p.draw_rect(Rect2(b.x - 22, b.y - 36, 12, 12), p.tinta(Color(1.0, 0.85, 0.45), 0.1))
	p.draw_rect(Rect2(b.x + 8, b.y - 34, 12, 20), legno.darkened(0.35))
	p.draw_rect(Rect2(b.x + 22, b.y - 76, 8, 20), pietra)
	for j in 5:
		var t := fmod(p.tempo() * 0.25 + j / 5.0, 1.0)
		p.draw_circle(b + Vector2(26 + t * 30.0, -80 - t * 60.0), 4.0 + t * 10.0, Color(0.95, 0.95, 0.95, 0.5 * (1.0 - t)))


static func _cascata(p: PaesaggioSentiero, x: float) -> void:
	var y1 := p.y_terra - 54.0
	var y0 := p.y_orizzonte - 30.0
	var roccia := p.tinta(Color(0.40, 0.40, 0.42), 0.25)
	_poli(p, [Vector2(x - 90, y1), Vector2(x - 80, y0 + 40), Vector2(x - 40, y0), Vector2(x + 30, y0 - 10),
		Vector2(x + 76, y0 + 30), Vector2(x + 96, y1)], roccia)
	_poli(p, [Vector2(x - 40, y0), Vector2(x + 30, y0 - 10), Vector2(x + 20, y0 + 30), Vector2(x - 30, y0 + 40)], roccia.lightened(0.12))
	var acqua := p.tinta(Color(0.80, 0.90, 0.96), 0.1)
	_poli(p, [Vector2(x - 12, y0 + 2), Vector2(x + 10, y0), Vector2(x + 16, y1), Vector2(x - 18, y1)], acqua)
	for j in 8:
		var t := fmod(p.tempo() * 0.8 + j / 8.0, 1.0)
		var y := lerpf(y0, y1, t)
		p.draw_line(Vector2(x - 8, y), Vector2(x - 8, y + 14), Color(1, 1, 1, 0.8), 2.0)
		p.draw_line(Vector2(x + 6, y + 7), Vector2(x + 6, y + 20), Color(0.7, 0.85, 0.95, 0.8), 2.0)
	for j in 6:
		p.draw_circle(Vector2(x - 30 + j * 12.0, y1 - 4.0 + sin(p.tempo() * 2.0 + j) * 2.0), 10.0, Color(1, 1, 1, 0.35))


static func _aquila(p: PaesaggioSentiero, x: float) -> void:
	var t := p.tempo() * 0.5
	var c := Vector2(x + cos(t) * 40.0, p.y_orizzonte * 0.42 + sin(t) * 14.0)
	var ali := sin(p.tempo() * 1.3) * 4.0
	var col := p.tinta(Color(0.24, 0.18, 0.12), 0.1)
	_poli(p, [c + Vector2(-46, -6 - ali), c + Vector2(-30, -10 - ali), c + Vector2(-8, -3), c + Vector2(0, -6),
		c + Vector2(8, -3), c + Vector2(30, -10 - ali), c + Vector2(46, -6 - ali), c + Vector2(40, -1 - ali),
		c + Vector2(10, 4), c + Vector2(6, 12), c + Vector2(-6, 12), c + Vector2(-10, 4), c + Vector2(-40, -1 - ali)], col)
	p.draw_circle(c + Vector2(0, -7), 3.5, p.tinta(Color(0.80, 0.70, 0.45), 0.1))
