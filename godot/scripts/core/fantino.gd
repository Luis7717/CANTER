class_name Fantino
extends RefCounted
## Il fantino del giocatore: aspetto e colori della scuderia. Sta in Gioco.s.fantino (JSON: solo stringhe e interi).
## Gli interi sono indici nelle tavolozze qui sotto; colore(f, campo) dà il Color da disegnare.

const CORPI := ["donna", "uomo"]
const VISI := ["ovale", "tondo", "affilato"]
const CAPELLI := ["corti", "coda", "treccia", "chignon", "ricci", "rasati"]
const NOMI_CAPELLI := {"corti": "Corti", "coda": "Coda", "treccia": "Treccia", "chignon": "Chignon", "ricci": "Ricci",
	"rasati": "Rasati"}

const PELLE := [Color(0.98, 0.86, 0.76), Color(0.93, 0.76, 0.62), Color(0.82, 0.62, 0.47), Color(0.66, 0.46, 0.32),
	Color(0.48, 0.32, 0.22), Color(0.33, 0.22, 0.16)]
const COLORI_CAPELLI := [Color(0.08, 0.06, 0.05), Color(0.26, 0.16, 0.09), Color(0.47, 0.30, 0.16), Color(0.72, 0.52, 0.28),
	Color(0.90, 0.78, 0.52), Color(0.62, 0.22, 0.10), Color(0.72, 0.72, 0.70), Color(0.94, 0.93, 0.90)]
## Colori di giacca, casco, pantaloni, guanti e sottosella: i "colori della scuderia".
const TESSUTI := [
	{"nome": "Blu notte", "colore": Color(0.11, 0.15, 0.27)}, {"nome": "Verde bosco", "colore": Color(0.16, 0.30, 0.22)},
	{"nome": "Bordeaux", "colore": Color(0.42, 0.10, 0.14)}, {"nome": "Nero", "colore": Color(0.08, 0.08, 0.09)},
	{"nome": "Bianco", "colore": Color(0.95, 0.95, 0.93)}, {"nome": "Crema", "colore": Color(0.92, 0.87, 0.74)},
	{"nome": "Grigio", "colore": Color(0.46, 0.47, 0.50)}, {"nome": "Azzurro", "colore": Color(0.45, 0.63, 0.82)},
	{"nome": "Oro", "colore": Color(0.80, 0.63, 0.25)}, {"nome": "Rosa antico", "colore": Color(0.80, 0.56, 0.58)},
	{"nome": "Cuoio", "colore": Color(0.48, 0.30, 0.17)}, {"nome": "Rosso", "colore": Color(0.72, 0.14, 0.12)},
]
const STIVALI := [{"nome": "Neri", "colore": Color(0.07, 0.06, 0.06)}, {"nome": "Marroni", "colore": Color(0.28, 0.17, 0.10)},
	{"nome": "Cuoio", "colore": Color(0.50, 0.32, 0.18)}]

## campo → tavolozza (Array di Color o di {nome, colore}).
const TAVOLOZZE := {
	"pelle": PELLE, "colore_capelli": COLORI_CAPELLI, "casco": TESSUTI, "giacca": TESSUTI, "pantaloni": TESSUTI,
	"guanti": TESSUTI, "sottosella": TESSUTI, "stivali": STIVALI,
}
const NOME_MAX := 18


static func predefinito() -> Dictionary:
	return {
		"nome": "", "corpo": "donna", "viso": 0, "pelle": 1, "capelli": 1, "colore_capelli": 2,
		"casco": 0, "giacca": 0, "pantaloni": 4, "stivali": 0, "guanti": 3, "sottosella": 1,
	}


static func valido(f: Variant) -> Dictionary:
	## Una copia sicura: chiavi mancanti dai valori predefiniti, indici dentro le tavolozze, numeri del JSON resi interi.
	var base := predefinito()
	if typeof(f) != TYPE_DICTIONARY:
		return base
	var out := base.duplicate()
	var nome = f.get("nome", "")
	out.nome = (nome as String).strip_edges().substr(0, NOME_MAX) if typeof(nome) == TYPE_STRING else ""
	out.corpo = f.corpo if typeof(f.get("corpo")) == TYPE_STRING and f.corpo in CORPI else base.corpo
	out.viso = clampi(_intero(f.get("viso"), base.viso), 0, VISI.size() - 1)
	out.capelli = clampi(_intero(f.get("capelli"), base.capelli), 0, CAPELLI.size() - 1)
	for campo in TAVOLOZZE:
		out[campo] = clampi(_intero(f.get(campo), base[campo]), 0, (TAVOLOZZE[campo] as Array).size() - 1)
	return out


static func _intero(v: Variant, predefinito: int) -> int:
	## Dal JSON arrivano float; qualsiasi altra cosa (testo, liste) vale il predefinito.
	if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
		return int(v)
	return predefinito


static func colore(f: Dictionary, campo: String) -> Color:
	## Il Color di un campo (pelle, colore_capelli, casco, giacca, pantaloni, guanti, sottosella, stivali).
	var t: Array = TAVOLOZZE.get(campo, [])
	if t.is_empty():
		push_warning("Fantino: campo senza tavolozza %s" % campo)
		return Color.MAGENTA
	var v: Variant = t[clampi(int(f.get(campo, 0)), 0, t.size() - 1)]
	return v.colore if v is Dictionary else v


static func nome_colore(f: Dictionary, campo: String) -> String:
	var t: Array = TAVOLOZZE.get(campo, [])
	if t.is_empty() or not (t[0] is Dictionary):
		return ""
	return String(t[clampi(int(f.get(campo, 0)), 0, t.size() - 1)].nome)
