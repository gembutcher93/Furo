extends SceneTree
## 0.14.2: le prove veloci (griglie da 10 m, "sono dentro una casa?") danno la stessa risposta di quelle intere, e l'IA del traffico la stessa
## velocità con la griglia dei vicini. Senza finestra, mezzo minuto: Godot --headless --path . --script res://tools/prova_case.gd
func _init() -> void:
	var g: Node = load("res://scripts/g/gz_fine.gd").new(); g.carica(); seed(9); var male := [0, 0, 0]; var si := [0, 0, 0]; var t := [0, 0]
	for m in 2:
		g._modo(m == 1); g.cambia_modo()
		for c: Vector2 in [Vector2(30342, 25262), Vector2(30205, 25300), Vector2(30387, 25040), Vector2(30474, 25740), Vector2(30200, 25090)]:
			for i in 3000:
				var p := (c + Vector2(randf_range(-120, 120), randf_range(-120, 120))) * 10.0; var au := i % 2 == 0
				g._filo = -1; var h0 := 0.0; var t0 := Time.get_ticks_usec(); var s0: bool = g.solid_at(p.x, p.y, au); h0 = g.SOLID_H; var d0: bool = g.SOLID_HARD; var k0: bool = g.car_blocked(p.x, p.y); var q0: bool = g.solid_at(p.x, p.y) and not g.SOLID_HARD and not g.drive_core(p.x, p.y)
				var t1 := Time.get_ticks_usec(); g._filo = OS.get_main_thread_id(); var s1: bool = g.solid_at(p.x, p.y, au); var ok: bool = s0 == s1 and (not s0 or (h0 == g.SOLID_H and d0 == g.SOLID_HARD)); var k1: bool = g.car_blocked(p.x, p.y); var q1: bool = g.ped_house_at(p.x, p.y)
				t[0] += t1 - t0; t[1] += Time.get_ticks_usec() - t1
				male[0] += int(not ok); male[1] += int(k0 != k1); male[2] += int(q0 != q1); si[0] += int(s0); si[1] += int(k0); si[2] += int(q0)
	# traffico: auto e pedoni sparsi, griglia contro confronto con tutti
	var tr := 0; var freni := 0
	for giro in 300:
		g.cars.clear(); g.peds.clear(); g._passo += 1
		for i in 40: g.cars.append(g.make_car(303000 + randf() * 900, 252000 + randf() * 900, randf() * TAU, "traffic"))
		for i in 60:
			var p = g.make_ped(303000 + randf() * 900, 252000 + randf() * 900)
			if i % 9 == 0: p.state = "dead"
			g.peds.append(p)
		for c in g.cars:
			var fx := cos(c.a); var fy := sin(c.a); var v := 150.0
			for o in g.cars: if o != c: v = g._davanti(c, o, fx, fy, v)
			for p in g.peds: if p.state != "dead": v = g._davanti(c, p, fx, fy, v)
			v = g._davanti(c, g.player, fx, fy, v); tr += int(v != g.davanti_tutti(c, fx, fy, 150.0)); freni += int(v < 150)
			c.x += randf_range(-15, 15); c.y += randf_range(-15, 15)  # si spostano mentre tocca alle altre
	print("CASE 30000 punti: solid_at %d diversi (%d pieni), car_blocked %d (%d), dentro casa %d (%d) · %.1f us prima, %.1f dopo · traffico: %d diversi su 12000 (%d frenate)" % [male[0], si[0], male[1], si[1], male[2], si[2], t[0] / 3e4, t[1] / 3e4, tr, freni])
	var tot: int = male[0] + male[1] + male[2] + tr; print("CASE ", "OK" if tot == 0 else "ERRORE"); quit(mini(tot, 1))
