extends SceneTree
## Gli stili musicali di audio.js (web 0.26–0.31) resi in file: 16 battute per stile, in loop.
## Si lancia una volta sola quando cambiano gli stili:
##   C:\Godot\Godot.exe --headless --path . --script res://scripts/Musica.gd
## e scrive assets/musica/<stile>.wav (Godot li importa compressi). Così il telefono non sintetizza
## la musica nota per nota durante il gioco: suona un file come un mp3 della radio.
## ponytail: 16 battute e poi ricomincia (il web varia la melodia su 48); se si sente la ripetizione, più battute.

const RATE := 22050
const BATTUTE := 16
const LAUN := [0, 2, 4, 2, 0, 4, 5, 4, 2, 4, 7, 5, 4, 2, 0, -1, 0, 2, 4, 4, 5, 7, 5, 4]
var buf := PackedFloat32Array()
var N := 0

func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/musica")
	for st in ["menu", "nuraghe", "bassa", "strada", "reggaeton", "martello", "hangar", "locale"]:
		var t0 := Time.get_ticks_msec()
		rendi(st)
		var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = RATE; w.stereo = false
		var pk := PackedByteArray(); pk.resize(N * 2)
		var mx := 0.0
		for i in N: mx = maxf(mx, absf(buf[i]))
		var k := 1.0 if mx < .98 else .98 / mx
		for i in N: pk.encode_s16(i * 2, int(clampf(buf[i] * k, -1, 1) * 32767))
		w.data = pk; w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_begin = 0; w.loop_end = N
		w.save_to_wav("res://assets/musica/%s.wav" % st)
		print(st, ": ", N / RATE, " s, picco ", snappedf(mx, .01), ", ", Time.get_ticks_msec() - t0, " ms")
	quit()

func NF(n: float) -> float: return 440.0 * pow(2.0, (n - 69) / 12.0)
func hrr(b: int, s: int, k: int) -> float:
	var x := sin(b * 12.9898 + s * 78.233 + k * 37.719) * 43758.5453
	return x - floorf(x)

## un filtro a variabile di stato (come il BiquadFilter: lowpass/highpass con Q in dB, bandpass con Q lineare)
func _svf(f: float, q: float) -> Array:
	var g := tan(PI * minf(f, RATE * .45) / RATE); var k := 1.0 / maxf(q, .05)
	return [g, k, 1.0 / (1.0 + g * (g + k))]

## osc della web app: inviluppo (attacco lineare, discesa esponenziale), scivolata, detune, passa-basso
func osc(t: float, f: float, d: float, type: String, v: float, o := {}) -> void:
	var a: float = o.get("a", .005); var sl: float = o.get("sl", 0.0); var st: float = o.get("st", d)
	var det: float = o.get("det", 0.0); var lp: float = o.get("lp", 0.0); var lpto: float = o.get("lpTo", lp)
	var q := pow(10.0, o.get("q", 1.0) / 20.0)
	f *= pow(2.0, det / 1200.0); if sl > 0: sl *= pow(2.0, det / 1200.0)
	var n := int((a + d + .05) * RATE); var i0 := int(t * RATE)
	var ph := 0.0; var ic1 := 0.0; var ic2 := 0.0
	var co := _svf(lp, q) if lp > 0 else []
	for i in n:
		var tt := float(i) / RATE
		var ff := f * pow(sl / f, minf(tt, st) / st) if sl > 0 else f
		ph = fmod(ph + ff / RATE, 1.0)
		var y := 0.0
		match type:
			"square": y = 1.0 if ph < .5 else -1.0
			"sawtooth": y = 2.0 * ph - 1.0
			"triangle": y = 1.0 - 4.0 * absf(ph - .5)
			_: y = sin(TAU * ph)
		if lp > 0:
			if lpto != lp and i % 32 == 0: co = _svf(lp * pow(lpto / lp, minf(tt, a + d) / (a + d)), q)
			var v1: float = (ic1 + co[0] * (y - ic2)) * co[2]; var v2: float = ic2 + co[0] * v1
			ic1 = 2 * v1 - ic1; ic2 = 2 * v2 - ic2; y = v2
		var g := .0001 + (v - .0001) * tt / a if tt < a else v * pow(.0001 / v, (tt - a) / d)
		var j := (i0 + i) % N
		buf[j] += y * g

## nz: rumore filtrato (bandpass, highpass o lowpass), attacco di 2 ms
func nz(t: float, d: float, v: float, f: float, type := "bandpass", q := 1.0) -> void:
	var qq := q if type == "bandpass" else pow(10.0, q / 20.0)
	var co := _svf(f, qq); var n := int((d + .05) * RATE); var i0 := int(t * RATE)
	var ic1 := 0.0; var ic2 := 0.0
	for i in n:
		var tt := float(i) / RATE
		var x := randf() * 2 - 1
		var v1: float = (ic1 + co[0] * (x - ic2)) * co[2]; var v2: float = ic2 + co[0] * v1
		ic1 = 2 * v1 - ic1; ic2 = 2 * v2 - ic2
		var y: float = v2 if type == "lowpass" else (co[1] * v1 if type == "bandpass" else x - co[1] * v1 - v2)
		var g := .0001 + (v - .0001) * tt / .002 if tt < .002 else v * pow(.0001 / v, (tt - .002) / d)
		buf[(i0 + i) % N] += y * g

func kick(t: float, v: float, hard := false) -> void:
	osc(t, 180.0 if hard else 140.0, .3 if hard else .32, "sine", v, {sl = 45.0 if hard else 42.0, st = .11})
	if hard: osc(t, 110, .22, "square", v * .3, {sl = 40.0, st = .1, lp = 1400.0})
func snare(t: float, v: float) -> void: nz(t, .15, v * .7, 1900, "bandpass", .7); osc(t, 200, .07, "triangle", v * .35)
func clap(t: float, v: float) -> void:
	for i in 3: nz(t + i * .012, .09, v * .5, 1300, "bandpass", 1.4)
func hat(t: float, v: float, op := false) -> void: nz(t, .2 if op else .035, v * .32, 8500, "highpass", .7)
func chord(t: float, ns: Array, d: float, v: float, type := "triangle", lp := 2400.0) -> void:
	for n in ns: osc(t, NF(n), d, type, v, {lp = lp, det = (randf() - .5) * 10})

func bpm(st: String, b: int) -> float:
	return {menu = 84, nuraghe = 118, bassa = 172, strada = 140, reggaeton = 95, hangar = 124, locale = 96}.get(st, 136.0 if b % 16 < 8 else 180.0)

func rendi(st: String) -> void:
	var tot := 0.0
	for b in BATTUTE: tot += 60.0 / bpm(st, b) * 4
	N = int(tot * RATE); buf = PackedFloat32Array(); buf.resize(N)
	seed(hash(st))
	var t := 0.0
	for b in BATTUTE:
		var dt := 60.0 / bpm(st, b) / 4
		for s in 16:
			call("_" + st, t, s, b, dt); t += dt

func _menu(t: float, s: int, b: int, dt: float) -> void:
	var ph := b % 4
	if ph == 3:
		if s == 8 and b % 8 == 3: osc(t, NF(45), 2.2, "triangle", .05, {a = .6, lp = 500.0})
		return
	if s == 0 and ph == 0: osc(t, NF(45), 3.2, "square", .022, {a = .8, lp = 380.0})
	if s == 0 and ph == 0 and b % 8 == 0: kick(t, .12)
	if s % 2 == 0:
		var i: int = (ph * 8 + s / 2 + ((b >> 2) % 3) * 5) % LAUN.size()
		if hrr(b, s, 1) < .12: return
		var n: int = 69 + LAUN[i] + (-5 if b % 16 >= 8 else 0)
		osc(t, NF(n), dt * (3.5 if hrr(b, s, 2) < .3 else 1.7), "triangle", .05, {a = .03, lp = 1700.0})
		if s % 8 == 0: osc(t, NF(n + 7), dt * 1.5, "sine", .015, {a = .04})

func _nuraghe(t: float, s: int, b: int, dt: float) -> void:
	var C: Array = [[57, 61, 64], [62, 66, 69], [64, 68, 71], [57, 61, 64]][(b >> 1) % 4]; var ten := b % 16 >= 10
	if s % 4 == 0: kick(t, .28)
	if s == 4 or s == 12: nz(t, .08, .07, 2600)
	if s % 4 == 2: chord(t, C, dt * 1.2, .035, "sawtooth", 1800)
	if s == 0 or s == 8: osc(t, NF(C[0] - 24), dt * 3, "triangle", .18)
	if not ten and s % 2 == 0:
		var n: int = 69 + LAUN[(b * 8 + s / 2) % LAUN.size()]
		osc(t, NF(n), dt * 1.8, "square", .04, {a = .01, lp = 2200.0})
		if s % 4 == 0: osc(t, NF(45), dt * 3.8, "square", .018, {lp = 600.0})
	if ten and s in [0, 3, 6, 8, 11, 14]:
		var r: int = C[0] - 24
		osc(t, NF(r), dt * 2.4, "sawtooth", .09, {a = .02, lp = 650.0, q = 4.0}); osc(t, NF(r + 7), dt * 2.4, "sawtooth", .05, {a = .02, lp = 900.0, q = 3.0})
		if s == 0 or s == 8: osc(t, NF(r + 19), dt * 5, "triangle", .03, {a = .05})

func _bassa(t: float, s: int, b: int, dt: float) -> void:
	var r: int = [38, 38, 34, 36][(b >> 1) % 4]
	if b % 16 < 11:
		if s == 0 or s == 10: kick(t, .42)
		if s == 4 or s == 12: snare(t, .38)
		if s == 7 and hrr(b, s, 3) < .5: snare(t, .12)
		if s % 2 == 0: hat(t, .18)
		if s == 0:
			osc(t, NF(r), dt * 15, "sawtooth", .07, {lp = 280.0, lpTo = 900.0, det = -14.0}); osc(t, NF(r), dt * 15, "sawtooth", .07, {lp = 280.0, lpTo = 900.0, det = 14.0}); osc(t, NF(r - 12), dt * 15, "sine", .16)
		if s == 0 and b % 4 == 0: chord(t, [62, 65, 69], dt * 30, .018, "triangle", 1400)
	else:
		if s == 0: kick(t, .45)
		if s == 8: snare(t, .45)
		if s % 4 == 2: hat(t, .14)
		if s % 2 == 0: osc(t, NF(r), dt * 2, "sawtooth", .11, {lp = 1600.0 if s % 4 else 220.0, lpTo = 200.0 if s % 4 else 1400.0, q = 6.0})

func _strada(t: float, s: int, b: int, dt: float) -> void:
	var r: int = [36, 36, 32, 34][(b >> 1) % 4]
	if s in [0, 7, 10] or (s == 14 and b % 2): kick(t, .25); osc(t, NF(r), dt * (4 if s == 10 else 6), "sine", .3, {sl = NF(r) * .97})
	if s == 8: clap(t, .42)
	hat(t, .16 if s % 4 == 0 else .1)
	if b % 2 and s >= 12:
		hat(t + dt / 2, .08)
		if b % 4 == 3: hat(t + dt / 4, .06)
	if s in [0, 3, 6, 10]:
		var P := [0, 3, 5, 7, 10, 12]
		osc(t, NF(72 + P[(b * 3 + s) % 6] - (2 if b % 8 >= 4 else 0)), dt * 3, "triangle", .045, {lp = 3200.0})

func _reggaeton(t: float, s: int, b: int, dt: float) -> void:
	var R: int = [45, 41, 48, 43][b % 4]; var C: Array = [[57, 60, 64], [53, 57, 60], [52, 55, 60], [55, 59, 62]][b % 4]
	if s % 4 == 0: kick(t, .38)
	if s in [3, 6, 11, 14]: snare(t, .3)
	if s % 4 == 2: hat(t, .14)
	if s in [0, 3, 8, 11]: osc(t, NF(R - 12), dt * 2.5, "sine", .24)
	if s in [2, 5, 10, 13]: chord(t, C, dt * 1.2, .04, "triangle", 2600)
	if b % 8 >= 4 and s % 4 == 1: osc(t, NF(C[(s >> 2) % 3] + 12), dt * 1.5, "square", .02, {lp = 2000.0})

func _martello(t: float, s: int, b: int, dt: float) -> void:
	if b % 16 < 8:
		if s % 4 == 0: kick(t, .45)
		if s % 4 == 2: hat(t, .16, true)
		if s == 4 or s == 12: clap(t, .25)
		var A := [45, 45, 57, 45, 48, 45, 55, 57, 45, 52, 45, 57, 43, 45, 60, 45]; var lp := 300.0 + ((b % 8) * 16 + s) * 14
		osc(t, NF(A[s]), dt * .9, "sawtooth", .06, {lp = lp, lpTo = lp * .35, q = 14.0})
	else:
		if s % 4 == 0: kick(t, .5, true)
		if s % 2 == 1: hat(t, .12)
		if s == 0 and b % 2 == 0:
			for d in [-10.0, 0.0, 10.0]: osc(t, NF(57) * 1.06, dt * 14, "sawtooth", .03, {sl = NF(57), st = dt * 6, det = d, lp = 2200.0})
		if s % 4 == 2: osc(t, NF([69, 72, 74, 72][(b >> 1) % 4]), dt * .8, "square", .03, {lp = 3000.0})

func _hangar(t: float, s: int, b: int, dt: float) -> void:
	var C: Array = [[57, 60, 64, 67], [53, 57, 60, 64], [48, 52, 55, 59], [55, 59, 62, 65]][(b >> 1) % 4]
	if s % 4 == 0: kick(t, .42)
	if s == 4 or s == 12: clap(t, .3)
	if s % 4 == 2: hat(t, .16, true)
	else: hat(t, .06)
	if s % 4 == 2: osc(t, NF(C[0] - 24), dt * 1.6, "sine", .26)
	if s == 3 or s == 10: chord(t, C, dt * 2.5, .035, "sawtooth", 2200)
	if s == 0 and b % 8 == 0: chord(t, C.map(func(n): return n + 12), dt * 60, .012, "triangle", 1800)
	if b % 16 >= 12 and s % 2 == 0: osc(t, NF(C[(s >> 1) % 4] + 12), dt * 1.2, "triangle", .03, {lp = 3000.0})

func _locale(t: float, s: int, b: int, dt: float) -> void:
	var C: Array = [[55, 59, 62], [52, 55, 59], [48, 52, 55], [50, 54, 57]][b % 4]
	if s == 0 or s == 8: kick(t, .16)
	if s == 4 or s == 12: nz(t, .12, .06, 3200)
	if s % 2 == 0: osc(t, NF(C[(s >> 1) % 3] + (12 if s >= 8 else 0)), dt * 4, "triangle", .05, {lp = 2400.0})
	if s == 0: osc(t, NF(C[0] - 12), dt * 7, "sine", .14)
