class_name SaltoRegole
extends RefCounted
## Regole del salto ostacoli (logica pura, testata in tests/test_salto_regole.gd).
##
## Unità: distanze in metri, altezze in cm, tempi in secondi. Errore di stacco: metri rispetto al punto di battuta
## ideale, negativo = presto (lontano dall'ostacolo), positivo = tardi (sotto l'ostacolo).
## Penalità secondo il regolamento a tempo (tabella A): abbattimento 4, prima disobbedienza 4, seconda = eliminazione,
## piede in riviera 4, 1 penalità ogni 4 secondi iniziati oltre il tempo accordato, oltre il tempo limite (doppio) eliminato.

const PEN_ABBATTUTO := 4
const PEN_RIFIUTO := 4
const PEN_ACQUA := 4
const RIFIUTI_ELIMINAZIONE := 2
const SECONDI_PER_PENALITA := 4.0
const FATTORE_TEMPO_LIMITE := 2.0
## Il tracciato vero ha curve e cambi di mano: il tempo accordato si calcola su un percorso più lungo del rettilineo.
const FATTORE_TRACCIATO := 1.15

const ENERGIA_MINIMA := 20
const ENERGIA_GARA := 30
const ENERGIA_ALLENAMENTO := 20

## Finestre di stacco (metri) a fattore 1: oltre "presto" il cavallo si rifiuta, oltre "tardi" arriva sotto e si ferma.
const FINESTRA_PERFETTA := 0.45
const FINESTRA_BUONA := 1.0
const LIMITE_TARDI := 1.6
const LIMITE_PRESTO := 2.8
## Prima di questa distanza dal punto ideale un tocco non conta (nessun ostacolo in avvicinamento).
const ZONA_APPROCCIO := 5.0
## Margine minimo tra il punto di stacco più tardivo e la barriera.
const MARGINE_BARRIERA := 0.15
const ALTEZZA_RIFERIMENTO := 150.0

## Velocità del galoppo (m/s) = BASE + GAMMA × velocità/100, poi × forma (poco).
const VELOCITA_BASE := 4.6
const VELOCITA_GAMMA := 1.6

const CATEGORIE := [
	{"id": "ludica", "nome": "Ludica 60", "breve": "L 60", "altezza": 60, "quota": 20, "premi": [120, 70, 40],
		"ostacoli": 8, "velocita": 300, "finestra": 1.35, "zona": true, "rivali": 0.42,
		"combinazioni": [], "triplice": false, "riviera": 0},
	{"id": "b100", "nome": "B 100", "breve": "B 100", "altezza": 100, "quota": 40, "premi": [300, 180, 100],
		"ostacoli": 9, "velocita": 325, "finestra": 1.2, "zona": true, "rivali": 0.55,
		"combinazioni": ["doppia"], "triplice": false, "riviera": 0},
	{"id": "c120", "nome": "C 120", "breve": "C 120", "altezza": 120, "quota": 90, "premi": [700, 400, 220],
		"ostacoli": 10, "velocita": 350, "finestra": 1.05, "zona": true, "rivali": 0.66,
		"combinazioni": ["doppia"], "triplice": true, "riviera": 0},
	{"id": "c135", "nome": "C 135", "breve": "C 135", "altezza": 135, "quota": 180, "premi": [1500, 850, 450],
		"ostacoli": 11, "velocita": 350, "finestra": 0.95, "zona": false, "rivali": 0.76,
		"combinazioni": ["doppia", "tripla"], "triplice": false, "riviera": 350},
	{"id": "gp", "nome": "Gran Premio 150", "breve": "GP 150", "altezza": 150, "quota": 350, "premi": [3200, 1800, 900],
		"ostacoli": 12, "velocita": 375, "finestra": 0.85, "zona": false, "rivali": 0.86,
		"combinazioni": ["doppia", "tripla"], "triplice": true, "riviera": 400},
]

## Allenamento: gratuito, nessun rivale né premio.
const ALLENAMENTO := {"id": "allenamento", "nome": "Allenamento", "breve": "Allenamento", "altezza": 80, "quota": 0,
	"premi": [], "ostacoli": 8, "velocita": 300, "finestra": 1.35, "zona": true, "rivali": 0.0,
	"combinazioni": ["doppia"], "triplice": false, "riviera": 0}


# ---------------------------------------------------------------- categorie e sblocchi

static func categoria(id: String) -> Dictionary:
	if id == ALLENAMENTO.id:
		return ALLENAMENTO
	for c in CATEGORIE:
		if c.id == id:
			return c
	return CATEGORIE[0]


static func indice(id: String) -> int:
	for i in CATEGORIE.size():
		if CATEGORIE[i].id == id:
			return i
	return -1


static func stato_predefinito() -> Dictionary:
	return {"record": {}, "aiuto_zona": true}


static func record(st: Dictionary, id: String) -> Dictionary:
	return st.get("record", {}).get(id, {})


static func sbloccata(st: Dictionary, i: int) -> bool:
	## La prima è sempre aperta; le altre dopo un piazzamento (1°-3°) nella categoria precedente.
	if i <= 0:
		return true
	var r := record(st, CATEGORIE[i - 1].id)
	var best := int(r.get("piazzamento", 0))
	return best >= 1 and best <= 3


static func premio(cat: Dictionary, posizione: int) -> int:
	var premi: Array = cat.get("premi", [])
	if posizione < 1 or posizione > premi.size():
		return 0
	return int(premi[posizione - 1])


static func zona_visibile(cat: Dictionary, aiuto: bool) -> bool:
	## Nelle categorie alte si salta "a occhio": l'aiuto non c'è.
	return bool(cat.get("zona", true)) and aiuto


# ---------------------------------------------------------------- cavallo

static func capacita(c: Dictionary) -> float:
	## Capacità di salto 0..~1.1: salto e agilità, per la forma del giorno.
	var st: Dictionary = c.get("stats", {})
	var base := (float(st.get("salto", 50)) * 0.7 + float(st.get("agilita", 50)) * 0.3) / 100.0
	return base * Cavallo.forma(c)


static func velocita(c: Dictionary) -> float:
	## Velocità del galoppo in m/s.
	var vel := float(c.get("stats", {}).get("velocita", 50)) / 100.0
	return velocita_da_livello(vel) * (0.9 + 0.1 * Cavallo.forma(c))


static func velocita_da_livello(livello: float) -> float:
	return VELOCITA_BASE + VELOCITA_GAMMA * livello


static func adatto(c: Dictionary, oggi: int) -> String:
	## "" se il cavallo può gareggiare, altrimenti il motivo (per spiegarlo al giocatore).
	if not Cavallo.montabile(c, oggi):
		return "ha %d anni: si monta da %d" % [int(Cavallo.eta_anni(c, oggi)), int(Cavallo.ETA_MONTABILE)]
	var en := int(c.get("bisogni", {}).get("energia", 0))
	if en < ENERGIA_MINIMA:
		return "è stanco (energia %d, ne serve %d)" % [en, ENERGIA_MINIMA]
	return ""


# ---------------------------------------------------------------- stacco

static func finestre(cat: Dictionary, c: Dictionary) -> Dictionary:
	## Ampiezza delle finestre (metri): categoria più alta = più strette; carattere basso = più strette.
	var car := float(c.get("stats", {}).get("carattere", 50)) / 100.0
	var k := float(cat.get("finestra", 1.0)) * (0.85 + 0.3 * car)
	return {
		"perfetto": FINESTRA_PERFETTA * k,
		"buono": FINESTRA_BUONA * k,
		"tardi": LIMITE_TARDI * k,
		"presto": maxf(LIMITE_PRESTO, FINESTRA_BUONA * k + 0.9),
	}


static func limite_tardi(fin: Dictionary, el: Dictionary) -> float:
	## Oltre questo errore il cavallo è "sotto" l'ostacolo: senza stacco si ferma (rifiuto).
	return minf(float(fin.tardi), float(el.ideale) - MARGINE_BARRIERA)


static func difficolta(el: Dictionary) -> float:
	if el.tipo == "riviera":
		return float(el.larghezza) / 450.0 * 0.8
	var d := float(el.altezza) / ALTEZZA_RIFERIMENTO * 0.8
	if el.tipo == "oxer" or el.tipo == "triplice":
		d += 0.08
	return d


static func prob_base(el: Dictionary, cap: float) -> float:
	## Probabilità di errore con uno stacco qualunque, se il cavallo non è all'altezza dell'ostacolo.
	return clampf(0.02 + 0.45 * (difficolta(el) - cap), 0.01, 0.35)


static func prob_errore(errore: float, el: Dictionary, fin: Dictionary, cap: float) -> float:
	## Probabilità di abbattere (o di mettere il piede in acqua) per questo errore di stacco.
	var a := absf(errore)
	var base := prob_base(el, cap)
	var p: float
	if a <= float(fin.perfetto):
		p = base * 0.4
	elif a <= float(fin.buono):
		p = base + 0.15 * (a - float(fin.perfetto)) / (float(fin.buono) - float(fin.perfetto))
	else:
		var limite := float(fin.presto) if errore < 0.0 else float(fin.tardi)
		var oltre := clampf((a - float(fin.buono)) / maxf(limite - float(fin.buono), 0.01), 0.0, 1.0)
		p = base + 0.25 + 0.45 * oltre
	if el.tipo == "riviera" and errore < 0.0:
		p *= 1.3   # stacco lontano dalla riviera: non arriva dall'altra parte
	return clampf(p, 0.0, 0.92)


static func esito_stacco(errore: float, el: Dictionary, fin: Dictionary, cap: float, rng: RandomNumberGenerator) -> Dictionary:
	## Esito di uno stacco: perfetto / buono / abbattuto / acqua (riviera) / rifiuto (troppo presto).
	if errore < -float(fin.presto):
		return {"esito": "rifiuto", "motivo": "presto", "penalita": PEN_RIFIUTO, "errore": errore, "prob": 1.0}
	var p := prob_errore(errore, el, fin, cap)
	var sbaglia := rng.randf() < p
	var esito := "perfetto" if absf(errore) <= float(fin.perfetto) else "buono"
	var pen := 0
	if sbaglia:
		esito = "acqua" if el.tipo == "riviera" else "abbattuto"
		pen = PEN_ACQUA if el.tipo == "riviera" else PEN_ABBATTUTO
	return {"esito": esito, "penalita": pen, "errore": errore, "prob": p}


static func esito_mancato(errore: float, el: Dictionary, fin: Dictionary) -> bool:
	## true se il cavallo è arrivato sotto l'ostacolo senza stacco: rifiuto.
	return errore > limite_tardi(fin, el)


static func giudizio(errore: float, fin: Dictionary) -> String:
	## Breve commento per il giocatore ("un po' presto"...): aiuta a imparare il ritmo.
	if absf(errore) <= float(fin.perfetto):
		return ""
	var quanto := "un po' " if absf(errore) <= float(fin.buono) else "molto "
	return quanto + ("presto" if errore < 0.0 else "tardi")


# ---------------------------------------------------------------- tempo e penalità

static func tempo_massimo(lunghezza_m: float, cat: Dictionary) -> int:
	var m_s := float(cat.velocita) / 60.0
	return int(ceil(lunghezza_m * FATTORE_TRACCIATO / m_s))


static func penalita_tempo(tempo: float, tempo_max: float) -> int:
	## 1 penalità ogni 4 secondi iniziati oltre il tempo accordato.
	var oltre := tempo - tempo_max
	if oltre <= 0.0:
		return 0
	return int(ceil(oltre / SECONDI_PER_PENALITA - 0.000001))


static func risultato_giro(pen_ostacoli: int, rifiuti: int, tempo: float, tempo_max: float) -> Dictionary:
	## Risultato finale di un giro: penalità totali (ostacoli + tempo), tempo, eliminazione.
	var elim := rifiuti >= RIFIUTI_ELIMINAZIONE or tempo > tempo_max * FATTORE_TEMPO_LIMITE
	var pen := pen_ostacoli + penalita_tempo(tempo, tempo_max)
	return {"penalita": pen, "tempo": snappedf(tempo, 0.01), "eliminato": elim, "rifiuti": rifiuti}


static func testo_tempo(t: float) -> String:
	return ("%.2f" % t).replace(".", ",")


static func testo_risultato(r: Dictionary) -> String:
	if r.is_empty():
		return "–"
	if bool(r.get("eliminato", false)):
		return "Elim."
	return "%d · %s" % [int(r.penalita), testo_tempo(float(r.tempo))]


# ---------------------------------------------------------------- dopo la gara

static func registra(st: Dictionary, cat_id: String, posizione: int, giro: Dictionary) -> Dictionary:
	## Aggiorna i record personali della categoria. Torna {nuovo_piazzamento, nuovo_tempo}.
	var tutti: Dictionary = st.get_or_add("record", {})
	var r: Dictionary = tutti.get_or_add(cat_id, {"gare": 0, "piazzamento": 0, "netti": 0, "vittorie": 0, "tempo_netto": 0.0})
	r.gare = int(r.get("gare", 0)) + 1
	var esito := {"nuovo_piazzamento": false, "nuovo_tempo": false}
	var best := int(r.get("piazzamento", 0))
	if posizione >= 1 and (best == 0 or posizione < best):
		r.piazzamento = posizione
		esito.nuovo_piazzamento = true
	if posizione == 1:
		r.vittorie = int(r.get("vittorie", 0)) + 1
	var netto := not bool(giro.get("eliminato", false)) and int(giro.get("penalita", 99)) == 0
	if netto:
		r.netti = int(r.get("netti", 0)) + 1
		var t := float(giro.tempo)
		var prima := float(r.get("tempo_netto", 0.0))
		if prima <= 0.0 or t < prima:
			r.tempo_netto = t
			esito.nuovo_tempo = true
	return esito


static func aggiorna_cavallo(c: Dictionary, cat: Dictionary, posizione: int, netto: bool) -> Dictionary:
	## Fatica, esperienza e allenamento dopo una gara (o un allenamento). Modifica il cavallo; torna il riepilogo.
	var allenamento: bool = cat.id == ALLENAMENTO.id
	var energia := ENERGIA_ALLENAMENTO if allenamento else ENERGIA_GARA
	var b: Dictionary = c.get_or_add("bisogni", {})
	b.energia = maxi(0, int(b.get("energia", 0)) - energia)
	var xp := 5 if allenamento else 10 + (10 if posizione >= 1 and posizione <= 3 else 0)
	if netto:
		xp += 5
	var x: Dictionary = c.get_or_add("xp", {"salto": 0, "passeggiate": 0})
	x.salto = int(x.get("salto", 0)) + xp
	if not allenamento:
		c.gare = int(c.get("gare", 0)) + 1
		if posizione == 1:
			c.vittorie = int(c.get("vittorie", 0)) + 1
	var punti := 1.0 + (1.0 if netto else 0.0)
	var salto := Cavallo.allena(c, "salto", punti)
	return {"energia": -energia, "xp": xp, "salto": salto}
