class_name SaltoLinea
extends RefCounted
## Tenere la linea (logica pura, testata in tests/test_salto_linea.gd).
##
## Stato del binomio rispetto alla linea: {d: metri a destra della linea (negativo = sinistra), e: radianti tra la
## direzione del cavallo e quella della linea (positivo = punta a destra)}. Il cavallo segue da solo una parte della
## curva (AIUTO) e torna piano verso la linea; il resto lo fa la cavaliera trascinando il dito (`sterzo`, radianti).
## Davanti all'ostacolo conta quanto si è fuori linea: un po' largo = il cavallo si raddrizza e perde tempo; troppo
## fuori = scarto davanti all'ostacolo (disobbedienza: le penalità del rifiuto di SaltoRegole).

const AIUTO := 0.55              ## quota della curva che il cavallo segue da solo
const RITORNO_E := 0.35          ## 1/s: il cavallo raddrizza piano la direzione...
const RITORNO_D := 0.05          ## ...e punta un po' verso la linea (rad/s per metro di scarto)
const E_MAX := 0.9
const D_MAX := 6.0
const LARGO := 0.7               ## metri: oltre, davanti all'ostacolo si perde tempo per raddrizzarsi
const FUORI := 1.6               ## metri: oltre, il cavallo scarta (le ali dell'ostacolo sono lì)
const PERDITA_LARGO := 0.35      ## quota di velocità persa mentre si raddrizza
const RADIANTI_PER_PX := 0.0032  ## trascinare di 100 px = circa 18° di direzione
## Correzioni della guida automatica (prove con --bot).
const BOT_E := 6.0
const BOT_D := 2.2


static func nuovo() -> Dictionary:
	return {"d": 0.0, "e": 0.0}


static func passo(st: Dictionary, k: float, v: float, sterzo: float, dt: float) -> Dictionary:
	## Nuovo stato dopo dt secondi a velocità v su una linea di curvatura k, con lo sterzo dato. Torna anche ds, i metri
	## fatti lungo la linea (fuori linea si fa più strada: si perde tempo).
	var d := float(st.d)
	var e := float(st.e)
	e += sterzo - k * v * dt * (1.0 - AIUTO)
	e -= (RITORNO_E * e + RITORNO_D * d) * dt
	e = clampf(e, -E_MAX, E_MAX)
	d = clampf(d + v * sin(e) * dt, -D_MAX, D_MAX)
	return {"d": d, "e": e, "ds": v * cos(e) * dt}


static func sterzo_da_trascinamento(dx_px: float) -> float:
	## Trascinare a destra (dx > 0) gira il cavallo a destra.
	return dx_px * RADIANTI_PER_PX


static func sterzo_bot(st: Dictionary, k: float, v: float, dt: float) -> float:
	## Lo sterzo che terrebbe il cavallo sulla linea (prove automatiche).
	var d := float(st.d)
	var e := float(st.e)
	return k * v * dt * (1.0 - AIUTO) - (BOT_E * e + BOT_D * d) * dt


static func esito(d: float) -> String:
	## Davanti all'ostacolo: "dritto", "largo" (si raddrizza, perde tempo) o "fuori" (scarto = disobbedienza).
	var a := absf(d)
	if a > FUORI:
		return "fuori"
	if a > LARGO:
		return "largo"
	return "dritto"


static func raddrizza(st: Dictionary, dt: float, tempo: float) -> Dictionary:
	## Il cavallo si rimette in linea da solo in circa `tempo` secondi (dopo un "largo", dopo un salto o un rifiuto).
	var q := clampf(dt / maxf(tempo, 0.01), 0.0, 1.0)
	return {"d": lerpf(float(st.d), 0.0, q), "e": lerpf(float(st.e), 0.0, q)}
