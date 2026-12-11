class_name Caso
extends RefCounted
## Base dei test: ogni file tests/test_*.gd estende Caso e ha funzioni test_*() senza argomenti.
## Il generatore `rng` ha sempre lo stesso seme: i test sono ripetibili.

var errori: Array = []
var rng := RandomNumberGenerator.new()


func prepara() -> void:
	## Chiamata prima di ogni test: partita nuova, in memoria (niente salvataggio su disco).
	rng.seed = 12345
	var g = Engine.get_main_loop().root.get_node_or_null("Gioco")
	if g:
		g.salvataggio_attivo = false
		g.nuova_partita(42)


func gioco() -> Node:
	return Engine.get_main_loop().root.get_node("Gioco")


func vero(cond: bool, msg: String = "") -> void:
	if not cond:
		errori.append("atteso vero: " + msg)


func uguali(a, b, msg: String = "") -> void:
	if a != b:
		errori.append("%s: atteso %s, trovato %s" % [msg, str(b), str(a)])
