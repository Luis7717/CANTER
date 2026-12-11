class_name EsempiMantello
extends RefCounted
## Per la collezione: un genotipo d'esempio per ogni voce (colore, motivo, razza) e l'indizio genetico in italiano.

## Base: baio omozigote senza diluizioni né motivi.
const BASE := {"E": ["E", "E"], "A": ["A", "A"], "Cr": ["n", "n"], "D": ["nd", "nd"], "G": ["g", "g"],
	"Z": ["n", "n"], "F": ["F", "F"], "TO": ["n", "n"], "LP": ["n", "n"], "PATN": ["n", "n"]}

const SAURO := {"E": ["e", "e"]}
const MORELLO := {"A": ["a", "a"]}
const CR1 := {"Cr": ["Cr", "n"]}
const CR2 := {"Cr": ["Cr", "Cr"]}
const DUN := {"D": ["D", "nd"]}
const SILVER := {"Z": ["Z", "n"]}

## colore_id → coppie da cambiare rispetto a BASE.
const COLORI := {
	"sauro": [SAURO], "sauro_lavato": [SAURO, {"F": ["f", "f"]}], "baio": [], "morello": [MORELLO],
	"palomino": [SAURO, CR1], "isabella": [CR1], "morello_fume": [MORELLO, CR1],
	"cremello": [SAURO, CR2], "perlino": [CR2], "smoky_cream": [MORELLO, CR2],
	"falbo_rosso": [SAURO, DUN], "falbo": [DUN], "grullo": [MORELLO, DUN],
	"dunalino": [SAURO, CR1, DUN], "dunskin": [CR1, DUN], "grullo_fume": [MORELLO, CR1, DUN],
	"morello_argento": [MORELLO, SILVER], "baio_argento": [SILVER],
}

const MOTIVI := {
	"tobiano": [{"TO": ["TO", "n"]}],
	"leopardato": [{"LP": ["LP", "n"], "PATN": ["P", "n"]}],
	"coperta": [{"LP": ["LP", "n"]}],
	"fewspot": [{"LP": ["LP", "LP"], "PATN": ["P", "n"]}],
	"grigio": [{"G": ["G", "g"]}],
}

const INDIZI_COLORE := {
	"sauro": "Due copie di e (e/e): niente pigmento nero, rosso dalla testa alla coda.",
	"sauro_lavato": "Un sauro con due copie di f (f/f): criniera e coda chiare, quasi bionde.",
	"baio": "Almeno una E e almeno una A: corpo bruno, crini e gambe neri.",
	"morello": "Almeno una E e due copie di a (a/a): nero ovunque.",
	"palomino": "Un sauro con una sola copia di crema (Cr/n): corpo dorato, crini bianchi.",
	"isabella": "Un baio con una sola copia di crema (Cr/n): corpo giallo, crini neri.",
	"morello_fume": "Un morello con una copia di crema: il nero si schiarisce appena, quasi non si vede.",
	"cremello": "Un sauro con due copie di crema (Cr/Cr): color panna, occhi azzurri.",
	"perlino": "Un baio con due copie di crema (Cr/Cr): panna con crini più scuri, occhi azzurri.",
	"smoky_cream": "Un morello con due copie di crema (Cr/Cr): panna fumoso, occhi azzurri.",
	"falbo_rosso": "Un sauro con il gene dun (D): corpo schiarito, riga mulina sul dorso.",
	"falbo": "Un baio con il gene dun (D): giallo sabbia, crini neri e riga mulina.",
	"grullo": "Un morello con il gene dun (D): grigio topo con riga mulina e zebrature.",
	"dunalino": "Sauro + una crema + dun: un palomino con la riga mulina.",
	"dunskin": "Baio + una crema + dun: un isabella con la riga mulina.",
	"grullo_fume": "Morello + una crema + dun: un grullo ancora più chiaro.",
	"morello_argento": "Un morello con il gene silver (Z): corpo cioccolato, crini argento.",
	"baio_argento": "Un baio con il gene silver (Z): il silver schiarisce solo il nero, crini lavati.",
}

const INDIZI_MOTIVO := {
	"tobiano": "Basta una copia di TO: grandi macchie bianche che attraversano il dorso, gambe bianche.",
	"leopardato": "Una copia di leopard complex (LP/n) più il pattern-1: macchie scure su tutto il corpo bianco.",
	"coperta": "Leopard complex (LP) senza pattern-1: una coperta maculata sulla groppa.",
	"fewspot": "Due copie di LP (LP/LP) più il pattern-1: quasi tutto bianco, poche macchie.",
	"grigio": "Basta una G: il puledro nasce colorato e schiarisce ogni anno fino al bianco.",
}

const NOTE_RAZZA := {
	"Frisone": "Sempre morello (E/E a/a).",
	"Haflinger": "Sempre sauro crini lavati (e/e f/f).",
	"Fjord": "Sempre dun (D/D): falbo, grullo, falbo rosso o le loro varianti crema.",
	"Lipizzano": "Sempre grigi (G): nascono scuri e diventano bianchi.",
	"Appaloosa": "Leopard complex frequente: leopardati, coperte, fewspot.",
	"Paint Horse": "Il tobiano è di casa.",
	"Akhal-Teke": "Crema frequente: palomino, isabella, cremello, perlino.",
	"Andaluso (PRE)": "Molti grigi, qualche crema.",
	"Purosangue Arabo": "Molti grigi; mai crema né dun.",
	"Quarter Horse": "Tutti i colori di base, anche dun e crema.",
}


static func _applica(cambi: Array) -> Dictionary:
	var g: Dictionary = BASE.duplicate(true)
	for c in cambi:
		for locus in c:
			g[locus] = (c[locus] as Array).duplicate()
	return g


static func genotipo_colore(colore_id: String) -> Dictionary:
	## Genotipo che dà proprio quel colore (senza motivi).
	return _applica(COLORI.get(colore_id, []))


static func genotipo_motivo(motivo: String) -> Dictionary:
	## Baio con quel solo motivo.
	return _applica(MOTIVI.get(motivo, []))


static func cavallo_esempio(geni: Dictionary, oggi: int, razza: String = "Maremmano", eta: float = 5.0) -> Dictionary:
	## Cavallo finto per disegnare un esempio (non entra nella scuderia).
	var r := RandomNumberGenerator.new()
	r.seed = hash(razza + Genetica.in_testo(geni))
	var c := Cavallo.crea(r, {"razza": razza, "sesso": "S", "eta": eta, "giorno": oggi, "nome": "Esempio"})
	c.geni = geni
	c.segni = {"testa": "stella", "calze": [0, 0, 0, 0]}
	return c


static func cavallo_razza(razza: String, oggi: int) -> Dictionary:
	## Esempio di razza: colore tipico, sempre lo stesso.
	var r := RandomNumberGenerator.new()
	r.seed = hash("esempio " + razza)
	return Cavallo.crea(r, {"razza": razza, "sesso": "S", "eta": 6.0, "giorno": oggi, "nome": razza})


static func indizio_colore(colore_id: String) -> String:
	return INDIZI_COLORE.get(colore_id, "")


static func indizio_motivo(motivo: String) -> String:
	return INDIZI_MOTIVO.get(motivo, "")


static func indizio_razza(razza: String) -> String:
	var base := "Comprane uno al mercato, o fai nascere un puledro da due genitori %s." % razza
	var nota: String = NOTE_RAZZA.get(razza, "")
	return base if nota == "" else nota + " " + base
