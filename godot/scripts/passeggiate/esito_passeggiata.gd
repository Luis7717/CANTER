class_name EsitoPasseggiata
extends RefCounted
## Fine della passeggiata: ricompense, effetti sul cavallo, album (panorami e selvatici) nello stato di gioco.

const ENERGIA_BASE := 25.0           ## una passeggiata completa al passo
const ENERGIA_TROTTO := 0.04         ## in più per ogni secondo al trotto
const ENERGIA_GALOPPO := 0.25        ## in più per ogni secondo al galoppo
const UMORE_BASE := 10.0
const UMORE_FIORE := 2
const LEGAME_BASE := 3.0
const LEGAME_SENZA_INCIAMPI := 2
const XP_BASE := 10.0
const XP_FOTO := 5
const XP_SELVATICO := 10
## Penalità all'umore durante la passeggiata.
const UMORE_INCIAMPO := -8
const UMORE_RAMO := -6


static func stato(gioco_s: Dictionary) -> Dictionary:
	## La parte di stato delle passeggiate (creata se manca, con tutti i campi).
	var st: Dictionary = gioco_s.get_or_add("passeggiate", {})
	st.get_or_add("panorami", {})          # id → giorno della foto
	st.get_or_add("selvatici", [])         # [{mantello, nome_mantello, sentiero, giorno, esito}]
	st.get_or_add("uscite", 0)
	st.get_or_add("incontri_oggi", {"giorno": 0, "sentieri": []})
	return st


static func gia_incontrato_oggi(st: Dictionary, sid: String, oggi: int) -> bool:
	var inc: Dictionary = st.get("incontri_oggi", {})
	return int(inc.get("giorno", 0)) == oggi and sid in inc.get("sentieri", [])


static func ricompense(raccolti: Dictionary, sid: String) -> Dictionary:
	## raccolti: {mela, carota, ferro, fiore} → {monete, mele, carote, fiori}
	var per_ferro := int(Sentieri.SENTIERI[sid].monete_ferro)
	return {
		"monete": int(raccolti.get("ferro", 0)) * per_ferro,
		"mele": int(raccolti.get("mela", 0)),
		"carote": int(raccolti.get("carota", 0)),
		"fiori": int(raccolti.get("fiore", 0)),
	}


static func costo_energia(secondi: Dictionary, frazione: float) -> int:
	## secondi: {passo, trotto, galoppo} passati a ogni andatura; frazione 0..1 del sentiero percorsa.
	var c := ENERGIA_BASE * clampf(frazione, 0.0, 1.0)
	c += ENERGIA_TROTTO * float(secondi.get("trotto", 0.0)) + ENERGIA_GALOPPO * float(secondi.get("galoppo", 0.0))
	return int(round(c))


static func effetti(c: Dictionary, dati: Dictionary) -> Dictionary:
	## Calcola (senza toccare il cavallo) gli effetti. dati: sentiero, frazione, secondi, fiori, umore_delta,
	## inciampi, foto (quante), selvatico (bool), carezze (spaventi calmati in tempo: +legame, vedi Spaventi).
	var sid := String(dati.get("sentiero", "bosco"))
	var fr := clampf(float(dati.get("frazione", 1.0)), 0.0, 1.0)
	var secondi: Dictionary = dati.get("secondi", {})
	var completa := fr >= 0.999
	# proporzionale al tratto percorso: uscire subito non dà legame (prima +3 gratis a ogni uscita)
	var legame := int(round((LEGAME_BASE + 2.0) * fr)) + (LEGAME_SENZA_INCIAMPI if completa and int(dati.get("inciampi", 0)) == 0 else 0)
	legame += Spaventi.legame(int(dati.get("carezze", 0)))
	var punti := (0.5 + float(Sentieri.SENTIERI[sid].allenamento)) * Cavallo.forma(c) * fr
	punti += float(secondi.get("galoppo", 0.0)) / 60.0
	return {
		"energia": -costo_energia(secondi, fr),
		"umore": int(round(UMORE_BASE * fr)) + UMORE_FIORE * int(dati.get("fiori", 0)) + int(dati.get("umore_delta", 0)),
		"legame": legame,
		"resistenza_punti": punti,
		"xp": int(round(XP_BASE * fr)) + XP_FOTO * int(dati.get("foto", 0)) + (XP_SELVATICO if bool(dati.get("selvatico", false)) else 0),
	}


static func applica(c: Dictionary, e: Dictionary) -> Dictionary:
	## Applica gli effetti al cavallo (è un nodo dello stato di gioco). Torna gli effetti reali (aumenti interi).
	var b: Dictionary = c.bisogni
	var prima_e := int(b.get("energia", 0))
	var prima_u := int(b.get("umore", 0))
	var prima_l := int(c.get("legame", 0))
	b.energia = clampi(prima_e + int(e.energia), 0, 100)
	b.umore = clampi(prima_u + int(e.umore), 0, 100)
	c.legame = clampi(prima_l + int(e.legame), 0, 100)
	var res := Cavallo.allena(c, "resistenza", float(e.resistenza_punti))
	var xp: Dictionary = c.get_or_add("xp", {"salto": 0, "passeggiate": 0})
	xp.passeggiate = int(xp.get("passeggiate", 0)) + int(e.xp)
	return {"energia": int(b.energia) - prima_e, "umore": int(b.umore) - prima_u,
		"legame": int(c.legame) - prima_l, "resistenza": res, "xp": int(e.xp)}


static func registra_foto(st: Dictionary, id: String, giorno: int) -> bool:
	## true se la foto è nuova nell'album.
	var p: Dictionary = st.panorami
	if p.has(id):
		return false
	p[id] = giorno
	return true


static func registra_selvatico(st: Dictionary, mantello: String, sid: String, giorno: int, esito: String) -> void:
	st.selvatici.append({"mantello": mantello, "nome_mantello": Selvatici.nome_mantello(mantello),
		"sentiero": sid, "giorno": giorno, "esito": esito})
	var inc: Dictionary = st.incontri_oggi
	if int(inc.get("giorno", 0)) != giorno:
		inc.giorno = giorno
		inc.sentieri = []
	if not sid in inc.sentieri:
		inc.sentieri.append(sid)


static func aggiorna_esito_selvatico(st: Dictionary, esito: String) -> void:
	## Cambia l'esito dell'ultimo incontro (es. "in scuderia" quando lo porti a casa).
	if not st.selvatici.is_empty():
		st.selvatici[st.selvatici.size() - 1].esito = esito


static func tutti_i_panorami() -> Array:
	## [{id, nome, sentiero}] nell'ordine dei sentieri.
	var r := []
	for sid in Sentieri.ORDINE:
		for p in Sentieri.SENTIERI[sid].panorami:
			r.append({"id": p.id, "nome": p.nome, "sentiero": sid})
	return r
