extends RefCounted
## 0.15.2: un isolato di OpenStreetMap è una sagoma sola, ma a Ozieri è una fila di case strette. Qui la sagoma si taglia in
## case (verosimili, sempre uguali), ognuna con la sua quota di strada, altezza, colore e tetto. Solo aspetto: collisioni, porte e 2D
## usano sempre la sagoma intera. Gira nei thread dei blocchi: niente tabelle condivise.
const MURI := ["#f1ece0", "#ece5d6", "#efe6cf", "#f0e3bf", "#ead9ae", "#e6dfd2", "#dcd3c4", "#f3efe6", "#e9dcc0", "#d8cdbb", "#e3b9a2", "#deb07c", "#dba08a", "#d9c08a"]
const PORTICI := ["#efe7d2", "#ece2c8", "#f0e6cc", "#e8dcc2"]
const TETTI := ["#b97c66", "#b27260", "#c48f7a", "#a66e5c", "#b67c6a", "#9a6a5a", "#bd8674", "#a47767", "#8f6f64", "#9b928a"]

static func tinta(lista: Array, h: float, v: float) -> Color:
	var c := Color(lista[int(h * lista.size()) % lista.size()]); var k := .95 + v * .1
	return Color(c.r * k, c.g * k, c.b * k, .5)

static func area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size(): a += p[i].cross(p[(i + 1) % p.size()])
	return a / 2

## rettangolo più stretto attorno al contorno: [asse lungo, da, a, larghezza]
static func riquadro(p: PackedVector2Array) -> Array:
	var best := []; var ba := INF
	for i in p.size():
		var e := p[(i + 1) % p.size()] - p[i]
		if e.length() < .8: continue
		var u := e.normalized(); var v := Vector2(-u.y, u.x); var a0 := INF; var a1 := -INF; var b0 := INF; var b1 := -INF
		for q in p: a0 = minf(a0, q.dot(u)); a1 = maxf(a1, q.dot(u)); b0 = minf(b0, q.dot(v)); b1 = maxf(b1, q.dot(v))
		var ar := (a1 - a0) * (b1 - b0)
		if ar < ba - .01: ba = ar; best = [u, a0, a1, b1 - b0] if a1 - a0 >= b1 - b0 else [v, b0, b1, a1 - a0]
	return best

## taglia il contorno (metri, antiorario nel senso di area > 0) in case larghe circa `lar`; porte = [[punto, mezza larghezza]]
static func taglia(p: PackedVector2Array, lar: float, porte: Array, seme: int, fuori: Array, liv := 0) -> void:
	var r := riquadro(p)
	if r.is_empty() or liv > 7: fuori.append([p, Vector2.RIGHT if r.is_empty() else r[0]]); return
	var u: Vector2 = r[0]; var lungo: float = r[2] - r[1]; var largo: float = r[3]
	var n := roundi(lungo / lar)
	var fondo := largo > lar * 2.4  # isolato profondo: prima si divide in due file, schiena contro schiena
	if fondo: u = Vector2(-u.y, u.x)
	elif n < 2: fuori.append([p, u if lungo > largo * 1.15 or liv == 0 else Vector2(-u.y, u.x)]); return
	var a0 := INF; var a1 := -INF
	for q in p: a0 = minf(a0, q.dot(u)); a1 = maxf(a1, q.dot(u))
	var v := Vector2(-u.y, u.x)
	var m := .5 if fondo else float(n / 2) / n
	var h := G.h2(seme + liv * 31, int(a0 * 7)) - .5
	for d in [h * .5, -h * .4, .3, -.3, .5, -.5, 0.0]:
		var t: float = a0 + (a1 - a0) * m + d * lar * .5
		var male := false
		for w in porte: male = male or absf((w[0] as Vector2).dot(u) - t) < w[1] + .5
		if male: continue
		var due := []; var ok := true
		for s in [[a0 - 9.0, t], [t, a1 + 9.0]]:
			var q := PackedVector2Array()
			for z in [[s[0], -999.0], [s[1], -999.0], [s[1], 999.0], [s[0], 999.0]]: q.append(u * z[0] + v * z[1])
			for c: PackedVector2Array in Geometry2D.intersect_polygons(p, q):
				var ar := area(c)
				if absf(ar) < .05: continue
				if absf(ar) < 14.0: ok = false
				if ar < 0: c.reverse()
				due.append(c)
		if not ok or due.size() < 2: continue
		for c in due: taglia(c, lar, porte, seme, fuori, liv + 1)
		return
	fuori.append([p, u if not fondo else Vector2(-u.y, u.x)])

## falde di una casa: colmo lungo `u`, spostato a caso; altezza sopra la gronda in un punto = alto(p)
class Tetto:
	var v: Vector2; var s0 := INF; var s1 := -INF; var c := 0.0; var h := 0.0
	func _init(p: PackedVector2Array, u: Vector2, caso: float, pend: float) -> void:
		v = Vector2(-u.y, u.x)
		for q in p: s0 = minf(s0, q.dot(v)); s1 = maxf(s1, q.dot(v))
		c = lerpf(s0, s1, .4 + caso * .2); h = pend * (s1 - s0) * .5
	func alto(q: Vector2) -> float:
		var s := q.dot(v)
		return h * (1.0 - (c - s) / maxf(c - s0, .1)) if s < c else h * (1.0 - (s - c) / maxf(s1 - c, .1))

static func falde(C, arr, p: PackedVector2Array, t: Tetto, top: float, col: Color, sporge: float) -> void:
	var largo := Geometry2D.offset_polygon(p, sporge, Geometry2D.JOIN_MITER)
	var q0: PackedVector2Array = largo[0] if largo.size() == 1 else p
	var u := Vector2(t.v.y, -t.v.x)
	for lato in 2:
		var w0 := t.c if lato else t.s0 - 9.0; var w1 := t.s1 + 9.0 if lato else t.c
		var meta := PackedVector2Array([t.v * w0 + u * -999.0, t.v * w1 + u * -999.0, t.v * w1 + u * 999.0, t.v * w0 + u * 999.0])
		var su := t.h / maxf(t.s1 - t.c if lato else t.c - t.s0, .1)
		var g := -t.v * su if lato else t.v * su  # dove si sale
		var n := Vector3(-g.x, 1, -g.y).normalized(); var k := sqrt(1.0 + su * su)
		for c: PackedVector2Array in Geometry2D.intersect_polygons(q0, meta):
			var tri := Geometry2D.triangulate_polygon(c)
			var P := []
			for z in c: P.append(Vector3(z.x, top + t.alto(z), z.y))
			for i in range(0, tri.size(), 3):
				var a := c[tri[i]]; var b := c[tri[i + 1]]; var d := c[tri[i + 2]]
				arr.tri(P[tri[i]], P[tri[i + 1]], P[tri[i + 2]], n, col, Vector2(a.dot(u), a.dot(t.v) * k * (-1.0 if lato else 1.0)), Vector2(b.dot(u), b.dot(t.v) * k * (-1.0 if lato else 1.0)), Vector2(d.dot(u), d.dot(t.v) * k * (-1.0 if lato else 1.0)))
