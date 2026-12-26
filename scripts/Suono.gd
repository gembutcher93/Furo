extends AudioStreamPlayer
## L'audio sintetizzato della web app (WebAudio in story.js) rifatto con AudioStreamGenerator:
## tone(f, durata, forma, volume, slide) e noise(durata, volume, frequenza del passa-banda), stessi inviluppi esponenziali,
## volume generale 0,55 e il bordone del menu (55, 82,4 e 110,1 Hz con passa-basso a 420 Hz).

const RATE := 22050.0
var voci: Array = []
var muto := false
var _pb: AudioStreamGeneratorPlayback
var drone_g := 0.0
var drone_target := 0.0
var drone_vel := 0.0
var drone_ph := [0.0, 0.0, 0.0]
var drone_lp := [0.0, 0.0, 0.0, 0.0]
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
var _ph := [0.0, 0.0, 0.0, 0.0, 0.0]
var _bp := [0.0, 0.0, 0.0, 0.0]
var _lpb := [0.0, 0.0]
var _lpm := 0.0
var _t := 0.0
## tre canali come il web 0.26 (BUS in story.js): m musica, s effetti, v voci; volumi già moltiplicati per sì/no
var canali := {m = .7, s = .8, v = .8}
## ambiente continuo di audio.js (canale effetti): vento, brusio della città, motore del veicolo
var amb := {wind = 0.0, wind_t = 0.0, wind_f = 380.0, hum = 0.0, hum_t = 0.0, eng = 0.0, eng_t = 0.0, f1 = 38.0, f2 = 19.0, efl = 320.0}
var _aw := [0.0, 0.0, 0.0, 0.0]; var _ae := [0.0, 0.0, 0.0]
## musica (file in assets/musica, resi da scripts/Musica.gd) sul suo bus con il passa-basso per i locali visti da fuori
var mus: AudioStreamPlayer
var mus_st := ""; var mus_vol := 0.0; var mus_t := 0.0; var _mus_lp: AudioEffectLowPassFilter

var _amb_s := 0.0
func _ready() -> void:
	var g := AudioStreamGenerator.new(); g.mix_rate = RATE; g.buffer_length = 0.12
	stream = g; volume_db = 0.0
	process_mode = Node.PROCESS_MODE_ALWAYS
	play(); _pb = get_stream_playback()
	var bi := AudioServer.bus_count; AudioServer.add_bus(bi); AudioServer.set_bus_name(bi, "Musica"); AudioServer.set_bus_send(bi, "Master")
	_mus_lp = AudioEffectLowPassFilter.new(); _mus_lp.cutoff_hz = 18000; AudioServer.add_bus_effect(bi, _mus_lp)
	mus = AudioStreamPlayer.new(); mus.bus = "Musica"; mus.process_mode = Node.PROCESS_MODE_ALWAYS; mus.volume_linear = 0; add_child(mus)
## musica(stile, volume, passa-basso): come musTick, con la salita/discesa di 0,3 s del web
func musica(st: String, vol: float, lp: float) -> void:
	if muto: vol = 0
	if st != mus_st:
		mus_st = st; mus_vol = 0.0
		if st == "": mus.stop()
		else: mus.stream = load("res://assets/musica/%s.wav" % st); mus.play(randf() * mus.stream.get_length() * (0.0 if st == "menu" else .9))
	mus_t = vol * canali.m
	_mus_lp.cutoff_hz = lp
func _physics_process(dt: float) -> void:
	if not mus: return
	mus_vol += (mus_t - mus_vol) * minf(1, dt / .3)
	mus.volume_linear = mus_vol * .55

func tone(f: float, d: float, tipo := "sine", vol := .3, slide := 0.0, ritardo := 0.0, canale := "s", lp := 0.0) -> void:
	if muto: return
	vol *= canali[canale]
	if vol < .0002: return
	voci.append({k = 0, f = f, f1 = slide if slide > 0 else f, d = d, v = vol, t = -ritardo, ph = 0.0, tipo = tipo, lp = 1.0 - exp(-TAU * lp / RATE) if lp > 0 else 0.0, y0 = 0.0})

func noise(d: float, vol := .3, freq := 1200.0, ritardo := 0.0, q := 1.0) -> void:
	if muto: return
	vol *= canali.s
	if vol < .0002: return
	var w0 := TAU * freq / RATE; var al := sin(w0) / (2.0 * q)
	var a0 := 1 + al
	voci.append({k = 1, d = d, v = vol, t = -ritardo, b0 = al / a0, b2 = -al / a0, a1 = -2 * cos(w0) / a0, a2 = (1 - al) / a0, x1 = 0.0, x2 = 0.0, y1 = 0.0, y2 = 0.0})

## musica e suoni ovattati (fumo, notte.js): passa-basso a 650 Hz sull'uscita
func ovattato(on: bool) -> void:
	var b := AudioServer.get_bus_index("Master")
	if on and AudioServer.get_bus_effect_count(b) == 0:
		var lp := AudioEffectLowPassFilter.new(); lp.cutoff_hz = 650; AudioServer.add_bus_effect(b, lp)
	elif not on:
		while AudioServer.get_bus_effect_count(b) > 0: AudioServer.remove_bus_effect(b, 0)
func drone(on: bool) -> void:
	if on and not muto: drone_target = .16; drone_vel = .16 / 3.0
	else: drone_target = 0.0; drone_vel = drone_g / 1.5 if drone_g > 0 else 1.0

func _process(_dt: float) -> void:
	if G.prove.has("audio"): return
	var t0 := Time.get_ticks_usec()
	_genera()
	G.pp["audio"] = G.pp.get("audio", 0) + Time.get_ticks_usec() - t0  # nel profilo di DebugShot
func _genera() -> void:
	if not _pb: return
	var n := _pb.get_frames_available()
	if n <= 0: return
	var buf := PackedVector2Array(); buf.resize(n)
	var dt := 1.0 / RATE
	# bordone (passa-basso a un polo, abbastanza vicino al biquad della web app)
	var lpk := 1.0 - exp(-TAU * 420.0 / RATE)
	var fr := [55.0, 82.4, 110.1]
	for i in n:
		var s := 0.0
		if drone_g > 0.0001 or drone_target > 0:
			if drone_g < drone_target: drone_g = minf(drone_target, drone_g + drone_vel * dt)
			elif drone_g > drone_target: drone_g = maxf(drone_target, drone_g - drone_vel * dt)
			var dsum := 0.0
			for k in 3:
				drone_ph[k] = fmod(drone_ph[k] + fr[k] * dt, 1.0)
				var p: float = drone_ph[k]
				dsum += (2.0 * p - 1.0) if k < 2 else (1.0 - 4.0 * absf(p - 0.5))
			drone_lp[0] += (dsum - drone_lp[0]) * lpk
			drone_lp[1] += (drone_lp[0] - drone_lp[1]) * lpk
			s += drone_lp[1] * drone_g * canali.m
		if intro_on or i_wind > 0.0005 or i_bord > 0.0005:
			_t += dt
			i_wind += (i_wind_t - i_wind) * dt / .6; i_bord += (i_bord_t - i_bord) * dt / i_bord_k
			# vento: rumore in un passa-banda che respira (LFO 0,17 Hz ± 230 Hz attorno a 420)
			var f := 420.0 + 230.0 * sin(TAU * .17 * _t)
			var w0 := TAU * f / RATE; var al := sin(w0) / (2 * .8); var a0 := 1 + al
			var x0 := randf() * 2 - 1
			var y = (al / a0) * x0 - (al / a0) * _bp[1] - (-2 * cos(w0) / a0) * _bp[2] - ((1 - al) / a0) * _bp[3]
			_bp[1] = _bp[0]; _bp[0] = x0; _bp[3] = _bp[2]; _bp[2] = y
			s += y * i_wind
			# launeddas: tumbu 110 Hz quadra + 110,4 dente di sega, mancosa (melodia, vibrato 5,2 Hz) e mancosedda
			var fr2 := [110.0, 110.4, i_mel + 3.0 * sin(TAU * 5.2 * _t), i_mel2]
			var vv := [.16, .05, .07, .035]
			var ss := 0.0
			for k in 4:
				_ph[k] = fmod(_ph[k] + fr2[k] * dt, 1.0)
				ss += ((1.0 if _ph[k] < .5 else -1.0) if k != 1 else (2.0 * _ph[k] - 1.0)) * vv[k]
			var lk := 1.0 - exp(-TAU * 2200.0 / RATE)
			_lpb[0] += (ss - _lpb[0]) * lk; _lpb[1] += (_lpb[0] - _lpb[1]) * lk
			s += _lpb[1] * i_bord
			var lk2 := 1.0 - exp(-TAU * i_lp / RATE)
			_lpm += (s - _lpm) * lk2; s = _lpm * canali.m
		# ambiente un campione su 4 (vento, brusio e motore sono suoni bassi: a 5,5 kHz bastano, e costano un quarto)
		if i & 3 == 0 and (amb.wind > .0003 or amb.wind_t > 0 or amb.hum > .0003 or amb.hum_t > 0 or amb.eng > .0003 or amb.eng_t > 0):
			var d4 := dt * 4; var r4 := RATE / 4
			amb.wind += (amb.wind_t - amb.wind) * d4 / .8; amb.hum += (amb.hum_t - amb.hum) * d4; amb.eng += (amb.eng_t - amb.eng) * d4 / .15
			var x0 := randf() * 2 - 1
			var kw := 1.0 - exp(-TAU * amb.wind_f / r4)
			_aw[0] += (x0 - _aw[0]) * kw; _aw[1] += (_aw[0] - _aw[1]) * kw  # vento: passa-basso
			var kh := 1.0 - exp(-TAU * 220.0 / r4)
			_aw[2] += (x0 - _aw[2]) * kh; _aw[3] += (_aw[2] - _aw[3]) * kh * .5  # brusio: passa-banda alla buona
			var e := 0.0
			if amb.eng > .0003:
				_ae[0] = fmod(_ae[0] + amb.f1 * d4, 1.0); _ae[1] = fmod(_ae[1] + amb.f2 * d4, 1.0)
				var ke := 1.0 - exp(-TAU * amb.efl / r4)
				_ae[2] += ((2 * _ae[0] - 1) + (1.0 if _ae[1] < .5 else -1.0) - _ae[2]) * ke; e = _ae[2] * amb.eng
			_amb_s = (_aw[1] * 2.5 * amb.wind + (_aw[2] - _aw[3]) * 3 * amb.hum + e) * canali.s
		elif i & 3 == 0: _amb_s = 0.0
		s += _amb_s
		buf[i] = Vector2(s, s)
	var morte: Array = []
	for v in voci:
		var d: float = v.d; var vol: float = v.v
		for i in n:
			var t: float = v.t
			if t > d + 0.02: break
			if t < 0: v.t = t + dt; continue
			var g := vol * pow(0.001 / vol, minf(t, d) / d) if vol > 0.001 else 0.0
			var y := 0.0
			if v.k == 0:
				var f: float = v.f * pow(v.f1 / v.f, minf(t, d) / d)
				v.ph = fmod(v.ph + f * dt, 1.0)
				var p: float = v.ph
				match v.tipo:
					"square": y = 1.0 if p < 0.5 else -1.0
					"sawtooth": y = 2.0 * p - 1.0
					"triangle": y = 1.0 - 4.0 * absf(p - 0.5)
					_: y = sin(TAU * p)
				if v.lp > 0: v.y0 += (y - v.y0) * v.lp; y = v.y0
			else:
				var x0 := randf() * 2.0 - 1.0
				y = v.b0 * x0 + v.b2 * v.x2 - v.a1 * v.y1 - v.a2 * v.y2
				v.x2 = v.x1; v.x1 = x0; v.y2 = v.y1; v.y1 = y
			var smp := y * g
			buf[i] += Vector2(smp, smp)
			v.t = t + dt
		if v.t > d + 0.02: morte.append(v)
	for v in morte: voci.erase(v)
	for i in n:
		var s := clampf(buf[i].x * 0.55, -1, 1)
		buf[i] = Vector2(s, s)
	_pb.push_buffer(buf)
