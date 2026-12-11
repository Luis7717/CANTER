extends Node
## Autoload "Gioco": stato della partita, salvataggio, soldi, giornate e navigazione tra le schermate.
##
## Lo stato è un Dictionary JSON (vedi DESIGN.md, "Salvataggio"). Dopo un caricamento da JSON i numeri sono float:
## leggili sempre con int()/float(). Campi nuovi: aggiungili in _predefinito() (vengono riempiti nei salvataggi vecchi).

signal cambiato                                   ## soldi, cavalli, scorte o giorno cambiati
signal apri_schermata(nome: String, arg: Dictionary)  ## l'app cambia schermata (vedi app.gd SCHERMATE)

const PERCORSO := "user://canter_save.json"
const VERSIONE := 1

var s: Dictionary = {}
## false nei test: niente scrittura su disco.
var salvataggio_attivo := true


func _ready() -> void:
	carica()


func _predefinito() -> Dictionary:
	return {
		"v": VERSIONE, "giorno": 1, "soldi": 1500, "prossimo_id": 1, "seme": 0,
		"cavalli": [],
		"scorte": {"fieno": 10, "avena": 4, "carote": 6, "mele": 2, "zollette": 0},
		"scoperte": {"mantelli": {}, "motivi": {}, "razze": {}},
		"record": {},
		"noleggio_stalloni": [],
		"fantino": Fantino.predefinito(),
		"fantino_creato": false,  # false finché il giocatore non ha fatto la creazione del fantino
	}


func nuova_partita(seme: int = -1) -> void:
	s = _predefinito()
	s.seme = seme if seme >= 0 else int(Time.get_unix_time_from_system()) % 1000000
	var r := rng("inizio")
	var prima := Cavallo.crea(r, {"razza": "Maremmano", "sesso": "F", "eta": 6.0, "nome": "Aurora", "giorno": 1})
	prima.legame = 30
	aggiungi_cavallo(prima)
	salva()


func carica() -> void:
	if salvataggio_attivo and not FileAccess.file_exists(PERCORSO) and FileAccess.file_exists(PERCORSO + ".bak"):
		DirAccess.copy_absolute(PERCORSO + ".bak", PERCORSO)  # chiusa tra le due rinomine di salva()
	if not salvataggio_attivo or not FileAccess.file_exists(PERCORSO):
		nuova_partita()
		return
	var dati = _leggi(PERCORSO)
	if typeof(dati) != TYPE_DICTIONARY:
		# il file rovinato si mette da parte (così il prossimo salvataggio non lo copia sul .bak buono)
		DirAccess.remove_absolute(PERCORSO + ".rovinato")
		DirAccess.rename_absolute(PERCORSO, PERCORSO + ".rovinato")
		dati = _leggi(PERCORSO + ".bak")  # il salvataggio precedente
		if typeof(dati) == TYPE_DICTIONARY:
			push_warning("Salvataggio illeggibile: ripreso il precedente")
			DirAccess.copy_absolute(PERCORSO + ".bak", PERCORSO)
	if typeof(dati) != TYPE_DICTIONARY:
		push_warning("Salvataggio illeggibile: partita nuova (copia in .rovinato)")
		nuova_partita()
		return
	s = dati
	var base := _predefinito()
	for k in base:
		if not s.has(k) or typeof(s[k]) != typeof(base[k]):
			s[k] = base[k]
	for k in base.scorte:
		if not s.scorte.has(k):
			s.scorte[k] = base.scorte[k]
	s.fantino = Fantino.valido(s.get("fantino"))


func salva() -> void:
	if not salvataggio_attivo:
		return
	# prima su un file temporaneo, poi lo si mette al posto del vecchio (che diventa .bak):
	# se l'app viene chiusa a metà scrittura, il salvataggio buono resta.
	var tmp := PERCORSO + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Impossibile salvare: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(s))
	f.close()
	if FileAccess.file_exists(PERCORSO):
		DirAccess.remove_absolute(PERCORSO + ".bak")
		DirAccess.rename_absolute(PERCORSO, PERCORSO + ".bak")
	var err := DirAccess.rename_absolute(tmp, PERCORSO)
	if err != OK:
		push_error("Impossibile salvare: rinomina fallita (%d)" % err)


static func _leggi(percorso: String) -> Variant:
	if not FileAccess.file_exists(percorso):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(percorso))


func rng(tag: String) -> RandomNumberGenerator:
	## Generatore con seme della partita + giorno + tag: stessa giornata, stesso risultato (niente "rifai finché esce").
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d|%d|%s" % [int(s.get("seme", 0)), int(s.get("giorno", 1)), tag])
	return r


# ---------------------------------------------------------------- cavalli

func oggi() -> int:
	return int(s.giorno)


func cavalli() -> Array:
	return s.cavalli


func cavallo(id: int) -> Dictionary:
	for c in s.cavalli:
		if int(c.id) == id:
			return c
	return {}


func aggiungi_cavallo(c: Dictionary) -> int:
	c.id = int(s.prossimo_id)
	s.prossimo_id = int(s.prossimo_id) + 1
	s.cavalli.append(c)
	scopri(c)
	cambiato.emit()
	return int(c.id)


func rimuovi_cavallo(id: int) -> void:
	for i in s.cavalli.size():
		if int(s.cavalli[i].id) == id:
			s.cavalli.remove_at(i)
			cambiato.emit()
			return


func scopri(c: Dictionary) -> Array:
	## Segna mantello, motivi e razza nella collezione. Torna le voci nuove (per i messaggi "Nuovo mantello!").
	var nuove := []
	var m := Cavallo.mantello(c, oggi())
	var sc: Dictionary = s.scoperte
	if not sc.mantelli.has(m.colore_id):
		sc.mantelli[m.colore_id] = oggi()
		nuove.append(Genetica.COLORI[m.colore_id].nome)
	for mot in m.motivi:
		if not sc.motivi.has(mot):
			sc.motivi[mot] = oggi()
			nuove.append(Genetica.MOTIVI[mot])
	# "Meticcio" (puledri di razze diverse) non è una voce della collezione
	if Cavallo.RAZZE.has(c.razza) and not sc.razze.has(c.razza):
		sc.razze[c.razza] = oggi()
		nuove.append(c.razza)
	return nuove


# ---------------------------------------------------------------- soldi e scorte

func soldi() -> int:
	return int(s.soldi)


func spendi(n: int) -> bool:
	if n > int(s.soldi):
		return false
	s.soldi = int(s.soldi) - n
	cambiato.emit()
	return true


func guadagna(n: int) -> void:
	s.soldi = int(s.soldi) + n
	cambiato.emit()


func scorta(cosa: String) -> int:
	return int(s.scorte.get(cosa, 0))


func usa_scorta(cosa: String, n: int = 1) -> bool:
	if scorta(cosa) < n:
		return false
	s.scorte[cosa] = scorta(cosa) - n
	cambiato.emit()
	return true


func aggiungi_scorta(cosa: String, n: int) -> void:
	s.scorte[cosa] = scorta(cosa) + n
	cambiato.emit()


# ---------------------------------------------------------------- giornate

func fine_giornata() -> Array:
	## Passa al giorno dopo. Torna i messaggi da mostrare (nascite, avvisi).
	var msg := []
	s.giorno = int(s.giorno) + 1
	for c in s.cavalli:
		Cavallo.passa_giorno(c)
		if int(c.bisogni.fame) < 25 or int(c.bisogni.sete) < 25:
			msg.append("%s ha fame o sete: passa in scuderia!" % c.nome)
	msg.append_array(Allevamento.passa_giorno(self))
	salva()
	cambiato.emit()
	return msg


# ---------------------------------------------------------------- navigazione

func apri(nome: String, arg: Dictionary = {}) -> void:
	apri_schermata.emit(nome, arg)
