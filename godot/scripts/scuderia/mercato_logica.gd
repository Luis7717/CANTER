class_name MercatoLogica
extends RefCounted
## Logica pura del mercato: offerte del giorno, prezzi, regole di vendita, scorte.
## Stato in Gioco.s.mercato = {giorno, comprate:[indice offerta, ...]} (si azzera quando cambia il giorno).

const N_OFFERTE := 4
## Prezzo d'acquisto = valore × RICARICO.
const RICARICO := 1.2
## Prezzi delle scorte (monete l'una).
const PREZZI_SCORTE := {"fieno": 5, "avena": 12, "carote": 8, "mele": 10, "zollette": 15}
const NOMI_SCORTE := {"fieno": "Fieno", "avena": "Avena", "carote": "Carote", "mele": "Mele", "zollette": "Zollette"}
const DESCR_SCORTE := {"fieno": "sazietà +40", "avena": "sazietà +25, energia +15", "carote": "umore +15, legame +3",
	"mele": "umore +20, legame +3", "zollette": "umore +25, legame +5 (max 2)"}
## Livelli delle offerte (± sulle statistiche di razza): dal cavallo modesto a quello di classe.
const LIVELLI := [-10, -3, 4, 10]
## Una delle offerte è un puledro (più economico), le altre adulti.
const ETA_PULEDRO := [1.0, 2.5]
const ETA_ADULTO := [4.0, 11.0]


static func offerte(rng: RandomNumberGenerator, oggi: int) -> Array:
	## Le N_OFFERTE del giorno, sempre uguali a parità di rng (Gioco.rng("mercato")). Razze diverse tra loro.
	var razze: Array = Cavallo.RAZZE.keys()
	var scelte := []
	while scelte.size() < N_OFFERTE:
		var r: String = razze[rng.randi() % razze.size()]
		if not r in scelte:
			scelte.append(r)
	var puledro := rng.randi() % N_OFFERTE
	var lista := []
	for i in N_OFFERTE:
		var eta_r: Array = ETA_PULEDRO if i == puledro else ETA_ADULTO
		var c := Cavallo.crea(rng, {
			"razza": scelte[i], "giorno": oggi, "livello": LIVELLI[i],
			"eta": rng.randf_range(eta_r[0], eta_r[1]),
		})
		lista.append(c)
	return lista


static func prezzo_acquisto(c: Dictionary, oggi: int) -> int:
	return int(round(Cavallo.valore(c, oggi) * RICARICO))


static func prezzo_vendita(c: Dictionary, oggi: int) -> int:
	return Cavallo.valore(c, oggi)


static func stato_del_giorno(st: Dictionary, oggi: int) -> Dictionary:
	## Azzera le offerte comprate se lo stato è di un altro giorno. Modifica e torna lo stesso Dictionary (salvato).
	if int(st.get("giorno", -1)) != oggi:
		st["giorno"] = oggi
		st["comprate"] = []
	if not st.has("comprate"):
		st["comprate"] = []
	return st


static func comprata(st: Dictionary, indice: int) -> bool:
	for x in st.get("comprate", []):
		if int(x) == indice:
			return true
	return false


static func motivo_no_vendita(cavalli: Array, id: int) -> String:
	## "" se si può vendere; altrimenti il motivo.
	if cavalli.size() <= 1:
		return "È il tuo unico cavallo: la scuderia non può restare vuota."
	for c in cavalli:
		if int(c.id) == id:
			return ""
	return "Cavallo non trovato."


static func avviso_vendita(c: Dictionary) -> String:
	## Avviso da mostrare prima di confermare (vuoto se non serve).
	if c.get("gravida") != null:
		return "%s è gravida: vendendola perdi anche il puledro che aspetta." % c.nome
	return ""


static func costo_scorta(cosa: String, quante: int) -> int:
	return int(PREZZI_SCORTE.get(cosa, 0)) * quante
