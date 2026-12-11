class_name FormaCavallo
extends RefCounted
## La forma del Cavallo3D a riposo, in metri e nelle coordinate locali del cavallo (−Z avanti, +Y in alto, zoccoli a 0):
## serve a criniera, sella, briglia e alla scuderia per appoggiare oggetti sul corpo e farli seguire dalle ossa.
##
## - vertici(c3, parte): posizioni, normali, ossa e pesi della mesh smussata (una volta sola, poi in cache);
## - sezione(c3, parti, centro, normale) + raggio(sez, centro, dir): il contorno del corpo tagliato da un piano, per
##   appoggiare sella, sottopancia e briglia sulla pelle anche dove la mesh low-poly ha pochi vertici;
## - riposo(c3, osso): un Node3D che segue l'osso e ha come coordinate locali quelle del cavallo a riposo;
## - scheletro(c3), mesh(c3): i nodi interni del modello (la mesh sta nello spazio dello scheletro).

const NOME_RIPOSO := "Riposo"

static var _cache := {}   ## parte → {pos, nor, ossa, pesi, k}


static func mesh(c3: Node3D) -> MeshInstance3D:
	return c3.find_children("*", "MeshInstance3D", true, false)[0]


static func scheletro(c3: Node3D) -> Skeleton3D:
	return c3.find_children("*", "Skeleton3D", true, false)[0]


static func da_scheletro(c3: Node3D) -> Transform3D:
	## Dallo spazio dello scheletro (= spazio della mesh) alle coordinate locali del cavallo.
	var sk := scheletro(c3)
	return c3.global_transform.affine_inverse() * sk.global_transform


static func vertici(c3: Node3D, parte: String) -> Dictionary:
	## {pos: PackedVector3Array (metri, locali del cavallo), nor, ossa: PackedInt32Array, pesi: PackedFloat32Array, k}
	if _cache.has(parte):
		return _cache[parte]
	var mi := mesh(c3)
	var idx := MeshCavallo.parti().find(parte)
	var out := {"pos": PackedVector3Array(), "nor": PackedVector3Array(), "ossa": PackedInt32Array(),
		"pesi": PackedFloat32Array(), "k": 4}
	if idx < 0:
		return out
	var a := mi.mesh.surface_get_arrays(idx)
	var t := da_scheletro(c3)
	var base := t.basis.orthonormalized()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i in v.size():
		out.pos.append(t * v[i])
		out.nor.append((base * n[i]).normalized())
	out["idx"] = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	if a[Mesh.ARRAY_BONES] != null:
		out.ossa = PackedInt32Array(a[Mesh.ARRAY_BONES])
		out.pesi = PackedFloat32Array(a[Mesh.ARRAY_WEIGHTS])
		out.k = out.ossa.size() / maxi(1, v.size())
	_cache[parte] = out
	return out


static func osso_principale(c3: Node3D, parte: String, i: int) -> String:
	## Il nome dell'osso che pesa di più sul vertice i della parte.
	var d := vertici(c3, parte)
	var k: int = d.k
	var migliore := 0
	for j in k:
		if d.pesi[i * k + j] > d.pesi[i * k + migliore]:
			migliore = j
	var skin := mesh(c3).skin
	return String(skin.get_bind_name(d.ossa[i * k + migliore]))


static func riposo(c3: Node3D, osso: String) -> Node3D:
	## Nodo che segue `osso`: i suoi figli si mettono con le coordinate del cavallo a riposo (in metri).
	var att: Node3D = c3.attacco(osso)
	var gia := att.get_node_or_null(NOME_RIPOSO)
	if gia:
		return gia
	var n := Node3D.new()
	n.name = NOME_RIPOSO
	n.transform = su_osso(c3, osso)
	att.add_child(n)
	return n


static func su_osso(c3: Node3D, osso: String) -> Transform3D:
	## La trasformazione (figlio di c3.attacco(osso)) che a riposo coincide con il cavallo: i figli si posano con le
	## coordinate del cavallo, in metri, e seguono l'osso.
	var sk := scheletro(c3)
	var posa_riposo: Transform3D = sk.get_bone_global_rest(sk.find_bone(osso))
	# attacco = scheletro * posa dell'osso; a riposo vogliamo che il figlio coincida con il cavallo
	return posa_riposo.affine_inverse() * da_scheletro(c3).affine_inverse()


static func vicino(c3: Node3D, parte: String, p: Vector3, filtro: Callable = Callable()) -> int:
	## Indice del vertice della parte più vicino a p (coordinate del cavallo). filtro(pos) -> bool facoltativo.
	var d := vertici(c3, parte)
	var migliore := -1
	var dist := INF
	for i in d.pos.size():
		var q: Vector3 = d.pos[i]
		if filtro.is_valid() and not filtro.call(q):
			continue
		var x := q.distance_squared_to(p)
		if x < dist:
			dist = x
			migliore = i
	return migliore


static func fuori_dal_corpo(c3: Node3D, p: Vector3, margine: float, parti: Array = ["corpo"]) -> Vector3:
	## Spinge p fuori dalla superficie (vertice più vicino e la sua normale) di almeno `margine` metri.
	var q := p
	for parte in parti:
		var d := vertici(c3, parte)
		var i := vicino(c3, parte, q)
		if i < 0:
			continue
		var n: Vector3 = d.nor[i]
		var s: float = (q - d.pos[i]).dot(n)
		if s < margine:
			q += n * (margine - s)
	return q


static func sezione(c3: Node3D, parti: Array, centro: Vector3, normale: Vector3, entro: float = 0.6) -> PackedVector3Array:
	## I segmenti (a coppie di punti) dove il piano (centro, normale) taglia i triangoli delle parti, solo entro
	## `entro` metri dal centro (il piano infinito taglierebbe anche gambe e collo).
	var n := normale.normalized()
	var out := PackedVector3Array()
	for parte in parti:
		var d := vertici(c3, parte)
		var pos: PackedVector3Array = d.pos
		var idx: PackedInt32Array = d.idx
		for t in range(0, idx.size(), 3):
			var tri := [pos[idx[t]], pos[idx[t + 1]], pos[idx[t + 2]]]
			if tri[0].distance_to(centro) > entro + 0.2:
				continue
			var dist := [(tri[0] - centro).dot(n), (tri[1] - centro).dot(n), (tri[2] - centro).dot(n)]
			var tagli := PackedVector3Array()
			for e in 3:
				var da: float = dist[e]
				var db: float = dist[(e + 1) % 3]
				if (da < 0.0) != (db < 0.0):
					tagli.append((tri[e] as Vector3).lerp(tri[(e + 1) % 3], da / (da - db)))
			if tagli.size() == 2 and tagli[0].distance_to(centro) < entro and tagli[1].distance_to(centro) < entro:
				out.append_array(tagli)
	return out


static func raggio(sez: PackedVector3Array, centro: Vector3, normale: Vector3, dir: Vector3) -> float:
	## Distanza dal centro al contorno più esterno lungo `dir` (nel piano della sezione); 0 se non lo incontra.
	var u := dir.normalized()
	var v := normale.normalized().cross(u)
	var migliore := 0.0
	for i in range(0, sez.size(), 2):
		var a := sez[i] - centro
		var b := sez[i + 1] - centro
		var av := a.dot(v)
		var bv := b.dot(v)
		if (av < 0.0) == (bv < 0.0):
			continue
		var s := av / (av - bv)
		var t := lerpf(a.dot(u), b.dot(u), s)
		migliore = maxf(migliore, t)
	return migliore


static func sulla_pelle(sez: PackedVector3Array, centro: Vector3, normale: Vector3, dir: Vector3, sopra: float) -> Vector3:
	## Il punto del contorno lungo `dir`, sollevato di `sopra` metri.
	var r := raggio(sez, centro, normale, dir)
	return centro + dir.normalized() * (r + sopra)
