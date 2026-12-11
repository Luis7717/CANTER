extends Control
## Scena principale: tiene una schermata alla volta e le cambia su richiesta di Gioco.apri(nome, arg).
##
## Una schermata è uno script `extends Control` con `var arg: Dictionary` (impostato prima di entrare nell'albero);
## si costruisce da sola in _ready(). Per tornare all'hub: Gioco.apri("hub").
##
## Argomenti di prova (dopo `--`): --apri=NOME  --esci-dopo=SECONDI  --foto=PERCORSO.png --dopo=SECONDI  --seme=N

const SCHERMATE := {
	"hub": "res://scripts/ui/hub.gd",
	"scuderia": "res://scripts/scuderia/scuderia.gd",      ## elenco dei cavalli e dettaglio
	"cura": "res://scripts/scuderia/cura.gd",              ## arg {id}: spazzolare, nutrire, abbeverare, zoccoli
	"mercato": "res://scripts/scuderia/mercato.gd",        ## comprare e vendere cavalli, scorte
	"salto": "res://scripts/salto/salto_menu.gd",          ## scelta della gara e del cavallo
	"salto_gara": "res://scripts/salto/salto_gara.gd",     ## arg {id, gara}: il percorso
	"allevamento": "res://scripts/allevamento/allevamento_menu.gd",
	"collezione": "res://scripts/allevamento/collezione.gd",
	"passeggiate": "res://scripts/passeggiate/passeggiate_menu.gd",
	"passeggiata": "res://scripts/passeggiate/passeggiata.gd",  ## arg {id, sentiero}
	"fantino": "res://scripts/fantino/crea_fantino.gd",     ## arg {primo: bool}: creazione/modifica del fantino
}

var schermata: Control
var _arg_prova := {}
var _nome_attuale := ""


func _ready() -> void:
	_arg_prova = leggi_argomenti()
	if _arg_prova.has("seme"):
		# partita di prova: non tocca il salvataggio vero
		Gioco.salvataggio_attivo = false
		Gioco.nuova_partita(int(_arg_prova.seme))
	Gioco.apri_schermata.connect(_apri)
	_apri(String(_arg_prova.get("apri", _prima_schermata())), {"primo": not bool(Gioco.s.get("fantino_creato", false))})
	if _arg_prova.has("esci-dopo"):
		get_tree().create_timer(float(_arg_prova["esci-dopo"])).timeout.connect(func():
			print("PROVA OK: schermata ", _nome_attuale)
			get_tree().quit())
	if _arg_prova.has("foto"):
		get_tree().create_timer(float(_arg_prova.get("dopo", 1.5))).timeout.connect(_foto)


func _prima_schermata() -> String:
	# alla prima partita si crea il fantino, poi si va alla scuderia
	return "hub" if bool(Gioco.s.get("fantino_creato", false)) else "fantino"


func _apri(nome: String, arg: Dictionary) -> void:
	if schermata:
		schermata.queue_free()
		schermata = null
	var percorso: String = SCHERMATE.get(nome, "")
	if percorso == "" or not ResourceLoader.exists(percorso):
		schermata = _in_costruzione(nome)
	else:
		var script: Script = load(percorso)
		schermata = script.new()
		if "arg" in schermata:
			schermata.arg = arg
	_nome_attuale = nome
	schermata.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(schermata)


func _in_costruzione(nome: String) -> Control:
	var c := Control.new()
	Stile.sfondo(c)
	var v := Stile.colonna(c)
	v.add_child(Stile.titolo(nome.capitalize()))
	v.add_child(Stile.etichetta("In costruzione."))
	var t := Stile.tasto("Torna alla scuderia")
	t.pressed.connect(func(): Gioco.apri("hub"))
	v.add_child(t)
	return c


func _foto() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(String(_arg_prova.foto))
	print("FOTO ", _arg_prova.foto, " ", "ok" if err == OK else "errore %d" % err)
	if not _arg_prova.has("esci-dopo"):
		get_tree().quit()


static func leggi_argomenti() -> Dictionary:
	var a := {}
	for x in OS.get_cmdline_user_args():
		var p := x.trim_prefix("--").split("=", true, 1)
		a[p[0]] = p[1] if p.size() > 1 else "1"
	return a
