class_name Cure
extends RefCounted
## Logica pura delle cure in scuderia: effetti di ogni azione, limiti giornalieri, spazzolatura a macchie, allenamento
## in piano. Nessun nodo, nessuna casualità: le schermate chiamano `motivo_no()` per sapere se un'azione si può fare,
## consumano la scorta e poi chiamano `applica()`.
##
## Limiti giornalieri per cavallo in `c.cure_oggi = {giorno, fatte:[azione, ...]}` (una voce per ogni volta).

## Azioni che consumano una scorta: azione → chiave di Gioco.s.scorte.
const SCORTA := {"fieno": "fieno", "avena": "avena", "carote": "carote", "mele": "mele", "zollette": "zollette"}

## Effetti sui bisogni (e "legame") di ogni azione semplice.
const EFFETTI := {
	"fieno": {"fame": 40},
	"avena": {"fame": 25, "energia": 15},
	"carote": {"fame": 5, "umore": 15, "legame": 3},
	"mele": {"umore": 20, "legame": 3},
	"zollette": {"umore": 25, "legame": 5},
	"zoccoli": {"umore": 5, "legame": 1},
	"coccole": {"umore": 8, "legame": 2},
}

## Quante volte al giorno si può fare un'azione (assente = senza limite).
## Avena al massimo 2 al giorno: è l'unica cura che dà energia, senza limite si comprava energia per le gare.
const MASSIMO_GIORNO := {"carote": 4, "mele": 3, "zollette": 3, "zoccoli": 1, "coccole": 1, "allenamento": 1, "avena": 2}
## Zollette oltre questa soglia: troppo zucchero, l'umore cala invece di salire.
const ZOLLETTE_BUONE := 2
const TROPPO_ZUCCHERO := -10

## Sopra questa soglia il cavallo non vuole altro cibo (o acqua).
const SAZIO := 95

## Spazzola: una macchia ogni PULIZIA_PER_MACCHIA punti mancanti a 100; finita la spazzolatura, umore e legame.
const PULIZIA_PER_MACCHIA := 10
const MACCHIE_MAX := 10
const PREMIO_SPAZZOLA := {"umore": 5, "legame": 2}

## Allenamento in piano.
const STATS_PIANO := ["velocita", "agilita", "resistenza"]
const ENERGIA_ALLENAMENTO := 20
const ENERGIA_MINIMA := 20

const NOMI_BISOGNI := {"fame": "sazietà", "sete": "acqua", "pulizia": "pulizia", "energia": "energia",
	"umore": "umore", "legame": "legame"}


# ---------------------------------------------------------------- registro giornaliero

static func fatte_oggi(c: Dictionary, oggi: int) -> Array:
	## Le azioni già fatte oggi (vuoto se il registro è di un altro giorno).
	var reg: Variant = c.get("cure_oggi", null)
	if typeof(reg) != TYPE_DICTIONARY or int(reg.get("giorno", -1)) != oggi:
		return []
	return reg.get("fatte", [])


static func conta(c: Dictionary, azione: String, oggi: int) -> int:
	return fatte_oggi(c, oggi).count(azione)


static func segna(c: Dictionary, azione: String, oggi: int) -> void:
	var fatte := fatte_oggi(c, oggi).duplicate()
	fatte.append(azione)
	c["cure_oggi"] = {"giorno": oggi, "fatte": fatte}


# ---------------------------------------------------------------- si può fare?

static func motivo_no(c: Dictionary, azione: String, oggi: int, scorte: Dictionary = {}) -> String:
	## "" se l'azione si può fare; altrimenti la frase da mostrare al giocatore.
	var b: Dictionary = c.get("bisogni", {})
	var nome := String(c.get("nome", "Il cavallo"))
	if SCORTA.has(azione) and int(scorte.get(SCORTA[azione], 0)) <= 0:
		return "Non hai più %s: passa al mercato." % azione
	var limite: int = int(MASSIMO_GIORNO.get(azione, 0))
	if limite > 0 and conta(c, azione, oggi) >= limite:
		return _gia_fatto(nome, azione)
	match azione:
		"fieno":
			if int(b.get("fame", 0)) >= SAZIO:
				return "%s non ha fame: il fieno può aspettare." % nome
		"avena":
			if int(b.get("fame", 0)) >= SAZIO and int(b.get("energia", 0)) >= SAZIO:
				return "%s è sazio e pieno di energia: niente avena per ora." % nome
		"acqua":
			if int(b.get("sete", 0)) >= 100:
				return "Il secchio è pieno e %s ha già bevuto." % nome
		"spazzola":
			if int(b.get("pulizia", 0)) >= 100:
				return "Il mantello di %s è già lucido." % nome
		"allenamento":
			return motivo_no_allenamento(c, oggi)
	return ""


static func motivo_no_allenamento(c: Dictionary, oggi: int) -> String:
	var nome := String(c.get("nome", "Il cavallo"))
	if not Cavallo.montabile(c, oggi):
		return "%s è ancora troppo giovane per lavorare in piano." % nome
	if conta(c, "allenamento", oggi) >= 1:
		return _gia_fatto(nome, "allenamento")
	if int(c.get("bisogni", {}).get("energia", 0)) < ENERGIA_MINIMA:
		return "%s è stanco: oggi lascialo riposare." % nome
	return ""


static func _gia_fatto(nome: String, azione: String) -> String:
	match azione:
		"zollette":
			return "Ha già mangiato abbastanza zollette oggi."
		"carote":
			return "Basta carote per oggi: %s ne ha avute a sufficienza." % nome
		"mele":
			return "Basta mele per oggi: %s ne ha avute a sufficienza." % nome
		"zoccoli":
			return "Gli zoccoli di %s sono già puliti oggi." % nome
		"coccole":
			return "%s ha già avuto le sue coccole oggi." % nome
		"allenamento":
			return "%s ha già lavorato in piano oggi." % nome
	return "Per oggi basta così."


# ---------------------------------------------------------------- effetti

static func applica(c: Dictionary, azione: String, oggi: int) -> Dictionary:
	## Applica un'azione semplice (cibo, acqua, zoccoli, coccole) e la segna nel registro.
	## Torna le variazioni effettive {bisogno|legame: delta}. Non controlla i limiti: chiama prima motivo_no().
	var prima := _istantanea(c)
	if azione == "acqua":
		c.bisogni["sete"] = 100
	else:
		var eff: Dictionary = EFFETTI.get(azione, {})
		if azione == "zollette" and conta(c, "zollette", oggi) >= ZOLLETTE_BUONE:
			eff = {"umore": TROPPO_ZUCCHERO}
		_somma(c, eff)
	segna(c, azione, oggi)
	return differenze(prima, _istantanea(c))


static func macchie_iniziali(pulizia: int) -> int:
	## Quante macchie di sporco disegnare: una ogni PULIZIA_PER_MACCHIA punti mancanti (arrotondato per eccesso).
	var mancano := clampi(100 - pulizia, 0, 100)
	return clampi(ceili(float(mancano) / PULIZIA_PER_MACCHIA), 0, MACCHIE_MAX)


static func togli_macchia(c: Dictionary, rimaste: int, oggi: int) -> Dictionary:
	## Una macchia tolta con la spazzola. Quando non ne restano, pulizia a 100 e (una volta al giorno) umore e legame.
	var prima := _istantanea(c)
	var b: Dictionary = c.bisogni
	b["pulizia"] = mini(100, int(b.get("pulizia", 0)) + PULIZIA_PER_MACCHIA)
	if rimaste <= 0:
		b["pulizia"] = 100
		if conta(c, "spazzola", oggi) == 0:
			_somma(c, PREMIO_SPAZZOLA)
			segna(c, "spazzola", oggi)
	return differenze(prima, _istantanea(c))


static func punti_allenamento(forma: float) -> int:
	## 1-3 punti secondo la forma del giorno (0.6..1.1).
	if forma >= 0.95:
		return 3
	if forma >= 0.8:
		return 2
	return 1


static func allena_in_piano(c: Dictionary, stat: String, oggi: int) -> Dictionary:
	## Allenamento in piano: stat in STATS_PIANO. Torna {stat, punti (aumento effettivo), energia (delta)}.
	var punti := punti_allenamento(Cavallo.forma(c))
	var aumento := Cavallo.allena(c, stat, punti)
	var b: Dictionary = c.bisogni
	var e0 := int(b.get("energia", 0))
	b["energia"] = maxi(0, e0 - ENERGIA_ALLENAMENTO)
	segna(c, "allenamento", oggi)
	return {"stat": stat, "punti": aumento, "energia": int(b.energia) - e0}


# ---------------------------------------------------------------- aiuti

static func differenze(prima: Dictionary, dopo: Dictionary) -> Dictionary:
	var d := {}
	for k in dopo:
		var x := int(dopo[k]) - int(prima.get(k, 0))
		if x != 0:
			d[k] = x
	return d


static func descrivi(delta: Dictionary) -> Array:
	## ["+15 umore", "+3 legame", ...] per le scritte fluttuanti.
	var righe := []
	for k in delta:
		righe.append("%+d %s" % [int(delta[k]), NOMI_BISOGNI.get(k, k)])
	return righe


static func _istantanea(c: Dictionary) -> Dictionary:
	var x := {}
	var b: Dictionary = c.get("bisogni", {})
	for k in Cavallo.BISOGNI:
		x[k] = int(b.get(k, 0))
	x["legame"] = int(c.get("legame", 0))
	return x


static func _somma(c: Dictionary, eff: Dictionary) -> void:
	var b: Dictionary = c.bisogni
	for k in eff:
		if k == "legame":
			c["legame"] = clampi(int(c.get("legame", 0)) + int(eff[k]), 0, 100)
		else:
			b[k] = clampi(int(b.get(k, 0)) + int(eff[k]), 0, 100)
