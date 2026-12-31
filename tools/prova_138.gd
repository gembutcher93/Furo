extends SceneTree
## 0.13.8, senza finestra: Godot --headless --path . --quit-after 2 --script res://tools/prova_138.gd -- muri:0/8 | naturale | piano | codice
## (sh tools/prova_138.sh le lancia tutte insieme, circa mezzo minuto)
var g: Node; var male := 0; var O: Array = []
func ok(c: bool, s: String) -> void:
	if not c: male += 1
	print("  %s %s" % ["ok" if c else "NO", s])
func _init() -> void:
	var a := str(OS.get_cmdline_user_args()[0]).split(":"); g = load("res://scripts/g/gz_fine.gd").new()
	g.CORR = JSON.parse_string(FileAccess.get_file_as_string("res://data/correzioni.json")).correzioni; g.carica_quote(); O = g.ritocchi_di(g.CORR)
	call(a[0], a[1] if a.size() > 1 else ""); print("PROVA138 %s: %s" % [":".join(a), "OK" if male == 0 else "%d ERRORI" % male]); g.free(); quit(1 if male else 0)
func lungo(o: int, op: String) -> float: return g.TMU.reduce(func(l: float, W) -> float: return l + (W.u[-1] if W.o == o and W.op == op else 0.0), 0.0)
## "Togli muro" su tutti i muri del centro uno per uno: sparisce tutto lui e i vicini restano; tolte le modifiche, terreno identico
func muri(f: String) -> void:
	var F := f.split("/"); var base: String = g.impronta_terreno(); var tutti: Array = g.TMU.duplicate(); var n := 0; var resti := 0; var vicini := 0
	for i in range(int(F[0]), tutti.size(), int(F[1])):
		var M: Dictionary = tutti[i]; var S: Array = g.punti_muro(M)
		if g.alto_max(S) < .25 or S[0][0] < 29600 or S[0][0] > 31000 or S[0][1] < 24650 or S[0][1] > 26050: continue
		n += 1; g.ritocca(O + [{id = "t", tipo = "t_togli", ord = 9e9, punti = S, come = "scarpata"}])
		var prima := 0.0; for W in tutti: prima += W.u[-1] if W.o == M.o and W.op == M.op else 0.0
		if lungo(M.o, M.op) > prima - M.u[-1] + .3: resti += 1; print("   resta ", S)
		for W in tutti:
			if (W.o == M.o and W.op == M.op) or W.u[-1] > 60 or Vector2(W.p[0] - S[0][0], W.p[1] - S[0][1]).length() > 30: continue
			var l0 := 0.0; for Y in tutti: l0 += Y.u[-1] if Y.o == W.o and Y.op == W.op else 0.0
			if absf(lungo(W.o, W.op) - l0) > .5: vicini += 1; print("   vicino cambiato ", W.o, W.op, " ", l0, " -> ", lungo(W.o, W.op), " togliendo ", S[0])
	ok(resti == 0, "togli muro: %d muri, %d resti, %d vicini accorciati" % [n, resti, vicini]); ok(vicini == 0, "vicini")
	g.ritocca(O); ok(g.impronta_terreno() == base, "tolto e rimesso = identico")
func quad(x: float, y: float, a: float, b: float) -> Array: return [[x - a, y - b], [x + a, y - b], [x + a, y + b], [x - a, y + b]]
func naturale(_f: String) -> void:
	var base: String = g.impronta_terreno()  # le due zone intere hanno il versante già oltre il 32% (40 cm ogni 1,25 m): lì si guarda solo il resto
	for q in [["San Sebastiano", 30410, 25030, 24, 14], ["sotto l'ospedale", 30430, 25734, 10, 10], ["Curva del Gobbo", 30224, 25073, 14, 24], ["il muro d'esempio", 30502, 25015, 8, 12],
		["Gobbo intera", 30200, 25085, 22, 22], ["ospedale intero", 30430, 25722, 20, 20]]:
		var c := {id = "n", tipo = "t_naturale", ord = 9e9, poligono = quad(q[1], q[2], q[3], q[4])}; var P := PackedVector2Array(c.poligono.map(func(v) -> Vector2: return Vector2(v[0], v[1])))
		var dentro := func() -> int:
			var n := 0
			for M in g.TMU: for k in range(0, M.p.size() - 5, 5): if Geometry2D.is_point_in_polygon((Vector2(M.p[k], M.p[k + 1]) + Vector2(M.p[k + 5], M.p[k + 6])) / 2, P): n += 1
			return n
		var K: Dictionary = g._dentro_p(P)
		var salto := func() -> Array:
			var peggio := 0.0; var n := 0; var dove := Vector2.ZERO
			for k in K:
				for k2 in [k + 1, k + g.TN]: 
					if not K.has(k2): continue
					var d: float = absf(g.quota(g._pm(k).x * 10, g._pm(k).y * 10) - g.quota(g._pm(k2).x * 10, g._pm(k2).y * 10))
					if d > peggio: peggio = d; dove = g._pm(k)
					n += int(d > .4)
			return [snappedf(peggio, .01), n, dove]
		var m0: int = dentro.call(); var s0: Array = salto.call(); var t := Time.get_ticks_msec(); g.ritocca(O + [c]); t = Time.get_ticks_msec() - t; var s1: Array = salto.call(); var fine := 0.0
		for M in g.TMU:  # le estremità tagliate stanno a terra
			for k in [0, M.p.size() - 5]:
				var v := Vector2(M.p[k], M.p[k + 1]); var d := INF; for i in 4: d = minf(d, v.distance_to(Geometry2D.get_closest_point_to_segment(v, P[i], P[(i + 1) % 4])))
				if d < .55: fine = maxf(fine, M.p[k + 3] - M.p[k + 2])
		ok(dentro.call() == 0 and (s1[1] == 0 or " inter" in q[0]) and fine < .15, "%s: tratti di muro dentro %d -> %d, salto peggiore %s -> %s m, estremità alte al massimo %.2f m, %d ms" % [q[0], m0, dentro.call(), s0, s1, fine, t])
		# sopra ci si rifà: un muro e un piano messi dopo
		g.ritocca(O + [c, {id = "p", tipo = "t_piano", ord = 9.1e9, poligono = quad(q[1], q[2], 5, 5), quota = 400.0, bordo = "muro", raccordo = 4.0}]); ok(absf(g.quota(q[1] * 10, q[2] * 10) - 400) < .02, "un piano messo dopo vale sopra")
		g.ritocca(O); ok(g.impronta_terreno() == base, "eliminata = terreno identico")
func piano(_f: String) -> void:
	var A: Dictionary = g.CORR.filter(func(c) -> bool: return c.id == "sseb-piazzale")[0]; var P := PackedVector2Array(A.poligono.map(func(v) -> Vector2: return Vector2(v[0], v[1]))); var cima := Vector2(303980, 250320)
	var prima: float = g.quota(cima.x, cima.y); var base: String = g.impronta_terreno(); ok(g._ritocco(cima.x, cima.y) > 2, "il pennello di Gem c'è ancora: %+.2f m" % g._ritocco(cima.x, cima.y))
	for b in ["muro", "basso", "scarpata"]:
		g.ritocca(O + [{id = "p", tipo = "t_piano", ord = 9e9, poligono = A.poligono, quota = 351.0, bordo = b, raccordo = 4.0}]); var lo := INF; var hi := -INF; var n := 0; var salto := 0.0
		for y in range(25004, 25048): for x in range(30368, 30432): for u in [0.0, .37, .71]:
			var p := Vector2(x + u, y + u * .9); var d := INF; for i in P.size(): d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, P[i], P[(i + 1) % P.size()])))
			if Geometry2D.is_point_in_polygon(p, P) and d >= 1.5: var h: float = g.quota(p.x * 10, p.y * 10); lo = minf(lo, h); hi = maxf(hi, h); n += 1
			salto = maxf(salto, absf(g._ritocco(p.x * 10, p.y * 10) - g._ritocco(p.x * 10 + 2, p.y * 10)))
		ok(lo >= 350.95 and hi <= 351.05, "piano (%s) a 351: da %.2f a %.2f in %d punti; il pennello attorno cambia al massimo %.2f m in 20 cm" % [b, lo, hi, n, salto])
	# il pennello usato dopo vale sopra
	var T: Array = JSON.parse_string(JSON.stringify(g.CORR)); for c in T: if c.id == "ed-terreno": c.strati3d = [{ord = 9.5e9, celle3d = {"15199,12516": 1.0}}]
	g.metti_strati(T); ok(absf(g.quota(cima.x + 10, cima.y + 10) - 351 - 1) < .3 or absf(g._ritocco(303990, 250330) - 1) < .01, "pennello usato dopo: %+.2f m sopra il piano" % g._ritocco(303990, 250330))
	g.metti_strati(g.CORR); g.ritocca(O); ok(g.impronta_terreno() == base and g.quota(cima.x, cima.y) == prima, "eliminato il piano torna il pennello di prima")
## i tipi nuovi nel codice: lo scrive come l'editor, lo leggono il gioco e prendi_codice.py (vedi prova_138.sh)
func codice(_f: String) -> void:
	var l: Array = g.CORR + [{id = "ed-t_naturale-1", tipo = "t_naturale", ord = 9e9, poligono = quad(30502, 25015, 14, 14)}, {id = "ed-t_togli-1", tipo = "t_togli", ord = 9.1e9, punti = [[1.0, 2.0, 3.0, 4.0], [2.0, 2.0, 3.0, 4.0]], come = "scarpata"}]
	l = JSON.parse_string(JSON.stringify(l)); for c in l: if c.id == "ed-terreno": c.strati3d = [{ord = 9.5e9, celle3d = {"15199,12516": 1.0}}]
	var d := Marshalls.raw_to_base64(JSON.stringify({versione = 2, correzioni = l}).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)); var f := FileAccess.open("res://tools/shots/codice138.txt", FileAccess.WRITE); f.store_string("FURO-ED1|0.13.8|2026-12-31|%d|%s|%s|FINE" % [l.size(), d.md5_text().left(12), d]); f.close()
	g.CORR = l; g.metti_strati(l); g.ritocca(g.ritocchi_di(l)); print("IMPRONTA ", g.impronta_terreno(), " ", snappedf(g.quota(303990, 250330), .001))
	ok(true, "scritto")
