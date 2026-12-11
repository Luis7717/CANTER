class_name CameraOrbita
extends Camera3D
## Camera che gira attorno a un punto (il cavallo nel box): trascina per girare, pizzica o +/− per avvicinarti.
## I valori "voluti" si cambiano subito, la camera li raggiunge morbida.

const DISTANZA_MIN := 2.3
const DISTANZA_MAX := 9.0
const ALTEZZA_MIN := 3.0     # gradi sopra l'orizzonte
const ALTEZZA_MAX := 58.0
const SENSIBILITA := 0.0075  # radianti per punto trascinato
const MORBIDEZZA := 9.0

var bersaglio := Vector3(0, 1.05, 0)
var giro := deg_to_rad(-128.0)      ## attorno all'asse verticale (0 = camera a sud del cavallo, +Z)
var altezza := deg_to_rad(16.0)
var distanza := 6.6

var _giro := giro
var _altezza := altezza
var _distanza := distanza
var _bersaglio := bersaglio


func _ready() -> void:
	fov = 50.0
	v_offset = 0.35   # il cavallo un po' più in basso: sopra c'è la testata
	near = 0.05
	subito()


func ruota(spostamento: Vector2) -> void:
	giro -= spostamento.x * SENSIBILITA
	altezza = clampf(altezza + spostamento.y * SENSIBILITA * 0.7, deg_to_rad(ALTEZZA_MIN), deg_to_rad(ALTEZZA_MAX))


func avvicina(fattore: float) -> void:
	## fattore > 1 avvicina, < 1 allontana.
	distanza = clampf(distanza / maxf(fattore, 0.01), DISTANZA_MIN, DISTANZA_MAX)


func mira(punto: Vector3, nuova_distanza: float = -1.0, nuova_altezza_gradi: float = -1.0) -> void:
	## Gira la camera verso un punto del cavallo (es. uno zoccolo) dal lato in cui si trova.
	var d := Vector3(punto.x - bersaglio.x, 0.0, punto.z - bersaglio.z)
	if d.length() > 0.15:
		var voluto := atan2(d.x, d.z)
		giro = _giro + wrapf(voluto - _giro, -PI, PI)
	if nuova_distanza > 0.0:
		distanza = clampf(nuova_distanza, DISTANZA_MIN, DISTANZA_MAX)
	if nuova_altezza_gradi >= 0.0:
		altezza = deg_to_rad(clampf(nuova_altezza_gradi, ALTEZZA_MIN, ALTEZZA_MAX))


func subito() -> void:
	## Salta ai valori voluti (all'inizio e nelle prove).
	_giro = giro
	_altezza = altezza
	_distanza = distanza
	_bersaglio = bersaglio
	_metti()


func _process(delta: float) -> void:
	var t := 1.0 - exp(-MORBIDEZZA * delta)
	_giro = lerpf(_giro, giro, t)
	_altezza = lerpf(_altezza, altezza, t)
	_distanza = lerpf(_distanza, distanza, t)
	_bersaglio = _bersaglio.lerp(bersaglio, t)
	_metti()


func _metti() -> void:
	var dir := Vector3(sin(_giro) * cos(_altezza), sin(_altezza), cos(_giro) * cos(_altezza))
	position = _bersaglio + dir * _distanza
	if position.distance_to(_bersaglio) > 0.01:
		look_at_from_position(position, _bersaglio, Vector3.UP)
