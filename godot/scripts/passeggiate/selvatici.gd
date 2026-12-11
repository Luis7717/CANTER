class_name Selvatici
extends RefCounted
## Cavalli selvatici dei sentieri: evento raro, mantelli rari (genotipo scelto apposta), avvicinamento al passo.

## Probabilità che il selvatico compaia in una passeggiata (la Montagna è il posto giusto).
const PROBABILITA := {"bosco": 0.06, "lago": 0.08, "spiaggia": 0.10, "montagna": 0.22}

## Secondi al passo (o fermi) che servono per avvicinarlo, e per quanto resta in vista.
const SECONDI_AL_PASSO := 4.0
const FINESTRA := 11.0

## Genotipo di partenza (baio, niente diluizioni né motivi): ogni mantello raro sovrascrive i loci che contano.
const GENI_BASE := {"E": ["E", "e"], "A": ["A", "a"], "Cr": ["n", "n"], "D": ["nd", "nd"], "G": ["g", "g"],
	"Z": ["n", "n"], "F": ["F", "f"], "TO": ["n", "n"], "LP": ["n", "n"], "PATN": ["n", "n"]}

## Mantelli rari: razza plausibile, geni, colore e motivo attesi (verificati nei test con Genetica.mantello),
## sentieri dove è più facile incontrarlo.
const RARI := {
	"grullo": {"razza": "Fjord", "colore": "grullo", "motivo": "",
		"geni": {"E": ["E", "E"], "A": ["a", "a"], "D": ["D", "D"]}, "dove": ["montagna"]},
	"falbo": {"razza": "Fjord", "colore": "falbo", "motivo": "",
		"geni": {"E": ["E", "E"], "A": ["A", "a"], "D": ["D", "D"]}, "dove": ["montagna", "bosco"]},
	"leopardato": {"razza": "Appaloosa", "colore": "baio", "motivo": "leopardato",
		"geni": {"LP": ["LP", "n"], "PATN": ["P", "P"]}, "dove": ["bosco", "lago"]},
	"fewspot": {"razza": "Appaloosa", "colore": "baio", "motivo": "fewspot",
		"geni": {"LP": ["LP", "LP"], "PATN": ["P", "n"]}, "dove": ["lago"]},
	"coperta": {"razza": "Appaloosa", "colore": "sauro", "motivo": "coperta",
		"geni": {"E": ["e", "e"], "LP": ["LP", "n"]}, "dove": ["bosco"]},
	"silver": {"razza": "Quarter Horse", "colore": "morello_argento", "motivo": "",
		"geni": {"A": ["a", "a"], "Z": ["Z", "n"]}, "dove": ["montagna", "bosco"]},
	"falbo_isabella": {"razza": "Quarter Horse", "colore": "dunskin", "motivo": "",
		"geni": {"Cr": ["Cr", "n"], "D": ["D", "nd"]}, "dove": ["spiaggia"]},
	"perlino": {"razza": "Akhal-Teke", "colore": "perlino", "motivo": "",
		"geni": {"Cr": ["Cr", "Cr"]}, "dove": ["spiaggia"]},
	"cremello": {"razza": "Akhal-Teke", "colore": "cremello", "motivo": "",
		"geni": {"E": ["e", "e"], "Cr": ["Cr", "Cr"]}, "dove": ["spiaggia", "lago"]},
}
const PESO_DOVE := 3.0

const NOMI := ["Vento", "Nebbia", "Rovo", "Ginepro", "Sabbia", "Pietra", "Lichene", "Torrente", "Brina", "Selce",
	"Libeccio", "Corallo", "Tramontana", "Muschio", "Scoglio", "Genziana"]


static func probabilita(sid: String) -> float:
	return float(PROBABILITA.get(sid, 0.05))


static func scegli(rng: RandomNumberGenerator, sid: String) -> String:
	## Mantello raro a caso, più probabile quello tipico del sentiero.
	var chiavi := RARI.keys()
	var tot := 0.0
	for k in chiavi:
		tot += _peso(k, sid)
	var x := rng.randf() * tot
	for k in chiavi:
		x -= _peso(k, sid)
		if x < 0.0:
			return String(k)
	return String(chiavi[chiavi.size() - 1])


static func _peso(chiave: String, sid: String) -> float:
	return PESO_DOVE if sid in RARI[chiave].dove else 1.0


static func geni(chiave: String) -> Dictionary:
	## Genotipo completo (tutti i loci) del mantello raro.
	var g: Dictionary = GENI_BASE.duplicate(true)
	var over: Dictionary = RARI[chiave].geni
	for locus in over:
		g[locus] = (over[locus] as Array).duplicate()
	return g


static func nome_mantello(chiave: String) -> String:
	return String(Genetica.mantello(geni(chiave), 5.0).nome)


static func crea(rng: RandomNumberGenerator, chiave: String, giorno: int, sid: String) -> Dictionary:
	## Il selvatico come cavallo vero, pronto per Gioco.aggiungi_cavallo.
	var r: Dictionary = RARI[chiave]
	var c := Cavallo.crea(rng, {"razza": r.razza, "eta": rng.randf_range(4.0, 7.0), "giorno": giorno,
		"nome": String(NOMI[rng.randi() % NOMI.size()]), "livello": -4, "sesso": ["F", "S"][rng.randi() % 2]})
	c.geni = geni(chiave)
	c.legame = 0
	c.bisogni.umore = 60
	c.bisogni.pulizia = 35
	c["selvatico"] = {"sentiero": sid, "giorno": giorno}
	return c


# ---------------------------------------------------------------- avvicinamento

static func stato_iniziale() -> Dictionary:
	return {"t": 0.0, "calma": 0.0, "esito": ""}


static func avvicina(stato: Dictionary, andatura: String, delta: float) -> Dictionary:
	## Nuovo stato dopo delta secondi. Al passo (o fermi) ci si avvicina; al trotto si resta a distanza;
	## al galoppo fugge. esito: "" (in corso), "avvicinato", "fuggito".
	var s := stato.duplicate()
	if String(s.esito) != "":
		return s
	s.t = float(s.t) + delta
	if andatura == "galoppo":
		s.esito = "fuggito"
		return s
	if andatura == "passo" or andatura == "fermo":
		s.calma = float(s.calma) + delta
	if float(s.calma) >= SECONDI_AL_PASSO:
		s.esito = "avvicinato"
	elif float(s.t) >= FINESTRA:
		s.esito = "fuggito"
	return s


static func progresso(stato: Dictionary) -> float:
	return clampf(float(stato.get("calma", 0.0)) / SECONDI_AL_PASSO, 0.0, 1.0)
