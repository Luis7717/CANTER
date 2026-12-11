class_name Cinghie3D
extends RefCounted
## Piccoli costruttori di geometria per finimenti e oggetti fatti in codice (sella, briglia, scuderia):
## cinghie piatte lungo una linea, tubi, fogli curvi da una griglia di punti, materiali. Tutto con SurfaceTool.


static func materiale(colore: Color, ruvido: float = 0.6, due_facce: bool = false, metallo: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colore
	m.roughness = ruvido
	m.metallic = metallo
	if due_facce:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func nuovo() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func istanza(st: SurfaceTool, mat: Material, nome: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	if nome != "":
		mi.name = nome
	return mi


static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	## Quadrilatero a-b-c-d visto dal lato di n (Godot: senso orario = davanti).
	var giro := (b - a).cross(c - a).dot(n) > 0.0
	var tris := [a, c, b, a, d, c] if giro else [a, b, c, a, c, d]
	for p in tris:
		st.set_normal(n)
		st.add_vertex(p)


static func nastro(st: SurfaceTool, punti: Array[Vector3], fuori: Array[Vector3], largo: float, spesso: float) -> void:
	## Cinghia piatta lungo i punti; `fuori` è la normale della pelle sotto ogni punto (la faccia larga la guarda).
	var n := punti.size()
	var anelli: Array = []
	for k in n:
		var tang := (punti[mini(k + 1, n - 1)] - punti[maxi(k - 1, 0)]).normalized()
		var su := (fuori[k] - tang * fuori[k].dot(tang)).normalized()
		var lato := tang.cross(su).normalized() * largo * 0.5
		var alto := su * spesso
		anelli.append([punti[k] - lato, punti[k] + lato, punti[k] + lato + alto, punti[k] - lato + alto, su, lato.normalized()])
	for k in n - 1:
		var a: Array = anelli[k]
		var b: Array = anelli[k + 1]
		var su: Vector3 = (a[4] + b[4]).normalized()
		var la: Vector3 = (a[5] + b[5]).normalized()
		quad(st, a[3], a[2], b[2], b[3], su)     # sopra
		quad(st, a[0], a[1], b[1], b[0], -su)    # sotto
		quad(st, a[1], a[2], b[2], b[1], la)     # bordi
		quad(st, a[0], a[3], b[3], b[0], -la)


static func tubo(st: SurfaceTool, punti: Array[Vector3], raggio: float, lati: int = 6, raggio_fine: float = -1.0) -> void:
	## Tubo liscio lungo i punti (bordini, cordoni, staffili tondi).
	var n := punti.size()
	if raggio_fine < 0.0:
		raggio_fine = raggio
	var anelli: Array = []
	var rif := Vector3.UP
	for k in n:
		var tang := (punti[mini(k + 1, n - 1)] - punti[maxi(k - 1, 0)]).normalized()
		if absf(tang.dot(rif)) > 0.9:
			rif = Vector3.RIGHT
		var a := tang.cross(rif).normalized()
		var b := tang.cross(a).normalized()
		var r := lerpf(raggio, raggio_fine, float(k) / maxf(1.0, n - 1))
		var anello: Array[Vector3] = []
		for j in lati:
			var ang := TAU * j / lati
			anello.append(a * cos(ang) + b * sin(ang))
		anelli.append([punti[k], anello, r])
	for k in n - 1:
		for j in lati:
			var j2 := (j + 1) % lati
			var p0: Vector3 = anelli[k][0]
			var p1: Vector3 = anelli[k + 1][0]
			var d0: Array = anelli[k][1]
			var d1: Array = anelli[k + 1][1]
			var r0: float = anelli[k][2]
			var r1: float = anelli[k + 1][2]
			var v := [p0 + d0[j] * r0, p0 + d0[j2] * r0, p1 + d1[j2] * r1, p1 + d1[j] * r1]
			var nn := [d0[j], d0[j2], d1[j2], d1[j]]
			var fuori: Vector3 = (d0[j] + d0[j2]).normalized()
			var ordine := [0, 2, 1, 0, 3, 2] if (v[1] - v[0]).cross(v[2] - v[0]).dot(fuori) > 0.0 else [0, 1, 2, 0, 2, 3]
			for o in ordine:
				st.set_normal(nn[o])
				st.add_vertex(v[o])


static func foglio(st: SurfaceTool, griglia: Array, fuori: Vector3 = Vector3.ZERO, spessore: float = 0.0) -> void:
	## Superficie da una griglia di righe di punti (Array di Array[Vector3]), normali dai vicini. Con `spessore` > 0
	## fa anche la faccia di sotto e il bordo (un pannello vero). `fuori` (facoltativo) orienta le normali.
	var righe := griglia.size()
	var colonne: int = griglia[0].size()
	var normali: Array = []
	for i in righe:
		var riga: Array[Vector3] = []
		for j in colonne:
			var du: Vector3 = griglia[mini(i + 1, righe - 1)][j] - griglia[maxi(i - 1, 0)][j]
			var dv: Vector3 = griglia[i][mini(j + 1, colonne - 1)] - griglia[i][maxi(j - 1, 0)]
			var n := du.cross(dv).normalized()
			if fuori != Vector3.ZERO and n.dot(fuori) < 0.0:
				n = -n
			riga.append(n)
		normali.append(riga)
	if fuori == Vector3.ZERO:
		fuori = normali[righe / 2][colonne / 2]
	for strato in ([1.0, -1.0] if spessore > 0.0 else [1.0]):
		for i in righe - 1:
			for j in colonne - 1:
				var q: Array[Vector3] = []
				var nq: Array[Vector3] = []
				for c in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
					var nv: Vector3 = normali[c[0]][c[1]]
					var off := Vector3.ZERO if strato > 0.0 else -nv * spessore
					q.append(griglia[c[0]][c[1]] + off)
					nq.append(nv * strato)
				var media := (nq[0] + nq[1] + nq[2] + nq[3]).normalized()
				var ordine := [0, 2, 1, 0, 3, 2] if (q[1] - q[0]).cross(q[2] - q[0]).dot(media) > 0.0 else [0, 1, 2, 0, 2, 3]
				for o in ordine:
					st.set_normal(nq[o])
					st.add_vertex(q[o])
	if spessore > 0.0:
		var bordo: Array = []
		for j in colonne:
			bordo.append([0, j])
		for i in range(1, righe):
			bordo.append([i, colonne - 1])
		for j in range(colonne - 2, -1, -1):
			bordo.append([righe - 1, j])
		for i in range(righe - 2, -1, -1):
			bordo.append([i, 0])
		var centro: Vector3 = griglia[righe / 2][colonne / 2]
		for k in bordo.size() - 1:
			var a: Vector3 = griglia[bordo[k][0]][bordo[k][1]]
			var b: Vector3 = griglia[bordo[k + 1][0]][bordo[k + 1][1]]
			var na: Vector3 = normali[bordo[k][0]][bordo[k][1]]
			var nb: Vector3 = normali[bordo[k + 1][0]][bordo[k + 1][1]]
			if a.is_equal_approx(b):
				continue
			var esterno := ((a + b) * 0.5 - centro)
			esterno = (esterno - na * esterno.dot(na)).normalized()
			quad(st, a, b, b - nb * spessore, a - na * spessore, esterno)
