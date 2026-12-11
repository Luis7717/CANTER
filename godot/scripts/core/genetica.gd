class_name Genetica
extends RefCounted
## Genetica del mantello del cavallo, semplificata ma vera.
##
## Ogni locus è una coppia di alleli (Array di 2 String). Il primo nome di ogni coppia in LOCI è l'allele dominante
## (o quello che "fa effetto"), il secondo il recessivo / assente.
##   E  : "E" estensione (pigmento nero possibile) / "e" (sauro se e/e)
##   A  : "A" agouti (nero solo su crini e gambe = baio) / "a" (morello se a/a)
##   Cr : "Cr" crema, dose dipendente (1 = palomino/isabella/fumé, 2 = cremello/perlino/smoky cream) / "n"
##   D  : "D" dun (falbo/grullo, riga mulina) / "nd"
##   G  : "G" grigio, dominante, schiarisce con l'età / "g"
##   Z  : "Z" silver (schiarisce solo il pigmento nero) / "n"
##   F  : "F" / "f" crini lavati se sauro f/f
##   TO : "TO" tobiano / "n"
##   LP : "LP" leopard complex / "n";  PATN : "P" pattern-1 (quanto bianco) / "n"
## Per i dettagli e i nomi italiani dei mantelli vedi DESIGN.md.

const LOCI := {
	"E": ["E", "e"], "A": ["A", "a"], "Cr": ["Cr", "n"], "D": ["D", "nd"], "G": ["G", "g"],
	"Z": ["Z", "n"], "F": ["F", "f"], "TO": ["TO", "n"], "LP": ["LP", "n"], "PATN": ["P", "n"],
}

## Probabilità predefinita dell'allele dominante in una popolazione mista (le razze la cambiano in Cavallo.RAZZE).
const FREQ_BASE := {"E": 0.55, "A": 0.5, "Cr": 0.06, "D": 0.05, "G": 0.08, "Z": 0.03, "F": 0.8,
	"TO": 0.04, "LP": 0.02, "PATN": 0.3}

## Età (anni) a cui un grigio è del tutto bianco.
const GRIGIO_ANNI := 8.0

## Colori base dei mantelli: corpo e crini (criniera/coda). "punti_neri" = gambe basse, crini e orecchie neri.
const COLORI := {
	"sauro": {"nome": "Sauro", "corpo": Color(0.62, 0.31, 0.15), "crini": Color(0.55, 0.25, 0.12), "punti_neri": false},
	"sauro_lavato": {"nome": "Sauro crini lavati", "corpo": Color(0.64, 0.33, 0.16), "crini": Color(0.93, 0.85, 0.66), "punti_neri": false},
	"baio": {"nome": "Baio", "corpo": Color(0.45, 0.24, 0.12), "crini": Color(0.08, 0.07, 0.07), "punti_neri": true},
	"morello": {"nome": "Morello", "corpo": Color(0.09, 0.08, 0.08), "crini": Color(0.06, 0.05, 0.05), "punti_neri": true},
	"palomino": {"nome": "Palomino", "corpo": Color(0.87, 0.70, 0.40), "crini": Color(0.97, 0.93, 0.83), "punti_neri": false},
	"isabella": {"nome": "Isabella", "corpo": Color(0.82, 0.65, 0.39), "crini": Color(0.09, 0.08, 0.07), "punti_neri": true},
	"morello_fume": {"nome": "Morello fumé", "corpo": Color(0.20, 0.16, 0.13), "crini": Color(0.10, 0.08, 0.07), "punti_neri": true},
	"cremello": {"nome": "Cremello", "corpo": Color(0.96, 0.91, 0.81), "crini": Color(0.98, 0.95, 0.88), "punti_neri": false},
	"perlino": {"nome": "Perlino", "corpo": Color(0.94, 0.87, 0.75), "crini": Color(0.82, 0.68, 0.53), "punti_neri": false},
	"smoky_cream": {"nome": "Smoky cream", "corpo": Color(0.92, 0.86, 0.77), "crini": Color(0.78, 0.70, 0.62), "punti_neri": false},
	"falbo_rosso": {"nome": "Falbo rosso", "corpo": Color(0.80, 0.56, 0.38), "crini": Color(0.55, 0.26, 0.13), "punti_neri": false},
	"falbo": {"nome": "Falbo", "corpo": Color(0.79, 0.63, 0.41), "crini": Color(0.09, 0.08, 0.07), "punti_neri": true},
	"grullo": {"nome": "Grullo (sorcino)", "corpo": Color(0.51, 0.48, 0.44), "crini": Color(0.08, 0.07, 0.07), "punti_neri": true},
	"dunalino": {"nome": "Falbo palomino", "corpo": Color(0.90, 0.76, 0.52), "crini": Color(0.97, 0.92, 0.80), "punti_neri": false},
	"dunskin": {"nome": "Falbo isabella", "corpo": Color(0.86, 0.73, 0.50), "crini": Color(0.10, 0.09, 0.08), "punti_neri": true},
	"grullo_fume": {"nome": "Grullo fumé", "corpo": Color(0.45, 0.41, 0.37), "crini": Color(0.10, 0.09, 0.08), "punti_neri": true},
	"morello_argento": {"nome": "Morello argentato", "corpo": Color(0.38, 0.25, 0.18), "crini": Color(0.86, 0.83, 0.76), "punti_neri": false},
	"baio_argento": {"nome": "Baio argentato", "corpo": Color(0.47, 0.27, 0.15), "crini": Color(0.85, 0.80, 0.70), "punti_neri": false},
}

## Motivi (si sommano al colore): id → nome.
const MOTIVI := {
	"tobiano": "Pezzato tobiano",
	"leopardato": "Leopardato",
	"coperta": "Coperta maculata",
	"fewspot": "Fewspot",
	"grigio": "Grigio",
}


static func coppia(rng: RandomNumberGenerator, locus: String, p_dominante: float) -> Array:
	## Coppia casuale con probabilità p_dominante per ogni allele di essere il primo (dominante).
	var al: Array = LOCI[locus]
	return [al[0] if rng.randf() < p_dominante else al[1], al[0] if rng.randf() < p_dominante else al[1]]


static func geni_casuali(rng: RandomNumberGenerator, frequenze: Dictionary = {}) -> Dictionary:
	## frequenze: locus → probabilità dell'allele dominante (mancanti = valori predefiniti di una popolazione mista).
	## Un valore Array forza la coppia (es. {"E": ["E", "E"]}).
	var g := {}
	for locus in LOCI:
		var f = frequenze.get(locus, FREQ_BASE[locus])
		g[locus] = (f as Array).duplicate() if f is Array else coppia(rng, locus, float(f))
	return g


static func figlio(padre: Dictionary, madre: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	## Mendel: un allele a caso da ogni genitore per ogni locus.
	var g := {}
	for locus in LOCI:
		var p: Array = padre.get(locus, [LOCI[locus][1], LOCI[locus][1]])
		var m: Array = madre.get(locus, [LOCI[locus][1], LOCI[locus][1]])
		g[locus] = [p[rng.randi() % 2], m[rng.randi() % 2]]
	return g


static func dosi(geni: Dictionary, locus: String) -> int:
	## Quante copie dell'allele dominante/attivo ha il locus (0, 1, 2).
	var dom: String = LOCI[locus][0]
	var n := 0
	for a in geni.get(locus, []):
		if a == dom:
			n += 1
	return n


static func colore_id(geni: Dictionary) -> String:
	## Colore di base (senza motivi), uno degli id di COLORI.
	var sauro := dosi(geni, "E") == 0
	var morello := not sauro and dosi(geni, "A") == 0
	var cr := dosi(geni, "Cr")
	var dun := dosi(geni, "D") > 0
	var silver := dosi(geni, "Z") > 0
	if cr == 2:
		return "cremello" if sauro else ("smoky_cream" if morello else "perlino")
	if sauro:
		if dun:
			return "dunalino" if cr == 1 else "falbo_rosso"
		if cr == 1:
			return "palomino"
		return "sauro_lavato" if dosi(geni, "F") == 0 else "sauro"
	if morello:
		if dun:
			return "grullo_fume" if cr == 1 else "grullo"
		if cr == 1:
			return "morello_fume"
		return "morello_argento" if silver else "morello"
	if dun:
		return "dunskin" if cr == 1 else "falbo"
	if cr == 1:
		return "isabella"
	return "baio_argento" if silver else "baio"


static func motivi(geni: Dictionary) -> Array:
	## Motivi presenti (id di MOTIVI), in ordine fisso.
	var m := []
	if dosi(geni, "G") > 0:
		m.append("grigio")
	if dosi(geni, "TO") > 0:
		m.append("tobiano")
	var lp := dosi(geni, "LP")
	if lp > 0:
		if dosi(geni, "PATN") > 0:
			m.append("fewspot" if lp == 2 else "leopardato")
		else:
			m.append("coperta")
	return m


static func mantello(geni: Dictionary, eta_anni: float = 5.0) -> Dictionary:
	## Tutto quello che serve per disegnare e nominare il mantello.
	## {colore_id, motivi, nome, corpo, crini, punti_neri, grigio (0..1), dun (riga mulina), tobiano, leopard ("", "leopardato", "coperta", "fewspot")}
	var cid := colore_id(geni)
	var info: Dictionary = COLORI[cid]
	var mot := motivi(geni)
	var grigio := 0.0
	if "grigio" in mot:
		grigio = clampf(eta_anni / GRIGIO_ANNI, 0.15, 1.0)
	var corpo: Color = info.corpo
	var crini: Color = info.crini
	if grigio > 0.0:
		var bianco := Color(0.93, 0.93, 0.92)
		corpo = corpo.lerp(bianco, grigio)
		crini = crini.lerp(bianco, grigio * 0.85)
	var leo := ""
	for x in ["leopardato", "coperta", "fewspot"]:
		if x in mot:
			leo = x
	var nome: String = info.nome
	if "grigio" in mot:
		nome = "Grigio" if grigio >= 0.85 else ("Grigio pomellato (nato %s)" % nome.to_lower())
	if "tobiano" in mot:
		nome += " tobiano"
	if leo != "":
		nome += " " + MOTIVI[leo].to_lower()
	return {
		"colore_id": cid, "motivi": mot, "nome": nome, "corpo": corpo, "crini": crini,
		"punti_neri": bool(info.punti_neri) and grigio < 0.85, "grigio": grigio,
		"dun": dosi(geni, "D") > 0, "tobiano": "tobiano" in mot, "leopard": leo,
	}


static func in_testo(geni: Dictionary) -> String:
	## Genotipo leggibile, es. "E/e a/a Cr/n ...".
	var parti := []
	for locus in LOCI:
		var c: Array = geni.get(locus, [])
		if c.size() == 2:
			parti.append("%s/%s" % [c[0], c[1]])
	return " ".join(parti)
