class_name SaltoRivali
extends RefCounted
## Rivali simulati, classifica e barrage (logica pura col seme). Testata in tests/test_salto_rivali.gd.
##
## Partecipante: {nome, giocatore: bool, capacita, livello_vel, giro: {penalita, tempo, eliminato, rifiuti},
## barrage: {} (vuoto se non l'ha corso), posizione}. Nomi dei binomi inventati.

const CAVALIERI := ["Giulia Sartori", "Marco Ferrante", "Elena Valli", "Tommaso Greco", "Chiara Benassi",
	"Luca Moretti", "Sofia Landi", "Pietro Ravelli", "Anna Corsini", "Davide Ruggeri", "Irene Bassi",
	"Matteo Fontana", "Beatrice Gallo", "Federico Neri", "Alice Rinaldi", "Nicolò Serra", "Camilla Orsini",
	"Edoardo Villa", "Martina Pace", "Riccardo Testa"]
const CAVALLI := ["Quarzo del Poggio", "Calypso VH", "Lord Ardente", "Ninfea", "Royal Ventura", "Ciclone d'Isola",
	"Diva Nera", "Kaspar", "Odino", "Valzer Blu", "Mistral de la Roche", "Zinnia", "Tiziano", "Cassandra",
	"Bruma", "Arpège", "Corallo Z", "Fiordaliso", "Vento di Maestrale", "Gitana"]

const N_MIN := 7
const N_MAX := 11
const DISPERSIONE := 0.08
## Errore medio di un binomio rispetto allo stacco perfetto (si aggiunge alla probabilità di base).
const ERRORE_TIPICO := 0.055
const PROB_RIFIUTO := 0.012
const PERDITA_PER_SALTO := 0.35
## Nel barrage si rischia di più: più veloci e più errori.
const BARRAGE_VELOCITA := 1.05
const BARRAGE_ERRORI := 1.3
const SECONDI_RIFIUTO := 6.0


static func genera(cat: Dictionary, rng: RandomNumberGenerator) -> Array:
	var n := rng.randi_range(N_MIN, N_MAX)
	var cav := range(CAVALIERI.size())
	var hor := range(CAVALLI.size())
	SaltoPercorso.mescola(cav, rng)
	SaltoPercorso.mescola(hor, rng)
	var livello := float(cat.get("rivali", 0.5))
	var out := []
	for i in n:
		out.append({
			"nome": "%s su %s" % [CAVALIERI[cav[i]], CAVALLI[hor[i]]],
			"giocatore": false,
			"capacita": clampf(livello + rng.randfn(0.0, DISPERSIONE), 0.2, 1.1),
			"livello_vel": clampf(livello + rng.randfn(0.0, DISPERSIONE * 1.2), 0.1, 1.1),
			"giro": {}, "barrage": {},
		})
	return out


static func simula_giro(r: Dictionary, perc: Dictionary, rng: RandomNumberGenerator, e_barrage: bool = false) -> Dictionary:
	## Simula un giro di un rivale sul percorso dato: errori ostacolo per ostacolo, rifiuti, tempo.
	var cap := float(r.capacita)
	var pen := 0
	var rifiuti := 0
	var perdite := 0.0
	var k_err := BARRAGE_ERRORI if e_barrage else 1.0
	for el in perc.elementi:
		var p := (SaltoRegole.prob_base(el, cap) + ERRORE_TIPICO) * k_err
		var x := rng.randf()
		if x < PROB_RIFIUTO * k_err:
			rifiuti += 1
			pen += SaltoRegole.PEN_RIFIUTO
			perdite += SECONDI_RIFIUTO
			if rifiuti >= SaltoRegole.RIFIUTI_ELIMINAZIONE:
				break
		elif x < PROB_RIFIUTO * k_err + p:
			pen += SaltoRegole.PEN_ACQUA if el.tipo == "riviera" else SaltoRegole.PEN_ABBATTUTO
			perdite += PERDITA_PER_SALTO
		else:
			perdite += rng.randf() * PERDITA_PER_SALTO
	var v := SaltoRegole.velocita_da_livello(float(r.livello_vel)) * (BARRAGE_VELOCITA if e_barrage else 1.0)
	var tempo := float(perc.lunghezza) / v + perdite
	return SaltoRegole.risultato_giro(pen, rifiuti, tempo, float(perc.tempo_max))


static func simula_tutti(rivali: Array, perc: Dictionary, rng: RandomNumberGenerator, e_barrage: bool = false) -> void:
	## Simula il giro (o il barrage) di ogni rivale e lo scrive nel partecipante.
	for r in rivali:
		if r.giocatore:
			continue
		r[("barrage" if e_barrage else "giro")] = simula_giro(r, perc, rng, e_barrage)


static func netto(giro: Dictionary) -> bool:
	return not giro.is_empty() and not bool(giro.get("eliminato", false)) and int(giro.get("penalita", 1)) == 0


static func netti(partecipanti: Array) -> Array:
	var out := []
	for p in partecipanti:
		if netto(p.giro):
			out.append(p)
	return out


static func serve_barrage(partecipanti: Array) -> bool:
	## Barrage se almeno due binomi hanno chiuso il percorso base senza penalità.
	return netti(partecipanti).size() >= 2


static func classifica(partecipanti: Array) -> Array:
	## Nuovo array ordinato (con "posizione"): prima chi ha corso il barrage (penalità, poi tempo del barrage),
	## poi gli altri per penalità e tempo del percorso base; gli eliminati in fondo.
	var ordinati := partecipanti.duplicate()
	ordinati.sort_custom(_prima)
	var pos := 1
	for p in ordinati:
		p.posizione = 0 if bool(p.giro.get("eliminato", false)) else pos
		pos += 1
	return ordinati


static func _chiave(p: Dictionary) -> Array:
	var g: Dictionary = p.giro
	var b: Dictionary = p.get("barrage", {})
	var elim := 1 if g.is_empty() or bool(g.get("eliminato", false)) else 0
	var in_barrage := 0 if not b.is_empty() else 1
	var b_elim := 1 if bool(b.get("eliminato", false)) else 0
	return [elim, in_barrage, b_elim, int(b.get("penalita", 0)), float(b.get("tempo", 0.0)),
		int(g.get("penalita", 0)), float(g.get("tempo", 0.0))]


static func _prima(a: Dictionary, b: Dictionary) -> bool:
	var ka := _chiave(a)
	var kb := _chiave(b)
	for i in ka.size():
		if ka[i] != kb[i]:
			return ka[i] < kb[i]
	return String(a.nome) < String(b.nome)


static func posizione_giocatore(classificati: Array) -> int:
	for p in classificati:
		if p.giocatore:
			return int(p.posizione)
	return 0
