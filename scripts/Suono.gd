extends AudioStreamPlayer
## L'audio della web app (WebAudio in story.js). 0.13.3: durante il gioco non si sintetizza niente nel thread principale.
## - tone() e noise(): stessi inviluppi esponenziali di prima, resi in un thread la prima volta che servono (quelli di sfx() all'avvio)
##   e poi riusati; li suona questo nodo con AudioStreamPolyphonic.
## - vento, brusio, motori e suoni continui dell'intro: registrazioni in loop (assets/suoni, fatte da tools/suoni.gd); qui cambiano solo
##   volume e pitch_scale.
## Volume generale 0,55 come il web.

const RATE := 22050
const GEN := .55
const DIV := {vento = 2.0, brusio = 1.8, motore = 2.0, aereo = 2.0, elicottero = 2.0, intro_vento = 1.0, tumbu = .21, quadra = 1.0, accordo = .36}  # come in tools/suoni.gd
var muto := false
## suoni continui dell'intro (iaStart della web app): vento, tumbu (bordone) e melodia delle launeddas
var intro_on := false
var i_wind := 0.0
var i_wind_t := 0.0
var i_bord := 0.0
var i_bord_t := 0.0
var i_bord_k := .8
var i_mel := 440.0
var i_mel2 := 659.3
var i_lp := 16000.0
var _t := 0.0
## tre canali come il web 0.26 (BUS in story.js): m musica, s effetti, v voci; volumi già moltiplicati per sì/no
var canali := {m = .7, s = .8, v = .8}
## ambiente continuo di audio.js (canale effetti): vento, brusio della città, motore del veicolo (eng_k = quale registrazione, f1 = giri)
var amb := {wind = 0.0, wind_t = 0.0, wind_f = 300.0, hum = 0.0, hum_t = 0.0, eng = 0.0, eng_t = 0.0, eng_k = "motore", f1 = 38.0}
const MOT_F := {motore = 38.0, aereo = 70.0, elicottero = 32.0}  # f1 della registrazione
var _loop := {}  # nome -> AudioStreamPlayer
## musica (file in assets/musica, resi da scripts/Musica.gd) sul suo bus con il passa-basso per i locali visti da fuori
var mus: AudioStreamPlayer
var mus_st := ""; var mus_vol := 0.0; var mus_t := 0.0; var _mus_lp: AudioEffectLowPassFilter
var _int_lp: AudioEffectLowPassFilter

var _pb: AudioStreamPlaybackPolyphonic
var _pronti := {}   # chiave -> AudioStreamWAV (null = in preparazione)
var _lavori := {}   # chiave -> lavoro nel thread
var _coda: Array = []  # [istante in ms, chiave, volume]: ritardi e suoni non ancora pronti
var _solo_prepara := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var ps := AudioStreamPolyphonic.new(); ps.polyphony = 64; stream = ps; play(); _pb = get_stream_playback()
	_mus_lp = _bus("Musica", "Master", 18000)
	_int_lp = _bus("Intro", "Master", 16000)
	_bus("Launeddas", "Intro", 2200)
	mus = AudioStreamPlayer.new(); mus.bus = "Musica"; mus.volume_linear = 0; add_child(mus)
	for n in [["vento", "Master"], ["brusio", "Master"], ["acqua", "Master"], ["motore", "Master"], ["intro_vento", "Intro"], ["tumbu", "Launeddas"], ["quadra", "Launeddas"], ["quadra2", "Launeddas"]]:
		var p := AudioStreamPlayer.new(); p.bus = n[1]; p.stream = _file(n[0].trim_suffix("2")); add_child(p); _loop[n[0]] = p
	for n in ["stacco", "atterra_asfalto", "atterra_pietra", "atterra_erba"]: _effetti[n] = _file(n)
	_solo_prepara = true
	for k in ["drum", "big", "slashbig", "swing", "slash", "hit", "down", "hurt", "tick", "grunt", "door", "pick", "sparo_revolver", "sparo_doppietta", "ricarica", "scatto"]: G.sfx(k)
	for f in [523, 659, 784, 1046]: tone(f, .4, "triangle", .25)
	for d in [[.05, .05, 500], [.05, .07, 1500]]: noise(d[0], d[1], d[2], 0, 1.2)
	_solo_prepara = false
func _exit_tree() -> void:
	for id in _lavori.values(): WorkerThreadPool.wait_for_task_completion(id)
	_lavori.clear()
func _file(n: String) -> AudioStream: return load("res://assets/suoni/%s.wav" % n)
func _bus(nome: String, verso: String, taglio: float) -> AudioEffectLowPassFilter:
	var i := AudioServer.get_bus_index(nome)
	if i < 0: i = AudioServer.bus_count; AudioServer.add_bus(i); AudioServer.set_bus_name(i, nome); AudioServer.add_bus_effect(i, AudioEffectLowPassFilter.new())
	AudioServer.set_bus_send(i, verso)
	var lp: AudioEffectLowPassFilter = AudioServer.get_bus_effect(i, 0); lp.cutoff_hz = taglio; return lp
## musica(stile, volume, passa-basso): come musTick, con la salita/discesa di 0,3 s del web
func musica(st: String, vol: float, lp: float) -> void:
	if muto: vol = 0
	if st != mus_st:
		mus_st = st; mus_vol = 0.0
		if st == "": mus.stop()
		else: mus.stream = load("res://assets/musica/%s.wav" % st); mus.play(randf() * mus.stream.get_length() * (0.0 if st == "menu" else .9))
	mus_t = vol * canali.m
	_mus_lp.cutoff_hz = lp

func tone(f: float, d: float, tipo := "sine", vol := .3, slide := 0.0, ritardo := 0.0, canale := "s", lp := 0.0) -> void:
	_suona([0, f, slide if slide > 0 else f, d, vol if vol < .1 else snappedf(vol, .05), tipo, lp], vol * canali[canale], ritardo)
func noise(d: float, vol := .3, freq := 1200.0, ritardo := 0.0, q := 1.0) -> void:
	# i rumori corti che si ripetono (passi) hanno quattro versioni
	_suona([1, d, vol if vol < .1 else snappedf(vol, .05), freq, q, randi() % 4 if d < .1 and not _solo_prepara else 0], vol * canali.s, ritardo)
func _suona(k: Array, vol: float, ritardo: float) -> void:
	if not _pronti.has(k):
		G.ev("suono nuovo"); _pronti[k] = null; _lavori[k] = WorkerThreadPool.add_task(_rendi.bind(k), true)
	if _solo_prepara or muto or vol < .0002: return
	if ritardo <= 0 and _pronti[k]: _pb.play_stream(_pronti[k], 0, linear_to_db(vol * GEN))
	else: _coda.append([Time.get_ticks_msec() + ritardo * 1000, k, vol])
## 0.13.4: registrazioni corte (spinta e atterraggio), già in memoria
var _effetti := {}
func effetto(n: String, vol: float) -> void:
	if not muto: _pb.play_stream(_effetti[n], 0, linear_to_db(maxf(.001, vol * canali.s * GEN)), randf_range(.94, 1.06))
## accordo della fine dell'intro (nove secondi, otto voci: file)
func accordo() -> void:
	if not muto: _pb.play_stream(_file("accordo"), 0, linear_to_db(DIV.accordo * canali.s * GEN))

## nel thread: il suono intero a volume pieno (il volume si dà quando si suona)
func _rendi(k: Array) -> void:
	var dt := 1.0 / RATE; var d: float = k[3] if k[0] == 0 else k[1]; var vol: float = k[4] if k[0] == 0 else k[2]
	var n := int((d + .02) * RATE); var pk := PackedByteArray(); pk.resize(n * 2)
	var giu := pow(minf(1, .001 / vol), dt / d); var g := 1.0; var y := 0.0
	if k[0] == 0:
		var f: float = k[1]; var su := pow(float(k[2]) / f, dt / d); var p := 0.0; var y0 := 0.0; var tipo: String = k[5]
		var lp := 1.0 - exp(-TAU * float(k[6]) / RATE) if k[6] > 0 else 0.0
		for i in n:
			p = fmod(p + f * dt, 1.0)
			match tipo:
				"square": y = 1.0 if p < 0.5 else -1.0
				"sawtooth": y = 2.0 * p - 1.0
				"triangle": y = 1.0 - 4.0 * absf(p - 0.5)
				_: y = sin(TAU * p)
			if lp > 0: y0 += (y - y0) * lp; y = y0
			pk.encode_s16(i * 2, int(y * g * 32767))
			if i * dt < d: g *= giu; f *= su
	else:
		var r := RandomNumberGenerator.new(); r.seed = int(k[5]) + 7
		var w0 := TAU * float(k[3]) / RATE; var al := sin(w0) / (2.0 * float(k[4])); var a0 := 1 + al
		var b := al / a0; var a1 := -2 * cos(w0) / a0; var a2 := (1 - al) / a0; var x1 := 0.0; var x2 := 0.0; var y1 := 0.0; var y2 := 0.0
		for i in n:
			var x0 := r.randf() * 2.0 - 1.0
			y = b * x0 - b * x2 - a1 * y1 - a2 * y2; x2 = x1; x1 = x0; y2 = y1; y1 = y
			pk.encode_s16(i * 2, int(clampf(y * g, -1, 1) * 32767))
			if i * dt < d: g *= giu
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = RATE; w.data = pk
	_pronto.call_deferred(k, w)
func _pronto(k: Array, w: AudioStreamWAV) -> void:
	if _lavori.has(k): WorkerThreadPool.wait_for_task_completion(_lavori[k]); _lavori.erase(k)
	_pronti[k] = w

## musica e suoni ovattati (fumo, notte.js): passa-basso a 650 Hz sull'uscita
func ovattato(on: bool) -> void:
	var b := AudioServer.get_bus_index("Master")
	if on and AudioServer.get_bus_effect_count(b) == 0:
		var lp := AudioEffectLowPassFilter.new(); lp.cutoff_hz = 650; AudioServer.add_bus_effect(b, lp)
	elif not on:
		while AudioServer.get_bus_effect_count(b) > 0: AudioServer.remove_bus_effect(b, 0)

func _process(dt: float) -> void:
	if G.prove.has("audio"): return
	var t0 := Time.get_ticks_usec()
	mus_vol += (mus_t - mus_vol) * minf(1, dt / .3); mus.volume_linear = mus_vol * GEN
	if _coda.size():
		var ora := Time.get_ticks_msec()
		for i in range(_coda.size() - 1, -1, -1):
			var q: Array = _coda[i]
			if q[0] <= ora and _pronti[q[1]]:
				_coda.remove_at(i)
				if ora - q[0] < 400: _pb.play_stream(_pronti[q[1]], 0, linear_to_db(q[2] * GEN))  # arrivato troppo tardi: si lascia perdere
	var A: Dictionary = amb; var s: float = canali.s * GEN * (0.0 if muto else 1.0)
	A.wind += (A.wind_t - A.wind) * minf(1, dt / .8); A.hum += (A.hum_t - A.hum) * minf(1, dt); A.eng += (A.eng_t - A.eng) * minf(1, dt / .15)
	# il passa-basso del vento che si sposta = la registrazione più veloce o più lenta (la radice tiene l'energia di prima)
	var vf: float = A.wind_f / 300.0
	_continuo("vento", A.wind * sqrt(vf) * s, vf); _continuo("brusio", A.hum * s, 1)
	_continuo("acqua", A.get("acqua", 0.0) * s, 1)
	if A.eng > .0003 or A.eng_t > 0:
		var m: AudioStreamPlayer = _loop.motore; var k: String = A.eng_k
		if m.get_meta("k", "motore") != k: m.stream = _file(k); m.set_meta("k", k)
		_continuo("motore", A.eng * s, A.f1 / MOT_F[k])
	elif _loop.motore.playing: _loop.motore.stop()
	if intro_on or i_wind > .0005 or i_bord > .0005:
		_t += dt; var m: float = canali.m * GEN * (0.0 if muto else 1.0); _int_lp.cutoff_hz = i_lp
		i_wind += (i_wind_t - i_wind) * minf(1, dt / .6); i_bord += (i_bord_t - i_bord) * minf(1, dt / i_bord_k)
		_continuo("intro_vento", i_wind * m, 1); _continuo("tumbu", i_bord * m, 1)
		# mancosa (melodia, vibrato 5,2 Hz) e mancosedda
		_continuo("quadra", i_bord * m * .07 / .9, (i_mel + 3.0 * sin(TAU * 5.2 * _t)) / 440); _continuo("quadra2", i_bord * m * .035 / .9, i_mel2 / 440)
	elif _loop.tumbu.playing or _loop.intro_vento.playing:
		for k in ["intro_vento", "tumbu", "quadra", "quadra2"]: _loop[k].stop()
	G.pp["audio"] = G.pp.get("audio", 0) + Time.get_ticks_usec() - t0  # nel profilo di DebugShot
func _continuo(n: String, vol: float, giri: float) -> void:
	var p: AudioStreamPlayer = _loop[n]
	if vol < .0002:
		if p.playing: p.stop()
		return
	p.volume_linear = vol * DIV.get(p.get_meta("k", n), 1.0); p.pitch_scale = maxf(.05, giri)
	if not p.playing: p.play()
