class_name SaltoTracciato
extends RefCounted
## Geometria della linea del percorso sul campo (logica pura, testata in tests/test_salto_tracciato.gd).
##
## Il percorso (SaltoPercorso) misura tutto in metri lungo la linea: `s` = la x degli elementi. Qui la linea prende
## forma sul piano del campo: tratti dritti attraverso ogni combinazione (rincorsa + salto + atterraggio) e una curva
## (arco di cerchio) nello spazio libero tra un numero e il successivo. Le curve vanno a destra o a sinistra per
## tenere il percorso raccolto nel campo e lontano dagli ostacoli già posati.
##
## Piano: Vector2(x, y) con y = z del mondo 3D. Direzione φ (radianti): avanti = (cos φ, sin φ); destra del cavaliere
## = (−sin φ, cos φ). Tracciato: {tratti: [{s0, s1, p0: Vector2, phi0, k (curvatura con segno, 0 = dritto)}],
## s_inizio, s_fine, centro: Vector2, mezza: Vector2 (mezze misure del rettangolo che contiene la linea)}.

## Prima del punto di battuta ideale la linea è dritta per tanto (oltre la zona d'approccio delle regole).
const DRITTO_PRIMA := 5.5
## Dopo l'atterraggio resta dritta ancora un poco.
const DRITTO_DOPO := 1.0
const RAGGIO_MIN := 6.0
const ANGOLO_MIN := 0.3          ## radianti (circa 17°)
const ANGOLO_MAX := 1.15         ## radianti (circa 66°)
const SPAZIO_MIN_CURVA := 1.5    ## sotto questo spazio libero niente curva
const INIZIO := -16.0            ## la linea comincia prima del punto di avvio della gara
const OLTRE_ARRIVO := 24.0
## Il percorso tende a girare intorno a questo punto (relativo alla partenza), così resta raccolto come in un campo vero.
const CENTRO_IDEALE := Vector2(30.0, 22.0)
const DISTANZA_OSTACOLI := 9.0   ## un nuovo ostacolo non va più vicino di così a quelli già posati
const PASSO_CAMPIONI := 2.0
## Curve provate (frazioni dell'ampiezza dal seme, poi la più ampia possibile): vince la migliore.
const FATTORI := [1.0, -1.0, 0.5, -0.5, 0.0, 0.75, -0.75, 0.25, -0.25]


static func costruisci(perc: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var gruppi := SaltoPercorso.gruppi_di(perc.elementi)
	var tratti: Array = []
	var p := Vector2.ZERO
	var phi := 0.0
	var s := INIZIO
	var posati: Array = []   # centri degli ostacoli già posati
	var a := 0.0
	for gi in gruppi.size():
		var g: Array = gruppi[gi]
		var dritto_da := float(g[0].x) - float(g[0].ideale) - DRITTO_PRIMA
		var dritto_a := SaltoPercorso.fine_elemento(g[-1]) + float(g[-1].atterraggio) + DRITTO_DOPO
		if gi > 0:
			var libero := dritto_da - s
			var k := _scegli_curva(p, phi, s, libero, g, posati, rng)
			var t := _tratto(s, dritto_da, p, phi, k)
			tratti.append(t)
			p = _fine_tratto(t)
			phi += k * (dritto_da - s)
			s = dritto_da
		var t2 := _tratto(s, dritto_a, p, phi, 0.0)
		tratti.append(t2)
		for el in g:
			posati.append(_punto_su(t2, (float(el.x) + SaltoPercorso.fine_elemento(el)) * 0.5))
		p = _fine_tratto(t2)
		s = dritto_a
		a = s
	var fine := float(perc.arrivo) + OLTRE_ARRIVO
	if fine > a:
		tratti.append(_tratto(a, fine, p, phi, 0.0))
	var tr := {"tratti": tratti, "s_inizio": INIZIO, "s_fine": fine}
	_misura(tr)
	return tr


static func posa(tr: Dictionary, s: float) -> Dictionary:
	## Punto e direzione della linea a distanza s (oltre gli estremi la linea prosegue dritta).
	var t := _tratto_a(tr, s)
	var q := clampf(s, float(t.s0), float(t.s1))
	var pos := _punto_su(t, q)
	var phi := float(t.phi0) + float(t.k) * (q - float(t.s0))
	if s != q:
		pos += avanti(phi) * (s - q)
	return {"pos": pos, "phi": phi}


static func curvatura(tr: Dictionary, s: float) -> float:
	## dφ/ds a distanza s (radianti al metro; positivo = curva a destra).
	if s < float(tr.s_inizio) or s > float(tr.s_fine):
		return 0.0
	return float(_tratto_a(tr, s).k)


static func avanti(phi: float) -> Vector2:
	return Vector2(cos(phi), sin(phi))


static func destra(phi: float) -> Vector2:
	return Vector2(-sin(phi), cos(phi))


static func punto(tr: Dictionary, s: float, scarto: float = 0.0) -> Vector2:
	## Punto della linea spostato di `scarto` metri a destra (negativo = sinistra).
	var ps := posa(tr, s)
	return Vector2(ps.pos) + destra(float(ps.phi)) * scarto


static func campioni(tr: Dictionary, passo: float = PASSO_CAMPIONI) -> PackedVector2Array:
	## Punti della linea ogni `passo` metri (per disegnarla sulla sabbia e per i controlli).
	var out := PackedVector2Array()
	var s := float(tr.s_inizio)
	while s <= float(tr.s_fine):
		out.append(posa(tr, s).pos)
		s += passo
	return out


static func svolta(tr: Dictionary, s: float, avanti_m: float) -> float:
	## Di quanto gira la linea nei prossimi `avanti_m` metri (radianti, positivo = a destra): per lo sguardo.
	return float(posa(tr, s + avanti_m).phi) - float(posa(tr, s).phi)


# ---------------------------------------------------------------- interni

static func _tratto(s0: float, s1: float, p0: Vector2, phi0: float, k: float) -> Dictionary:
	return {"s0": s0, "s1": s1, "p0": p0, "phi0": phi0, "k": k}


static func _punto_su(t: Dictionary, s: float) -> Vector2:
	var u := s - float(t.s0)
	var phi0 := float(t.phi0)
	var k := float(t.k)
	if absf(k) < 0.000001:
		return Vector2(t.p0) + avanti(phi0) * u
	var phi := phi0 + k * u
	return Vector2(t.p0) + Vector2(sin(phi) - sin(phi0), -(cos(phi) - cos(phi0))) / k


static func _fine_tratto(t: Dictionary) -> Vector2:
	return _punto_su(t, float(t.s1))


static func _tratto_a(tr: Dictionary, s: float) -> Dictionary:
	var tratti: Array = tr.tratti
	for t in tratti:
		if s <= float(t.s1):
			return t
	return tratti[-1]


static func _scegli_curva(p: Vector2, phi: float, s: float, libero: float, g: Array, posati: Array, rng: RandomNumberGenerator) -> float:
	## Curvatura dell'arco nello spazio libero: ampiezza dal seme, verso (e mezze misure) scelti perché il prossimo
	## ostacolo resti lontano da quelli già posati e il percorso giri intorno al centro del campo.
	if libero < SPAZIO_MIN_CURVA:
		return 0.0
	var ampiezza := minf(rng.randf_range(ANGOLO_MIN, ANGOLO_MAX), libero / RAGGIO_MIN)
	var meglio := 0.0
	var punteggio_migliore := INF
	for fattore in FATTORI:
		var k: float = ampiezza * float(fattore) / libero
		var t := _tratto(s, s + libero, p, phi, k)
		var phi1 := phi + k * libero
		var p1 := _fine_tratto(t)
		var punti := []
		for el in g:
			var centro := (float(el.x) + SaltoPercorso.fine_elemento(el)) * 0.5
			punti.append(p1 + avanti(phi1) * (centro - (s + libero)))
		var dopo: Vector2 = punti[-1] + avanti(phi1) * 12.0
		var punteggio := dopo.distance_to(CENTRO_IDEALE) + absf(fattore) * 0.5
		for q in punti:
			for o in posati:
				var d: float = q.distance_to(o)
				if d < DISTANZA_OSTACOLI:
					punteggio += (DISTANZA_OSTACOLI - d) * 20.0
		if punteggio < punteggio_migliore:
			punteggio_migliore = punteggio
			meglio = k
	return meglio


static func _misura(tr: Dictionary) -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in campioni(tr, 1.0):
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	tr.centro = (lo + hi) * 0.5
	tr.mezza = (hi - lo) * 0.5
