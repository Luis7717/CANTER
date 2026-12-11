class_name CavalloVista
extends Node2D
## Il cavallo disegnato e animato, di profilo (guarda a destra; guarda_sinistra = specchiato).
##
## Misure a scala 1: origine a terra, a metà tra gli zoccoli; ingombro circa Rect2(-130, -230, 260, 230).
## Chi la usa muove il nodo (posizione, salto in aria, scala): la vista anima solo il corpo.
##
## API fissa (DESIGN.md): imposta(cavallo, oggi), imposta_andatura("fermo"|"passo"|"trotto"|"galoppo"),
##   salta(durata) + segnale salto_finito, in_salto(), rettangolo(), contiene(punto_locale), guarda_sinistra.
## Aggiunte per i colleghi:
##   sporco: float 0..1          macchie di fango disegnate sopra (impostalo da 1 - pulizia/100)
##   pulisci(punto_locale, raggio) -> int   toglie il fango vicino al punto (spazzola); torna quante macchie ha tolto
##   sporco_rimasto() -> float   frazione di fango ancora presente (0..1)
##   sella: bool, briglia: bool  finimenti (sottosella, sella, sottopancia, staffa; testiera, filetto, redini)
##   testa_bassa: float 0..1     abbassa la testa (1 = bruca / annusa a terra); il movimento è graduale
##   reazione(tipo)              "felice" (orecchie avanti, testa su), "nitrito" (testa alta, bocca aperta),
##                               "triste", "scontento" (orecchie indietro), "annusa"
##   ombra: bool                 ombra a terra (nascosta da sola durante il salto)
##   velocita_suolo() -> float   px/s (a scala 1) a cui far scorrere il terreno perché gli zoccoli non scivolino
##   mostra_fase(andatura, fase) ferma l'animazione in una posa (anteprime, collezione: risparmia CPU)
##   mostra_salto(u)             ferma il salto alla frazione u (0..1)
## Indice delle gambe e delle calze (segni.calze): 0 posteriore sinistro, 1 posteriore destro, 2 anteriore sinistro,
## 3 anteriore destro. Il lato sinistro è quello vicino (si vede quando il cavallo guarda a destra).

signal salto_finito

const Forme := preload("res://scripts/vista/forme.gd")
const Andature := preload("res://scripts/vista/andature.gd")
const Manto := preload("res://scripts/vista/mantello_disegno.gd")
const Parti := preload("res://scripts/vista/parti.gd")

const DURATA_TRANSIZIONE := 0.3
## Quanto può abbassarsi il corpo per far poggiare le gambe tese (px a scala 1).
const DISCESA_MAX := 9.0
const DURATA_REAZIONE := 1.6
const SPORCO_MACCHIE := 26
const FANGO := Color(0.36, 0.27, 0.17, 0.88)
const CAMPIONI_COLLO := 12
const REAZIONI := {
	"felice": {"orecchie": 0.35, "collo": -0.14, "testa": -0.05, "coda": 0.15, "bocca": 0.0},
	"nitrito": {"orecchie": 0.25, "collo": -0.26, "testa": -0.24, "coda": 0.35, "bocca": 1.0},
	"triste": {"orecchie": -0.7, "collo": 0.28, "testa": 0.12, "coda": -0.1, "bocca": 0.0},
	"scontento": {"orecchie": -1.15, "collo": 0.06, "testa": 0.05, "coda": 0.3, "bocca": 0.0},
	"annusa": {"orecchie": 0.2, "collo": 0.6, "testa": 0.25, "coda": 0.0, "bocca": 0.0},
}

var cavallo: Dictionary = {}
var oggi: int = 1
var andatura: String = "fermo"   ## "fermo", "passo", "trotto", "galoppo"
var guarda_sinistra := false     ## true = specchiato
var sella := false
var briglia := false
var ombra := true
var testa_bassa := 0.0
var sporco := 0.0: set = _imposta_sporco

var _m: Dictionary = {}
var _k: Dictionary = {}
var _c: Dictionary = {}
var _t := 0.0
var _fase := 0.0
var _fase_prec := 0.0
var _andatura_prec := "fermo"
var _trans := 1.0
var _anima := true
var _salto_t := -1.0
var _salto_durata := 0.6
var _tb := 0.0
var _reaz := ""
var _reaz_t := 0.0
var _seme := 0
var _fango: Array = []
var _fango_iniziale := 0

# geometria fissa (telai del corpo e della testa)
var _ctrl := PackedVector2Array()
var _corpo := PackedVector2Array()
var _corpo_col := PackedColorArray()
var _profilo := PackedVector2Array()
var _bande: Array = []
var _muscoli: Array = []
var _dorso := PackedVector2Array()
var _testa := PackedVector2Array()
var _muso: Array = []

# posa del fotogramma (telaio locale)
var _tr := Transform2D.IDENTITY
var _th := Transform2D.IDENTITY
var _cresta := PackedVector2Array()
var _sotto := PackedVector2Array()
var _gambe: Array = []
var _orecchie := Vector2.ZERO
var _bocca := 0.0
var _coda_su := 0.0
var _coda_frusta := 0.0
var _vento := 0.0
var _occhio_chiuso := false
var _lw := 1.4


func _ready() -> void:
	_t = randf() * 20.0


func imposta(c: Dictionary, giorno: int) -> void:
	cavallo = c
	oggi = giorno
	_m = Cavallo.mantello(c, giorno) if not c.is_empty() else {}
	if _m.is_empty():
		queue_redraw()
		return
	_k = Forme.proporzioni(Cavallo.eta_anni(c, giorno), String(c.get("sesso", "F")))
	_seme = hash("%s|%s|%s" % [c.get("id", 0), c.get("nome", ""), c.get("nascita", 0)])
	_prepara_geometria()
	_c = Manto.prepara(_m, c.get("segni", {}), _seme, _corpo, _testa, _k)
	_prepara_colori()
	_imposta_sporco(sporco)
	_aggiorna_posa()
	queue_redraw()


func imposta_andatura(a: String) -> void:
	if a == andatura:
		return
	_andatura_prec = andatura
	_fase_prec = _fase
	_trans = 0.0
	andatura = a


func salta(durata: float = 0.6) -> void:
	## Raccoglie le gambe per `durata` secondi (la posizione in aria la muove chi chiama), poi emette salto_finito.
	_salto_durata = maxf(durata, 0.1)
	_salto_t = 0.0


func in_salto() -> bool:
	return _salto_t >= 0.0


func rettangolo() -> Rect2:
	## Ingombro in coordinate locali (prima della scala del nodo).
	return Rect2(-130, -230, 260, 230)


func contiene(punto_locale: Vector2) -> bool:
	## true se il punto (coordinate locali) cade su corpo, collo, testa o gambe (spazzolare, accarezzare...).
	if _m.is_empty():
		return false
	var p := punto_locale
	if guarda_sinistra:
		p.x = -p.x
	if Geometry2D.is_point_in_polygon(_tr.affine_inverse() * p, _corpo):
		return true
	if Geometry2D.is_point_in_polygon(_th.affine_inverse() * p, _testa):
		return true
	var collo := _cresta.duplicate()
	var sotto := _sotto.duplicate()
	sotto.reverse()
	collo.append_array(sotto)
	if collo.size() > 2 and Geometry2D.is_point_in_polygon(p, collo):
		return true
	for g in _gambe:
		if Forme.punto_su_segmento(p, g.a, g.m) < 9.0 or Forme.punto_su_segmento(p, g.m, g.f) < 6.5 \
				or Forme.punto_su_segmento(p, g.f, g.h) < 6.0:
			return true
	return false


func reazione(tipo: String) -> void:
	## Breve espressione: vedi REAZIONI. Tipi sconosciuti vengono ignorati.
	if REAZIONI.has(tipo):
		_reaz = tipo
		_reaz_t = 0.0


func velocita_suolo() -> float:
	return Andature.velocita_suolo(andatura) * float(_k.get("kx", 1.0))


func mostra_fase(a: String, fase: float) -> void:
	andatura = a
	_andatura_prec = a
	_trans = 1.0
	_fase = fase
	_anima = false
	_aggiorna_posa()
	queue_redraw()


func mostra_salto(u: float) -> void:
	_salto_durata = 1.0
	_salto_t = clampf(u, 0.0, 0.999)
	_anima = false
	_aggiorna_posa()
	queue_redraw()


func pulisci(punto_locale: Vector2, raggio: float = 14.0) -> int:
	var p := punto_locale
	if guarda_sinistra:
		p.x = -p.x
	var tolte := 0
	for i in range(_fango.size() - 1, -1, -1):
		if _pos_fango(_fango[i]).distance_to(p) <= raggio + float(_fango[i].r):
			_fango.remove_at(i)
			tolte += 1
	if tolte > 0:
		queue_redraw()
	return tolte


func sporco_rimasto() -> float:
	return float(_fango.size()) / float(maxi(_fango_iniziale, 1)) if _fango_iniziale > 0 else 0.0


# ---------------------------------------------------------------- animazione

func _process(delta: float) -> void:
	if not _anima or _m.is_empty():
		return
	_t += delta
	_fase = fposmod(_fase + delta * Andature.frequenza(andatura), 1.0)
	_fase_prec = fposmod(_fase_prec + delta * Andature.frequenza(_andatura_prec), 1.0)
	_trans = minf(_trans + delta / DURATA_TRANSIZIONE, 1.0)
	_tb = move_toward(_tb, clampf(testa_bassa, 0.0, 1.0), delta * 1.4)
	if _reaz != "":
		_reaz_t += delta
		if _reaz_t >= DURATA_REAZIONE:
			_reaz = ""
	if _salto_t >= 0.0:
		_salto_t += delta
		if _salto_t >= _salto_durata:
			_salto_t = -1.0
			salto_finito.emit()
	_aggiorna_posa()
	queue_redraw()


static func _impulso(t: float, periodo: float, durata: float, sfas: float) -> float:
	var x := fposmod(t + sfas, periodo)
	return sin(PI * x / durata) if x < durata else 0.0


func _peso_reazione() -> Dictionary:
	var r: Dictionary = {"orecchie": 0.0, "collo": 0.0, "testa": 0.0, "coda": 0.0, "bocca": 0.0}
	if _reaz == "":
		return r
	var x := _reaz_t / DURATA_REAZIONE
	var w := smoothstep(0.0, 0.15, x) * (1.0 - smoothstep(0.7, 1.0, x))
	var d: Dictionary = REAZIONI[_reaz]
	for key in r:
		r[key] = float(d[key]) * w
	if _reaz == "nitrito":
		r.testa += 0.06 * sin(_reaz_t * 30.0) * w
	return r


func _mescola(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var out := {}
	for key in ["bob", "becc", "collo", "coda", "vento"]:
		out[key] = lerpf(float(a[key]), float(b[key]), w)
	var n := []
	var f := []
	for i in 4:
		n.append((a.nodelli[i] as Vector2).lerp(b.nodelli[i], w))
		f.append(lerpf(float(a.flex[i]), float(b.flex[i]), w))
	out["nodelli"] = n
	out["flex"] = f
	return out


func _aggiorna_posa() -> void:
	if _k.is_empty():
		return
	var kg := float(_k.kg)
	var kx := float(_k.kx)
	var p := Andature.posa(andatura, _fase, kg, kx)
	if _trans < 1.0:
		p = _mescola(Andature.posa(_andatura_prec, _fase_prec, kg, kx), p, smoothstep(0.0, 1.0, _trans))
	var moto := lerpf(1.0 if _in_moto(_andatura_prec) else 0.0, 1.0 if _in_moto(andatura) else 0.0,
		smoothstep(0.0, 1.0, _trans))
	var fermo := 1.0 - moto
	var nodelli: Array = p.nodelli
	var flex: Array = p.flex
	# a riposo: il posteriore lontano scarica il peso (piede in punta), respiro, piccoli movimenti
	nodelli[1] = (nodelli[1] as Vector2) + Vector2(5.0 * kx, -2.5 * kg) * fermo
	flex[1] = float(flex[1]) + 0.4 * fermo
	var bob := float(p.bob) + 0.5 * sin(_t * 1.6) * fermo
	var becc := float(p.becc)
	var collo := float(p.collo) + 0.035 * sin(_t * 0.45) * fermo
	_coda_su = float(p.coda)
	_vento = float(p.vento)
	_coda_frusta = (0.10 * sin(_t * 1.1) + 0.32 * _impulso(_t, 6.7, 1.3, 1.0) * sin(_t * 9.0)) * (0.4 + 0.6 * fermo)
	var ws := 0.0
	var sp := {}
	if _salto_t >= 0.0:
		var u := _salto_t / _salto_durata
		sp = Andature.posa_salto(u)
		ws = smoothstep(0.0, 0.1, u) * (1.0 - smoothstep(0.9, 1.0, u))
		becc = lerpf(becc, float(sp.becc), ws)
		collo = lerpf(collo, float(sp.collo), ws)
		bob *= 1.0 - ws
		_coda_su = maxf(_coda_su, float(sp.coda))
		_vento = maxf(_vento, 0.8 * ws)
	var r := _peso_reazione()
	_coda_su += float(r.coda)
	_bocca = float(r.bocca)
	_orecchie = Vector2(float(r.orecchie) + 0.32 * _impulso(_t, 5.3, 0.6, 0.0) * fermo,
		float(r.orecchie) - 0.35 * _impulso(_t, 7.9, 0.8, 2.0) * fermo)
	if andatura == "galoppo" or andatura == "trotto":
		_orecchie += Vector2(0.15, 0.1)
	_occhio_chiuso = _impulso(_t, 4.1, 0.16, 0.5) > 0.4
	# corpo
	var perno := Forme.nel_corpo(Forme.PERNO_CORPO, _k)
	_tr = Transform2D(becc, Vector2.ZERO)
	_tr.origin = perno - _tr.basis_xform(perno) + Vector2(Forme.SCARTO_X, bob)
	if ws < 0.5:
		# il corpo poggia sulle gambe in appoggio: se una non arriva a terra, il corpo scende un poco
		_tr.origin.y += _discesa_appoggio(nodelli, flex)
	_aggiorna_gambe(nodelli, flex, sp, ws)
	_aggiorna_collo(becc, collo + float(r.collo), float(r.testa))
	if is_inside_tree():
		var s := get_global_transform().get_scale().x
		_lw = clampf(1.15 / maxf(absf(s), 0.05), 1.15, 3.6)


static func _in_moto(a: String) -> bool:
	return Andature.CICLI.has(a)


func _perno_gamba(i: int) -> Vector2:
	## Perno della gamba i (gomito o grassella) nel telaio del corpo.
	var p := Forme.nel_corpo(Forme.GOMITO if i >= 2 else Forme.GRASSELLA, _k)
	if i % 2 == 1:
		p.x -= Forme.SCARTO_LONTANA * float(_k.kx) * 0.6
	return p


func _discesa_appoggio(nodelli: Array, flex: Array) -> float:
	## Di quanto abbassare il corpo perché ogni gamba in appoggio arrivi al suo nodello (al massimo DISCESA_MAX).
	var giu := 0.0
	var kg := float(_k.kg)
	for i in 4:
		if float(flex[i]) > 0.05:
			continue
		var l: Array = Forme.L_ANT if i >= 2 else Forme.L_POST
		var lunga := (float(l[0]) + float(l[1])) * kg * 0.995
		var a: Vector2 = _tr * _perno_gamba(i)
		var b: Vector2 = nodelli[i]
		var dx := absf(b.x - a.x)
		if dx >= lunga:
			continue
		giu = maxf(giu, (b.y - sqrt(lunga * lunga - dx * dx)) - a.y)
	return clampf(giu, 0.0, DISCESA_MAX)


func _aggiorna_gambe(nodelli: Array, flex: Array, sp: Dictionary, ws: float) -> void:
	var kg := float(_k.kg)
	_gambe.clear()
	for i in 4:
		var ant := i >= 2
		var perno_c := _perno_gamba(i)
		var a: Vector2 = _tr * perno_c
		var bersaglio: Vector2 = nodelli[i]
		var fl := float(flex[i])
		if ws > 0.0:
			var rel: Vector2 = sp.ant if ant else sp.post
			bersaglio = bersaglio.lerp(_tr * (perno_c + rel * kg), ws)
			fl = lerpf(fl, float(sp.fa if ant else sp.fp), ws)
		var l: Array = Forme.L_ANT if ant else Forme.L_POST
		var l1 := float(l[0]) * kg
		var l2 := float(l[1]) * kg
		var m := Forme.ik(a, bersaglio, l1, l2, -1.0 if ant else 1.0)
		var f := m + (bersaglio - m).normalized() * l2
		var stinco := (f - m).normalized()
		var lp := Forme.PASTORALE.length() * kg
		var a_terra := Forme.PASTORALE.normalized()
		var relativo := stinco.rotated(-0.381 + fl * (1.25 if ant else 1.0))
		var dir_p := a_terra.slerp(relativo, clampf(fl * 3.0 + ws, 0.0, 1.0))
		var h := f + dir_p * lp
		var rot := dir_p.angle() - a_terra.angle()
		var td := Forme.AVAMBRACCIO_DAVANTI if ant else Forme.GAMBERUOLO_DAVANTI
		var tb := Forme.AVAMBRACCIO_DIETRO if ant else Forme.GAMBERUOLO_DIETRO
		_gambe.append({"a": a, "m": m, "f": f, "h": h, "rot": rot, "ant": ant,
			"td": _tr * Forme.nel_corpo(td, _k), "tb": _tr * Forme.nel_corpo(tb, _k)})


func _aggiorna_collo(becc: float, collo: float, testa_extra: float) -> void:
	var kn := float(_k.kn) * (1.0 + 0.32 * _tb)
	var base: Vector2 = _tr * Forme.nel_corpo(Forme.BASE_COLLO, _k)
	var ang := becc + collo + 1.85 * _tb
	var nuca := base + (Forme.NUCA * kn).rotated(ang)
	var rot := becc + collo * 0.55 + 0.55 * _tb + testa_extra - 0.07
	var kt := float(_k.kt)
	_th = Transform2D(rot, Vector2(kt, kt), 0.0, nuca)
	var w: Vector2 = _tr * _ctrl[Forme.I_GARRESE]
	var petto: Vector2 = _tr * _ctrl[Forme.I_PETTO]
	var gola: Vector2 = _th * Forme.GOLA
	var d := (nuca - w).normalized()
	var su := Vector2(d.y, -d.x)
	var cc := (w + nuca) * 0.5 + su * float(_k.arco) * float(_k.spessore)
	var d2 := (gola - petto).normalized()
	var cs := (petto + gola) * 0.5 + Vector2(-d2.y, d2.x) * 4.0
	_cresta = Forme.curva(w, cc, nuca + su * 1.5, CAMPIONI_COLLO)
	_sotto = Forme.curva(petto, cs, gola, CAMPIONI_COLLO)


# ---------------------------------------------------------------- preparazione

func _prepara_geometria() -> void:
	_ctrl = Forme.controlli_corpo(_k)
	_corpo = Forme.spline_chiusa(_ctrl)
	_profilo = _corpo.slice(0, Forme.I_FINE_PROFILO * Forme.PASSI_SPLINE + 1)
	_dorso = _corpo.slice(0, Forme.I_CODA * Forme.PASSI_SPLINE + 1)
	_testa = Forme.profilo_testa(_k)
	_muscoli = []
	var linee := [
		[Vector2(36, -156), Vector2(50, -130), Vector2(74, -114)],    # spalla (scapola)
		[Vector2(70, -113), Vector2(60, -104), Vector2(54, -97)],     # tricipite verso il gomito
		[Vector2(-44, -150), Vector2(-60, -126), Vector2(-46, -100)], # anca → grassella
		[Vector2(-88, -134), Vector2(-80, -120), Vector2(-84, -106)], # natica
	]
	for l in linee:
		_muscoli.append(Forme.curva(Forme.nel_corpo(l[0], _k), Forme.nel_corpo(l[1], _k), Forme.nel_corpo(l[2], _k), 8))


func _prepara_colori() -> void:
	var r := Rect2(_corpo[0], Vector2.ZERO)
	for p in _corpo:
		r = r.expand(p)
	var y0 := r.position.y
	var y1 := r.end.y
	var base: Color = _c.base
	var luce := base.lerp(_c.luce, 0.8)
	var ombra := base.lerp(_c.ombra, 0.55)
	_corpo_col = Manto.sfumatura(_corpo, luce, ombra, y0, y1)
	_c["y0"] = y0
	_c["y1"] = y1
	for mc in _c.macchie:
		var b: Color = mc.base
		var lb := b.lerp(Manto.BIANCO.lightened(0.5), 0.6) if b == Manto.BIANCO else b.lightened(0.12)
		var ob := Manto.BIANCO_OMBRA if b == Manto.BIANCO else b.darkened(0.25)
		mc["col"] = Manto.sfumatura(mc.poly, lb, b.lerp(ob, 0.6), y0, y1)
	# bande morbide: ombra del ventre, riflesso del dorso
	_bande = []
	var h := y1 - y0
	var ventre := PackedVector2Array([Vector2(r.position.x - 5, y0 + h * 0.62), Vector2(r.end.x + 5, y0 + h * 0.62),
		Vector2(r.end.x + 5, y1 + 5), Vector2(r.position.x - 5, y1 + 5)])
	var dorso := PackedVector2Array([Vector2(r.position.x - 5, y0 - 5), Vector2(r.end.x + 5, y0 - 5),
		Vector2(r.end.x + 5, y0 + h * 0.3), Vector2(r.position.x - 5, y0 + h * 0.3)])
	var oscuro: Color = (_c.ombra as Color).darkened(0.2)
	var chiaro: Color = _c.luce
	for poly in Geometry2D.intersect_polygons(ventre, _corpo):
		_bande.append([poly, Manto.sfumatura(poly, Color(oscuro, 0.0), Color(oscuro, 0.5), y0 + h * 0.62, y1)])
	for poly in Geometry2D.intersect_polygons(dorso, _corpo):
		_bande.append([poly, Manto.sfumatura(poly, Color(chiaro, 0.38), Color(chiaro, 0.0), y0, y0 + h * 0.3)])
	var muso := Forme.macchia(Vector2(37, 51), Vector2(8, 7), RandomNumberGenerator.new(), 14, 0.05)
	_muso = Geometry2D.intersect_polygons(muso, _testa)


func _colore_testa() -> Color:
	var base: Color = _c.base
	var g := float(_c.grigio)
	if g > 0.0:
		return base.darkened(0.25 * (1.0 - g))
	if bool(_c.dun):
		return base.darkened(0.12)
	if String(_c.leopard) == "coperta":
		return _c.corpo
	return base


func _colore_y(y: float) -> Color:
	## Colore del corpo alla quota y (telaio locale ≈ telaio del corpo), con le stesse bande di luce e ombra:
	## collo e testa si raccordano al corpo senza cuciture.
	var base: Color = _c.base
	var y0 := float(_c.y0)
	var h := float(_c.y1) - y0
	var t := clampf((y - y0) / h, 0.0, 1.0)
	var col := base.lerp(_c.luce, 0.8).lerp(base.lerp(_c.ombra, 0.55), t)
	col = col.lerp(_c.luce, 0.38 * clampf(1.0 - t / 0.3, 0.0, 1.0))
	return col.lerp((_c.ombra as Color).darkened(0.2), 0.5 * clampf((t - 0.62) / 0.38, 0.0, 1.0))


func _colori_testa() -> PackedColorArray:
	## Luce dall'alto anche sulla testa (segue la posa), con la base del colore della testa e la ganascia più scura.
	var base: Color = _c.base
	var testa := _colore_testa()
	var out := PackedColorArray()
	for p in _testa:
		var y := (_th * p).y
		var col := _colore_y(y)
		if testa != base:
			col = testa.lerp(col, 0.35)
		out.append(col.darkened(0.12 * clampf((p.y - 20.0) / 38.0, 0.0, 1.0)))
	return out


func _imposta_sporco(v: float) -> void:
	sporco = clampf(v, 0.0, 1.0)
	_fango = []
	if _corpo.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = _seme + 77
	var n := int(round(sporco * SPORCO_MACCHIE))
	var r := Rect2(_corpo[0], Vector2.ZERO)
	for p in _corpo:
		r = r.expand(p)
	var prove := 0
	while _fango.size() < n and prove < 400:
		prove += 1
		if rng.randf() < 0.45:
			_fango.append({"gamba": rng.randi() % 4, "t": rng.randf_range(0.45, 1.0), "r": rng.randf_range(3.0, 5.0),
				"forma": _forma_fango(rng)})
			continue
		var p := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y + r.size.y * 0.4, r.end.y))
		if Geometry2D.is_point_in_polygon(p, _corpo):
			_fango.append({"p": p, "r": rng.randf_range(3.5, 7.5), "forma": _forma_fango(rng)})
	_fango_iniziale = _fango.size()
	queue_redraw()


static func _forma_fango(rng: RandomNumberGenerator) -> PackedVector2Array:
	return Forme.macchia(Vector2.ZERO, Vector2.ONE, rng, 9, 0.28)


func _pos_fango(f: Dictionary) -> Vector2:
	if f.has("p"):
		return _tr * (f.p as Vector2)
	if _gambe.is_empty():
		return Vector2.ZERO
	var g: Dictionary = _gambe[int(f.gamba)]
	var t := float(f.t)
	return (g.m as Vector2).lerp(g.f, t / 0.85) if t < 0.85 else (g.f as Vector2).lerp(g.h, (t - 0.85) / 0.15)


# ---------------------------------------------------------------- disegno

func _flip() -> Transform2D:
	return Transform2D(0.0, Vector2(-1, 1), 0.0, Vector2.ZERO) if guarda_sinistra else Transform2D.IDENTITY


func _draw() -> void:
	if _m.is_empty() or _gambe.is_empty():
		return
	var fl := _flip()
	draw_set_transform_matrix(fl)
	if ombra and not in_salto():
		_disegna_ombra()
	_gamba(1, true)
	_gamba(3, true)
	draw_set_transform_matrix(fl * _tr)
	_disegna_corpo()
	draw_set_transform_matrix(fl)
	_disegna_coda()
	if sella:
		draw_set_transform_matrix(fl * _tr)
		Parti.sella(self, _k)
	draw_set_transform_matrix(fl)
	_disegna_collo()
	_disegna_criniera()
	draw_set_transform_matrix(fl * _th)
	Parti.testa(self, {"testa": _testa, "testa_col": _colori_testa(), "muso": _muso, "c": _c, "k": _k,
		"orecchie": _orecchie, "bocca": _bocca, "occhio_chiuso": _occhio_chiuso, "lw": _lw, "t": _t,
		"vento": _vento, "briglia": briglia, "col_testa": _colore_testa()})
	draw_set_transform_matrix(fl)
	_gamba(0, false)
	_gamba(2, false)
	if briglia:
		Parti.redini(self, _th * Forme.MORSO, _tr * Forme.nel_corpo(Vector2(32, -160), _k))
	_disegna_fango(fl)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _gamba(i: int, lontana: bool) -> void:
	var g: Dictionary = _gambe[i]
	var cima := _colore_y(((g.td as Vector2) + (g.tb as Vector2)).y * 0.5)
	Parti.gamba(self, g, _c.gambe[i], _c, _k, _lw, lontana, cima)


func _disegna_ombra() -> void:
	var kx := float(_k.kx)
	draw_set_transform(Vector2(-4 * kx, 0), 0.0, Vector2(92.0 * kx, 7.0))
	draw_circle(Vector2.ZERO, 1.0, Color(0.12, 0.09, 0.05, 0.16))
	draw_set_transform(Vector2(-4 * kx, 0), 0.0, Vector2(70.0 * kx, 4.5))
	draw_circle(Vector2.ZERO, 1.0, Color(0.12, 0.09, 0.05, 0.12))
	draw_set_transform_matrix(_flip())


func _disegna_corpo() -> void:
	draw_polygon(_corpo, _corpo_col)
	for mc in _c.macchie:
		draw_polygon(mc.poly, mc.col)
	for pt in _c.puntini:
		draw_circle(pt[0], pt[1], pt[2])
	for b in _bande:
		draw_polygon(b[0], b[1])
	if bool(_c.dun):
		draw_polyline(Forme.scosta(_dorso, -2.4), _c.riga, 3.4 * float(_k.ky), true)
	var ombra_linea: Color = Color(_c.ombra, 0.22)
	for l in _muscoli:
		draw_polyline(l, ombra_linea, 1.3 * _lw, true)
	draw_polyline(Forme.scosta(_dorso.slice(2, _dorso.size() - 4), -4.0), Color(_c.luce, 0.3), 3.0, true)
	draw_polyline(_profilo, _c.contorno, _lw, true)


func _disegna_collo() -> void:
	var n := _cresta.size()
	var pomelli := float(_c.get("pomelli_forza", 0.0))
	for i in n - 1:
		var q := PackedVector2Array([_sotto[i], _sotto[i + 1], _cresta[i + 1], _cresta[i]])
		var cs := PackedColorArray([_colore_y(q[0].y), _colore_y(q[1].y),
			_colore_y(q[2].y), _colore_y(q[3].y)])
		draw_primitive(q, cs, PackedVector2Array())
	var bianco := float(_c.collo_bianco)
	if bianco > 0.0:
		var k := int(ceil(bianco * (n - 1)))
		for i in mini(k, n - 1):
			var s0 := 0.85 + 0.1 * sin(i * 1.7)
			var q := PackedVector2Array([_sotto[i], _sotto[i + 1], _sotto[i + 1].lerp(_cresta[i + 1], s0 * (0.6 if i + 1 >= k else 1.0)),
				_sotto[i].lerp(_cresta[i], s0)])
			draw_primitive(q, PackedColorArray([Manto.BIANCO_OMBRA, Manto.BIANCO_OMBRA, Manto.BIANCO, Manto.BIANCO]),
				PackedVector2Array())
	for pt in _c.collo_puntini:
		draw_circle(_punto_collo(float(pt[0]), float(pt[1])), float(pt[2]) * float(_k.ky), pt[3])
	if pomelli > 0.0:
		var chiaro: Color = (_c.corpo as Color).lerp(Manto.BIANCO, 0.55)
		chiaro.a = 0.4 * pomelli
		for i in 7:
			draw_circle(_punto_collo(0.12 + i * 0.1, 0.3 + 0.35 * float(i % 2)), 4.0 * float(_k.ky), chiaro)
	# solco della giugulare
	var giug := PackedVector2Array()
	for i in range(2, n - 2):
		giug.append(_sotto[i].lerp(_cresta[i], 0.22))
	draw_polyline(giug, Color(_c.ombra, 0.3), 1.2 * _lw, true)
	draw_polyline(_cresta, _c.contorno, _lw, true)
	draw_polyline(_sotto, _c.contorno, _lw, true)


func _punto_collo(t: float, s: float) -> Vector2:
	var f := t * (_cresta.size() - 1)
	var i := clampi(int(f), 0, _cresta.size() - 2)
	var u := f - i
	var a := _sotto[i].lerp(_sotto[i + 1], u)
	var b := _cresta[i].lerp(_cresta[i + 1], u)
	return a.lerp(b, s)


func _disegna_criniera() -> void:
	var n := _cresta.size()
	var crini: Color = _c.crini
	var scuro: Color = _c.crini_scuro
	var luce: Color = _c.crini_luce
	var puledro := bool(_k.puledro)
	var lunga := 15.0 * float(_k.kn) if not puledro else 0.0
	var tops := PackedVector2Array()
	var bots := PackedVector2Array()
	for i in n:
		var a := _cresta[maxi(i - 1, 0)]
		var b := _cresta[mini(i + 1, n - 1)]
		var t := (b - a).normalized()
		var su := Vector2(t.y, -t.x)
		var u := float(i) / (n - 1)
		if puledro:
			tops.append(_cresta[i] + su * (6.5 + 1.2 * sin(i * 2.3)) * float(_k.ky) / 0.7)
			bots.append(_cresta[i] - su * 1.5)
			continue
		var l := lunga * (0.35 + 0.65 * sin(PI * clampf(u * 1.15, 0.0, 1.0))) * (1.0 + 0.09 * sin(i * 1.9 + 0.5))
		var onda := sin(_t * (3.0 + 5.0 * _vento) - i * 0.8) * (1.0 + 3.0 * _vento)
		tops.append(_cresta[i] + su * 2.5)
		bots.append(_cresta[i] - su * l - t * (onda + 7.0 * _vento))
	for i in n - 1:
		var q := PackedVector2Array([tops[i], tops[i + 1], bots[i + 1], bots[i]])
		draw_primitive(q, PackedColorArray([luce, luce, crini, crini]), PackedVector2Array())
	if puledro:
		draw_polyline(tops, scuro, 1.0 * _lw, true)
		return
	for i in range(1, n - 1, 2):
		draw_line(tops[i].lerp(bots[i], 0.2), bots[i], Color(scuro, 0.55), 1.1 * _lw, true)
	draw_polyline(tops, Color(scuro, 0.8), 1.0 * _lw, true)
	draw_polyline(bots, Color(scuro, 0.6), 1.0 * _lw, true)


func _disegna_coda() -> void:
	var kx := float(_k.kx)
	var puledro := bool(_k.puledro)
	var radice: Vector2 = _tr * (_ctrl[Forme.I_CODA] + Vector2(-1.0, 5.0) * kx)
	var su := clampf(_coda_su, -0.2, 1.0)
	var dock := radice + Vector2(-11, 12).rotated(-su * 0.7) * kx
	var lung := (0.58 if puledro else 1.0) * lerpf(0.75, 1.0, float(_k.crescita))
	var giu := Vector2(-6, 80) * lung
	var alta := Vector2(-74, 26) * lung
	var punta := dock + giu.lerp(alta, su).rotated(_coda_frusta)
	var ctrl := dock + Vector2(-12, 28).lerp(Vector2(-36, 0), su) * lung
	var n := 14
	var larg := (16.0 if not puledro else 24.0) * lung
	var sx := PackedVector2Array()
	var dx := PackedVector2Array()
	var centro := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		var p := Forme.bezier(dock, ctrl, punta, t)
		var p2 := Forme.bezier(dock, ctrl, punta, minf(t + 0.05, 1.0)) - Forme.bezier(dock, ctrl, punta, maxf(t - 0.05, 0.0))
		var nrm := p2.normalized().orthogonal()
		p += nrm * sin(t * 6.0 - _t * (2.5 + 4.0 * _vento)) * t * (2.0 + 3.0 * _vento)
		var w := (4.0 + larg * sin(PI * pow(t, 0.75))) * (1.0 - 0.65 * pow(t, 3.0))
		centro.append(p)
		sx.append(p + nrm * w * 0.5)
		dx.append(p - nrm * w * 0.5)
	var crini: Color = _c.crini
	var scuro: Color = _c.crini_scuro
	for i in n:
		var q := PackedVector2Array([sx[i], sx[i + 1], dx[i + 1], dx[i]])
		var c0 := crini.lerp(scuro, float(i) / n * 0.5)
		var c1 := crini.lerp(scuro, float(i + 1) / n * 0.5)
		draw_primitive(q, PackedColorArray([c0, c1, c1, c0]), PackedVector2Array())
	draw_primitive(PackedVector2Array([radice + Vector2(2, -3) * kx, radice + Vector2(-3, 4) * kx, sx[1], dx[1]]),
		PackedColorArray([crini, crini, crini, crini]), PackedVector2Array())
	draw_polyline(Forme.scosta(centro, 2.5), Color(_c.crini_luce, 0.6), 1.0 * _lw, true)
	draw_polyline(Forme.scosta(centro, -3.0), Color(scuro, 0.6), 1.0 * _lw, true)
	draw_polyline(sx, Color(scuro, 0.8), 1.0 * _lw, true)
	draw_polyline(dx, Color(scuro, 0.8), 1.0 * _lw, true)


func _disegna_fango(fl: Transform2D) -> void:
	for f in _fango:
		var r := float(f.r)
		var c := _pos_fango(f)
		var pts := PackedVector2Array()
		for p in f.forma:
			pts.append(c + (p as Vector2) * r)
		draw_set_transform_matrix(fl)
		draw_colored_polygon(pts, FANGO)
		draw_circle(c + Vector2(-r * 0.3, -r * 0.3), r * 0.25, Color(0.5, 0.4, 0.28, 0.6))
