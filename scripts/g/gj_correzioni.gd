extends "res://scripts/g/gi_carlo.gd"
## correzioni-dopo.js (0.30): le correzioni dell'editor che si applicano dopo che il mondo è costruito (data/correzioni.json):
## muri, ringhiere, muretti e recinzioni; livelli (zone più alte o più basse); porte; attività; oggetti.
## Quelle prima della mappa (strade, piazze, edifici, ponti, terreno) sono in g0 (applica_correzioni).
## "Prova nel gioco" del web (index.html?prova=1) non c'è: è dell'editor, che arriva con la G0.10.

var CORR_WALLS: Array = []; var CORR_FOOT: Array = []; var CORR_LV: Array = []; var CORR_OBJ: Array = []

func dopo_core() -> void:
	super()
	for c in CORR:
		var e = null
		match c.get("tipo"):
			"muro": e = _corr_muro(c)
			"livello": e = _corr_livello(c)
			"porta": e = _corr_porta(c)
			"attivita": e = _corr_attivita(c)
			"oggetto": e = _corr_oggetto(c)
			_: continue
		if e: CORR_ERR.append({id = c.get("id"), tipo = c.tipo, e = e})
	if CORR_WALLS.size() or CORR_LV.size() or CORR_OBJ.size(): DECOR.append({x = 0.0, y = 0.0, r = 1e9, lo = _corr_lo, hi = _corr_hi})

func _cM(v: float) -> float: return v * PXM
func _corr_muro(c: Dictionary):
	var Pt: Array = c.get("punti", [])
	if Pt.size() < 2: return "muro senza punti"
	var ferma: String = c.get("ferma", "tutti"); var h0: float = c.get("altezza", ALTEZZE.get(c.get("stile", "muretto"), .8))
	for i in range(1, Pt.size()):
		var a: Array = Pt[i - 1]; var b: Array = Pt[i]
		var ha: float = a[2] if a.size() > 2 else h0; var hb: float = b[2] if b.size() > 2 else h0  # 0.13.4: [x, y, altezza]
		if ferma == "auto": car_blk(a, b, 12)
		elif ferma == "pedoni": CORR_FOOT.append([_cM(a[0]), _cM(a[1]), _cM(b[0]), _cM(b[1]), 4.5, maxf(ha, hb)])
		else:
			var L := Vector2(b[0] - a[0], b[1] - a[1]).length()
			add_solid(box_poly(_cM((a[0] + b[0]) / 2), _cM((a[1] + b[1]) / 2), atan2(b[1] - a[1], b[0] - a[0]), _cM(L / 2 + .15), _cM(.22)), ha, hb)
	CORR_WALLS.append(c); return null
func _corr_livello(c: Dictionary):
	var Pt: Array = c.get("poligono", [])
	if Pt.size() < 3: return "livello senza contorno"
	var p := PackedFloat32Array()
	for q in Pt: p.append(_cM(q[0])); p.append(_cM(q[1]))
	RAISED.append({p = p, bb = bb_of(p), allow = func(_x: float, _y: float) -> bool: return false})
	# bordo con il muretto: si passa solo vicino ai collegamenti (scale, rampe)
	var bordo = c.get("bordo")
	if bordo and bordo != "scarpata" and bordo != "nessuno":
		var Gc: Array = c.get("collegamenti", [])
		for i in Pt.size():
			var a: Array = Pt[i]; var b: Array = Pt[(i + 1) % Pt.size()]; var L := Vector2(b[0] - a[0], b[1] - a[1]).length(); var t0 := 0.0
			var cuts: Array = []
			for g in Gc:
				var t: float = ((g[0] - a[0]) * (b[0] - a[0]) + (g[1] - a[1]) * (b[1] - a[1])) / (L * L); var d: float = absf((g[0] - a[0]) * (b[1] - a[1]) - (g[1] - a[1]) * (b[0] - a[0])) / L
				if d < 2.5 and t > -.1 and t < 1.1: cuts.append(t * L)
			cuts.sort(); cuts.append(L + 99)
			for k: float in cuts:
				var t1 := minf(L, k - 1.6)
				if t1 - t0 > .3: CORR_FOOT.append([_cM(a[0] + (b[0] - a[0]) * t0 / L), _cM(a[1] + (b[1] - a[1]) * t0 / L), _cM(a[0] + (b[0] - a[0]) * t1 / L), _cM(a[1] + (b[1] - a[1]) * t1 / L), 4.5, ALTEZZE.muretto])
				t0 = k + 1.6
	CORR_LV.append(c); return null
## un'attività dei dati dal riferimento: stesso nome, entro 15 m dal punto
func corr_poi(r):
	if not r: return null
	var best = null; var bd := 150.0 * 150.0
	for p in POIS:
		if p.n != r.nome: continue
		var d: float = pow(p.x - r.at[0] * PXM, 2) + pow(p.y - r.at[1] * PXM, 2)
		if d < bd: bd = d; best = p
	return best
func _corr_porta(c: Dictionary):
	var p = corr_poi(c.get("poi"))
	if not p: return "attività non trovata"
	var a: float = c.verso if c.get("verso") != null else atan2(c.porta[1] * PXM - p.y, c.porta[0] * PXM - p.x)
	p.door = {x = _cM(c.porta[0]), y = _cM(c.porta[1]), a = a}; p.erase("int"); return null
func _corr_attivita(c: Dictionary):
	if c.get("nuova"):
		var n: Dictionary = c.nuova
		var np := {i = 9600 + absi(hash(str(c.get("id")))) % 1000000, c = n.cat if n.get("cat") != null else 2, n = n.get("nome", "Attività"), t = n.get("tipo", ""), x = _cM(c.pos[0]), y = _cM(c.pos[1]), corr = c.get("id")}
		if c.get("porta"): np.door = {x = _cM(c.porta[0]), y = _cM(c.porta[1]), a = atan2(c.porta[1] - c.pos[1], c.porta[0] - c.pos[0])}
		POIS.append(np); return null
	var p = corr_poi(c.get("poi"))
	if not p: return "attività non trovata"
	if c.get("elimina"): POIS.erase(p); return null
	if c.get("pos"): p.x = _cM(c.pos[0]); p.y = _cM(c.pos[1]); p.erase("door")
	if c.get("porta"): p.door = {x = _cM(c.porta[0]), y = _cM(c.porta[1]), a = atan2(c.porta[1] * PXM - p.y, c.porta[0] * PXM - p.x)}
	if c.get("nome"): p.n = c.nome
	p.erase("int"); p.corr = c.get("id"); return null
func _corr_oggetto(c: Dictionary):
	var pos: Array = c.get("pos", [0, 0]); var X := _cM(pos[0]); var Y := _cM(pos[1]); var a: float = c.get("angolo", 0)
	match c.get("cosa"):
		"albero": _add_tree(X, Y, 26 + (14 if c.get("grande") else 0)); tree_cells.erase(gi(floori(X / CS), floori(Y / CS)))
		"panchina": add_solid(box_poly(X, Y, a, _cM(.85), _cM(.3)), ALTEZZE.panchina)
		"fontana": add_solid(box_poly(X, Y, 0, _cM(1), _cM(1)), ALTEZZE.fontana)
		"lampione": add_solid(box_poly(X, Y, 0, _cM(.15), _cM(.15)))
		"sbarra", "paletti":
			if c.get("fine"): car_blk(pos, c.fine, 14)
	CORR_OBJ.append(c); return null

## a piedi: muretti e ringhiere delle correzioni (anche i bordi dei livelli)
func _cel_bit(x: float, y: float) -> int:
	var v := super(x, y)
	return v & ~2 if v & 2 and _seg_zona("F", CORR_FOOT, x, y) else v
func solid_at(x: float, y: float, car := false) -> bool:
	if not car:
		for w in _zona("F", CORR_FOOT, x, y):
			if absf(x - (w[0] + w[2]) / 2) < absf(w[2] - w[0]) / 2 + 30 and absf(y - (w[1] + w[3]) / 2) < absf(w[3] - w[1]) / 2 + 30 and seg_d2(x, y, w[0], w[1], w[2], w[3]) < 20: SOLID_HARD = true; SOLID_H = w[5]; return true
	return super(x, y, car)

# ------------------------------------------------------------------ disegno: livelli (ombra o luce), muri e ringhiere, oggetti
func _corr_poly(g: Ctx, Pt: Array, dx := 0.0, dy := 0.0, chiudi := true) -> void:
	g.begin_path()
	for i in Pt.size():
		if i: g.line_to(_cM(Pt[i][0]) + dx, _cM(Pt[i][1]) + dy)
		else: g.move_to(_cM(Pt[i][0]) + dx, _cM(Pt[i][1]) + dy)
	if chiudi: g.close_path()
func corr_draw_wall(g: Ctx, c: Dictionary) -> void:
	var Pt: Array = c.punti; var st: String = c.get("stile", "muretto")
	var col: Array = {muro = ["#8d8578", 1.1], muretto = ["#9a9282", .6], ringhiera = ["#3a3d42", .25], recinzione = ["#6f757c", .2]}.get(st, ["#9a9282", .6])
	g.line_cap = 0; g.join("round"); _corr_poly(g, Pt, 4, 5, false); g.stroke_style = "rgba(0,0,0,.3)"; g.line_width = _cM(col[1]) + 2; g.stroke()
	_corr_poly(g, Pt, 0, 0, false); g.stroke_style = col[0]; g.line_width = _cM(col[1]); g.stroke()
	if st == "ringhiera" or st == "recinzione":
		g.fill_style = "#2b2d31"
		for i in range(1, Pt.size()):
			var ax: float = Pt[i - 1][0]; var ay: float = Pt[i - 1][1]; var bx: float = Pt[i][0]; var by: float = Pt[i][1]; var L := Vector2(bx - ax, by - ay).length(); var s := 0.0
			while s <= L:
				g.fill_rect(_cM(ax + (bx - ax) * s / L) - 1.5, _cM(ay + (by - ay) * s / L) - 1.5, 3, 3); s += .6 if st == "ringhiera" else 2.0
	else: g.stroke_style = "rgba(255,255,255,.25)"; g.line_width = _cM(col[1]) * .35; g.stroke()
	g.join("miter")
func corr_draw_obj(g: Ctx, c: Dictionary) -> void:
	var X := _cM(c.pos[0]); var Y := _cM(c.pos[1]); var a: float = c.get("angolo", 0)
	match c.get("cosa"):
		"panchina":
			g.save(); g.translate(X, Y); g.rotate(a); g.fill_style = "rgba(0,0,0,.3)"; g.fill_rect(-_cM(.85) + 3, -_cM(.3) + 4, _cM(1.7), _cM(.6)); g.fill_style = "#7a5236"; g.fill_rect(-_cM(.85), -_cM(.3), _cM(1.7), _cM(.6))
			g.fill_style = "rgba(0,0,0,.25)"
			for i in range(-3, 4): g.fill_rect(i * _cM(.24) - .5, -_cM(.3), 1, _cM(.6))
			g.restore()
		"fontana":
			g.fill_style = "rgba(0,0,0,.3)"; g.circle(X + 3, Y + 4, _cM(1.1)); g.fill_style = "#b9ad94"; g.circle(X, Y, _cM(1.1)); g.fill_style = "#3f7fa6"; g.circle(X, Y, _cM(.8))
		"lampione":
			g.fill_style = "rgba(0,0,0,.3)"; g.circle(X + 6, Y + 8, 4); g.fill_style = "#2b2d31"; g.circle(X, Y, 3.5); g.fill_style = "#ffe9a8"; g.circle(X, Y, 1.8)
		"sbarra":
			if not c.get("fine"): return
			var fx := _cM(c.fine[0]); var fy := _cM(c.fine[1]); g.line_cap = 1; g.stroke_style = "rgba(0,0,0,.3)"; g.line_width = 5; g.begin_path(); g.move_to(X + 3, Y + 4); g.line_to(fx + 3, fy + 4); g.stroke()
			g.stroke_style = "#e8e4da"; g.line_width = 4; g.begin_path(); g.move_to(X, Y); g.line_to(fx, fy); g.stroke(); g.stroke_style = "#c0392b"; g.set_line_dash([8, 8]); g.stroke(); g.set_line_dash([]); g.line_cap = 0
			g.fill_style = "#3a3d42"; g.fill_rect(X - 5, Y - 5, 10, 10)
		"paletti":
			if not c.get("fine"): return
			var L := Vector2(c.fine[0] - c.pos[0], c.fine[1] - c.pos[1]).length(); var n := maxi(1, roundi(L / 1.2))
			for k in n + 1:
				var x := _cM(c.pos[0] + (c.fine[0] - c.pos[0]) * k / float(n)); var y := _cM(c.pos[1] + (c.fine[1] - c.pos[1]) * k / float(n))
				g.fill_style = "rgba(0,0,0,.3)"; g.circle(x + 2, y + 3, 3); g.fill_style = "#3a3d42"; g.circle(x, y, 3); g.fill_style = "#e8e4da"; g.circle(x, y, 1.2)
func _corr_lo(x: Ctx) -> void:
	for c in CORR_LV:
		_corr_poly(x, c.poligono); x.fill_style = "rgba(15,20,35,.2)" if c.get("quota") == "basso" else "rgba(255,250,235,.1)"; x.fill()
		var bordo = c.get("bordo")
		if bordo and bordo != "scarpata" and bordo != "nessuno":
			x.stroke_style = "rgba(0,0,0,.28)"; x.line_width = 7; _corr_poly(x, c.poligono, 4, 5); x.stroke(); x.stroke_style = "#9a9282"; x.line_width = 5; _corr_poly(x, c.poligono); x.stroke()
	if senza_ogg: return  # 0.14.1: muri e oggetti dell'editor col 3D sono veri
	for c in CORR_WALLS: corr_draw_wall(x, c)
	for c in CORR_OBJ:
		if c.get("cosa") != "albero" and c.get("cosa") != "lampione": corr_draw_obj(x, c)
func _corr_hi(x: Ctx) -> void:
	if senza_ogg: return
	for c in CORR_OBJ:
		if c.get("cosa") != "lampione": continue
		corr_draw_obj(x, c); var X := _cM(c.pos[0]); var Y := _cM(c.pos[1])
		var g := Ctx.radial(X, Y, 2, X, Y, 60); g.add_color_stop(0, "rgba(255,230,160,.18)"); g.add_color_stop(1, "rgba(255,230,160,0)"); x.fill_style = g; x.fill_rect(X - 60, Y - 60, 120, 120)
