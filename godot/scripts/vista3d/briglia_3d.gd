class_name Briglia3D
extends RefCounted
## Briglia inglese sulla testa del Cavallo3D: testiera dietro le orecchie e montanti lungo le guance, frontalino davanti
## alle orecchie, capezzina sul naso, filetto con gli anelli agli angoli della bocca (dove VisualeFantino attacca le
## redini). Con capezza = true diventa la capezza da scuderia (niente frontalino né morso) nel colore che vuoi.
## Le cinghie seguono la pelle della testa (sezioni a riposo) e la testa (osso "Head").
##
## Uso:  c3.attacco("Head").add_child(Briglia3D.crea(c3))
##       c3.attacco("Head").add_child(Briglia3D.crea(c3, true, colore_della_scuderia))

const NOME := "Briglia"
const CUOIO := Color(0.26, 0.15, 0.08)
const ACCIAIO := Color(0.80, 0.81, 0.82)
const PARTI_TESTA := ["corpo", "faccia", "fronte", "muso"]

## Asse della testa a riposo (metri, locali del cavallo): dalla nuca al muso.
const NUCA := Vector3(0.0, 2.03, -1.18)
const MUSO := Vector3(0.0, 1.66, -1.60)
const BOCCA := Vector3(0.0, 1.654, -1.535)   # Cavallo3D.PUNTO_BOCCA in metri
const T_FRONTALINO := 0.16
const T_CAPEZZINA := 0.66
const LARGO := 0.022
const SPESSO := 0.006

static var _cache := {}   ## "briglia"/"capezza" → {pezzo: ArrayMesh}


static func crea(c3: Node3D, capezza: bool = false, colore: Color = CUOIO) -> Node3D:
	var chiave := "capezza" if capezza else "briglia"
	if not _cache.has(chiave):
		_cache[chiave] = _costruisci(c3, capezza)
	var b := Node3D.new()
	b.name = NOME
	b.transform = FormaCavallo.su_osso(c3, "Head")
	var cuoio := Cinghie3D.materiale(colore, 0.5)
	var acciaio := Cinghie3D.materiale(ACCIAIO, 0.25, false, 0.85)
	for pezzo in _cache[chiave]:
		var mi := MeshInstance3D.new()
		mi.name = pezzo
		mi.mesh = _cache[chiave][pezzo]
		mi.material_override = acciaio if pezzo == "Morso" else cuoio
		b.add_child(mi)
	return b


static func _asse() -> Vector3:
	return (MUSO - NUCA).normalized()


static func _sulla_testa(c3: Node3D, t: float, gradi: float, sopra: float) -> Array:
	## [punto, normale] sulla pelle della testa: t lungo l'asse (0 nuca … 1 muso), gradi attorno (0 sopra, +90 destra).
	## Dove la mesh è aperta (sotto il vecchio ciuffo) il raggio è la media dei vicini.
	var n := _asse()
	var centro := NUCA.lerp(MUSO, t)
	var sez := FormaCavallo.sezione(c3, PARTI_TESTA, centro, n, 0.26)
	var r := _raggio(sez, centro, n, gradi)
	var k := 1
	while r <= 0.0 and k <= 8:
		var r1 := _raggio(sez, centro, n, gradi - 10.0 * k)
		var r2 := _raggio(sez, centro, n, gradi + 10.0 * k)
		if r1 > 0.0 and r2 > 0.0:
			r = (r1 + r2) * 0.5
		elif k == 8:
			r = maxf(r1, r2)
		k += 1
	var dir := _direzione(n, gradi)
	var pelle := centro + dir * r
	# normale vera della pelle (vertice smussato più vicino), così la cinghia appoggia di piatto anche dove la testa è
	# obliqua rispetto al raggio
	var normale := dir
	var migliore := INF
	for parte in PARTI_TESTA:
		var d := FormaCavallo.vertici(c3, parte)
		var i := FormaCavallo.vicino(c3, parte, pelle)
		if i >= 0 and (d.pos[i] as Vector3).distance_to(pelle) < migliore:
			migliore = (d.pos[i] as Vector3).distance_to(pelle)
			normale = d.nor[i]
	normale = (normale + dir).normalized()
	return [pelle + normale * sopra, normale]


static func _direzione(n: Vector3, gradi: float) -> Vector3:
	var su := (Vector3.UP - n * Vector3.UP.dot(n)).normalized()
	var a := deg_to_rad(gradi)
	return (su * cos(a) + Vector3.RIGHT * sin(a)).normalized()


static func _raggio(sez: PackedVector3Array, centro: Vector3, n: Vector3, gradi: float) -> float:
	return FormaCavallo.raggio(sez, centro, n, _direzione(n, gradi))


static func _anello(c3: Node3D, t: float, da: float, a: float, passi: int, sopra: float) -> Array:
	var punti: Array[Vector3] = []
	var normali: Array[Vector3] = []
	for k in passi + 1:
		var pn := _sulla_testa(c3, t, lerpf(da, a, float(k) / passi), sopra)
		punti.append(pn[0])
		normali.append(pn[1])
	return [punti, normali]


static func _costruisci(c3: Node3D, capezza: bool) -> Dictionary:
	var st := Cinghie3D.nuovo()
	# testiera e montanti: dalla nuca giù per le guance fino al morso (o alla capezzina)
	var fine := T_CAPEZZINA if capezza else 0.86
	for lato in [-1.0, 1.0]:
		var punti: Array[Vector3] = []
		var normali: Array[Vector3] = []
		for k in 13:
			var f := float(k) / 12.0
			var t := lerpf(0.0, fine, f)
			var giro: float = lato * lerpf(0.0, 90.0, smoothstep(0.0, 0.3, f))
			var pn := _sulla_testa(c3, t, giro, 0.011)
			punti.append(pn[0])
			normali.append(pn[1])
		Cinghie3D.nastro(st, punti, normali, LARGO, SPESSO)
	# capezzina tutto attorno al naso
	var cap := _anello(c3, T_CAPEZZINA, -180.0, 180.0, 20, 0.012)
	Cinghie3D.nastro(st, cap[0], cap[1], LARGO * 1.15, SPESSO)
	if capezza:
		# sottogola della capezza e anello sotto la mascella
		var gola := _anello(c3, 0.16, 100.0, 260.0, 8, 0.008)
		Cinghie3D.nastro(st, gola[0], gola[1], LARGO, SPESSO)
		return {"Cinghie": st.commit()}
	# frontalino davanti alle orecchie
	var fr := _anello(c3, T_FRONTALINO, -88.0, 88.0, 10, 0.013)
	Cinghie3D.nastro(st, fr[0], fr[1], LARGO * 0.9, SPESSO)
	# sottogola
	var gola := _anello(c3, 0.05, 95.0, 265.0, 8, 0.012)
	Cinghie3D.nastro(st, gola[0], gola[1], LARGO * 0.8, SPESSO)
	return {"Cinghie": st.commit(), "Morso": _morso(c3)}


static func _morso(c3: Node3D) -> ArrayMesh:
	## Filetto: due anelli agli angoli della bocca e l'imboccatura che passa tra loro.
	var st := Cinghie3D.nuovo()
	var lato_bocca := _sulla_testa(c3, 0.86, 90.0, 0.0)[0] as Vector3
	var mezza := maxf(absf(lato_bocca.x), 0.06) + 0.012
	for lato in [-1.0, 1.0]:
		var c := Vector3(lato * mezza, BOCCA.y, BOCCA.z + 0.01)
		var anello: Array[Vector3] = []
		for k in 13:
			var ang := TAU * k / 12.0
			anello.append(c + Vector3(0, sin(ang) * 0.032, cos(ang) * 0.032))
		Cinghie3D.tubo(st, anello, 0.0055, 5)
	var barra: Array[Vector3] = [Vector3(-mezza, BOCCA.y, BOCCA.z + 0.01), Vector3(mezza, BOCCA.y, BOCCA.z + 0.01)]
	Cinghie3D.tubo(st, barra, 0.006, 5)
	return st.commit()
