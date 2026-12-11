class_name SchedaCavallo
extends RefCounted
## Testi della scheda di un cavallo (età, sesso, badge), funzioni pure usate da scuderia, cura e mercato.

const SESSO := {"F": "Fattrice", "S": "Stallone", "C": "Castrone"}
const SESSO_PULEDRO := {"F": "Puledra", "S": "Puledro", "C": "Puledro castrone"}
const NOMI_BARRE := {"fame": "Sazietà", "sete": "Acqua", "pulizia": "Pulizia", "energia": "Energia", "umore": "Umore"}


static func puledro(c: Dictionary, oggi: int) -> bool:
	return Cavallo.eta_anni(c, oggi) < Cavallo.ETA_MONTABILE


static func eta_testo(c: Dictionary, oggi: int) -> String:
	var e := Cavallo.eta_anni(c, oggi)
	if e < 1.0:
		var mesi := maxi(0, int(floor(e * 12.0)))
		return "neonato" if mesi == 0 else ("%d mes%s" % [mesi, "e" if mesi == 1 else "i"])
	var anni := int(floor(e))
	return "%d ann%s" % [anni, "o" if anni == 1 else "i"]


static func sesso_testo(c: Dictionary, oggi: int) -> String:
	var s := String(c.get("sesso", "C"))
	return String((SESSO_PULEDRO if puledro(c, oggi) else SESSO).get(s, s))


static func riga(c: Dictionary, oggi: int) -> String:
	## "Maremmano · Fattrice · 6 anni"
	return "%s · %s · %s" % [c.get("razza", "?"), sesso_testo(c, oggi), eta_testo(c, oggi)]


static func badge(c: Dictionary, oggi: int) -> Array:
	var b := []
	if c.get("gravida") != null:
		b.append("gravida")
	if puledro(c, oggi):
		b.append("puledra" if String(c.get("sesso", "")) == "F" else "puledro")
	return b


static func monete(n: int) -> String:
	## 12500 → "12.500"
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out
