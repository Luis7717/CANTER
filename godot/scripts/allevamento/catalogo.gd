class_name CatalogoStalloni
extends RefCounted
## Stalloni a noleggio del giorno: sempre gli stessi per la stessa giornata (rng = Gioco.rng("stalloni")).

const QUANTI := 3
const PREZZO_MIN := 300
const PREZZO_MAX := 1500
## Quota di monta ≈ PER_PREZZO × prezzo della razza + PER_PUNTO × (media delle stats − MEDIA_RIF).
const PER_PREZZO := 0.18
const PER_PUNTO := 14.0
const MEDIA_RIF := 60.0
const ETA_MIN := 5.0
const ETA_MAX := 13.0
const TEST_GENETICO := 80


static func del_giorno(rng: RandomNumberGenerator, oggi: int) -> Array:
	## QUANTI stalloni di razze diverse, ognuno con "prezzo_monta" (PREZZO_MIN..PREZZO_MAX) e "noleggio": true.
	var razze: Array = Cavallo.RAZZE.keys()
	for i in range(razze.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = razze[i]
		razze[i] = razze[j]
		razze[j] = t
	var lista := []
	for i in QUANTI:
		var st := Cavallo.crea(rng, {"razza": razze[i], "sesso": "S", "giorno": oggi,
			"eta": rng.randf_range(ETA_MIN, ETA_MAX), "livello": rng.randf_range(0.0, 10.0)})
		st.prezzo_monta = prezzo_monta(st)
		st.noleggio = true
		lista.append(st)
	return lista


static func prezzo_monta(st: Dictionary) -> int:
	var base := float(Cavallo.RAZZE.get(st.razza, {"prezzo": 2000}).prezzo) * PER_PREZZO
	var media := 0.0
	for k in Cavallo.STATS:
		media += float(st.stats.get(k, 0))
	media /= Cavallo.STATS.size()
	var p := base + (media - MEDIA_RIF) * PER_PUNTO
	return clampi(int(roundf(p / 10.0)) * 10, PREZZO_MIN, PREZZO_MAX)
