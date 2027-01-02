extends RefCounted
## 0.16.1: modelli dei posti veri di scripts/g/gzc_luoghi.gd e degli attrezzi dei campi. Gira nel thread del blocco come Posti3D e Partenza3D:
## te = pietra e intonaco, a = colori pieni, det = dettagli che da lontano non si disegnano, fe = ringhiere e reti.
const Q3 := preload("res://scripts/Posti3D.gd")
const P3 := preload("res://scripts/Partenza3D.gd")
const Arr3 := preload("res://scripts/Arredi3D.gd")
const FERRO := Color("#25282c")
const ROSSICCIO := Color("#8a4a38")
const CEMENTO := Color("#c9c4b8")
const BIANCO := Color("#eeece4")
const RETE := Color(0, 1, 1)          # maglia bianca (c3d_ringhiera)
const RETE_V := Color(0, 1, .5)       # recinto verde, un palo ogni 3 m
const LUCE := Color(1.0, .95, .82, .9)

# ------------------------------------------------------------------ attrezzi: una mesh per tipo, misurata in metri; le istanze la stirano
static func modelli(C: Node, nuovo: Callable) -> Dictionary:
	var out := {}
	var tubo := func(a: Object, p: Vector3, q: Vector3, r: float, col: Color) -> void:
		var d := (q - p).normalized(); var e := d.cross(Vector3.RIGHT if absf(d.x) < .9 else Vector3.UP).normalized(); var f := d.cross(e)
		for i in 6:
			var n0 := e * cos(TAU * i / 6) + f * sin(TAU * i / 6); var n1 := e * cos(TAU * (i + 1) / 6) + f * sin(TAU * (i + 1) / 6); a.quad(p + n0 * r, p + n1 * r, q + n1 * r, q + n0 * r, (n0 + n1).normalized(), col)
	var rete := func(a: Object, p: Vector3, q: Vector3, r: Vector3, s: Vector3) -> void: var l := p.distance_to(q); var m := q.distance_to(r); a.quad(p, q, r, s, (q - p).cross(s - p).normalized(), RETE, Vector2.ZERO, Vector2(l, 0), Vector2(l, m), Vector2(0, m))
	# porta 3 x 2 x 1: x = larghezza, z = verso fuori
	var a = nuovo.call(); var r = nuovo.call(); r.uv = true; var B := Color("#f4f3ee"); var G_ := Color("#9a9ea2")
	for x: float in [-1.5, 1.5]:
		tubo.call(a, Vector3(x, -.5, 0), Vector3(x, 2.0, 0), .045, B); tubo.call(a, Vector3(x, 2.0, 0), Vector3(x, 1.95, .35), .02, G_); tubo.call(a, Vector3(x, 1.95, .35), Vector3(x, .02, 1.0), .02, G_); tubo.call(a, Vector3(x, .02, 1.0), Vector3(x, .02, 0), .02, G_)
		rete.call(r, Vector3(x, 0, 0), Vector3(x, 0, 1), Vector3(x, 1.95, .35), Vector3(x, 2, 0))
	tubo.call(a, Vector3(-1.54, 2.0, 0), Vector3(1.54, 2.0, 0), .045, B); tubo.call(a, Vector3(-1.5, .02, 1), Vector3(1.5, .02, 1), .02, G_)
	rete.call(r, Vector3(-1.5, 0, 1), Vector3(1.5, 0, 1), Vector3(1.5, 1.95, .35), Vector3(-1.5, 1.95, .35)); rete.call(r, Vector3(-1.5, 1.95, .35), Vector3(1.5, 1.95, .35), Vector3(1.5, 2, 0), Vector3(-1.5, 2, 0))
	out.porta = C._am(a); out.porta_r = C._am(r)
	# canestro: origine sulla linea di fondo, z verso fuori; tabellone 1,20 m dentro
	a = nuovo.call(); r = nuovo.call(); r.uv = true; var c := Vector3(0, 3.05, -1.575); var R_ := Color("#e0602a")
	C._cilindro(a, Vector3(0, -.3, .5), .09, 3.5, Color("#4d5860"), 7); tubo.call(a, Vector3(0, 3.1, .5), Vector3(0, 3.3, -1.16), .05, Color("#4d5860")); tubo.call(a, Vector3(0, 2.3, .5), Vector3(0, 3.1, -1.16), .035, Color("#4d5860"))
	a.scatola(Vector3(0, 2.9, -1.2), .9, .03, 1.05, 0.0, BIANCO)
	for q in [[-.9, .9, 2.9, 2.96], [-.9, .9, 3.89, 3.95], [-.9, -.84, 2.9, 3.95], [.84, .9, 2.9, 3.95], [-.3, .3, 3.55, 3.6], [-.3, .3, 3.1, 3.15], [-.3, -.25, 3.1, 3.6], [.25, .3, 3.1, 3.6]]:
		a.quad(Vector3(q[0], q[2], -1.235), Vector3(q[1], q[2], -1.235), Vector3(q[1], q[3], -1.235), Vector3(q[0], q[3], -1.235), Vector3(0, 0, -1), Color("#c8402f"))
	tubo.call(a, Vector3(0, 3.05, -1.2), Vector3(0, 3.05, -1.35), .03, R_)
	for i in 10:
		var e := Vector3(cos(TAU * i / 10), 0, sin(TAU * i / 10)); var f := Vector3(cos(TAU * (i + 1) / 10), 0, sin(TAU * (i + 1) / 10)); a.quad(c + e * .22, c + f * .22, c + f * .25, c + e * .25, Vector3.UP, R_); a.quad(c + e * .25 - Vector3(0, .03, 0), c + f * .25 - Vector3(0, .03, 0), c + f * .25, c + e * .25, e, R_.darkened(.1))
		rete.call(r, c + e * .22, c + f * .22, c + f * .13 - Vector3(0, .42, 0), c + e * .13 - Vector3(0, .42, 0))
	out.canestro = C._am(a); out.canestro_r = C._am(r)
	# reti larghe 10 m lungo x: tennis (1,07 m) e pallavolo (da 1,43 a 2,43 m); la maglia è la stessa, alta 1 m
	for v in [["rete_t", 1.07, 1.02], ["rete_v", 2.55, 2.43]]:
		a = nuovo.call()
		for x: float in [-5.0, 5.0]: C._cilindro(a, Vector3(x, -.4, 0), .05, v[1] + .4, Color("#3f5a66"), 6)
		a.scatola(Vector3(0, v[2] - .07, 0), 5.0, .018, .07, 0.0, BIANCO)
		if v[0] == "rete_t": a.scatola(Vector3(0, 0, 0), .03, .02, .95, 0.0, BIANCO)
		else: a.scatola(Vector3(0, 1.43, 0), 5.0, .012, .04, 0.0, BIANCO)
		out[v[0]] = C._am(a)
	r = nuovo.call(); r.uv = true; rete.call(r, Vector3(-5, 0, 0), Vector3(5, 0, 0), Vector3(5, .95, 0), Vector3(-5, .95, 0)); out.rete_r = C._am(r)
	r = nuovo.call(); r.uv = true
	for i in 16:
		var e := Vector2(cos(TAU * i / 16), sin(TAU * i / 16)); var f := Vector2(cos(TAU * (i + 1) / 16), sin(TAU * (i + 1) / 16)); r.tri(Vector3.ZERO, Vector3(e.x, 0, e.y), Vector3(f.x, 0, f.y), Vector3.UP, Color.WHITE, Vector2(.5, .5), Vector2(.5, .5) + e * .5, Vector2(.5, .5) + f * .5)
	out.alone = C._am(r); return out
static func _attrezzi(C: Node, ogg: Dictionary, qui: Callable) -> void:
	for o: Dictionary in G.ATTREZZI:
		if not qui.call(o.x, o.y): continue
		var q := Vector2(o.x, o.y); var fuori := Vector2.from_angle(o.a); var lato := fuori.orthogonal(); var z := Vector3(fuori.x, 0, fuori.y); var w: float = maxf(o.w, 1.0); var k := lato * w * 5
		var p0: Vector3 = C._p3(q.x - k.x, q.y - k.y); var p1: Vector3 = C._p3(q.x + k.x, q.y + k.y); var u := (p1 - p0) / w; var m := (p0 + p1) / 2  # la base segue la pendenza, i pali restano dritti
		match o.k:
			"porta": var t := Transform3D(Basis(u * (w / 3), Vector3(0, minf(2.44, maxf(2.0, w / 3)) / 2, 0), z * clampf(o.p, .9, 2.0)), m); ogg.porta.append([t, Color.WHITE]); ogg.porta_r.append([t, Color.WHITE])
			"canestro": var t := Transform3D(Basis(Vector3(lato.x, 0, lato.y), Vector3.UP, z * o.s), C._p3(q.x, q.y)); ogg.canestro.append([t, Color.WHITE]); ogg.canestro_r.append([t, Color.WHITE])
			"rete":
				# qui la larghezza è di traverso al campo: lo stesso verso di `lato`
				var t := Transform3D(Basis(u * (w / 10), Vector3.UP, z), m); ogg["rete_v" if o.volley else "rete_t"].append([t, Color.WHITE]); ogg.rete_r.append([t.translated(Vector3(0, 1.45 if o.volley else .05, 0)), Color.WHITE])

# ------------------------------------------------------------------ pezzi comuni
## muretto con la ringhiera sopra lungo una spezzata (px)
static func recinto(C: Node, a: Object, fe: Object, P: PackedVector2Array, alto: float, ferro: float, col: Color, ruggine: float) -> void:
	for i in P.size() - 1: Q3.muretto(C, a, P[i], P[i + 1], .14, alto, col); Q3.ringhiera(C, fe, P[i], P[i + 1], alto - .03, ferro, ruggine)
## rete in metri (UV vere) lungo una spezzata
static func rete(C: Node, fe: Object, P: Array, su: float, alta: float, col := RETE_V) -> void:
	for i in P.size() - 1:
		var n := maxi(1, ceili(P[i].distance_to(P[i + 1]) / 60.0)); var L: float = P[i].distance_to(P[i + 1]) / 10 / n
		for k in n:
			var p: Vector2 = P[i].lerp(P[i + 1], float(k) / n); var q: Vector2 = P[i].lerp(P[i + 1], float(k + 1) / n); var A: Vector3 = C._p3(p.x, p.y, su); var B: Vector3 = C._p3(q.x, q.y, su); var h := Vector3(0, alta, 0); var u := k * L
			fe.quad(A, B, B + h, A + h, (B - A).cross(Vector3.UP).normalized(), col, Vector2(u, 0), Vector2(u + L, 0), Vector2(u + L, alta), Vector2(u, alta))
## palo faro: fusto, traversa con le lampade verso `a_` (px) e alone a terra la sera
static func faro(C: Node, a: Object, ogg: Dictionary, q: Vector2, h: float, a_: Vector2, lampade := 3, raggio := 9.0) -> void:
	var b: Vector3 = C._p3(q.x, q.y, -.3); var d := (a_ - q).normalized(); var an := d.angle(); C._cilindro(a, b, .12 + h * .006, h + .3, Color("#8f9599"), 7)
	var t := b + Vector3(0, h + .2, 0); var w := Vector3(-d.y, 0, d.x); a.scatola(t, .06, .42 * lampade, .1, an, FERRO)
	for i in lampade: var c := t + w * (i - (lampade - 1) / 2.0) * .8 + Vector3(d.x, 0, d.y) * .12; a.scatola(c - Vector3(0, .12, 0), .12, .3, .42, an, FERRO); a.scatola(c + Vector3(d.x, 0, d.y) * .1 - Vector3(0, .07, 0), .05, .26, .32, an, LUCE)
	var g := q + d * minf(raggio * 7, q.distance_to(a_) * .6); ogg.alone.append([Transform3D(Basis.from_scale(Vector3(raggio, 1, raggio)), C._p3(g.x, g.y, .07)), Color.WHITE])
static func albero(C: Node, ogg: Dictionary, t: Array) -> void:
	if t[3] < 0: return
	var q: Vector2 = t[0]; var r: float = t[1]; var h := G.h2(int(q.x), int(q.y)); var sp: int = t[3]; var tr := Transform3D(Basis(Vector3.UP, h * TAU).scaled(Vector3(r, r * t[2], r)), C._p3(q.x, q.y))
	ogg.albero.append([tr, Color(.62, .75 + h * .1, .62), Color(sp / 8.0, h, 0, 0), 1 if sp in [2, 3] else (2 if h < .35 else 0), tr, q.x, q.y])
## cipresso: fuso stretto fino a terra
static func cipresso(C: Node, a: Object, q: Vector2, h: float) -> void:
	var b: Vector3 = C._p3(q.x, q.y); var g := G.h2(int(q.x), int(q.y)); C._cilindro(a, b - Vector3(0, .3, 0), .13, 1.0, Color("#5a4632"), 5); var R := [[.12, .35], [.2, .95], [.45, 1.0], [.75, .62], [1.0, 0.0]]
	for j in 4:
		for i in 7:
			var e := Vector3(cos(g + TAU * i / 7), 0, sin(g + TAU * i / 7)); var f := Vector3(cos(g + TAU * (i + 1) / 7), 0, sin(g + TAU * (i + 1) / 7)); var r0: float = R[j][1]; var r1: float = R[j + 1][1]; var y0: float = R[j][0] * h; var y1: float = R[j + 1][0] * h
			a.quad(b + e * r0 + Vector3(0, y0, 0), b + f * r0 + Vector3(0, y0, 0), b + f * r1 + Vector3(0, y1, 0), b + e * r1 + Vector3(0, y1, 0), ((e + f).normalized() + Vector3(0, .25, 0)).normalized(), Color("#2c4a2a").lightened(.05 * ((i + j) % 2) + .03 * j))
## lampione coi bracci ricurvi (foto 13)
static func lampione4(C: Node, a: Object, det: Object, q: Vector2, bracci := 4) -> void:
	var b: Vector3 = C._p3(q.x, q.y, -.2); C._cilindro(a, b, .14, .9, FERRO, 8); C._cilindro(a, b + Vector3(0, .9, 0), .06, 2.7, FERRO, 6)
	for i in bracci:
		var e := Vector3(cos(TAU * i / bracci), 0, sin(TAU * i / bracci)); var t := b + Vector3(0, 3.35, 0); a.scatola(t + e * .3, .3, .025, .05, -TAU * i / bracci if false else atan2(e.z, e.x), FERRO)
		det.scatola(t + e * .6 + Vector3(0, .03, 0), .05, .05, .12, 0, FERRO); P3.palla(a, t + e * .6 + Vector3(0, .32, 0), .17, .19, Color(1.0, .95, .85, .9))
## contorno arrotolato: anello tra due raggi e due quote, a spicchi; col2 = spicchio alterno
static func anello(K, arr: Object, c: Vector2, r0: float, h0: float, r1: float, h1: float, n: int, col: Color, col2: Color, dentro := false) -> void:
	for i in n:
		var d0 := Vector2.from_angle(TAU * i / n); var d1 := Vector2.from_angle(TAU * (i + 1) / n); var m := (d0 + d1).normalized(); var N := Vector3(m.x * (h1 - h0), r0 - r1, m.y * (h1 - h0)).normalized() * (-1.0 if dentro else 1.0); var l0 := TAU * r0 / n
		arr.quad(K.p(c.x + d0.x * r0, c.y + d0.y * r0, h0), K.p(c.x + d1.x * r0, c.y + d1.y * r0, h0), K.p(c.x + d1.x * r1, c.y + d1.y * r1, h1), K.p(c.x + d0.x * r1, c.y + d0.y * r1, h1), N, col2 if i % 2 else col, Vector2(i * l0, h0), Vector2((i + 1) * l0, h0), Vector2((i + 1) * l0, h1), Vector2(i * l0, h1))
static func terra(l, s: float, fuori := .6) -> float: var w: Vector2 = l.da + l.u * s + l.n * fuori; var q: Vector2 = G.q4(w.x, w.y); return G.quota(q.x, q.y)
## quota più alta e più bassa del terreno lungo un lato
static func terra_lato(l) -> Vector2:
	var r := Vector2(-INF, INF)
	for i in maxi(2, int(l.L / 3)) + 1: var h := terra(l, l.L * i / maxi(2, int(l.L / 3))); r.x = maxf(r.x, h); r.y = minf(r.y, h)
	return r

# ------------------------------------------------------------------ palazzi col modello loro (chiamati da Partenza3D.palazzi)
static func palazzo(bi: int, K, ogg: Dictionary) -> float:
	var f: Callable = {7450: _praga, 7441: _medie, 7246: _palazzetto, 16500: _tribuna, 7420: _scuola}.get(bi, Callable())
	return 0.0 if f.is_null() else f.call(K)

static func _praga(K) -> float:
	var c: Vector2 = G.PRAGA; var q: float = G.PRAGA_Q; var an: float = G.PRAGA_A; var terracotta := Color("#bd7452"); var tetto := Color("#666b70"); var chiaro := Color("#d6d1c5"); var vuoto := Color.BLACK
	anello(K, K.te, c, 11.2, 440.5, 11.2, q, 28, Q3.GRIGIA, Q3.GRIGIA); anello(K, K.a, c, 11.25, q + .02, 9.3, q + .02, 28, Color("#b3a894"), Color("#b3a894"))
	anello(K, K.a, c, 9.5, q - .1, 9.5, q + 2.9, 28, terracotta, terracotta.darkened(.03)); anello(K, K.a, c, 9.5, q + 2.45, 11.35, q + 2.45, 28, Color("#4d4a47"), Color("#4d4a47"), true)
	anello(K, K.a, c, 11.35, q + 2.4, 11.35, q + 2.75, 28, Color("#4b4f53"), Color("#4b4f53")); anello(K, K.a, c, 11.35, q + 2.75, 1.5, q + 11.3, 56, tetto, tetto.darkened(.13)); anello(K, K.a, c, 1.5, q + 11.3, .05, q + 11.7, 14, tetto, tetto)
	for i in 14:  # finestrelle basse e larghe sotto la gronda
		var d := Vector2.from_angle(an + TAU * (i + .5) / 14); var m := c + d * 9.53
		if absf(wrapf(TAU * (i + .5) / 14, -PI, PI)) < .4: continue
		K.det.scatola(K.p(m.x, m.y, q + 1.45), .04, .75, .7, d.angle(), P3.VETRO)
	# costoloni di cemento, da terra alla cima: larghi in basso, stretti in alto
	for k in 8:
		var d := Vector2.from_angle(an + PI / 8 + k * PI / 4); var w := d.orthogonal(); var P := [[12.45, q - 4.5 if d.x < .2 else q - 1.2, .36], [11.75, q + 3.0, .32], [1.3, q + 12.05, .15]]; var I := [[11.4, P[0][1]], [10.9, q + 2.7], [1.3, q + 11.2]]
		for i in 2:
			var p: Array = P[i]; var z: Array = P[i + 1]; var V := func(r: float, h: float, s: float) -> Vector3: var v := c + d * r + w * s; return K.p(v.x, v.y, h)
			K.a.quad(V.call(p[0], p[1], -p[2]), V.call(p[0], p[1], p[2]), V.call(z[0], z[1], z[2]), V.call(z[0], z[1], -z[2]), Vector3(d.x * (z[1] - p[1]), p[0] - z[0], d.y * (z[1] - p[1])).normalized(), chiaro)
			for s: float in [-1.0, 1.0]: K.a.quad(V.call(p[0], p[1], p[2] * s), V.call(z[0], z[1], z[2] * s), V.call(I[i + 1][0], I[i + 1][1], z[2] * s), V.call(I[i][0], I[i][1], p[2] * s), Vector3(w.x, 0, w.y) * s, chiaro.darkened(.14))
	# vela di cemento a punta, coi fori e la croce
	var vd := Vector2.from_angle(an + PI / 2); var vn := vd.orthogonal(); var S := [[-3.0, q + 9.6], [-1.1, q + 13.2], [.5, q + 15.4], [1.1, q + 15.2], [2.0, q + 9.6]]
	for s: float in [-1.0, 1.0]:
		var V := func(i: int) -> Vector3: var v: Vector2 = c + vd * S[i][0] + vn * .22 * s; return K.p(v.x, v.y, S[i][1])
		for i in 3: K.a.tri(V.call(0), V.call(i + 1), V.call(i + 2), Vector3(vn.x, 0, vn.y) * s, chiaro if s > 0 else chiaro.darkened(.08))
		for f in [[-1.1, 11.9, .26], [-.1, 13.0, .3], [.75, 14.1, .22], [.5, 12.0, .2]]:
			var v: Vector2 = c + vd * f[0] + vn * .235 * s; var o: Vector3 = K.p(v.x, v.y, q + f[1]); var U := Vector3(vd.x, 0, vd.y)
			for i in 8: K.a.tri(o, o + (U * cos(TAU * i / 8) + Vector3(0, sin(TAU * i / 8), 0)) * f[2], o + (U * cos(TAU * (i + 1) / 8) + Vector3(0, sin(TAU * (i + 1) / 8), 0)) * f[2], Vector3(vn.x, 0, vn.y) * s, Color("#54585c"))
	for i in 4: var p: Vector2 = c + vd * S[i][0]; var z: Vector2 = c + vd * S[i + 1][0]; var t := vn * .22; K.a.quad(K.p(p.x - t.x, p.y - t.y, S[i][1]), K.p(p.x + t.x, p.y + t.y, S[i][1]), K.p(z.x + t.x, z.y + t.y, S[i + 1][1]), K.p(z.x - t.x, z.y - t.y, S[i + 1][1]), Vector3(vd.x * (-1.0 if i < 2 else 1.0), .6, vd.y * (-1.0 if i < 2 else 1.0)).normalized(), chiaro.lightened(.08))
	var cr := c + vd * .8; K.a.scatola(K.p(cr.x, cr.y, q + 15.1), .035, .035, 1.9, an, FERRO); K.a.scatola(K.p(cr.x, cr.y, q + 16.4), .035, .42, .07, an, FERRO)
	# vetrata tonda sporgente verso la strada: vetri astratti blu e bianchi
	var gd := Vector2.from_angle(-1.55); var gw := Vector3(-gd.y, 0, gd.x); var Gn := Vector3(gd.x, 0, gd.y); var co := c + gd * 11.0; var ci := c + gd * 7.5; var o0: Vector3 = K.p(ci.x, ci.y, q + 4.3); var o1: Vector3 = K.p(co.x, co.y, q + 4.3)
	var blu := [Color("#2b62a8"), Color("#dfe9f2"), Color("#1b3f78"), Color("#7fb0dd"), Color("#f4f7fa"), Color("#3f83c4")]
	for i in 14:
		var e := gw * cos(TAU * i / 14) + Vector3(0, sin(TAU * i / 14), 0); var f := gw * cos(TAU * (i + 1) / 14) + Vector3(0, sin(TAU * (i + 1) / 14), 0)
		K.a.quad(o0 + e * 1.65, o0 + f * 1.65, o1 + f * 1.65, o1 + e * 1.65, (e + f).normalized(), chiaro); K.a.quad(o1 + e * 1.42, o1 + f * 1.42, o1 + f * 1.65, o1 + e * 1.65, Gn, chiaro.lightened(.1))
		var v := o1 - Gn * .12; var m := .75 + .25 * sin(i * 2.1); K.a.tri(v, v + e * m, v + f * m, Gn, blu[(i * 5 + 1) % 6]); K.a.quad(v + e * m, v + f * m, v + f * 1.45, v + e * 1.45, Gn, blu[(i * 3) % 6])
	# portico bianco: pavimento, gradini, lamelle ai lati, due pilastri, tettoia piatta, portone di legno, vasi
	var b := func(d: float, s: float, h: float) -> Vector3: var v := c + Vector2(d, s).rotated(an); return K.p(v.x, v.y, h)
	var h0 := q + .6; K.a.scatola(b.call(11.5, 0, q - .8), 2.1, 3.15, 1.4, an, Color("#a9604a"))
	for k in 3: K.a.scatola(b.call(13.6 + .175 + k * .35, 0, q - .5), .175, 3.0, .95 - k * .15, an, Color("#a9604a") if k % 2 else Color("#9a5542"))
	K.a.scatola(b.call(11.4, 0, h0 + 3.05), 2.7, 3.5, .42, an, BIANCO)
	for s: float in [-1.0, 1.0]:
		for k in 11: K.det.scatola(b.call(9.9 + k * .36, s * 3.05, h0), .07, .11, 3.05, an, BIANCO if k % 2 else Color("#5d5a55"))
		K.a.scatola(b.call(11.7, s * 3.1, h0), 1.9, .03, 3.05, an, Color("#b9b5ab")); K.a.scatola(b.call(13.3, s * 2.6, h0), .14, .14, 3.05, an, BIANCO)
		var v := c + Vector2(12.9, s * 1.9).rotated(an); K.C._cilindro(K.a, K.p(v.x, v.y, h0), .28, .5, Color("#8f5a3f"), 8); P3.palla(K.a, K.p(v.x, v.y, h0 + .85), .42, .48, Color("#4b7038"))
	K.a.scatola(b.call(9.75, 0, h0), .3, 1.9, 3.05, an, BIANCO)
	for s: float in [-.62, .62]:
		K.a.scatola(b.call(10.08, s, h0), .05, .6, 2.5, an, Color("#6b4128"))
		for k in 3: K.det.scatola(b.call(10.14, s, h0 + .2 + k * .78), .02, .45, .6, an, Color("#7e5033"))
	return q + 17.0

static func _medie(K) -> float:
	var t := 470.6; var col := Color("#ece3cf"); var P := [[1075, 513], [1070.5, 519], [1068, 517], [1062.5, 524.5], [1070, 529.5], [1077, 527.5], [1078.5, 545.5], [1069, 547], [1068, 542.5], [1051, 545.5], [1051.5, 549], [1038, 549.5], [1039.5, 560], [1036.5, 560.5], [1037.5, 567.5], [1068.5, 562], [1067.5, 555.5], [1072.5, 554.5], [1073, 557.5], [1092.5, 554.5], [1087.5, 526.5], [1082, 527.5], [1086.5, 521.5]]
	var L: Array = K.corpo(P, 452.0, t, col, "no"); var q := PackedVector2Array()
	for z in K.giro(P): q.append(z + Vector2(30000, 25000) - K.C.O)
	K.C._tetto_contorno(q, t - K.C.q0, Color("#8b8f92"), K.tt)
	for l in L:
		l.scat(K.a, 0, l.L, t - .12, t + .12, .45, Color("#a9a79f")); var g := terra_lato(l)
		if l.L < 3.5: continue
		l.rett(K.a, 0, l.L, g.y - .5, g.x + .7, Color("#a59a87"), .03)
		for k in 3:  # finestre a nastro: una fascia scura coi montanti e, sotto, il davanzale
			var h: float = t - 2.35 - k * 3.5
			if h < g.x + 1.0: break
			l.rett(K.a, .6, l.L - .6, h, h + 1.45, P3.VETRO, .04); l.scat(K.a, .5, l.L - .5, h - .14, h, .12, BIANCO)
			var n := maxi(1, roundi((l.L - 1.2) / 1.7))
			for i in n + 1: var s: float = .6 + (l.L - 1.2) * i / n; l.rett(K.det, s - .05, s + .05, h, h + 1.45, BIANCO, .06)
			for i in n: if i % 5 in [1, 2]: l.rett(K.det, .6 + (l.L - 1.2) * i / n, .6 + (l.L - 1.2) * (i + 1) / n, h + .9, h + 1.45, Color("#8f9a9e"), .05)
	var E = P3.lato(L, 1091.5, 548); var s: float = (Vector2(1091.3, 548) - E.da).dot(E.u); var g := terra(E, s)  # ingresso verso il cancello
	E.scat(K.a, s - 2.4, s + 2.4, g + 2.9, g + 3.1, 1.6, BIANCO); E.rett(K.a, s - 1.7, s + 1.7, g - .3, g + 2.7, Color("#6f2f28"), .07); E.rett(K.a, s - 1.4, s - .1, g + .9, g + 2.5, P3.VETRO, .09); E.rett(K.a, s + .1, s + 1.4, g + .9, g + 2.5, P3.VETRO, .09); E.scritta("SCUOLE MEDIE", s, g + 3.45, .42, Color("#5a5148"))
	return t + 1.5

static func _palazzetto(K) -> float:
	var t := 471.6; var col := Color("#eba477"); var OTTO := [[1146, 520.5], [1150.5, 506.5], [1144.5, 493.5], [1130.5, 489], [1117, 495], [1112.5, 509], [1119, 522.5], [1133, 527]]
	var c := Vector2.ZERO
	for p in OTTO: c += Vector2(p[0], p[1]) / 8
	for l in K.corpo(OTTO, 457.5, t, col, "no"):
		var g := terra_lato(l); l.rett(K.a, 0, l.L, g.y - .6, minf(g.x + .5, 466.2), Color("#b7ada0"), .03)
		for k in 3:  # tre gruppi di finestre a nastro coi telai scuri
			var s0: float = l.L * (k + .09) / 3; var s1: float = l.L * (k + .91) / 3; l.rett(K.a, s0 - .08, s1 + .08, t - 2.28, t - .72, Color("#3a3634"), .03); l.rett(K.a, s0, s1, t - 2.2, t - .8, P3.VETRO, .045)
			for i in range(1, 4): var s := lerpf(s0, s1, i / 4.0); l.rett(K.det, s - .05, s + .05, t - 2.2, t - .8, Color("#3a3634"), .06)
			l.rett(K.det, s0, s1, t - 1.55, t - 1.48, Color("#3a3634"), .06)
		var h: float = maxf(g.x + .8, 463.4)
		for k in 7: if h < t - 3.4: l.rett(K.det, l.L * (k + .5) / 7 - .45, l.L * (k + .5) / 7 + .45, h, h + .45, Color("#7c6a5c"), .04)
		# gronda sottile e scura, tetto a spicchi molto basso coi giunti
		l.scat(K.a, -.25, l.L + .25, t - .05, t + .17, .7, Color("#3f3d3c")); var cima: Vector3 = K.p(c.x, c.y, t + 2.3); var A: Vector3 = l.pt(-.28, t + .17, .7); var B: Vector3 = l.pt(l.L + .28, t + .17, .7); var n := (B - A).cross(cima - A).normalized(); n *= signf(n.y); var gri := Color("#b4b8ba")
		for i in 6: K.a.tri(A.lerp(B, i / 6.0), A.lerp(B, (i + 1) / 6.0), cima, n, gri.darkened(.06 * (i % 2)))
		if l.n.y > -.45 and l.n.x < .8:  # pannelli solari sulle falde verso sud
			var U := (B - A).normalized(); var V := (cima - (A + B) / 2).normalized()
			for i in 3: for j in 3: var o := (A + B) / 2 + V * (3.0 + i * 1.9) + U * (j - 1) * 2.2 + n * .12; K.det.quad(o - U * 1.0, o + U * 1.0, o + U * 1.0 + V * 1.6, o - U * 1.0 + V * 1.6, n, Color("#22324d") if (i + j) % 2 else Color("#283a58"))
	# ingresso basso a sud: dalla 0.17.0 ci si entra (gze_pallavolo)
	var q := 461.6; var AT := [[1122.6, 522.5], [1123.5, 527.5], [1126, 528], [1128.5, 527.2], [1129.3, 524.5]]
	for l in K.corpo(AT, 457.5, q + 3.5, col.lightened(.08)):
		if l.n.y < .5: continue
		l.scat(K.a, 0, l.L, q + 3.0, q + 3.2, .9, Color("#3f3d3c")); l.rett(K.a, .15, l.L - .15, q - .1, q + 2.5, Color("#3a3634"), .04); l.rett(K.a, .3, l.L / 2 - .05, q + .1, q + 2.35, P3.VETRO, .06); l.rett(K.a, l.L / 2 + .05, l.L - .3, q + .1, q + 2.35, P3.VETRO, .06)
	var F = null
	for l in K.corpo([[1119, 522.5], [1133, 527], [1132.9, 526.8], [1119.1, 522.3]], t - 3.0, t - 2.99, col, "no"): if l.n.y > .5 and l.L > 10: F = l
	if F: F.scritta("PALAZZETTO DELLO SPORT", F.L / 2, t - 3.1, .62, Color("#5b2c22"), .1)
	return t + 2.4

static func _tribuna(K) -> float:
	var f0 := 458.7; var P := [Vector2(1157, 537), Vector2(1184.5, 484), Vector2(1178, 480.5), Vector2(1150.5, 534)]  # fronte (verso il campo) e dietro
	var u: Vector2 = (P[1] - P[0]).normalized(); var w: Vector2 = (P[2] - P[1]).normalized(); var L: float = P[0].distance_to(P[1]); var an := u.angle(); var W: float = P[1].distance_to(P[2]); var n := 7
	var b := func(s: float, v: float, h: float) -> Vector3: var q: Vector2 = P[0] + u * s + w * v; return K.p(q.x, q.y, h)
	for i in n:
		var h := f0 + .9 + i * .42; K.a.scatola(b.call(L / 2, 1.3 + (i + .5) * (W - 1.5) / n, 453.5), L / 2, (W - 1.5) / n / 2, h - 453.5, an, CEMENTO.darkened(.05 * (i % 2)))
		for k in 3: K.det.scatola(b.call(L * (k + .5) / 3, 1.3 + (i + .62) * (W - 1.5) / n, h), L / 6 - .9, .17, .05, an, [Color("#3f7a4a"), Color("#e4e0d2"), Color("#3f7a4a")][k])
	K.a.scatola(b.call(L / 2, .3, 453.5), L / 2, 1.0, f0 + .1 - 453.5, an, CEMENTO.darkened(.1)); Q3.T3.ringhiera(K.fe, b.call(.1, -.55, f0 + .1), b.call(L - .1, -.55, f0 + .1), 0.0, L, .1, 1.05)
	var top := f0 + .9 + n * .42; K.a.scatola(b.call(L / 2, W - .12, 455.0), L / 2, .12, top + 2.6 - 455.0, an, Color("#d8d2c4"))  # muro dietro e tettoia di lamiera su pilastri
	for s: float in [.06, L - .06]: for i in n: K.a.scatola(b.call(s, 1.3 + (i + .5) * (W - 1.5) / n, f0 + .9 + i * .42), .06, (W - 1.5) / n / 2, .9, an, Color("#d8d2c4"))
	for k in 9: K.a.scatola(b.call(.4 + (L - .8) * k / 8, 2.9, f0 + 1.3), .09, .09, 6.3, an, Color("#6f767b"))
	var A: Vector3 = b.call(-.4, .4, f0 + 7.9); var B: Vector3 = b.call(L + .4, .4, f0 + 7.9); var D: Vector3 = b.call(-.4, W + .3, top + 2.7); var E: Vector3 = b.call(L + .4, W + .3, top + 2.7); var N := (B - A).cross(D - A).normalized(); N *= signf(N.y)
	for k in 24: for g: float in [1.0, -1.0]: K.a.quad(A.lerp(B, k / 24.0), A.lerp(B, (k + 1) / 24.0), D.lerp(E, (k + 1) / 24.0), D.lerp(E, k / 24.0), N * g, Color("#9ba1a4").darkened(.07 * (k % 2) + (.25 if g < 0 else 0.0)))
	K.a.quad(A - Vector3(0, .3, 0), B - Vector3(0, .3, 0), B, A, Vector3(-w.x, 0, -w.y), Color("#4f7a56"))
	return f0 + 8.0

static func _scuola(K) -> float:
	var t := 387.6; var col := Color("#ecd99a"); var P := [[605.5, 69.5], [588, 78.5], [590.5, 84], [585.5, 86.5], [598, 110.5], [603.5, 123.5], [611.5, 149.5], [624.5, 145.5], [621, 135.5], [618, 136.5], [614, 122.5], [621.5, 119.5], [614, 101], [606, 104], [599.5, 91.5], [602.5, 89.5], [597.5, 80.5], [598, 80], [609, 100.5], [618, 96], [616, 88.5]]
	var q0 := 373.4; var v0 := q0 + 3.6; var v1 := 385.4  # il corpo sui pilastri
	for l in K.corpo(P, 367.0, t, col):
		if l.L < 3: continue
		var g := terra_lato(l); var coperto: bool = (l.da + l.u * l.L / 2).distance_to(Vector2(600.75, 117)) < 1
		l.rett(K.a, 0, l.L, g.y - .5, minf(g.x + 2.2, t - 3.4), Color("#a8988a"), .03); l.scat(K.a, 0, l.L, minf(g.x + 2.2, t - 3.4), minf(g.x + 2.35, t - 3.25), .08, Color("#d9cfba")); l.scat(K.a, 0, l.L, t - .55, t - .3, .14, BIANCO)
		for k in 4:
			var h: float = t - 2.75 - k * 3.35; var n := maxi(1, int(l.L / 3.1))
			if h < g.x + .6: break
			for i in n: if not (coperto and h < v1): l.fin((i + .5) * l.L / n, h, 1.5, 1.75, Color("#b98d4c"), [.25, .5, 0.0][(i + k) % 3])
	# volume chiaro sollevato, tetto piatto con la ringhiera, pilastri bianchi, pannello del murale
	var M := [[589, 115], [594, 127], [603.5, 123.5], [598, 110.5]]; var chiaro := Color("#f0ead9")
	for l in K.corpo(M, v0, v1, chiaro):
		if l.L > 8 and l.n.x > .6: continue
		var A: Vector3 = l.pt(.15, v1 + .28, -.15); var B: Vector3 = l.pt(l.L - .15, v1 + .28, -.15); Q3.T3.ringhiera(K.fe, A, B, 0.0, l.L, .05, .95); l.scat(K.a, 0, l.L, v0 - .02, v0 + .3, .05, chiaro.darkened(.1))
		if l.n.x < -.6:
			var s0: float = l.L / 2 - 5.5; l.scat(K.a, s0 - .15, s0 + 11.15, v0 + .45, v0 + 7.75, .06, BIANCO)  # cornice: il disegno è 11 x 7 m
			K.te.quad(l.pt(s0, v0 + .6, .08), l.pt(s0 + 11, v0 + .6, .08), l.pt(s0 + 11, v0 + 7.6, .08), l.pt(s0, v0 + 7.6, .08), l.N, Color(1, 0, 1), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0))
			for k in 4: K.a.scatola(l.pt(.5 + (l.L - 1.0) * k / 3, q0 - .6, -.45), .24, .24, v0 - q0 + .6, l.ang, BIANCO)
			K.a.quad(l.pt(0, v0 - .01, 0), l.pt(l.L, v0 - .01, 0), l.pt(l.L, v0 - .01, -10), l.pt(0, v0 - .01, -10), Vector3.DOWN, Color("#cfc8b8"))
			for k in 2: K.a.scatola(l.pt(2.5 + (l.L - 5.0) * k, q0 - .6, -5.0), .24, .24, v0 - q0 + .6, l.ang, BIANCO)
		else:
			var n := maxi(1, int(l.L / 3.0))
			for k in 2: for i in n: l.fin((i + .5) * l.L / n, v0 + 1.1 + k * 3.6, 1.5, 1.6, Color("#b98d4c"), .3 * k)
	return t + .3

# ------------------------------------------------------------------ il resto: recinti, campi, giardini
static func blocco(C: Node, d: Dictionary, te: Object, a: Object, det: Object, tetti: Object, fe: Object, ogg: Dictionary, qui: Callable) -> void:
	_attrezzi(C, ogg, qui)
	var tr := func() -> int: return (te.V.size() + a.V.size() + det.V.size() + fe.V.size()) / 3
	for t in G.ALBERI:
		if not qui.call(t[0].x, t[0].y): continue
		if t[3] < 0: cipresso(C, a, t[0], t[2])
		else: albero(C, ogg, t)
	for z in [["chiesa", 1040, 600, _intorno_praga], ["medie e palazzetto", 1098, 545, _intorno_medie], ["stadio", 1206, 528, _stadio], ["campetti", 530, 72, _campetti], ["giardini", 560, 130, _giardini]]:
		var q: Vector2 = G.q4(z[1], z[2])
		if qui.call(q.x, q.y): var n0: int = tr.call(); z[3].call(C, te, a, det, fe, ogg); print("Luoghi3D: %s %d triangoli" % [z[0], tr.call() - n0])
static func _intorno_praga(C: Node, _te: Object, a: Object, _det: Object, fe: Object, ogg: Dictionary) -> void:
	for P in G.PRAGA_REC: recinto(C, a, fe, P, .5, 1.0, Color("#b3ab9c"), .05)
	for t in [[1046, 616.5, 0.0], [1052, 616.8, 0.0], [1058, 616.8, 0.0]]: var q: Vector2 = G.q4(t[0], t[1]); ogg.panchina.append([C._tr(q.x, q.y, t[2], 1.0), Color.WHITE])
static func _intorno_medie(C: Node, te: Object, a: Object, det: Object, fe: Object, ogg: Dictionary) -> void:
	for P in G.MEDIE_REC: recinto(C, a, fe, P, .7, 1.05, Color("#a89f8f"), .8)
	for P in G.PALA_REC: recinto(C, a, fe, P, .55, 1.0, CEMENTO, .8)
	# cancello rosso aperto: due pilastri e due ante girate verso l'interno
	var f: PackedVector2Array = G.fianco(9271, 1, 1.3); var q: Vector2 = G.q4(G.MEDIE_CANCELLO.x, G.MEDIE_CANCELLO.y); var b := f[0]; var d_ := Vector2.DOWN
	for i in f.size() - 1: var z := Geometry2D.get_closest_point_to_segment(q, f[i], f[i + 1]); if z.distance_to(q) < b.distance_to(q): b = z; d_ = (f[i + 1] - f[i]).normalized()
	for s: float in [-1.0, 1.0]:
		var p := b + d_ * 25 * s; var c: Vector3 = C._p3(p.x, p.y, -.3); a.scatola(c, .25, .25, 2.4, d_.angle(), Color("#b9ad98")); a.scatola(c + Vector3(0, 2.4, 0), .32, .32, .12, d_.angle(), Color("#8d8475"))
		var v := Vector2(-absf(d_.y), 0).rotated(.25 * s).normalized(); var m := p + v * 11; var h: Vector3 = C._p3(m.x, m.y, .1)
		for k in 9: det.scatola(h + Vector3(v.x, 0, v.y) * (k - 4) * .26, .03, .03, 1.75, v.angle(), Color("#b52e26"))
		for y: float in [.15, .95, 1.7]: a.scatola(h + Vector3(0, y, 0), 1.1, .035, .07, v.angle(), Color("#b52e26"))
	var g: Vector3 = C._p3(G.q4(1095.2, 547.6).x, G.q4(1095.2, 547.6).y, -.3); a.scatola(g, 1.1, 1.0, 2.9, 0.0, BIANCO); a.scatola(g + Vector3(0, 2.9, 0), 1.3, 1.2, .14, 0.0, Color("#8b8f92")); a.scatola(g + Vector3(1.08, 1.3, 0), .05, .6, .95, 0.0, P3.VETRO); a.scatola(g + Vector3(0, 1.3, .98), .6, .05, .95, 0.0, P3.VETRO)
	faro(C, a, ogg, G.q4(1108, 522), 9.0, G.q4(1113, 530), 2, 7.0)
	var k: Vector2 = G.q4(1121, 531); Arr3.cartello(C, a, k.x, k.y, 0.0, "APRE PRESTO", 2.2, 2.3, .6, Color("#8a4a38"), .26)
static func _stadio(C: Node, _te: Object, a: Object, det: Object, fe: Object, ogg: Dictionary) -> void:
	var S: Dictionary = G.ST
	if S.is_empty(): return
	for P in S.rec:
		rete(C, fe, Array(P), 0.0, 2.5)
		for i in P.size() - 1: a.scatola((C._p3(P[i].x, P[i].y, 2.45) + C._p3(P[i + 1].x, P[i + 1].y, 2.45)) / 2, P[i].distance_to(P[i + 1]) / 20, .03, .06, (P[i + 1] - P[i]).angle(), Color("#2f5a3a"))
	for q: Vector2 in S.fari: faro(C, a, ogg, q, 18.0, S.c, 4, 22.0)
	for q: Vector2 in S.panche:  # panchine coperte: fondo, tettuccio curvo trasparente azzurrino, sedute
		var b: Vector3 = C._p3(q.x, q.y); var an: float = S.u.angle(); var v := Vector3(S.v.x, 0, S.v.y); a.scatola(b + v * .55, 2.6, .05, 1.9, an, Color("#8fb4c4")); a.scatola(b + v * .05 + Vector3(0, 1.9, 0), 2.65, .62, .07, an, Color("#a9cad6")); a.scatola(b + v * .2, 2.4, .22, .45, an, Color("#2f6a8a"))
		for s: float in [-2.55, 2.55]: a.scatola(b + Vector3(S.u.x, 0, S.u.y) * s + v * .25, .04, .33, 1.9, an, Color("#8fb4c4"))
	var k: Vector2 = S.cancello + (S.u * 1.0 + S.v * 2.6) * 10; Arr3.cartello(C, a, k.x, k.y, S.v.angle() + PI, "STADIO", 2.3, 1.7, .55, Color("#2f5a3a"), .3)
static func _campetti(C: Node, te: Object, a: Object, det: Object, fe: Object, ogg: Dictionary) -> void:
	var an: float = G.SG_ANG; var legno := Color("#b98a4e"); var pq := func(q: Vector2, h: float) -> Vector3: return P3.pq(C, q, h)
	for S in G.GRADINATE:
		if S.tipo == "sgav": Q3.gradinata(C, a, S, Color("#c9c4b6"))
		elif S.tipo == "gradoni":
			var d: Vector2 = (S.b - S.a).normalized(); var p: float = S.a.distance_to(S.b) / S.n; var w := d.orthogonal()
			for i in S.n:
				var h: float = S.qa + (i + 1) * (S.qb - S.qa) / S.n; var c: Vector2 = S.a + d * p * (i + .5); a.scatola(pq.call(c, h - 1.0), p / 20, S.hw, 1.0, d.angle(), CEMENTO.darkened(.04 * (i % 2)))
				for k: float in [-.75, 0.0, .75]: det.scatola(pq.call(c + w * S.hw * 10 * k - d * p * .12, h), p / 20 * .62, S.hw * (.2 if k else .41) - .1, .05, d.angle(), legno if i % 2 else Color("#d8b234"))
	# gradinata bassa a nord del calcetto: due file, legno e giallo
	for r in 2:
		var m: Vector2 = (G.sg(G.SG_A, 1.5, .68 - r * .45) + G.sg(G.SG_D, -2.5, .68 - r * .45)) / 2; var hl: float = G.sg(G.SG_A, 1.5, 0).distance_to(G.sg(G.SG_D, -2.5, 0)) / 20
		a.scatola(pq.call(m, 359.7), hl, .225, .7 + r * .4, an, CEMENTO); det.scatola(pq.call(m, 360.4 + r * .4), hl - .1, .19, .05, an, Color("#d8b234") if r else legno)
	# muretto verde con la rete alta; reti dietro le porte
	var R: Array = G.SG_RETE; Q3.muretto(C, a, R[0], R[1], .13, .6, Color("#2f7a4a"), .6); rete(C, fe, R, .55, 4.0)
	rete(C, fe, [G.sg(G.SG_B, .2, .55), G.sg(G.SG_C, 0, .6)], .0, 2.2); rete(C, fe, [G.sg(G.SG_A, .1, -.3), G.sg(G.SG_B, .1, .5)], 0.0, 4.0)
	for l in G.SG_FIANCHI:
		for i in 10: ring(C, fe, l[0].lerp(l[1], i / 10.0), l[0].lerp(l[1], (i + 1) / 10.0), 362.0 + .58 * (i + .6), 362.0 + .58 * (i + 1.0))
	for l in G.SG_CIMA: Q3.ringhiera(C, fe, l[0], l[1], 0.0, 1.0)
	for t: float in [.42, .58]: var q: Vector2 = G.SG_CIMA[0][0].lerp(G.SG_CIMA[1][1], t); a.scatola(C._p3(q.x, q.y, -.3), .28, .28, 2.5, an, Color("#c9b79a")); a.scatola(C._p3(q.x, q.y, 2.2), .34, .34, .12, an, Color("#8d8475"))
	ring(C, fe, G.sg(G.SG_D, 1.62, 1), G.sg(G.SG_D, 1.62, 5), 360.0, 362.0); ring(C, fe, G.sg(G.SG_D, .28, 1), G.sg(G.SG_D, .28, 5), 360.0, 362.0)
	for l in [[G.SG_C, .9, 1.0, 1.25, .38, 8.6], [G.SG_D, 1.0, -.62, .95, .28, 8.0], [G.SG_D, .8, 5.3, .42, .7, 2.97], [G.SG_C, .75, .2, .38, .9, 2.97]]: a.scatola(pq.call(G.sg(l[0], l[1], l[2]), 359.0), l[3], l[4], l[5], an, Color("#cdbf9f"))  # dove si toccano i muri dei due campi
	# spogliatoi: muro chiaro con la fascia verde, tre porte, tetto grigio; il chiosco con la luce accesa
	var s: Vector2 = G.sg(G.SG_SPO, 0, 0); var e := Vector3(cos(an), 0, sin(an)); var n := Vector3(-sin(an), 0, cos(an)); var b: Vector3 = pq.call(s, 364.9 - 1.2)
	a.scatola(b, 10, 3, 4.2, an, Color("#ece6d6")); a.scatola(b + Vector3(0, 1.2, 0), 10.03, 3.03, .7, an, Color("#3f8a5a")); a.scatola(b + Vector3(0, 4.2, 0), 10.4, 3.4, .2, an, Color("#8b8f92"))
	for g: float in [1.0, -1.0]:
		for k in 3: a.scatola(b + e * (k - 1) * 5.6 + n * 3.02 * g + Vector3(0, 1.2, 0), .5, .05, 2.1, an, Color("#4b5a52"))
		for k in 4: det.scatola(b + e * (k - 1.5) * 5.6 + n * 3.02 * g + Vector3(0, 3.1, 0), .6, .05, .5, an, P3.VETRO)
	var q: Vector2 = G.sg(G.SG_SPO, 14, 0); var c: Vector3 = C._p3(q.x, q.y, -.5); a.scatola(c, 1.6, 1.3, 3.1, an, Color("#c8502f")); a.scatola(c + Vector3(0, 3.1, 0), 1.9, 1.8, .14, an, Color("#f0e6d0"))
	for g: float in [1.0, -1.0]: a.scatola(c + n * 1.28 * g + Vector3(0, 1.6, 0), 1.2, .05, 1.0, an, Color(1.0, .84, .52, .9)); a.scatola(c + n * 1.5 * g + Vector3(0, 1.48, 0), 1.35, .25, .08, an, legno); Arr3.scritta(a, "SU CAMPETTU", c + n * 1.83 * g + Vector3(0, 3.0, 0), -e * g, .24, Color("#7a2c1c"))
	for l in G.SG_FARI: var p: Vector2 = G.sg(l[0], l[1], l[2]); faro(C, a, ogg, p, l[3], G.sg(G.SG_A, 15, 12) if p.x < G.q4(536, 0).x or l[0] == G.SG_D else G.sg(G.SG_D, 8, 13), 3, 11.0)
static func ring(C: Node, fe: Object, p: Vector2, q: Vector2, hp: float, hq: float) -> void: P3.ring(C, fe, p, q, hp, hq)
static func _giardini(C: Node, te: Object, a: Object, det: Object, fe: Object, ogg: Dictionary) -> void:
	var c := PackedVector2Array(G.GIARD.map(func(p) -> Vector2: return Vector2(p[0], p[1])))
	for P: PackedVector2Array in G.GIARD_REC:
		recinto(C, a, fe, P, .5, 1.55, Color("#a79a85"), .02)
		for i in P.size() - 1:  # siepe dietro, un metro verso l'interno
			var d: Vector2 = (P[i + 1] - P[i]).normalized(); var w := d.orthogonal() * 8.0; var m: Vector2 = (P[i] + P[i + 1]) / 2
			if not Geometry2D.is_point_in_polygon((m + w) / 10 - Vector2(30000, 25000), c): w = -w
			if P[i].distance_to(P[i + 1]) > 20: siepe(C, a, P[i] + w + d * 6, P[i + 1] + w - d * 6)
	for l in G.GIARD_PIL: var q: Vector2 = G.q4(l[0].x, l[0].y); Q3.blocco_te(te, C._p3(q.x, q.y, -.4), .3, .3, 2.9, l[1], Q3.GRIGIA); a.scatola(C._p3(q.x, q.y, 2.5), .38, .38, .14, l[1], Color("#c4b9a4"))
	for t in G.GIOCHI: var q: Vector2 = G.q4(t[1], t[2]); C._gioco(t[0], q.x, q.y, t[3], a, ogg)
	for k in G.AIUOLE.size(): P3.aiuola(C, a, det, ogg, G.AIUOLE[k], k == 0, 1.9)
	for k in G.LAMP4.size(): lampione4(C, a, det, G.q4(G.LAMP4[k][0], G.LAMP4[k][1]), 4 if k % 2 else 3)
	for s in [[G.SLARGO, 4.9, 7, 1.0], [G.SLARGO2, 3.1, 4, 2.2]]:
		for i in s[2]:
			var t: float = s[3] + TAU * i / s[2]; var p: Vector2 = s[0] + Vector2.from_angle(t) * s[1]
			if G._viale_d(p + Vector2.from_angle(t) * 2.2) < 1.9: continue
			var q: Vector2 = G.q4(p.x, p.y); ogg.panchina.append([C._tr(q.x, q.y, t + PI / 2, 1.0), Color.WHITE])
	# ingresso della scuola: pilastri di pietra rossiccia, cancello di ferro, recinzione bassa ai lati
	var ros := Color("#a8705a"); var V: Array = []
	for p in G.SCUOLA_PIL: var q: Vector2 = G.q4(p[0], p[1]); V.append(q); a.scatola(C._p3(q.x, q.y, -.4), .36, .36, 3.3, G.SCUOLA_ANG, ros); a.scatola(C._p3(q.x, q.y, 2.9), .44, .44, .16, G.SCUOLA_ANG, ros.lightened(.25))
	for k in 5: for y in 1: det.scatola(C._p3(V[0].x, V[0].y, .4 + k * .5) , .375, .375, .03, G.SCUOLA_ANG, ros.darkened(.3)); det.scatola(C._p3(V[1].x, V[1].y, .4 + k * .5), .375, .375, .03, G.SCUOLA_ANG, ros.darkened(.3))
	Q3.ringhiera(C, fe, V[0], V[1], .05, 2.3, .05)
	for l in G.SCUOLA_REC: recinto(C, a, fe, PackedVector2Array([G.q4(l[0][0], l[0][1]), G.q4(l[1][0], l[1][1])]), .45, .85, ros.lightened(.2), .05)
## siepe: come il muretto ma a pezzi da 3 m (segue lo stesso il terreno, costa un terzo)
static func siepe(C: Node, a: Object, p: Vector2, q: Vector2) -> void:
	var n := maxi(1, ceili(p.distance_to(q) / 30)); var w := (q - p).normalized().orthogonal() * 3.5; var h := Vector3(0, 1.25, 0); var g := Vector3(0, .3, 0); var col := Color("#38602a")
	for i in n:
		var A := p.lerp(q, float(i) / n); var B := p.lerp(q, float(i + 1) / n); var k := col.lightened(.04 * (i % 2)); var V: Array = [C._p3(A.x - w.x, A.y - w.y), C._p3(B.x - w.x, B.y - w.y), C._p3(B.x + w.x, B.y + w.y), C._p3(A.x + w.x, A.y + w.y)]; var N := Vector3(w.x, 0, w.y).normalized()
		a.quad(V[0] + h, V[1] + h, V[2] + h, V[3] + h, Vector3.UP, k); a.quad(V[0] - g, V[1] - g, V[1] + h, V[0] + h, -N, k.darkened(.15)); a.quad(V[3] - g, V[2] - g, V[2] + h, V[3] + h, N, k.darkened(.15))
		if i == 0: a.quad(V[0] - g, V[3] - g, V[3] + h, V[0] + h, -N.cross(Vector3.UP), k.darkened(.2))
		if i == n - 1: a.quad(V[1] - g, V[2] - g, V[2] + h, V[1] + h, N.cross(Vector3.UP), k.darkened(.2))
