extends RefCounted
## Cicli delle andature e del salto per CavalloVista (si carica con preload).
##
## Gambe: 0 posteriore vicino, 1 posteriore lontano, 2 anteriore vicino, 3 anteriore lontano (il lato vicino è il
## sinistro del cavallo, quello che si vede quando guarda a destra).
## Per ogni gamba il ciclo dice dove sta il nodello: in appoggio scorre all'indietro a terra, in sospensione torna
## avanti sollevato. Le "fasi" sono gli istanti (0..1) in cui ogni piede tocca terra.
##   passo   4 tempi laterali: post. sx, ant. sx, post. dx, ant. dx
##   trotto  2 tempi per diagonali (post. sx + ant. dx, poi post. dx + ant. sx) con breve sospensione
##   galoppo 3 tempi + sospensione, galoppo sinistro: post. dx; post. sx + ant. dx insieme; ant. sx (guida)

const CICLI := {
	"passo": {"freq": 0.95, "corsa": 50.0, "appoggio": 0.62, "fasi": [0.0, 0.5, 0.25, 0.75],
		"alza_ant": 15.0, "alza_post": 11.0},
	"trotto": {"freq": 1.45, "corsa": 64.0, "appoggio": 0.42, "fasi": [0.0, 0.5, 0.5, 0.0],
		"alza_ant": 30.0, "alza_post": 22.0},
	"galoppo": {"freq": 1.75, "corsa": 86.0, "appoggio": 0.34, "fasi": [0.14, 0.0, 0.30, 0.14],
		"alza_ant": 38.0, "alza_post": 28.0},
}

## Fotogrammi chiave del salto: u (0..1 della durata), beccheggio del corpo, collo, nodelli rispetto ai perni
## (gomito per gli anteriori, grassella per i posteriori), flessione dei pastorali.
const SALTO := [
	{"u": 0.0, "becc": 0.0, "collo": 0.0, "ant": Vector2(2, 82), "post": Vector2(-18, 89), "fa": 0.0, "fp": 0.0},
	{"u": 0.14, "becc": -0.30, "collo": -0.10, "ant": Vector2(12, 10), "post": Vector2(-34, 82), "fa": 1.0, "fp": 0.1},
	{"u": 0.42, "becc": -0.04, "collo": 0.30, "ant": Vector2(14, 12), "post": Vector2(6, 52), "fa": 1.0, "fp": 1.0},
	{"u": 0.66, "becc": 0.20, "collo": 0.18, "ant": Vector2(30, 66), "post": Vector2(4, 44), "fa": 0.3, "fp": 1.0},
	{"u": 0.86, "becc": 0.10, "collo": 0.04, "ant": Vector2(18, 80), "post": Vector2(-6, 66), "fa": 0.0, "fp": 0.5},
	{"u": 1.0, "becc": 0.0, "collo": 0.0, "ant": Vector2(2, 82), "post": Vector2(-18, 89), "fa": 0.0, "fp": 0.0},
]


static func frequenza(andatura: String) -> float:
	return float(CICLI.get(andatura, {"freq": 0.0}).freq)


static func velocita_suolo(andatura: String) -> float:
	## Velocità a cui il terreno deve scorrere (px/s a scala 1) perché gli zoccoli in appoggio non scivolino.
	if not CICLI.has(andatura):
		return 0.0
	var c: Dictionary = CICLI[andatura]
	return float(c.corsa) / float(c.appoggio) * float(c.freq)


static func posa(andatura: String, fase: float, kg: float, kx: float) -> Dictionary:
	## Posa di un'andatura alla fase 0..1: nodelli (telaio locale, a terra), flessioni, moto del corpo.
	var nodelli := []
	var flex := []
	var c: Dictionary = CICLI.get(andatura, {})
	for i in 4:
		var riposo := nodello_riposo(i, kg, kx)
		if c.is_empty():
			nodelli.append(riposo)
			flex.append(0.0)
			continue
		var u := fposmod(fase - float(c.fasi[i]), 1.0)
		var d: float = float(c.appoggio)
		var corsa: float = float(c.corsa) * kx
		var alza: float = float(c.alza_ant if i >= 2 else c.alza_post) * kg
		var dx: float
		var su := 0.0
		var f := 0.0
		if u < d:
			dx = corsa * (0.5 - u / d)
		else:
			var w := (u - d) / (1.0 - d)
			dx = corsa * (smoothstep(0.0, 1.0, w) - 0.5)
			su = alza * sin(PI * w)
			f = sin(PI * minf(w * 1.25, 1.0))
		nodelli.append(riposo + Vector2(dx, -su))
		flex.append(f)
	var corpo := _moto_corpo(andatura, fase)
	corpo["nodelli"] = nodelli
	corpo["flex"] = flex
	return corpo


static func nodello_riposo(i: int, kg: float, kx: float) -> Vector2:
	var x: float = float(NODELLO_X[i]) * kx
	return Vector2(x, -15.0 * kg)


const NODELLO_X := [-78.0, -71.0, 48.0, 41.0]


static func _moto_corpo(andatura: String, fase: float) -> Dictionary:
	## Rimbalzo (px, + = giù), beccheggio (rad, + = davanti giù), collo (rad, + = giù), coda alzata, vento nei crini.
	var a := TAU * fase
	match andatura:
		"passo":
			return {"bob": 1.2 * sin(2.0 * a), "becc": 0.0, "collo": 0.07 * sin(2.0 * a + 1.2), "coda": 0.1, "vento": 0.2}
		"trotto":
			return {"bob": 2.6 * cos(2.0 * (a - TAU * 0.21)), "becc": 0.0, "collo": 0.02 * sin(2.0 * a),
				"coda": 0.35, "vento": 0.5}
		"galoppo":
			return {"bob": 3.5 * sin(a - TAU * 0.35), "becc": 0.075 * sin(a - TAU * 0.05),
				"collo": 0.13 * sin(a + TAU * 0.15), "coda": 0.5 + 0.08 * sin(a), "vento": 1.0}
	return {"bob": 0.0, "becc": 0.0, "collo": 0.0, "coda": 0.0, "vento": 0.0}


static func posa_salto(u: float) -> Dictionary:
	## Posa del salto (u = 0..1 della durata): nodelli relativi ai perni nel telaio del corpo (misure dell'adulto).
	u = clampf(u, 0.0, 1.0)
	var k := 0
	while k < SALTO.size() - 2 and u > float(SALTO[k + 1].u):
		k += 1
	var a: Dictionary = SALTO[k]
	var b: Dictionary = SALTO[k + 1]
	var t := smoothstep(float(a.u), float(b.u), u)
	return {
		"becc": lerpf(a.becc, b.becc, t),
		"collo": lerpf(a.collo, b.collo, t),
		"ant": (a.ant as Vector2).lerp(b.ant, t),
		"post": (a.post as Vector2).lerp(b.post, t),
		"fa": lerpf(a.fa, b.fa, t),
		"fp": lerpf(a.fp, b.fp, t),
		"coda": 0.6 * sin(PI * u),
	}
