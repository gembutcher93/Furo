extends "res://tools/prova_144.gd"
## 0.15.2, senza finestra: Godot --headless --path . --script res://tools/prova_152.gd -- [terrazza|piazza|partenza]
var T
## muove o verso i punti [s, v] coi passi veri (collisioni, sopra e sotto); torna true se ci arriva
func cammina(o, P: Array, mondo := false) -> bool:
	for q in P:
		var b: Vector2 = q if mondo else T.xy(q[0], q[1]); var fermo := 0
		while Vector2(o.x, o.y).distance_to(b) > 3:
			var d := (b - Vector2(o.x, o.y)).limit_length(2.5); var x0: float = o.x; var y0: float = o.y; g.cur_o = o
			if g.free_circle(o.x + d.x, o.y, 7): o.x += d.x
			if g.free_circle(o.x, o.y + d.y, 7): o.y += d.y
			g.cur_o = null; g.upd_lv(o); fermo = fermo + 1 if Vector2(o.x - x0, o.y - y0).length() < .3 else 0
			if fermo > 12: print("P152      fermo a s %.1f v %.1f (lv %d) verso %s" % [T.sv(o.x, o.y).x, T.sv(o.x, o.y).y, o.lv, q]); return false
	return true
func metti(o, s: float, v: float, lv: int) -> void: var q: Vector2 = T.xy(s, v); o.x = q.x; o.y = q.y; o.br = T if lv >= 0 else null; o.lv = lv; g.upd_lv(o)
func avvia() -> void:
	g = root.get_node("G"); g.carica(); g._modo(true); g.cambia_modo()
	var A := OS.get_cmdline_user_args(); var t := Time.get_ticks_msec(); T = g.TERRAZZE[0]
	if A.is_empty() or "terrazza" in A: _terrazza()
	if A.is_empty() or "piazza" in A: _piazza()
	if "traffico" in A: _traffico(A[1])
	if has_method("_partenza") and (A.is_empty() or "partenza" in A): call("_partenza")
	print("P152 %s in %.0f s" % ["TUTTO A POSTO" if male == 0 else "%d PROBLEMI" % male, (Time.get_ticks_msec() - t) / 1000.0]); quit(mini(male, 1))
func _terrazza() -> void:
	var o = g.player; var S: Dictionary = T.scala
	var luce := INF
	for k in int(T.L * 2): for v: float in [.3, 2.0, 3.6]: var q: Vector2 = T.xy(k / 2.0, v); luce = minf(luce, T.piano(k / 2.0) - .34 - g.quota(q.x, q.y))
	dillo(luce > 2.9 and T.larga >= 4, "terrazza larga %.1f m, lunga %.0f, sotto restano almeno %.2f m" % [T.larga, T.L, luce])
	metti(o, 1, 2, -1); dillo(o.lv == 0 and cammina(o, [[85, 2]]) and o.lv == 0, "sotto tutto il portico si cammina")
	metti(o, S.s0 - 3, 5.1, -1); var q0: float = g.piedi(o); var ok: bool = cammina(o, [[S.s0 + 1, 5.1], [S.s1 + 1, 5.1], [S.s1 + 1, 2.0]])
	dillo(ok and o.lv == 1 and absf(g.piedi(o) - S.qb) < .05, "su per la scala: da %.1f a %.1f m" % [q0, g.piedi(o)])
	dillo(cammina(o, [[35, 1.2], [85, 1.2]]) and o.lv == 1, "terrazza verso sud, fino in fondo"); dillo(cammina(o, [[g.TEATRO_S, 1.2], [1, 1.2]]) and o.lv == 1, "terrazza verso nord, fino in fondo")
	var su := 0.0
	for k in 850: su = maxf(su, absf(T.piano((k + 1) * .1) - T.piano(k * .1)))
	dillo(su < .2, "scalino più alto sulla terrazza %.0f cm" % (su * 100))
	var c = load("res://scripts/Citta3D.gd"); var p = null
	for z in g.POIS: if z.n == "Il Teatro": p = z
	p.door3d = p.su3d; p.int = g.STUDIO_INT; g.citta3d = 1; metti(o, g.TEATRO_S, .9, 1); var d = g.near_door(); dillo(d and d.p == p, "porta del Teatro dalla terrazza")
	if d: g.enter_door(d); var dentro: bool = g.INT != null; g.exit_interior(); dillo(dentro and g.INT == null and o.lv == 1 and absf(g.piedi(o) - T.piano(g.TEATRO_S)) < .1, "dentro e fuori dal Teatro: si resta sulla terrazza")
	metti(o, g.TEATRO_S, .9, 0); d = g.near_door(); dillo(not (d and d.p == p), "da sotto il Teatro non si apre")
	dillo(cammina(o, [[g.TEATRO_S, 2]]) , "da sotto si riparte"); metti(o, 20, 1.5, 1); dillo(cammina(o, [[S.s1 + 1, 1.8], [S.s1 + 1, 5.1], [S.s0 - 2, 5.1]]) and o.lv != 1, "giù per la scala")
	# salto giù
	metti(o, 65, 3.0, 1); var n := Vector2(T.P.ox, T.P.oy); var J: Dictionary = g.salto_trova(o, n.x, n.y, 1.0)
	dillo(J.k == 1 and J.q0 - J.q1 > 3.5 and J.q0 - J.q1 < 5.5, "si scavalca la ringhiera: caduta di %.1f m, danno %s" % [J.q0 - J.q1, g.danno_caduta(J.q0 - J.q1)[0]])
	if J.k: g.salto_via(o, J); for i in 200: if o.salto: g.salto_avanza(o, .016); g.upd_lv(o)
	dillo(o.salto == null and o.lv != 1 and o.z == 0.0 and g.free_circle(o.x, o.y, 7), "dopo il salto si è a terra, liberi"); o.hp = 100.0; o.pausa = 0.0
	# colpi
	metti(o, 60, 2, 1); var e = g.make_ped(0, 0); metti(e, 66, 2, 0); var verso := Vector2(e.x - o.x, e.y - o.y)
	dillo(g.lv_clash(o, e), "chi è sopra e chi è sotto non si toccano"); var v: Dictionary = g.vola(o, o.x, o.y, g.piedi(o) + 1.3, verso.angle(), (g.piedi(e) - g.piedi(o)) / 6.0, 80.0); dillo(v.cosa == "muro" and v.d < 50, "da sopra verso sotto: la soletta ferma il colpo a %.1f m" % (v.d / 10))
	v = g.vola(e, e.x, e.y, g.piedi(e) + 1.3, verso.angle() + PI, (g.piedi(o) - g.piedi(e)) / 6.0, 80.0); dillo(v.cosa == "muro", "da sotto verso sopra: fermato a %.1f m" % (v.d / 10))
	metti(e, 66, 2, 1); v = g.vola(o, o.x, o.y, g.piedi(o) + 1.3, verso.angle(), 0.0, 60.0); dillo(v.cosa == "", "tutti e due sopra: il colpo passa (%s)" % v.cosa)
	metti(o, 60, 3.2, 1); v = g.vola(o, o.x, o.y, g.piedi(o) + 1.3, n.angle(), -.2, 120.0); dillo(v.d > 60, "dalla terrazza verso la piazza: %.0f m, %s" % [v.d / 10, v.cosa])
	# chi insegue
	g.c3d = Attiva.new()
	for prova in [["da terra alla terrazza", 20, 8.9, -1, 60, 1.5, 1], ["dalla terrazza a terra", 70, 1.5, 1, 40, 9.5, -1], ["tutti e due sopra", 5, 1.5, 1, 80, 1.5, 1], ["dalla scala alla terrazza", 27, 5.1, 1, 12, 1.5, 1], ["da sotto il portico alla piazza, oltre la scala", 30, 2.0, 0, 30, 9.5, -1], ["dalla piazza a sotto il portico", 31, 9.0, -1, 28, 2.0, 0]]:
		for lato in 2:
			metti(e, prova[1], prova[2], prova[3]); e.x_ = {}; e.seed = 1000.0 * lato; e.stuck = 0.0; e.salto = null; metti(o, prova[4], prova[5], prova[6]); var tt := 0.0
			while tt < 60 and (Vector2(o.x - e.x, o.y - e.y).length() > 14 or (e.lv == 1) != (o.lv == 1)):
				if not g.salta_lui(e, .033): var r := Vector2(o.x - e.x, o.y - e.y); g.insegui(e, r.x, r.y, r.length(), 45.0, .033)
				else: g.upd_lv(e)
				tt += .033
			dillo(tt < 60, "chi insegue, %s: arriva in %.0f s%s" % [prova[0], tt, "" if tt < 60 else " (resta a s %.1f v %.1f lv %d)" % [T.sv(e.x, e.y).x, T.sv(e.x, e.y).y, e.lv]])
	g.c3d.free(); g.c3d = null
class Attiva extends Node:
	var attiva := true
	func polvere(_a, _b, _c) -> void: pass
func _piazza() -> void:
	for p in g.POIS:
		if p.n in ["Manunta Sport Calzature", "Armeria", "Caffè Torino", "Cardinale caffè"]: var d: Dictionary = g.door_of(p); var q := Vector2(d.x, d.y) + Vector2(g.POR_O[0], g.POR_O[1]) * (25 if p.n in ["Manunta Sport Calzature", "Armeria"] else 0); piedi("dall'isola a " + p.n, g.gar(40, 20), q, 300, 4)
	piedi("isola, da nord a sud", p(304, 185), p(331, 231), 120, 3)
	for r in g.ROADS:
		if r.pr >= 4 and r.p.size() > 3:
			var R := Rect2(p(275, 155), Vector2(900, 1050))
			if Array(g.to_v2(r.p)).all(func(v) -> bool: return R.has_point(v)): auto("strada %d" % r.rdi, Array(g.to_v2(r.p)), [-.8, 0.0, .8])
	var n := 0
	for q in g.posti_gar(): var c = g.make_car(q[0].x, q[0].y, q[1], ""); n += int(g.car_hits(q[0].x, q[0].y, q[1]))
	dillo(n == 0, "%d stalli in diagonale, %d toccano qualcosa" % [g.posti_gar().size(), n])
func _partenza() -> void:
	var Q := func(x: float, y: float) -> Vector2: return g.q4(x, y)
	for p in g.POIS:
		if p.n in ["Bar Polo", "Commissariato", "Logudoro", "Da Rosaria", "Comune di Ozieri", "2P carni", "Mereu", "Calzia Pintor", "Hypnotic"]:
			var d = g.door_of(p); var q := Vector2(d.x, d.y) + Vector2.from_angle(d.a) * 12
			piedi("dalla strada a " + p.n, Q.call(246, 167.5) if d.x > 302200 and d.y > 251550 else (Q.call(209, 148) if d.x < 302150 else Q.call(219.5, 129)), q, 250, 4)
	piedi("gradoni del Logudoro", Q.call(291, 162.5), Q.call(290.95, 158.6), 30); piedi("giù per la discesa", Q.call(273, 167), Q.call(265, 122), 60, 2); piedi("davanti al Comune fino all'aiuola a sud", Q.call(209, 148), Q.call(220.5, 182.5), 200, 3)
	piedi("dal Comune alla strada di mezzo", Q.call(209, 148), Q.call(208.5, 100), 200, 3); piedi("dalla partenza alla strada bassa", Q.call(209, 148), Q.call(219.5, 100), 250, 4); piedi("Santa Lucia, attorno al campanile", Q.call(443, 575), Q.call(456, 587.5), 150, 3)
	for r in [[1229, "discesa"], [1237, "stradina del Comune"], [8618, "stradina del Comune, ingresso"], [1228, "strada bassa"]]: auto(r[1], strada(r[0]), [0.0])
	for r in [[191, "via Vittorio Veneto"], [149, "via Rosselli"]]: auto(r[1], strada(r[0]).slice(28, 41) if r[0] == 191 else strada(r[0]).filter(func(v) -> bool: return v.x > 301700 and v.x < 303200 and v.y > 250850 and v.y < 251800), [0.0])
	var n := 0
	for l in [[g.COM_AUTO, 1.37], [g.CONDO_AUTO, -PI / 4], [g.DISCESA_AUTO, 0.0]]:
		for v in l[0]:
			var c: Vector2 = Q.call(v[0], v[1])
			if g.car_hits(c.x, c.y, l[1]): n += 1; print("P152      auto ferma dentro qualcosa a ", v)
	dillo(n == 0, "auto parcheggiate al posto giusto"); dillo(g.free_circle(302090, 251480, 7), "la partenza è libera")
## tre minuti di traffico e pullman: nessuno fermo oltre 30 s. Due punti: la partenza e piazza Garibaldi
func _traffico(dove_: String) -> void:
	var c: Vector2 = g.q4(225, 160) if dove_ == "partenza" else g.q4(305, 205); g.player.in_car = null; g.player.x = c.x; g.player.y = c.y; g.cars.clear(); g.peds.clear(); g.COM_PARK.clear(); g._comune_auto(); var fermi := {}; var peggio := 0.0; var dove := ""; var n := 0; var park: Array = g.cars.duplicate()
	for i in 3 * 60 * 30:
		g.time += 1 / 30.0; g._passo += 1
		if g.cars.size() - park.size() < 14 and i % 20 == 0: g.spawn_car("traffic", 120, 700)
		for a in g.cars.duplicate():
			if a in park: continue
			var da := Vector2(a.x, a.y); g.step_car(a, g.ai_traffic(a), 1 / 30.0); var v := Vector2(a.x, a.y)
			if v.distance_to(c) > 1500: g.cars.erase(a); fermi.erase(a); continue
			n += int(v.distance_to(c) < 500); fermi[a] = fermi.get(a, 0.0) + 1 / 30.0 if da.distance_to(v) < .2 else 0.0
			if fermi[a] > peggio: peggio = fermi[a]; dove = "%.1f,%.1f arco %d" % [v.x / 10 - 30000, v.y / 10 - 25000, a.e]
		g.collisions()
	dillo(peggio < 30 and n > 2000, "traffico %s, 3 minuti: ferma al massimo %.1f s (%s), %d passaggi" % [dove_, peggio, dove, n])
