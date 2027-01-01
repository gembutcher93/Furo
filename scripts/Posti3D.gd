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
		var f := m - d * (p / 2 - .03); a.scatola(Vector3(f.x - C.O.x, h - .045, f.y - C.O.y), .035, S.hw + .01, .057, ang, col.darkened(.38))

static func blocco(C: Node, d: Dictionary, te: Object, a: Object, det: Object, tetti: Object, fe: Object, ogg: Dictionary, qui: Callable) -> void:
	if G.TUN.size() and qui.call(G.TUN.a.x, G.TUN.a.y): _satta(C, a, det, fe, ogg)
	if not G.CT.is_empty() and qui.call(G.chiesa(0, 2).x, G.chiesa(0, 2).y): _cantareddu(C, te, a, det, tetti, fe, ogg)
	if G.DUOMO.size() and qui.call(G.DUOMO.f.cx, G.DUOMO.f.cy): _duomo(C, d, te, a, det, tetti, fe, ogg)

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

# ------------------------------------------------------------------ B. Duomo
const CHIARA := Color(0, .93, 0)
const CHIARA2 := Color(0, .84, 0)
const BIANCA := Color("#e6dfcf")
const BIANCA2 := Color("#cfc6b3")
const MATTONE := Color("#9a5a45")
const PORTONE := Color("#6e3a22")
static func _duomo(C: Node, d: Dictionary, te: Object, a: Object, det: Object, tetti: Object, fe: Object, ogg: Dictionary) -> void:
	var t0: Array = [te, a, det, tetti].map(func(q) -> int: return q.V.size() / 3)
	var f = G.DUOMO.f; var id := float(f.bi + 1); var o3 := Vector3(C.O.x, 0, C.O.y); var U := v3(G.DUO_U); var N := v3(G.DUO_O); var an := atan2(U.z, U.x); var Q: float = G.DUO_Q - C.q0; var c: float = G.DUO_C
	for q in [te, a, det, tetti]: q.cur = id
	var P := func(s: float, k: float, y: float) -> Vector3: var v: Vector2 = G.duo(s, k) / 10.0; return Vector3(v.x - o3.x, Q + y, v.y - o3.z)
	# x = m dal centro della facciata, k = quanto sporge: scatole di pietra e scatole di dettaglio
	var box := func(ob: Object, x: float, k: float, y: float, hx: float, hk: float, h: float, col: Color) -> void: ob.scatola(P.call(c + x, k, y), hx, hk, h, an, col, .1)
	var pie := func(x: float, k: float, y: float, hx: float, hk: float, h: float, col := CHIARA) -> void: blocco_te(te, P.call(c + x, k, y), hx, hk, h, an, col)
	# corpo basso sul contorno vero (senza l'angolo del campanile), coi tetti di coppi
	var V: Array = Array(f.pv).map(func(q) -> Vector2: return q / 10.0 - C.O); var m := Vector2.ZERO; var W := PackedVector2Array()
	for q in V: m += q / V.size()
	for q in V:
		var l: Vector3 = Vector3(q.x, 0, q.y) - P.call(23.8, 0, 0)
		if Vector2(l.x, l.z).length() < 1.0:
			for e in [[18.6, 0.0], [18.6, -2.4], [23.6, -2.4]]: var z: Vector3 = P.call(e[0], e[1], 0); W.append(Vector2(z.x, z.z))
		else: W.append(q)
	if not Geometry2D.is_polygon_clockwise(W): W.reverse()
	for i in W.size():
		var p := W[i]; var q := W[(i + 1) % W.size()]; var n := (q - p).orthogonal().normalized()
		if n.dot((p + q) / 2 - m) < 0 and Geometry2D.is_point_in_polygon((p + q) / 2 + n * .3, W): n = -n
		if Geometry2D.is_point_in_polygon((p + q) / 2 + n * .3, W): n = -n
		var g := minf(C._alt((p.x + C.O.x) * 10, (p.y + C.O.y) * 10), C._alt((q.x + C.O.x) * 10, (q.y + C.O.y) * 10)); faccia(te, Vector3(p.x, minf(g, Q) - .8, p.y), Vector3(q.x, minf(g, Q) - .8, q.y), Q + 8.2, Q + 8.2, v3(n), CHIARA2, i * 7.0)
	C._tetto_contorno(W if not Geometry2D.is_polygon_clockwise(W) else _gira(W), Q + 8.2, Color("#b5583a"), tetti); d.edif.append(C._ingombro(f, id, Q + 9.0))
	# navata più alta, a due falde
	for s: float in [-1.0, 1.0]:
		faccia(te, P.call(c + 4.9 * s, -.6, 7), P.call(c + 4.9 * s, -36, 7), Q + 12.0, Q + 12.0, U * s, CHIARA2); C._falda(tetti, P.call(c + 5.3 * s, -.9, 11.9), P.call(c + 5.3 * s, -36.3, 11.9), P.call(c, -36.3, 14.1), P.call(c, -.9, 14.1), Color("#b5583a"))
		for i in 5: arco(det, P.call(c + 4.95 * s, -5.0 - i * 6.5, 9.4), N, U * s, .7, .7, Color("#2b2f36"), 6)
	te.tri(P.call(c - 4.9, -36, 12), P.call(c + 4.9, -36, 12), P.call(c, -36, 14.1), -N, CHIARA2, Vector2(0, 0), Vector2(10, 0), Vector2(5, 2)); faccia(te, P.call(c - 4.9, -36, 7), P.call(c + 4.9, -36, 7), Q + 12, Q + 12, -N, CHIARA2)
	# facciata: corpo centrale con il timpano, trabeazione bassa spezzata, attico
	pie.call(0, -.15, 8.2, 5.15, .45, 4.9); pie.call(0, .2, -.1, 9.3, .12, 7.5)
	for s: float in [-1.0, 1.0]: pie.call(s * 4.85, .12, 8.9, .45, .35, 4.2); pie.call(s * 6.1, .45, 7.3, 3.35, .55, 1.25); box.call(a, s * 6.1, .5, 8.55, 3.45, .7, .22, BIANCA); pie.call(s * 7.1, .0, 8.77, 2.1, .3, 1.0, CHIARA2); box.call(a, s * 5.6, .0, 9.77, .6, .32, .25, BIANCA2)
	box.call(a, 0, .3, 8.5, 2.8, .35, .22, BIANCA); pie.call(0, .2, 7.4, 2.8, .25, 1.1)
	box.call(a, 0, .1, 13.0, 5.6, .75, .3, BIANCA)  # cornice sotto il timpano, con i dentelli
	for i in 23: box.call(det, -5.06 + i * .46, .72, 12.82, .1, .1, .18, BIANCA2)
	for k: float in [.35, -.5]: te.tri(P.call(c - 5.3, k, 13.3), P.call(c + 5.3, k, 13.3), P.call(c, k, 15.4), N * signf(k), CHIARA, Vector2(0, 0), Vector2(10.6, 0), Vector2(5.3, 2.1))
	for s: float in [-1.0, 1.0]:
		var p0: Vector3 = P.call(c + 5.75 * s, .9, 13.25); var p1: Vector3 = P.call(c, .9, 15.55); var q0: Vector3 = P.call(c + 5.75 * s, -.7, 13.25); var q1: Vector3 = P.call(c, -.7, 15.55); var h := Vector3(0, .3, 0)
		a.quad(p0 + h, p1 + h, q1 + h, q0 + h, (Vector3.UP + U * s * .35).normalized(), BIANCA); a.quad(p0, p1, p1 + h, p0 + h, N, BIANCA); a.quad(p0, p1, q1, q0, Vector3.DOWN, BIANCA2); a.quad(q0, q1, q1 + h, q0 + h, -N, BIANCA2)
	box.call(a, 0, -.1, 15.6, .55, .5, .9, BIANCA); box.call(a, 0, -.1, 16.5, .7, .6, .12, BIANCA2); box.call(a, 0, -.1, 16.6, .05, .05, 2.0, FERRO); box.call(a, 0, -.1, 17.8, .5, .05, .09, FERRO)
	for q in [[3.3, 3.75, .3], [2.0, 2.3, .28]]: ghiera(a, P.call(c, .35, 8.75), U, N, q[0], q[1], q[2], BIANCA, 14)
	box.call(det, 0, .33, 12.0, 2.7, .05, .75, BIANCA2)  # fascia scolpita, semplice
	for i in 11: C._palla(det, P.call(c - 2.4 + i * .48, .4, 12.37 + (.14 if i % 2 else -.1)), Vector3(.2, .17, .08), BIANCA, 5, 3)
	# colonne ioniche a coppie, sui piedistalli
	for s: float in [-1.0, 1.0]:
		box.call(a, s * 3.75, .75, -.1, 1.3, .65, 1.1, BIANCA2); box.call(a, s * 8.35, .6, -.1, 1.0, .5, 1.1, BIANCA2)
		for x: float in [3.0, 4.5, 7.75, 8.95]:
			var b: Vector3 = P.call(c + s * x, .72, 1.0); C._cilindro(a, b, .42, .16, BIANCA, 10); C._cilindro(a, b + Vector3(0, .16, 0), .34, 5.8, BIANCA, 10); a.scatola(b + Vector3(0, 5.95, 0), .46, .38, .14, an, BIANCA); a.scatola(b + Vector3(0, 6.15, 0), .42, .42, .15, an, BIANCA2)
			for z: float in [-.4, .4]: C._palla(det, b + U * z + Vector3(0, 5.98, 0), Vector3(.16, .16, .36), BIANCA2, 6, 4)
	# portoni, cornici, lunette
	for q in [[0.0, 1.35, 5.4], [-6.1, .95, 3.9], [6.1, .95, 3.9]]:
		var x: float = q[0]; var w: float = q[1]; var h: float = q[2]
		box.call(a, x, .36, 0, w + .35, .06, h + .35, BIANCA); box.call(a, x, .42, .02, w, .05, h, PORTONE); box.call(det, x, .48, .02, .025, .02, h, PORTONE.darkened(.5))
		for s: float in [-1.0, 1.0]:
			for i in 4: box.call(det, x + s * w * .5, .48, .25 + i * h / 4.1, w * .36, .02, h / 4.1 - .3, PORTONE.lightened(.08) if i % 2 else PORTONE.darkened(.12))
		if x == 0: box.call(a, 0, .6, h + .5, 1.95, .35, .3, BIANCA); box.call(a, 0, .45, h + .3, 1.75, .2, .2, BIANCA2)
		else: arco(a, P.call(c + x, .36, 5.1), U, N, 1.0, 0, Color("#4a2b20")); ghiera(a, P.call(c + x, .36, 5.1), U, N, 1.0, 1.25, .1, BIANCA, 8); box.call(det, x, .36, 4.75, 1.9, .07, .16, BIANCA2)
	box.call(a, 0, .5, -.05, 1.8, .3, .1, BIANCA2)
	# scalinata, balaustre curve coi pilastrini rossicci, sagrato
	for S in G.GRADINATE: if S.tipo == "duomo": gradinata(C, a, S, Color("#b9b2a3"))
	for s: float in [-1.0, 1.0]:
		var B: Array = G.DUO_BALAUSTRA; var curva: Array = []
		for i in B.size() - 1: for j in 2: curva.append(Vector2(lerpf(B[i][0], B[i + 1][0], j / 2.0), lerpf(B[i][1], B[i + 1][1], j / 2.0)))
		curva.append(Vector2(B[-1][0], B[-1][1]))
		var su := func(k: float) -> float: return lerpf(0, G.DUO_Q0 - G.DUO_Q, clampf((k - 1.1) / 5.2, 0, 1))
		for i in curva.size() - 1:
			var p: Vector2 = curva[i]; var q: Vector2 = curva[i + 1]; _balaustra(C, te, a, det, P.call(c + p.x * s, p.y, su.call(p.y)), P.call(c + q.x * s, q.y, su.call(q.y)))
		for i in [0, 3, 6]: var q: Array = B[i]; _pilastrino(C, a, P.call(c + q[0] * s, q[1], su.call(q[1])), an)
		var e := [[c - 7.7, 1.0], [.1, 1.0], [.1, .2]] if s < 0 else [[c + 7.7, 1.0], [18.2, 1.0], [18.2, .2]]
		for i in 2: _balaustra(C, te, a, det, P.call(e[i][0], e[i][1], 0), P.call(e[i + 1][0], e[i + 1][1], 0))
		_pilastrino(C, a, P.call(e[1][0], e[1][1], 0), an)
	_campanile(C, te, a, det, tetti, P, U, N, an)
	G.tri_duomo = [te, a, det, tetti].map(func(q) -> int: return q.V.size() / 3)
	for i in 4: G.tri_duomo[i] -= t0[i]
	for q in [te, a, det, tetti]: q.cur = 0.0
	# piazza Episcopio: alberi, ringhiera su via Derna, due lampioni
	for q in G.DUO_ALBERI: var v: Vector2 = G.duo(q[0], q[1]); C._un_albero(ogg, v.x, v.y, q[2], 2)
	for i in G.DUO_DERNA.size() - 1: var p: Array = G.DUO_DERNA[i]; var q: Array = G.DUO_DERNA[i + 1]; ringhiera(C, fe, G.q4(p[0], p[1]), G.q4(q[0], q[1]), .0, 1.0)
	for q in [[1.2, 11.6], [17.6, 11.6]]: var v: Vector2 = G.duo(q[0], q[1]); ogg.lampione.append([C._tr(v.x, v.y, an, 1.0), Color.WHITE])
static func _gira(W: PackedVector2Array) -> PackedVector2Array: var r := W.duplicate(); r.reverse(); return r
static func _pilastrino(C: Node, a: Object, p: Vector3, an: float) -> void:
	a.scatola(p - Vector3(0, 1.2, 0), .22, .22, 2.35, an, MATTONE); a.scatola(p + Vector3(0, 1.15, 0), .28, .28, .1, an, MATTONE.darkened(.1)); C._palla(a, p + Vector3(0, 1.45, 0), Vector3(.2, .2, .2), MATTONE, 7, 5)
## muro pieno sotto, fascia rossiccia, colonnine e corrimano, tra due punti in pendenza
static func _balaustra(C: Node, te: Object, a: Object, det: Object, p: Vector3, q: Vector3) -> void:
	var d := q - p; var w := Vector3(-d.z, 0, d.x).normalized(); var n := maxi(1, int(Vector2(d.x, d.z).length() / .32))
	for s: float in [-1.0, 1.0]:
		var k := w * .15 * s; var g := Vector3(0, -4.0, 0); faccia(te, p + k + g, q + k + g, p.y + .1, q.y + .1, w * s, CHIARA2)
		for y in [[.1, .25, .19, MATTONE], [.85, 1.02, .19, BIANCA2]]: var z: Vector3 = w * y[2] * s; a.quad(p + z + Vector3(0, y[0], 0), q + z + Vector3(0, y[0], 0), q + z + Vector3(0, y[1], 0), p + z + Vector3(0, y[1], 0), w * s, y[3])
	for y in [.25, 1.02]: a.quad(p - w * .19 + Vector3(0, y, 0), q - w * .19 + Vector3(0, y, 0), q + w * .19 + Vector3(0, y, 0), p + w * .19 + Vector3(0, y, 0), Vector3.UP, MATTONE if y < .5 else BIANCA)
	for i in n: C._cilindro(det, p.lerp(q, (i + .5) / n) + Vector3(0, .25, 0), .075, .62, BIANCA2, 5)
static func _campanile(C: Node, te: Object, a: Object, det: Object, tetti: Object, P: Callable, U: Vector3, N: Vector3, an: float) -> void:
	var s := 21.2; var k := -2.6; var giu := -4.6
	blocco_te(te, P.call(s, k + 1.1, giu), 2.7, 2.4, 4.4, an, CHIARA2); a.scatola(P.call(s, k + 1.1, -.25), 2.8, 2.5, .25, an, BIANCA2)  # basamento
	for L in [[-.1, 8.6, 2.45], [8.6, 15.4, 2.3], [15.4, 22.2, 2.2], [22.6, 24.4, 2.15]]:  # quattro corpi con le cornici
		blocco_te(te, P.call(s, k, L[0]), L[2], L[2], L[1] - L[0], an, CHIARA, false)
		if L[1] < 24: a.scatola(P.call(s, k, L[1] - .25), L[2] + .18, L[2] + .18, .28, an, BIANCA)
		for i in 4:
			var n := Vector3(cos(an + i * PI / 2), 0, sin(an + i * PI / 2)); var u := Vector3(-n.z, 0, n.x); var b: Vector3 = P.call(s, k, L[0]) + n * (L[2] + .02); var h: float = L[1] - L[0]
			if h > 3: for z: float in [-1.0, 1.0]: det.scatola(b + u * z * (L[2] - .32), .07, .24, h - .3, an + i * PI / 2, BIANCA2)
			if L[0] == 8.6: arco(a, b + Vector3(0, 2.2, 0), u, n, .55, 2.0, Color("#2a2622"), 6); ghiera(det, b + Vector3(0, 4.2, 0), u, n, .55, .75, .06, BIANCA, 6)
			elif L[0] == 15.4:  # cella campanaria: bifora con balaustrina
				arco(a, b + Vector3(0, 1.5, 0), u, n, .75, 2.6, Color("#231f1c"), 8); ghiera(a, b + Vector3(0, 4.1, 0), u, n, .75, 1.0, .08, BIANCA, 8); det.scatola(b + Vector3(0, 1.5, 0), .1, .95, .7, an + i * PI / 2, BIANCA2)
				for z: float in [-.85, .85]: C._cilindro(det, b + u * z + n * .05 + Vector3(0, 1.5, 0), .1, 2.6, BIANCA, 6)
			elif L[0] == -.1 and i == 1: arco(a, b + Vector3(0, 5.6, 0), u, n, .4, .2, Color("#2a2622"), 6)
			elif h < 3:
				var q := b + Vector3(0, .95, 0) + n * .03  # orologio
				for r in [[.72, Color("#3a3a3c")], [.62, Color("#e9e4d6")]]:
					for j in 14: a.tri(q, q + (u * cos(TAU * j / 14) + Vector3.UP * sin(TAU * j / 14)) * r[0], q + (u * cos(TAU * (j + 1) / 14) + Vector3.UP * sin(TAU * (j + 1) / 14)) * r[0], n, r[1])
					q += n * .02
				for m in [[.0, .5], [2.1, .34]]: var e := u * sin(m[0]) + Vector3.UP * cos(m[0]); var w := e.cross(n) * .035; a.quad(q - w, q + w, q + e * m[1] + w, q + e * m[1] - w, n, Color("#1c1c1e"))
	a.scatola(P.call(s, k, 22.2), 2.75, 2.75, .4, an, BIANCA)
	var t := 24.4; a.scatola(P.call(s, k, t), 2.3, 2.3, .15, an, BIANCA2)  # terrazzino: pilastrini, ringhiera, tamburo, cupoletta a squame, croce
	for i in 4:
		var x: float = [-1, 1, 1, -1][i]; var z: float = [-1, -1, 1, 1][i]; a.scatola(P.call(s + 2.05 * x, k + 2.05 * z, t), .22, .22, 1.5, an, BIANCA); C._palla(a, P.call(s + 2.05 * x, k + 2.05 * z, t + 1.68), Vector3(.17, .22, .17), BIANCA2, 6, 4)
		var n := Vector3(cos(an + i * PI / 2), 0, sin(an + i * PI / 2)); var c: Vector3 = P.call(s, k, t) + n * 2.05; for y: float in [.55, 1.1]: a.scatola(c + Vector3(0, y, 0), .03, 1.9, .05, an + i * PI / 2, FERRO)
		for j in 7: det.scatola(c + Vector3(-n.z, 0, n.x) * (j - 3) * .5, .02, .02, 1.1, an, FERRO)
	C._cilindro(a, P.call(s, k, t + .1), 1.45, 2.0, BIANCA, 12); C._cilindro(a, P.call(s, k, t + 2.1), 1.65, .18, BIANCA2, 12)
	var cu: Vector3 = P.call(s, k, t + 2.28)
	for j in 6:
		for i in 12:
			var q := func(ii: int, jj: int) -> Vector3: var th := PI / 2 * jj / 6.0; return cu + Vector3(cos(TAU * ii / 12) * cos(th) * 1.5, sin(th) * 2.0, sin(TAU * ii / 12) * cos(th) * 1.5)
			var e := cu + Vector3(0, .2, 0); var col := [Color("#b08a3e"), Color("#7d8a52"), Color("#8f6a34")][(i + j) % 3] as Color; var n: Vector3 = (q.call(i, j) + q.call(i + 1, j + 1)) / 2 - e
			if j == 5: a.tri(q.call(i, j), q.call(i + 1, j), q.call(i, 6), n.normalized(), col)
			else: a.quad(q.call(i, j), q.call(i + 1, j), q.call(i + 1, j + 1), q.call(i, j + 1), n.normalized(), col)
	C._palla(a, cu + Vector3(0, 2.15, 0), Vector3(.2, .25, .2), BIANCA2, 6, 4); a.scatola(cu + Vector3(0, 2.3, 0), .035, .035, 1.1, an, FERRO); a.scatola(cu + Vector3(0, 2.95, 0), .28, .035, .07, an, FERRO)

# ------------------------------------------------------------------ C. piazza Cantareddu
static func _cantareddu(C: Node, te: Object, a: Object, det: Object, tetti: Object, fe: Object, ogg: Dictionary) -> void:
	var o2: Vector2 = C.O * 10.0
	for i in G.CANT_BORDO.size() - 1: var p: Array = G.CANT_BORDO[i]; var q: Array = G.CANT_BORDO[i + 1]; muretto(C, a, G.q4(p[0], p[1]), G.q4(q[0], q[1]), .15, .1, Color("#cfc8b8"))
	for q in G.CANT_AIUOLE:  # aiuole tonde di pietra: il bordo segue il terreno
		var c: Vector2 = G.q4(q[0], q[1]); var r: float = q[2] * 10; var n := 14; var b: Vector3 = C._p3(c.x, c.y); var su := -INF
		for i in n: su = maxf(su, C._p3(c.x + cos(TAU * i / n) * r, c.y + sin(TAU * i / n) * r).y)
		su += .42
		for i in n:
			var e := Vector2.from_angle(TAU * i / n); var f := Vector2.from_angle(TAU * (i + 1) / n); var g: float = minf(C._p3(c.x + e.x * r, c.y + e.y * r).y, C._p3(c.x + f.x * r, c.y + f.y * r).y) - .3; var k := r / 10
			var P := func(v: Vector2, rr: float, y: float) -> Vector3: return Vector3(b.x + v.x * rr, y, b.z + v.y * rr)
			a.quad(P.call(e, k, g), P.call(f, k, g), P.call(f, k, su), P.call(e, k, su), v3((e + f).normalized()), BIANCA2); a.quad(P.call(e, k, su), P.call(f, k, su), P.call(f, k - .32, su), P.call(e, k - .32, su), Vector3.UP, BIANCA)
			a.tri(Vector3(b.x, su - .05, b.z), P.call(e, k - .3, su - .07), P.call(f, k - .3, su - .07), Vector3.UP, Color("#5d7d35") if q[3] == 2 else Color("#5a4630"))
		if q[3] == 1: C._un_albero(ogg, c.x, c.y, 2.9, 2)
		if q[3] == 2:
			for i in 20: var t0 := i * 2.4; var rr: float = (q[2] - .5) * sqrt(i / 20.0); C._palla(det, Vector3(b.x + cos(t0) * rr, su + .1, b.z + sin(t0) * rr), Vector3(.24, .2, .24), [Color("#d8477c"), Color("#e9a0bd"), Color("#4f7f35"), Color("#c9315f")][i % 4], 5, 3)
	for q in G.CANT_LAMPIONI:  # palo di ghisa con tre lanterne
		var v: Vector2 = G.q4(q[0], q[1]); var b: Vector3 = C._p3(v.x, v.y); C._cilindro(a, b - Vector3(0, .2, 0), .2, .75, FERRO, 8); C._cilindro(a, b + Vector3(0, .5, 0), .07, 2.9, FERRO, 6); lanterna(a, b + Vector3(0, 3.45, 0), 1.2)
		for i in 2: var e := Vector3(cos(.6 + i * PI), 0, sin(.6 + i * PI)); a.scatola(b + Vector3(0, 2.75, 0) + e * .3, .32, .025, .05, .6 + i * PI, FERRO); lanterna(a, b + Vector3(0, 2.8, 0) + e * .6, 1.1)
	for q in G.CANT_FIORIERE: fioriera(C, a, G.q4(q[0], q[1]), .4, Color("#a9684a"))
	# terrazza dei tavolini: scalinata, parapetto bianco, ombrelloni rossi
	for S in G.GRADINATE: if S.tipo == "cant": gradinata(C, a, S, Color("#cdc5b4"))
	muretto(C, a, G.cant_k(18.9, 2.95), G.cant_k(21.5, 2.95), .15, .9, Color("#eeeae0"), 1.2)
	for s: float in [12.0, 15.9]: var v: Vector2 = G.cant_k(s, 1.0); ogg.ombrellone.append([C._tr(v.x, v.y, 0.0, 1.0), Color("#c8312c")])
	_chiesetta(C, te, a, det, tetti, fe, ogg)
static func _chiesetta(C: Node, te: Object, a: Object, det: Object, tetti: Object, fe: Object, ogg: Dictionary) -> void:
	var U := v3(G.CHIESA_E); var N := v3(G.CHIESA_N); var an := atan2(U.z, U.x); var qt := INF; var qs := -INF
	for e in [[-3.5, 4.6], [3.5, 4.6], [0.0, 5.0], [3.5, 0.3], [-3.5, .3]]: var v: Vector2 = G.chiesa(e[0], e[1]); var y: float = C._p3(v.x, v.y).y; qt = minf(qt, y); qs = maxf(qs, y)
	var P := func(e: float, n: float, y: float) -> Vector3: var v: Vector2 = G.chiesa(e, n) / 10.0; return Vector3(v.x - C.O.x, qs + y, v.y - C.O.y)
	var giu := qt - qs - .5; var H := 3.9; var T := 5.9; var D := 4.6
	for s: float in [-1.0, 1.0]:
		faccia(te, P.call(3.5 * s, 0, giu), P.call(3.5 * s, D, giu), qs + H, qs + H, U * s, AMBRA); blocco_te(te, P.call(3.3 * s, D + .05, giu), .3, .12, H - giu - .3, an, CHIARA2)
		C._falda(tetti, P.call(3.75 * s, D + .25, H - .05), P.call(3.75 * s, -.1, H - .05), P.call(0, -.1, T + .1), P.call(0, D + .25, T + .1), Color("#b5633f"))
		var p0: Vector3 = P.call(3.8 * s, D + .2, H - .1); var p1: Vector3 = P.call(0, D + .2, T + .05); var h := Vector3(0, .22, 0); var g := Vector3(0, .25, 0); a.quad(p0 - N * .2 - g, p1 - N * .2 - g, p1 + N * .08, p0 + N * .08, (N - Vector3.UP).normalized(), BIANCA2); a.quad(p0 + N * .08, p1 + N * .08, p1 + N * .08 + h, p0 + N * .08 + h, N, BIANCA2); a.quad(p0 + h - N * .2, p1 + h - N * .2, p1 + h + N * .08, p0 + h + N * .08, Vector3.UP, BIANCA)
		arco(a, P.call(2.1 * s, D + .03, 1.9), U, N, .2, 1.1, Color("#8a5a46"), 6); ghiera(det, P.call(2.1 * s, D + .02, 3.0), U, N, .2, .34, .05, BIANCA2, 6)
	te.quad(P.call(-3.5, D, giu), P.call(3.5, D, giu), P.call(3.5, D, H), P.call(-3.5, D, H), N, AMBRA, Vector2(0, giu), Vector2(7, giu), Vector2(7, H), Vector2(0, H)); te.tri(P.call(-3.5, D, H), P.call(3.5, D, H), P.call(0, D, T), N, AMBRA, Vector2(0, H), Vector2(7, H), Vector2(3.5, T))
	arco(a, P.call(0, D + .04, 3.35), U, N, 1.25, 0, Color("#55706a")); ghiera(a, P.call(0, D + .04, 3.35), U, N, 1.25, 1.5, .09, BIANCA2, 10); a.scatola(P.call(0, D + .05, 3.2), 1.6, .1, .15, an, BIANCA2)
	arco(a, P.call(.15, D + .03, giu), U, N, .62, 1.35 - giu, Color("#b9a889"), 8); ghiera(a, P.call(.15, D + .04, 1.35), U, N, .62, .85, .05, BIANCA2, 8)  # portale murato
	# campaniletto a vela, di lato verso l'angolo
	blocco_te(te, P.call(2.6, 1.6, H - .3), .95, .3, 1.4, an, LASTRA); for e: float in [1.8, 2.6, 3.4]: blocco_te(te, P.call(e, 1.6, H + 1.1), .16, .3, 1.15, an, LASTRA)
	a.scatola(P.call(2.6, 1.6, H + 2.25), 1.1, .4, .18, an, Color("#c98e70")); a.tri(P.call(1.5, 1.95, H + 2.43), P.call(3.7, 1.95, H + 2.43), P.call(2.6, 1.95, H + 2.9), N, Color("#c98e70"))
	for s: float in [-1.0, 1.0]: a.quad(P.call(2.6 + 1.15 * s, 2.0, H + 2.4), P.call(2.6, 2.0, H + 2.95), P.call(2.6, 1.2, H + 2.95), P.call(2.6 + 1.15 * s, 1.2, H + 2.4), (Vector3.UP + U * s * .5).normalized(), Color("#b5633f"))
	for e: float in [2.2, 3.0]: C._cilindro(det, P.call(e, 1.6, H + 1.5), .14, .35, Color("#5b4a2e"), 6)
	# ringhiera a volute con le sedute tonde, e l'albero folto
	var A: Array = G.CHIESA_ARCO.map(func(q) -> Vector2: return G.chiesa(q[0], q[1]))
	for i in A.size() - 1:
		ringhiera(C, fe, A[i], A[i + 1], .05, .85, .0)
		var m: Vector2 = (A[i] + A[i + 1]) / 2; var b: Vector3 = C._p3(m.x, m.y); var d := v3((A[i + 1] - A[i]).normalized()); var n := Vector3(-d.z, 0, d.x); var L: float = A[i].distance_to(A[i + 1]) / 20
		if n.dot(N) < 0 and i < 5: n = -n
		for r in [L * .9, L * .45]:  # volute: due archi in verticale
			for j in 8: var t0 := PI * j / 8; var t1 := PI * (j + 1) / 8; var p0: Vector3 = b + d * cos(t0) * r + Vector3(0, .85 + sin(t0) * r * .7, 0); var p1: Vector3 = b + d * cos(t1) * r + Vector3(0, .85 + sin(t1) * r * .7, 0); var z := n * .02; det.quad(p0 - z, p1 - z, p1 + z, p0 + z, (p0 - b - Vector3(0, .85, 0)).normalized(), Color("#3b5a63")); det.quad(p0, p1, p1 + Vector3(0, .04, 0), p0 + Vector3(0, .04, 0), n, Color("#3b5a63"))
		if i % 2 == 0:
			var k := b + n * .1; C._cilindro(a, k + Vector3(0, .36, 0), .75, .11, BIANCA, 12); C._cilindro(a, k - Vector3(0, .15, 0), .12, .5, Color("#3b5a63"), 6)
	var v: Vector2 = G.chiesa(5.1, 2.9); C._un_albero(ogg, v.x, v.y, 2.6, 2)
