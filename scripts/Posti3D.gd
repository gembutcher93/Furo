extends RefCounted
## 0.14.4: modelli di piazza Satta, Duomo, Cantareddu e Cantaro. Gira nel thread del blocco come Piazze3D.
## te = pietra e intonaco (M.muro, UV in metri), a = colori pieni, det = dettagli che da lontano non si disegnano, fe = ringhiere.

const A3 := preload("res://scripts/Arredi3D.gd")
const T3 := preload("res://scripts/Terrazze3D.gd")
const AMBRA := Color(0, 0, 0)
const GRIGIA := Color(.25, 0, 0)
const LASTRA := Color(0, .8, 0)
const LEGNO := Color("#7a3f22")
const FERRO := Color("#25282c")
const RUGGINE := Color("#7c3b2c")
const PIETRA := Color("#c9bfae")
const VERDE := Color("#3f6a2c")

static func v3(d: Vector2, y := 0.0) -> Vector3: return Vector3(d.x, y, d.y)
## muro dritto tra due punti (m), con le UV in metri: quattro altezze
static func faccia(te: Object, p: Vector3, q: Vector3, su_p: float, su_q: float, n: Vector3, col: Color, u0 := 0.0) -> void:
	var L := Vector2(q.x - p.x, q.z - p.z).length()
	te.quad(p, q, Vector3(q.x, su_q, q.z), Vector3(p.x, su_p, p.z), n, col, Vector2(u0, p.y), Vector2(u0 + L, q.y), Vector2(u0 + L, su_q), Vector2(u0, su_p))
## scatola con le UV in metri (pietra)
static func blocco_te(te: Object, c: Vector3, hx: float, hz: float, h: float, ang: float, col: Color, cima := true) -> void:
	var u := Vector3(cos(ang), 0, sin(ang)) * hx; var w := Vector3(-sin(ang), 0, cos(ang)) * hz; var V := [c - u - w, c + u - w, c + u + w, c - u + w]
	for i in 4: var n: Vector3 = ((V[i] + V[(i + 1) % 4]) / 2 - c).normalized(); faccia(te, V[i], V[(i + 1) % 4], c.y + h, c.y + h, n, col)
	if cima: var k := Vector3(0, h, 0); te.quad(V[0] + k, V[1] + k, V[2] + k, V[3] + k, Vector3.UP, col, Vector2(0, 0), Vector2(hx * 2, 0), Vector2(hx * 2, hz * 2), Vector2(0, hz * 2))
## apertura ad arco piena (finestra, lunetta, nicchia): c = centro in basso, u = verso il lato, h = altezza del piedritto (0 = lunetta)
static func arco(a: Object, c: Vector3, u: Vector3, n: Vector3, r: float, h: float, col: Color, seg := 8) -> void:
	if h > 0: a.quad(c - u * r, c + u * r, c + u * r + Vector3(0, h, 0), c - u * r + Vector3(0, h, 0), n, col)
	var k := c + Vector3(0, h, 0)
	for i in seg: a.tri(k, k + u * r * cos(PI * i / seg) + Vector3(0, r * sin(PI * i / seg), 0), k + u * r * cos(PI * (i + 1) / seg) + Vector3(0, r * sin(PI * (i + 1) / seg), 0), n, col)
## ghiera dell'arco, sporgente s
static func ghiera(a: Object, c: Vector3, u: Vector3, n: Vector3, r0: float, r1: float, s: float, col: Color, seg := 10) -> void:
	for i in seg:
		var e := u * cos(PI * i / seg) + Vector3(0, sin(PI * i / seg), 0); var f := u * cos(PI * (i + 1) / seg) + Vector3(0, sin(PI * (i + 1) / seg), 0); var k := n * s
		a.quad(c + e * r0 + k, c + f * r0 + k, c + f * r1 + k, c + e * r1 + k, n, col if i % 2 else col.darkened(.05)); a.quad(c + e * r1 - k, c + f * r1 - k, c + f * r1 + k, c + e * r1 + k, e, col.darkened(.1)); a.quad(c + e * r0 - k, c + f * r0 - k, c + f * r0 + k, c + e * r0 + k, -e, col.darkened(.25))
static func ringhiera(C: Node, fe: Object, p: Vector2, q: Vector2, su: float, alta: float, ruggine := .1) -> void:
	var n := maxi(1, ceili(p.distance_to(q) / 15.0)); var L := 0.0
	for i in n:
		var A: Vector2 = p.lerp(q, float(i) / n); var B: Vector2 = p.lerp(q, float(i + 1) / n); var P: Vector3 = C._p3(A.x, A.y, su); var Q: Vector3 = C._p3(B.x, B.y, su); var l := P.distance_to(Q)
		T3.ringhiera(fe, P, Q, L, L + l, ruggine, alta); L += l
## muretto che segue il terreno: pezzi da un metro circa, ognuno inclinato tra le due quote, e con i fianchi che scendono sotto il più basso dei due lati
static func muretto(C: Node, a: Object, p: Vector2, q: Vector2, hw: float, alt: float, col: Color, giu := .25) -> void:
	var L := p.distance_to(q) / 10
	if L < .01: return
	var d := (q - p) / (L * 10); var w := Vector2(-d.y, d.x) * hw * 10; var n := maxi(1, ceili(L)); var A := p - d * hw * 10; var B := q + d * hw * 10; var P := []
	for i in n + 1:
		var m := A.lerp(B, float(i) / n); var s: Vector3 = C._p3(m.x + w.x, m.y + w.y); var t: Vector3 = C._p3(m.x - w.x, m.y - w.y); var su := maxf(s.y, t.y) + alt; P.append([s, t, su])
	var N := Vector3(-d.y, 0, d.x); var Y := func(v: Vector3, y: float) -> Vector3: return Vector3(v.x, y, v.z)
	for i in n:
		var e: Array = P[i]; var f: Array = P[i + 1]; var n2: Vector3 = (Y.call(f[0], f[2]) - Y.call(e[0], e[2])).cross(e[0] - e[1]); n2 = n2.normalized() * signf(n2.y); n2.y = absf(n2.y)
		a.quad(Y.call(e[0], e[2]), Y.call(f[0], f[2]), Y.call(f[1], f[2]), Y.call(e[1], e[2]), n2, col)
		a.quad(e[0] - Vector3(0, giu, 0), f[0] - Vector3(0, giu, 0), Y.call(f[0], f[2]), Y.call(e[0], e[2]), N, col.darkened(.1)); a.quad(e[1] - Vector3(0, giu, 0), f[1] - Vector3(0, giu, 0), Y.call(f[1], f[2]), Y.call(e[1], e[2]), -N, col.darkened(.1))
	for k in [[P[0], -1.0], [P[n], 1.0]]: var e: Array = k[0]; a.quad(e[0] - Vector3(0, giu, 0), e[1] - Vector3(0, giu, 0), Y.call(e[1], e[2]), Y.call(e[0], e[2]), v3(d) * k[1], col.darkened(.15))
## lanterna da muro o da palo: testa c
static func lanterna(a: Object, c: Vector3, s := 1.0) -> void:
	a.scatola(c, .13 * s, .13 * s, .34 * s, 0, Color("#f3e3b0")); a.scatola(c + Vector3(0, .34 * s, 0), .18 * s, .18 * s, .06, 0, FERRO); a.scatola(c + Vector3(0, .4 * s, 0), .08 * s, .08 * s, .12 * s, 0, FERRO); a.scatola(c - Vector3(0, .05, 0), .1 * s, .1 * s, .05, 0, FERRO)
static func palma(C: Node, a: Object, c: Vector3, s: float) -> void:
	C._cilindro(a, c, .07 * s, .35 * s, Color("#7a6242"), 5); var k := c + Vector3(0, .35 * s, 0)
	for i in 11:
		var e := Vector3(cos(i * 2.4), 0, sin(i * 2.4)); var w := Vector3(-e.z, 0, e.x) * .09 * s; var su := .45 + .5 * (i % 3) / 2.0; var m := k + (e * .45 + Vector3(0, su * .6, 0)) * s; var z := k + (e * .85 + Vector3(0, su * .45, 0)) * s
		for g in [1, -1]: a.quad(k - w * .3, k + w * .3, m + w, m - w, Vector3(0, g, 0), Color("#5d8a3f")); a.tri(m - w, m + w, z, Vector3(0, g, 0), Color("#4c7a35"))
static func fioriera(C: Node, a: Object, p: Vector2, ang: float, col: Color) -> void:
	var b: Vector3 = C._p3(p.x, p.y) - Vector3(0, .08, 0); a.scatola(b, .48, .48, .7, ang, col); a.scatola(b + Vector3(0, .7, 0), .52, .52, .07, ang, col.darkened(.15)); a.scatola(b + Vector3(0, .77, 0), .42, .42, .03, ang, Color("#4a3a28")); palma(C, a, b + Vector3(0, .8, 0), 1.1)
## gradinata sopra un piano inclinato (G.GRADINATE): una pedata per gradino, col bordo scuro
static func gradinata(C: Node, a: Object, S: Dictionary, col: Color) -> void:
	var d: Vector2 = (S.b - S.a) / 10.0; var L := d.length(); d /= L; var ang := d.angle(); var p: float = L / S.n; var al: float = (S.qb - S.qa) / S.n
	for i in S.n:
		var m: Vector2 = S.a / 10.0 + d * (i + .5) * p; var h: float = S.qa + (i + 1) * al - C.q0; var lo := h - al - .35
		a.scatola(Vector3(m.x - C.O.x, lo, m.y - C.O.y), p / 2 + .003, S.hw, h - lo, ang, col if i % 2 else col.darkened(.04), .3)
		var f := m - d * (p / 2 - .03); a.scatola(Vector3(f.x - C.O.x, h - .045, f.y - C.O.y), .035, S.hw + .01, .05, ang, col.darkened(.38))

static func blocco(C: Node, d: Dictionary, te: Object, a: Object, det: Object, tetti: Object, fe: Object, ogg: Dictionary, qui: Callable) -> void:
	if G.TUN.size() and qui.call(G.TUN.a.x, G.TUN.a.y): _satta(C, a, det, fe, ogg)

# ------------------------------------------------------------------ A. piazza Satta
static func _satta(C: Node, a: Object, det: Object, fe: Object, ogg: Dictionary) -> void:
	# cortile della fontana: pilastrini, ringhiere, due leoni e due colonnine col ricciolo
	var an: float = G.GRIX.a
	for s: float in [-1.0, 1.0]:
		var V: Array = G.CORTE_ANG.map(func(g) -> Vector2: return G.corte_p(g * s))
		for i in V.size():
			var b: Vector3 = C._p3(V[i].x, V[i].y); a.scatola(b - Vector3(0, .4, 0), .17, .17, 1.35, an, PIETRA); C._cilindro(a, b + Vector3(0, .95, 0), .2, .1, PIETRA.lightened(.1), 8)
			if i: ringhiera(C, fe, V[i - 1], V[i], .05, .85)
		leone(C, a, G.grix_mondo(5.5, 3.05 * s), an + .5 * s)
		var q: Vector2 = G.grix_mondo(4.75, 3.6 * s); var b: Vector3 = C._p3(q.x, q.y); a.scatola(b - Vector3(0, .3, 0), .3, .3, .65, an, PIETRA); C._cilindro(a, b + Vector3(0, .35, 0), .17, .25, RUGGINE, 8); C._cilindro(a, b + Vector3(0, .6, 0), .1, 2.1, RUGGINE, 8); C._cilindro(a, b + Vector3(0, 2.7, 0), .16, .16, RUGGINE, 8)
		for i in 10:  # il ricciolo di ferro in cima
			var e := func(j: int) -> Vector3: var t := TAU * j / 10; return b + Vector3(0, 3.35, 0) + Vector3(-sin(an), 0, cos(an)) * cos(t) * .24 + Vector3(0, sin(t) * .48, 0)
			var p0: Vector3 = e.call(i); var p1: Vector3 = e.call(i + 1); var w := Vector3(cos(an), 0, sin(an)) * .025
			for g: float in [1.0, -1.0]: det.quad(p0 - w, p1 - w, p1 + w, p0 + w, (p0 - b - Vector3(0, 3.35, 0)).normalized() * g, FERRO)
	# giardinetto: muretto, ringhiera, alberi folti e cespugli
	var P: Array = G.GIARDINO.map(func(q) -> Vector2: return G.q4(q[0], q[1]))
	for i in P.size():
		var p: Vector2 = P[i]; var q: Vector2 = P[(i + 1) % P.size()]; muretto(C, a, p, q, .15, .55, Color("#a98f72"), .6); ringhiera(C, fe, p, q, .55, 1.0)
	for q in [[634.6, 437.6, 2.5], [635.8, 440.6, 2.3], [634.3, 441.8, 1.7]]: var v: Vector2 = G.q4(q[0], q[1]); C._un_albero(ogg, v.x, v.y, q[2], 2)
	for q in [[633.7, 438.5], [633.9, 440.2], [636.4, 438.3], [636.6, 439.6], [635.3, 436.5], [635.2, 442.3], [634.9, 439.3]]: var v: Vector2 = G.q4(q[0], q[1]); ogg.cespuglio.append([C._tr(v.x, v.y, q[0], 1.4), Color.WHITE, Color(.55, .6, .35)])
	# fioriera con la palma davanti all'arco
	var F: Vector2 = G.TUN.a + G.TUN.n * 13 + G.TUN.u * -11; fioriera(C, a, F, G.TUN.u.angle(), Color("#6f7f8c"))
static func leone(C: Node, a: Object, p: Vector2, ang: float) -> void:
	var b: Vector3 = C._p3(p.x, p.y); var u := Vector3(cos(ang), 0, sin(ang)); var w := Vector3(-u.z, 0, u.x); var M := Color("#dcd5c4")
	a.scatola(b - Vector3(0, .15, 0), .6, .33, .42, ang, PIETRA); var k := b + Vector3(0, .27, 0)
	a.scatola(k, .48, .2, .28, ang, M); C._palla(a, k + Vector3(0, .28, 0) - u * .3, Vector3(.2, .18, .2), M, 7, 4); C._palla(a, k + Vector3(0, .36, 0) + u * .22, Vector3(.24, .3, .24), M.darkened(.08), 8, 5)
	C._palla(a, k + Vector3(0, .58, 0) + u * .34, Vector3(.15, .16, .15), M, 7, 4); a.scatola(k + Vector3(0, .48, 0) + u * .48, .07, .08, .1, ang, M)
	for s: float in [-.13, .13]: a.scatola(k + u * .55 + w * s, .2, .06, .1, ang, M)

## il palazzo col passaggio: le case di sempre (Citta3D._edificio col buco), più piano terra di pietra, arco, volta, gradini, porta e lampione.
## Sta con i portici: quando ci passi sotto si dirada tutto insieme
static func palazzo(C: Node, muri: Object, tetti: Object, piatti: Object, te: Object) -> void:
	var T: Dictionary = G.TUN; var o3 := Vector3(C.O.x, 0, C.O.y); var A := v3(T.a / 10.0) - o3; var B := v3(T.b / 10.0) - o3; var n := v3(T.n); var u := v3(T.u); var d := v3(T.d); var R: float = G.TUN_HW; var hi: float = G.TUN_ALTO - R
	var fa: float = 398.5 - C.q0; var fb: float = 401.3 - C.q0; var cima: float = 403.0 - C.q0; A.y = fa
	var col := AMBRA
	# fascia di pietra del piano terra, con l'arco ritagliato: t lungo la facciata dal centro dell'arco
	var t := -13.2; var S := .12
	while t < 17.2:
		var t1 := minf(t + 2.0, 17.3)
		if t < -R - .01 and t1 > -R: t1 = -R
		if absf(t) < R + .01 and t1 > -R + .01 and t < R - .01: t1 = minf(t + R / 5, R)
		elif t >= R - .01: pass
		var y := func(v: float) -> float: return fa + hi + sqrt(maxf(0, R * R - v * v)) if absf(v) <= R + .001 and absf((t + t1) / 2) < R else -99.0
		var p := A + u * t + n * S; var q := A + u * t1 + n * S; var w0: Vector3 = p + o3; var w1: Vector3 = q + o3
		p.y = y.call(t) if y.call(t) > -50 else G.quota(w0.x * 10 + n.x * 5, w0.z * 10 + n.z * 5) - C.q0 - .5; q.y = y.call(t1) if y.call(t1) > -50 else G.quota(w1.x * 10 + n.x * 5, w1.z * 10 + n.z * 5) - C.q0 - .5
		if minf(p.y, q.y) < cima: faccia(te, p, q, cima, cima, n, col, t + 20)
		t = t1
	blocco_te(te, A + u * 2.0 + n * .08 + Vector3(0, cima - fa, 0), 15.2, .14, .22, atan2(u.z, u.x), LASTRA)
	ghiera(piatti, A + n * .1 + Vector3(0, hi, 0), u, n, R, R + .42, .08, Color("#b7aa94"), 13)
	# volta e piedritti: fuori di pietra, dentro al buio; il pavimento sale
	var L := A.distance_to(Vector3(B.x, fa, B.z)); var w := Vector3(-d.z, 0, d.x); var Z := [0.0, 1.2, 3.0, 6.0, L + .15]; var tt := [1.0, 1.0, .5, .42, .8]
	for i in 4:
		for s in 12:
			var pt := func(z: float, k: int) -> Vector3:
				var y0 := lerpf(0, fb - fa, clampf((z - .8) / (L - .8), 0, 1)); var c := A + d * z + Vector3(0, y0, 0) - Vector3(d.x, 0, d.z) * 0.0
				if z == 0.0: c = A  # la bocca sta sul piano della facciata
				if k == 0: return c + w * R * 1.0 + Vector3(0, -.4, 0)
				if k == 12: return c - w * R + Vector3(0, -.4, 0)
				var g := PI * (k - 1) / 10.0; return c + w * R * cos(g) + Vector3(0, hi + R * sin(g), 0)
			var p0: Vector3 = pt.call(Z[i], s); var p1: Vector3 = pt.call(Z[i + 1], s); var q1: Vector3 = pt.call(Z[i + 1], s + 1); var q0: Vector3 = pt.call(Z[i], s + 1)
			var m := (p0 + q1) / 2; var k: Vector3 = A + d * ((Z[i] + Z[i + 1]) / 2); k.y = m.y if s in [0, 11] else k.y + hi; var c2: Color = Color("#8d7f6b") * ((tt[i] + tt[i + 1]) / 2); c2.a = 1
			piatti.quad(p0, p1, q1, q0, (k - m).normalized(), c2.darkened(.06 * (s % 2)))
	for S2 in G.GRADINATE: if S2.tipo == "tunnel": gradinata(C, piatti, S2, Color("#8a8072"))
	# lato della corte: cornice di pietra attorno all'uscita
	ghiera(piatti, Vector3(B.x, fb + hi, B.z) + d * .12, -w, d, R - .1, R + .3, .08, Color("#b7aa94"), 11)
	for i in 12:  # il muro attorno all'arco, dove il buco è rettangolare
		var v0 := R * cos(PI * i / 12); var v1 := R * cos(PI * (i + 1) / 12); var b := Vector3(B.x, fb + hi, B.z) + d * .1; var e0 := b - w * v0; var e1 := b - w * v1
		faccia(te, e0 + Vector3(0, R * sin(PI * i / 12), 0), e1 + Vector3(0, R * sin(PI * (i + 1) / 12), 0), b.y + R + .1, b.y + R + .1, d, AMBRA, v0 + 30)
	# porta di legno, finestra con l'inferriata, pluviali, lampione sull'arco
	var ang := atan2(u.z, u.x)
	for q in [[5.4, 2.35, 1.05, 0.0, LEGNO], [9.3, 1.5, .85, 1.0, Color("#23282c")]]:
		var c: Vector3 = A + u * q[0] + n * (S + .02); var g: float = G.quota((c.x + o3.x + n.x * .5) * 10, (c.z + o3.z + n.z * .5) * 10) - C.q0; c.y = maxf(g, fa) + q[3]
		piatti.scatola(c - Vector3(0, .05, 0), q[2] / 2 + .2, .05, q[1] + .28, ang, Color("#d8cfbd")); piatti.scatola(c + n * .05, q[2] / 2, .03, q[1], ang, q[4])
		if q[3] == 0: piatti.scatola(c + n * .09, .015, .01, q[1], ang, LEGNO.darkened(.4)); piatti.scatola(c + n * .25 - Vector3(0, .4, 0), .8, .3, .48, ang, PIETRA)
		else:
			for i in 5: piatti.scatola(c + n * .1 + u * (i - 2) * .17, .015, .015, q[1], ang, FERRO)
	for x: float in [-3.3, 3.3, 11.5]: piatti.scatola(A + u * x + n * .2, .05, .05, 14.5, ang, Color("#5a3a2e"))
	var l := A + n * .9 + Vector3(0, cima - fa + .9, 0); piatti.scatola(A + n * .5 + Vector3(0, cima - fa + .75, 0), .03, .42, .05, ang, FERRO); lanterna(piatti, l, 1.3)
