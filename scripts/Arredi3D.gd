extends RefCounted
## 0.14.1: gli oggetti che prima erano solo disegnati a terra, in 3D. blocco() gira nel thread del blocco (Citta3D._calcola_blocco):
## legge i dati di G e riempie a (colori), vt (vetro trasparente), fe (ringhiere). C = Citta3D; misure in metri.
## Quello che è lungo (pullman) prende più quote e si inclina; quello che sta dritto (pensilina, chiosco) ha i pali che arrivano a terra.

const GRIGIO := Color("#7a7f86")
const SCURO := Color("#2a2d33")
const FRASI := ["BUS", "P", "P 2 €", "STAZIONE", "VIGILANZA", "PRONTO SOCCORSO", "PARCHEGGIO", "CANALIS SPORT", "AVIO", "Comune di Ozieri", "POLIZIA", "BAR POLO", "GOMMISTA", "TIPOGRAFIA", "PALAZZI LOGUDORO", "PALAZZETTO DELLO SPORT", "APRE PRESTO", "SCUOLE MEDIE", "SCUOLA DELEDDA", "SU CAMPETTU", "STADIO", "MIRTO", "SA POMPA", "BENTHU", "CHERVU", "1,79", "1,69"]
static var _lettere := {}  # scritta -> [triangoli alti 1, larghezza]: si fanno sul thread principale (prepara)

static func prepara() -> void:
	if _lettere.size(): return
	for s: String in FRASI:
		var t := TextMesh.new(); t.text = s; t.font = Furo.font_rubik(800); t.font_size = 32; t.pixel_size = 1.0 / 32; t.depth = 0.0; t.curve_step = 6.0
		var V: PackedVector3Array = t.get_mesh_arrays()[Mesh.ARRAY_VERTEX]; var I = t.get_mesh_arrays()[Mesh.ARRAY_INDEX]; var out := PackedVector2Array(); var r := Rect2()
		for i in (I.size() if I else V.size()): var v: Vector3 = V[I[i]] if I else V[i]; out.append(Vector2(v.x, v.y)); r = Rect2(out[0], Vector2.ZERO) if i == 0 else r.expand(out[i])
		for i in out.size(): out[i] = (out[i] - r.get_center()) / r.size.y
		_lettere[s] = [out, r.size.x / r.size.y]
static func largo(s: String) -> float: return _lettere[s][1] if _lettere.has(s) else 1.0  # larghezza di una scritta alta 1
## scritta piatta: centro, verso destra (u), altezza delle lettere. Si legge da u × su
static func scritta(a: Object, s: String, c: Vector3, u: Vector3, h: float, col := Color.WHITE) -> void:
	if not _lettere.has(s): return
	var n := u.cross(Vector3.UP).normalized(); var V: PackedVector2Array = _lettere[s][0]
	for i in range(0, V.size(), 3): a.tri(c + (u * V[i].x + Vector3.UP * V[i].y) * h, c + (u * V[i + 1].x + Vector3.UP * V[i + 1].y) * h, c + (u * V[i + 2].x + Vector3.UP * V[i + 2].y) * h, n, col)
## cartello su un palo, scritto da due lati: alto fino a top
static func cartello(C: Node, a: Object, x: float, y: float, ang: float, s: String, top: float, lar: float, alt: float, col: Color, lett: float) -> void:
	var b: Vector3 = C._p3(x, y); var u := Vector3(cos(ang), 0, sin(ang)); var n := u.cross(Vector3.UP)
	C._cilindro(a, b - Vector3(0, .3, 0), .06, top + .3, GRIGIO)
	a.scatola(b + Vector3(0, top - alt, 0), lar / 2, .05, alt, ang, col)
	var m := b + Vector3(0, top - alt / 2, 0)
	scritta(a, s, m + n * .07, u, lett); scritta(a, s, m - n * .07, -u, lett)

## quote sotto un rettangolo (px, angolo): [minima, massima, salto più forte tra due punti vicini (50 cm)]
static func sotto(G: Node, x: float, y: float, ang: float, hl: float, hw: float) -> Array:
	var lo := INF; var hi := -INF; var salto := 0.0; var n := maxi(1, ceili(hl / 2.5)); var m := maxi(1, ceili(hw / 2.5)); var prima := PackedFloat32Array()
	for i in range(-n, n + 1):
		var riga := PackedFloat32Array()
		for j in range(-m, m + 1):
			var p := Vector2(x, y) + Vector2(hl * i / n, hw * j / m).rotated(ang); var q: float = G.quota(p.x, p.y); lo = minf(lo, q); hi = maxf(hi, q)
			if riga.size(): salto = maxf(salto, absf(q - riga[-1]))
			if prima.size(): salto = maxf(salto, absf(q - prima[riga.size()]))
			riga.append(q)
		prima = riga
	return [lo, hi, salto]

## pullman appoggiato sui due assi: piano inclinato come il terreno, alzato finché nessun punto del fondo sta sotto terra; le ruote
## arrivano sempre a terra. Torna [trasformazione, [centro di ogni ruota]]
const BUS_FONDO := .35
const RUOTA := .5
static func pullman_posa(C: Node, b: Dictionary) -> Array:
	var L: float = b.hl / 10.0; var W: float = b.hw / 10.0
	var q := func(s: float, t: float) -> Vector3: var p := Vector2(b.x, b.y) + Vector2(s, t).rotated(b.a) * 10; return C._p3(p.x, p.y)
	var d0: Vector3 = q.call(L * .6, -W * .8); var d1: Vector3 = q.call(L * .6, W * .8); var r0: Vector3 = q.call(-L * .6, -W * .8); var r1: Vector3 = q.call(-L * .6, W * .8)
	var U := (d0 + d1 - r0 - r1).normalized(); var n := (d1 + r1 - d0 - r0).cross(U).normalized(); var T := Transform3D(Basis(U, n, U.cross(n).normalized()), (d0 + d1 + r0 + r1) / 4)
	var su := 0.0; var ns := ceili(L * 2); var nt := ceili(W * 2)
	for i in range(-ns, ns + 1): for j in range(-nt, nt + 1):  # il fondo inclinato si sposta un po' in pianta: la quota si legge dove sta davvero
		var f := T * Vector3(L * i / ns, BUS_FONDO, W * j / nt); su = maxf(su, C._alt((f.x + C.O.x) * 10, (f.z + C.O.y) * 10) + .05 - f.y)
	T.origin.y += su; var R: Array = []
	for s in [-.6, .6]: for t in [-1, 1]:
		var c := T * Vector3(L * s, 0, (W - .16) * t); R.append(Vector3(c.x, C._alt((c.x + C.O.x) * 10, (c.z + C.O.y) * 10) + RUOTA, c.z))
	return [T, R]
static func pullman(C: Node, a: Object, b: Dictionary) -> void:
	var L: float = b.hl / 10.0; var W: float = b.hw / 10.0; var P := pullman_posa(C, b); var T: Transform3D = P[0]; var l = a.get_script().new()
	for q in [[0.0, .45 - BUS_FONDO, L - .1, W - .12, BUS_FONDO, "#1b1b1f"], [0, .95, L, W, .45, "#1f4f9c"], [0, 1.05, L - .05, W + .01, 1.4, "#1b2430"], [0, .6, L, W, 2.45, "#1f4f9c"], [0, .12, L - .3, W - .25, 3.05, "#e4e8ee"], [-1, .25, 1.3, .7, 3.17, "#c3c9d2"]]:
		if L < 4 and q[0] != 0: continue  # scuolabus: niente condizionatori
		l.scatola(Vector3(q[0], q[4] - (.35 if L < 4 and q[4] > 2 else 0.0), 0), q[2], q[3], q[1], 0, Color(b.get("c", q[5]) if q[5] == "#1f4f9c" or (L < 4 and q[5] == "#e4e8ee") else q[5]))
	a.metti(l, T)
	for c: Vector3 in P[1]:  # ruote tonde sul fianco, col mozzo chiaro
		var z := T.basis.z
		for k in 10:
			var e := Vector3.UP.rotated(z, TAU * k / 10) * RUOTA; var f := Vector3.UP.rotated(z, TAU * (k + 1) / 10) * RUOTA
			a.quad(c + e - z * .17, c + f - z * .17, c + f + z * .17, c + e + z * .17, (e + f).normalized(), Color("#17171a"))
			for sg: float in [-1.0, 1.0]: a.tri(c + z * .17 * sg, c + e + z * .17 * sg, c + f + z * .17 * sg, z * sg, Color("#17171a")); a.tri(c + z * .18 * sg, c + e * .5 + z * .18 * sg, c + f * .5 + z * .18 * sg, z * sg, Color("#8d949a"))
static func pensilina_tetto(G: Node, S: Dictionary) -> float: return sotto(G, S.x, S.y, S.a, S.hl, S.hw)[1] + 2.5
static func pensilina(C: Node, a: Object, S: Dictionary) -> void:
	var L: float = S.hl / 10.0; var W: float = S.hw / 10.0; var q: Array = sotto(G, S.x, S.y, S.a, S.hl, S.hw); var lo: float = q[0] - C.q0; var y: float = pensilina_tetto(G, S) - C.q0
	var u := Vector3(cos(S.a), 0, sin(S.a)); var w := Vector3(-sin(S.a), 0, cos(S.a)); var c: Vector3 = C._p3(S.x, S.y)
	for v: Vector2 in G.sseb_pali(): var p: Vector3 = C._p3(v.x, v.y) - Vector3(0, .1, 0); a.scatola(p, .08, .08, y - p.y, S.a, SCURO)
	a.scatola(Vector3(c.x, y, c.z), L, W, .3, S.a, Color("#4a4744"))  # 0.14.3: tetto piatto e scuro, come quello vero
	for s in 4:  # panchine in mezzo
		var b := c + u * lerpf(-L + 2.6, L - 2.6, s / 3.0); b.y = lo - .05; a.scatola(b, 1.3, .25, q[1] - q[0] + .5, S.a, Color("#6e5b45"))

## la cabina di Rai (e quelle messe dal catalogo dell'editor): base in muratura, vetri su tre lati, porta aperta sul lato +x, banchetto lungo
## +y con registro, lampada e ventilatore, sedia. Il tetto ha il suo numero: si dirada quando sei dentro (Citta3D._dirada)
static func cabina(C: Node, a: Object, vt: Object, k: Dictionary) -> void:
	var L: float = k.hl / 10.0; var W: float = k.hw / 10.0; var q: Array = sotto(G, k.x, k.y, k.a, k.hl, k.hw); var b: Vector3 = C._p3(k.x, k.y); var giu: float = b.y - (q[0] - C.q0) + .2
	var l = a.get_script().new(); var g = a.get_script().new(); var T := Transform3D(Basis(Vector3.UP, -k.a), b)
	var sc := func(o: Object, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, col: Color) -> void: o.scatola(Vector3((x0 + x1) / 2, y0, (z0 + z1) / 2), (x1 - x0) / 2, (z1 - z0) / 2, y1 - y0, 0, col)
	var t: float = G.CAB_T / 10.0; var muro := Color("#d9d3c4"); var telaio := Color("#eceae2"); var vetro := Color(.62, .8, .9, .3); var Y1 := 1.25; var Y2 := 3.0; var Y3 := 3.4; var p0: float = G.CAB_P0 / 10.0; var p1: float = G.CAB_P1 / 10.0
	sc.call(l, -L, L, -W, W, -giu, .03, Color("#a8a296"))  # pavimento
	for e in [[-L, L, W - t, W], [-L, L, -W, -W + t], [-L, -L + t, -W, W], [L - t, L, p1, W], [L - t, L, -W, p0]]:
		sc.call(l, e[0], e[1], e[2], e[3], -giu, Y1, muro); sc.call(l, e[0], e[1], e[2], e[3], Y1, Y1 + .07, telaio); sc.call(l, e[0], e[1], e[2], e[3], Y2, Y3, telaio)
		var mx: float = (e[0] + e[1]) / 2; var mz: float = (e[2] + e[3]) / 2; var hx: float = (e[1] - e[0]) / 2 if e[1] - e[0] > t * 1.1 else .02; var hz: float = (e[3] - e[2]) / 2 if e[3] - e[2] > t * 1.1 else .02
		sc.call(g, mx - hx, mx + hx, mz - hz, mz + hz, Y1, Y2, vetro)
	sc.call(l, L - t, L, p0, p1, Y2, Y3, telaio)  # architrave della porta
	for e in [[-L, -W], [L - t, -W], [-L, W - t], [L - t, W - t], [L - t, p1], [-t / 2, W - t]]: sc.call(l, e[0], e[0] + t, e[1], e[1] + t, -giu, Y3, telaio)
	sc.call(l, L, L + 1.5, p0 - .07, p0, .05, Y2 - .05, Color("#5d6f86"))  # porta aperta, appoggiata di fuori
	for e in [[Vector3(0, 3.4, W + .29), Vector3.RIGHT], [Vector3(L + .29, 3.4, (p0 + p1) / 2), Vector3.FORWARD]]:
		l.scatola(e[0] - Vector3(0, .26, 0), 1.45 if e[1] == Vector3.RIGHT else .03, .03 if e[1] == Vector3.RIGHT else 1.0, .52, 0, Color("#1b2a44")); scritta(l, "VIGILANZA", e[0] + e[1].cross(Vector3.UP) * .05, e[1], .34 if e[1] == Vector3.RIGHT else .23)
	# banchetto, sedia e le cose sopra
	var z0: float = W - t - G.CAB_BANCO / 10.0; var z1 := W - t
	sc.call(l, -L + t, L - t, z0, z1, 1.12, 1.2, Color("#8a6a48")); sc.call(l, -L + t, -L + t + .08, z0, z1, 0, 1.12, Color("#6d5134")); sc.call(l, L - t - .08, L - t, z0, z1, 0, 1.12, Color("#6d5134"))
	sc.call(l, -.6, 0, z0 + .12, z0 + .5, 1.2, 1.24, Color("#f4f1ea")); sc.call(l, -.31, -.29, z0 + .12, z0 + .5, 1.24, 1.25, Color("#8d8578"))  # registro aperto
	C._cilindro(l, Vector3(1.1, 1.2, z0 + .35), .12, .04, SCURO); C._cilindro(l, Vector3(1.1, 1.24, z0 + .35), .025, .4, SCURO); C._cilindro(l, Vector3(1.0, 1.6, z0 + .3), .15, .14, Color(.96, .83, .45, .9), 8)  # lampada
	C._cilindro(l, Vector3(-1.2, 1.2, z0 + .35), .13, .04, GRIGIO); C._cilindro(l, Vector3(-1.2, 1.24, z0 + .35), .025, .3, GRIGIO)  # ventilatore
	for i in 4: var v := Vector3(0, .2, 0).rotated(Vector3.BACK, TAU * i / 4); var w := Vector3(.07, 0, 0).rotated(Vector3.BACK, TAU * i / 4); var o := Vector3(-1.2, 1.6, z0 + .3); l.quad(o, o + v - w, o + v * 1.1, o + v + w, Vector3.FORWARD, Color("#5f9ac0")); l.quad(o, o + v - w, o + v * 1.1, o + v + w, Vector3.BACK, Color("#5f9ac0"))
	var s: Vector2 = G.CAB_SEDIA / 10.0
	sc.call(l, s.x - .36, s.x + .36, s.y - .4, s.y + .32, .62, .7, Color("#3a4a63")); sc.call(l, s.x - .36, s.x + .36, s.y - .46, s.y - .4, .7, 1.45, Color("#3a4a63"))
	for e in [[-.34, -.4], [.28, -.4], [-.34, .24], [.28, .24]]: sc.call(l, s.x + e[0], s.x + e[0] + .06, s.y + e[1], s.y + e[1] + .06, 0, .62, SCURO)
	a.metti(l, T); vt.metti(g, T)
	var tt = a.get_script().new(); sc.call(tt, -L - .25, L + .25, -W - .25, W + .25, Y3, Y3 + .14, Color("#4b5a6e")); sc.call(tt, -L, L, -W, W, Y3 + .14, Y3 + .2, Color("#5d6f86"))
	var era: float = a.cur; a.cur = k.id; a.metti(tt, T); a.cur = era

## muretto o sbarra bassa tra due punti (px) che segue il terreno a pezzi da 2 m: alto da y0 a y1
static func tratto(C: Node, a: Object, p: Vector2, q: Vector2, largo: float, y0: float, y1: float, col: Color) -> void:
	var n := maxi(1, ceili(p.distance_to(q) / 20)); var ang := (q - p).angle(); var w := Vector3(-sin(ang), 0, cos(ang)) * largo / 2
	for i in n:
		var v := p.lerp(q, float(i) / n); var z := p.lerp(q, float(i + 1) / n); var A: Vector3 = C._p3(v.x, v.y); var B: Vector3 = C._p3(z.x, z.y); var s0 := Vector3(0, y0, 0); var s1 := Vector3(0, y1, 0)
		a.quad(A - w + s1, B - w + s1, B + w + s1, A + w + s1, Vector3.UP, col)
		for sg: float in [-1.0, 1.0]: a.quad(A + w * sg + s0, B + w * sg + s0, B + w * sg + s1, A + w * sg + s1, w.normalized() * sg, col.darkened(.12))
static func paletto(C: Node, a: Object, x: float, y: float, h := .9, r := .09, col := Color("#3a3d42")) -> void:
	C._cilindro(a, C._p3(x, y) - Vector3(0, .2, 0), r, h + .2, col); C._cilindro(a, C._p3(x, y, h - .18), r + .01, .1, Color("#e8e4da"))

static func blocco(C: Node, bx: int, by: int, a: Object, vt: Object, fe: Object, ogg: Dictionary) -> void:
	var R := Rect2(bx * C.BLK, by * C.BLK, C.BLK, C.BLK); var d := func(x: float, y: float) -> bool: return R.has_point(Vector2(x, y))
	for s in G.STOPS: if d.call(s.x, s.y): cartello(C, a, s.x, s.y, s.a, "BUS", 2.6, 1.15, .7, Color("#1d4fa8"), .42)
	for s in G.STAZ: if d.call(s.x, s.y): cartello(C, a, s.x, s.y, s.a, "STAZIONE", 3.0, 2.5, .6, SCURO, .32)
	for k in G.CABINE: if d.call(k.x, k.y): cabina(C, a, vt, k)
	for b in G.SSEB_BUS: if d.call(b.x, b.y): pullman(C, a, b)
	if G.SSEB_PENS and d.call(G.SSEB_PENS.x, G.SSEB_PENS.y): pensilina(C, a, G.SSEB_PENS)
	_ospedale(C, a, d); _stazione(C, a, fe, d); _cantareddu(C, a, ogg, d)
	# sbarre fisse e file di paletti messi con l'editor
	for c in G.CORR_OBJ:
		if not c.get("cosa") in ["sbarra", "paletti"] or not c.get("fine") or not d.call(c.pos[0] * 10.0, c.pos[1] * 10.0): continue
		var p := Vector2(c.pos[0], c.pos[1]) * 10; var q := Vector2(c.fine[0], c.fine[1]) * 10
		if c.cosa == "sbarra": a.scatola(C._p3(p.x, p.y), .2, .2, 1.1, (q - p).angle(), Color("#f2c230")); tratto(C, a, p, q, .1, .9, 1.0, Color("#d23c2c"))
		else: for i in maxi(2, roundi(p.distance_to(q) / 15) + 1): var v := p.lerp(q, float(i) / maxi(1, roundi(p.distance_to(q) / 15))); paletto(C, a, v.x, v.y)

## ospedale: cancello e transenne del pronto soccorso col cartello, recinto e cartello del parcheggio, bollardi del pedonale, senso vietato
static func _ospedale(C: Node, a: Object, d: Callable) -> void:
	var c := Vector2(G.PS_CANC[0], G.PS_CANC[1]) * 10
	if d.call(c.x, c.y):
		for x in [-30, 20]: tratto(C, a, c + Vector2(x, 0), c + Vector2(x + 10, 0), .1, .15, 1.7, GRIGIO); paletto(C, a, c.x + x, c.y, 1.9, .1, GRIGIO); paletto(C, a, c.x + x + 10, c.y, 1.9, .1, GRIGIO)
		for q in [[-34, 10], [-34, 22], [30, 10], [30, 22]]:
			for h in [.35, .95]: tratto(C, a, c + Vector2(q[0], q[1]), c + Vector2(q[0] + 12, q[1]), .05, h, h + .07, Color("#b9bec4"))
			for x in [0, 12]: C._cilindro(a, C._p3(c.x + q[0] + x, c.y + q[1]), .05, 1.02, Color("#d8dadd"))
		cartello(C, a, c.x + 42, c.y - 11, 0, "PRONTO SOCCORSO", 3.0, 3.4, .6, Color("#c0392b"), .27)
	for s in G.PB_REC:  # paletti e catena
		var p := Vector2(s.x1, s.y1); var q := Vector2(s.x2, s.y2); var n := maxi(1, roundi(p.distance_to(q) / 25))
		for i in n + 1:
			var v := p.lerp(q, float(i) / n)
			if not d.call(v.x, v.y): continue
			C._cilindro(a, C._p3(v.x, v.y) - Vector3(0, .2, 0), .05, 1.0, SCURO)
			if i < n: tratto(C, a, v, p.lerp(q, float(i + 1) / n), .04, .6, .65, GRIGIO)
	var m := Vector2(G.PB_M[0] - 1.5, G.PB_M[1] - 1.8) * 10
	if d.call(m.x, m.y): cartello(C, a, m.x, m.y, 0, "P 2 €", 2.8, 1.5, .7, Color("#2c5aa0"), .36)
	for ab in G.SB_BOLL: for t in [.33, .67]:
		var v := Vector2(ab[0][0], ab[0][1]).lerp(Vector2(ab[1][0], ab[1][1]), t) * 10
		if d.call(v.x, v.y): paletto(C, a, v.x, v.y, .8, .09, Color("#8d949a"))
	for g in G.OW_GATES:
		var v := Vector2(g.x - g.ux * 30 + g.px * (g.hw + 10), g.y - g.uy * 30 + g.py * (g.hw + 10))
		if not d.call(v.x, v.y): continue
		var b: Vector3 = C._p3(v.x, v.y); var n := Vector3(g.ux, 0, g.uy); var u := n.cross(Vector3.UP); C._cilindro(a, b - Vector3(0, .2, 0), .05, 2.6, GRIGIO); b += Vector3(0, 2.3, 0)
		for sg: float in [-1.0, 1.0]:
			var f: Vector3 = b + n * .07 * sg
			for k in 12: a.tri(f, f + (u * cos(TAU * k / 12) + Vector3.UP * sin(TAU * k / 12)) * .45, f + (u * cos(TAU * (k + 1) / 12) + Vector3.UP * sin(TAU * (k + 1) / 12)) * .45, n * sg, Color("#c0392b") if sg < 0 else GRIGIO)
		var f := b - n * .08; a.quad(f - u * .32 - Vector3(0, .07, 0), f + u * .32 - Vector3(0, .07, 0), f + u * .32 + Vector3(0, .07, 0), f - u * .32 + Vector3(0, .07, 0), -n, Color.WHITE)

## stazione di Chilivani: insegna sulla porta e recinzione dei binari; aeroporto: hangarino in lamiera
static func _stazione(C: Node, a: Object, fe: Object, d: Callable) -> void:
	var D: Dictionary = G.STAZ_DOOR
	if d.call(D.x, D.y):
		var b: Vector3 = C._p3(D.x + G.STAZ_N.x * 2, D.y + G.STAZ_N.y * 2, 3.5); var n := Vector3(G.STAZ_N.x, 0, G.STAZ_N.y); var u := Vector3.UP.cross(n)
		a.scatola(b, 1.9, .06, .7, atan2(u.z, u.x), Color("#1e4f9c")); scritta(a, "STAZIONE", b + n * .08 + Vector3(0, .35, 0), u, .4)
	var dist := 0.0
	for f in G.STAZ_FENCE:
		var p := Vector2(f[0][0], f[0][1]) * 10; var q := Vector2(f[1][0], f[1][1]) * 10; var l := p.distance_to(q) / 10
		if d.call((p.x + q.x) / 2, (p.y + q.y) / 2): load("res://scripts/Terrazze3D.gd").ringhiera(fe, C._p3(p.x, p.y), C._p3(q.x, q.y), dist, dist + l, 0.0, 1.1)
		dist += l
	var H: Dictionary = G.HGRA
	if d.call(H.x, H.y):
		var b: Vector3 = C._p3(H.x, H.y); b.y = sotto(G, H.x, H.y, H.a, H.hl, H.hw)[0] - C.q0 - .1; var L: float = H.hl / 10.0; var W: float = H.hw / 10.0; var u := Vector3(cos(H.a), 0, sin(H.a)); var w := Vector3(-sin(H.a), 0, cos(H.a)); var su := Vector3(0, 5.0, 0); var col := Vector3(0, 7.5, 0)
		a.scatola(b, L, W, 5.0, H.a, Color("#9aa1a6"))
		for sg: float in [-1.0, 1.0]:
			a.quad(b - u * L + w * W * sg + su, b + u * L + w * W * sg + su, b + u * L + col, b - u * L + col, (w * sg * 2.5 + Vector3(0, W, 0)).normalized(), Color("#c4cacf"))
			a.tri(b + u * L * sg - w * W + su, b + u * L * sg + w * W + su, b + u * L * sg + col, u * sg, Color("#8a9196"))
			a.scatola(b + w * (W + .03) * sg, L * .5, .05, 4.2, H.a, Color("#6f767c"))

## una scala disegnata come poligono (m): fette larghe step di traverso a giu, ognuna alla quota più alta che ha sotto, col bordo scuro
static func _gradini(C: Node, a: Object, z: Array, giu: Vector2, step: float, d: Callable) -> void:
	var P := PackedVector2Array(z.map(func(q) -> Vector2: return Vector2(q[0], q[1]))); var m := Vector2.ZERO; var lo := INF; var hi := -INF; var tr := giu.orthogonal()
	for q in P: m += q / P.size(); lo = minf(lo, q.dot(giu)); hi = maxf(hi, q.dot(giu))
	if not d.call(m.x * 10, m.y * 10): return
	if Geometry2D.is_polygon_clockwise(P): P.reverse()
	var s := lo; var c := tr * m.dot(tr)
	while s < hi - .05:
		var e := minf(s + step, hi)
		for F in Geometry2D.intersect_polygons(P, PackedVector2Array([c + giu * s - tr * 60, c + giu * e - tr * 60, c + giu * e + tr * 60, c + giu * s + tr * 60])):
			var y := -INF; var o := Vector3(C.O.x, 0, C.O.y)
			for q in F: y = maxf(y, C._alt(q.x * 10, q.y * 10))
			y += .03; var I := Geometry2D.triangulate_polygon(F)
			for i in range(0, I.size(), 3): a.tri(Vector3(F[I[i]].x, y, F[I[i]].y) - o, Vector3(F[I[i + 1]].x, y, F[I[i + 1]].y) - o, Vector3(F[I[i + 2]].x, y, F[I[i + 2]].y) - o, Vector3.UP, Color("#cfc4ad"))
			for i in F.size():
				var p: Vector2 = F[i]; var q: Vector2 = F[(i + 1) % F.size()]; var n := (q - p).orthogonal().normalized(); if n.dot((p + q) / 2 - m) < 0 and absf(n.dot(giu)) < .9: n = -n
				if absf(n.dot(giu)) >= .9: n = giu * signf((p + q).dot(giu) / 2 - (s + e) / 2)
				a.quad(Vector3(p.x, y - .5, p.y) - o, Vector3(q.x, y - .5, q.y) - o, Vector3(q.x, y, q.y) - o, Vector3(p.x, y, p.y) - o, Vector3(n.x, 0, n.y), Color("#8d8372"))
				if n.dot(giu) > .9: var w := Vector3(giu.x, 0, giu.y) * -.07 + Vector3(0, .005, 0); a.quad(Vector3(p.x, y + .005, p.y) - o, Vector3(q.x, y + .005, q.y) - o, Vector3(q.x, y, q.y) - o + w, Vector3(p.x, y, p.y) - o + w, Vector3.UP, Color("#8d8372"))
		s = e

## piazza Cantareddu: soletta sull'imbocco della rampa, cartelli del parcheggio, chiosco, gazebo, fontanella, fioriera, tavolini, paletti
static func _cantareddu(C: Node, a: Object, ogg: Dictionary, d: Callable) -> void:

	if G.CT.is_empty(): return
	var R: float = G.CT_RL; var ang := atan2(G.CT_U[1], G.CT_U[0]); var m: Array = G.ctW(R - 1.9, 0); var v := Vector2(m[0], m[1]) * 10
	if d.call(v.x, v.y):
		var q: Array = sotto(G, v.x, v.y, ang, 31, 39); var b: Vector3 = C._p3(v.x, v.y); var lo: float = q[0] - C.q0 - .2; var hi: float = q[1] - C.q0 + 3.3; var w := Vector3(-sin(ang), 0, cos(ang)); var u := Vector3(cos(ang), 0, sin(ang))
		for sg: float in [-1.0, 1.0]: var p := b + w * 3.55 * sg; p.y = lo; a.scatola(p, 3.1, .15, hi - lo, ang, Color("#a59d8c"))
		var era: float = a.cur; a.cur = C.ID_SOLETTA; a.scatola(Vector3(b.x, hi, b.z), 3.1, 3.9, .3, ang, Color("#a8a59d")); a.cur = era
		var f := Vector3(b.x, hi, b.z) - u * 3.12; var r := Vector3.UP.cross(-u); a.scatola(f - Vector3(0, .25, 0), .04, 1.6, .7, ang, Color("#1e5bd0")); scritta(a, "PARCHEGGIO", f - u * .06 + Vector3(0, .1, 0), r, .33)
	for s in [[G.CT_WS, -.625, -.78, .55], [G.CT_PIZ, .333, -.943, .5], [G.CT_STE, G.CT_U[0], G.CT_U[1], .55], [G.CT_STS, -G.CT_V[0], -G.CT_V[1], .55]]: _gradini(C, a, s[0], Vector2(s[1], s[2]).normalized(), s[3], d)
	m = G.ctW(1, 4.8); v = Vector2(m[0], m[1]) * 10
	if d.call(v.x, v.y): cartello(C, a, v.x, v.y, ang + PI / 2, "P", 3.0, 1.0, 1.0, Color("#1e5bd0"), .65)
	var K: Dictionary = G.CT_KIOSK; v = Vector2(K.x, K.y) * 10
	if d.call(v.x, v.y):
		var q: Array = sotto(G, v.x, v.y, 0, K.w * 5, K.h * 5); var b: Vector3 = C._p3(v.x, v.y); b.y = q[0] - C.q0 - .1; var h: float = q[1] - q[0] + 3.1
		a.scatola(b, K.w / 2, K.h / 2, h, 0, Color("#8f969e")); a.scatola(b + Vector3(0, h, 0), K.w / 2 + .15, K.h / 2 + .15, .15, 0, Color("#6f757c")); a.scatola(b - Vector3(K.w / 2, 0, 0), .04, K.h / 2 - .4, h - .6, 0, Color("#a9cfe0"))
		for sg: float in [-1.0, 1.0]: var c := b + Vector3(0, h - .7, sg * (K.h / 2 + .03)); a.scatola(c - Vector3(0, .4, 0), .4, .03, .8, 0, Color("#1e5bd0")); scritta(a, "P", c + Vector3(0, 0, sg * .05), Vector3(sg, 0, 0), .5)
	var Z: Dictionary = G.CT_GAZ; v = Vector2(Z.x, Z.y) * 10
	if d.call(v.x, v.y):
		var q: Array = sotto(G, v.x, v.y, Z.a, Z.w * 5, Z.h * 5); var b: Vector3 = C._p3(v.x, v.y); var W: float = Z.w / 2; var H: float = Z.h / 2; var T := Transform3D(Basis(Vector3.UP, -Z.a), Vector3(b.x, q[1] - C.q0, b.z)); var l = a.get_script().new(); var g: float = q[1] - q[0] + .15
		for x in [-1, 1]: for z in [-1, 1]: l.scatola(Vector3((W - .1) * x, -g, (H - .1) * z), .09, .09, 2.9 + g, 0, Color("#6b4a33"))
		a.metti(l, T); l = a.get_script().new(); var A := W + .4; var B := H + .4; var e := B * .6; var y0 := Vector3(0, 2.9, 0); var y1 := Vector3(0, 4.1, 0)
		for sg: float in [-1.0, 1.0]:
			l.quad(Vector3(-A, 0, B * sg) + y0, Vector3(A, 0, B * sg) + y0, Vector3(A - e, 0, 0) + y1, Vector3(-A + e, 0, 0) + y1, Vector3(0, B, 1.2 * sg).normalized(), Color("#8a5f3e") if sg < 0 else Color("#6b4a33"))
			l.tri(Vector3(A * sg, 0, -B) + y0, Vector3(A * sg, 0, B) + y0, Vector3((A - e) * sg, 0, 0) + y1, Vector3(1.2 * sg, e, 0).normalized(), Color("#7a5438"))
		var era: float = a.cur; a.cur = C.ID_GAZEBO; a.metti(l, T); a.cur = era
		for x in [-.3, .3]: for z in [-.3, .3]: var p := v + Vector2(x * Z.w, z * Z.h).rotated(Z.a) * 10; ogg.tavolino.append([C._tr(p.x, p.y, Z.a, 1.0), Color.WHITE])
	for q in G.CT_TAV: if d.call(q[0] * 10.0, q[1] * 10.0): ogg.tavolino.append([C._tr(q[0] * 10.0, q[1] * 10.0, .3, 1.0), Color.WHITE])
	v = Vector2(G.CT_FONT.x, G.CT_FONT.y) * 10
	if d.call(v.x, v.y):
		var b: Vector3 = C._p3(v.x, v.y); var r: float = G.CT_FONT.r
		for k in 14: var t0 := TAU * k / 14 + .22; a.scatola(b + Vector3(cos(t0), -.1, sin(t0)) * Vector3(r + .15, 1, r + .15), .15, (r + .3) * .23, .55, t0, Color("#b9ad94"))
	v = Vector2(G.CT_FIOR.x, G.CT_FIOR.y) * 10
	if d.call(v.x, v.y):
		var b: Vector3 = C._p3(v.x, v.y); var r: float = G.CT_FIOR.r; C._cilindro(a, b - Vector3(0, .3, 0), r, .85, Color("#c9c0ad"), 14); C._cilindro(a, b + Vector3(0, .5, 0), r - .3, .08, Color("#6b5a3a"), 14)
		for i in 10: var t0 := i * 2.4; var rr := (r - .7) * sqrt(i / 10.0); C._palla(a, b + Vector3(cos(t0) * rr, .8, sin(t0) * rr), Vector3(.4, .35, .4), Color("#4f8f3c") if i % 4 else Color("#d9a441"), 6, 3)
	for q in [G.CT_PALETTI, G.CT_STRETTA]: for k in 6:
		v = Vector2(q[0][0], q[0][1]).lerp(Vector2(q[1][0], q[1][1]), k / 5.0) * 10
		if d.call(v.x, v.y): paletto(C, a, v.x, v.y)
