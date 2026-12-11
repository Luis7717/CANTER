extends Control
## Schermata principale: giorno e soldi, il cavallo preferito, le cinque attività e "Fine giornata".

var arg: Dictionary = {}

const VOCI := [
	["Scuderia", "scuderia", "Cura e addestra i tuoi cavalli"],
	["Salto ostacoli", "salto", "Gare, percorsi netti e premi"],
	["Allevamento", "allevamento", "Monta, puledri e genetica"],
	["Passeggiate", "passeggiate", "Sentieri, scoperte, incontri"],
	["Collezione", "collezione", "Mantelli e razze scoperti"],
	["Mercato", "mercato", "Compra e vendi cavalli e scorte"],
]

var _info: Label
var _messaggi: Label


func _ready() -> void:
	Stile.sfondo(self)
	var v := Stile.colonna(self)
	v.add_child(Stile.titolo("Criniera"))
	_info = Stile.etichetta("", Stile.DIM_PICCOLO, Stile.CUOIO)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_info)

	var palco := Control.new()
	palco.custom_minimum_size = Vector2(0, 200)
	v.add_child(palco)
	if not Gioco.cavalli().is_empty():
		var vista := CavalloVista.new()
		vista.imposta(Gioco.cavalli()[0], Gioco.oggi())
		vista.scale = Vector2(0.8, 0.8)
		palco.add_child(vista)
		palco.resized.connect(func(): vista.position = Vector2(palco.size.x * 0.5, palco.size.y - 6))

	var griglia := GridContainer.new()
	griglia.columns = 2
	griglia.add_theme_constant_override("h_separation", 10)
	griglia.add_theme_constant_override("v_separation", 10)
	v.add_child(griglia)
	for voce in VOCI:
		var t := Stile.tasto(voce[0], false)
		t.custom_minimum_size = Vector2(0, 74)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.tooltip_text = voce[2]
		var nome: String = voce[1]
		t.pressed.connect(func(): Gioco.apri(nome))
		griglia.add_child(t)

	var fine := Stile.tasto("Fine giornata")
	fine.pressed.connect(_fine_giornata)
	v.add_child(fine)
	_messaggi = Stile.etichetta("", Stile.DIM_PICCOLO)
	v.add_child(_messaggi)
	Gioco.cambiato.connect(_aggiorna)
	_aggiorna()


func _aggiorna() -> void:
	_info.text = "Giorno %d  ·  %d monete  ·  %d cavalli" % [Gioco.oggi(), Gioco.soldi(), Gioco.cavalli().size()]


func _fine_giornata() -> void:
	var msg := Gioco.fine_giornata()
	_messaggi.text = "\n".join(msg) if not msg.is_empty() else "Un nuovo giorno in scuderia."
