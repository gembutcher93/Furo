extends "res://scripts/g/gd_aerei.gd"
## cantaro.js (0.27): il Parco del Cantaro (le strade nuove sono in strade_cantaro() di g0_core).
## Il parco è il triangolo sotto la strada che taglia: alberi fitti, due viali di traverso, panchine scavate nella roccia; sta più
## in alto delle strade: muretti con l'ombra, scarpata a ovest (ci si scivola giù). Sopra c'è la valle: prato, rocce, macchia.
## Parcheggi a spina di pesce, piccolo parcheggio nell'angolo, varchi nei muretti con le strisce. Disegno fisso (una volta sola).

var CNT := {}
var PARK_M: Array; var VALLE_M: Array; var PARKP: PackedFloat32Array; var VALP: PackedFloat32Array
var CNT_SIDES: Array = []; var CNT_WALLS: Array = []; var CNT_SCARP: Array = []; var CNT_STALLS: Array = []
var PD: Array[float] = [0.0, 0.0]; var VD: Array[float] = [0.0, 0.0]

static func _cm(a: Array) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	for p in a: o.append(p[0] * PXM); o.append(p[1] * PXM)
	return o
static func _bbm(A: Array) -> Array:
	var b := [INF, INF, -INF, -INF]
	for p in A: b[0] = minf(b[0], p[0]); b[1] = minf(b[1], p[1]); b[2] = maxf(b[2], p[0]); b[3] = maxf(b[3], p[1])
	return b
static func _flat(A: Array) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	for p in A: o.append(p[0]); o.append(p[1])
	return o
static func _segd(x: float, y: float, a: Array, b: Array) -> float: return sqrt(seg_d2(x, y, a[0], a[1], b[0], b[1]))

func dopo_core() -> void:
	super()
	PARK_M = P("cantaro.parco"); VALLE_M = P("cantaro.valle")
	var PKB := _bbm(PARK_M); var VLB := _bbm(VALLE_M)
	PD = [PKB[0] - 30103.6, PKB[1] - 25268.5]; VD = [VLB[0] - 30152.5, VLB[1] - 25170.1]
	PARKP = _cm(PARK_M); VALP = _cm(VALLE_M)
	var VARCHI: Array = P("cantaro.varchi")
	for i in PARK_M.size(): CNT_SIDES.append({a = PARK_M[i], b = PARK_M[(i + 1) % PARK_M.size()], scarp = i >= 6})
	# segmenti (px) di muretti e scarpata, già tagliati ai varchi (3 m)
	for s in CNT_SIDES:
		var ax: float = s.a[0]; var ay: float = s.a[1]; var dx: float = s.b[0] - ax; var dy: float = s.b[1] - ay; var L := Vector2(dx, dy).length(); var cuts: Array = []
		for v in VARCHI:
			var t: float = ((v[0] - ax) * dx + (v[1] - ay) * dy) / (L * L); var d: float = absf((v[0] - ax) * dy - (v[1] - ay) * dx) / L
			if t > -.05 and t < 1.05 and d < 2.5: cuts.append(t * L)
		cuts.sort(); var t0 := 0.0; var out: Array = CNT_SCARP if s.scarp else CNT_WALLS
		var cc: Array = []
		for c in cuts: cc.append([c - 1.5, c + 1.5])
		cc.append([L, L])
		for c in cc:
			var t1 := maxf(t0, c[0])
			if t1 - t0 > .3: out.append([(ax + dx * t0 / L) * PXM, (ay + dy * t0 / L) * PXM, (ax + dx * t1 / L) * PXM, (ay + dy * t1 / L) * PXM])
			t0 = maxf(t0, c[1])
	var mx := minf(PKB[0], VLB[0])
	CNT = {cx = (mx + 66.4) * PXM, cy = (VLB[1] + 91.9) * PXM, bb = [(mx - 5.6) * PXM, (minf(PKB[1], VLB[1]) - 5.1) * PXM, (maxf(PKB[2], VLB[2]) + 22.5) * PXM, (maxf(PKB[3], VLB[3]) + 10.1) * PXM], cars = [], slideT = -99.0}
	for a in P("cantaro.stalli"): CNT_STALLS.append_array(_stalls(a[0], a[1], a[2], a[3], a[4], a[5]))
	# alberi fitti nel parco (lontano dai viali, dai muretti e dai varchi), qualcuno nella valle
	var VIALI: Array = P("cantaro.viali"); var PKF := _flat(PARK_M); var VLF := _flat(VALLE_M)
	var y := 25262 + PD[1]
	while y < 25350 + PD[1]:
		var x := 30100 + PD[0]
		while x < 30222 + PD[0]:
			var i := roundi(x); var j := roundi(y); var px := x + (h2(i, j) - .5) * 3.6; var py := y + (h2(j, i) - .5) * 3.6; var ok := pip(PKF, px, py)
			if ok:
				for v in VIALI:
					if _segd(px, py, v[0], v[1]) < 3.4: ok = false; break
			if ok:
				for s in CNT_SIDES:
					if _segd(px, py, s.a, s.b) < 2.6: ok = false; break
			if ok: _add_tree(px * PXM, py * PXM, 30 + h2(i + 3, j) * 18)
			x += 5.2
		y += 5.2
	y = 25172 + VD[1]
	while y < 25262 + VD[1]:
		var x := 30152 + VD[0]
		while x < 30224 + VD[0]:
			var i := roundi(x); var j := roundi(y)
			if h2(i * 3, j) <= .28:
				var px := x + (h2(i, j * 5) - .5) * 6; var py := y + (h2(j, i * 7) - .5) * 6
				if pip(VLF, px, py): _add_tree(px * PXM, py * PXM, 26 + h2(i, j) * 14)
			x += 9
		y += 9
	DECOR.append({x = CNT.cx, y = CNT.cy, r = 1100, fisso = true, lo = cnt_paint})
## parcheggi a spina di pesce: lungo il bordo strada (p0→p1), verso il parco (n), stalli a 45°
func _stalls(p0: Array, p1: Array, n: Array, from: float, to: float, skip: Array) -> Array:
	var dx: float = p1[0] - p0[0]; var dy: float = p1[1] - p0[1]; var L := Vector2(dx, dy).length(); var ux := dx / L; var uy := dy / L; var s2 := sqrt(.5)
	var ddx: float = (n[0] + ux) * s2; var ddy: float = (n[1] + uy) * s2; var out: Array = []; var s := from
	while s + 3.5 <= to:
		var sk := false
		for k in skip:
			if absf(s + 1.75 - k) < 3: sk = true
		if not sk: out.append({x = p0[0] + ux * s, y = p0[1] + uy * s, ux = ux, uy = uy, dx = ddx, dy = ddy})
		s += 3.5
	return out

func cnt_paint(g: Ctx) -> void:
	var B: Array = CNT.bb; var R := Rnd.new(27); var M := PXM
	var poly := func(p: PackedFloat32Array) -> void:
		g.begin_path()
		for i in range(0, p.size(), 2): g.line_to(p[i], p[i + 1])
		g.close_path()
	var blob := func(x: float, y: float, r: float, col: String, n: int) -> void:
		g.fill_style = col; g.begin_path()
		for k in n + 1: var a := float(k) / n * 6.283; var rr := r * (.75 + R.n() * .4); g.line_to(x + cos(a) * rr, y + sin(a) * rr)
		g.close_path(); g.fill()
	# ---- parcheggi (asfalto e strisce) ----
	g.fill_style = "#4a4c51"
	for q in P("cantaro.asfalto_parcheggi"): poly.call(_cm(q)); g.fill()
	var LOT: Array = P("cantaro.parcheggino"); poly.call(_cm(LOT)); g.fill()
	g.stroke_style = "rgba(255,255,255,.85)"; g.line_width = 1.6; g.begin_path()
	for s in CNT_STALLS:
		for o in [0.0, 3.5]: var x: float = (s.x + s.ux * o) * M; var y: float = (s.y + s.uy * o) * M; g.move_to(x, y); g.line_to(x + s.dx * 7.4 * M, y + s.dy * 7.4 * M)
	for k in 4:
		var t := k / 3.0; g.move_to((LOT[0][0] + (LOT[3][0] - LOT[0][0]) * t) * M, (LOT[0][1] + (LOT[3][1] - LOT[0][1]) * t) * M); g.line_to((LOT[1][0] + (LOT[2][0] - LOT[1][0]) * t) * M, (LOT[1][1] + (LOT[2][1] - LOT[1][1]) * t) * M)
	g.stroke()
	# ---- valle: prato in discesa verso nord, rocce, macchia ----
	var VD0: float = VD[0]; var VD1: float = VD[1]; var PD0: float = PD[0]; var PD1: float = PD[1]
	g.save(); poly.call(VALP); g.clip(); g.fill_style = "#9ba65f"; g.fill_rect(B[0], B[1], B[2] - B[0], B[3] - B[1])
	for i in 260: blob.call((30150 + VD0 + R.n() * 76) * M, (25168 + VD1 + R.n() * 96) * M, 12 + R.n() * 30, "rgba(120,135,70,.35)" if R.n() < .5 else "rgba(190,190,120,.25)", 7)
	var gr := Ctx.linear(0, (25262 + VD1) * M, 0, (25172 + VD1) * M); gr.add_color_stop(0, "rgba(0,0,0,0)"); gr.add_color_stop(1, "rgba(20,30,10,.32)"); g.fill_style = gr; g.fill_rect(B[0], B[1], B[2] - B[0], B[3] - B[1])
	g.stroke_style = "rgba(60,50,30,.18)"; g.line_width = 2
	var yy0 := 25252
	while yy0 > 25175:
		g.begin_path(); var x := 30150
		while x <= 30226: g.line_to((x + VD0) * M, (yy0 + sin(x * .09 + yy0) * 1.6 + VD1) * M); x += 4
		g.stroke(); yy0 -= 11
	for i in 70:
		var x := (30155 + VD0 + R.n() * 70) * M; var y := (25172 + VD1 + R.n() * 88) * M
		blob.call(x + 4, y + 5, 14 + R.n() * 22, "rgba(0,0,0,.25)", 9); blob.call(x, y, 14 + R.n() * 22, "#8f8b80" if R.n() < .5 else "#a29d90", 9); blob.call(x - 4, y - 4, 6 + R.n() * 8, "rgba(255,255,255,.18)", 7)
	for i in 120:
		var x := (30155 + VD0 + R.n() * 70) * M; var y := (25172 + VD1 + R.n() * 88) * M
		blob.call(x + 3, y + 4, 16 + R.n() * 20, "rgba(0,0,0,.22)", 8); blob.call(x, y, 16 + R.n() * 20, "#4c6a32" if R.n() < .5 else "#5b7a3a", 8)
	var sg := Ctx.linear(0, (25262 + VD1) * M, 0, (25254 + VD1) * M); sg.add_color_stop(0, "rgba(40,28,18,.75)"); sg.add_color_stop(1, "rgba(40,28,18,0)"); g.fill_style = sg; g.fill_rect(B[0], (25250 + VD1) * M, B[2] - B[0], 14 * M)
	g.restore()
	# ---- parco: erba fitta, viali, panchine nella roccia ----
	g.save(); poly.call(PARKP); g.clip(); g.fill_style = "#5f8f3c"; g.fill_rect(B[0], B[1], B[2] - B[0], B[3] - B[1])
	for i in 320: blob.call((30100 + PD0 + R.n() * 122) * M, (25265 + PD1 + R.n() * 85) * M, 10 + R.n() * 26, "rgba(40,80,30,.3)" if R.n() < .5 else "rgba(140,170,80,.22)", 7)
	for v in P("cantaro.viali"):
		var a: Array = v[0]; var b: Array = v[1]; var ax: float = a[0] * M; var ay: float = a[1] * M; var bx: float = b[0] * M; var by: float = b[1] * M
		var L := Vector2(b[0] - a[0], b[1] - a[1]).length(); var ux: float = (b[0] - a[0]) / L; var uy: float = (b[1] - a[1]) / L
		g.line_cap = 1; g.stroke_style = "rgba(0,0,0,.12)"; g.line_width = 3.6 * M; g.begin_path(); g.move_to(ax, ay); g.line_to(bx, by); g.stroke(); g.line_cap = 0
		# viale che sfuma alle estremità: un rettangolo con la sfumatura lungo il viale (stroke col gradiente nel web)
		var ln := Ctx.linear(ax, ay, bx, by); ln.add_color_stop(0, "rgba(205,190,155,0)"); ln.add_color_stop(.12, "rgba(205,190,155,1)"); ln.add_color_stop(.88, "rgba(205,190,155,1)"); ln.add_color_stop(1, "rgba(205,190,155,0)")
		var hw := 1.5 * M; g.fill_style = ln; g.begin_path(); g.move_to(ax - uy * hw, ay + ux * hw); g.line_to(bx - uy * hw, by + ux * hw); g.line_to(bx + uy * hw, by - ux * hw); g.line_to(ax + uy * hw, ay - ux * hw); g.close_path(); g.fill()
		var s := 10.0; var k := 0
		while s < L - 8:
			var sd := 1 if k % 2 else -1; g.save(); g.translate((a[0] + ux * s - uy * sd * 2.6) * M, (a[1] + uy * s + ux * sd * 2.6) * M); g.rotate(atan2(uy, ux))
			# panchina scavata nella roccia: blocco irregolare, seduta incavata verso il viale
			blob.call(3, 4, 16, "rgba(0,0,0,.3)", 9); g.fill_style = "#8a857a"; g.begin_path(); g.ellipse(0, 0, 17, 9, 0, 0, 6.283); g.fill(); g.fill_style = "#a8a296"; g.begin_path(); g.ellipse(-2, -sd * 2, 15, 6, 0, 0, 6.283); g.fill()
			g.fill_style = "#6f6a60"; g.fill_rect(-11, -6 if sd > 0 else 2, 22, 4); g.restore(); s += 11; k += 1
	g.restore()
	# ---- bordi: muretti con l'ombra verso l'esterno (il parco è più in alto), scarpata scura a ovest ----
	var cen := [30165 + PD0, 25305 + PD1]
	for s in CNT_SIDES:
		if not s.scarp: continue
		var dx: float = s.b[0] - s.a[0]; var dy: float = s.b[1] - s.a[1]; var L := Vector2(dx, dy).length(); var nx := dy / L; var ny := -dx / L
		if (cen[0] - s.a[0]) * nx + (cen[1] - s.a[1]) * ny > 0: nx = -nx; ny = -ny
		var x0: float = s.a[0] * M; var y0: float = s.a[1] * M; var x1: float = s.b[0] * M; var y1: float = s.b[1] * M; var e := 3.4 * M
		var gg := Ctx.linear(x0, y0, x0 + nx * e, y0 + ny * e); gg.add_color_stop(0, "rgba(45,32,20,.95)"); gg.add_color_stop(1, "rgba(58,42,28,0)")
		g.fill_style = gg; g.begin_path(); g.move_to(x0, y0); g.line_to(x1, y1); g.line_to(x1 + nx * e, y1 + ny * e); g.line_to(x0 + nx * e, y0 + ny * e); g.fill()
		g.stroke_style = "rgba(30,20,12,.5)"; g.line_width = 1.5; var t := 0.0
		while t < L:
			var x: float = (s.a[0] + dx * t / L) * M; var y: float = (s.a[1] + dy * t / L) * M; g.begin_path(); g.move_to(x, y); g.line_to(x + nx * (1.2 + R.n() * 1.2) * M, y + ny * (1.2 + R.n() * 1.2) * M); g.stroke(); t += .9
	for w in CNT_WALLS:
		g.line_cap = 0; g.stroke_style = "rgba(0,0,0,.32)"; g.line_width = 1.1 * M; g.begin_path(); g.move_to(w[0] + 9, w[1] + 11); g.line_to(w[2] + 9, w[3] + 11); g.stroke()
		g.stroke_style = "#7c7262"; g.line_width = .75 * M; g.begin_path(); g.move_to(w[0], w[1]); g.line_to(w[2], w[3]); g.stroke(); g.stroke_style = "#b9ad94"; g.line_width = .45 * M; g.begin_path(); g.move_to(w[0], w[1]); g.line_to(w[2], w[3]); g.stroke()
	g.fill_style = "#cfc4ad"
	for v in P("cantaro.varchi"): g.circle(v[0] * M, v[1] * M, 1.6 * M)
	# ---- strisce pedonali ----
	g.fill_style = "rgba(240,240,236,.92)"
	for z in P("cantaro.strisce_pedonali"):
		g.save(); g.translate(z[0] * M, z[1] * M); g.rotate(atan2(z[3], z[2])); var u: float = -z[4] / 2.0
		while u < z[4] / 2.0: g.fill_rect(u * M, -1.4 * M, .5 * M, 2.8 * M); u += 1
		g.restore()

## collisioni: le macchine non entrano nel parco né nella valle; a piedi i muretti fermano (tranne ai varchi)
func cnt_in(x: float, y: float) -> bool: return not CNT.is_empty() and x > CNT.bb[0] and x < CNT.bb[2] and y > CNT.bb[1] and y < CNT.bb[3]
func solid_at(x: float, y: float, car := false) -> bool:
	if cnt_in(x, y):
		if car:
			if pip(PARKP, x, y) or pip(VALP, x, y): SOLID_HARD = true; return true
		else:
			for w in CNT_WALLS:
				if seg_d2(x, y, w[0], w[1], w[2], w[3]) < 16: SOLID_HARD = true; return true
	return super(x, y, car)
static func seg_x(ax: float, ay: float, bx: float, by: float, cx: float, cy: float, dx: float, dy: float) -> bool:
	var d := (bx - ax) * (dy - cy) - (by - ay) * (dx - cx)
	if d == 0: return false
	var t := ((cx - ax) * (dy - cy) - (cy - ay) * (dx - cx)) / d; var u := ((cx - ax) * (by - ay) - (cy - ay) * (bx - ax)) / d
	return t >= 0 and t <= 1 and u >= 0 and u <= 1
## scarpata: dal parco verso fuori si scivola giù sulla strada con un po' di danno; da sotto non si sale
func step_foot(dt: float) -> void:
	var x0 := player.x; var y0 := player.y; super(dt)
	if INT or player.in_car or not cnt_in(x0, y0): return
	for s in CNT_SCARP:
		if not seg_x(x0, y0, player.x, player.y, s[0], s[1], s[2], s[3]): continue
		if not pip(PARKP, x0, y0): player.x = x0; player.y = y0; return
		var dx: float = s[2] - s[0]; var dy: float = s[3] - s[1]; var L := Vector2(dx, dy).length(); var nx := dy / L; var ny := -dx / L
		if pip(PARKP, player.x + nx * 20, player.y + ny * 20): nx = -nx; ny = -ny
		var p := free_spot_near(player.x + nx * 40, player.y + ny * 40); player.x = p.x; player.y = p.y; player.hp = maxf(5, player.hp - 8); player.last_hurt = time; flash_hurt(); sfx("hurt")
		if time - CNT.slideT > 6: CNT.slideT = time; banner("Sei scivolato giù", "Dalla scarpata del parco si cade sulla strada", 1800)
		return
## macchine parcheggiate negli stalli quando si passa di lì (spariscono come le altre quando si è lontani)
func cnt_cars() -> void:
	if INT: return
	var near := Vector2(player.x - CNT.cx, player.y - CNT.cy).length() < 2000
	CNT.cars = CNT.cars.filter(func(c) -> bool: return cars.has(c))
	if not near or CNT.cars.size(): return
	var R := Rnd.new(int(time) % 97 + 1)
	for s in CNT_STALLS:
		if R.n() > .45: continue
		var x: float = (s.x + s.ux * 1.75 + s.dx * 3.6) * PXM; var y: float = (s.y + s.uy * 1.75 + s.dy * 3.6) * PXM
		if Vector2(x - player.x, y - player.y).length() < 120: continue
		var c := make_car(x, y, atan2(s.dy, s.dx) + (PI if R.n() < .5 else 0.0), ""); c.x_["cnt"] = 1; cars.append(c); CNT.cars.append(c)
func osp_tick(dt: float) -> void:
	super(dt); cnt_cars()
