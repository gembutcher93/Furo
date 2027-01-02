extends RefCounted
## 0.15.2: modelli della partenza (terrazza dei portici, piazza Garibaldi, dal Logudoro alla Curva del Gobbo) e di Santa Lucia.
## Gira nel thread del blocco come Posti3D: te = pietra (M.muro), a = colori pieni, det = dettagli che da lontano non si disegnano, fe = ringhiere.
const Q3 := preload("res://scripts/Posti3D.gd")
const INTON := Color("#e9e2d0")
const PIETRA_C := Color("#c4b396")
const FERRO := Color("#25282c")
const CEMENTO := Color("#b9b2a3")

static func p3(C: Node, q: Vector2, su := 0.0) -> Vector3: return C._p3(q.x, q.y, su)
## punto a quota assoluta (m)
static func pq(C: Node, q: Vector2, h: float) -> Vector3: return Vector3(q.x / 10 - C.O.x, h - C.q0, q.y / 10 - C.O.y)

## soletta a tratti, gradini, pilastri e archi ribassati: sta nella mesh del portico, che si dirada quando ci passi sotto
static func soletta(C: Node, T, a: Object) -> void:
	var W: float = T.larga; var fuori := Vector3(T.P.ox, 0, T.P.oy); var lungo := Vector3(T.P.c, 0, T.P.s); var an: float = T.P.ang
	var scat := func(s0: float, s1: float, giu: float, su: float, bordo := true) -> void:
		var c: Vector3 = pq(C, T.xy((s0 + s1) / 2, W / 2), giu); a.scatola(c, (s1 - s0) / 2, W / 2, su - giu, an, CEMENTO)
		a.quad(pq(C, T.xy(s0, 0), giu - .01), pq(C, T.xy(s1, 0), giu - .01), pq(C, T.xy(s1, W), giu - .01), pq(C, T.xy(s0, W), giu - .01), Vector3.DOWN, Color("#d8cbb0"))
		if bordo: a.scatola(pq(C, T.xy((s0 + s1) / 2, W + .03), su - .16), (s1 - s0) / 2, .09, .17, an, Color("#d9d2c2"))
	for i in T.tratti.size():
		var t: Array = T.tratti[i]; var s0: float = t[0]; var s1: float = t[1]
		if i > 0: s0 += T.gradini(i - 1).x * .14
		if i < T.tratti.size() - 1:
			var g: Vector2 = T.gradini(i); s1 -= g.x * .14
			for k in int(g.x): scat.call(s1 + k * .28, s1 + (k + 1) * .28, minf(t[2], t[2] + g.y * g.x) - .34, t[2] + g.y * (k + 1))
		scat.call(s0, s1, t[2] - .34, t[2])
	# pilastri dove li mette pillar_hit(), con la base di pietra chiara, e archi molto ribassati tra uno e l'altro
	var sp: float = T.P.sp / 10; var s := sp / 2; var prima := -1.0
	while s <= T.L:
		var q: Vector2 = T.xy(s, W - .35); var g: float = G.quota(q.x, q.y); var h: float = T.piano(s) - .33
		a.scatola(pq(C, q, g - .3), .36, .36, 1.75, an, PIETRA_C); a.scatola(pq(C, q, g + 1.45), .28, .28, h - g - 1.45, an, INTON)
		if prima >= 0:
			for k in 6:
				var u0 := lerpf(prima + .28, s - .28, k / 6.0); var u1 := lerpf(prima + .28, s - .28, (k + 1) / 6.0); var y := func(u: float) -> float: var z := (u - prima) / sp * 2 - 1; return .14 + .62 * z * z
				for lato: float in [1.0, -1.0]:
					var v := W - .35 + lato * .2; var h0: float = T.piano(u0) - .33; var h1: float = T.piano(u1) - .33
					a.quad(pq(C, T.xy(u0, v), h0 - y.call(u0)), pq(C, T.xy(u1, v), h1 - y.call(u1)), pq(C, T.xy(u1, v), h1), pq(C, T.xy(u0, v), h0), fuori * lato, INTON if lato > 0 else INTON.darkened(.12))
				a.quad(pq(C, T.xy(u0, W - .55), T.piano(u0) - .33 - y.call(u0)), pq(C, T.xy(u1, W - .55), T.piano(u1) - .33 - y.call(u1)), pq(C, T.xy(u1, W - .15), T.piano(u1) - .33 - y.call(u1)), pq(C, T.xy(u0, W - .15), T.piano(u0) - .33 - y.call(u0)), Vector3.DOWN, INTON.darkened(.2))
		prima = s; s += sp
## ringhiera tra due punti a quote assolute
static func ring(C: Node, fe: Object, p: Vector2, q: Vector2, hp: float, hq: float, alta := 1.0) -> void: Q3.T3.ringhiera(fe, pq(C, p, hp), pq(C, q, hq), 0.0, p.distance_to(q) / 10, .05, alta)
static func terrazza(C: Node, T, a: Object, det: Object, fe: Object, ogg: Dictionary) -> void:
	var W: float = T.larga; var S: Dictionary = T.scala; var an: float = T.P.ang; var v := W - .1
	# ringhiera lavorata coi pilastrini scuri ogni 4 m, interrotta dove arriva la scala
	var punti: Array = [.1]
	for i in T.tratti.size() - 1: var m: float = T.gradini(i).x * .14; punti.append(T.tratti[i][1] - m); punti.append(T.tratti[i][1] + m)
	punti.append(T.L - .1); var tutti: Array = []
	for i in punti.size() - 1:
		var n := maxi(1, roundi((punti[i + 1] - punti[i]) / 4.0))
		for k in n: tutti.append(lerpf(punti[i], punti[i + 1], float(k) / n))
	tutti.append(T.L - .1)
	for i in tutti.size():
		var s: float = tutti[i]; var aperto: bool = not S.is_empty() and s > S.s1 - .1 and s < S.s2 + .1
		if not aperto:
			a.scatola(pq(C, T.xy(s, v), T.piano(s - .01 if s > 1 else s)), .13, .13, 1.12, an, Color("#4b4a48")); a.scatola(pq(C, T.xy(s, v), T.piano(s) + 1.12), .17, .17, .07, an, Color("#5a5855"))
		if i == tutti.size() - 1: break
		var z: float = tutti[i + 1]; var p0: float = T.piano(s + .01); var p1: float = T.piano(z - .01)
		if S:
			if s < S.s1 and z > S.s1: z = S.s1
			elif s >= S.s1 - .01 and z <= S.s2 + .01: continue
			elif s < S.s2 and z > S.s2 and s > S.s1: s = S.s2
		ring(C, fe, T.xy(s, v), T.xy(z, v), p0, p1)
	for s: float in [.1, T.L - .1]: ring(C, fe, T.xy(s, .05), T.xy(s, v), T.piano(s), T.piano(s))
	# lanterne appese fuori, una ogni due pilastri; fioriere lungo la ringhiera
	for k in int(T.L / 8):
		var s := 2.0 + k * 8.0
		if S and s > S.s0 - 1 and s < S.s2 + 1: continue
		a.scatola(pq(C, T.xy(s, W + .25), T.piano(s) - .62), .03, .3, .04, an, FERRO); Q3.lanterna(det, pq(C, T.xy(s, W + .5), T.piano(s) - 1.05), 1.0)
	if S.is_empty(): return
	for k in 10:
		var s := 37.5 + k * 1.9; var c := pq(C, T.xy(s, W - .42), T.piano(s)); det.scatola(c, .7, .16, .3, an, Color("#8a5a42"))
		for j in 3: det.scatola(c + Vector3(T.P.c, 0, T.P.s) * (j - 1) * .42 + Vector3(0, .28, 0), .16, .14, .2 + .08 * (j % 2), an + j, [Color("#4f7a3a"), Color("#c0394f"), Color("#5f8a44")][(j + k) % 3])
	# tavoli del ristorante e tenda a righe
	for o in T.ost:
		var s: float = (o[0] + o[1]) / 2; ogg.tavolino.append([Transform3D(Basis(Vector3.UP, s), pq(C, T.xy(s, 2.6), T.piano(s))), Color.WHITE])
	for k in 14:
		var s0 := 43.4 + k; var h: float = T.piano(44.5) + .05; var col := Color("#8f2f35") if k % 2 else Color("#d9cdb8")
		for g: float in [1.0, -1.0]: a.quad(pq(C, T.xy(s0, .05), h + 3.1), pq(C, T.xy(s0 + 1, .05), h + 3.1), pq(C, T.xy(s0 + 1, 3.3), h + 2.5), pq(C, T.xy(s0, 3.3), h + 2.5), Vector3(0, g, 0), col if g > 0 else col.darkened(.25))
		a.quad(pq(C, T.xy(s0, 3.3), h + 2.28), pq(C, T.xy(s0 + 1, 3.3), h + 2.28), pq(C, T.xy(s0 + 1, 3.3), h + 2.5), pq(C, T.xy(s0, 3.3), h + 2.5), Vector3(T.P.ox, 0, T.P.oy), col)
	for s: float in [43.5, 48.0, 52.7, 57.3]: det.scatola(pq(C, T.xy(s, 3.25), T.piano(s)), .035, .035, T.piano(44.5) + 2.5 - T.piano(s), an, FERRO)
	# scala: basamento bianco, ventisei gradini, pianerottolo su pilastrini
	var n := 26; var vm: float = (S.v0 + S.v1) / 2; var hv: float = (S.v1 - S.v0) / 2; var alz: float = (S.qb - S.qa) / n; var ped: float = (S.s1 - S.s0) / n
	for i in n:
		var s: float = S.s0 + (i + .5) * ped; var h: float = S.qa + (i + 1) * alz; var giu: float = S.qa - .4 if i < 5 else h - .5
		a.scatola(pq(C, T.xy(s, vm), giu), ped / 2 + .01, hv, h - giu, an, Color("#e4dfd3") if i < 5 else Color("#a9a294"))
	a.scatola(pq(C, T.xy((S.s1 + S.s2) / 2, vm), S.qb - .25), (S.s2 - S.s1) / 2, hv, .25, an, CEMENTO)
	for s: float in [S.s1 + .2, S.s2 - .2]: var q: Vector2 = T.xy(s, S.v1 - .25); a.scatola(pq(C, q, G.quota(q.x, q.y) - .3), .16, .16, S.qb - G.quota(q.x, q.y) + .1, an, INTON)
	ring(C, fe, T.xy(S.s0, S.v1 - .05), T.xy(S.s1, S.v1 - .05), S.qa + alz, S.qb); ring(C, fe, T.xy(S.s0, S.v0 + .08), T.xy(S.s1, S.v0 + .08), S.qa + alz, S.qb)
	ring(C, fe, T.xy(S.s1, S.v1 - .05), T.xy(S.s2, S.v1 - .05), S.qb, S.qb); ring(C, fe, T.xy(S.s2, S.v1 - .05), T.xy(S.s2, W - .1), S.qb, S.qb)

static func blocco(C: Node, d: Dictionary, te: Object, a: Object, det: Object, tetti: Object, fe: Object, ogg: Dictionary, qui: Callable) -> void:
	for T in G.TERRAZZE: if qui.call(T.cx, T.cy): terrazza(C, T, a, det, fe, ogg)
	var g0: Vector2 = G.gar(43, 20)
	if qui.call(g0.x, g0.y): _piazza(C, te, a, det, ogg)

static func palma(C: Node, a: Object, q: Vector2, alta: float) -> void:
	var c := p3(C, q, -.1); C._cilindro(a, c, .24, alta, Color("#7d6a50"), 7); var k := c + Vector3(0, alta, 0); C._cilindro(a, k - Vector3(0, .5, 0), .36, .6, Color("#8a7550"), 7)
	for i in 16:
		var g := i * 2.399; var e := Vector3(cos(g), 0, sin(g)); var w := Vector3(-e.z, 0, e.x) * .3; var su := .9 - 1.5 * (i / 15.0); var m := k + e * 1.25 + Vector3(0, .55 + su * .7, 0); var z := k + e * 2.5 + Vector3(0, su * 1.3 - .5, 0)
		for h: float in [1.0, -1.0]: a.quad(k - w * .25, k + w * .25, m + w, m - w, Vector3(0, h, 0), Color("#5f8440")); a.quad(m - w, m + w, z + w * .15, z - w * .15, Vector3(0, h, 0), Color("#4f7436"))
## albero dalla chioma larga (o un cedro), a palle schiacciate
static func albero(C: Node, a: Object, q: Vector2, alto: float, r: float, col: Color, tronco := .35) -> void:
	var c := p3(C, q, -.2); C._cilindro(a, c, tronco, alto * .5, Color("#6a5540"), 7)
	for i in 5:
		var g := i * 2.4; var o := Vector3(cos(g), 0, sin(g)) * r * (.42 if i else 0.0); palla(a, c + o + Vector3(0, alto * (.68 if i else .78), 0), r * (.62 if i else .7), alto * .24, col.darkened(.09 * (i % 3)))
static func palla(a: Object, c: Vector3, r: float, h: float, col: Color) -> void:
	var P := func(i: int, j: int) -> Vector3: var t := TAU * i / 8; var f := -PI / 2 + PI * j / 4; return Vector3(cos(t) * cos(f) * r, sin(f) * h, sin(t) * cos(f) * r) * (1.0 + .1 * sin(i * 2.3 + j * 1.7))
	for j in 4:
		for i in 8:
			var n: Vector3 = (P.call(i, j) + P.call(i + 1, j + 1)).normalized(); var k := col.lightened(.1 * maxf(0, n.y)).darkened(.22 * maxf(0, -n.y))
			if j > 0: a.tri(c + P.call(i, j), c + P.call(i + 1, j), c + P.call(i + 1, j + 1), n, k)
			if j < 3: a.tri(c + P.call(i, j), c + P.call(i + 1, j + 1), c + P.call(i, j + 1), n, k)
static func cespuglio(C: Node, ogg: Dictionary, q: Vector2, s: float, h: float) -> void: ogg.cespuglio.append([C._tr(q.x, q.y, h * TAU, s), Color(.9, 1, .8), Color(5 / 8.0, h, 0, 0)])
static func aiuola(C: Node, a: Object, det: Object, ogg: Dictionary, L: Array, rose: bool, passo := 1.5) -> void:
	var P := PackedVector2Array(L.map(func(p) -> Vector2: return G.q4(p[0], p[1]))); var n := P.size()
	for i in n: Q3.muretto(C, a, P[i], P[(i + 1) % n], .16, .45, Color("#cfc6b4"))
	var bb := Rect2(P[0], Vector2.ZERO)
	for v in P: bb = bb.expand(v)
	var dentro := Geometry2D.offset_polygon(P, -6.0); var k := 0; var y := bb.position.y
	while y < bb.end.y:
		var x := bb.position.x
		while x < bb.end.x:
			k += 1; var q := Vector2(x + G.h2(k, 5) * 9, y + G.h2(k, 6) * 9)
			if dentro.size() and Geometry2D.is_point_in_polygon(q, dentro[0]):
				cespuglio(C, ogg, q, .5 + G.h2(k, 7) * .45, G.h2(k, 8))
				if rose: for j in 3: var e := Vector2.from_angle(j * 2.1 + k) * 4; det.scatola(p3(C, q + e, .5 + G.h2(k, j) * .3), .09, .09, .14, k, [Color("#c8324a"), Color("#e07a8c"), Color("#f0e6dc")][(j + k) % 3])
			x += passo * 10
		y += passo * 10

static func _piazza(C: Node, te: Object, a: Object, det: Object, ogg: Dictionary) -> void:

	aiuola(C, a, det, ogg, G.AIUOLA_SUD, true, 1.3); aiuola(C, a, det, ogg, G.AIUOLA_NORD, true, 1.7)
	albero(C, a, G.q4(G.ALBERONE[0], G.ALBERONE[1]), 8.5, 4.6, Color("#4f7a35"), .4); palma(C, a, G.q4(G.PALMA[0], G.PALMA[1]), 9.5)
	# panchine: base chiara rigata e seduta di legno
	for b in G.PANCHINE:
		var c := p3(C, Vector2(b[0], b[1]), -.1); var an: float = b[2]; var w := Vector3(-sin(an), 0, cos(an))
		a.scatola(c, .95, .24, .42, an, Color("#ddd6c6"))
		for k in 3: det.scatola(c + Vector3(0, .12 + k * .1, 0), .96, .25, .025, an, Color("#b5ad9c"))
		a.scatola(c + Vector3(0, .42, 0), 1.0, .29, .07, an, Color("#9a5b38")); a.scatola(c + Vector3(0, .5, 0) - w * .24, 1.0, .04, .36, an, Color("#8d5233"))
	# pali di sostegno degli alberi giovani
	for k in G.REALT:
		for t in G.REALT[k]:
			var q := Vector2(t[0], t[1]); var l := Vector2(q.x / 10 - 30280, q.y / 10 - 25177.5); var v := l.x * .879 - l.y * .477; var s := l.x * .477 + l.y * .879
			if t[2] != 26 or v < 12 or v > 48 or s < -8 or s > 82: continue
			var c := p3(C, q, -.1)
			for i in 3:
				var e := Vector3(cos(i * 2.09), 0, sin(i * 2.09)); var w := Vector3(-e.z, 0, e.x) * .045; var p := c + e * .62; var z := c + e * .12 + Vector3(0, 1.75, 0)
				det.quad(p - w, p + w, z + w, z - w, e, Color("#a9825a")); det.quad(p - w, p + w, z + w, z - w, -e, Color("#8f6c49"))
