extends RefCounted
## Anatomia e geometria del cavallo di profilo, usate da CavalloVista (si carica con preload: niente class_name).
##
## Misure dell'adulto a scala 1: guarda a destra, origine a terra a metà tra gli zoccoli, y verso il basso.
## Il corpo vive in un suo "telaio" (beccheggio e rimbalzo delle andature); collo e testa si attaccano al corpo;
## le gambe sono catene di segmenti risolte con IK a due ossa (gomito→ginocchio→nodello, grassella→garretto→nodello).

## Quota (adulto) a cui le gambe entrano nel corpo: il corpo del puledro si scala attorno a questa linea.
const Y_ATTACCO := -92.0
## Campioni per tratto delle spline.
const PASSI_SPLINE := 6

## Profilo del corpo (spline chiusa Catmull-Rom), in senso orario sullo schermo.
const CORPO := [
	Vector2(46, -166),    # 0 garrese
	Vector2(28, -157),
	Vector2(4, -151),     # 2 dorso
	Vector2(-22, -151),   # 3 reni
	Vector2(-46, -156),   # 4 punta dell'anca, groppa
	Vector2(-68, -155),
	Vector2(-86, -148),   # 6 attacco della coda
	Vector2(-97, -135),   # 7 natica
	Vector2(-98, -119),
	Vector2(-92, -106),   # 9 dietro della coscia
	Vector2(-76, -99),
	Vector2(-52, -96),    # 11 grassella
	Vector2(-30, -91),
	Vector2(-4, -87),     # 13 ventre
	Vector2(22, -86),
	Vector2(40, -89),     # 15 cinghia
	Vector2(53, -96),     # 16 gomito
	Vector2(67, -106),
	Vector2(80, -118),    # 18 punta della spalla
	Vector2(84, -131),    # 19 petto, base del collo
	Vector2(66, -152),    # 20 interno (coperto dal collo)
]
const I_GARRESE := 0
const I_CODA := 6
const I_PETTO := 19
## Ultimo punto di controllo del profilo esterno (dopo il petto la spline passa sotto il collo).
const I_FINE_PROFILO := 19

## Scarto orizzontale del corpo rispetto all'origine (la testa sporge più della coda: il cavallo sta un poco indietro).
const SCARTO_X := -4.0
## Perno del beccheggio del corpo.
const PERNO_CORPO := Vector2(-5, -125)
## Base del collo (perno della rotazione del collo) e posizione della nuca rispetto a essa.
const BASE_COLLO := Vector2(64, -146)
const NUCA := Vector2(35, -57)
## Arco della cresta del collo (adulto; lo stallone ne ha di più).
const ARCO_CRESTA := 15.0

## Testa nel suo telaio: origine alla nuca, orientata come a riposo. Profilo chiuso in senso orario.
const TESTA := [
	Vector2(0, 0),        # 0 nuca
	Vector2(6, 1),
	Vector2(12, 4),       # 2 fronte
	Vector2(17, 9),
	Vector2(22, 17),
	Vector2(26, 25),      # 5 nasale
	Vector2(30, 33),
	Vector2(33, 40),
	Vector2(36, 45),      # 8 naso
	Vector2(37.5, 49),    # 9 labbro superiore
	Vector2(36, 52.5),
	Vector2(32, 53.5),    # 11 commessura
	Vector2(33, 55.5),
	Vector2(30, 58),      # 13 mento
	Vector2(25, 56.5),
	Vector2(19, 51),      # 15 sotto la mascella
	Vector2(13, 46.5),
	Vector2(6, 43),       # 17 ganascia
	Vector2(-0.5, 38),
	Vector2(-4.5, 30),
	Vector2(-5.5, 21),    # 20 dietro la ganascia, gola
	Vector2(-4.5, 11),
	Vector2(-3, 4),
]
## Indici del profilo frontale (fronte → naso), per lista e stella.
const FRONTE := [1, 2, 3, 4, 5, 6, 7, 8, 9]
const OCCHIO := Vector2(8.5, 14.5)
const NARICE := Vector2(28, 41)
## Ultimo punto del profilo della testa col contorno (dietro la ganascia la testa sfuma nel collo).
const I_FINE_GANASCIA := 19
const MORSO := Vector2(31, 52)
const GOLA := Vector2(-4, 22)
const BASE_ORECCHIO := Vector2(2, -1)
## Orecchio nel suo telaio (base all'origine, punta in alto).
const ORECCHIO := [Vector2(-4, 1), Vector2(-5, -6), Vector2(-3, -12), Vector2(0, -16.5), Vector2(2.5, -12),
	Vector2(4, -6), Vector2(3.5, 1)]

## Gambe: 0 posteriore vicino, 1 posteriore lontano, 2 anteriore vicino, 3 anteriore lontano.
const GOMITO := Vector2(50, -97)          ## perno degli anteriori (nel telaio del corpo)
const GRASSELLA := Vector2(-56, -104)     ## perno dei posteriori
const AVAMBRACCIO_DAVANTI := Vector2(64, -106)
const AVAMBRACCIO_DIETRO := Vector2(41, -93)
const GAMBERUOLO_DAVANTI := Vector2(-44, -98)
const GAMBERUOLO_DIETRO := Vector2(-90, -114)
## Scarto in x della gamba lontana.
const SCARTO_LONTANA := 7.0
const L_ANT := [43.0, 38.5]               ## avambraccio, stinco
const L_POST := [52.0, 41.0]              ## gamba (gamberuolo), stinco
## Pastorale + zoccolo a riposo (dal nodello al suolo, punta in avanti).
const PASTORALE := Vector2(6, 15)
## Larghezze (adulto): [articolazione media, stinco, nodello, pastorale, corona]
const LARG_ANT := [12.5, 9.0, 11.0, 7.5, 9.5]
const LARG_POST := [12.5, 10.0, 11.5, 7.5, 9.5]


# ---------------------------------------------------------------- spline e curve

static func spline_chiusa(p: PackedVector2Array, passi: int = PASSI_SPLINE) -> PackedVector2Array:
	## Catmull-Rom chiusa: passa per tutti i punti di controllo.
	var out := PackedVector2Array()
	var n := p.size()
	for i in n:
		var p0 := p[(i - 1 + n) % n]
		var p1 := p[i]
		var p2 := p[(i + 1) % n]
		var p3 := p[(i + 2) % n]
		for s in passi:
			out.append(_cr(p0, p1, p2, p3, float(s) / passi))
	return out


static func _cr(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (3.0 * p1 - p0 - 3.0 * p2 + p3) * t3)


static func bezier(a: Vector2, c: Vector2, b: Vector2, t: float) -> Vector2:
	var u := 1.0 - t
	return u * u * a + 2.0 * u * t * c + t * t * b


static func curva(a: Vector2, c: Vector2, b: Vector2, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		out.append(bezier(a, c, b, float(i) / n))
	return out


static func macchia(centro: Vector2, raggi: Vector2, rng: RandomNumberGenerator, lati: int = 22,
		mosso: float = 0.18) -> PackedVector2Array:
	## Contorno irregolare (macchia di mantello o di fango) attorno a un centro.
	var f1 := rng.randf() * TAU
	var f2 := rng.randf() * TAU
	var out := PackedVector2Array()
	for i in lati:
		var a := TAU * i / lati
		var r := 1.0 + mosso * sin(3.0 * a + f1) + mosso * 0.5 * sin(7.0 * a + f2)
		out.append(centro + Vector2(cos(a) * raggi.x, sin(a) * raggi.y) * r)
	return out


static func scosta(linea: PackedVector2Array, d: float) -> PackedVector2Array:
	## Linea spostata di d lungo la normale (d > 0 = a destra del verso di percorrenza, cioè "dentro" per il dorso).
	var out := PackedVector2Array()
	var n := linea.size()
	for i in n:
		var a := linea[maxi(i - 1, 0)]
		var b := linea[mini(i + 1, n - 1)]
		var t := (b - a).normalized()
		out.append(linea[i] + Vector2(-t.y, t.x) * d)
	return out


# ---------------------------------------------------------------- gambe

static func ik(a: Vector2, b: Vector2, l1: float, l2: float, piega: float) -> Vector2:
	## Articolazione intermedia di una catena a due ossa da a verso b. piega -1 = in avanti (ginocchio),
	## +1 = indietro (garretto) quando la gamba punta in basso.
	var dir := (b - a).normalized() if a.distance_squared_to(b) > 0.01 else Vector2.DOWN
	var d := clampf(a.distance_to(b), absf(l1 - l2) + 0.5, (l1 + l2) * 0.999)
	var c := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	return a + dir.rotated(piega * acos(c)) * l1


static func punto_su_segmento(p: Vector2, a: Vector2, b: Vector2) -> float:
	## Distanza del punto dal segmento ab.
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


# ---------------------------------------------------------------- proporzioni

static func proporzioni(eta: float, sesso: String) -> Dictionary:
	## Proporzioni per età e sesso. k_* sono fattori sulle misure dell'adulto.
	## Il puledro ha corpo e collo corti, gambe lunghe in proporzione, testa grande e corta.
	var g := smoothstep(0.0, 4.0, clampf(eta, 0.0, 4.0))
	var stallone := sesso == "S"
	var fattrice := sesso == "F"
	return {
		"kx": lerpf(0.64, 1.0, g),           # lunghezza del corpo
		"ky": lerpf(0.64, 1.0, g),           # altezza del corpo
		"kg": lerpf(0.84, 1.0, g),           # lunghezza delle gambe
		"kt": lerpf(0.80, 1.0, g),           # testa
		"kn": lerpf(0.58, 1.0, g),           # collo
		"spessore": lerpf(0.75, 1.0, g) * (1.22 if stallone else (0.94 if fattrice else 1.0)),
		"arco": ARCO_CRESTA * (1.45 if stallone else 1.0) * lerpf(0.5, 1.0, g),
		"ganascia": 1.12 if stallone else 1.0,
		"puledro": eta < 2.0,
		"crescita": g,
	}


static func nel_corpo(p: Vector2, k: Dictionary) -> Vector2:
	## Punto dell'adulto → punto del telaio del corpo con le proporzioni k.
	return Vector2(p.x * float(k.kx), (p.y - Y_ATTACCO) * float(k.ky) + Y_ATTACCO * float(k.kg))


static func controlli_corpo(k: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in CORPO:
		out.append(nel_corpo(p, k))
	return out


static func profilo_testa(k: Dictionary) -> PackedVector2Array:
	## Profilo della testa nel suo telaio. Lo stallone ha la ganascia più piena; il puledro il muso più corto.
	var out := PackedVector2Array()
	var corto := lerpf(0.86, 1.0, float(k.crescita))
	for i in TESTA.size():
		var p: Vector2 = TESTA[i]
		if i >= 15 and i <= 19:
			p = Vector2(p.x - (float(k.ganascia) - 1.0) * 30.0, p.y)
		# accorcia il muso lungo l'asse della testa (il puledro ha la fronte larga e il muso piccolo)
		var lungo := clampf(p.length() / 70.0, 0.0, 1.0)
		p = p * lerpf(1.0, corto, lungo)
		out.append(p)
	return spline_chiusa(out, 3)
