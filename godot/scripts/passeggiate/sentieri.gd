class_name Sentieri
extends RefCounted
## Logica pura delle passeggiate: i quattro sentieri, i requisiti, le andature e la generazione del percorso.
## Nessun nodo, nessun disegno: tutto testabile (vedi tests/test_passeggiate.gd).
##
## Un percorso è un Dictionary:
##   {sentiero, lunghezza (metri), ora ("alba"|"giorno"|"tramonto"), eventi: [evento ...] in ordine di pos}
## Evento: {pos (metri dall'inizio), tipo} e, secondo il tipo:
##   mela | carota | ferro | fiore     oggetti da toccare
##   tronco                            da saltare (tocco)
##   ramo                              ramo basso: bisogna passarci sotto al passo
##   bivio      {fine, opzioni: [{id, nome, descr, eventi: [...]}, {...}]}  i rami del sentiero (fino a "fine")
##   panorama   {id}                   punto panoramico da fotografare
##   selvatico  {mantello}             incontro raro (vedi Selvatici)

const ORDINE := ["bosco", "lago", "spiaggia", "montagna"]

const SENTIERI := {
	"bosco": {
		"nome": "Bosco", "titolo": "Sentiero del Bosco",
		"descr": "Faggi e querce, felci e luce filtrata tra le foglie.",
		"lunghezza": 420.0, "requisito": {}, "monete_ferro": 15, "allenamento": 0.6,
		"trovi": "Mele, fiori, ferri di cavallo",
		"pesi": {"mela": 3.0, "carota": 1.0, "ferro": 2.0, "fiore": 3.0, "tronco": 2.5, "ramo": 2.0},
		"bivio": [
			{"id": "faggeta", "nome": "Faggeta", "descr": "mele e fiori", "pesi": {"mela": 4.0, "fiore": 4.0, "tronco": 1.0}},
			{"id": "mulino", "nome": "Vecchio mulino", "descr": "ferri smarriti, tronchi", "pesi": {"ferro": 5.0, "tronco": 2.5, "carota": 1.0}},
		],
		"panorami": [
			{"id": "bosco_quercia", "nome": "Quercia monumentale"},
			{"id": "bosco_cervo", "nome": "Cervo nella radura"},
			{"id": "bosco_ruscello", "nome": "Ruscello tra i faggi"},
		],
	},
	"lago": {
		"nome": "Lago", "titolo": "Sentiero del Lago",
		"descr": "Acqua ferma, riflessi e canneti lungo la riva.",
		"lunghezza": 490.0, "requisito": {"resistenza": 55}, "monete_ferro": 18, "allenamento": 0.8,
		"trovi": "Carote, fiori, ferri di cavallo",
		"pesi": {"mela": 1.0, "carota": 3.0, "ferro": 2.0, "fiore": 2.0, "tronco": 1.5, "ramo": 1.0},
		"bivio": [
			{"id": "canneto", "nome": "Canneto", "descr": "carote dei campi vicini", "pesi": {"carota": 5.0, "fiore": 2.0, "ramo": 1.0}},
			{"id": "pontile", "nome": "Pontile", "descr": "ferri dei pescatori", "pesi": {"ferro": 5.0, "tronco": 2.0}},
		],
		"panorami": [
			{"id": "lago_isolotto", "nome": "Isolotto dei salici"},
			{"id": "lago_airone", "nome": "Airone cenerino"},
			{"id": "lago_pontile", "nome": "Vecchio pontile"},
		],
	},
	"spiaggia": {
		"nome": "Spiaggia", "titolo": "Sentiero della Spiaggia",
		"descr": "Onde lunghe, sabbia battuta e dune d'ammofila.",
		"lunghezza": 525.0, "requisito": {"giorno": 3}, "monete_ferro": 22, "allenamento": 1.0,
		"trovi": "Ferri di cavallo, carote, gigli di mare",
		"pesi": {"carota": 1.0, "ferro": 3.0, "fiore": 1.5, "tronco": 1.5},
		"bivio": [
			{"id": "battigia", "nome": "Battigia", "descr": "ciò che porta il mare", "pesi": {"ferro": 6.0, "tronco": 2.0}},
			{"id": "dune", "nome": "Dune", "descr": "gigli di mare, carote", "pesi": {"fiore": 5.0, "carota": 3.0}},
		],
		"panorami": [
			{"id": "spiaggia_faro", "nome": "Faro sul promontorio"},
			{"id": "spiaggia_scogli", "nome": "Arco di scogli"},
			{"id": "spiaggia_veliero", "nome": "Veliero al largo"},
		],
	},
	"montagna": {
		"nome": "Montagna", "titolo": "Sentiero di Montagna",
		"descr": "Cime innevate, abetaie e prati d'alpeggio.",
		"lunghezza": 600.0, "requisito": {"resistenza": 70}, "monete_ferro": 26, "allenamento": 1.4,
		"trovi": "Mele, carote, fiori, ferri; selvatici meno rari",
		"pesi": {"mela": 2.0, "carota": 2.0, "ferro": 2.0, "fiore": 3.0, "tronco": 2.5, "ramo": 1.5},
		"bivio": [
			{"id": "alpeggio", "nome": "Alpeggio", "descr": "mele e carote dei pastori", "pesi": {"mela": 4.0, "carota": 4.0, "fiore": 2.0}},
			{"id": "cresta", "nome": "Cresta", "descr": "ferri e salti", "pesi": {"ferro": 6.0, "tronco": 3.0}},
		],
		"panorami": [
			{"id": "montagna_rifugio", "nome": "Rifugio alpino"},
			{"id": "montagna_cascata", "nome": "Cascata"},
			{"id": "montagna_aquila", "nome": "Aquila reale"},
		],
	},
}

## Andature: velocità (m/s) e quanto spazio (metri) resta per reagire è lo stesso, quindi più veloce = meno tempo.
const ANDATURE := ["passo", "trotto", "galoppo"]
const NOMI_ANDATURE := {"passo": "Passo", "trotto": "Trotto", "galoppo": "Galoppo"}
const VELOCITA := {"fermo": 0.0, "passo": 5.0, "trotto": 7.0, "galoppo": 10.0}
## Andatura di riferimento per la durata indicata nel menu.
const ANDATURA_RIFERIMENTO := "trotto"

const ENERGIA_MINIMA := 20
const ORE := ["alba", "giorno", "tramonto"]
const PESI_ORE := [1.0, 2.0, 1.2]

## Generazione: metri liberi all'inizio e alla fine, distanza tra un evento e l'altro.
const INIZIO := 38.0
const FINE := 25.0
const SPAZIO_MIN := 11.0
const SPAZIO_MAX := 21.0
const BIVIO_DA := 0.30
const BIVIO_A := 0.42
const RAMO_LUNGHEZZA_MIN := 80.0
const RAMO_LUNGHEZZA_MAX := 110.0
## Metri senza ostacoli dopo l'apparizione del selvatico (per poterlo avvicinare con calma).
const QUIETE_SELVATICO := 75.0
const OSTACOLI := ["tronco", "ramo"]
const OGGETTI := ["mela", "carota", "ferro", "fiore"]

## Tronchi: il tocco vale se il tronco è tra questi metri davanti al cavallo; sotto TRONCO_URTO si inciampa.
const TRONCO_FINESTRA_MAX := 11.0
const TRONCO_URTO := 1.5


static func nome(sid: String) -> String:
	return String(SENTIERI.get(sid, {}).get("nome", sid))


static func durata_stimata(sid: String) -> int:
	## Secondi al trotto (il menu li mostra come durata indicativa).
	return int(round(float(SENTIERI[sid].lunghezza) / float(VELOCITA[ANDATURA_RIFERIMENTO])))


static func testo_durata(sid: String) -> String:
	var s := durata_stimata(sid)
	if s % 60 < 8:
		return "circa %d min" % int(round(s / 60.0))
	return "circa %d min %02d s" % [s / 60, s % 60]


static func requisito(sid: String, c: Dictionary, oggi: int) -> String:
	## "" se il sentiero è aperto per questo cavallo, altrimenti il motivo da mostrare.
	var r: Dictionary = SENTIERI[sid].requisito
	if r.has("giorno") and oggi < int(r.giorno):
		return "Si apre dal giorno %d" % int(r.giorno)
	if r.has("resistenza"):
		var res := int(c.get("stats", {}).get("resistenza", 0))
		if res < int(r.resistenza):
			return "Serve resistenza %d (%s: %d)" % [int(r.resistenza), String(c.get("nome", "il cavallo")), res]
	return ""


static func testo_requisito(sid: String) -> String:
	var r: Dictionary = SENTIERI[sid].requisito
	if r.has("giorno"):
		return "dal giorno %d" % int(r.giorno)
	if r.has("resistenza"):
		return "resistenza %d" % int(r.resistenza)
	return "sempre aperto"


static func cavallo_pronto(c: Dictionary, oggi: int) -> String:
	## "" se il cavallo può uscire, altrimenti il motivo.
	if c.is_empty():
		return "Nessun cavallo"
	if not Cavallo.montabile(c, oggi):
		return "Troppo giovane per la sella"
	var e := int(c.get("bisogni", {}).get("energia", 0))
	if e < ENERGIA_MINIMA:
		return "Troppo stanco (energia %d)" % e
	return ""


static func cavalli_adatti(cavalli: Array, oggi: int) -> Array:
	var r := []
	for c in cavalli:
		if cavallo_pronto(c, oggi) == "":
			r.append(c)
	return r


static func primo_montabile(cavalli: Array, oggi: int) -> Dictionary:
	## Il primo cavallo pronto; se nessuno è riposato, il primo montabile; altrimenti {}.
	var adatti := cavalli_adatti(cavalli, oggi)
	if not adatti.is_empty():
		return adatti[0]
	for c in cavalli:
		if Cavallo.montabile(c, oggi):
			return c
	return {}


# ---------------------------------------------------------------- generazione

static func genera(sid: String, rng: RandomNumberGenerator, opz: Dictionary = {}) -> Dictionary:
	## Percorso ripetibile: stesso rng (seme del giorno + sentiero) = stesso percorso.
	## opz: niente_selvatico (già incontrato oggi), forza_selvatico (prove).
	var s: Dictionary = SENTIERI[sid]
	var lung := float(s.lunghezza)
	var ora := String(ORE[_indice_pesato(rng, PESI_ORE)])
	var bivio_pos := lung * rng.randf_range(BIVIO_DA, BIVIO_A)
	var bivio_fine := bivio_pos + rng.randf_range(RAMO_LUNGHEZZA_MIN, RAMO_LUNGHEZZA_MAX)
	var pano_presto := rng.randf() < 0.5
	var pano_pos := lung * (rng.randf_range(0.13, 0.22) if pano_presto else rng.randf_range(0.80, 0.88))
	var panorami: Array = s.panorami
	var pano: Dictionary = panorami[rng.randi() % panorami.size()]
	var tiro_selvatico := rng.randf()
	var selv_pos := lung * rng.randf_range(0.55, 0.68)
	var mantello := Selvatici.scegli(rng, sid)
	var con_selvatico: bool = not bool(opz.get("niente_selvatico", false)) and \
		(bool(opz.get("forza_selvatico", false)) or tiro_selvatico < Selvatici.probabilita(sid))

	var quiete := []  # intervalli [da, a] senza ostacoli
	quiete.append([pano_pos - 12.0, pano_pos + 12.0])
	if con_selvatico:
		quiete.append([selv_pos - 6.0, selv_pos + QUIETE_SELVATICO])

	var eventi := []
	var pos := INIZIO
	while true:
		pos += rng.randf_range(SPAZIO_MIN, SPAZIO_MAX)
		if pos >= lung - FINE:
			break
		if pos > bivio_pos - 10.0 and pos < bivio_fine + 6.0:
			pos = bivio_fine + 6.0
			continue
		eventi.append({"pos": pos, "tipo": _tipo(rng, s.pesi, _in_quiete(pos, quiete))})

	var opzioni := []
	for o in s.bivio:
		opzioni.append({"id": o.id, "nome": o.nome, "descr": o.descr,
			"eventi": _tratto(rng, o.pesi, bivio_pos + 16.0, bivio_fine, quiete)})
	eventi.append({"pos": bivio_pos, "tipo": "bivio", "fine": bivio_fine, "opzioni": opzioni})
	eventi.append({"pos": pano_pos, "tipo": "panorama", "id": String(pano.id), "nome": String(pano.nome)})
	if con_selvatico:
		eventi.append({"pos": selv_pos, "tipo": "selvatico", "mantello": mantello})
	ordina(eventi)
	return {"sentiero": sid, "lunghezza": lung, "ora": ora, "eventi": eventi}


static func _tratto(rng: RandomNumberGenerator, pesi: Dictionary, da: float, a: float, quiete: Array) -> Array:
	## Eventi di un ramo del bivio, tra da e a.
	var r := []
	var pos := da
	while pos < a - 4.0:
		r.append({"pos": pos, "tipo": _tipo(rng, pesi, _in_quiete(pos, quiete))})
		pos += rng.randf_range(SPAZIO_MIN, SPAZIO_MAX)
	return r


static func _tipo(rng: RandomNumberGenerator, pesi: Dictionary, solo_oggetti: bool) -> String:
	var chiavi := []
	var valori := []
	for k in pesi:
		if solo_oggetti and k in OSTACOLI:
			continue
		chiavi.append(k)
		valori.append(float(pesi[k]))
	# il tiro avviene sempre (anche se c'è una sola scelta): così la sequenza casuale non cambia forma
	var i := _indice_pesato(rng, valori)
	return String(chiavi[i]) if not chiavi.is_empty() else "fiore"


static func _indice_pesato(rng: RandomNumberGenerator, pesi: Array) -> int:
	var tot := 0.0
	for p in pesi:
		tot += float(p)
	var x := rng.randf() * tot
	for i in pesi.size():
		x -= float(pesi[i])
		if x < 0.0:
			return i
	return maxi(0, pesi.size() - 1)


static func _in_quiete(pos: float, quiete: Array) -> bool:
	for q in quiete:
		if pos >= float(q[0]) and pos <= float(q[1]):
			return true
	return false


static func ordina(eventi: Array) -> void:
	eventi.sort_custom(func(a, b): return float(a.pos) < float(b.pos))


static func con_ramo(eventi: Array, bivio: Dictionary, scelta: int) -> Array:
	## Nuova lista: gli eventi del percorso più quelli del ramo scelto (0 o 1), in ordine.
	var r := eventi.duplicate()
	var opz: Array = bivio.get("opzioni", [])
	if opz.is_empty():
		return r
	for e in opz[clampi(scelta, 0, opz.size() - 1)].eventi:
		r.append(e.duplicate())
	ordina(r)
	return r


# ---------------------------------------------------------------- regole durante la passeggiata

static func esito_tocco_tronco(distanza: float) -> String:
	## distanza = metri tra il cavallo e il tronco al momento del tocco.
	## "salto" (valido), "presto" (troppo lontano: il tocco non vale), "tardi" (ormai ci inciampa).
	if distanza > TRONCO_FINESTRA_MAX:
		return "presto"
	if distanza < TRONCO_URTO:
		return "tardi"
	return "salto"


static func ramo_ok(andatura: String) -> bool:
	## Sotto un ramo basso si passa solo al passo (o fermi).
	return andatura == "passo" or andatura == "fermo"
