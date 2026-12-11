class_name TracciatoSentiero
extends RefCounted
## La linea del sentiero nel mondo 3D: una curva morbida sul piano (y = 0) misurata in metri del mondo.
## Al bivio il sentiero si apre in due rami (sinistra = opzione 0, destra = opzione 1) che si riuniscono alla fine.
## Solo geometria, niente nodi: testata in tests/test_passeggiate_tracciato.gd.
##
## Ascissa s: metri del mondo lungo la linea (s = 0 all'origine, avanti = −Z). Laterale x: metri a destra (+) o a
## sinistra (−) della linea. posa(s, x) dà la Transform3D che guarda avanti lungo il sentiero.

const PASSO := 2.0                 ## metri tra due campioni della linea
const PRIMA := 60.0                ## metri di linea prima dell'inizio (dietro la partenza)
const LARGHEZZA_BIVIO := 10.0      ## metri tra la linea e ciascun ramo, a metà del bivio
const RAGGIO_MIN := 60.0           ## curve mai più strette di così (il terreno si costruisce di lato alla linea)
## Curve per sentiero: due onde di direzione (ampiezza in radianti, lunghezza d'onda in metri).
const CURVE := {
	"bosco": [0.24, 140.0, 0.06, 66.0],
	"lago": [0.20, 180.0, 0.04, 90.0],
	"spiaggia": [0.12, 200.0, 0.03, 90.0],
	"montagna": [0.27, 150.0, 0.06, 80.0],
}

var lunghezza := 0.0
var bivio_da := -1.0
var bivio_a := -1.0
var _punti := PackedVector3Array()   ## campione i = s (i * PASSO − PRIMA)
var _angoli := PackedFloat32Array()
var _onde: Array = []                ## [a1, l1, f1, a2, l2, f2]


static func crea(sid: String, lunghezza_mondo: float, rng: RandomNumberGenerator, da := -1.0, a := -1.0) -> TracciatoSentiero:
	var t := TracciatoSentiero.new()
	var c: Array = CURVE.get(sid, CURVE.bosco)
	t._onde = [float(c[0]), float(c[1]), rng.randf() * TAU, float(c[2]), float(c[3]), rng.randf() * TAU]
	t.lunghezza = lunghezza_mondo
	t.bivio_da = da
	t.bivio_a = a
	t._campiona()
	return t


static func angolo_onde(onde: Array, s: float) -> float:
	## Direzione (radianti attorno a Y; 0 = verso −Z) alla distanza s. Nulla a s = 0: si parte dritti.
	var f1 := float(onde[2])
	var f2 := float(onde[5])
	return float(onde[0]) * (sin(s * TAU / float(onde[1]) + f1) - sin(f1)) \
		+ float(onde[3]) * (sin(s * TAU / float(onde[4]) + f2) - sin(f2))


func angolo(s: float) -> float:
	return angolo_onde(_onde, s)


func curvatura_massima() -> float:
	## 1/raggio massimo possibile (somma delle derivate delle due onde).
	return float(_onde[0]) * TAU / float(_onde[1]) + float(_onde[3]) * TAU / float(_onde[4])


func _campiona() -> void:
	var n := int(ceil((lunghezza + PRIMA) / PASSO)) + 2
	_punti.resize(n)
	_angoli.resize(n)
	var i0 := int(PRIMA / PASSO)
	_punti[i0] = Vector3.ZERO
	_angoli[i0] = angolo(0.0)
	for i in range(i0 + 1, n):
		var s := (i - i0) * PASSO
		_angoli[i] = angolo(s)
		_punti[i] = _punti[i - 1] + avanti(angolo(s - PASSO * 0.5)) * PASSO
	for i in range(i0 - 1, -1, -1):
		var s := (i - i0) * PASSO
		_angoli[i] = angolo(s)
		_punti[i] = _punti[i + 1] - avanti(angolo(s + PASSO * 0.5)) * PASSO


static func avanti(ang: float) -> Vector3:
	return Vector3(-sin(ang), 0.0, -cos(ang))


static func destra(ang: float) -> Vector3:
	return Vector3(cos(ang), 0.0, -sin(ang))


func _indice(s: float) -> Vector2:
	## (indice del campione, frazione verso il successivo), dentro i limiti.
	var f := clampf((s + PRIMA) / PASSO, 0.0, float(_punti.size() - 1) - 0.001)
	return Vector2(floor(f), f - floor(f))


func centro(s: float) -> Vector3:
	var k := _indice(s)
	var i := int(k.x)
	return _punti[i].lerp(_punti[i + 1], k.y)


func angolo_in(s: float) -> float:
	var k := _indice(s)
	var i := int(k.x)
	return lerpf(_angoli[i], _angoli[i + 1], k.y)


func posa(s: float, laterale := 0.0, y := 0.0) -> Transform3D:
	## Punto a `laterale` metri dalla linea (destra +), alto `y`, orientato come il sentiero (avanti = −Z).
	var ang := angolo_in(s)
	var p := centro(s) + destra(ang) * laterale + Vector3(0.0, y, 0.0)
	return Transform3D(Basis(Vector3.UP, ang), p)


# ---------------------------------------------------------------- bivio

func nel_bivio(s: float) -> bool:
	return bivio_a > bivio_da and s > bivio_da and s < bivio_a


func scarto_ramo(s: float, ramo: int) -> float:
	## Laterale del ramo 0 (sinistra, −) o 1 (destra, +) alla distanza s; 0 fuori dal bivio.
	if not nel_bivio(s):
		return 0.0
	var t := (s - bivio_da) / (bivio_a - bivio_da)
	var apertura := sin(PI * t)
	return LARGHEZZA_BIVIO * apertura * (-1.0 if ramo == 0 else 1.0)


func rami(s: float) -> Array:
	## Laterali dei tratti di sentiero presenti a distanza s: [0] fuori dal bivio, [sinistra, destra] dentro.
	if not nel_bivio(s):
		return [0.0]
	return [scarto_ramo(s, 0), scarto_ramo(s, 1)]


func distanza_dal_sentiero(s: float, laterale: float) -> float:
	## Metri di lato dal tratto di sentiero più vicino (serve per non mettere alberi sul sentiero).
	var d := INF
	for r in rami(s):
		d = minf(d, absf(laterale - float(r)))
	return d


func larghezza_piana(s: float, base: float) -> float:
	## Metri di terreno piano attorno alla linea (si allarga al bivio per contenere i due rami).
	if not nel_bivio(s):
		return base
	return base + absf(scarto_ramo(s, 1))
