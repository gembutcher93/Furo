extends "res://tools/prova_144.gd"
## 0.16.1, senza finestra: Godot --headless --path . --script res://tools/prova_161.gd -- [chiesa|gavino|auto|strade|campi|dati …]
func avvia() -> void:
	g = root.get_node("G"); g.carica(); g._modo(true); g.cambia_modo(); var t := Time.get_ticks_msec()
	for a in OS.get_cmdline_user_args(): call("_" + a)
	print("P161 %s in %.0f s" % ["TUTTO A POSTO" if male == 0 else "%d PROBLEMI" % male, (Time.get_ticks_msec() - t) / 1000.0]); quit(mini(male, 1))
func q(v: Vector2) -> Vector2: return p(v.x, v.y)
func _chiesa() -> void:
	piedi("da via San Leonardo al portone della chiesa", p(1051, 590), g.praga(10.8, 0), 160, 3); piedi("giro attorno alla chiesa, a valle", p(1036, 600), p(1020, 631), 260, 4)
	piedi("cancello delle medie", p(1101, 552), p(1094, 552), 60); piedi("dalla strada all'ingresso del palazzetto", p(1101, 541), p(1126, 530), 120, 3); piedi("dentro il campo dello stadio", g.st(58, 24), g.st(0, 0), 200, 3)
func _gavino() -> void:
	var cima: Vector2 = (g.sg(g.SG_E1, 11.5, 0) + g.sg(g.SG_E2, 11.5, 0)) / 2
	piedi("da via Dante Alighieri alla cima dei gradoni", p(563, 95.5), cima, 120, 3); piedi("giù per i gradoni al campo da basket", cima, g.sg(g.SG_D, 8, 12), 160, 3)
	piedi("dal basket al calcetto per la scaletta", g.sg(g.SG_D, 8, 12), g.sg(g.SG_D, -6, 10), 200, 5)
	piedi("giardini, da via Brigata Sassari alla scuola", p(546.5, 147), q(g.SCUOLA_G + Vector2(-2, .6)), 160, 3); piedi("giardini, da piazza Deledda alla scuola", p(573.5, 89.5), q(g.SCUOLA_G + Vector2(-2, .6)), 200, 3)
	piedi("giardini, fino allo slargo in alto", q(g.SLARGO), q(g.SLARGO2), 120, 3); piedi("spogliatoi e chiosco", p(512, 97), g.sg(g.SG_SPO, 14, 3), 200, 4)
func _auto() -> void:
	for r in [[528, "via San Leonardo"], [9271, "strada delle medie"], [514, "piazza Deledda e via Dante Alighieri"], [516, "via Brigata Sassari"], [523, "via Ariosto"]]:
		var S := strada(r[0]).filter(func(v) -> bool: return v.x > 304000 and v.x < 314000); auto(r[1], S.slice(0, 14), [-1.0, 0.0, 1.0])
	var n := 0
	for f in g.ROADS: if f.name == "Via Trento" and Vector2(f.p[0], f.p[1]).distance_to(Vector2(303000, 252500)) < 1500: n += 1; auto("via Trento %d" % f.rdi, Array(g.to_v2(f.p)), [0.0])
	dillo(n > 0, "via Trento: %d tratti" % n)
## (la sterrata 3243 a valle dello stadio sfiora muraglioni e tronchi che c'erano già: qui si controlla solo che la quota non cambi)
## le strade attorno non hanno cambiato quota: confronto con le correzioni di prima (senza quelle della 0.16.1)
func _strade() -> void:
	var nuove: Array = g.CORR.filter(func(c) -> bool: return c.get("commento", "").begins_with("0.16.1")); dillo(nuove.size() >= 10, "%d correzioni della 0.16.1" % nuove.size())
	var P := []; var dopo := []
	for f in g.ROADS:
		if f.bb[2] < 304000 or f.bb[0] > 313200 or f.bb[3] < 250000 or f.bb[1] > 256500: continue
		for i in range(2, f.p.size(), 2):
			var a := Vector2(f.p[i - 2], f.p[i - 1]); var b := Vector2(f.p[i], f.p[i + 1])
			for k in ceili(a.distance_to(b) / 10): var v := a.lerp(b, k * 10 / a.distance_to(b)); P.append([v, f.rdi, f.name]); dopo.append(g.quota(v.x, v.y))
	g.ritocca(g.ritocchi_di(g.CORR.filter(func(c) -> bool: return not c.get("commento", "").begins_with("0.16.1"))))
	var peg := {}
	for i in P.size(): var d: float = absf(g.quota(P[i][0].x, P[i][0].y) - dopo[i]); if d > .05 and d > peg.get(P[i][1], [0])[0]: peg[P[i][1]] = [d, P[i][2], P[i][0] / 10]
	for k in peg: print("P161 strada %s cambiata di %.2f m: %s" % [k, peg[k][0], peg[k]])
	dillo(peg.values().all(func(x) -> bool: return x[0] < .3), "%d strade toccate di più di 5 cm, nessuna oltre 30" % peg.size())
## porte e canestri combaciano coi disegni: stesse misure, pali dentro il contorno del campo
func _campi() -> void:
	var conta := {}
	for o in g.ATTREZZI: conta[o.k] = conta.get(o.k, 0) + 1
	dillo(conta.get("porta", 0) >= 76 and conta.get("canestro", 0) >= 18 and conta.get("rete", 0) >= 12, "attrezzi: %s" % conta)
	var fuori := 0
	for o in g.ATTREZZI:
		var ok := false
		for f in g.cell_l(0, g.gi(floori(o.x / g.CS), floori(o.y / g.CS))): ok = ok or (f.t == 5 and g.pip_f(f, o.x, o.y))
		if not ok: fuori += 1; print("P161 fuori dal campo: %s %.1f,%.1f" % [o.k, o.x / 10, o.y / 10])
	dillo(fuori <= 5, "attrezzi fuori dal contorno: %d (4 sono del campo nuovo di San Gavino)" % fuori)
	var o = g.player; var c: Dictionary = g.ATTREZZI.filter(func(a) -> bool: return a.k == "porta")[0]; var lato := Vector2.from_angle(c.a + PI / 2); var pal: Vector2 = Vector2(c.x, c.y) + lato * c.w * 5
	dillo(g.solid_at(pal.x, pal.y) and not g.solid_at(c.x, c.y), "i pali fermano, in mezzo alla porta si passa")
	var A: Vector2 = g.sg(g.SG_D, -3, 9); var B: Vector2 = g.sg(g.SG_D, 3, 9); var v: Dictionary = g.vola(o, A.x, A.y, 364.0, (B - A).angle(), 0.0, A.distance_to(B)); dillo(v.cosa == "" and g.solid_at(g.sg(g.SG_D, .6, 9).x, g.sg(g.SG_D, .6, 9).y), "la rete tra i due campi ferma chi cammina, non i colpi (%s)" % v.cosa)
	var l: Array = g._senza_tolte([{id = "ed-edificio-210224-2"}, {id = "x"}]); dillo(l.size() == 1 and g.CORR.all(func(z) -> bool: return z.id != "ed-edificio-210224-2"), "la casetta non c'è e non rinasce da una bozza")
	var A2: Vector2 = p(219, 142); dillo(not g.solid_at(A2.x, A2.y), "dov'era la casetta si passa")
## elenco dei campi non in piano, per docs/campi-dislivelli.md
func _dati() -> void:
	var L := []
	var visti := {}
	for l in g.gridL[0].values():
		for f in l:
			if f.t != 5 or visti.has(f.id): continue
			visti[f.id] = 1; var lo := INF; var hi := -INF
			for i in 21: for j in 21: var v := Vector2(lerpf(f.bb[0], f.bb[2], i / 20.0), lerpf(f.bb[1], f.bb[3], j / 20.0)); if g.pip_f(f, v.x, v.y): var h: float = g.quota(v.x, v.y); lo = minf(lo, h); hi = maxf(hi, h)
			var near := ""; var bd := 3000.0
			for z in g.POIS + g.LBL + g.DIST: var d := Vector2(z.x, z.y).distance_to(Vector2(f.cx, f.cy)); if d < bd: bd = d; near = z.get("n", z.get("t", ""))
			if lo < INF: L.append([hi - lo, f.sp if f.sp else "altro", f.cx / 10, f.cy / 10, 2 * f.hl / 10, 2 * f.hw / 10, lo, hi, near])
	L.sort_custom(func(a, b) -> bool: return a[0] > b[0]); var s := "# Campi e dislivelli (0.16.1)\n\nUn campo vero è in piano. Qui, per ogni campo della mappa, la differenza tra il punto più alto e il più basso del terreno. Lo Stadio Masala e i campetti di San Gavino sono già sistemati; gli altri li decide Gem (si fanno con lo strumento Terrazze dell'editor). Rifare l'elenco: `tools/prova_161.gd -- dati`.\n\n| Dislivello | Tipo | Dove (m) | Misure | Quote | Vicino a |\n|---|---|---|---|---|---|\n"
	for r in L: s += "| %.1f m | %s | %.0f, %.0f | %.0f × %.0f m | %.0f–%.0f | %s |\n" % r
	FileAccess.open("res://docs/campi-dislivelli.md", FileAccess.WRITE).store_string(s); dillo(L.size() > 0, "%d campi, %d con più di un metro di dislivello" % [L.size(), L.filter(func(r) -> bool: return r[0] > 1).size()])
