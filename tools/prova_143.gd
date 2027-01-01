extends SceneTree
## 0.14.3, senza finestra: piazza San Sebastiano si percorre (auto e a piedi) e il traffico della rotonda non si ferma. Mezzo minuto per parte:
## Godot --headless --path . --script res://tools/prova_143.gd -- percorsi|traffico|fontana
var g: Node
var male := 0
func dillo(n: String, ok: bool, t := "") -> void: print("P143 %s: %s %s" % [n, "OK" if ok else "ERRORE", t]); male += int(not ok)
func m(x: float, y: float) -> Vector2: return Vector2(30000 + x, 25000 + y) * 10
## guida verso ogni punto in fila; torna "" o dove si è fermata
func guida(c, L: Array, fine: Callable) -> String:
	g.player.in_car = c; c.lv = -1; c.br = null; c.x = m(L[0][0], L[0][1]).x; c.y = m(L[0][0], L[0][1]).y; c.a = (m(L[1][0], L[1][1]) - m(L[0][0], L[0][1])).angle(); c.vx = 0; c.vy = 0; var k := 1; var fermo := 0
	g.cars.assign([c])
	for i in 2400:
		var q := m(L[k][0], L[k][1]); var v := q - Vector2(c.x, c.y)
		if v.length() < 28:
			k += 1
			if k >= L.size(): return "" if not fine.is_valid() else "arrivata ma " + str(g.INT)
			continue
		var d := wrapf(v.angle() - c.a, -PI, PI); var da := Vector2(c.x, c.y); var vel := Vector2(c.vx, c.vy).length()
		g.step_car(c, {throttle = (.6 if vel < 75 else -.2), steer = clampf(d * 2.2, -1, 1), hand = false}, 1 / 60.0); g.player.x = c.x; g.player.y = c.y
		g.cant_update()
		if fine.is_valid() and fine.call(): return ""
		fermo = fermo + 1 if da.distance_to(Vector2(c.x, c.y)) < .15 else 0
		if fermo > 150: return "ferma a %.1f,%.1f verso il punto %d" % [c.x / 10 - 30000, c.y / 10 - 25000, k]
	return "tempo finito a %.1f,%.1f verso %d" % [c.x / 10 - 30000, c.y / 10 - 25000, k]
func piedi(L: Array, fine := Callable()) -> String:
	var p = g.player; p.in_car = null; g.cars.clear(); p.x = m(L[0][0], L[0][1]).x; p.y = m(L[0][0], L[0][1]).y; var k := 1; var fermo := 0
	for i in 3000:
		var v: Vector2 = m(L[k][0], L[k][1]) - Vector2(p.x, p.y)
		if v.length() < 8:
			k += 1
			if k >= L.size(): return "" if not fine.is_valid() else "arrivato ma non è entrato"
			continue
		v = v.normalized(); g.joy_x = v.x; g.joy_y = v.y; g.joy_mag = 1.0; var da := Vector2(p.x, p.y); g.step_foot(1 / 60.0); g.cant_update(); g.joy_mag = 0.0
		if fine.is_valid() and fine.call(): return ""
		fermo = fermo + 1 if da.distance_to(Vector2(p.x, p.y)) < .1 else 0
		if fermo > 60: return "fermo a %.1f,%.1f verso il punto %d" % [p.x / 10 - 30000, p.y / 10 - 25000, k]
	return "tempo finito"
func _init() -> void:
	seed(4); g = load("res://scripts/g/gz_fine.gd").new(); g.carica(); g._modo(true); g.cambia_modo()
	var A := OS.get_cmdline_user_args(); var c = g.make_car(0, 0, 0, "", "#aa3030"); var dentro := func() -> bool: return g.INT != null and g.INT.name == g.SSEB_G.name
	if A.is_empty() or "percorsi" in A:
		var D := {}; for M in g.TMU: D[str(M.p)] = 1
		dillo("nessun muro doppio", D.size() == g.TMU.size(), "%d muri" % g.TMU.size())
		var r := guida(c, [[384, 53.5], [390, 51.5], [392, 46], [397.7, 40.3], [409, 31.8], [418.5, 24.6], [418.8, 20], [413.3, 21], [392.5, 36.7], [383, 43], [375.5, 49]], Callable()); dillo("auto: rotonda, piazza, market", r == "", r)
		r = guida(c, [[413.3, 21], [410, 31], [397.7, 40.3], [392, 46], [390, 51.5], [386, 52]], Callable()); dillo("auto: dalla piazza alla rotonda", r == "", r)
		r = guida(c, [[432.5, -10], [428.5, -19], [425.5, -13], [424.3, -6], [421.8, 3], [417.1, 10.2], [415.5, 12]], dentro); dillo("auto: dalla strada al cortile e sotto", r == "", r)
		if g.INT:
			g.player.in_car = c; c.y = g.INT.h + 6; g.player.y = c.y; g.exit_interior(); dillo("auto: esce nel cortile", g.INT == null and not g.car_hits(c.x, c.y, c.a), "%.1f,%.1f" % [c.x / 10, c.y / 10])
			r = guida(c, [[c.x / 10 - 30000, c.y / 10 - 25000], [421.8, 3], [424.3, -6], [425.5, -13], [428, -20], [430, -14]], Callable()); dillo("auto: dal cortile alla strada", r == "", r)
		g.INT = null; r = piedi([[394.2, 16], [388, 21.5], [384.5, 27], [386, 36], [390, 50]]); dillo("a piedi: pensilina, rotonda", r == "", r)
		r = piedi([[427, -19], [424.5, -8], [412, 0], [416.5, 7.5], [417.5, 9.3], [415.5, 12]], dentro); dillo("a piedi: strada, cortile, sotto", r == "", r)
		g.INT = null
		for q in [[427, 24], [417, 34], [405, 39.8], [431.5, 14]]: var a := Vector2(q[0], q[1]); r = piedi([[408, 27], [a.x, a.y], [a.x + 6, a.y + 6]]); dillo("bordo chiuso a %s" % a, r != "", "")
		r = piedi([[366, 42], [374, 41], [384, 38], [390, 30]]); dillo("a piedi: dal market", r == "", r)
	if A.is_empty() or "fontana" in A:
		var N := [[632.2, 432.6], [632.2, 434.4], [634.7, 435.1], [634.8, 437.5], [636, 438]]; var U := [[628, 443.2], [631.1, 443.2], [632.1, 442.2], [633.5, 441.9], [636, 441.9]]; var G_ := U.duplicate(); G_.reverse()
		for q in [["nord", N], ["sud", U], ["sud, in giù", G_]]: var r := piedi(q[1]); dillo("fontana: scala " + q[0], r == "", r)
		for q in [[626, 436.3, 631, 437], [626, 439, 632, 439], [640, 439, 630, 439]]: var r := piedi([[q[0], q[1]], [q[2], q[3]]]); dillo("fontana: la vasca ferma da %s" % q[0], r != "", r)
		print("P143 quote ", [[632,433],[631.9,435],[634.5,435.8],[631.3,444.4],[631.4,442.4],[634.3,442.7]].map(func(q): return snappedf(g.quota(m(q[0], q[1]).x, m(q[0], q[1]).y), .01)))
		print("P143 oggetto nell'editor: ", g.ogg_mappa_a(Vector2(30631, 25439)))
	if A.is_empty() or "traffico" in A:
		g.player.in_car = null; g.player.x = 303900; g.player.y = 250300; g.cars.clear(); g.peds.clear(); var fermi := {}; var peggio := 0.0; var dove := ""; var sul_posto := 0
		for i in 3 * 60 * 30:
			g.time += 1 / 30.0; g._passo += 1
			if g.cars.size() < 14 and i % 20 == 0: g.spawn_car("traffic", 120, 700)
			for a in g.cars.duplicate():
				var da := Vector2(a.x, a.y); g.step_car(a, g.ai_traffic(a), 1 / 30.0); var v := Vector2(a.x, a.y)
				if v.distance_to(Vector2(303900, 250400)) > 1500: g.cars.erase(a); fermi.erase(a); continue
				if v.distance_to(Vector2(303880, 250580)) < 400: sul_posto += 1
				fermi[a] = fermi.get(a, 0.0) + 1 / 30.0 if da.distance_to(v) < .2 else 0.0
				if fermi[a] > peggio: peggio = fermi[a]; dove = "%.1f,%.1f arco %d" % [v.x / 10, v.y / 10, a.e]
			g.collisions()
		for a in g.cars:
			if fermi.get(a, 0) < 20: continue
			var t: Array = g.traffic_target(a); var o: Array = g.cars.filter(func(b) -> bool: return b != a and Vector2(b.x - a.x, b.y - a.y).length() < 60).map(func(b) -> Array: return [roundi(b.x / 10), roundi(b.y / 10), b.e])
			print("P143 ferma %.0f s a %.1f,%.1f ang %.2f verso %.1f,%.1f arco %d; tocca %s; muro qui %s; vicine %s" % [fermi[a], a.x / 10, a.y / 10, a.a, t[0] / 10, t[1] / 10, a.e, g.car_hits(a.x, a.y, a.a), range(0, 360, 30).filter(func(d) -> bool: return g.car_blocked(a.x + 24 * cos(deg_to_rad(d)), a.y + 24 * sin(deg_to_rad(d)))), o])
		dillo("traffico, 3 minuti", peggio < 30 and sul_posto > 2000, "ferma al massimo %.1f s (%s), %d passaggi alla rotonda" % [peggio, dove, sul_posto])
	quit(mini(male, 1))
