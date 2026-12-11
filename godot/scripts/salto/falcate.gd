class_name SaltoFalcate
extends RefCounted
## La conta delle falcate davanti all'ostacolo (logica pura, testata in tests/test_salto_falcate.gd).
##
## Il galoppo batte una falcata ogni 1/FREQUENZA secondi (il passo dell'animazione del galoppo): la falcata è lunga
## v / FREQUENZA metri. Davanti a ogni ostacolo compaiono "3… 2… 1…" sulle ultime tre falcate: il battito "1" cade
## proprio sul punto di battuta ideale, "2" una falcata prima, "3" due falcate prima. Si tocca sull'"1".
## La finestra di stacco resta quella di SaltoRegole (metri): qui è solo espressa in falcate e in secondi.

const FREQUENZA := 1.0 / 0.5833  ## falcate al secondo (un giro dell'animazione "Gallop")
const BATTITI := 3


static func lunghezza(v: float) -> float:
	## Metri di una falcata alla velocità v (m/s).
	return v / FREQUENZA


static func mancanti(errore: float, falcata: float) -> float:
	## Falcate che mancano al punto di battuta ideale (errore = metri rispetto al punto ideale, negativo = prima).
	return -errore / maxf(falcata, 0.01)


static func battito(errore: float, falcata: float) -> int:
	## Il numero da mostrare: 3, 2, 1 dal suo battito in poi; 0 prima della conta e dopo mezza falcata oltre l'"1".
	var m := mancanti(errore, falcata)
	if m > float(BATTITI - 1) + 0.0001 or m < -0.5:
		return 0
	return clampi(int(ceil(m - 0.000001)) + 1, 1, BATTITI)


static func battiti_passati(errore_prima: float, errore_dopo: float, falcata: float) -> Array:
	## I battiti della conta superati tra due istanti (per il suono e per far "pulsare" il numero): es. [2].
	var out := []
	for n in range(BATTITI, 0, -1):
		var e_battito := -float(n - 1) * falcata
		if errore_prima < e_battito and errore_dopo >= e_battito:
			out.append(n)
	return out


static func errore_del_battito(n: int, falcata: float) -> float:
	## Errore di stacco (metri) se si tocca esattamente sul battito n.
	return -float(n - 1) * falcata


static func finestra(fin: Dictionary, falcata: float) -> Dictionary:
	## Le finestre di SaltoRegole.finestre in frazioni di falcata.
	var out := {}
	for k in ["perfetto", "buono", "tardi", "presto"]:
		out[k] = float(fin[k]) / maxf(falcata, 0.01)
	return out


static func finestra_secondi(fin: Dictionary, v: float) -> Dictionary:
	## Le stesse finestre in secondi (quanto anticipo o ritardo sul battito si può avere).
	var out := {}
	for k in ["perfetto", "buono", "tardi", "presto"]:
		out[k] = float(fin[k]) / maxf(v, 0.01)
	return out


static func esito_atteso(n: int, fin: Dictionary, falcata: float) -> String:
	## Che cosa succede toccando sul battito n (senza la parte casuale): "perfetto", "buono", "rischio" (fuori dalla
	## finestra buona: barriera probabile) o "rifiuto" (troppo presto).
	var e := errore_del_battito(n, falcata)
	if e < -float(fin.presto):
		return "rifiuto"
	var a := absf(e)
	if a <= float(fin.perfetto):
		return "perfetto"
	if a <= float(fin.buono):
		return "buono"
	return "rischio"
