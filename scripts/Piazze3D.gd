extends RefCounted
## 0.14.3: piazza San Sebastiano in 3D (bordo del solaio, parcheggio sotto, cortile, rotonda). Gira nel thread del blocco come Arredi3D:
## te = cemento (M.muro, UV in metri), a = colori pieni, fe = ringhiere e reti. Il bordo segue il muro di "sseb-piano": se Gem cambia la quota lo segue.

const A3 := preload("res://scripts/Arredi3D.gd")
const CEM := Color(.5, 0, 0)          # aspetto 2 di c3d_muro: cemento
const MURALE := Color(1.0, 0, 0)      # aspetto 4: assets/murali/san-sebastiano.png (UV 0..1)
const CHIARO := Color(1, .84, 0)      # pietra chiara: le barriere
const BUIO := Color("#211f1d")
const TRAVE := .95
const SP := .35                       # quanto sporge la trave, e quanto rientra il muro
const FONDO := 4.0
const LUNGO_MURALE := 17.0
const GIALLO := Color("#f0b81c")


## punti del muro in metri veri, poi classe di ogni tratto: 0 basso, 1 cemento, 2 murale, 3 aperto
static func _classi(M: Dictionary) -> PackedInt32Array:
	var p: PackedFloat32Array = M.p; var n := p.size() / 5; var K := PackedInt32Array(); K.resize(n - 1); var da := -1.0; var apre := -1; var chiude := -1
	for i in n - 1:
		var h := (p[i * 5 + 3] - p[i * 5 + 2] + p[i * 5 + 8] - p[i * 5 + 7]) / 2; var x := (p[i * 5] + p[i * 5 + 5]) / 2
		K[i] = 3 if x > 30409.5 and h > 3.7 else (0 if h < 1.1 else 1)
		if K[i] == 3: chiude = i; if apre < 0: apre = i
	if apre < 0: return K
	for i in n - 1:  # il murale è il pezzo di muro prima delle campate, dal lato della strada (a est)
		if K[i] != 1 or p[i * 5] < 30405.0 or p[i * 5 + 1] < 25012.0: continue
		var d: float = M.u[apre] - M.u[i] if i < apre else M.u[i + 1] - M.u[chiude + 1]
		if d <= LUNGO_MURALE: K[i] = 2
	return K
static func bordo(G: Node, C: Node, k: int, te: Object, a: Object, fe: Object) -> void:
	for e: Vector2i in G.TMB.get(k, []):
		var M: Dictionary = G.TMU[e.x]
		if M.get("op", "") != "sseb-piano": continue
		if not M.has("kl"): M.kl = _classi(M)
		var K: PackedInt32Array = M.kl; var p: PackedFloat32Array = M.p; var n := p.size() / 5; var i := e.y; var q := i * 5
		var P0 := Vector2(p[q], p[q + 1]); var P1 := Vector2(p[q + 5], p[q + 6]); var L := P0.distance_to(P1)
		if L < .02: continue
		var nm := func(j: int) -> Vector2:  # normale verso il lato alto, media ai giunti
			var s := Vector2.ZERO
			for t in [j - 1, j]: if t >= 0 and t < n - 1: var d := Vector2(p[t * 5 + 5] - p[t * 5], p[t * 5 + 6] - p[t * 5 + 1]).normalized(); s += Vector2(-d.y, d.x)
			return s.normalized()
		var g0: Vector2 = nm.call(i); var g1: Vector2 = nm.call(i + 1); var q0: float = C.q0
		var pt := func(z: int, o: float, y: float) -> Vector3: var v := (P0 + g0 * o) if z == 0 else (P1 + g1 * o); return Vector3(v.x - C.O.x, y, v.y - C.O.y)
		var lo := [p[q + 2] - q0, p[q + 7] - q0]; var hi := [p[q + 3] - q0, p[q + 8] - q0]; var u0: float = M.u[i]; var u1 := u0 + L
		var d2 := (P1 - P0) / L; var N := Vector3(-d2.y, 0, d2.x)
		# fascia verticale a distanza o dal bordo, da y a Y (coppie), verso s (+1 = guarda dentro la piazza)
		var fas := func(ob: Object, o: float, y: Array, Y: Array, s: float, col: Color) -> void:
			ob.quad(pt.call(0, o, y[0]), pt.call(1, o, y[1]), pt.call(1, o, Y[1]), pt.call(0, o, Y[0]), N * s, col, Vector2(u0, y[0]), Vector2(u1, y[1]), Vector2(u1, Y[1]), Vector2(u0, Y[0]))
		var pia := func(ob: Object, o0: float, o1: float, y: Array, s: float, col: Color) -> void:
			ob.quad(pt.call(0, o0, y[0]), pt.call(1, o0, y[1]), pt.call(1, o1, y[1]), pt.call(0, o1, y[0]), Vector3.UP * s, col, Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, absf(o1 - o0)), Vector2(u0, absf(o1 - o0)))
		var piu := func(y: Array, d: float) -> Array: return [y[0] + d, y[1] + d]
		var sotto := [maxf(hi[0] - TRAVE, lo[0] - .3), maxf(hi[1] - TRAVE, lo[1] - .3)]; var kl := K[i]; var sp := minf(SP, (hi[0] - lo[0] + hi[1] - lo[1]) * .12)
		# trave, barriera bassa di cemento, ringhiera
		var su: Array = piu.call(hi, .1); fas.call(te, -sp, sotto, su, -1, CEM); pia.call(te, -sp, .15, su, 1, CHIARO); pia.call(te, -sp, .5, sotto, -1, CEM)
		var ba: Array = piu.call(hi, .62); fas.call(te, -sp + .06, su, ba, -1, CHIARO); fas.call(te, -sp + .28, piu.call(hi, -.05), ba, 1, CHIARO); pia.call(te, -sp + .06, -sp + .28, ba, 1, CHIARO)
		if hi[0] - lo[0] > .7: A3_ring(fe, pt.call(0, -sp + .17, ba[0]), pt.call(1, -sp + .17, ba[1]), u0, u1)
		for cp in [[i == 0, 0, -d2], [i == n - 2, 1, d2]]:  # testate
			if cp[0]: var z: int = cp[1]; var nn := Vector3(cp[2].x, 0, cp[2].y); te.quad(pt.call(z, -sp, lo[z] - .3), pt.call(z, .3, lo[z] - .3), pt.call(z, .3, su[z]), pt.call(z, -sp, su[z]), nn, CEM); te.quad(pt.call(z, -sp + .06, su[z]), pt.call(z, -sp + .28, su[z]), pt.call(z, -sp + .28, ba[z]), pt.call(z, -sp + .06, ba[z]), nn, CHIARO)
		if kl < 2: fas.call(te, 0.0 if kl == 0 else sp * .6, piu.call(lo, -.5), sotto, -1, CEM); continue
		if kl == 2:
			var uA := INF; var uB := -INF
			for j in n - 1: if K[j] == 2: uA = minf(uA, M.u[j]); uB = maxf(uB, M.u[j] + Vector2(p[j * 5], p[j * 5 + 1]).distance_to(Vector2(p[j * 5 + 5], p[j * 5 + 6])))
			var s0 := (uB - u0) / (uB - uA); var s1 := (uB - u1) / (uB - uA); var y: Array = piu.call(lo, .1)
			te.quad(pt.call(0, sp * .6, y[0]), pt.call(1, sp * .6, y[1]), pt.call(1, sp * .6, sotto[1]), pt.call(0, sp * .6, sotto[0]), -N, MURALE, Vector2(s0, 1), Vector2(s1, 1), Vector2(s1, 0), Vector2(s0, 0))
			fas.call(te, sp * .6 - .01, piu.call(lo, -.5), y, -1, CEM); continue
		# campata aperta: soffitto, fondo e pavimento bui; pilastri ogni 5 m, mai davanti all'entrata
		pia.call(a, .5, FONDO, sotto, -1, BUIO.lightened(.08)); fas.call(a, FONDO, lo, sotto, -1, BUIO); pia.call(a, 0, FONDO, piu.call(lo, .02), 1, Color("#3a3733"))
		for b in [[i - 1, 0, -d2], [i + 1, 1, d2]]:
			if b[0] >= 0 and b[0] < n - 1 and K[b[0]] == 3: continue
			var z: int = b[1]; var nn := Vector3(-b[2].x, 0, -b[2].y); te.quad(pt.call(z, 0, lo[z] - .3), pt.call(z, FONDO, lo[z] - .3), pt.call(z, FONDO, sotto[z]), pt.call(z, 0, sotto[z]), nn, CEM, Vector2(0, lo[z]), Vector2(FONDO, lo[z]), Vector2(FONDO, sotto[z]), Vector2(0, sotto[z]))
		for w in range(floori(u0 / 5.0), floori(u1 / 5.0) + 1):
			var up := w * 5.0 + 2.5
			if up < u0 or up >= u1: continue
			var v := P0.lerp(P1, (up - u0) / L) + g0 * .45; var r: Vector2 = G.sseb_porta(v.x * 10, v.y * 10)
			if absf(r.y) < G.SSEB_LARGA + .3 and absf(r.x) < 2: continue
			if w % 2 == 0: mezzo(a, Vector3(v.x - C.O.x, lo[0] + .02, v.y - C.O.y) + Vector3(g0.x, 0, g0.y) * 1.9 + Vector3(d2.x, 0, d2.y) * 2.4, d2.angle() + .05, w % 4 == 0)
			colonna(te, Vector3(v.x - C.O.x, lo[0] - .3, v.y - C.O.y), .36, sotto[0] - lo[0] + .3, d2.angle())
static func A3_ring(fe: Object, a: Vector3, b: Vector3, u0: float, u1: float) -> void:
	var su := Vector3(0, .5, 0); fe.quad(a, b, b + su, a + su, (b - a).cross(Vector3.UP).normalized(), Color(.35, 0, 0), Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1))
## furgone o scuolabus fermo sotto il solaio: poche scatole
static func mezzo(a: Object, c: Vector3, ang: float, giallo: bool) -> void:
	var u := Vector3(cos(ang), 0, sin(ang)); var col := Color("#c99a1e") if giallo else Color("#8f908c")
	a.scatola(c + Vector3(0, .35, 0), 2.0, .9, 1.0, ang, col); a.scatola(c + Vector3(0, 1.3, 0) - u * .35, 1.6, .84, .55, ang, Color("#15181c")); a.scatola(c + Vector3(0, 1.8, 0) - u * .35, 1.6, .84, .12, ang, col)
	for s: float in [-1.3, 1.3]: a.scatola(c + u * s, .33, .92, .6, ang, Color("#101012"))
## pilastro quadrato di cemento, con le UV in metri
static func colonna(te: Object, c: Vector3, r: float, h: float, ang: float) -> void:
	for i in 4:
		var n := Vector3(cos(ang + i * PI / 2), 0, sin(ang + i * PI / 2)); var u := Vector3(-n.z, 0, n.x) * r; var b := c + n * r
		te.quad(b - u, b + u, b + u + Vector3(0, h, 0), b - u + Vector3(0, h, 0), n, CEM, Vector2(0, c.y), Vector2(2 * r, c.y), Vector2(2 * r, c.y + h), Vector2(0, c.y + h))
## rete metallica tra due punti (px): da y0 a y1 sopra il terreno di p
static func rete(C: Node, a: Object, fe: Object, p: Vector2, q: Vector2, su: float) -> void:
	var A: Vector3 = C._p3(p.x, p.y); var B: Vector3 = C._p3(q.x, q.y); var L := A.distance_to(B); var h := Vector3(0, su, 0)
	fe.quad(A, B, B + h, A + h, (B - A).cross(Vector3.UP).normalized(), Color(0, 1, 0), Vector2(0, 0), Vector2(L, 0), Vector2(L, su), Vector2(0, su)); C._cilindro(a, A - Vector3(0, .2, 0), .035, su + .25, A3.GRIGIO, 5)
static func disco(a: Object, c: Vector3, n: Vector3, r: float, col: Color) -> void:
	var u := n.cross(Vector3.UP).normalized()
	for i in 12: a.tri(c, c + (u * cos(TAU * i / 12) + Vector3.UP * sin(TAU * i / 12)) * r, c + (u * cos(TAU * (i + 1) / 12) + Vector3.UP * sin(TAU * (i + 1) / 12)) * r, n, col)
## segnale tondo su palo: "divieto" (rosso con la barra) o "freccia" (blu, obbligo); ang = verso chi lo legge
static func segnale(C: Node, a: Object, x: float, y: float, ang: float, freccia: bool, alto := 2.2) -> void:
	var b: Vector3 = C._p3(x, y); var n := Vector3(cos(ang), 0, sin(ang)); var u := n.cross(Vector3.UP); var c := b + Vector3(0, alto, 0) + n * .05
	C._cilindro(a, b - Vector3(0, .2, 0), .035, alto + .5, A3.GRIGIO, 5); disco(a, c, n, .34, Color.WHITE); disco(a, c + n * .01, n, .31, Color("#1f5fc4") if freccia else Color("#d1242f")); disco(a, c - n * .1, -n, .34, A3.GRIGIO)
	var q := func(p0: Vector2, p1: Vector2, w: float) -> void:
		var d := (p1 - p0).normalized(); var m := Vector2(-d.y, d.x) * w; var P := func(v: Vector2) -> Vector3: return c + n * .02 - u * v.x + Vector3.UP * v.y
		a.quad(P.call(p0 - m), P.call(p1 - m), P.call(p1 + m), P.call(p0 + m), n, Color.WHITE)
	if freccia: q.call(Vector2(-.17, .17), Vector2(.15, -.15), .035); q.call(Vector2(.17, .08), Vector2(.17, -.19), .035); q.call(Vector2(-.1, -.17), Vector2(.19, -.17), .035)
	else: q.call(Vector2(-.2, 0), Vector2(.2, 0), .05)
static func lampione_alto(C: Node, a: Object, x: float, y: float, h: float, bracci: int) -> void:
	var b: Vector3 = C._p3(x, y); C._cilindro(a, b - Vector3(0, .2, 0), .1, h, A3.GRIGIO, 6)
	for i in bracci:
		var d := Vector3(cos(TAU * i / bracci), 0, sin(TAU * i / bracci)); var t := b + Vector3(0, h - .35 - (i % 2) * .7, 0); var w := d.cross(Vector3.UP) * .035
		a.quad(t - w, t + d * 1.1 - w, t + d * 1.1 + w, t + w, Vector3.UP, A3.GRIGIO); a.scatola(t + d * 1.25 - Vector3(0, .12, 0), .3, .16, .14, d.signed_angle_to(Vector3.RIGHT, Vector3.UP), A3.SCURO)
static func blocco(C: Node, k: int, te: Object, a: Object, pia: Object, fe: Object, ogg: Dictionary, d: Callable) -> void:
	bordo(G, C, k, te, pia, fe)
	if d.call(30415.0 * 10, 25005.0 * 10): _cortile(C, a, fe, ogg)
	if d.call(G.GRIX.x, G.GRIX.y): _grixoni(C, a)
	if d.call(G.ROTONDA.x * 10, G.ROTONDA.y * 10): _rotonda(C, a, ogg)
## Fontana Grixoni: corpo di marmo con quattro colonne, cornice, balaustra e coronamento con lo stemma; ai lati i parapetti delle due scale; sotto
## sei mascheroni sulla vasca; davanti paletti e piante. Circa 3 mila triangoli. L'acqua è di Citta3D._fontane
const MARMO := Color("#e9e4d8")
const MARMO2 := Color("#d3cbbb")
const BRONZO := Color("#4b5a4a")
const MASCHERE := [-3.2, -2.1, -.75, .75, 2.1, 3.2]
static func grix_base(C: Node) -> Vector3: var p: Vector2 = G.grix_mondo(3.9, 0); return C._p3(p.x, p.y)
static func _grixoni(C: Node, a: Object) -> void:
	var an: float = G.GRIX.a; var c := grix_base(C); var F := Vector3(cos(an), 0, sin(an)); var L := Vector3(-sin(an), 0, cos(an)); var t2: Vector2 = G.grix_mondo(-1.4, 0)
	var H := clampf(C._p3(t2.x, t2.y).y - c.y, 1.6, 4.5); var P := func(f: float, l: float, y: float) -> Vector3: return c + F * (f - 3.9) + L * l + Vector3(0, y, 0)
	var box := func(f: float, l: float, y: float, hf: float, hl: float, h: float, col: Color) -> void: a.scatola(P.call(f, l, y), hf, hl, h, an, col)
	var giu := -.6  # sotto terra, per la pendenza
	box.call(1.35, 0, giu, 1.35, 2.0, H + .35 - giu, MARMO); box.call(1.4, 0, giu, 1.45, 2.1, .95 - giu, MARMO2)
	box.call(1.4, 0, H + .1, 1.5, 2.2, .12, MARMO2); box.call(1.4, 0, H + .22, 1.6, 2.3, .16, MARMO)  # cornice
	for l in [-1.75, -.72, .72, 1.75]:  # colonne su plinto, col capitello
		box.call(2.8, l, .95, .17, .17, .16, MARMO2); C._cilindro(a, P.call(2.8, l, 1.1), .125, H - 1.2, MARMO, 8); box.call(2.8, l, H - .1, .17, .17, .2, MARMO2)
	for l in [-1.23, 1.23]: box.call(2.71, l, 1.25, .03, .3, H - 1.6, MARMO2)  # specchi
	box.call(2.71, 0, 1.25, .05, .42, H - 1.5, Color("#c2b9a8")); C._palla(a, P.call(2.82, 0, 1.25 + (H - 1.5) * .55), Vector3(.2, .34, .2), MARMO2, 7, 5)  # nicchia con la testa scolpita
	var bal := func(f0: float, l0: float, y0: float, f1: float, l1: float, y1: float, n: int) -> void:  # balaustra da un punto all'altro
		var A: Vector3 = P.call(f0, l0, y0); var B: Vector3 = P.call(f1, l1, y1); var d := B - A; var piano := Vector3(d.x, 0, d.z).normalized(); var w := Vector3(-piano.z, 0, piano.x) * .11
		for k in [[.0, .1, 1.0], [.68, .82, 1.15]]:
			var lo := Vector3(0, k[0], 0); var hi := Vector3(0, k[1], 0); var v: Vector3 = w * k[2]
			for s in [1, -1]: a.quad(A + v * s + lo, B + v * s + lo, B + v * s + hi, A + v * s + hi, w.normalized() * s, MARMO)
			a.quad(A - v + hi, B - v + hi, B + v + hi, A + v + hi, Vector3.UP, MARMO)
		for i in n: C._cilindro(a, A.lerp(B, (i + .5) / n) + Vector3(0, .1, 0), .055, .58, MARMO, 5)
	var hc := H + .38
	bal.call(2.85, -2.1, hc, 2.85, -.75, hc, 6); bal.call(2.85, .75, hc, 2.85, 2.1, hc, 6); bal.call(.1, -2.1, hc, 2.85, -2.1, hc, 9); bal.call(.1, 2.1, hc, 2.85, 2.1, hc, 9)
	for l in [-2.1, -.75, .75, 2.1]: box.call(2.85, l, hc, .15, .15, .9, MARMO2); C._palla(a, P.call(2.85, l, hc + 1.02), Vector3(.13, .17, .13), MARMO, 6, 4)
	# coronamento: arco a scalini, stemma, volute e punta
	box.call(2.6, 0, hc, .3, .62, .75, MARMO)
	for q in [[.52, .75, .22], [.42, .97, .2], [.28, 1.17, .18]]: box.call(2.6, 0, hc + q[1], .24, q[0], q[2], MARMO)
	for s in [-1, 1]: C._palla(a, P.call(2.65, .68 * s, hc + .85), Vector3(.2, .24, .2), MARMO2, 7, 4); C._palla(a, P.call(2.65, .45 * s, hc + 1.2), Vector3(.15, .18, .15), MARMO2, 6, 4)
	C._palla(a, P.call(2.9, 0, hc + .62), Vector3(.22, .36, .22), MARMO2, 8, 5); C._palla(a, P.call(2.6, 0, hc + 1.5), Vector3(.2, .28, .2), MARMO, 7, 4)
	# parapetti delle scale: pieni davanti, in piano vicino al corpo e poi giù verso fuori
	for s: int in [-1, 1]:
		var terra: Vector2 = G.grix_mondo(1.2, 4.3 * s); var h1 := clampf(C._p3(terra.x, terra.y).y - c.y, 0, H - .3) + .1; var nf := F; var X := [[2.0, H], [2.5, H], [3.8, h1]]
		for i in 2:
			var l0: float = X[i][0] * s; var l1: float = X[i + 1][0] * s; var y0: float = X[i][1]; var y1: float = X[i + 1][1]
			a.quad(P.call(2.72, l0, giu), P.call(2.72, l1, giu), P.call(2.72, l1, y1), P.call(2.72, l0, y0), nf, MARMO); a.quad(P.call(2.48, l0, giu), P.call(2.48, l1, giu), P.call(2.48, l1, y1), P.call(2.48, l0, y0), -nf, MARMO)
			a.quad(P.call(2.44, l0, y0), P.call(2.44, l1, y1), P.call(2.76, l1, y1), P.call(2.76, l0, y0), Vector3.UP, MARMO2)
			bal.call(2.6, l0, y0, 2.6, l1, y1, 2 if i == 0 else 8)
		box.call(2.6, 3.85 * s, giu, .17, .17, h1 + .95 - giu, MARMO2); C._palla(a, P.call(2.6, 3.85 * s, h1 + 1.08), Vector3(.16, .16, .16), MARMO, 6, 4)
		box.call(2.76, 3.0 * s, .2, .05, .8, .8, MARMO2)
		for q in [[4.35, 2.9], [4.35, 1.4]]: C._cilindro(a, P.call(q[0], q[1] * s, -.1), .19, .36, Color("#a8613f"), 7); C._palla(a, P.call(q[0], q[1] * s, .52), Vector3(.3, .32, .3), Color("#4f7a35"), 7, 4)
	# vasca lunga, acqua ferma e mascheroni
	box.call(3.88, 0, giu, .09, 3.6, .5 - giu, MARMO2); for s in [-1, 1]: box.call(3.35, 3.52 * s, giu, .6, .08, .5 - giu, MARMO2)
	a.quad(P.call(2.7, -3.5, .36), P.call(2.7, 3.5, .36), P.call(3.84, 3.5, .36), P.call(3.84, -3.5, .36), Vector3.UP, Color("#3d5a5c"))
	for l in MASCHERE: var f := 2.95 if absf(l) < 2 else 2.8; C._palla(a, P.call(f, l, 1.05), Vector3(.15, .19, .15), BRONZO, 6, 4); box.call(f + .14, l, 1.0, .07, .04, .06, BRONZO)
	for p in G.GRIX_PALI: var q: Vector2 = G.grix_mondo(p[0], p[1]); a.scatola(C._p3(q.x, q.y) - Vector3(0, .15, 0), .15, .15, .95, an, MARMO2); a.scatola(C._p3(q.x, q.y) + Vector3(0, .8, 0), .18, .18, .1, an, MARMO)
static func _cortile(C: Node, a: Object, fe: Object, ogg: Dictionary) -> void:
	for b in G.SSEB_SCUOLA: A3.pullman(C, a, b)
	# rete dentro il cortile, lungo il marciapiede
	var P := [[429.0, -6.8], [431.2, -3.5], [433.3, 1], [434.9, 7], [434.7, 12], [432.6, 17]]
	for i in P.size() - 1: for j in 2: var p := Vector2(P[i][0], P[i][1]).lerp(Vector2(P[i + 1][0], P[i + 1][1]), j / 2.0); var q := Vector2(P[i][0], P[i][1]).lerp(Vector2(P[i + 1][0], P[i + 1][1]), (j + 1) / 2.0); rete(C, a, fe, (p + Vector2(30000, 25000)) * 10, (q + Vector2(30000, 25000)) * 10, 2.7)
	# cancello aperto: due pali, due ante girate verso l'interno, un divieto per parte
	for s in [[420.6, -12.0, Vector2(-1.2, 3.2), 420.0, -12.6], [428.2, -8.6, Vector2(-.4, 3.4), 428.9, -9.0]]:
		var p := Vector2(30000 + s[0], 25000 + s[1]) * 10; C._cilindro(a, C._p3(p.x, p.y) - Vector3(0, .3, 0), .1, 2.3, A3.SCURO); rete(C, a, fe, p, p + s[2] * 10, 1.8)
		segnale(C, a, (30000 + s[3]) * 10, (25000 + s[4]) * 10, -PI / 3, false)
	# verde spontaneo dietro la ringhiera e nella striscia sotto il murale
	for q in [[429.8, -3.6], [432.4, 1.6], [430.6, 15.5], [428.4, 21.6], [426.6, 25.2], [424.4, 27.6], [421.6, 30.2], [418.4, 32.6], [414.6, 34.9]]: var x: float = (30000 + q[0]) * 10; var y: float = (25000 + q[1]) * 10; ogg.cespuglio.append([C._tr(x, y, q[0], 1.15 + fmod(q[0] * 3.7, .5)), Color.WHITE, Color(.55, .75, .35)])
static func _rotonda(C: Node, a: Object, ogg: Dictionary) -> void:
	var R: Vector2 = G.ROTONDA * 10; var c: Vector3 = C._p3(R.x, R.y); var bordo_ := func(r: float, r1: float, y: float, col: Color, seg := 20) -> void:
		for i in seg: var e := Vector3(cos(TAU * i / seg), 0, sin(TAU * i / seg)); var f := Vector3(cos(TAU * (i + 1) / seg), 0, sin(TAU * (i + 1) / seg)); var h := Vector3(0, y, 0); a.quad(c + e * r + h, c + f * r + h, c + f * r1 + h, c + e * r1 + h, Vector3.UP, col); a.quad(c + e * r - h * .6, c + f * r - h * .6, c + f * r + h, c + e * r + h, e, col.darkened(.1))
	bordo_.call(3.35, 2.45, .05, Color("#b9a98d")); bordo_.call(2.45, 2.05, .38, GIALLO); bordo_.call(2.06, 0.0, .42, Color("#4d6b2c"))
	var R0 := RandomNumberGenerator.new(); R0.seed = 18
	for i in 46:
		var v := Vector2.from_angle(R0.randf() * TAU) * sqrt(R0.randf()) * 1.85; var s := R0.randf_range(.16, .3)
		C._palla(a, c + Vector3(v.x, .5, v.y), Vector3(s, s, s), Color("#46702c") if i % 3 else Color(["#d8385e", "#e77aa0", "#c92f3f"][i / 3 % 3]), 5, 3)
	lampione_alto(C, a, R.x, R.y, 10.5, 5)
	for s in G.SPARTI:  # spartitraffico verdi col bordo giallo: [x, y, angolo della strada, lunghezza]
		var p := Vector2(s[0], s[1]) * 10; var b: Vector3 = C._p3(p.x, p.y) - Vector3(0, .15, 0); a.scatola(b, s[3] / 2, .55, .3, s[2], GIALLO); a.scatola(b, s[3] / 2 - .15, .4, .33, s[2], Color("#6f9a3c"))
		segnale(C, a, p.x + cos(s[2]) * s[3] * 3.5, p.y + sin(s[2]) * s[3] * 3.5, s[2], true, 1.1)
