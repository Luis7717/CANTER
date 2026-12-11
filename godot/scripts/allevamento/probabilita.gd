class_name Probabilita
extends RefCounted
## Probabilità esatte dei mantelli del puledro da due genotipi.
##
## Ogni genitore dà un gamete: per ogni locus uno dei suoi due alleli (1/2 ciascuno), loci indipendenti.
## Si enumerano tutti i gameti ("aplotipi") di padre e madre e si classifica ogni combinazione con le funzioni del
## nucleo (Genetica.colore_id, Genetica.motivi): così i nomi sono sempre quelli che il gioco mostrerà alla nascita.
## Loci del colore e loci dei motivi sono indipendenti: si calcolano a parte e poi si moltiplicano.
## Il grigio non cambia il colore di nascita: è dato a parte ("diventerà grigio").
##
## Risultato: {esiti: [{colore_id, motivi, nome, p}] (p decrescente), grigio: float, stima: bool}

const LOCI_COLORE := ["E", "A", "Cr", "D", "Z", "F"]
const LOCI_MOTIVI := ["G", "TO", "LP", "PATN"]
const SEP := "|"
## Frequenze dell'allele dominante nella popolazione mista: copia dei valori di Genetica.geni_casuali
## (lì sono una variabile locale). Tenerle allineate.
const FREQ_BASE := {"E": 0.55, "A": 0.5, "Cr": 0.06, "D": 0.05, "G": 0.08, "Z": 0.03, "F": 0.8,
	"TO": 0.04, "LP": 0.02, "PATN": 0.3}
## Un grigio più chiaro di così non lascia vedere il colore di nascita.
const GRIGIO_COPRE := 0.85


# ---------------------------------------------------------------- gameti

static func coppia_di(geni: Dictionary, locus: String) -> Array:
	## Coppia del locus; se manca vale "due recessivi" (come Genetica.figlio).
	var rec: String = Genetica.LOCI[locus][1]
	var c: Array = geni.get(locus, [rec, rec])
	return [String(c[0]), String(c[1])] if c.size() == 2 else [rec, rec]


static func gameti_locus(coppia: Array) -> Dictionary:
	## allele → probabilità di finire nel gamete.
	var d := {}
	for a in coppia:
		d[a] = float(d.get(a, 0.0)) + 0.5
	return d


static func aplotipi(geni: Dictionary, loci: Array) -> Dictionary:
	## Tutti i gameti possibili sui loci dati: "a1|a2|..." → probabilità (somma 1).
	var dist := {"": 1.0}
	for locus in loci:
		var g := gameti_locus(coppia_di(geni, locus))
		var nuovo := {}
		for k in dist:
			for a in g:
				var nk: String = a if k == "" else k + SEP + a
				nuovo[nk] = float(nuovo.get(nk, 0.0)) + float(dist[k]) * float(g[a])
		dist = nuovo
	return dist


static func genotipi_a_priori(razza: String, loci: Array) -> Array:
	## Genotipi possibili sui loci con la loro probabilità in una razza (Hardy-Weinberg): [[geni, p], ...].
	var freq: Dictionary = Cavallo.RAZZE.get(razza, {}).get("geni", {})
	var lista := [[{}, 1.0]]
	for locus in loci:
		var al: Array = Genetica.LOCI[locus]
		var f = freq.get(locus, FREQ_BASE[locus])
		var opzioni := []
		if f is Array:
			opzioni.append([[String(f[0]), String(f[1])], 1.0])
		else:
			var p := float(f)
			var q := 1.0 - p
			opzioni.append([[al[0], al[0]], p * p])
			opzioni.append([[al[0], al[1]], 2.0 * p * q])
			opzioni.append([[al[1], al[1]], q * q])
		var nuova := []
		for voce in lista:
			for o in opzioni:
				if float(o[1]) <= 0.0:
					continue
				var g: Dictionary = (voce[0] as Dictionary).duplicate()
				g[locus] = o[0]
				nuova.append([g, float(voce[1]) * float(o[1])])
		lista = nuova
	return lista


static func aplotipi_da_fenotipo(razza: String, loci: Array, compatibile: Callable) -> Dictionary:
	## Gameti attesi di un cavallo non testato: media dei gameti dei genotipi compatibili con ciò che si vede,
	## pesati per quanto sono comuni nella razza. Se nessuno è compatibile si usa la popolazione mista.
	var acc := {}
	var totale := 0.0
	for voce in genotipi_a_priori(razza, loci):
		if not compatibile.call(voce[0]):
			continue
		totale += float(voce[1])
		var h := aplotipi(voce[0], loci)
		for k in h:
			acc[k] = float(acc.get(k, 0.0)) + float(h[k]) * float(voce[1])
	if totale <= 0.0:
		return aplotipi_da_fenotipo("", loci, compatibile) if razza != "" else aplotipi({}, loci)
	for k in acc:
		acc[k] = float(acc[k]) / totale
	return acc


# ---------------------------------------------------------------- incroci

static func _incrocia(hp: Dictionary, hm: Dictionary, loci: Array, classifica: Callable) -> Dictionary:
	## Combina i gameti di padre e madre; classifica(geni) → chiave. Torna chiave → probabilità.
	var out := {}
	for kp in hp:
		var ap: PackedStringArray = String(kp).split(SEP)
		for km in hm:
			var am: PackedStringArray = String(km).split(SEP)
			var g := {}
			for i in loci.size():
				g[loci[i]] = [ap[i], am[i]]
			var chiave: String = classifica.call(g)
			out[chiave] = float(out.get(chiave, 0.0)) + float(hp[kp]) * float(hm[km])
	return out


static func _senza_grigio(geni: Dictionary) -> String:
	var m: Array = Genetica.motivi(geni).filter(func(x): return x != "grigio")
	return ",".join(m)


static func _combina(hp_col: Dictionary, hm_col: Dictionary, hp_mot: Dictionary, hm_mot: Dictionary) -> Dictionary:
	var colori := _incrocia(hp_col, hm_col, LOCI_COLORE, func(g): return Genetica.colore_id(g))
	var motivi := _incrocia(hp_mot, hm_mot, LOCI_MOTIVI, _senza_grigio)
	var grigi := _incrocia(hp_mot, hm_mot, LOCI_MOTIVI,
		func(g): return "si" if Genetica.dosi(g, "G") > 0 else "no")
	var esiti := []
	for cid in colori:
		for mk in motivi:
			var p := float(colori[cid]) * float(motivi[mk])
			if p <= 0.0:
				continue
			var mot: Array = [] if mk == "" else Array(String(mk).split(","))
			esiti.append({"colore_id": cid, "motivi": mot, "nome": nome_esito(cid, mot), "p": p})
	esiti.sort_custom(func(a, b): return a.p > b.p if not is_equal_approx(a.p, b.p) else a.nome < b.nome)
	return {"esiti": esiti, "grigio": float(grigi.get("si", 0.0)), "stima": false}


static func puledro(geni_padre: Dictionary, geni_madre: Dictionary) -> Dictionary:
	## Probabilità esatte da due genotipi noti.
	return _combina(aplotipi(geni_padre, LOCI_COLORE), aplotipi(geni_madre, LOCI_COLORE),
		aplotipi(geni_padre, LOCI_MOTIVI), aplotipi(geni_madre, LOCI_MOTIVI))


static func puledro_stima(razza_padre: String, mantello_padre: Dictionary, geni_madre: Dictionary) -> Dictionary:
	## Padre non testato: si usa solo ciò che si vede (mantello) e la razza. Se il grigio copre il colore di
	## nascita, il colore del padre è del tutto ignoto.
	var colore: String = mantello_padre.get("colore_id", "")
	if float(mantello_padre.get("grigio", 0.0)) >= GRIGIO_COPRE:
		colore = ""
	var visti: Array = mantello_padre.get("motivi", [])
	var hp_col := aplotipi_da_fenotipo(razza_padre, LOCI_COLORE,
		func(g): return colore == "" or Genetica.colore_id(g) == colore)
	var hp_mot := aplotipi_da_fenotipo(razza_padre, LOCI_MOTIVI,
		func(g): return Genetica.motivi(g) == visti)
	var r := _combina(hp_col, aplotipi(geni_madre, LOCI_COLORE), hp_mot, aplotipi(geni_madre, LOCI_MOTIVI))
	r.stima = true
	return r


# ---------------------------------------------------------------- testi

static func nome_esito(colore_id: String, motivi: Array) -> String:
	## Stesso nome che Genetica.mantello dà a un puledro non grigio.
	var nome: String = Genetica.COLORI[colore_id].nome
	if "tobiano" in motivi:
		nome += " tobiano"
	for leo in ["leopardato", "coperta", "fewspot"]:
		if leo in motivi:
			nome += " " + String(Genetica.MOTIVI[leo]).to_lower()
	return nome


static func percento(p: float) -> String:
	## "25%", "12,5%", "<0,1%" (virgola italiana).
	var x := p * 100.0
	if x > 0.0 and x < 0.1:
		return "<0,1%"
	if absf(x - roundf(x)) < 0.05:
		return "%d%%" % int(roundf(x))
	return ("%.1f%%" % x).replace(".", ",")


static func genotipo_testo(geni: Dictionary) -> String:
	## Genotipo leggibile con l'allele dominante davanti, es. "E/e a/a Cr/n TO/n". E e A sempre; F solo se porta f;
	## gli altri loci solo se c'è almeno un allele attivo (assenti = n/n).
	var parti := []
	for locus in Genetica.LOCI:
		var dom: String = Genetica.LOCI[locus][0]
		var c := coppia_di(geni, locus)
		var d := Genetica.dosi({locus: c}, locus)
		var mostra: bool = locus in ["E", "A"] or (d < 2 if locus == "F" else d > 0)
		if not mostra:
			continue
		if c[0] != dom and c[1] == dom:
			c = [c[1], c[0]]
		if locus == "PATN":
			c = c.map(func(x): return "PATN1" if x == "P" else x)
		parti.append("%s/%s" % c)
	return " ".join(parti)
