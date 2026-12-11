class_name Selvatico3D
extends Node3D
## Il cavallo selvatico nel mondo: un Cavallo3D col suo mantello (Selvatici.crea) che compare nel prato, si
## avvicina mentre resti al passo (Selvatici.progresso), fugge al galoppo se lo spaventi, e se si fida cammina
## al tuo fianco, un po' avanti a destra (o a sinistra se a destra c'è l'acqua).

const DAVANTI_LONTANO := 38.0   ## metri davanti quando compare
const DAVANTI_VICINO := 11.0    ## metri davanti quando si è lasciato avvicinare
const LATO_LONTANO := 10.0
const LATO_VICINO := 2.8
const PASSO_MAX := 3.0          ## m/s con cui insegue il suo punto
const FUGA := 9.0               ## m/s al galoppo

var cavallo3d: Cavallo3D
var lato := 1.0
var _tracciato: TracciatoSentiero
var _mondo: MondoSentiero
var _fuga_s := 0.0
var _fuga_x := 0.0


func prepara(c: Dictionary, oggi: int, t: TracciatoSentiero, m: MondoSentiero, s_cavaliere: float) -> void:
	_tracciato = t
	_mondo = m
	lato = -1.0 if m.sid == "lago" else 1.0
	cavallo3d = Cavallo3D.new()
	add_child(cavallo3d)
	cavallo3d.imposta(c, oggi)
	cavallo3d.andatura("fermo")
	var tr := t.posa(s_cavaliere + DAVANTI_LONTANO, LATO_LONTANO * lato)
	global_position = tr.origin + Vector3(0, m.altezza(s_cavaliere + DAVANTI_LONTANO, LATO_LONTANO * lato), 0)
	global_basis = tr.basis.rotated(Vector3.UP, PI * 0.6 * lato)


func aggiorna(delta: float, esito: String, progresso: float, s_cavaliere: float, andatura_cavaliere: String) -> void:
	var s := 0.0
	var x := 0.0
	var velocita := PASSO_MAX
	match esito:
		"fuggito":
			if _fuga_s == 0.0:
				_fuga_s = s_cavaliere + DAVANTI_LONTANO
				_fuga_x = LATO_LONTANO * lato
			_fuga_s += FUGA * delta
			_fuga_x += FUGA * 0.8 * lato * delta
			s = _fuga_s
			x = _fuga_x
			velocita = FUGA * 1.3
		"avvicinato":
			s = s_cavaliere + DAVANTI_VICINO
			x = LATO_VICINO * lato
			velocita = 12.0
		_:
			s = s_cavaliere + lerpf(DAVANTI_LONTANO, DAVANTI_VICINO, progresso)
			x = lerpf(LATO_LONTANO, LATO_VICINO, progresso) * lato
			velocita = maxf(PASSO_MAX, 6.0)
	var bersaglio := _tracciato.posa(s, x).origin
	bersaglio.y = _mondo.altezza(s, x)
	var da := global_position
	var nuovo := da.move_toward(bersaglio, velocita * delta)
	var mosso := (nuovo - da) / maxf(delta, 0.0001)
	global_position = nuovo
	var orizzontale := Vector3(mosso.x, 0, mosso.z)
	if orizzontale.length() > 0.3:
		var verso := Basis.looking_at(orizzontale.normalized(), Vector3.UP)
		global_basis = global_basis.slerp(verso, clampf(delta * 4.0, 0.0, 1.0)).orthonormalized()
	var a := _andatura(esito, orizzontale.length(), andatura_cavaliere)
	if a != cavallo3d.andatura_attuale:
		cavallo3d.andatura(a)


func _andatura(esito: String, v: float, andatura_cavaliere: String) -> String:
	if esito == "fuggito":
		return "galoppo"
	if esito == "avvicinato":
		return andatura_cavaliere if v > 0.3 else "fermo"
	if v < 0.3:
		return "fermo"
	return "trotto" if v > 4.5 else "passo"
