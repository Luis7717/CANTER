class_name Cavallo
extends RefCounted
## Il cavallo è un Dictionary (salvabile in JSON). Qui ci sono solo funzioni statiche che lo creano e lo leggono.
##
## Campi:
##   id:int  nome:String  razza:String (chiave di RAZZE)  sesso:"F" fattrice | "S" stallone | "C" castrone
##   nascita:int (giorno di gioco della nascita; può essere negativo = nato prima dell'inizio)
##   geni:Dictionary (vedi Genetica)  segni:{testa:String, calze:[int ×4]}  (0 niente, 1 balzana bassa, 2 alta)
##   stats:{velocita, resistenza, salto, agilita, carattere} 0..100  potenziale:int 0..100 (tetto delle stats)
##   bisogni:{fame, sete, pulizia, energia, umore} 0..100 (100 = sta benissimo)
##   legame:int 0..100   xp:{salto:int, passeggiate:int}   vittorie:int   gare:int   genitori:[id_padre, id_madre]
##   gravida: {padre_geni, padre_nome, padre_razza, padre_stats, termine:int} oppure null  (solo fattrici)

## Un anno di vita ogni GIORNI_PER_ANNO giornate di gioco.
const GIORNI_PER_ANNO := 8
## Età minima per gare e passeggiate, e per la riproduzione.
const ETA_MONTABILE := 3.0
const ETA_RIPRODUZIONE := 3.0
## Quanto calano i bisogni a ogni fine giornata.
const CALO := {"fame": 35, "sete": 45, "pulizia": 25, "energia": -40, "umore": 15}

const STATS := ["velocita", "resistenza", "salto", "agilita", "carattere"]
const NOMI_STATS := {"velocita": "Velocità", "resistenza": "Resistenza", "salto": "Salto", "agilita": "Agilità", "carattere": "Carattere"}
const BISOGNI := ["fame", "sete", "pulizia", "energia", "umore"]
const TESTA := ["", "stella", "lista", "lista larga", "fiore", "muso bianco"]

## Razze: statistiche di base (media), prezzo e frequenze dei geni (vedi Genetica.geni_casuali).
const RAZZE := {
	"Purosangue Inglese": {"stats": [88, 70, 62, 70, 45], "prezzo": 4200, "geni": {"Cr": 0.0, "D": 0.0, "LP": 0.0, "TO": 0.0, "Z": 0.0}},
	"Purosangue Arabo": {"stats": [72, 92, 55, 78, 50], "prezzo": 3800, "geni": {"Cr": 0.0, "D": 0.0, "LP": 0.0, "TO": 0.0, "G": 0.3, "Z": 0.0}},
	"Hannoveraner": {"stats": [70, 72, 86, 70, 68], "prezzo": 4600, "geni": {"Cr": 0.0, "D": 0.0, "LP": 0.0, "TO": 0.0}},
	"Frisone": {"stats": [60, 66, 62, 58, 80], "prezzo": 3500, "geni": {"E": ["E", "E"], "A": ["a", "a"], "Cr": 0.0, "D": 0.0, "G": 0.0, "TO": 0.0, "LP": 0.0, "Z": 0.0}},
	"Andaluso (PRE)": {"stats": [64, 68, 66, 82, 74], "prezzo": 3900, "geni": {"G": 0.45, "Cr": 0.04, "TO": 0.0, "LP": 0.0, "D": 0.0}},
	"Lipizzano": {"stats": [58, 70, 64, 84, 78], "prezzo": 4000, "geni": {"G": ["G", "g"], "Cr": 0.0, "TO": 0.0, "LP": 0.0, "D": 0.0}},
	"Haflinger": {"stats": [52, 80, 50, 60, 88], "prezzo": 1800, "geni": {"E": ["e", "e"], "F": ["f", "f"], "Cr": 0.0, "D": 0.0, "G": 0.0, "TO": 0.0, "LP": 0.0}},
	"Maremmano": {"stats": [62, 84, 58, 62, 76], "prezzo": 2200, "geni": {"A": 0.6, "Cr": 0.0, "TO": 0.0, "LP": 0.0, "G": 0.05}},
	"Quarter Horse": {"stats": [80, 66, 56, 80, 82], "prezzo": 2800, "geni": {"Cr": 0.12, "D": 0.1, "G": 0.05, "TO": 0.0, "LP": 0.0}},
	"Paint Horse": {"stats": [74, 68, 56, 76, 78], "prezzo": 2700, "geni": {"TO": 0.35, "Cr": 0.08, "D": 0.04, "LP": 0.0}},
	"Appaloosa": {"stats": [68, 74, 58, 72, 74], "prezzo": 2900, "geni": {"LP": 0.45, "PATN": 0.4, "TO": 0.0, "Cr": 0.05}},
	"Akhal-Teke": {"stats": [80, 86, 64, 74, 52], "prezzo": 5200, "geni": {"Cr": 0.25, "D": 0.0, "TO": 0.0, "LP": 0.0, "G": 0.08}},
	"Fjord": {"stats": [48, 82, 46, 58, 90], "prezzo": 1700, "geni": {"D": ["D", "D"], "A": 0.6, "Cr": 0.1, "G": 0.0, "TO": 0.0, "LP": 0.0, "Z": 0.0}},
}

const NOMI_F := ["Aurora", "Stella", "Luna", "Brezza", "Perla", "Nuvola", "Ambra", "Gioia", "Dalia", "Iris", "Mirtilla",
	"Viola", "Selva", "Calliope", "Ginestra", "Bianca", "Fiamma", "Melody", "Zaira", "Esmeralda", "Neve", "Alba"]
const NOMI_M := ["Tempesta", "Zefiro", "Orione", "Furia", "Baldo", "Ercole", "Fulmine", "Indaco", "Mistral", "Ombra",
	"Sirio", "Corsaro", "Diamante", "Tuono", "Achille", "Ramon", "Brigante", "Cassio", "Nembo", "Sultano", "Falco"]


static func crea(rng: RandomNumberGenerator, opz: Dictionary = {}) -> Dictionary:
	## Cavallo nuovo a caso. opz: razza, sesso, eta (anni), giorno (oggi), nome, id, livello (+/- sulle stats).
	var razza: String = opz.get("razza", RAZZE.keys()[rng.randi() % RAZZE.size()])
	var r: Dictionary = RAZZE[razza]
	var sesso: String = opz.get("sesso", ["F", "S", "C"][rng.randi() % 3])
	var eta: float = float(opz.get("eta", rng.randf_range(4.0, 9.0)))
	var oggi: int = int(opz.get("giorno", 1))
	var liv: float = float(opz.get("livello", 0))
	var stats := {}
	for i in STATS.size():
		stats[STATS[i]] = clampi(int(round(r.stats[i] + liv + rng.randfn(0.0, 6.0))), 15, 99)
	var nomi: Array = NOMI_F if sesso == "F" else NOMI_M
	return {
		"id": int(opz.get("id", 0)),
		"nome": String(opz.get("nome", nomi[rng.randi() % nomi.size()])),
		"razza": razza, "sesso": sesso,
		"nascita": oggi - int(round(eta * GIORNI_PER_ANNO)),
		"geni": Genetica.geni_casuali(rng, r.geni),
		"segni": segni_casuali(rng),
		"stats": stats,
		"potenziale": clampi(int(round(_media(stats) + rng.randf_range(8.0, 20.0))), 40, 100),
		"bisogni": {"fame": 80, "sete": 80, "pulizia": 70, "energia": 90, "umore": 75},
		"legame": 10, "xp": {"salto": 0, "passeggiate": 0}, "vittorie": 0, "gare": 0,
		"genitori": [], "gravida": null,
	}


static func segni_casuali(rng: RandomNumberGenerator) -> Dictionary:
	var testa: String = TESTA[rng.randi() % TESTA.size()] if rng.randf() < 0.6 else ""
	var calze := []
	for i in 4:
		calze.append(0 if rng.randf() < 0.65 else (1 if rng.randf() < 0.6 else 2))
	return {"testa": testa, "calze": calze}


static func eta_anni(c: Dictionary, oggi: int) -> float:
	return float(oggi - int(c.get("nascita", 0))) / GIORNI_PER_ANNO


static func mantello(c: Dictionary, oggi: int) -> Dictionary:
	return Genetica.mantello(c.get("geni", {}), eta_anni(c, oggi))


static func montabile(c: Dictionary, oggi: int) -> bool:
	return eta_anni(c, oggi) >= ETA_MONTABILE


static func forma(c: Dictionary) -> float:
	## Moltiplicatore delle prestazioni 0.6..1.1: bisogni medi e legame.
	var b: Dictionary = c.get("bisogni", {})
	var somma := 0.0
	for k in BISOGNI:
		somma += float(b.get(k, 50))
	var media := somma / BISOGNI.size() / 100.0
	return clampf(0.6 + 0.4 * media + 0.1 * float(c.get("legame", 0)) / 100.0, 0.6, 1.1)


static func cura(c: Dictionary, bisogno: String, quanto: int, legame: int = 1) -> void:
	## Alza un bisogno (tetto 100) e il legame. Modifica il cavallo sul posto (è un nodo dello stato di gioco).
	var b: Dictionary = c.bisogni
	b[bisogno] = clampi(int(b.get(bisogno, 0)) + quanto, 0, 100)
	c.legame = clampi(int(c.get("legame", 0)) + legame, 0, 100)


static func allena(c: Dictionary, stat: String, punti: float) -> int:
	## Aggiunge punti a una statistica senza superare il potenziale. Torna l'aumento intero effettivo.
	var prima: int = int(c.stats.get(stat, 0))
	var tetto: int = int(c.get("potenziale", 100))
	var dopo: int = mini(tetto, prima + int(round(punti)))
	c.stats[stat] = maxi(prima, dopo)
	return c.stats[stat] - prima


static func passa_giorno(c: Dictionary) -> void:
	for k in CALO:
		c.bisogni[k] = clampi(int(c.bisogni.get(k, 0)) - int(CALO[k]), 0, 100)
	# l'energia si ricarica col riposo, ma meno se il cavallo ha fame o sete
	if int(c.bisogni.fame) < 25 or int(c.bisogni.sete) < 25:
		c.bisogni.energia = mini(int(c.bisogni.energia), 50)
		c.legame = maxi(0, int(c.legame) - 3)


static func valore(c: Dictionary, oggi: int) -> int:
	## Prezzo di vendita indicativo.
	var base: int = int(RAZZE.get(c.razza, {"prezzo": 2000}).prezzo)
	var e := eta_anni(c, oggi)
	var k_eta := 0.6 if e < 2.0 else (1.0 if e < 12.0 else 0.6)
	return int(round(base * (0.4 + _media(c.stats) / 100.0) * k_eta + 40 * int(c.get("vittorie", 0))))


static func _media(stats: Dictionary) -> float:
	var s := 0.0
	for k in STATS:
		s += float(stats.get(k, 0))
	return s / STATS.size()
