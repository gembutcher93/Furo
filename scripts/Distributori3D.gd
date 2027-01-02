extends RefCounted
## 0.16.2: distributori (dati in scripts/g/gzd_benzina.gd) e il palazzo lungo dietro piazza San Sebastiano. Gira nel thread del blocco come Luoghi3D.
const P3 := preload("res://scripts/Partenza3D.gd")
const L3 := preload("res://scripts/Luoghi3D.gd")
const Q3 := preload("res://scripts/Posti3D.gd")
const Arr3 := preload("res://scripts/Arredi3D.gd")
const ID0 := 2100100.0       # numero della prima pensilina: si dirada quando ci passi sotto
const LIBERA := 4.5          # altezza libera
const CHIARO := Color("#f1f0ec")
const GRIGIO := Color("#8f9599")
const SCURO := Color("#2b2d31")

static func blocco(C: Node, d: Dictionary, a: Object, det: Object, ogg: Dictionary, qui: Callable) -> void:
	for i in G.DISTR.size():
		var c: Vector2 = G.di(G.DISTR[i], 0, 0)
		if qui.call(c.x, c.y): var n0: int = a.V.size() + det.V.size(); _uno(C, d, i, a, det, ogg); print("Distributori3D: %s %d triangoli" % [G.DISTR[i].id, (a.V.size() + det.V.size() - n0) / 3])
static func _uno(C: Node, d: Dictionary, i: int, a: Object, det: Object, ogg: Dictionary) -> void:
	var s: Dictionary = G.DISTR[i]; var M: Dictionary = G.MARCHE[s.m]; var c1 := Color(M.c); var c2 := Color(M.c2); var an: float = s.a; var u := Vector3(cos(an), 0, sin(an)); var r := Vector3(-sin(an), 0, cos(an))
	var b := func(e: float, v: float, h := 0.0) -> Vector3: var q: Vector2 = G.di(s, e, v); return C._p3(q.x, q.y, h)
	var hi := -INF; var c: Vector3 = b.call(0, 0)
	for e: float in [-s.he, 0.0, s.he]: for v: float in [-s.hs, 0.0, s.hs]: hi = maxf(hi, b.call(e, v).y)
	var h := hi + LIBERA; var li: float = G.isola_l(s)
	# pensilina: piatta e chiara, bordo di colore da 50 cm col nome, sotto le luci
	a.cur = ID0 + i; var t := Vector3(c.x, h, c.z)
	a.scatola(t, s.he, s.hs, .42, an, CHIARO)
	for k: float in [-1.0, 1.0]:
		a.scatola(t + r * k * s.hs, s.he + .08, .08, .5, an, c1); a.scatola(t + u * k * s.he, .08, s.hs + .08, .5, an, c1); a.scatola(t + r * k * (s.hs + .05), s.he + .1, .06, .1, an, c2)
		Arr3.scritta(a, M.s, t + r * k * (s.hs + .13) + Vector3(0, .29, 0), u * k, .3, c2)
		Arr3.scritta(a, M.s, t + u * k * (s.he + .13) + Vector3(0, .29, 0), -r * k, .3, c2)
	for v: float in s.iso:
		for e: float in s.get("ie", [0.0]):
			for k: float in [-1.0, 1.0]: a.scatola(t + u * (e + k * li * .25) + r * (v + k * 1.3) - Vector3(0, .05, 0), .55, .2, .05, an, L3.LUCE)
	if s.id == "sseb":  # pannelli solari
		for k in 5: for j in 2: det.quad(t + u * (-6.6 + k * 2.8) + r * (-1.0 + j * 2.6) + Vector3(0, .5, 0), t + u * (-4.2 + k * 2.8) + r * (-1.0 + j * 2.6) + Vector3(0, .5, 0), t + u * (-4.2 + k * 2.8) + r * (.9 + j * 2.6) + Vector3(0, .85, 0), t + u * (-6.6 + k * 2.8) + r * (.9 + j * 2.6) + Vector3(0, .85, 0), Vector3.UP, Color("#22324d") if (k + j) % 2 else Color("#2a3c5c"))
	a.cur = 0.0
	var P := PackedVector2Array(); var bb := Rect2(Vector2(c.x, c.z), Vector2.ZERO)
	for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: var q: Vector3 = c + u * s.he * k[0] + r * s.hs * k[1]; P.append(Vector2(q.x, q.z)); bb = bb.expand(P[-1])
	d.edif.append([ID0 + i, P, h + .5, bb])
	for v: float in s.iso:
		for e: float in s.get("ie", [0.0]):
			a.scatola(b.call(e, v, -.4), li / 2, .45, .55, an, Color("#c9c6bd")); a.scatola(b.call(e, v, -.4), li / 2 + .06, .5, .47, an, c1)
			for k: float in [-1.0, 1.0]: var p: Vector3 = b.call(e + k * (li / 2 - .25), v, -.3); a.scatola(p, .15, .15, h - p.y, an, CHIARO)
			for k: float in G.pompe_isola(s): _pompa(C, a, det, b.call(e + k, v, .14), an, c1, c2)
			det.scatola(b.call(e - li / 2 + .7, v, .14), .16, .16, .62, an, Color("#3d5a46"))  # cestino
			var g: Vector2 = G.di(s, e, v); ogg.alone.append([Transform3D(Basis.from_scale(Vector3(4.5, 1, 4.5)), C._p3(g.x, g.y, .08)), Color.WHITE])
	if s.has("ch"): _chiosco(a, det, b, s, M, an, u, r)
	# totem: nome e due prezzi, da tutti e due i lati
	var T: Vector3 = b.call(s.to[0], s.to[1], -.3); a.scatola(T, .5, .13, 5.9, an, CHIARO); a.scatola(T + Vector3(0, 4.5, 0), .62, .16, 1.3, an, c1)
	for k: float in [-1.0, 1.0]:
		var f := T + r * k * .17; Arr3.scritta(a, M.s, f + Vector3(0, 5.2, 0), u * k, minf(.34, 1.05 / maxf(.1, Arr3.largo(M.s))), c2)
		a.quad(f + u * -.42 * k + Vector3(0, 2.4, 0), f + u * .42 * k + Vector3(0, 2.4, 0), f + u * .42 * k + Vector3(0, 4.2, 0), f + u * -.42 * k + Vector3(0, 4.2, 0), r * k, SCURO)
		for j in 2: Arr3.scritta(a, ["1,79", "1,69"][j], f + r * k * .02 + Vector3(0, 3.8 - j * .85, 0), u * k, .32, L3.LUCE)
	# tubo dell'aria
	var A: Vector3 = b.call(s.to[0] + 1.5, s.to[1], -.2); det.scatola(A, .16, .13, 1.35, an, Color("#c23b2e")); det.scatola(A + Vector3(0, 1.0, 0) + r * -.14, .1, .02, .18, an, CHIARO)
	if s.has("lamp"):  # due bracci
		var z: Vector3 = b.call(s.lamp[0], s.lamp[1], -.3); C._cilindro(a, z, .09, 7.6, GRIGIO, 7)
		for k: float in [-1.0, 1.0]: a.scatola(z + Vector3(0, 7.5, 0) + r * k * .75, .05, .75, .07, an, GRIGIO); a.scatola(z + Vector3(0, 7.38, 0) + r * k * 1.3, .13, .35, .1, an, L3.LUCE)
static func _pompa(C: Node, a: Object, det: Object, q: Vector3, an: float, c1: Color, c2: Color) -> void:
	var u := Vector3(cos(an), 0, sin(an)); var r := Vector3(-sin(an), 0, cos(an))
	a.scatola(q, .4, .26, 1.3, an, Color("#e7e5df")); a.scatola(q + Vector3(0, 1.3, 0), .44, .3, .38, an, c1); a.scatola(q, .42, .28, .16, an, SCURO)
	for k: float in [-1.0, 1.0]:
		det.scatola(q + r * k * .27 + Vector3(0, .88, 0), .26, .015, .3, an, SCURO); det.scatola(q + r * k * .285 + Vector3(0, .98, 0), .2, .012, .1, an, Color(.72, .95, .8, .9))
		for j: float in [-.22, .22]: det.scatola(q + r * k * .29 + u * j + Vector3(0, .5, 0), .035, .05, .24, an, [Color("#2f7a4a"), Color("#26282c")][int(j > 0)]); det.scatola(q + r * k * .3 + u * (j + .07) + Vector3(0, .22, 0), .012, .02, .36, an, SCURO)
		det.scatola(q + r * k * .305 + Vector3(0, 1.4, 0), .3, .01, .14, an, c2)
static func _chiosco(a: Object, det: Object, b: Callable, s: Dictionary, M: Dictionary, an: float, u: Vector3, r: Vector3) -> void:
	var L: float = s.get("chl", 2.4); var W: float = s.get("chp", 1.5); var q: Vector3 = b.call(s.ch[0], s.ch[1]); var lo := INF; var hi := -INF
	for e: float in [-L, L]: for v: float in [-W, W]: var y: float = b.call(s.ch[0] + e, s.ch[1] + v).y; lo = minf(lo, y); hi = maxf(hi, y)
	var B := Vector3(q.x, lo - .4, q.z); var su := hi + 3.0; a.scatola(B, L, W, su - B.y, an, CHIARO); a.scatola(Vector3(q.x, su, q.z), L + .25, W + .25, .2, an, Color(M.c)); a.scatola(B, L + .04, W + .04, hi + .25 - B.y, an, GRIGIO)
	# fronte verso le pompe: vetrine e porta
	var lungo: bool = absf(s.ch[1]) >= absf(s.ch[0]); var k := -signf(s.ch[1] if lungo else s.ch[0]); var n: Vector3 = (r if lungo else u) * k; var w: Vector3 = (u if lungo else -r) * k; var hl := L if lungo else W; var hw := W if lungo else L
	var F := Vector3(q.x, hi, q.z) + n * (hw + .03); var m := maxi(2, roundi(hl * 2 / 1.9)); var p := hl * 2 / m
	for j in m:
		var x := -hl + p * (j + .5); var porta: bool = j == m / 2
		det.quad(F + w * (x - p * .44) + Vector3(0, .05 if porta else .75, 0), F + w * (x + p * .44) + Vector3(0, .05 if porta else .75, 0), F + w * (x + p * .44) + Vector3(0, 2.45, 0), F + w * (x - p * .44) + Vector3(0, 2.45, 0), n, Color("#4a5157"))
		var g := F + n * .02; a.quad(g + w * (x - p * .38) + Vector3(0, .12 if porta else .85, 0), g + w * (x + p * .38) + Vector3(0, .12 if porta else .85, 0), g + w * (x + p * .38) + Vector3(0, 2.35, 0), g + w * (x - p * .38) + Vector3(0, 2.35, 0), n, P3.VETRO)
		if porta: det.quad(g + n * .01 + w * (x - .03) + Vector3(0, .1, 0), g + n * .01 + w * (x + .03) + Vector3(0, .1, 0), g + n * .01 + w * (x + .03) + Vector3(0, 2.35, 0), g + n * .01 + w * (x - .03) + Vector3(0, 2.35, 0), n, Color("#aeb4b8"))

## palazzo lungo oltre la stradina (foto 16): due piani di mattoncino chiaro, portico coi negozi, balconata bianca, tetto di coppi
static func palazzo_lungo(K, _ogg: Dictionary) -> float:
	var t := 361.6; var col := Color("#cfae8b"); var P := [[469, 7.5], [453.5, 16.5], [461, 29.5], [459, 30.5], [465, 40], [466.5, 39], [474.5, 52.5], [490, 43.5]]
	var L: Array = K.corpo(P, 350.0, t, col, "no"); var q := PackedVector2Array()
	for z in K.giro(P): q.append(z + Vector2(30000, 25000) - K.C.O)
	K.C._tetto_contorno(q, t - K.C.q0, Color("#b5583a"), K.tt)
	for l in L:
		l.scat(K.a, -.2, l.L + .2, t - .14, t + .08, .5, Color("#e9e2d4")); var g: Vector2 = L3.terra_lato(l)
		if l.L < 3: continue
		var n := maxi(1, int(l.L / 3.4)); var p: float = l.L / n
		if l.n.x < -.6:  # verso la rotonda: portico e balconata
			var s1: float = g.x + 3.5
			l.rett(K.a, .2, l.L - .2, g.y - .5, s1 - .3, Color("#4b423a"), .02); l.scat(K.a, 0, l.L, s1 - .35, s1, .35, Color("#efe9dc"))
			for i in n + 1: var x := clampf(i * p, .25, l.L - .25); l.scat(K.a, x - .22, x + .22, L3.terra(l, x) - .5, s1 - .3, .34, Color("#e6dcc8"))
			for i in n:
				var x := (i + .5) * p; var y: float = L3.terra(l, x); l.rett(K.det, x - 1.15, x + 1.15, y + .1, y + 2.5, Color("#8d8f8c"), .05); l.rett(K.a, x - 1.05, x + 1.05, y + .2, y + 2.4, P3.VETRO, .07)
				l.fin(x, s1 + .35, 1.3, 2.0, Color("#7c5a3e"), [.3, .0, .6][i % 3])
			l.scat(K.a, .2, l.L - .2, s1 - .15, s1 + .05, 1.25, Color("#f3f0e8")); l.scat(K.a, .2, l.L - .2, s1 + .05, s1 + .85, 1.25, Color("#f3f0e8"), 1.13)  # balconata bianca
		else:
			for k in 2:
				var h: float = t - 2.9 - k * 3.6
				if h < g.x + .5: break
				for i in n: l.fin((i + .5) * p, h, 1.2, 1.5, Color("#7c5a3e"), [.5, .2, .0][(i + k) % 3])
	return t + 2.0
