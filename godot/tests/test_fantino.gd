extends Caso
## Modulo A (Fantino): scelte della schermata di creazione, conferma, figura 3D (colori, forme, pose, sella).

const CREA := preload("res://scripts/fantino/crea_fantino.gd")
const F3 := preload("res://scripts/vista3d/fantino_3d.gd")
const C3 := preload("res://scripts/vista3d/cavallo_3d.gd")
const FORME := preload("res://scripts/vista3d/fantino_forme.gd")
const MAX_TRIANGOLI := 12000


func _figura(f: Dictionary = Fantino.predefinito()) -> Node3D:
	var f3: Node3D = F3.new()
	f3.imposta(f)
	return f3


func _schermata(a: Dictionary) -> Control:
	var s: Control = CREA.new()
	s.arg = a
	Engine.get_main_loop().root.add_child(s)
	return s


func test_scegli_cambia_solo_il_campo_giusto() -> void:
	var f := Fantino.predefinito()
	var g: Dictionary = CREA.scegli(f, "giacca", 5)
	uguali(g.giacca, 5, "giacca scelta")
	uguali(f.giacca, Fantino.predefinito().giacca, "il dizionario di prima non cambia")
	for k in f:
		if k != "giacca":
			uguali(g[k], f[k], "campo " + k + " invariato")


func test_scegli_resta_valido() -> void:
	var f := Fantino.predefinito()
	uguali(CREA.scegli(f, "pelle", 99).pelle, Fantino.PELLE.size() - 1, "pelle dentro la tavolozza")
	uguali(CREA.scegli(f, "corpo", "uomo").corpo, "uomo", "corpo uomo")
	uguali(CREA.scegli(f, "corpo", "centauro").corpo, "donna", "corpo sconosciuto")
	uguali(CREA.scegli(f, "nome", "  Anna  ").nome, "Anna", "nome pulito")
	var lungo: Dictionary = CREA.scegli(f, "nome", "x".repeat(40))
	uguali(lungo.nome.length(), Fantino.NOME_MAX, "nome accorciato")


func test_conferma_salva_un_fantino_valido() -> void:
	var s := _schermata({"primo": true})
	s.scegli_campo("corpo", "uomo")
	s.scegli_campo("capelli", 4)
	s.scegli_campo("sottosella", 2.0)  # come dopo il JSON
	s.scegli_campo("nome", "Piero d'Inzeo")
	vero(s.conferma(), "conferma riuscita")
	var f: Dictionary = gioco().s.fantino
	uguali(f, Fantino.valido(f), "salvato già valido")
	uguali(f.corpo, "uomo", "corpo")
	uguali(f.capelli, 4, "capelli")
	uguali(typeof(f.sottosella), TYPE_INT, "indice intero")
	uguali(f.nome, "Piero d'Inzeo", "nome")
	vero(bool(gioco().s.fantino_creato), "fantino creato")
	s.free()


func test_conferma_senza_nome_non_salva() -> void:
	var s := _schermata({})
	s.scegli_campo("nome", "   ")
	vero(not s.conferma(), "senza nome non conferma")
	vero(not bool(gioco().s.fantino_creato), "non ancora creato")
	uguali(s.SCHEDE[s.scheda], "Scuderia", "apre la scheda col nome")
	s.free()


func test_schermata_con_arg_vuoto_e_indietro() -> void:
	var s := _schermata({})
	vero(s.primo, "partita nuova: è la prima volta")
	uguali(s.scheda, 0, "parte dalla scheda Corpo")
	s.free()
	gioco().s.fantino_creato = true
	s = _schermata({"primo": false})
	var indietro := s.find_children("*", "Button", true, false).filter(func(b): return b.text == "‹")
	uguali(indietro.size(), 1, "c'è il tasto indietro")
	s.free()


func test_schede_si_aprono_tutte() -> void:
	var s := _schermata({})
	for k in s.SCHEDE.size():
		s._mostra_scheda(k)
		uguali(s.scheda, k, "scheda " + s.SCHEDE[k])
	s.free()


func test_fantino3d_applica_i_colori() -> void:
	var f := Fantino.predefinito()
	f.giacca = 2
	f.casco = 7
	f.stivali = 2
	f.pelle = 4
	var f3 := _figura(f)
	for campo in F3.CAMPI:
		uguali(f3.materiale(campo).albedo_color, Fantino.colore(f, campo), "colore " + campo)
	f3.imposta(CREA.scegli(f, "guanti", 11))
	uguali(f3.materiale("guanti").albedo_color, Fantino.TESSUTI[11].colore, "guanti cambiati")
	f3.free()


func test_fantino3d_corpi_visi_e_capelli() -> void:
	var f3 := _figura()
	uguali(f3.altezza(), 1.68, "donna 1,68 m")
	f3.imposta(CREA.scegli(Fantino.predefinito(), "corpo", "uomo"))
	uguali(f3.altezza(), 1.80, "uomo 1,80 m")
	for k in Fantino.CAPELLI.size():
		f3.imposta(CREA.scegli(f3.fantino, "capelli", k))
		var nodi: Array = f3.find_children("Capelli_" + Fantino.CAPELLI[k], "", true, false)
		uguali(nodi.size(), 1, "taglio " + Fantino.CAPELLI[k])
	vero(f3.find_children("Casco", "", true, false).size() == 1, "casco")
	f3.mostra_casco(false)
	vero(not f3.find_child("Casco", true, false).visible, "casco nascosto")
	f3.imposta(CREA.scegli(f3.fantino, "viso", 1))
	vero(not f3.find_child("Casco", true, false).visible, "resta nascosto dopo la ricostruzione")
	vero(FORME.triangoli(f3) < MAX_TRIANGOLI, "triangoli: %d" % FORME.triangoli(f3))
	f3.free()


func test_in_sella_cambia_posa() -> void:
	var f3 := _figura()
	var anca: Node3D = f3.giunto("anca_sx")
	var in_piedi := anca.basis
	var ginocchio_in_piedi: Vector3 = f3.giunto("ginocchio_sx").position
	f3.in_sella(true)
	vero(f3.seduto(), "seduto")
	vero(not anca.basis.is_equal_approx(in_piedi), "la coscia si piega")
	# la coscia va avanti (−Z) e in fuori (−X per la gamba sinistra)
	var verso: Vector3 = anca.basis * Vector3.DOWN
	vero(verso.z < -0.4 and verso.x < -0.3, "coscia avanti e lungo il fianco: %s" % verso)
	vero(f3.find_child("Corpo", false, false).position.y < 0.0, "origine sul punto della sella")
	uguali(f3.giunto("ginocchio_sx").position, ginocchio_in_piedi, "le misure non cambiano")
	f3.in_sella(false)
	vero(anca.basis.is_equal_approx(in_piedi), "torna in piedi")
	f3.free()


func test_monta_su_cavallo3d() -> void:
	var c3: Node3D = C3.new()
	Engine.get_main_loop().root.add_child(c3)
	c3.imposta(gioco().cavalli()[0])
	var f3 := _figura()
	f3.monta(c3, true)
	vero(f3.seduto(), "in sella")
	vero(f3.get_parent() is Marker3D and f3.get_parent().get_parent() is BoneAttachment3D, "attaccato al dorso")
	uguali(String(f3.get_parent().get_parent().bone_name), "Torso2", "osso della sella")
	vero(c3.find_children("Sella", "", true, false).size() == 1, "il cavallo è sellato")
	var anche: Vector3 = f3.giunto("bacino").global_position
	vero(anche.y > 1.4 and anche.y < 2.0, "anche all'altezza della sella: %.2f" % anche.y)
	f3.scendi()
	vero(f3.get_parent() == null and not f3.seduto(), "sceso")
	f3.free()
	c3.free()
