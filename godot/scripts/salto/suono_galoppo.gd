class_name SaltoSuono
extends AudioStreamPlayer
## Il battito del galoppo e la conta delle falcate, sintetizzati (niente file audio): un tonfo sordo a ogni falcata,
## un "toc" di legno sui battiti della conta (più acuto sull'"1"). Facoltativo: senza scheda audio non fa nulla.

const FREQ_CAMPIONI := 22050.0
const TONFO_HZ := 70.0
const TONFO_DURATA := 0.11
const TOC_HZ := [0.0, 1250.0, 880.0, 880.0]   ## per battito 1, 2, 3
const TOC_DURATA := 0.07
const VOLUME := 0.5

var _colpi: Array = []           ## [{t: secondi dall'inizio, hz, durata, forza}]
var _rumore := RandomNumberGenerator.new()


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return   # prove automatiche: niente audio (e niente flusso lasciato aperto all'uscita)
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = FREQ_CAMPIONI
	gen.buffer_length = 0.12
	stream = gen
	volume_db = -6.0
	play()


func _exit_tree() -> void:
	stop()


func zoccoli(forza: float = 1.0) -> void:
	_colpi.append({"t": 0.0, "hz": TONFO_HZ, "durata": TONFO_DURATA, "forza": forza * 0.8, "rumore": 0.35})


func conta(n: int) -> void:
	zoccoli(1.0)
	_colpi.append({"t": 0.0, "hz": float(TOC_HZ[clampi(n, 1, 3)]), "durata": TOC_DURATA, "forza": 0.55, "rumore": 0.0})


func _process(_delta: float) -> void:
	var playback := get_stream_playback() as AudioStreamGeneratorPlayback if playing else null
	if playback == null:
		return
	var n := playback.get_frames_available()
	var passo := 1.0 / FREQ_CAMPIONI
	for i in n:
		var v := 0.0
		for c in _colpi:
			var t := float(c.t)
			if t < float(c.durata):
				var inviluppo := exp(-t / float(c.durata) * 4.0)
				var onda := sin(TAU * float(c.hz) * t) * (1.0 - float(c.rumore)) + _rumore.randf_range(-1.0, 1.0) * float(c.rumore)
				v += onda * inviluppo * float(c.forza)
			c.t = t + passo
		v = clampf(v * VOLUME, -1.0, 1.0)
		playback.push_frame(Vector2(v, v))
	_colpi = _colpi.filter(func(c): return float(c.t) < float(c.durata))
