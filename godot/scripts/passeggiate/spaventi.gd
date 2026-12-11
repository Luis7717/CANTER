class_name Spaventi
extends RefCounted
## Spaventi lungo il sentiero e la carezza sul collo che calma il cavallo (logica pura, testata in
## tests/test_passeggiate_spaventi.gd).
##
## Un fruscio, un fagiano che si alza, un ruscello: il cavallo si irrigidisce e si ferma. Se entro la finestra
## (più corta alle andature veloci) il giocatore scorre il dito sul collo del cavallo, in basso nello schermo, il
## cavallo si calma: niente inciampo e +legame. Altrimenti scarta: conta come un inciampo (UMORE_INCIAMPO).
##
## Evento: {pos (metri), tipo: "spavento", causa}. Stato: {causa, t, finestra, esito: ""|"calmato"|"scarto"}.

const CAUSE := {
	"bosco": ["fruscio", "fagiano", "ruscello"],
	"lago": ["anatre", "fruscio", "ruscello"],
	"spiaggia": ["gabbiani", "onda", "fruscio"],
	"montagna": ["marmotta", "sasso", "ruscello"],
}
const TESTI := {
	"fruscio": "Un fruscio nel sottobosco", "fagiano": "Un fagiano si alza in volo",
	"ruscello": "Il ruscello attraversa il sentiero", "anatre": "Le anatre si alzano dal canneto",
	"gabbiani": "Uno stormo di gabbiani", "onda": "Un'onda più lunga delle altre",
	"marmotta": "Il fischio di una marmotta", "sasso": "Un sasso rotola dal pendio",
}
const QUANTI_MIN := 2
const QUANTI_MAX := 3
## Metri liberi da ostacoli (tronchi, rami) e da qualsiasi altro evento.
const LIBERO_OSTACOLI := 8.0
const LIBERO_EVENTI := 4.0
const TENTATIVI := 60
## Secondi per accarezzare, secondo l'andatura al momento dello spavento: più veloce = meno tempo.
const FINESTRA := {"fermo": 2.6, "passo": 2.4, "trotto": 1.9, "galoppo": 1.4}
const LEGAME_CAREZZA := 1
## La carezza vale se il dito percorre sul collo almeno questa frazione dell'altezza dello schermo.
const CAREZZA_MIN := 0.09
## Il collo del cavallo nella visuale del fantino, in frazioni dello schermo (x, y, larghezza, altezza).
const ZONA_COLLO := Rect2(0.22, 0.50, 0.56, 0.32)


static func cause(sid: String) -> Array:
	return CAUSE.get(sid, CAUSE.bosco)


static func testo(causa: String) -> String:
	return String(TESTI.get(causa, "Qualcosa lo ha spaventato"))


# ---------------------------------------------------------------- generazione

static func genera(percorso: Dictionary, rng: RandomNumberGenerator) -> Array:
	## Spaventi del percorso (2-3), lontani dagli altri eventi e fuori dal tratto del bivio e dalla quiete del
	## selvatico e del panorama. Stesso rng = stessi spaventi. Non tocca il percorso.
	var sid := String(percorso.get("sentiero", "bosco"))
	var lung := float(percorso.get("lunghezza", 400.0))
	var eventi: Array = percorso.get("eventi", [])
	var quanti := rng.randi_range(QUANTI_MIN, QUANTI_MAX)
	var lista := cause(sid)
	# candidati: i punti a metà tra due eventi consecutivi (lì c'è spazio), poi quelli liberi
	var posizioni := [Sentieri.INIZIO]
	for e in eventi:
		posizioni.append(float(e.pos))
	posizioni.append(lung - Sentieri.FINE)
	posizioni.sort()
	var candidati := []
	for i in range(1, posizioni.size()):
		var m := (float(posizioni[i - 1]) + float(posizioni[i])) * 0.5
		if m > Sentieri.INIZIO + 10.0 and m < lung - Sentieri.FINE - 10.0 and _libero(m, eventi):
			candidati.append(m)
	var r := []
	for i in TENTATIVI:
		if r.size() >= quanti or candidati.is_empty():
			break
		var pos: float = candidati.pop_at(rng.randi() % candidati.size())
		var causa := String(lista[rng.randi() % lista.size()])
		if _libero(pos, r):
			r.append({"pos": pos, "tipo": "spavento", "causa": causa})
	Sentieri.ordina(r)
	return r


static func _libero(pos: float, eventi: Array) -> bool:
	for e in eventi:
		var p := float(e.pos)
		match String(e.tipo):
			"bivio":
				if pos > p - 12.0 and pos < float(e.fine) + 8.0:
					return false
			"panorama":
				if absf(pos - p) < 14.0:
					return false
			"selvatico":
				if pos > p - 8.0 and pos < p + Sentieri.QUIETE_SELVATICO:
					return false
			"spavento":
				if absf(pos - p) < 40.0:
					return false
			_:
				var margine := LIBERO_OSTACOLI if String(e.tipo) in Sentieri.OSTACOLI else LIBERO_EVENTI
				if absf(pos - p) < margine:
					return false
	return true


# ---------------------------------------------------------------- durante la passeggiata

static func nuovo(causa: String, andatura: String) -> Dictionary:
	return {"causa": causa, "t": 0.0, "finestra": finestra(andatura), "esito": ""}


static func finestra(andatura: String) -> float:
	return float(FINESTRA.get(andatura, FINESTRA.trotto))


static func aggiorna(stato: Dictionary, delta: float) -> Dictionary:
	## Nuovo stato dopo delta secondi: allo scadere della finestra il cavallo scarta.
	var s := stato.duplicate()
	if String(s.esito) != "":
		return s
	s.t = float(s.t) + delta
	if float(s.t) >= float(s.finestra):
		s.esito = "scarto"
	return s


static func calma(stato: Dictionary) -> Dictionary:
	## La carezza arrivata in tempo: "calmato". Dopo l'esito non cambia più nulla.
	var s := stato.duplicate()
	if String(s.esito) == "":
		s.esito = "calmato"
	return s


static func rimasto(stato: Dictionary) -> float:
	## 1..0: quanta finestra resta (per l'anello del segnale).
	return clampf(1.0 - float(stato.t) / maxf(float(stato.finestra), 0.01), 0.0, 1.0)


static func zona(schermo: Vector2) -> Rect2:
	return Rect2(ZONA_COLLO.position * schermo, ZONA_COLLO.size * schermo)


static func lunghezza_sul_collo(punti: Array, schermo: Vector2) -> float:
	## Pixel percorsi dal dito dentro la zona del collo (solo i tratti con entrambi gli estremi dentro).
	var z := zona(schermo)
	var l := 0.0
	for i in range(1, punti.size()):
		var a: Vector2 = punti[i - 1]
		var b: Vector2 = punti[i]
		if z.has_point(a) and z.has_point(b):
			l += a.distance_to(b)
	return l


static func carezza_valida(punti: Array, schermo: Vector2) -> bool:
	return lunghezza_sul_collo(punti, schermo) >= CAREZZA_MIN * schermo.y


static func legame(carezze: int) -> int:
	return maxi(carezze, 0) * LEGAME_CAREZZA
