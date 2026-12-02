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

func _ready() -> void:
	var g := AudioStreamGenerator.new(); g.mix_rate = RATE; g.buffer_length = 0.12
	stream = g; volume_db = 0.0
	process_mode = Node.PROCESS_MODE_ALWAYS
	play(); _pb = get_stream_playback()

func tone(f: float, d: float, tipo := "sine", vol := .3, slide := 0.0) -> void:
	if muto: return
	voci.append({k = 0, f = f, f1 = slide if slide > 0 else f, d = d, v = vol, t = 0.0, ph = 0.0, tipo = tipo})

func noise(d: float, vol := .3, freq := 1200.0) -> void:
	if muto: return
	var w0 := TAU * freq / RATE; var al := sin(w0) / 2.0
	var a0 := 1 + al
	voci.append({k = 1, d = d, v = vol, t = 0.0, b0 = al / a0, b2 = -al / a0, a1 = -2 * cos(w0) / a0, a2 = (1 - al) / a0, x1 = 0.0, x2 = 0.0, y1 = 0.0, y2 = 0.0})

func drone(on: bool) -> void:
	if on and not muto: drone_target = .16; drone_vel = .16 / 3.0
	else: drone_target = 0.0; drone_vel = drone_g / 1.5 if drone_g > 0 else 1.0

func _process(_dt: float) -> void:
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
			s += drone_lp[1] * drone_g
		buf[i] = Vector2(s, s)
	var morte: Array = []
	for v in voci:
		var d: float = v.d; var vol: float = v.v
		for i in n:
			var t: float = v.t
			if t > d + 0.02: break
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
