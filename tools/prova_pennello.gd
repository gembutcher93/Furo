extends SceneTree
## 0.14.1: la griglia pronta del pennello Terreno dà le stesse quote del conto di prima (20.000 punti, al massimo 1 cm), senza finestra, pochi secondi:
##   Godot --headless --path . --script res://tools/prova_pennello.gd
func _init() -> void:
	var g: Node = load("res://scripts/g/gz_fine.gd").new(); g.carica_quote()
	var L: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/correzioni.json")).correzioni; g.ritocca(g.ritocchi_di(L)); g.metti_strati(L)
	# in più: pennellata usata dopo un piano, e un piano sopra quella di prima
	var male := 0
	for giro in 2:
		if giro: L = L + [{id = "p", tipo = "t_piano", ord = 5e8, poligono = [[30385, 25025], [30400, 25025], [30400, 25040], [30385, 25040]], quota = g.quota(303920, 250320), bordo = "scarpata", raccordo = 4.0}, {id = "q", tipo = "terreno", strati3d = [{ord = 6e8, celle3d = {"15196,12516": .7, "15197,12516": .4}}]}]; g.ritocca(g.ritocchi_di(L)); g.metti_strati(L)
		var R := RandomNumberGenerator.new(); R.seed = 7; var P: PackedVector2Array = []; var celle: Array = []
		for s in g.STRATI: celle.append_array(s.c.keys())
		for i in 20000: P.append((Vector2(celle[R.randi() % celle.size()]) + Vector2(R.randf_range(-2, 3), R.randf_range(-2, 3))) * 20 if i % 4 else Vector2(R.randf_range(292600, 314900), R.randf_range(242600, 264900)))
		var peggio := 0.0; var mossi := 0
		for p in P: var v := vecchio(g, p.x, p.y); peggio = maxf(peggio, absf(v - g._ritocco(p.x, p.y))); mossi += int(v != 0.0)
		var t0 := Time.get_ticks_usec(); for p in P: vecchio(g, p.x, p.y)
		var t1 := Time.get_ticks_usec(); for p in P: g._ritocco(p.x, p.y)
		var t2 := Time.get_ticks_usec(); for p in P: g.quota_t(p.x, p.y)
		print("PENNELLO giro %d: %d strati, %d celle, 20000 punti (%d col pennello), differenza massima %.6f m, %.2f us prima, %.2f dopo a chiamata (quota senza pennello %.2f)" % [giro, g.STRATI.size(), celle.size(), mossi, peggio, (t1 - t0) / 2e4, (t2 - t1) / 2e4, (Time.get_ticks_usec() - t2) / 2e4]); male += int(peggio > .01 or mossi < 1000)
	print("PENNELLO ", "OK" if male == 0 else "ERRORE"); g.free(); quit(male)
## il conto della 0.14.0, sul dizionario delle celle
func vecchio(g: Node, x: float, y: float) -> float:
	if g.STRATI.is_empty() or not g.TERR3D_BB.has_point(Vector2(x, y)): return 0.0
	var gx: float = x / g.TERR_CELL - .5; var gy: float = y / g.TERR_CELL - .5; var i := floori(gx); var j := floori(gy); var fx := gx - i; var fy := gy - j; var tot := 0.0
	for s in g.STRATI:
		if not s.bb.has_point(Vector2(x, y)): continue
		var c: Dictionary = s.c
		var v: float = (c.get(Vector2i(i, j), 0.0) * (1 - fx) + c.get(Vector2i(i + 1, j), 0.0) * fx) * (1 - fy) + (c.get(Vector2i(i, j + 1), 0.0) * (1 - fx) + c.get(Vector2i(i + 1, j + 1), 0.0) * fx) * fy
		if v != 0.0: tot += v * g._scoperto(Vector2(x, y) / g.PXM, s.ord)
	return tot
