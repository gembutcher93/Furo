extends SceneTree
## 0.13.6: prova del motore delle modifiche alle terrazze (scripts/g/gr_ritocchi.gd), senza finestra, circa 20 s:
##   Godot --headless --path . --script res://tools/prova_ritocchi.gd
## 1. un muro rifatto uguale non sposta niente; 2. ogni strumento fa quello che dice; 3. modificare un pezzo alla volta dà lo stesso
## identico terreno che ricaricare tutto da capo; 4. togliendo le modifiche torna terrazze.bin
var g: Node
var male := 0
func _init() -> void:
	g = load("res://scripts/g/gz_fine.gd").new(); g.carica_quote(); g.CORR = []
	var base := impronta(); print("muri %d, tagli %d" % [g.TMU.size(), g.TG.size()])
	uguali(); strumenti()
	print("RITOCCHI: ", "OK" if male == 0 else "%d ERRORI" % male); g.free(); quit(1 if male else 0)
func ok(c: bool, s: String) -> void:
	if not c: male += 1
	print("  %s %s" % ["ok" if c else "NO", s])
func impronta() -> Array:
	var k: Array = g.TG.keys(); k.sort(); var t := HashingContext.new(); t.start(HashingContext.HASH_MD5); t.update(g.TQ); t.update(g.TLIV); t.update(g.TFLAG); t.update(var_to_bytes(k.map(func(e): return g.TG[e])))
	var m: Array = g.TMU.map(func(M) -> int: return hash([M.a, M.muretto, M.p])); m.sort(); return [t.finish().hex_encode(), hash(k), hash(m), g.TMU.size()]
func metti(l: Array) -> int: var t := Time.get_ticks_msec(); g.ritocca(g.ritocchi_di(l)); return Time.get_ticks_msec() - t
func da_capo(l: Array) -> Array: metti([]); metti(l); return impronta()
func punti(M: Dictionary) -> Array:
	var o: Array = []; for k in range(0, M.p.size(), 5): o.append([M.p[k], M.p[k + 1], M.p[k + 2], M.p[k + 3]])
	return o
## tagli senza muro, e lati non tagliati troppo ripidi che prima non c'erano
func controlla(nome: String, z: Rect2, limite := 1.0) -> void:
	var r: Rect2i = g._gr(z); var brutti := 0; var peggio := 0.0; var dove := Vector2.ZERO; var soli := 0
	for j in range(r.position.y, r.end.y): for i in range(r.position.x, r.end.x):
		var k: int = j * g.TN + i
		for e: int in [k * 2, k * 2 + 1]:
			var k2: int = k + (g.TN if e & 1 else 1); var c: Vector2 = g._pm(k)
			if g.TG.has(e):
				var q: Vector2 = c + (Vector2(0, g.TPM) if e & 1 else Vector2(g.TPM, 0)) * g.TG[e].x; var v := false
				for s in g._tseg.get(floori(q.y * 10 / g.BCS) * g.BGW + floori(q.x * 10 / g.BCS), []) : if g.seg_d2(q.x * 10, q.y * 10, s[0], s[1], s[2], s[3]) < 16: v = true
				if not v and absf(g.TG[e].y - g.TG[e].z) > .45: soli += 1
			else:
				var d := absf(g._leggi_q(k) - g._leggi_q(k2)); var d0 := absf(g.TQ0.decode_u16(k * 2) - g.TQ0.decode_u16(k2 * 2)) * .01 if not g.TG0.has(e) else 0.0
				if d > limite and d > d0 + .1: brutti += 1; if d > peggio: peggio = d; dove = c
	ok(brutti == 0 and soli == 0, "%s: gradini senza muro %d (il peggiore %.2f m a %.1f, %.1f), tagli senza muro %d" % [nome, brutti, peggio, dove.x, dove.y, soli])
func uguali() -> void:
	var n := 0; var peggio := 0.0
	for i in [5, 100, 333, 700, 1000, 1200]:
		var M: Dictionary = g.TMU0[i]; var P := punti(M)
		if P.size() < 4: continue
		var z: Rect2 = g._bb(P).grow(8); var prima := {}
		for q in 3000: var p := Vector2(randf_range(z.position.x, z.end.x), randf_range(z.position.y, z.end.y)); prima[p] = g._qm(p)
		var ms := metti([{id = "a", tipo = "t_muro", punti = P, togli = P, aspetto = M.a, raccordo = 8.0}]); var d := 0.0; var forti := 0
		for p in prima: var x := absf(g._qm(p) - prima[p]); d += x / prima.size(); if x > .25: forti += 1
		n += 1; ok(d < .03 and forti < 30, "muro %d rifatto uguale (%d punti, alto %.1f): scarto medio %.3f m, oltre 25 cm %d su 3000, %d ms" % [i, P.size(), g.alto_max(P), d, forti, ms]); metti([])
func strumenti() -> void:
	var base := impronta()
	# piazza in piano su un pendio: 30 x 20 m
	var piatti: Array = []  # due posti aperti, senza muri né salti
	for y in range(24900, 25900, 40): for x in range(29900, 31000, 40):
		var a := INF; var b := -INF
		for j in range(-24, 25, 4): for i in range(-44, 45, 4): var h1: float = g._qm(Vector2(x + i, y + j)); a = minf(a, h1); b = maxf(b, h1)
		if b - a < 5: piatti.append(Vector2(x, y))
	var c: Vector2 = piatti[0]; var q: float = g._qm(c); var quad := func(o: Vector2, a: float, b: float) -> Array: return [[o.x - a, o.y - b], [o.x + a, o.y - b], [o.x + a, o.y + b], [o.x - a, o.y + b]]
	for b in ["muro", "basso", "scarpata"]:
		var P := {id = "p", tipo = "t_piano", ord = 1.0, poligono = quad.call(c, 15, 10), quota = q + 1.0, bordo = b, aspetto = 0, cima = "ringhiera", raccordo = 5.0}
		var ms := metti([P]); var d := 0.0
		for i in 400: d = maxf(d, absf(g._qm(c + Vector2(randf_range(-13, 13), randf_range(-8, 8))) - q - 1.0))
		ok(d < .02, "piano (%s): scarto dentro %.2f m, %d muri nuovi, %d ms" % [b, d, g.TMU.filter(func(M): return M.op == "p").size(), ms]); controlla("piano " + b, Rect2(c, Vector2.ZERO).grow(25))
	# togli e varco su un muro alto, muro nuovo, scala, strada
	var alto := -1
	for i in g.TMU0.size(): var a: float = g.alto_max(punti(g.TMU0[i])); if a > 2.5 and a < 3.5 and g.TMU0[i].p.size() > 60: alto = i; break
	var M: Dictionary = g.TMU0[alto]; var W := punti(M); var m: Array = W[W.size() / 2]; var z: Rect2 = g._bb(W).grow(3); print("  (muro di prova %d a %.1f, %.1f, alto %.1f)" % [alto, m[0], m[1], g.alto_max(W)])
	for come in ["scarpata", "rampa"]: var ms := metti([{id = "t", tipo = "t_togli", punti = W, come = come}]); ok(g.TMU.filter(func(x): return x.o == alto).is_empty(), "togli (%s) %d ms" % [come, ms]); controlla("togli " + come, z, 1.25)
	var V := {id = "v", tipo = "t_varco", ord = 2.0, pos = [m[0], m[1]], punti = W, larghezza = 4.0, alto = m[3] - m[2], come = "rampa"}
	var ms := metti([V]); controlla("varco", z)
	var L: Dictionary = g._linea(W); var s: Vector3 = g._vicino_l(L, Vector2(m[0], m[1])); var no: Vector2 = L.n[W.size() / 2 - 1]; var pend := 0.0
	for i in range(-12, 12): pend = maxf(pend, absf(g._qm(Vector2(m[0], m[1]) + no * (i + 1) * .5) - g._qm(Vector2(m[0], m[1]) + no * i * .5)) / .5)
	ok(pend < .45, "varco: pendenza massima attraversandolo %.0f%%, %d ms" % [pend * 100, ms])
	var c2: Vector2 = piatti[-1]; var h: float = g._qm(c2)
	var N := {id = "n", tipo = "t_muro", ord = 3.0, punti = [[c2.x - 15, c2.y, h, h], [c2.x - 5, c2.y + 2, h, h + 2], [c2.x + 5, c2.y + 2, h, h + 2], [c2.x + 15, c2.y, h, h]], aspetto = 2, cima = "muretto", raccordo = 8.0}
	ms = metti([N]); ok(absf(g._qm(c2 + Vector2(0, 2.6)) - h - 2) < .25 and absf(g._qm(c2 + Vector2(0, 1.4)) - h) < .25, "muro nuovo: sopra %.2f, sotto %.2f, %d ms" % [g._qm(c2 + Vector2(0, 2.6)) - h, g._qm(c2 + Vector2(0, 1.4)) - h, ms]); controlla("muro nuovo", Rect2(c2, Vector2.ZERO).grow(30))
	var a2 := Vector2(m[0], m[1]) - no * 4; var b2 := Vector2(m[0], m[1]) + no * 4
	var S := {id = "s", tipo = "strada", classe = "steps", ord = 4.0, punti = [[a2.x, a2.y], [b2.x, b2.y]], larghezza = 3.0, quote = [g._qm(a2), g._qm(b2)], gradini = 20}
	ms = metti([S]); var dm := 0.0
	for i in 21: dm = maxf(dm, absf(g._qm(a2.lerp(b2, i / 20.0)) - lerpf(S.quote[0], S.quote[1], i / 20.0)))
	ok(dm < .2, "scala nel muro: scarto dalla salita %.2f m, %d ms" % [dm, ms]); controlla("scala", z)
	var R := {id = "r", tipo = "t_strada", ord = 5.0, pos = [c.x, c.y], alza = 1.5, largo = 8.0, tratti = [[[c.x - 40, c.y, 0.0], [c.x - 20, c.y, .5], [c.x, c.y, 1.0], [c.x + 20, c.y, .5], [c.x + 40, c.y, 0.0]]]}
	ms = metti([R]); ok(absf(g._qm(c) - q - 1.5) < .05, "quota strada: %.2f m, %d ms" % [g._qm(c) - q, ms]); controlla("quota strada", Rect2(c, Vector2.ZERO).grow(50))
	# un pezzo alla volta = tutto da capo; poi via tutto
	metti([]); ok(impronta() == base, "tolte tutte le modifiche torna terrazze.bin")
	var P2 := {id = "p", tipo = "t_piano", ord = 1.0, poligono = quad.call(c, 15, 10), quota = q + 1.0, bordo = "muro", aspetto = 0, cima = "ringhiera", raccordo = 5.0}
	var tutte: Array = [P2, V, N, S, R]
	for i in tutte.size(): metti(tutte.slice(0, i + 1))
	ok(impronta() == da_capo(tutte), "aggiunte una alla volta = tutte insieme")
	tutte = JSON.parse_string(JSON.stringify(tutte)); var P3: Dictionary = tutte[0].duplicate(true); P3.quota += .7; tutte[0] = P3; metti(tutte); tutte.remove_at(3); metti(tutte); tutte[1] = tutte[1].duplicate(true); tutte[1].larghezza = 6.0; ms = metti(tutte)
	ok(impronta() == da_capo(tutte), "cambiate e tolte una alla volta = tutte da capo (ultima %d ms)" % ms); controlla("tutte insieme", z)
	metti([]); ok(impronta() == base, "tolte di nuovo: torna terrazze.bin")
