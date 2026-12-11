class_name GestiCura
## Regole dei gesti della cura nel box (logica pura, senza scena): dove si porta ogni cibo, quanto si strofina.

const CAREZZA_PX := 160.0           ## punti di dito sul muso o sul collo per una carezza intera
const STROFINIO_ZOCCOLO_PX := 260.0 ## punti di dito sullo zoccolo alzato per pulirlo
const RAGGIO_ZOCCOLO_PX := 90.0     ## quanto vicino allo zoccolo alzato deve passare il dito
const SECCHIO_SECONDI := 1.2        ## dito tenuto sul secchio per riempirlo
const ALZO_FANTASMA := 64.0         ## il cibo trascinato sta sopra il dito, che non lo copre

const CIBO_IN_MANGIATOIA := ["fieno", "avena"]
const CIBO_DALLA_MANO := ["carote", "mele", "zollette"]
const NOMI := {"fieno": "il fieno", "avena": "l'avena", "carote": "la carota", "mele": "la mela", "zollette": "la zolletta"}


static func dove_va(cibo: String) -> String:
	## "mangiatoia" per fieno e avena, "muso" per i premi da dare con la mano.
	return "mangiatoia" if cibo in CIBO_IN_MANGIATOIA else "muso"


static func esito_consegna(cibo: String, zona_cavallo: String, zona_box: String) -> String:
	## "ok" se il cibo è lasciato nel posto giusto, "sbagliato" se sul cavallo o nel box ma non lì, "fuori" altrimenti.
	var giusto := dove_va(cibo)
	if giusto == "muso" and zona_cavallo == "muso":
		return "ok"
	if giusto == "mangiatoia" and zona_box == "mangiatoia":
		return "ok"
	if zona_cavallo != "" or zona_box != "":
		return "sbagliato"
	return "fuori"


static func consiglio(cibo: String) -> String:
	var nome: String = NOMI.get(cibo, cibo)
	if dove_va(cibo) == "mangiatoia":
		return "Porta %s nella mangiatoia." % nome
	return "Porta %s al muso del cavallo: la mangia dalla tua mano." % nome


static func zona_di_carezza(zona_cavallo: String) -> bool:
	return zona_cavallo == "muso" or zona_cavallo == "collo"
