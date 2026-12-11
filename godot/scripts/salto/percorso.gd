class_name SaltoPercorso
extends RefCounted
## Generazione del percorso col seme (logica pura, ripetibile). Testata in tests/test_salto_percorso.gd.
##
## Un percorso: {elementi: [...], arrivo: m, lunghezza: m, tempo_max: s, numeri: n, barrage: bool}.
## Un elemento (un salto): {num, lettera ("" o A/B/C), tipo: verticale|oxer|triplice|riviera, altezza (cm, piano più
## alto), altezza_fronte (cm), larghezza (cm: larghezza dell'oxer/triplice o dello specchio d'acqua), x (m: primo piano),
## ideale (m: distanza del punto di battuta ideale davanti al primo piano), atterraggio (m dopo l'ultimo piano),
## colore (indice della livrea), falcate (nelle combinazioni: falcate dall'elemento precedente)}.
## La partenza è a x = 0, l'arrivo dopo l'ultimo ostacolo.

const PRIMO_OSTACOLO_M := 14.0
const DOPO_ULTIMO_M := 14.0
## Tra un numero e l'altro (in rettilineo: il tempo accordato tiene conto delle curve, vedi SaltoRegole).
const DISTANZA_MIN := 16.0
const DISTANZA_MAX := 22.0
const BARRAGE_DISTANZA_MIN := 13.0
const BARRAGE_DISTANZA_MAX := 18.0
## Distanze interne delle combinazioni (dal dietro di un elemento al davanti del successivo).
const UNA_FALCATA := [7.3, 8.0]
const DUE_FALCATE := [10.3, 11.0]
const N_COLORI := 5
const SALTI_BARRAGE := [6, 7]


static func genera(cat: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var tipi := _sequenza(cat, rng)
	var elementi := []
	var x := PRIMO_OSTACOLO_M
	for i in tipi.size():
		var gruppo := _gruppo(String(tipi[i]), i + 1, cat, rng, i == 0)
		x = _posa(gruppo, x, rng)
		elementi.append_array(gruppo)
		if i < tipi.size() - 1:
			x += rng.randf_range(DISTANZA_MIN, DISTANZA_MAX)
	return _chiudi(elementi, tipi.size(), cat, false)


static func barrage(perc: Dictionary, cat: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	## Percorso del barrage: alcuni ostacoli del percorso base (stessi numeri), più vicini; conta il tempo.
	var gruppi := gruppi_di(perc.elementi)
	var scelti := []
	for g in gruppi:
		scelti.append(g)
	mescola(scelti, rng)
	var n := mini(rng.randi_range(SALTI_BARRAGE[0], SALTI_BARRAGE[1]), scelti.size())
	scelti = scelti.slice(0, n)
	var elementi := []
	var x := PRIMO_OSTACOLO_M
	for i in scelti.size():
		var copia := []
		for el in scelti[i]:
			copia.append(el.duplicate())
		x = _posa(copia, x, rng, true)
		elementi.append_array(copia)
		if i < scelti.size() - 1:
			x += rng.randf_range(BARRAGE_DISTANZA_MIN, BARRAGE_DISTANZA_MAX)
	return _chiudi(elementi, scelti.size(), cat, true)


static func gruppi_di(elementi: Array) -> Array:
	## Elementi raggruppati per numero (una combinazione = un gruppo).
	var gruppi := []
	for el in elementi:
		if gruppi.is_empty() or int(gruppi[-1][0].num) != int(el.num):
			gruppi.append([el])
		else:
			gruppi[-1].append(el)
	return gruppi


static func primo_del_gruppo(elementi: Array, i: int) -> int:
	## Indice del primo elemento della combinazione a cui appartiene l'elemento i (dopo un rifiuto si riparte da lì).
	var j := i
	while j > 0 and int(elementi[j - 1].num) == int(elementi[i].num):
		j -= 1
	return j


static func etichetta(el: Dictionary) -> String:
	return "%d%s" % [int(el.num), String(el.lettera)]


static func descrizione(el: Dictionary) -> String:
	match String(el.tipo):
		"oxer":
			return "Oxer %d × %d cm" % [int(el.altezza), int(el.larghezza)]
		"triplice":
			return "Triplice %d × %d cm" % [int(el.altezza), int(el.larghezza)]
		"riviera":
			return "Riviera %s m" % ("%.1f" % (float(el.larghezza) / 100.0)).replace(".", ",")
	return "Verticale %d cm" % int(el.altezza)


static func fine_elemento(el: Dictionary) -> float:
	## x (m) dell'ultimo piano dell'elemento.
	return float(el.x) + float(el.larghezza) / 100.0 if el.tipo != "verticale" else float(el.x)


static func lunghezza_salto(el: Dictionary) -> float:
	## Ampiezza della parabola (m) con uno stacco nel punto ideale.
	return float(el.ideale) + (fine_elemento(el) - float(el.x)) + float(el.atterraggio)


# ---------------------------------------------------------------- interni

static func _sequenza(cat: Dictionary, rng: RandomNumberGenerator) -> Array:
	## Tipi dei numeri del percorso: combinazioni, triplice e riviera secondo la categoria, il resto verticali e oxer.
	var n := int(cat.ostacoli)
	var speciali := []
	for comb in cat.get("combinazioni", []):
		speciali.append(comb)
	if bool(cat.get("triplice", false)):
		speciali.append("triplice")
	if int(cat.get("riviera", 0)) > 0:
		speciali.append("riviera")
	var tipi := []
	for i in n:
		tipi.append("oxer" if i % 2 == 1 else "verticale")
	# il primo è un verticale invitante; gli speciali vanno dal terzo numero in poi, mai l'ultimo
	var posti := []
	for i in range(2, n - 1):
		posti.append(i)
	mescola(posti, rng)
	for k in speciali.size():
		tipi[posti[k]] = speciali[k]
	var normali := []
	for i in range(1, n):
		if tipi[i] == "verticale" or tipi[i] == "oxer":
			normali.append(i)
	for i in normali:
		tipi[i] = "oxer" if rng.randf() < 0.5 else "verticale"
	tipi[n - 1] = "oxer" if tipi[n - 1] in ["verticale", "oxer"] and rng.randf() < 0.6 else tipi[n - 1]
	return tipi


static func _gruppo(tipo: String, num: int, cat: Dictionary, rng: RandomNumberGenerator, primo: bool) -> Array:
	var h := int(cat.altezza) - (10 if primo else 0)
	var colore := rng.randi() % N_COLORI
	match tipo:
		"doppia":
			return [_elemento("verticale", h, cat, rng, num, "A", colore),
				_elemento("oxer", h, cat, rng, num, "B", colore)]
		"tripla":
			var primo_tipo := "oxer" if rng.randf() < 0.5 else "verticale"
			return [_elemento(primo_tipo, h, cat, rng, num, "A", colore),
				_elemento("verticale", h, cat, rng, num, "B", colore),
				_elemento("oxer", h, cat, rng, num, "C", colore)]
	return [_elemento(tipo, h, cat, rng, num, "", colore)]


static func _elemento(tipo: String, h: int, cat: Dictionary, rng: RandomNumberGenerator, num: int, lettera: String, colore: int) -> Dictionary:
	var altezza := h
	var larghezza := 0
	var fronte := h
	match tipo:
		"oxer":
			larghezza = h + rng.randi_range(0, 4) * 5
			fronte = h - 5
		"triplice":
			larghezza = int(round(h * 1.3 / 5.0)) * 5 + rng.randi_range(0, 2) * 5
			fronte = int(round(h * 0.55 / 5.0)) * 5
		"riviera":
			larghezza = int(cat.get("riviera", 350))
			altezza = 0
			fronte = 0
	var ideale := _ideale(tipo, altezza)
	return {"num": num, "lettera": lettera, "tipo": tipo, "altezza": altezza, "altezza_fronte": fronte,
		"larghezza": larghezza, "x": 0.0, "ideale": ideale, "atterraggio": _atterraggio(tipo, altezza),
		"colore": colore, "falcate": 0}


static func _ideale(tipo: String, h: int) -> float:
	var base := 1.2 + float(h) / 100.0 * 0.45
	match tipo:
		"oxer":
			return base * 0.95
		"triplice":
			return base * 0.85
		"riviera":
			return 0.7
	return base


static func _atterraggio(tipo: String, h: int) -> float:
	if tipo == "riviera":
		return 0.9
	return (1.2 + float(h) / 100.0 * 0.45) * 1.05


static func _posa(gruppo: Array, x: float, rng: RandomNumberGenerator, _barrage: bool = false) -> float:
	## Assegna le x agli elementi di un gruppo a partire da x. Torna la x dell'ultimo piano.
	var cur := x
	for k in gruppo.size():
		var el: Dictionary = gruppo[k]
		if k > 0:
			var falcate := 1 if rng.randf() < 0.5 else 2
			var d: Array = UNA_FALCATA if falcate == 1 else DUE_FALCATE
			cur += rng.randf_range(float(d[0]), float(d[1]))
			el.falcate = falcate
		el.x = snappedf(cur, 0.1)
		cur = fine_elemento(el)
	return cur


static func _chiudi(elementi: Array, numeri: int, cat: Dictionary, e_barrage: bool) -> Dictionary:
	var arrivo := fine_elemento(elementi[-1]) + DOPO_ULTIMO_M
	return {"elementi": elementi, "arrivo": arrivo, "lunghezza": arrivo, "numeri": numeri,
		"tempo_max": SaltoRegole.tempo_massimo(arrivo, cat), "barrage": e_barrage}


static func mescola(a: Array, rng: RandomNumberGenerator) -> void:
	## Fisher-Yates col generatore dato (Array.shuffle userebbe la casualità globale).
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t = a[i]
		a[i] = a[j]
		a[j] = t
