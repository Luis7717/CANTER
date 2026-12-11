class_name Sella3D
extends RefCounted
## Sella inglese da salto appoggiata sul dorso del Cavallo3D: sottosella nel colore della scuderia con bordino, seggio
## con paletta e arcione, quartieri con i rialzi per le ginocchia, sottopancia, staffili e staffe d'acciaio.
## La forma segue la pelle (sezioni del corpo a riposo), quindi sta bene su ogni cavallo.
##
## Uso:  c3.attacco("Torso2").add_child(Sella3D.crea(c3, Fantino.colore(f, "sottosella")))

const NOME := "Sella"
const CUOIO := Color(0.36, 0.21, 0.11)
const CUOIO_SCURO := Color(0.24, 0.14, 0.08)
const ACCIAIO := Color(0.78, 0.79, 0.80)
const BORDINO := Color(0.94, 0.90, 0.80)

const CENTRO_Y := 1.33               # asse del tronco (metri da terra)
const SOTTOSELLA_Z := [-0.37, 0.21]  # da davanti (garrese) a dietro
const SELLA_Z := [-0.26, 0.16]
const SOTTOPANCIA_Z := -0.27
const STAFFA_Y := 0.98               # altezza della staffa (piede del cavaliere)

static var _cache := {}              ## pezzo → ArrayMesh (uguale per tutti i cavalli)
static var _sezioni := {}            ## z in mm → sezione del tronco


static func crea(c3: Node3D, sottosella: Color) -> Node3D:
	## Un nodo da aggiungere a c3.attacco("Torso2"); segue il dorso.
	if _cache.is_empty():
		_costruisci(c3)
	var s := Node3D.new()
	s.name = NOME
	s.transform = FormaCavallo.su_osso(c3, "Torso2")
	var mat := {
		"sottosella": Cinghie3D.materiale(sottosella, 0.92),
		"bordino": Cinghie3D.materiale(BORDINO, 0.7),
		"seggio": Cinghie3D.materiale(CUOIO, 0.42),
		"quartieri": Cinghie3D.materiale(CUOIO, 0.5),
		"cuoio_scuro": Cinghie3D.materiale(CUOIO_SCURO, 0.55),
		"acciaio": Cinghie3D.materiale(ACCIAIO, 0.28, false, 0.85),
	}
	for pezzo in _cache:
		var mi := MeshInstance3D.new()
		mi.name = pezzo
		mi.mesh = _cache[pezzo][0]
		mi.material_override = mat[_cache[pezzo][1]]
		s.add_child(mi)
	return s


# ---------------------------------------------------------------- pelle

static func _pelle(c3: Node3D, z: float, gradi: float, sopra: float) -> Vector3:
	## Punto sulla pelle del tronco alla sezione z, a `gradi` dalla verticale (+ = lato destro, +X), sollevato.
	var chiave := int(round(z * 1000.0))
	if not _sezioni.has(chiave):
		_sezioni[chiave] = FormaCavallo.sezione(c3, ["corpo"], Vector3(0, CENTRO_Y, z), Vector3.BACK)
	var a := deg_to_rad(gradi)
	return FormaCavallo.sulla_pelle(_sezioni[chiave], Vector3(0, CENTRO_Y, z), Vector3.BACK, Vector3(sin(a), cos(a), 0), sopra)


# ---------------------------------------------------------------- costruzione

static func _costruisci(c3: Node3D) -> void:
	_cache["Sottosella"] = [_sottosella(c3), "sottosella"]
	_cache["Bordino"] = [_bordino(c3), "bordino"]
	_cache["Seggio"] = [_seggio(c3), "seggio"]
	_cache["Quartieri"] = [_quartieri(c3), "quartieri"]
	_cache["Cinghie"] = [_cinghie(c3), "cuoio_scuro"]
	_cache["Staffe"] = [_staffe(c3), "acciaio"]


static func _bordo_sottosella(a: float) -> float:
	## Gradi fino a cui scende il sottosella a una frazione a (0 davanti … 1 dietro): angoli bassi arrotondati.
	var e := absf(a * 2.0 - 1.0)
	return 78.0 - 22.0 * pow(e, 6.0)


static func _sottosella(c3: Node3D) -> ArrayMesh:
	var griglia := []
	for i in 15:
		var a := float(i) / 14.0
		var z := lerpf(SOTTOSELLA_Z[0], SOTTOSELLA_Z[1], a)
		var riga: Array[Vector3] = []
		var giu := _bordo_sottosella(a)
		for j in 17:
			var b := float(j) / 16.0 * 2.0 - 1.0
			riga.append(_pelle(c3, z, giu * b, 0.012 + 0.006 * (1.0 - absf(b))))
		griglia.append(riga)
	var st := Cinghie3D.nuovo()
	Cinghie3D.foglio(st, griglia, Vector3.UP, 0.01)
	return st.commit()


static func _bordino(c3: Node3D) -> ArrayMesh:
	## Il cordoncino chiaro lungo il bordo del sottosella (due lati e il fondo).
	var st := Cinghie3D.nuovo()
	for lato in [-1.0, 1.0]:
		var linea: Array[Vector3] = []
		for i in 21:
			var a := float(i) / 20.0
			var z := lerpf(SOTTOSELLA_Z[0] + 0.01, SOTTOSELLA_Z[1] - 0.01, a)
			linea.append(_pelle(c3, z, lato * (_bordo_sottosella(a) - 1.5), 0.02))
		Cinghie3D.tubo(st, linea, 0.007, 5)
	return st.commit()


static func _altezza_seggio(a: float, b: float) -> float:
	## Quanto il seggio sta sopra la pelle: incavato al centro, arcione davanti, paletta dietro, bordi che scendono.
	var arcione := 0.07 * smoothstep(0.30, 0.0, a)
	var paletta := 0.10 * smoothstep(0.62, 1.0, a)
	return (0.045 + arcione + paletta) * (1.0 - 0.45 * b * b)


static func _seggio(c3: Node3D) -> ArrayMesh:
	var griglia := []
	for i in 13:
		var a := float(i) / 12.0
		var z := lerpf(SELLA_Z[0], SELLA_Z[1], a)
		var largo := 34.0 * (1.0 - 0.45 * smoothstep(0.7, 1.0, a)) * (1.0 - 0.25 * smoothstep(0.25, 0.0, a))
		var riga: Array[Vector3] = []
		for j in 11:
			var b := float(j) / 10.0 * 2.0 - 1.0
			riga.append(_pelle(c3, z, largo * b, 0.018 + _altezza_seggio(a, b)))
		griglia.append(riga)
	var st := Cinghie3D.nuovo()
	Cinghie3D.foglio(st, griglia, Vector3.UP, 0.035)
	return st.commit()


static func _quartieri(c3: Node3D) -> ArrayMesh:
	## Due quartieri tagliati in avanti (sella da salto) con il rialzo per il ginocchio.
	var st := Cinghie3D.nuovo()
	for lato in [-1.0, 1.0]:
		var griglia := []
		for i in 9:
			var b := float(i) / 8.0          # 0 in alto … 1 in basso
			var riga: Array[Vector3] = []
			for j in 9:
				var a := float(j) / 8.0      # 0 davanti … 1 dietro
				var davanti := -0.22 - 0.13 * b
				var dietro := 0.05 - 0.05 * b
				var z := lerpf(davanti, dietro, a)
				var giu := lerpf(26.0, 96.0 - 16.0 * pow(absf(a * 2.0 - 1.0), 3.0), b)
				riga.append(_pelle(c3, z, lato * giu, 0.03))
			griglia.append(riga)
		Cinghie3D.foglio(st, griglia, Vector3(lato, 0.3, 0), 0.008)
		var rotolo: Array[Vector3] = []
		for i in 7:
			var b := lerpf(0.12, 0.8, float(i) / 6.0)
			rotolo.append(_pelle(c3, -0.205 - 0.13 * b, lato * lerpf(26.0, 92.0, b), 0.05))
		Cinghie3D.tubo(st, rotolo, 0.02, 6, 0.012)
	return st.commit()


static func _cinghie(c3: Node3D) -> ArrayMesh:
	## Sottopancia attorno alla pancia e staffili dalla barra della sella fino alle staffe.
	var st := Cinghie3D.nuovo()
	var giro: Array[Vector3] = []
	var fuori: Array[Vector3] = []
	for i in 23:
		var g := lerpf(64.0, 296.0, float(i) / 22.0)
		var p := _pelle(c3, SOTTOPANCIA_Z, g, 0.012)
		giro.append(p)
		fuori.append((p - Vector3(0, CENTRO_Y, SOTTOPANCIA_Z)).normalized())
	Cinghie3D.nastro(st, giro, fuori, 0.075, 0.012)
	for lato in [-1.0, 1.0]:
		var attacco := _pelle(c3, -0.19, lato * 40.0, 0.05)
		var ventre := _pelle(c3, -0.19, lato * 80.0, 0.05)
		var giu := Vector3(ventre.x + lato * 0.02, STAFFA_Y + 0.13, -0.19)
		var linea: Array[Vector3] = [attacco, ventre, giu]
		var norm: Array[Vector3] = [Vector3(lato, 0.4, 0), Vector3(lato, 0, 0), Vector3(lato, 0, 0)]
		Cinghie3D.nastro(st, linea, norm, 0.028, 0.006)
	return st.commit()


static func _staffe(c3: Node3D) -> ArrayMesh:
	var st := Cinghie3D.nuovo()
	for lato in [-1.0, 1.0]:
		var ventre := _pelle(c3, -0.19, lato * 80.0, 0.05)
		var c := Vector3(ventre.x + lato * 0.02, STAFFA_Y + 0.06, -0.19)
		# arco della staffa nel piano X-Y (il piede entra da dietro), poi la pedana
		var arco: Array[Vector3] = []
		for k in 13:
			var ang := lerpf(-PI * 0.5, PI * 1.5, float(k) / 12.0)
			arco.append(c + Vector3(cos(ang) * 0.055, sin(ang) * 0.07, 0))
		Cinghie3D.tubo(st, arco, 0.008, 5)
		var pedana: Array[Vector3] = [c + Vector3(-0.055, -0.068, 0), c + Vector3(0.055, -0.068, 0)]
		Cinghie3D.nastro(st, pedana, [Vector3.UP, Vector3.UP] as Array[Vector3], 0.05, 0.01)
	return st.commit()
