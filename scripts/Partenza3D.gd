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
	var n0: int = a.V.size() + det.V.size() + fe.V.size()
	for T in G.TERRAZZE: if qui.call(T.cx, T.cy): terrazza(C, T, a, det, fe, ogg)
	var g0: Vector2 = G.gar(43, 20)
	if qui.call(g0.x, g0.y): _piazza(C, te, a, det, ogg)
	var g1: Vector2 = G.q4(215, 160)
	if qui.call(g1.x, g1.y): _giardini(C, a, det, fe, ogg)
	var n: int = (a.V.size() + det.V.size() + fe.V.size() - n0) / 3
	if n: print("Partenza3D: terrazza, piazza e aiuole %d triangoli" % n)

static func palma(C: Node, a: Object, q: Vector2, alta: float) -> void:
	var c := p3(C, q, -.1); C._cilindro(a, c, .24, alta, Color("#7d6a50"), 7); var k := c + Vector3(0, alta, 0); C._cilindro(a, k - Vector3(0, .5, 0), .36, .6, Color("#8a7550"), 7)
	for i in 16:
		var g := i * 2.399; var e := Vector3(cos(g), 0, sin(g)); var w := Vector3(-e.z, 0, e.x) * .3; var su := .9 - 1.5 * (i / 15.0); var m := k + e * 1.25 + Vector3(0, .55 + su * .7, 0); var z := k + e * 2.5 + Vector3(0, su * 1.3 - .5, 0)
		for h: float in [1.0, -1.0]: a.quad(k - w * .25, k + w * .25, m + w, m - w, Vector3(0, h, 0), Color("#5f8440")); a.quad(m - w, m + w, z + w * .15, z - w * .15, Vector3(0, h, 0), Color("#4f7436"))
## sasso o testa: una palla schiacciata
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
	var al: Vector2 = G.q4(G.ALBERONE[0], G.ALBERONE[1]); C._un_albero(ogg, al.x, al.y, 4.8, 2); palma(C, a, G.q4(G.PALMA[0], G.PALMA[1]), 9.5)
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

# ------------------------------------------------------------------ palazzi veri: contorno dei dati, facciate fatte a mano. x, y in metri da 30000, 25000; quote vere
const VERI := [11088, 10040, 1551, 7369, 6878, 10728, 7450, 7441, 7246, 16500, 7420, 10905]  # numero nei dati; se Gem cambia piani o tetto con l'editor tornano generici
const VETRO := Color("#232a30")
const LUCIA := [[449, 584.5], [461.5, 584.5], [462, 557], [445, 556.5], [445, 572.5], [449, 572.5]]

class Casa:  # dove si scrive un palazzo: tutti i pezzi prendono il suo numero, così si dirada intero
	var C: Node; var mu: Object; var a: Object; var det: Object; var te: Object; var tt: Object; var fe: Object
	func id(v: float) -> void:
		for q in [mu, a, det, te, tt, fe]: q.cur = v
	func p(x: float, y: float, h: float) -> Vector3: return Vector3(x + 30000 - C.O.x, h - C.q0, y + 25000 - C.O.y)
	func giro(P: Array) -> PackedVector2Array:
		var v := PackedVector2Array(P.map(func(q) -> Vector2: return Vector2(q[0], q[1])))
		if Case3D.area(v) < 0: v.reverse()
		return v
	## muri ciechi tutto attorno e tetto piano; torna i lati
	func corpo(P: Array, da: float, a_: float, col: Color, tetto := "piano", tcol := Color("#b9b2a5")) -> Array:
		var v := giro(P); var out := []
		for i in v.size(): var l := Lato.new(self, v[i], v[(i + 1) % v.size()]); out.append(l); l.muro(0, l.L, da, a_, col)
		var q := PackedVector2Array()
		for z in v: q.append(z + Vector2(30000, 25000) - C.O)
		if tetto == "piano":
			C._piano(q, a_ - C.q0, tcol, a)
			for l in out: l.scat(a, 0, l.L, a_ - .02, a_ + .28, .12, col.darkened(.12), -.2)
		return out
class Lato:
	var K: Casa; var da: Vector2; var u: Vector2; var n: Vector2; var L: float; var ang: float; var N: Vector3
	func _init(k: Casa, p: Vector2, q: Vector2) -> void: K = k; da = p; L = p.distance_to(q); u = (q - p) / maxf(L, .01); n = Vector2(u.y, -u.x); ang = u.angle(); N = Vector3(n.x, 0, n.y)
	func pt(s: float, h: float, fuori := 0.0) -> Vector3: var w := da + u * s + n * fuori; return K.p(w.x, w.y, h)
	func muro(s0: float, s1: float, h0: float, h1: float, col: Color, fuori := 0.0) -> void:
		var c := col; c.a = .5; K.mu.quad(pt(s0, h0, fuori), pt(s1, h0, fuori), pt(s1, h1, fuori), pt(s0, h1, fuori), N, c, Vector2(s0 / 3, 3), Vector2(s1 / 3, 3), Vector2(s1 / 3, 3 + h1 - h0), Vector2(s0 / 3, 3 + h1 - h0), Vector2(.37, 302))
	func rett(arr: Object, s0: float, s1: float, h0: float, h1: float, col: Color, fuori := .03) -> void: arr.quad(pt(s0, h0, fuori), pt(s1, h0, fuori), pt(s1, h1, fuori), pt(s0, h1, fuori), N, col)
	func scat(arr: Object, s0: float, s1: float, h0: float, h1: float, sporge: float, col: Color, dentro := 0.0) -> void: arr.scatola(pt((s0 + s1) / 2, h0, (sporge + dentro) / 2), (s1 - s0) / 2, (sporge - dentro) / 2, h1 - h0, ang, col)
	## finestra col centro in s: cornice, vetro, tapparella o persiana giù di una parte
	func fin(s: float, h: float, w: float, al: float, tap: Color, giu := .5, arco := false) -> void:
		rett(K.det, s - w / 2 - .09, s + w / 2 + .09, h - .09, h + al + .09, Color("#ddd5c6"), .02); rett(K.a, s - w / 2, s + w / 2, h, h + al, VETRO, .035)
		if giu > 0: rett(K.det, s - w / 2, s + w / 2, h + al * (1 - giu), h + al, tap, .05)
		if arco: Q3.arco(K.a, pt(s, h + al, .035), Vector3(u.x, 0, u.y), N, w / 2, w / 2, VETRO, 6)
	func balcone(s0: float, s1: float, h: float, prof: float, col: Color, alta := 1.0) -> void:
		scat(K.a, s0, s1, h - .18, h, prof, col); var z := .08
		for r in [[s0 + z, z, s0 + z, prof - z], [s0 + z, prof - z, s1 - z, prof - z], [s1 - z, prof - z, s1 - z, z]]: var A := pt(r[0], h, r[1]); var B := pt(r[2], h, r[3]); Q3.T3.ringhiera(K.fe, A, B, 0.0, A.distance_to(B), .05, alta)
	func tondo(s: float, h: float, r: float, col: Color) -> void:  # balcone a mezzo cerchio, col parapetto di ferro
		var U := Vector3(u.x, 0, u.y); var c := pt(s, h)
		for i in 5:
			var e := (U * cos(PI * i / 5) + N * sin(PI * i / 5)) * r; var f := (U * cos(PI * (i + 1) / 5) + N * sin(PI * (i + 1) / 5)) * r; var g := Vector3(0, -.2, 0); var m := (e + f).normalized()
			K.a.tri(c, c + e, c + f, Vector3.UP, col); K.a.tri(c + g, c + e + g, c + f + g, Vector3.DOWN, col.darkened(.2)); K.a.quad(c + e + g, c + f + g, c + f, c + e, m, col)
			K.det.quad(c + e * .98, c + f * .98, c + f * .98 + Vector3(0, .95, 0), c + e * .98 + Vector3(0, .95, 0), m, Color("#6d5a4c")); K.det.quad(c + e * .97, c + f * .97, c + f * .97 + Vector3(0, .95, 0), c + e * .97 + Vector3(0, .95, 0), -m, Color("#5c4b40"))
	func scritta(s: String, c: float, h: float, alt: float, col: Color, fuori := .08) -> void: Arr3.scritta(K.a, s, pt(c, h, fuori), Vector3(-u.x, 0, -u.y), alt, col)
	func tenda(s0: float, s1: float, h: float, giu: float, prof: float, col: Color) -> void:
		for g: float in [1.0, -1.0]: K.a.quad(pt(s0, h, .05), pt(s1, h, .05), pt(s1, h - giu, prof), pt(s0, h - giu, prof), Vector3(0, g, 0), col if g > 0 else col.darkened(.3))
		rett(K.a, s0, s1, h - giu - .25, h - giu, col.darkened(.08), prof); rett(K.a, s1, s0, h - giu - .25, h - giu, col.darkened(.3), prof - .01)
const Case3D := preload("res://scripts/Case3D.gd")
const Arr3 := preload("res://scripts/Arredi3D.gd")

static func lato(L: Array, x: float, y: float) -> Lato:  # il lato più vicino a un punto
	var b: Lato = null; var bd := INF
	for l: Lato in L: var q := Vector2(x, y); var d := q.distance_to(Geometry2D.get_closest_point_to_segment(q, l.da, l.da + l.u * l.L)); if d < bd: bd = d; b = l
	return b
static func palazzi(C: Node, d: Dictionary, veri: Array, mu: Object, a: Object, det: Object, te: Object, tt: Object, fe: Object, ogg: Dictionary) -> void:
	var tr := func() -> int: return (mu.V.size() + a.V.size() + det.V.size() + te.V.size() + tt.V.size() + fe.V.size()) / 3
	for f in veri:
		var n0: int = tr.call()
		var K := Casa.new(); K.C = C; K.mu = mu; K.a = a; K.det = det; K.te = te; K.tt = tt; K.fe = fe; var id := float(f.bi + 1); K.id(id); var top := 0.0
		match int(f.bi):
			11088: top = _logudoro(K, ogg)
			10040: top = _polo(K, ogg)
			1551: top = _comune(K)
			7369: top = _condomini(K, ogg)
			6878: top = _chiaro(K)
			10728: top = _santa_lucia(K)
			10905: top = load("res://scripts/Distributori3D.gd").palazzo_lungo(K, ogg)  # 0.16.2
			_: top = load("res://scripts/Luoghi3D.gd").palazzo(int(f.bi), K, ogg)  # 0.16.1
		d.edif.append(C._ingombro(f, id, top - C.q0)); K.id(0.0)
		print("Partenza3D: palazzo %d, %d triangoli" % [f.bi, tr.call() - n0])

static func _logudoro(K: Casa, ogg: Dictionary) -> float:
	var g := 357.3; var t := g + 7.4; var col := Color("#dcc8a6"); var L := K.corpo([[286.5, 124], [271, 125.5], [273.5, 158], [311.5, 156.5], [302.5, 139], [293, 139], [293.5, 145], [288.5, 145.5]], 349.0, t, col)
	var F := lato(L, 292, 157.2); var su: float = F.L; var dir := 1.0 if F.u.x > 0 else -1.0; var S := func(x: float) -> float: return (x - F.da.x) / F.u.x
	# porticato chiuso: vetri scuri tra pilastri, fascia di pietra, finestre basse e larghe sopra
	F.rett(K.a, 1.2, su - 1.2, g - .2, g + 3.3, Color("#3b3430"), .02); F.scat(K.a, 0, su, g + 3.3, g + 3.75, .3, Color("#cdb68f")); F.scat(K.a, 0, su, t - .25, t + .3, .25, Color("#cdb68f"))
	var x := 274.6
	while x < 311.4:
		if absf(x - 287.2) > 1.7 and absf(x - 294.9) > 1.7: F.scat(K.a, S.call(x) - .28, S.call(x) + .28, g - 2.5 if x < 283 else g - .6, g + 3.4, .28, Color("#d4bf9b"))
		x += 3.05
	for k in 8: var s := 3.0 + k * 4.5; F.fin(s, g + 4.7, 2.2, 1.15, Color("#8d8577"), .35)
	F.scat(K.a, S.call(291.0) - 1.5, S.call(291.0) + 1.5, g + .45, g + 2.9, .1, Color("#6b4a33")); F.scritta("PALAZZI LOGUDORO", S.call(291.0), g + 3.52, .28, Color("#4a3b2c"), .33)
	for l in G.GRADINATE: if l.tipo == "logudoro": Q3.gradinata(K.C, K.a, l, Color("#cdbf9f"))
	# lato della discesa: serrande, gommista e tipografia
	var D := lato(L, 272, 140)
	for k in 4:
		var s := 4.5 + k * 7.6; var w := D.da + D.u * s + D.n * 1.0; var h: float = G.quota((w.x + 30000) * 10, (w.y + 25000) * 10) - .1
		D.scat(K.a, s - 1.9, s + 1.9, h, h + 2.9, .07, [Color("#8b9196"), Color("#5f7f9a"), Color("#8b9196"), Color("#7c8a6e")][k])
		for j in 5: D.rett(K.det, s - 1.85, s + 1.85, h + .5 * j + .3, h + .5 * j + .34, Color("#5f6468"), .08)
		if k in [1, 2]: D.scat(K.a, s - 2.0, s + 2.0, h + 3.05, h + 3.65, .1, Color("#e9e4d6")); D.scritta("GOMMISTA" if k == 1 else "TIPOGRAFIA", s, h + 3.35, .34, Color("#274a78") if k == 1 else Color("#7a2b2b"), .13)
		D.fin(s, t - 1.9, 1.6, 1.0, Color("#8d8577"))
	# i palazzi alti, più indietro
	var top := _torre(K, [[275, 126.9], [277.2, 154.2], [289.5, 153.5], [288.9, 146.9], [287.3, 147], [285.3, 126.2]], t, 5); _torre(K, [[291.8, 146.6], [292.2, 153.3], [306, 152.4], [302.6, 145.8]], t, 4)
	for q in [[281.0, 161.6], [299.5, 160.4]]: ogg.panchina.append([K.C._tr((q[0] + 30000) * 10, (q[1] + 25000) * 10, 0.0, 1.0), Color.WHITE])
	return top
static func _torre(K: Casa, P: Array, t: float, piani: int) -> float:
	var col := Color("#e3c5a6"); var h := t + piani * 3.05 + .5
	for l: Lato in K.corpo(P, t - .1, h, col):
		var n := int((l.L - .8) / 3.6)
		if n < 1: continue
		l.scat(K.a, 0, l.L, h - .35, h + .35, .35, Color("#efe3cf"), -.1)
		for i in n:
			var s := (i + .5) * l.L / n
			for j in piani:
				var y := t + .55 + j * 3.05; var fronte := l.n.y > .5 or l.n.x > .8
				for k: float in [-.62, .62]: l.fin(s + k, y, .8, 1.5, Color("#9b6b4a"), .3 if (i + j) % 3 else .8, true)
				if fronte: l.tondo(s, y - .05, 1.5, col.lightened(.1))
	return h

static func _polo(K: Casa, ogg: Dictionary) -> float:
	# a ovest il commissariato: quattro piani gialli, balconi spigolosi che girano l'angolo
	var g := 357.7; var t := g + 13.3; var gi := Color("#f0cf85"); var W := K.corpo([[231.5, 149.5], [232.5, 158], [237.5, 161.5], [250, 160.3], [250, 147.7]], 350.5, t, gi); var bianco := Color("#efe9dc")
	for l: Lato in W: l.scat(K.a, -.3, l.L + .3, t - .1, t + .18, .5, Color("#b0664a"), -.3)
	var F := lato(W, 244, 160.8); var A := lato(W, 235, 159.8); var O := lato(W, 232, 154); var N := lato(W, 241, 148.6); var S := func(x: float) -> float: return (x - F.da.x) / F.u.x
	for j in 3:
		var h := g + 3.5 + j * 3.2
		for l: Lato in [A, O]: l.balcone(-.25, l.L + .25, h, 1.25, bianco)
		F.balcone(minf(S.call(237.5), S.call(247.5)) - .1, maxf(S.call(237.5), S.call(247.5)), h, 1.25, bianco)
		for x: float in [239.5, 242.8, 246.0, 248.7]: F.fin(S.call(x), h + (.05 if x < 248 else .9), 1.0, 2.1 if x < 248 else 1.25, Color("#8a8f86"), .35 if (int(x) + j) % 2 else .7)
		A.fin(A.L / 2, h + .05, 1.1, 2.1, Color("#8a8f86"), .4)
		for s: float in [2.2, 6.2]: O.fin(s, h + .05, 1.1, 2.1, Color("#8a8f86"), .5)
		for k in 5: N.fin(2.2 + k * 3.5, h + .8, 1.1, 1.4, Color("#8a8f86"), .4)
	for x: float in [243.4, 246.0, 248.5]: F.fin(S.call(x), g + 1.0, 1.1, 1.5, Color("#6c7076"), 0.0)
	for k in 4: F.rett(K.det, S.call(245.55 + k * .3) - .02, S.call(245.55 + k * .3) + .02, g + 1.0, g + 2.5, FERRO, .07)
	O.fin(3.0, g + 1.0, 1.1, 1.5, Color("#6c7076"), .2); O.fin(6.2, g + 1.0, 1.1, 1.5, Color("#6c7076"), .2)
	# stemma di pietra sopra il portone, targa e due bandiere
	var c: float = S.call(240.0); F.scat(K.a, c - .55, c + .55, g + 2.75, g + 3.2, .12, Color("#d9cba8")); F.scat(K.a, c - .2, c + .2, g + 2.7, g + 3.3, .18, Color("#c7b489")); F.scat(K.a, c + 1.45, c + 2.75, g + 2.35, g + 2.75, .08, Color("#e8ecef")); F.scritta("POLIZIA", c + 2.1, g + 2.55, .24, Color("#1f4f8f"), .1)
	for k in 2:
		var s := c - 1.0 - k * .9 * signf(F.u.x); var cols := [Color("#2f8a4a"), Color("#f2efe6"), Color("#c8393c")] if k == 0 else [Color("#2c4fa3"), Color("#2c4fa3"), Color("#2c4fa3")]
		F.scat(K.a, s - .02, s + .02, g + 4.9, g + 4.94, 2.2, FERRO, 1.2)
		for j in 3: for z: float in [.01, -.01]: K.a.quad(F.pt(s + z, g + 3.5, 1.4 + j * .26), F.pt(s + z, g + 3.5, 1.66 + j * .26), F.pt(s + z, g + 4.9, 1.66 + j * .26), F.pt(s + z, g + 4.9, 1.4 + j * .26), Vector3(F.u.x, 0, F.u.y) * signf(z), cols[j])
	# a est il bar: due piani, terrazza sul tetto, tenda rossa lunga coi tavolini
	var b := 357.9; var tb := b + 7.0; var E := K.corpo([[250, 160.3], [268.5, 158.5], [267.5, 146], [250, 147.7]], 350.0, tb, Color("#f2c877")); var B := lato(E, 259, 159.4); var R := lato(E, 268, 152); var T := func(x: float) -> float: return (x - B.da.x) / B.u.x
	for l: Lato in [B, R]:
		l.scat(K.a, 0, l.L, tb, tb + .55, .0, Color("#f2c877"), -.22); Q3.T3.ringhiera(K.fe, l.pt(.1, tb + .55, -.1), l.pt(l.L - .1, tb + .55, -.1), 0.0, l.L, .2, .5)
	for x: float in [252.5, 257.3, 266.0]: B.fin(T.call(x), b + 4.3, 1.1, 1.6, Color("#3f7a55"), 1.0)
	B.fin(T.call(261.6), b + 3.65, 1.1, 2.3, Color("#3f7a55"), 1.0); B.balcone(T.call(261.6) - 1.3, T.call(261.6) + 1.3, b + 3.6, 1.0, Color("#f0ddb0"))
	for s: float in [3.0, 6.3, 9.6]: R.fin(s, b + 4.2, 1.1, 1.4, Color("#3f7a55"), .8)
	var q0: float = minf(T.call(252.5), T.call(267.5)); var q1: float = maxf(T.call(252.5), T.call(267.5)); var ros := Color("#8f2a33")
	B.tenda(q0, q1, b + 3.25, .75, 3.4, ros); B.scritta("BAR POLO", (q0 + q1) / 2, b + 2.37, .2, Color("#f1e6d2"), 3.43); B.rett(K.a, q0 + .4, T.call(261) - 1.4 if B.u.x > 0 else T.call(261) - 1.4, b + .3, b + 2.5, VETRO, .03); B.rett(K.a, T.call(261) + 1.4, q1 - .3, b + .3, b + 2.5, VETRO, .03)
	for s: float in [q0 + .1, (q0 + q1) / 2, q1 - .1]: K.det.scatola(B.pt(s, b - .3, 3.3), .03, .03, 2.8, 0.0, FERRO)
	for v in G.POLO_TAV: ogg.tavolino.append([K.C._tr((v[0] + 30000) * 10, (v[1] + 25000) * 10, v[0], 1.0), Color.WHITE])
	return t

static func _comune(K: Casa) -> float:
	var g := 358.5; var t := g + 13.4; var col := Color("#f1ead9"); var pil := Color("#e2d8c3"); var ta := Color("#8f9290"); var rosa := Color("#cdb0a0")
	var A := K.corpo([[187.5, 155.5], [191.4, 175.6], [205, 173.5], [201, 153]], 356.5, t, col, "", Color.WHITE); var R := Color("#b4674b")
	K.C._tetto_contorno(_loc(K, [[187.2, 155.1], [191.1, 176], [205.5, 173.9], [201.3, 152.5]]), t - K.C.q0, R, K.tt)
	for l: Lato in [lato(A, 203, 163), lato(A, 194, 154.2)]:
		var n := 5 if l.L > 15 else 3; var w := l.L / n
		l.scat(K.a, 0, l.L, 356.5, g + 1.25, .08, rosa); l.scat(K.a, -.3, l.L + .3, t - .3, t, .45, pil, -.1)
		for i in n + 1: l.scat(K.a, clampf(i * w - .17, 0, l.L - .34), clampf(i * w - .17, 0, l.L - .34) + .34, g + 1.25, t - .3, .16, pil)
		for i in n:
			for j in 4:
				var h := g + 1.45 + j * 3.2; var al := 1.35 if j < 3 else 1.15
				for k: float in [-.92, .92]: l.fin((i + .5) * w + k, h, 1.35 if j < 3 else .95, al, ta, [.25, .6, .9, .45][(i * 2 + j + int(k > 0)) % 4])
	var F := lato(A, 203, 163); F.scritta("Comune di Ozieri", F.L / 2, g + 4.02, .62, Color("#3c3a38"), .1)
	# a sud il corpo più alto, con la loggia in cima e l'ingresso
	var tb := g + 16.6; var B := K.corpo([[191, 175.8], [189.5, 178.5], [192.5, 192], [212.5, 192], [208.5, 173], [205, 173.5]], 356.5, tb, col); var E := lato(B, 210.5, 182); var N := lato(B, 206.8, 173.2)
	E.scat(K.a, 0, E.L, 356.5, g + 1.25, .08, rosa); E.scat(K.a, -.3, E.L + .3, tb - .35, tb + .3, .5, Color("#a5806a"), -.1)
	for j in 4:
		for i in 5: E.fin((i + .5) * E.L / 5, g + 1.45 + j * 3.2 + (2.2 if j == 0 else 0.0), 1.6, 1.35 if j else .9, ta, [.3, .7, .5][(i + j) % 3])
	E.rett(K.a, .8, E.L - .8, tb - 3.0, tb - .55, Color("#5b5148"), .03)
	for i in 6: E.scat(K.a, .7 + i * (E.L - 1.7) / 5, 1.0 + i * (E.L - 1.7) / 5, tb - 3.0, tb - .5, .12, pil)
	Q3.T3.ringhiera(K.fe, E.pt(.8, tb - 3.0, .1), E.pt(E.L - .8, tb - 3.0, .1), 0.0, E.L, .05, .95)
	N.scat(K.a, 0, N.L, g + 3.0, g + 3.25, 1.3, pil)
	# dietro, sulla salita, il corpo basso
	K.corpo([[192.5, 192], [194.5, 201.5], [200, 205], [209.5, 203.5], [207.5, 193], [207.3, 192]], 358.0, g + 13.0, col)
	return tb
static func _loc(K: Casa, P: Array) -> PackedVector2Array:
	var q := PackedVector2Array()
	for z in K.giro(P): q.append(z + Vector2(30000, 25000) - K.C.O)
	return q

static func _condomini(K: Casa, ogg: Dictionary) -> float:
	var g := 355.7; var t := g + 3.9 + 6 * 3.05; var col := Color("#d9bd9f"); var bal := Color("#cdbda4"); var ver := Color("#6b7350")
	var L := K.corpo([[240, 95.5], [226, 97], [228.5, 121.5], [227, 121.5], [229.5, 145.5], [236.5, 145], [236.5, 144], [248, 143], [247.5, 136], [241.5, 136.5], [239, 107.5], [243.5, 107], [243.5, 108.5], [249, 108], [249, 106.5], [256.5, 106], [255.5, 94]], 344.5, t, col)
	for l: Lato in L:
		if l.L < 4: continue
		var ovest := l.n.x < -.8; var n := maxi(1, int(l.L / 4.0)); var w := l.L / n
		if ovest: l.scat(K.a, 0, l.L, g + 3.3, g + 3.75, .25, bal); l.rett(K.a, 0, l.L, g - .5, g + 3.3, Color("#8a5f4c"), .02)
		for j in 6:
			var h := g + 3.9 + j * 3.05
			for i in n:
				var s := (i + .5) * w
				if ovest and i % 3 != 2: l.fin(s - .7, h + .05, 1.0, 2.15, Color("#c47a3d"), .5 if (i + j) % 2 else 1.0); l.fin(s + .9, h + .9, 1.0, 1.3, Color("#c47a3d"), .7)
				else:
					l.fin(s, h + .9, 1.1, 1.35, Color("#a8743f"), .6)
					if ovest: l.rett(K.det, s + .75, s + 1.35, h, h + 2.9, ver, .03); l.rett(K.det, s - 1.35, s - .75, h, h + 2.9, ver, .03)
			if ovest:
				for i in range(0, n, 3): l.balcone(i * w + .15, minf(i + 2, n) * w - .15, h, 1.35, bal)
		if ovest:  # negozi: vetrine, tende e insegne senza nomi
			for i in n:
				var s := (i + .5) * w; var vicino := false
				for o in K.C.PORTE_ID.get(7370.0, []): vicino = vicino or absf((o.P0 / 10 - Vector2(30000, 25000) - l.da).dot(l.u) - s) < 2.6  # le porte 3D (non G.POIS: qui siamo in un thread)
				if vicino: continue
				l.rett(K.a, s - 1.5, s + 1.5, g + .25, g + 2.6, VETRO, .04)
				if i % 2: l.tenda(s - 1.7, s + 1.7, g + 2.95, .5, 1.2, [Color("#8a2e35"), Color("#3c6a55")][i / 2 % 2])
				else: l.scat(K.a, s - 1.6, s + 1.6, g + 2.7, g + 3.2, .1, [Color("#e9dfc8"), Color("#41607e")][i / 2 % 2])
	return t
static func _chiaro(K: Casa) -> float:  # l'edificio chiaro più basso, sul muro di pietra
	var g := 358.4; var t := g + 11.0; var col := Color("#ece0cc")
	for l: Lato in K.corpo([[188.5, 112], [186.5, 112.5], [186.5, 114.5], [182, 115], [189, 150.5], [199.5, 148.5], [192.5, 113.5], [189, 114]], 353.5, t, col):
		if l.L < 6 or l.n.x < -.5: continue
		var n := int(l.L / 3.6); l.scat(K.a, 0, l.L, t - .2, t + .15, .5, Color("#b58a73"), -.1)
		if l.L > 20: l.scat(K.a, 0, l.L, 353.5, g + .6, .12, Color("#9c8f7c")); l.balcone(l.L * .15, l.L * .75, g + 6.5, 1.0, Color("#e4d6bf"))
		for i in n:
			for j in 3: l.fin((i + .5) * l.L / n, g + 1.1 + j * 3.15, 2.0, 1.3, Color("#9a9186"), [.3, .6, .9][(i + j) % 3])
	return t

## Santa Lucia, com'è dall'alto: navata a due falde, ali più basse, transetto, campanile quadrato con la guglia di pietra e la statua
static func _santa_lucia(K: Casa) -> float:
	var g := 388.0; var base := 385.5; var col := Color("#ecdfc4"); var gri := Color("#9b958a"); var rosso := Color("#b56a4a")
	var falda := func(P: Array, hs: Array) -> void:  # un piano inclinato: punti e quote
		var A: Vector3 = K.p(P[0][0], P[0][1], hs[0]); var B: Vector3 = K.p(P[1][0], P[1][1], hs[1]); var Cc: Vector3 = K.p(P[2][0], P[2][1], hs[2]); var D: Vector3 = K.p(P[3][0], P[3][1], hs[3]); var n := (B - A).cross(D - A).normalized(); n *= signf(n.y); var l := A.distance_to(B); var m := A.distance_to(D)
		K.tt.quad(A, B, Cc, D, n, rosso, Vector2(0, 0), Vector2(l, 0), Vector2(l, m), Vector2(0, m)); K.a.quad(A, B, Cc, D, -n, gri)
	var nave := func(x0: float, x1: float, y0: float, y1: float, h: float, colmo: float, lungo_y: bool) -> Array:
		var L := K.corpo([[x0, y0], [x1, y0], [x1, y1], [x0, y1]], base, h, col, ""); var s := .35
		if lungo_y:
			var m := (x0 + x1) / 2; var z := h - (colmo - h) / (m - x0) * s
			falda.call([[x0 - s, y0 - s], [x0 - s, y1 + s], [m, y1 + s], [m, y0 - s]], [z, z, colmo, colmo]); falda.call([[x1 + s, y0 - s], [x1 + s, y1 + s], [m, y1 + s], [m, y0 - s]], [z, z, colmo, colmo])
		else:
			var m := (y0 + y1) / 2; var z := h - (colmo - h) / (m - y0) * s
			falda.call([[x0 - s, y0 - s], [x1 + s, y0 - s], [x1 + s, m], [x0 - s, m]], [z, z, colmo, colmo]); falda.call([[x0 - s, y1 + s], [x1 + s, y1 + s], [x1 + s, m], [x0 - s, m]], [z, z, colmo, colmo])
		for l: Lato in L:
			if (absf(l.n.y) > .5) == lungo_y: K.a.tri(l.pt(0, h), l.pt(l.L, h), l.pt(l.L / 2, colmo), l.N, col)
			else: l.scat(K.a, 0, l.L, h - .55, h - .05, .12, gri)
			if (absf(l.n.y) > .5) == lungo_y: l.scat(K.a, 0, l.L, h - .3, h + .05, .12, gri)
		return L
	var N: Array = nave.call(452.3, 458.7, 560.5, 584.5, g + 12.0, g + 14.3, true); var T: Array = nave.call(449.2, 461.7, 565.5, 573.0, g + 11.0, g + 13.4, false)
	# ali a una falda e corpi bassi a nord
	for q in [[449.05, 452.3, 573.0, 584.3, true], [458.7, 461.55, 573.0, 584.3, false], [458.7, 461.9, 557.1, 565.5, false], [445.05, 452.3, 556.6, 572.4, true]]:
		var h0 := g + 5.6; var h1 := g + 7.6; var x0: float = q[0]; var x1: float = q[1]
		for l: Lato in K.corpo([[x0, q[2]], [x1, q[2]], [x1, q[3]], [x0, q[3]]], base, h0, col, ""):
			if absf(l.n.x) > .5 and (l.n.x < 0) == q[4]:
				l.scat(K.a, 0, l.L, h0 - .45, h0 - .05, .1, gri); var n := maxi(1, int(l.L / 3.6))
				for i in n: l.fin((i + .5) * l.L / n, g + 2.6, .8, 1.5, gri, 0.0, true)
			elif absf(l.n.y) > .5: var alto_a := (l.n.y > 0) == (l.u.x > 0) if false else true; var P := [l.pt(0, h0), l.pt(l.L, h0)]; var s_alto: float = l.L if (l.u.x > 0) == q[4] else 0.0; K.a.tri(P[0], P[1], l.pt(s_alto, h1), l.N, col)
		var b: float = x0 - .35 if q[4] else x1 + .35; var c: float = x1 if q[4] else x0; falda.call([[b, q[2] - .2], [b, q[3] + .2], [c, q[3] + .2], [c, q[2] - .2]], [h0 - .2, h0 - .2, h1, h1])
	K.corpo([[452.3, 556.8], [458.7, 557.0], [458.7, 560.5], [452.3, 560.5]], base, g + 6.5, col)
	# finestre a mezzaluna in alto, rosone e portale a sud
	for l: Lato in N:
		if absf(l.n.x) > .5: for i in 3: Q3.arco(K.a, l.pt((i + .6) * 3.4 if l.n.x > 0 else l.L - (i + .6) * 3.4, g + 9.3, .05), Vector3(l.u.x, 0, l.u.y), l.N, .85, .85, VETRO, 8)
	for l: Lato in T: if absf(l.n.x) > .5: Q3.arco(K.a, l.pt(l.L / 2, g + 8.6, .05), Vector3(l.u.x, 0, l.u.y), l.N, 1.2, 1.2, VETRO, 8); l.fin(l.L / 2, g + 3.2, 1.1, 2.4, gri, 0.0, true)
	var S := lato(N, 455.5, 584.5); var c := S.L / 2; var U := Vector3(S.u.x, 0, S.u.y); var gs := 387.6
	S.scat(K.a, c - 1.35, c + 1.35, gs - .6, gs + 3.5, .25, gri); S.scat(K.a, c - 1.0, c + 1.0, gs - .6, gs + 2.9, .3, Color("#5b3b25")); S.scat(K.a, c - 1.7, c + 1.7, gs + 3.5, gs + 3.8, .4, gri); Q3.arco(K.a, S.pt(c, gs + 3.85, .2), U, S.N, 1.3, 1.3, Color("#cfc2a6"), 8)
	for k in 12: var p := S.pt(c, g + 8.2, .06); K.a.tri(p, p + (U * cos(TAU * k / 12) + Vector3(0, sin(TAU * k / 12), 0)) * 1.15, p + (U * cos(TAU * (k + 1) / 12) + Vector3(0, sin(TAU * (k + 1) / 12), 0)) * 1.15, S.N, VETRO)
	Q3.ghiera(K.a, S.pt(c, g + 8.2, .08), U, S.N, 1.1, 1.35, .06, gri, 8); Q3.ghiera(K.a, S.pt(c, g + 8.2, .08), -U, S.N, 1.1, 1.35, .06, gri, 0)
	for k: float in [.25, S.L - .25]: S.scat(K.a, k - .25, k + .25, base, g + 12.0, .18, gri)
	return _campanile_lucia(K, g, base, col, gri)
static func _campanile_lucia(K: Casa, g: float, base: float, col: Color, gri: Color) -> float:
	var x: float = G.LUCIA_C[0]; var y: float = G.LUCIA_C[1]; var r := 1.8; var h := g + 20.0
	for l: Lato in K.corpo([[x - r, y - r], [x + r, y - r], [x + r, y + r], [x - r, y + r]], base, h, col, ""):
		for k in 3: l.scat(K.a, -.12, l.L + .12, [g + 7.0, g + 13.6, h - .35][k], [g + 7.3, g + 13.9, h + .15][k], .14 + .14 * int(k == 2), gri)
		for s: float in [0.0, l.L - .4]: l.scat(K.a, s, s + .4, base, h - .35, .07, gri.lightened(.25))
		l.fin(l.L / 2, g + 14.6, 1.15, 2.6, gri, 0.0, true); l.fin(l.L / 2, g + 9.0, .5, 1.3, gri, 0.0)  # cella campanaria
		var c := l.pt(l.L / 2, g + 12.3, .1); var U := Vector3(l.u.x, 0, l.u.y)  # orologio
		for k in 12: K.a.tri(c, c + (U * cos(TAU * k / 12) + Vector3(0, sin(TAU * k / 12), 0)) * .85, c + (U * cos(TAU * (k + 1) / 12) + Vector3(0, sin(TAU * (k + 1) / 12), 0)) * .85, l.N, Color("#f4f0e4"))
		l.rett(K.a, l.L / 2 - .04, l.L / 2 + .04, g + 12.3, g + 12.95, FERRO, .13); l.rett(K.a, l.L / 2 - .04, l.L / 2 + .45, g + 12.26, g + 12.34, FERRO, .13)
		for s in 6: K.det.scatola(l.pt(.3 + s * .6, h + .15, .05), .09, .09, .75, l.ang, gri.lightened(.3))
		l.scat(K.a, 0, l.L, h + .9, h + 1.05, .18, gri, -.1)
	var v := h + .1; K.a.scatola(K.p(x, y, v), 2.0, 2.0, .06, 0.0, gri); var P := func(rr: float, hh: float, i: int) -> Vector3: return K.p(x + cos(TAU * (i + .5) / 8) * rr, y + sin(TAU * (i + .5) / 8) * rr, hh)
	for q in [[1.35, v, 1.35, v + 1.8, col], [1.55, v + 1.8, .28, v + 9.2, Color("#b9ab92")]]:  # tamburo e guglia di pietra
		for i in 8: var n: Vector3 = P.call(1.0, 0.0, i) + P.call(1.0, 0.0, i + 1) - 2 * K.p(x, y, 0.0); n.y = (q[0] - q[2]) / (q[3] - q[1]) * n.length(); K.a.quad(P.call(q[0], q[1], i), P.call(q[0], q[1], i + 1), P.call(q[2], q[3], i + 1), P.call(q[2], q[3], i), n.normalized(), (q[4] as Color).darkened(.05 * (i % 2)))
	# la statua: una figura col manto e la croce in mano
	var z := v + 9.2; var m := Color("#d8d2c4"); K.a.scatola(K.p(x, y, z), .4, .4, .35, 0.0, gri); K.C._cilindro(K.a, K.p(x, y, z + .35), .42, 1.0, m, 7); K.C._cilindro(K.a, K.p(x, y, z + 1.3), .32, .75, m.lightened(.05), 7); palla(K.a, K.p(x, y, z + 2.3), .22, .26, m.lightened(.1))
	K.a.scatola(K.p(x + .5, y, z + .9), .05, .05, 2.3, 0.0, FERRO); K.a.scatola(K.p(x + .5, y, z + 2.55), .38, .05, .1, 0.0, FERRO); K.a.scatola(K.p(x + .3, y, z + 1.65), .25, .09, .16, 0.0, m)
	return z + 3.2

# ------------------------------------------------------------------ attorno al Comune: aiuole, alberi, muretti, cartelli
static func _giardini(C: Node, a: Object, det: Object, fe: Object, ogg: Dictionary) -> void:
	for A in [G.COM_ISOLA, G.COM_AIUOLA]: for i in A.size(): Q3.muretto(C, a, G.q4(A[i][0], A[i][1]), G.q4(A[(i + 1) % A.size()][0], A[(i + 1) % A.size()][1]), .09, .14, Color("#d9d2c2"))
	for t in G.COM_ALBERI: var q: Vector2 = G.q4(t[0], t[1]); C._un_albero(ogg, q.x, q.y, t[2], t[3])
	for t in G.COM_PALME: palma(C, a, G.q4(t[0], t[1]), t[2])
	for k in G.COM_MASSI.size(): var t: Array = G.COM_MASSI[k]; palla(a, p3(C, G.q4(t[0], t[1]), .15), t[2], t[2] * .6, Color("#9d8a78") if k % 2 else Color("#b09c86"))
	for k in G.COM_CESP.size(): var t: Array = G.COM_CESP[k]; cespuglio(C, ogg, G.q4(t[0], t[1]), t[2], G.h2(k, 9))
	# commissariato: muretto curvo con la ringhiera
	for i in G.POL_MURO.size() - 1:
		var p: Vector2 = G.q4(G.POL_MURO[i][0], G.POL_MURO[i][1]); var q: Vector2 = G.q4(G.POL_MURO[i + 1][0], G.POL_MURO[i + 1][1]); Q3.muretto(C, a, p, q, .13, .45, Color("#bcb3a0")); Q3.ringhiera(C, fe, p, q, .43, .85)
	# divieto d'accesso e fermata
	for s in G.COM_DIVIETI:
		var b := p3(C, G.q4(s[0], s[1])); C._cilindro(a, b - Vector3(0, .3, 0), .04, 2.7, Color("#8f9498"), 5); var an: float = s[2]; var u := Vector3(cos(an), 0, sin(an)); var n := u.cross(Vector3.UP)
		for g: float in [1.0, -1.0]:
			var c := b + Vector3(0, 2.15, 0) + n * .05 * g; var col := Color("#c9252c") if g > 0 else Color("#9aa0a4")
			for i in 10: a.tri(c, c + (u * cos(TAU * i / 10) + Vector3(0, sin(TAU * i / 10), 0)) * .32, c + (u * cos(TAU * (i + 1) / 10) + Vector3(0, sin(TAU * (i + 1) / 10), 0)) * .32, n * g, col)
			if g > 0: a.scatola(c - Vector3(0, .06, 0), .22, .012, .12, an, Color.WHITE)
	var w: Vector2 = G.q4(G.LOG_BUS[0], G.LOG_BUS[1]); Arr3.cartello(C, a, w.x, w.y, 0.0, "BUS", 2.7, .7, .5, Color("#2a5ea8"), .28)
