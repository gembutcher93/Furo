extends SceneTree
## 0.14.4, senza finestra: percorsi a piedi e in auto nei quattro posti. Godot --headless --path . --script res://tools/prova_144.gd -- [satta|duomo|cant|cantaro …]
## A piedi: una ricerca passo per passo (40 cm) con le collisioni vere trova un percorso da un punto all'altro entro un corridoio, e lo scalino più
## alto lungo il percorso (quota più gradini). In auto: la sagoma dell'auto lungo la mezzeria, avanti e indietro
var g: Node
var male := 0
func p(x: float, y: float) -> Vector2: return (Vector2(30000, 25000) + Vector2(x, y)) * 10
func dillo(ok: bool, s: String) -> void:
	male += int(not ok); print("P144 ", "OK   " if ok else "MALE ", s)
func quota(v: Vector2) -> float: return g.quota(v.x, v.y) + g.scala_su(v.x, v.y)
func libero(v: Vector2) -> bool:
	for a in 4: if g.solid_at(v.x + cos(a * PI / 2) * 3.5, v.y + sin(a * PI / 2) * 3.5): return false
	return not g.solid_at(v.x, v.y)
func piedi(nome: String, A: Vector2, B: Vector2, largo := 120.0, lungo := 2.5) -> void:
	for giro in 2:
		var a := A if giro == 0 else B; var b := B if giro == 0 else A; var st := 4.0; var da := {Vector2i.ZERO: Vector2i.ZERO}; var costo := {Vector2i.ZERO: 0.0}; var coda := [Vector2i.ZERO]; var fine = null; var box := Rect2(a, Vector2.ZERO).expand(b).grow(largo); var i := 0
		while i < coda.size():
			var c: Vector2i = coda[i]; i += 1; var v := a + Vector2(c) * st
			if v.distance_to(b) < 6: fine = c; break
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + d
				if da.has(n): continue
				var w := a + Vector2(n) * st
				if not box.has_point(w) or not libero(w) or g.solid_at((v.x + w.x) / 2, (v.y + w.y) / 2): continue
				if absf(quota(w) - quota(v)) > 1.0: continue
				da[n] = c; costo[n] = costo[c] + .4; coda.append(n)
		var verso := "andata" if giro == 0 else "ritorno"
		if fine == null: dillo(false, "%s, %s: non si arriva (%d passi provati)" % [nome, verso, coda.size()]); continue
		var su := 0.0; var k: Vector2i = fine
		while k != Vector2i.ZERO: su = maxf(su, absf(quota(a + Vector2(k) * st) - quota(a + Vector2(da[k]) * st))); k = da[k]
		var m: float = costo[fine]; dillo(m < a.distance_to(b) / 10 * lungo + 6, "%s, %s: %.0f m (in linea %.0f), scalino più alto %.0f cm" % [nome, verso, m, a.distance_to(b) / 10, su * 100])
func auto(nome: String, P: Array, lati := [0.0]) -> void:
	for verso in 2:
		for l: float in lati:
			if P.size() < 2: dillo(false, "in auto %s: strada vuota" % nome); continue
			var Q := P.duplicate(); if verso: Q.reverse()
			var ferma := []; var salto := 0.0; var h0 := NAN
			for i in Q.size() - 1:
				var a: Vector2 = Q[i]; var b: Vector2 = Q[i + 1]; var d := (b - a).normalized(); var n := int(a.distance_to(b) / 5)
				for j in n:
					var v := a + d * j * 5 + d.orthogonal() * l * 10
					if g.car_hits(v.x, v.y, d.angle()): ferma.append("%.1f,%.1f" % [v.x / 10 - 30000, v.y / 10 - 25000])
					var h: float = g.quota(v.x, v.y); if not is_nan(h0): salto = maxf(salto, absf(h - h0))
					h0 = h
			dillo(ferma.size() < 2 and salto < .6, "in auto %s %s (%.1f m di lato): scalino %.0f cm%s" % [nome, "indietro" if verso else "avanti", l, salto * 100, "" if ferma.is_empty() else ", tocca a " + " ".join(ferma.slice(0, 5))])
func strada(rdi: int) -> Array:
	for f in g.ROADS: if f.rdi == rdi: return Array(g.to_v2(f.p))  # 0.16.1: pv delle strade è vuoto, e le prove in auto passavano senza girare
	return []
func _initialize() -> void: avvia.call_deferred()
func avvia() -> void:
	g = root.get_node("G"); g.carica(); g._modo(true); g.cambia_modo()
	var A := OS.get_cmdline_user_args(); var t := Time.get_ticks_msec()
	if A.is_empty() or "satta" in A:
		piedi("cortile della fontana, dal piazzale alla vasca", p(618, 437), g.grix_mondo(4.6, 0), 60)
		for s: float in [-1.0, 1.0]: piedi("scala della fontana " + ("sud" if s < 0 else "nord"), p(618, 437), g.grix_mondo(-1.6, 2.9 * s), 80)
		piedi("dalla terrazza della fontana alla salita", g.grix_mondo(-1.6, 0), p(645, 444), 80)
		piedi("dalla salita all'arco", p(618, 437), p(657.5, 450), 160); piedi("passaggio sotto il palazzo", p(657.5, 450), p(667, 461), 20)
		piedi("via Asilo fino a via Gavino Cocco", p(667, 461), p(698, 445), 160, 4); piedi("via Madau", p(645, 443), p(657, 402.5), 100, 3)
		piedi("scala 7322", p(634, 446), p(627, 459), 40); piedi("scala 7345", p(650, 455.5), p(640.5, 471), 40)
		auto("salita di piazza Satta", strada(7309)); auto("slargo di piazza Satta", [p(640.5, 439.5), p(644.5, 443.5), p(653, 447.5)])
	if "duomo" in A or A.is_empty(): _duomo()
	if "cant" in A or A.is_empty(): _cant()
	if "cantaro" in A or A.is_empty(): _cantaro()
	print("P144 %s in %.0f s" % ["tutto a posto" if male == 0 else "%d problemi" % male, (Time.get_ticks_msec() - t) / 1000.0]); quit(mini(male, 1))
func _duomo() -> void:
	piedi("dal piazzale al portone del Duomo", p(482, 262), g.duo(9, .9), 120); piedi("fianco nord del Duomo (scala 7643)", p(498.5, 244.3), p(513, 240.8), 40)
	auto("via Grixoni davanti al Duomo", strada(1207).slice(0, 8), [-.8, 0.0, .8])
func _cant() -> void:
	piedi("Cantareddu, da sud al viale", p(436, 414.5), p(417, 372), 160); piedi("Cantareddu, dalla strada a est a quella a ovest", p(459, 398), p(412, 404), 160); piedi("dalla piazza alla terrazza dei tavolini", p(430, 398), g.cant_k(12, -.5), 120)
	piedi("dalla terrazza alla strada", g.cant_k(10, -.5), p(398, 394), 60); piedi("dalla piazza alla piazzetta del Bar Italia", p(420, 392), p(394, 381.5), 160, 3); piedi("dal Bar Italia all'uovo", p(399.6, 384.6), p(402, 376), 120, 4); piedi("dalla piazza all'uovo per la scalinata larga", p(418, 388), p(404, 380), 120, 3)
	piedi("fino al chiosco del parcheggio", p(404, 380), Vector2(g.CT_KOUT.x, g.CT_KOUT.y), 160, 4); piedi("via Cantareddu lungo il palazzo rosa", p(419, 388), p(422, 366), 120, 3)
	auto("giro di Cantareddu", strada(1778), [-.8, 0.0, .8]); auto("rampa del parcheggio", [p(389.5, 340), Vector2(g.ctW(g.CT_RL - 2, 0)[0], g.ctW(g.CT_RL - 2, 0)[1]) * 10])
	var B := PackedVector2Array(); var peg := [0.0, Vector2.ZERO]; var tot := 0.0; var n := 0
	for q in g.CANT_BORDO + [[443.5, 394.5], [433, 381], [420, 389]]: B.append(p(q[0], q[1]))
	for i in range(414, 457):
		for j in range(380, 413):
			var v := p(i, j)
			if not Geometry2D.is_point_in_polygon(v, B): continue
			var dx: float = g.quota(v.x + 20, v.y) - g.quota(v.x - 20, v.y); var dy: float = g.quota(v.x, v.y + 20) - g.quota(v.x, v.y - 20); var h := sqrt(dx * dx + dy * dy) / 4; tot += h; n += 1
			if h > peg[0]: peg = [h, v / 10 - Vector2(30000, 25000)]
	var muri := 0
	for M in g.TMU: for i in M.p.size() / 5: muri += int(Geometry2D.is_point_in_polygon(Vector2(M.p[i * 5], M.p[i * 5 + 1]) * (10 if M.p[i * 5] < 100000 else 1), B) and absf(M.p[i * 5 + 3] - M.p[i * 5 + 2]) > .15)
	dillo(muri == 0 and peg[0] < .16, "piazza: pendenza media %.1f%%, massima %.1f%% a %s, %d punti di muro dentro" % [tot / n * 100, peg[0] * 100, peg[1], muri])
## al posto di Citta3D e della mesh: la quota è quella vera, i pezzi si tengono qui
class Finta extends Node:
	var g: Node; var O := Vector2(30000, 25000); var Q := []
	func _p3(x: float, y: float, su := 0.0) -> Vector3: return Vector3(x / 10 - O.x, g.quota(x, y) + su, y / 10 - O.y)
	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, _c: Color) -> void: Q.append([a, b, c, d, n])
## quanto il bordo finisce sotto terra (in cima) e quanto resta sollevato (sotto), su tutti i punti
func bordi(nome: String, L: Array) -> void:
	var c := Finta.new(); c.g = g; var P3: GDScript = load("res://scripts/Posti3D.gd"); var sotto := 0.0; var aria := 0.0; var n := 0; var dove := Vector2.ZERO
	for w in L:
		c.Q.clear(); P3.muretto(c, c, Vector2(w[0], w[1]), Vector2(w[2], w[3]), w[4] / 2, w[5], Color.WHITE)
		for q in c.Q:
			for i in 5:
				var a: Vector3 = q[3].lerp(q[2], i / 4.0) if q[4].y < .2 else q[0].lerp(q[1], i / 4.0); var b: Vector3 = q[0].lerp(q[1], i / 4.0) if q[4].y < .2 else q[3].lerp(q[2], i / 4.0)
				for v: Vector3 in ([a] if q[4].y < .2 else [a, b, (a + b) / 2]):
					var h: float = g.quota((v.x + 30000) * 10, (v.z + 25000) * 10) - v.y; n += 1
					if h > sotto: sotto = h; dove = Vector2(v.x, v.z)
				if q[4].y < .2: aria = maxf(aria, b.y - g.quota((b.x + 30000) * 10, (b.z + 25000) * 10))
	dillo(sotto < .1 and aria < .1, "%s: %d lati, %d punti, sotto terra al massimo %.0f cm%s, sollevati al massimo %.0f cm" % [nome, L.size(), n, sotto * 100, " a %s" % dove if sotto > .02 else "", aria * 100])
func _cantaro() -> void:
	var M := 10.0; var A := []
	for a in g.CNT_AIU: for i in a.size(): A.append([a[i][0] * M, a[i][1] * M, a[(i + 1) % a.size()][0] * M, a[(i + 1) % a.size()][1] * M, .9, .6])
	bordi("aiuole del Cantaro", A); bordi("prati del Cantaro", g.CNT_HEDGE.map(func(w) -> Array: return w + [.8, .9])); bordi("siepe del bordo", g.CNT_WALLS.map(func(w) -> Array: return w + [1.1, 1.2])); bordi("muretti del resto della città", g.MURETTI3D)
	var V: Array = g.P("cantaro.vialetti")
	for k in V.size():
		var L: Array = V[k][0]; var a := Vector2(L[0][0], L[0][1]) * M; var b := Vector2(L[-1][0], L[-1][1]) * M; var salto := 0.0; var ripida := 0.0
		for i in L.size() - 1:
			var p0 := Vector2(L[i][0], L[i][1]) * M; var p1 := Vector2(L[i + 1][0], L[i + 1][1]) * M; var n := int(p0.distance_to(p1) / 2.5)
			for j in n: var v := p0.lerp(p1, float(j) / n); var w := p0.lerp(p1, float(j + 1) / n); salto = maxf(salto, absf(quota(w) - quota(v))); ripida = maxf(ripida, absf(quota(w + (w - v) * 2) - quota(v - (w - v) * 2)) / 1.25)
		dillo(salto < .12, "vialetto %d: scalino più alto %.0f cm, pendenza massima %.0f%%" % [k + 1, salto * 100, ripida * 100]); piedi("vialetto %d" % (k + 1), a + (b - a).normalized() * 40, b, 60)  # i primi metri di due vialetti stanno fuori dalla siepe del bordo
	for z in [["anfiteatro", 169, 295, 178, 309], ["palco", 186, 294, 193, 309], ["parco giochi", 150, 293, 158, 312]]:
		var lo := INF; var hi := -INF
		for x in range(z[1], z[3] + 1): for y in range(z[2], z[4] + 1): var h: float = g.quota((30000 + x) * M, (25000 + y) * M); lo = minf(lo, h); hi = maxf(hi, h)
		dillo(hi - lo < .1, "%s in piano: dislivello %.0f cm" % [z[0], (hi - lo) * 100])
