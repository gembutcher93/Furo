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
	# alberi del parco (0.32: dai dati, cantaro.alberi), qualcuno nella valle
	var PKF := _flat(PARK_M); var VLF := _flat(VALLE_M)
	for t in P("cantaro.alberi"):
		if pip(PKF, t[0], t[1]): _add_tree(t[0] * PXM, t[1] * PXM, 20 + h2(roundi(t[0]), roundi(t[1])) * 10)
	var y: float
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
	cnt_parco_nuovo()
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
	cnt_park2(g, R, blob)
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
			# 0.32: aiuole, siepi, giochi e tavolini fermano chi va a piedi
			for p in CNT_BLOCK:
				if pip(p, x, y): SOLID_HARD = true; return true
			for w in CNT_HEDGE:
				if seg_d2(x, y, w[0], w[1], w[2], w[3]) < 25: SOLID_HARD = true; return true
			for d in CNT_DOTS:
				if Vector2(x - d[0], y - d[1]).length() < d[2]: SOLID_HARD = true; return true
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

# =====================================================================
# 0.32 – il parco nuovo (schema di Gem, docs/riferimenti/cantaro-schema-colori.jpg): tutto in data/oggetti.json (cantaro.vialetti,
# aiuole, prati, anfiteatro, palco, giochi, alberi, tavolini). Aiuole e siepi fermano chi va a piedi, i vialetti no.
# Le gradinate hanno l'alzata di ogni gradino: la città 3D le alza. Vicino ai tavolini dei due locali veri niente risse.
# =====================================================================
var CNT_AIU: Array; var CNT_PRATI: Array; var CNT_ANF: Array; var CNT_PALCO: Array; var CNT_GIOCHI: Array; var CNT_TAV: Dictionary
var CNT_BLOCK: Array = []; var CNT_HEDGE: Array = []; var CNT_DOTS: Array = []; var CNT_PALCO_P: Array = []
var CNT_TAVOLI: Array = []; var CNT_OMBR: Array = []; var CNT_QUIETE: Array = []
const GIOCO_R := {scivolo = 1.3, altalena = 1.4, giostrina = 1.2, panchina = .7, molla = .5}
func cnt_parco_nuovo() -> void:
	CNT_AIU = P("cantaro.aiuole"); CNT_PRATI = P("cantaro.prati"); CNT_ANF = P("cantaro.anfiteatro"); CNT_PALCO = P("cantaro.palco"); CNT_GIOCHI = P("cantaro.giochi"); CNT_TAV = P("cantaro.tavolini")
	for a in CNT_AIU: CNT_BLOCK.append(_cm(a))
	# siepi dei prati: tutto il contorno tranne 2,4 m attorno all'apertura
	for pr in CNT_PRATI:
		var poly: Array = pr[0]; var op: Array = pr[1]
		for i in poly.size():
			var a: Array = poly[i]; var b: Array = poly[(i + 1) % poly.size()]; var dx: float = b[0] - a[0]; var dy: float = b[1] - a[1]; var L := Vector2(dx, dy).length()
			var t: float = ((op[0] - a[0]) * dx + (op[1] - a[1]) * dy) / (L * L); var d: float = absf((op[0] - a[0]) * dy - (op[1] - a[1]) * dx) / L
			var seg := func(t0: float, t1: float) -> void:
				if t1 - t0 > .2: CNT_HEDGE.append([(a[0] + dx * t0 / L) * PXM, (a[1] + dy * t0 / L) * PXM, (a[0] + dx * t1 / L) * PXM, (a[1] + dy * t1 / L) * PXM])
			if d < 2 and t > -.05 and t < 1.05: seg.call(0.0, t * L - 1.2); seg.call(t * L + 1.2, L)
			else: seg.call(0.0, L)
	# palco a D: lato dritto sul centro, pancia nel verso opposto a dove guarda
	var c: Array = CNT_PALCO[0]; var dir: float = deg_to_rad(CNT_PALCO[1]); var hw: float = CNT_PALCO[2]; var dep: float = CNT_PALCO[3]
	var ux := -cos(dir); var uy := -sin(dir); var vx := -uy; var vy := ux
	for k in 25: var a := -PI / 2 + k * PI / 24; CNT_PALCO_P.append([c[0] + ux * cos(a) * dep + vx * sin(a) * hw, c[1] + uy * cos(a) * dep + vy * sin(a) * hw])
	for gg in CNT_GIOCHI: CNT_DOTS.append([gg[1] * PXM, gg[2] * PXM, GIOCO_R.get(gg[0], .8) * PXM])
	# tavolini e ombrelloni: due file lungo il vialetto, passaggio stretto in mezzo
	if CNT_TAV.get("estate"):
		for lo in CNT_TAV.locali:
			var A: Array = lo.da; var B: Array = lo.a; var L := Vector2(B[0] - A[0], B[1] - A[1]).length(); var lx: float = (B[0] - A[0]) / L; var ly: float = (B[1] - A[1]) / L
			var nx := -ly; var ny := lx; var n := ceili(lo.tavoli / 2.0); var cnt := 0
			for k in n:
				for sg in [-1, 1]:
					if cnt >= lo.tavoli: break
					var t := (k + .5) / n * L; cnt += 1
					CNT_TAVOLI.append({lo = lo, x = (A[0] + lx * t + nx * sg * 1.55) * PXM, y = (A[1] + ly * t + ny * sg * 1.55) * PXM, a = atan2(ly, lx)})
			for k in int(lo.ombrelloni):
				var t: float = (k + .5) / lo.ombrelloni * L
				CNT_OMBR.append({lo = lo, x = (A[0] + lx * t) * PXM, y = (A[1] + ly * t) * PXM, r = 2.7 * PXM, c = "#e8e2d0" if lo.chi == "Marilena" else "#b8312f"})
			CNT_QUIETE.append({x = (A[0] + B[0]) / 2 * PXM, y = (A[1] + B[1]) / 2 * PXM, r = (L / 2 + 8) * PXM})
	for t in CNT_TAVOLI: CNT_DOTS.append([t.x, t.y, .5 * PXM])
func cnt_quiete(x: float, y: float) -> bool:
	for q in CNT_QUIETE:
		if Vector2(x - q.x, y - q.y).length() < q.r: return true
	return false
## niente risse vicino ai tavolini dei locali veri: chi litiga si calma, le provocazioni da sbronzo lì non partono
func crowd_tick(dt: float) -> void:
	if cnt_quiete(player.x, player.y): NT.provT = maxf(NT.provT, 2)
	super(dt)
	for p in peds:
		if p.state == "fight" and cnt_quiete(p.x, p.y): p.state = "walk"; p.t = 0
## disegno del parco nuovo, dentro cnt_paint (g è già ritagliato sul parco)
func cnt_park2(g: Ctx, R: Rnd, blob: Callable) -> void:
	var M := PXM
	var path := func(pts: Array) -> void:
		g.begin_path()
		for i in pts.size(): (g.line_to if i else g.move_to).call(pts[i][0] * M, pts[i][1] * M)
	var poly := func(pts: Array) -> void: path.call(pts); g.close_path()
	# prati con la siepe
	for pr in CNT_PRATI: poly.call(pr[0]); g.fill_style = "#78a64c"; g.fill()
	for i in 180:
		var x := (30100 + PD[0] + R.n() * 122) * M; var y := (25265 + PD[1] + R.n() * 85) * M; var r := 8 + R.n() * 14; var col := "rgba(60,110,40,.25)" if R.n() < .5 else "rgba(170,200,100,.22)"
		for pr in CNT_PRATI:
			if pip(_cm(pr[0]), x, y): blob.call(x, y, r, col, 7); break
	# vialetti
	var VL: Array = P("cantaro.vialetti")
	g.line_cap = 1; g.line_join = 1
	for v in VL: path.call(v[0]); g.stroke_style = "rgba(0,0,0,.14)"; g.line_width = (v[1] + .5) * M; g.stroke()
	for v in VL: path.call(v[0]); g.stroke_style = "#d3c6a6"; g.line_width = v[1] * M; g.stroke()
	for v in VL: path.call(v[0]); g.stroke_style = "rgba(120,100,70,.18)"; g.line_width = 1.2; g.set_line_dash([.6 * M, .6 * M]); g.stroke(); g.set_line_dash([])
	# anfiteatro: gradoni a semicerchio dietro, che salgono verso fuori
	var c: Array = CNT_ANF[0]; var r0: float = CNT_ANF[2]; var r1: float = CNT_ANF[3]; var n: int = CNT_ANF[4]; var a0 := deg_to_rad(CNT_ANF[1]) + PI / 2; var a1 := a0 + PI; var cx: float = c[0] * M; var cy: float = c[1] * M
	g.fill_style = "#cbbd9c"; g.begin_path(); g.arc(cx, cy, r0 * M, 0, TAU); g.fill()
	for k in range(n - 1, -1, -1):
		var ra := (r0 + (r1 - r0) * k / n) * M; var rb := (r0 + (r1 - r0) * (k + 1) / n) * M
		g.begin_path(); g.arc(cx, cy, rb, a0, a1); g.arc(cx, cy, ra, a1, a0, true); g.close_path()
		var l := 150 + k * 18; g.fill_style = Color8(l + 20, l + 10, l - 15); g.fill()
		g.stroke_style = "rgba(40,30,20,.45)"; g.line_width = .25 * M; g.begin_path(); g.arc(cx, cy, ra + .12 * M, a0, a1); g.stroke()
	g.stroke_style = "#8f8470"; g.line_width = .35 * M; g.begin_path(); g.arc(cx, cy, r1 * M, a0, a1); g.stroke()
	for da in [PI / 3, 2 * PI / 3]:
		var a: float = a0 + da; g.stroke_style = "rgba(70,55,40,.5)"; g.line_width = .9 * M; g.set_line_dash([.25 * M, .35 * M])
		g.begin_path(); g.move_to(cx + cos(a) * r0 * M, cy + sin(a) * r0 * M); g.line_to(cx + cos(a) * r1 * M, cy + sin(a) * r1 * M); g.stroke(); g.set_line_dash([])
	# palco rialzato: ombra, piano in legno, bordo
	poly.call(CNT_PALCO_P.map(func(q): return [q[0] + .6, q[1] + .9])); g.fill_style = "rgba(0,0,0,.35)"; g.fill()
	poly.call(CNT_PALCO_P); g.fill_style = "#a88458"; g.fill(); g.stroke_style = "#6d5134"; g.line_width = .3 * M; g.stroke()
	g.save(); poly.call(CNT_PALCO_P); g.clip(); g.stroke_style = "rgba(80,55,30,.35)"; g.line_width = 1.5; var pc: Array = CNT_PALCO[0]; var u := -12.0
	while u <= 12: g.begin_path(); g.move_to((pc[0] - 12) * M, (pc[1] + u) * M); g.line_to((pc[0] + 12) * M, (pc[1] + u) * M); g.stroke(); u += .7
	g.restore()
	# parco giochi: tappeto morbido sotto i giochi, poi i giochi
	for gg in CNT_GIOCHI:
		var t: String = gg[0]; var X: float = gg[1] * M; var Y: float = gg[2] * M
		if t != "panchina": g.fill_style = "#c0744f"; g.begin_path(); g.arc(X, Y, (GIOCO_R[t] + 1) * M, 0, TAU); g.fill()
		g.save(); g.translate(X, Y); g.rotate(deg_to_rad(gg[3])); g.fill_style = "rgba(0,0,0,.25)"
		match t:
			"scivolo":
				g.fill_rect(-1.2 * M + 4, -.4 * M + 5, 2.6 * M, .8 * M); g.fill_style = "#e0b02e"; g.fill_rect(-.4 * M, -.5 * M, 1.8 * M, M); g.fill_style = "#d24b3c"; g.fill_rect(-1.3 * M, -.55 * M, .9 * M, 1.1 * M)
				g.stroke_style = "#7a2a20"; g.line_width = 2
				for k in 4: g.begin_path(); g.move_to(-1.3 * M + k * .25 * M, -.55 * M); g.line_to(-1.3 * M + k * .25 * M, .55 * M); g.stroke()
			"altalena":
				g.stroke_style = "#3b5f8a"; g.line_width = .18 * M; g.begin_path(); g.move_to(-1.6 * M, 0); g.line_to(1.6 * M, 0); g.stroke()
				for sg in [-1, 1]: g.fill_style = "#3b5f8a"; g.fill_rect(sg * 1.6 * M - 3, -.6 * M, 6, 1.2 * M); g.fill_style = "#e0b02e"; g.fill_rect(sg * .7 * M - .25 * M, -.15 * M, .5 * M, .3 * M)
			"giostrina":
				g.fill_style = "#3f8fd0"; g.begin_path(); g.arc(0, 0, 1.1 * M, 0, TAU); g.fill(); g.stroke_style = "#e0b02e"; g.line_width = .15 * M
				for k in 3: var b := k * 2.094; g.begin_path(); g.move_to(0, 0); g.line_to(cos(b) * 1.05 * M, sin(b) * 1.05 * M); g.stroke()
				g.fill_style = "#d24b3c"; g.begin_path(); g.arc(0, 0, .25 * M, 0, TAU); g.fill()
			"molla":
				g.fill_style = "#4caf50"; g.begin_path(); g.ellipse(0, 0, .5 * M, .25 * M, 0, 0, TAU); g.fill(); g.fill_style = "#e0b02e"; g.begin_path(); g.arc(.3 * M, 0, .15 * M, 0, TAU); g.fill()
			_:
				g.fill_rect(-.8 * M + 3, -.25 * M + 4, 1.6 * M, .5 * M); g.fill_style = "#8a5a32"; g.fill_rect(-.8 * M, -.25 * M, 1.6 * M, .5 * M); g.fill_style = "#3a3a3a"; g.fill_rect(-.8 * M, -.32 * M, 1.6 * M, .1 * M)
		g.restore()
	# aiuole con la siepe: bordo verde scuro squadrato, dentro terra e piante
	for i in CNT_AIU.size():
		var a: Array = CNT_AIU[i]
		poly.call(a.map(func(q): return [q[0] + .3, q[1] + .5])); g.fill_style = "rgba(0,0,0,.3)"; g.fill(); poly.call(a); g.fill_style = "#4d3a26"; g.fill()
		var bb := _bbm(a); var nn := mini(160, roundi((bb[2] - bb[0]) * (bb[3] - bb[1]) * .6)); g.save(); poly.call(a); g.clip()
		for j in nn:
			var x: float = (bb[0] + R.n() * (bb[2] - bb[0])) * M; var y: float = (bb[1] + R.n() * (bb[3] - bb[1])) * M; var r := 5 + R.n() * 9; var q := R.n()
			if pip(CNT_BLOCK[i], x, y): blob.call(x, y, r, "#c96b8b" if q < .3 else ("#5f8a3a" if q < .6 else "#456d2c"), 7)
		g.restore()
		poly.call(a); g.stroke_style = "#2f5222"; g.line_width = .9 * M; g.stroke(); g.stroke_style = "rgba(140,190,90,.35)"; g.line_width = .3 * M; g.stroke()
	# siepi dei prati
	g.line_cap = 1
	for w in CNT_HEDGE:
		g.stroke_style = "rgba(0,0,0,.28)"; g.line_width = .9 * M; g.begin_path(); g.move_to(w[0] + 4, w[1] + 6); g.line_to(w[2] + 4, w[3] + 6); g.stroke()
		g.stroke_style = "#2f5222"; g.line_width = .8 * M; g.begin_path(); g.move_to(w[0], w[1]); g.line_to(w[2], w[3]); g.stroke(); g.stroke_style = "rgba(140,190,90,.35)"; g.line_width = .28 * M; g.stroke()
	g.line_cap = 0; g.line_join = 0
	# tavolini con le sedie (gli ombrelloni si disegnano sopra, in cnt_ombrelloni)
	for t in CNT_TAVOLI:
		var mar: bool = t.lo.chi == "Marilena"
		g.save(); g.translate(t.x, t.y); g.rotate(t.a); g.fill_style = "rgba(0,0,0,.25)"; g.fill_rect(-.4 * M + 3, -.4 * M + 4, .8 * M, .8 * M)
		g.fill_style = "#6b6b6b" if mar else "#f0ede4"
		for sg in [-1, 1]: g.fill_rect(sg * .75 * M - .22 * M, -.22 * M, .44 * M, .44 * M)
		g.fill_style = "#d9d4c4" if mar else "#3d3d3d"; g.fill_rect(-.4 * M, -.4 * M, .8 * M, .8 * M); g.restore()
## ombrelloni sopra le persone: trasparenti se ci sei sotto
func osp_draw_top(x: Ctx) -> void:
	super(x)
	if INT or CNT_OMBR.is_empty() or Vector2(player.x - CNT.cx, player.y - CNT.cy).length() > 2500: return
	for o in CNT_OMBR:
		var under: bool = not player.in_car and Vector2(player.x - o.x, player.y - o.y).length() < o.r
		x.global_alpha = .3 if under else .95
		x.fill_style = "rgba(0,0,0,.25)"; x.begin_path(); x.arc(o.x + 8, o.y + 12, o.r, 0, TAU); x.fill()
		for k in 8:
			var a := k * PI / 4; x.fill_style = o.c if k % 2 else "#f5f2ea"; x.begin_path(); x.move_to(o.x, o.y); x.arc(o.x, o.y, o.r, a, a + PI / 4); x.close_path(); x.fill()
		x.fill_style = "#555"; x.begin_path(); x.arc(o.x, o.y, 3, 0, TAU); x.fill()
	x.global_alpha = 1
