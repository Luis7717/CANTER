class_name BotPasseggiata
extends RefCounted
## Solo prove (--bot, --triangoli): guida automatica della passeggiata per le foto e le prove headless.
## Cammina, raccoglie gli oggetti a portata, salta i tronchi, sceglie il ramo (--ramo), fotografa i panorami e
## accarezza il collo quando il cavallo si spaventa. `p` è la schermata passeggiata.

const RITARDO_CAREZZA := 0.9   ## secondi: aspetta un attimo prima della carezza (si vede il segnale nelle foto)
const DURATA_CAREZZA := 0.45


static func guida(p: Variant, delta: float) -> void:
	var size: Vector2 = p.size
	var voglio := String(p._prova.get("andatura", "trotto"))
	for ev in p._eventi:
		if bool(ev.get("fatto", false)):
			continue
		var d: float = p._distanza(ev)
		match String(ev.tipo):
			"ramo", "spavento":
				if d < 18.0:
					voglio = "passo"
			"selvatico":
				if d < 30.0:
					voglio = "passo"
			"tronco":
				if d < 9.0 and d > 2.5 and not bool(ev.get("saltato", false)):
					p._tocco(Vector2(size.x * 0.5, size.y * 0.3))
			"mela", "carota", "ferro", "fiore":
				var sp: Vector2 = p._schermo_oggetto(ev)
				if sp.x > -1.0 and d < 5.0:
					p._tocco(sp)
	if not p._selv.is_empty() and String(p._selv.stato.esito) == "":
		voglio = "passo"
	if not p._bivio.is_empty() and float(p._distanza(p._bivio)) < 20.0:
		p._scegli_ramo(p._bivio, clampi(int(p._prova.get("ramo", "0")), 0, 1))
	if not p._panorama.is_empty():
		p._fotografa()
	if p._paura_attiva():
		_accarezza(p, delta)
	if voglio != String(p._andatura) and float(p._spavento) <= 0.0:
		p._imposta_andatura(voglio)


static func _accarezza(p: Variant, delta: float) -> void:
	## Scorre il dito sul collo, dall'alto in basso, come farebbe una persona.
	p._bot_carezza = float(p._bot_carezza) + delta
	var t: float = p._bot_carezza
	if t < RITARDO_CAREZZA:
		return
	var z := Spaventi.zona(p.size)
	var f := clampf((t - RITARDO_CAREZZA) / DURATA_CAREZZA, 0.0, 1.0)
	var punto := Vector2(z.get_center().x + sin(f * 6.0) * 10.0, lerpf(z.position.y + z.size.y * 0.15, z.end.y - z.size.y * 0.1, f))
	if p._dito.is_empty():
		p._dito_giu(punto)
	else:
		p._dito_muove(punto)


static func stampa_triangoli(p: Variant) -> void:
	## Triangoli disegnati nel 3D (vista + ombre), ogni mezzo secondo.
	var tempo: float = p._tempo
	if int(tempo * 2.0) == int((tempo - p.get_process_delta_time()) * 2.0):
		return
	var rid: RID = p._vp.get_viewport_rid()
	var vista := RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
		RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
	var ombre := RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW,
		RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
	print("TRIANGOLI %s %.0fm vista %d ombre %d" % [p._sid, float(p._dist), vista, ombre])
