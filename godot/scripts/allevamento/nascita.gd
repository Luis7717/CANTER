class_name Nascita
extends RefCounted
## Nascita del puledro (logica pura): genotipo, razza, statistiche, segni, nome e messaggio.

const METICCIO := "Meticcio"
## Rumore sulle statistiche e sul potenziale ereditati (deviazione standard).
const RUMORE_STATS := 5.0
const RUMORE_POTENZIALE := 4.0
## Potenziale presunto di uno stallone di cui si conoscono solo le stats: media + questo.
const POTENZIALE_IN_PIU := 14.0
## Probabilità che un segno (stella, balzana...) sia preso dalla madre invece che a caso.
const P_SEGNO_MATERNO := 0.5
const PREMIO_VOCE := 100

## Aggettivo del mantello per puledro (m) e puledra (f).
const AGGETTIVI := {
	"sauro": ["sauro", "saura"], "sauro_lavato": ["sauro crini lavati", "saura crini lavati"],
	"baio": ["baio", "baia"], "morello": ["morello", "morella"], "palomino": ["palomino", "palomino"],
	"isabella": ["isabella", "isabella"], "morello_fume": ["morello fumé", "morella fumé"],
	"cremello": ["cremello", "cremello"], "perlino": ["perlino", "perlino"],
	"smoky_cream": ["smoky cream", "smoky cream"], "falbo_rosso": ["falbo rosso", "falba rossa"],
	"falbo": ["falbo", "falba"], "grullo": ["grullo", "grulla"], "dunalino": ["falbo palomino", "falba palomino"],
	"dunskin": ["falbo isabella", "falba isabella"], "grullo_fume": ["grullo fumé", "grulla fumé"],
	"morello_argento": ["morello argentato", "morella argentata"], "baio_argento": ["baio argentato", "baia argentata"],
}
const AGG_MOTIVI := {
	"tobiano": ["pezzato tobiano", "pezzata tobiano"], "leopardato": ["leopardato", "leopardata"],
	"coperta": ["con coperta maculata", "con coperta maculata"], "fewspot": ["fewspot", "fewspot"],
}
const TIPI := {"mantello": "Nuovo mantello", "motivo": "Nuovo motivo", "razza": "Nuova razza"}


static func razza_puledro(razza_madre: String, razza_padre: String) -> String:
	return razza_madre if razza_madre == razza_padre else METICCIO


static func puledro(madre: Dictionary, rng: RandomNumberGenerator, oggi: int, nomi_usati: Array = []) -> Dictionary:
	## Il puledro della fattrice gravida (madre.gravida deve essere un Dictionary). Non modifica la madre.
	var gr: Dictionary = madre.gravida
	var geni := Genetica.figlio(gr.get("padre_geni", {}), madre.get("geni", {}), rng)
	var sesso := "F" if rng.randf() < 0.5 else "S"
	var stats := _stats(madre.get("stats", {}), gr.get("padre_stats", {}), rng)
	var pot_padre := float(gr.get("padre_potenziale", _media(gr.get("padre_stats", {})) + POTENZIALE_IN_PIU))
	var pot := (float(madre.get("potenziale", 70)) + pot_padre) * 0.5 + rng.randfn(0.0, RUMORE_POTENZIALE)
	var potenziale := clampi(int(roundf(pot)), 40, 100)
	for k in stats:
		stats[k] = mini(int(stats[k]), potenziale)
	return {
		"id": 0, "nome": nome(rng, sesso, nomi_usati),
		"razza": razza_puledro(String(madre.get("razza", "")), String(gr.get("padre_razza", ""))),
		"sesso": sesso, "nascita": oggi, "geni": geni,
		"segni": segni(madre.get("segni", {}), rng),
		"stats": stats, "potenziale": potenziale,
		"bisogni": {"fame": 90, "sete": 90, "pulizia": 80, "energia": 90, "umore": 90},
		"legame": 20, "xp": {"salto": 0, "passeggiate": 0}, "vittorie": 0, "gare": 0,
		"genitori": [int(gr.get("padre_id", 0)), int(madre.get("id", 0))],
		"genitori_nomi": [String(gr.get("padre_nome", "")), String(madre.get("nome", ""))],
		"gravida": null,
	}


static func _media(stats: Dictionary) -> float:
	var s := 0.0
	for k in Cavallo.STATS:
		s += float(stats.get(k, 50))
	return s / Cavallo.STATS.size()


static func _stats(m: Dictionary, p: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var out := {}
	for k in Cavallo.STATS:
		var media := (float(m.get(k, 50)) + float(p.get(k, 50))) * 0.5
		out[k] = clampi(int(roundf(media + rng.randfn(0.0, RUMORE_STATS))), 15, 99)
	return out


static func segni(segni_madre: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	## Ogni segno: metà delle volte come la madre, altrimenti a caso.
	var casuali := Cavallo.segni_casuali(rng)
	var testa: String = String(segni_madre.get("testa", "")) if rng.randf() < P_SEGNO_MATERNO else String(casuali.testa)
	var calze_m: Array = segni_madre.get("calze", [0, 0, 0, 0])
	var calze := []
	for i in 4:
		var da_madre := rng.randf() < P_SEGNO_MATERNO and i < calze_m.size()
		calze.append(int(calze_m[i]) if da_madre else int(casuali.calze[i]))
	return {"testa": testa, "calze": calze}


static func nome(rng: RandomNumberGenerator, sesso: String, nomi_usati: Array) -> String:
	var nomi: Array = Cavallo.NOMI_F if sesso == "F" else Cavallo.NOMI_M
	var liberi := nomi.filter(func(n): return not (n in nomi_usati))
	if not liberi.is_empty():
		return liberi[rng.randi() % liberi.size()]
	var base: String = nomi[rng.randi() % nomi.size()]
	var n := 2
	while ("%s %d" % [base, n]) in nomi_usati:
		n += 1
	return "%s %d" % [base, n]


static func voci_nuove(scoperte: Dictionary, c: Dictionary, oggi: int) -> Array:
	## Voci della collezione che il puledro aggiunge: [{tipo, id, nome}]. Il Meticcio non è una razza da collezione.
	var m := Cavallo.mantello(c, oggi)
	var nuove := []
	if not scoperte.get("mantelli", {}).has(m.colore_id):
		nuove.append({"tipo": "mantello", "id": m.colore_id, "nome": Genetica.COLORI[m.colore_id].nome})
	for mot in m.motivi:
		if not scoperte.get("motivi", {}).has(mot):
			nuove.append({"tipo": "motivo", "id": mot, "nome": Genetica.MOTIVI[mot]})
	if Cavallo.RAZZE.has(c.razza) and not scoperte.get("razze", {}).has(c.razza):
		nuove.append({"tipo": "razza", "id": c.razza, "nome": c.razza})
	return nuove


static func descrizione(c: Dictionary, oggi: int) -> String:
	## "una puledra baia pezzata tobiano (diventerà grigia)"
	var f := String(c.get("sesso", "S")) == "F"
	var i := 1 if f else 0
	var m := Cavallo.mantello(c, oggi)
	var parti := ["una puledra" if f else "un puledro", AGGETTIVI[m.colore_id][i]]
	for mot in m.motivi:
		if AGG_MOTIVI.has(mot):
			parti.append(AGG_MOTIVI[mot][i])
	var testo := " ".join(parti)
	if "grigio" in m.motivi:
		testo += " (diventerà grigia)" if f else " (diventerà grigio)"
	return testo


static func messaggio(nome_madre: String, c: Dictionary, nuove: Array, oggi: int) -> String:
	## "Aurora ha partorito: è nata una puledra palomino, Luna! Nuovo mantello in collezione: Palomino (+100)."
	var nata := "nata" if String(c.get("sesso", "S")) == "F" else "nato"
	var testo := "%s ha partorito: è %s %s, %s!" % [nome_madre, nata, descrizione(c, oggi), c.nome]
	for v in nuove:
		testo += " %s in collezione: %s (+%d)." % [TIPI[v.tipo], v.nome, PREMIO_VOCE]
	return testo
