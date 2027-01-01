extends SceneTree
## 0.13.3: i suoni continui (vento, brusio, motori, vento e launeddas dell'intro) resi in file, in loop, con gli stessi conti
## che prima Suono.gd faceva campione per campione durante il gioco. Si lancia solo se cambiano:
##   C:\Godot\Godot.exe --headless --path . --script tools/suoni.gd     e poi     C:\Godot\Godot.exe --headless --path . --import
## Ogni file è diviso per il numero in Suono.DIV (così sta in 16 bit), che al volume si rimoltiplica.
const DIV := {vento = 2.0, brusio = 1.8, motore = 2.0, aereo = 2.0, elicottero = 2.0, intro_vento = 1.0, tumbu = .21, quadra = 1.0, accordo = .36, stacco = 1.0, acqua = 1.0, atterra_asfalto = 1.0, atterra_pietra = 1.0, atterra_erba = 1.0}

func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/suoni")
	var R := 5512  # suoni bassi: bastano 5,5 kHz (come prima)
	seed(1)
	scrivi("vento", R, _rumore(R * 11, R, func(x: float, s: Array) -> float:
		var k := 1.0 - exp(-TAU * 300.0 / R); s[0] += (x - s[0]) * k; s[1] += (s[0] - s[1]) * k; return s[1] * 2.5))
	scrivi("brusio", R, _rumore(R * 9, R, func(x: float, s: Array) -> float:
		var k := 1.0 - exp(-TAU * 220.0 / R); s[0] += (x - s[0]) * k; s[1] += (s[0] - s[1]) * k * .5; return (s[0] - s[1]) * 3))
	scrivi("motore", R, _motore(R, 38, 19, 260)); scrivi("aereo", R, _motore(R, 70, 140, 900)); scrivi("elicottero", R, _motore(R, 32, 12, 260))
	# intro: rumore in un passa-banda che respira (0,17 Hz, 420 ± 230 Hz): il giro dura un respiro
	var A := 22050; var n := int(A / .17); var st := [0.0, 0.0, 0.0, 0.0]; var o := PackedFloat32Array(); o.resize(n)
	var coda := A / 2; var c := PackedFloat32Array(); c.resize(coda)
	for i in n + coda:
		var w0 := TAU * (420.0 + 230.0 * sin(TAU * i / n)) / A; var al := sin(w0) / 1.6; var a0 := 1 + al; var x := randf() * 2 - 1
		var y: float = (al / a0) * (x - st[1]) + 2 * cos(w0) / a0 * st[2] - (1 - al) / a0 * st[3]
		st[1] = st[0]; st[0] = x; st[3] = st[2]; st[2] = y
		if i < n: o[i] = y
		else: c[i - n] = y
	scrivi("intro_vento", A, _cuci(o, c))
	# tumbu: 110 Hz quadra + 110,4 dente di sega (2,5 s = 275 e 276 giri); quadra a 440 Hz per mancosa e mancosedda (la nota la fa pitch_scale)
	var t := PackedFloat32Array(); t.resize(A * 5 / 2)
	for i in t.size(): t[i] = .16 * (1.0 if fmod(110.0 * i / A, 1.0) < .5 else -1.0) + .05 * (2 * fmod(110.4 * i / A, 1.0) - 1)
	scrivi("tumbu", A, t)
	var q := PackedFloat32Array(); q.resize(A)
	for i in A: q[i] = .9 if fmod(440.0 * i / A, 1.0) < .5 else -.9
	scrivi("quadra", A, q)
	# accordo della fine dell'intro (9 s, si spegne da solo: niente loop)
	var ac := PackedFloat32Array(); ac.resize(A * 9)
	for f: float in [55, 110, 164.8, 220, 277.2, 329.6, 440, 554.4]:
		for i in ac.size():
			var ph := fmod(f * i / A, 1.0)
			ac[i] += .045 * pow(.001 / .045, float(i) / ac.size()) * (2 * ph - 1 if f < 200 else 1 - 4 * absf(ph - .5))
	scrivi("accordo", A, ac)
	# 0.13.4: spinta e atterraggio (rumore filtrato che si spegne, più un colpo basso): [secondi, taglio Hz, rumore, colpo Hz, colpo]
	for e in [["stacco", .16, 1500.0, .5, 120.0, .15], ["atterra_asfalto", .2, 1100.0, .8, 75.0, .7], ["atterra_pietra", .17, 2600.0, .8, 95.0, .5], ["atterra_erba", .3, 700.0, 1.1, 60.0, .45]]:
		var s := PackedFloat32Array(); s.resize(int(A * e[1])); var y := 0.0; var kk := 1.0 - exp(-TAU * e[2] / A)
		for i in s.size():
			var g := minf(1.0, i / 60.0) * pow(.002, float(i) / s.size()); y += (randf() * 2 - 1 - y) * kk
			s[i] = (y * e[3] * 1.6 + sin(TAU * e[4] * i / A) * e[5]) * g
		scrivi(e[0], A, s)
	# 0.14.3: acqua della Fontana Grixoni: fruscio chiaro più goccioloni che cadono a caso
	scrivi("acqua", A, _rumore(A * 5, A, func(x: float, s: Array) -> float:
		if s.size() < 5: s.append_array([0.0, 0.0, 0.0])
		s[0] += (x - s[0]) * .42; s[1] += (s[0] - s[1]) * .07
		if randf() < 28.0 / A: s[2] = .3 + randf() * .4; s[3] = 500 + randf() * 1100
		s[2] *= .9983; s[4] = fmod(s[4] + s[3] * (1.0 + .4 * (1 - s[2])) / A, 1.0); return (s[0] - s[1]) * .55 + sin(TAU * s[4]) * s[2] * .35))
	quit()
func _motore(R: int, f1: float, f2: float, lp: float) -> PackedFloat32Array:
	var o := PackedFloat32Array(); o.resize(R); var y := 0.0; var k := 1.0 - exp(-TAU * lp / R)
	for i in R * 2:  # il primo giro scalda il filtro
		var t := float(i % R) / R
		y += (2 * fmod(f1 * t, 1.0) - 1 + (1.0 if fmod(f2 * t, 1.0) < .5 else -1.0) - y) * k
		if i >= R: o[i - R] = y
	return o
func _rumore(n: int, R: int, f: Callable) -> PackedFloat32Array:
	var o := PackedFloat32Array(); o.resize(n); var c := PackedFloat32Array(); c.resize(R / 2); var s := [0.0, 0.0]
	for i in 500: f.call(randf() * 2 - 1, s)
	for i in n: o[i] = f.call(randf() * 2 - 1, s)
	for i in c.size(): c[i] = f.call(randf() * 2 - 1, s)
	return _cuci(o, c)
## la coda sfuma nell'inizio: il giro non si sente
func _cuci(o: PackedFloat32Array, c: PackedFloat32Array) -> PackedFloat32Array:
	for i in c.size():
		var a := float(i) / c.size() * PI / 2; o[i] = o[i] * sin(a) + c[i] * cos(a)
	return o
func scrivi(nome: String, R: int, o: PackedFloat32Array) -> void:
	var pk := PackedByteArray(); pk.resize(o.size() * 2); var mx := 0.0
	for i in o.size():
		mx = maxf(mx, absf(o[i]) / DIV[nome]); pk.encode_s16(i * 2, int(clampf(o[i] / DIV[nome], -1, 1) * 32767))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = R; w.data = pk
	w.save_to_wav("res://assets/suoni/%s.wav" % nome)
	print("%s: %.1f s, picco %.2f, %d KB" % [nome, float(o.size()) / R, mx, pk.size() / 1024])
