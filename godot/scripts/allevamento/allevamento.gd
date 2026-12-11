class_name Allevamento
extends RefCounted
## Logica dell'allevamento: chi può coprire, catalogo del giorno, test genetico, monta, gravidanza e nascita.
## Stato del modulo in Gioco.s.allevamento = {giorno, testati: [indici del catalogo testati quel giorno]}.

const GIORNI_GRAVIDANZA := 4
const ENERGIA_MIN := 20


# ---------------------------------------------------------------- chi può coprire

static func motivo_fattrice_no(c: Dictionary, oggi: int) -> String:
	## "" se la fattrice può essere coperta oggi, altrimenti il perché.
	if String(c.get("sesso", "")) != "F":
		return "non è una fattrice"
	if Cavallo.eta_anni(c, oggi) < Cavallo.ETA_RIPRODUZIONE:
		return "troppo giovane (servono %d anni)" % int(Cavallo.ETA_RIPRODUZIONE)
	if typeof(c.get("gravida")) == TYPE_DICTIONARY:
		return "è già gravida"
	if int(c.get("bisogni", {}).get("energia", 0)) < ENERGIA_MIN:
		return "troppo stanca (energia sotto %d)" % ENERGIA_MIN
	return ""


static func fattrici(cavalli: Array) -> Array:
	return cavalli.filter(func(c): return String(c.get("sesso", "")) == "F")


static func stalloni_tuoi(cavalli: Array, oggi: int) -> Array:
	return cavalli.filter(func(c): return String(c.get("sesso", "")) == "S" \
		and Cavallo.eta_anni(c, oggi) >= Cavallo.ETA_RIPRODUZIONE)


static func gravide(cavalli: Array) -> Array:
	return cavalli.filter(func(c): return typeof(c.get("gravida")) == TYPE_DICTIONARY)


static func giorni_al_parto(c: Dictionary, oggi: int) -> int:
	return maxi(0, int(float(c.gravida.get("termine", oggi))) - oggi)


# ---------------------------------------------------------------- stato del giorno

static func stato(gioco) -> Dictionary:
	var oggi: int = gioco.oggi()
	var st: Dictionary = gioco.s.get_or_add("allevamento", {"giorno": oggi, "testati": []})
	if int(st.get("giorno", -1)) != oggi:
		st.giorno = oggi
		st.testati = []
	return st


static func catalogo(gioco) -> Array:
	return CatalogoStalloni.del_giorno(gioco.rng("stalloni"), gioco.oggi())


static func testato(gioco, indice: int) -> bool:
	for x in stato(gioco).testati:
		if int(x) == indice:
			return true
	return false


static func fai_test(gioco, indice: int) -> bool:
	## Paga il test genetico dello stallone a noleggio `indice`: il genotipo resta noto per tutta la giornata.
	if testato(gioco, indice):
		return true
	if not gioco.spendi(CatalogoStalloni.TEST_GENETICO):
		return false
	stato(gioco).testati.append(indice)
	gioco.salva()
	return true


static func costo_monta(stallone: Dictionary) -> int:
	return int(stallone.get("prezzo_monta", 0)) if stallone.get("noleggio", false) else 0


static func dati_gravidanza(stallone: Dictionary, oggi: int) -> Dictionary:
	return {
		"padre_geni": (stallone.geni as Dictionary).duplicate(true),
		"padre_nome": String(stallone.nome), "padre_razza": String(stallone.razza),
		"padre_stats": (stallone.stats as Dictionary).duplicate(),
		"padre_potenziale": int(stallone.get("potenziale", 70)),
		"padre_id": 0 if stallone.get("noleggio", false) else int(stallone.get("id", 0)),
		"termine": oggi + GIORNI_GRAVIDANZA,
	}


static func monta(gioco, fattrice: Dictionary, stallone: Dictionary) -> String:
	## Esegue la monta. Torna "" se è andata, altrimenti il motivo.
	var no := motivo_fattrice_no(fattrice, gioco.oggi())
	if no != "":
		return "%s: %s." % [fattrice.nome, no]
	if not gioco.spendi(costo_monta(stallone)):
		return "Non hai abbastanza monete."
	fattrice.gravida = dati_gravidanza(stallone, gioco.oggi())
	gioco.salva()
	gioco.cambiato.emit()
	return ""


# ---------------------------------------------------------------- nascite

static func passa_giorno(gioco: Node) -> Array:
	## Chiamata da Gioco.fine_giornata() dopo aver avanzato il giorno. Torna i messaggi delle nascite.
	var g = gioco
	var oggi: int = g.oggi()
	var msg := []
	for madre in (g.cavalli() as Array).duplicate():
		if typeof(madre.get("gravida")) != TYPE_DICTIONARY:
			continue
		if int(float(madre.gravida.get("termine", 0))) > oggi:
			continue
		var nomi := (g.cavalli() as Array).map(func(c): return String(c.nome))
		var p := Nascita.puledro(madre, g.rng("nascita%d" % int(madre.id)), oggi, nomi)
		var nuove := Nascita.voci_nuove(g.s.scoperte, p, oggi)
		madre.gravida = null
		g.aggiungi_cavallo(p)
		if not nuove.is_empty():
			g.guadagna(Nascita.PREMIO_VOCE * nuove.size())
		msg.append(Nascita.messaggio(String(madre.nome), p, nuove, oggi))
	return msg
