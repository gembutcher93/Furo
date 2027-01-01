extends "res://scripts/g/gg_stazione.gd"
## cantareddu.js (0.29): piazza Carlo Alberto, il "Cantareddu" (non il Parco del Cantaro). Le strade sono già in g0 (cantareddu-strade.js).
## Tre livelli (ALTO: la piazza con la mezzaluna, il gazebo e la fioriera; MEZZO: la piazzetta del Bar Italia; BASSO: l'uovo con la fontanella),
## scalinate, viale in salita, rampa del parcheggio sotto la soletta. Muretti e ringhiere fermano chi va a piedi; le macchine non entrano
## nella piazza (RAISED) tranne sul viale e sulla rampa. Il parcheggio sotto (GARAGE) è un interno lungo come la piazza.
## Sostituisce _cantareddu() di g4 e _garage() di g3 (la versione vecchia).

var CT_RS: Array; var CT_RM: Array; var CT_RL := 0.0; var CT_U: Array; var CT_V: Array
var CT_RAMP: Array; var CT_SLAB: Array; var CT_STE: Array; var CT_STS: Array
var CT_LOW: Array; var CT_MID: Array; var CT_WS: Array; var CT_PIZ: Array
var CT_UOVO: Dictionary; var CT_KIOSK: Dictionary; var CT_KDOOR: Array; var CT_GAZ: Dictionary; var CT_FIOR: Dictionary; var CT_FONT: Dictionary; var CT_AIUOLA: Dictionary
var CT_PARA: Array; var CT_PARA_PX: Array; var CT_AREA: Array; var CT := {}
var CT_VIALE: Array; var CT_MEZZ: Array; var CT_TAV: Array; var CT_SQP: Array; var CT_PALETTI: Array; var CT_STRETTA: Array
var CT_OUT := {}; var CT_KOUT := {}
var _ct_cobble = null

func ctW(t: float, v: float) -> Array: return [CT_RS[0] + CT_U[0] * t + CT_V[0] * v, CT_RS[1] + CT_U[1] * t + CT_V[1] * v]
func ctR(x: float, y: float) -> Array:
	var dx: float = x - CT_RS[0]; var dy: float = y - CT_RS[1]; return [dx * CT_U[0] + dy * CT_U[1], dx * CT_V[0] + dy * CT_V[1]]
func ctBox(t0: float, t1: float, v0: float, v1: float) -> Array: return [ctW(t0, v0), ctW(t1, v0), ctW(t1, v1), ctW(t0, v1)]
func ctF(a: Array) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	for q in a: o.append(q[0] * PXM); o.append(q[1] * PXM)
	return o
func ctO(id: String, keys: Array) -> Dictionary:
	var v: Array = P(id); var o := {}
	for i in keys.size(): o[keys[i]] = v[i]
	return o
func ct_on_ramp(x: float, y: float) -> bool:
	var r := ctR(x / PXM, y / PXM); return r[0] > -2 and r[0] < CT_RL + 1 and absf(r[1]) < 3.4
func ct_in(x: float, y: float) -> bool: return not CT.is_empty() and x > CT.bb[0] and x < CT.bb[2] and y > CT.bb[1] and y < CT.bb[3]

func _cantareddu() -> void: pass  # la versione vecchia di g4: ora è tutto qui sotto
func dopo_core() -> void:
	super()
	var RA: Array = P("cantareddu.rampa"); CT_RS = RA[0]; CT_RM = RA[1]; CT_RL = Vector2(CT_RM[0] - CT_RS[0], CT_RM[1] - CT_RS[1]).length()
	CT_U = [(CT_RM[0] - CT_RS[0]) / CT_RL, (CT_RM[1] - CT_RS[1]) / CT_RL]; CT_V = [CT_U[1], -CT_U[0]]
	CT_RAMP = ctBox(0, CT_RL, -3.2, 3.2); CT_SLAB = ctBox(CT_RL - 5, CT_RL + 1.2, -3.9, 3.9)
	CT_STE = ctBox(3, CT_RL + 1.2, 3.4, 6.6); CT_STS = ctBox(CT_RL + 1.2, CT_RL + 4.4, -3.8, 6.6)
	CT_LOW = P("cantareddu.livello_basso"); CT_MID = P("cantareddu.livello_mezzo"); CT_WS = P("cantareddu.scalinata_larga"); CT_PIZ = P("cantareddu.scala_piz_stop")
	CT_UOVO = ctO("cantareddu.uovo", ["x", "y", "rx", "ry", "a"]); CT_KIOSK = ctO("cantareddu.chiosco", ["x", "y", "w", "h"]); CT_KDOOR = P("cantareddu.chiosco_porta")
	CT_GAZ = ctO("cantareddu.gazebo", ["x", "y", "w", "h", "a"]); CT_FIOR = ctO("cantareddu.fioriera", ["x", "y", "r"]); CT_FONT = {x = CT_UOVO.x, y = CT_UOVO.y, r = 1.15}
	CT_AIUOLA = ctO("cantareddu.aiuola", ["x", "y", "w", "h", "a"])
	CT_PARA = P("cantareddu.muretti") + [[ctW(8, -3.3), ctW(CT_RL, -3.3)], [ctW(3, 3.3), ctW(CT_RL, 3.3)], [ctW(7, 6.7), ctW(CT_RL + 4.4, 6.7)], [ctW(CT_RL + 4.5, -.5), ctW(CT_RL + 4.5, 6.7)]]
	CT_AREA = P("cantareddu.area_disegno"); CT = {bb = [CT_AREA[0][0] * PXM, CT_AREA[0][1] * PXM, CT_AREA[1][0] * PXM, CT_AREA[1][1] * PXM], sq = null}
	CT_VIALE = P("cantareddu.viale"); CT_MEZZ = P("cantareddu.mezzaluna"); CT_TAV = P("cantareddu.tavolini_bar_italia"); CT_SQP = P("cantareddu.piazza_punto")
	# le macchine: niente piazza, scale, uovo e piazzetta; sì sul viale (è una strada) e sulla rampa
	var sx: float = CT_SQP[0] * PXM; var sy: float = CT_SQP[1] * PXM
	for f: F in cell(gi(floori(sx / CS), floori(sy / CS))):
		if f.L == 0 and f.t == 13 and pip(f.p, sx, sy): CT.sq = f; break
	if CT.sq: RAISED.append({p = CT.sq.p, bb = CT.sq.bb, allow = ct_on_ramp})
	for z in [CT_LOW, CT_MID, CT_WS, CT_STE, CT_STS, CT_PIZ]:
		var p := ctF(z); RAISED.append({p = p, bb = bb_of(p), allow = func(_x: float, _y: float) -> bool: return false})
	# paletti alla fine di via Eritrea (la strettoia di Canalis): da qui solo a piedi; cordoli alti ai lati della rampa
	CT_PALETTI = P("cantareddu.paletti_via_eritrea"); CT_STRETTA = [P("cantareddu.strettoia"), ctW(1.6, -3.3)]
	car_blk(CT_PALETTI[0], CT_PALETTI[1], 16); car_blk(CT_STRETTA[0], CT_STRETTA[1], 16)
	car_blk(ctW(0, -3.4), ctW(CT_RL, -3.4), 12); car_blk(ctW(0, 3.4), ctW(CT_RL, 3.4), 12)
	for w in CT_PARA:
		CT_PARA_PX.append([w[0][0] * PXM, w[0][1] * PXM, w[1][0] * PXM, w[1][1] * PXM]); MURETTI3D.append(CT_PARA_PX[-1] + [.35, CT_PARA_H, "#a59d8c"])
	add_solid(box_poly(CT_KIOSK.x * PXM, CT_KIOSK.y * PXM, 0, CT_KIOSK.w * PXM / 2, CT_KIOSK.h * PXM / 2)); add_solid(box_poly(CT_FONT.x * PXM, CT_FONT.y * PXM, 0, CT_FONT.r * PXM * .8, CT_FONT.r * PXM * .8), .6)
	add_solid(box_poly(CT_FIOR.x * PXM, CT_FIOR.y * PXM, 0, CT_FIOR.r * PXM * .8, CT_FIOR.r * PXM * .8), .6)
	_ct_alberi()
	DECOR.append({x = (CT_AREA[0][0] + 44) * PXM, y = (CT_AREA[0][1] + 46) * PXM, r = 900, fisso = true, misto = true, lo = ct_paint})
	DECOR.append({x = (CT_AREA[0][0] + 44) * PXM, y = (CT_AREA[0][1] + 46) * PXM, r = 900, solo2d = true, hi = ct_hi, chiave = _ct_stato})
	# Canalis Sport: la porta del negozio sul palazzo nuovo, verso la fine di via Eritrea
	for p in POIS:
		if p.n != "Canalis Sport": continue
		var a: Array = CANALIS_M[1]; var b: Array = CANALIS_M[2]; var mx: float = (a[0] + b[0]) / 2; var my: float = (a[1] + b[1]) / 2; var L := Vector2(b[0] - a[0], b[1] - a[1]).length()
		var nx: float = (b[1] - a[1]) / L; var ny: float = -(b[0] - a[0]) / L
		p.door = {x = (mx + nx * .4) * PXM, y = (my + ny * .4) * PXM, a = atan2(ny, nx)}; p.x = (mx - nx * 3) * PXM; p.y = (my - ny * 3) * PXM; p.erase("int"); break
	var o := ctW(6, 0); CT_OUT = {x = o[0] * PXM, y = o[1] * PXM, a = atan2(-CT_U[1], -CT_U[0])}; CT_KOUT = {x = (CT_KDOOR[0] - 1.4) * PXM, y = CT_KDOOR[1] * PXM, a = PI}

## chi va a piedi: muretti e ringhiere
const CT_PARA_H := .95  # m
func _cel_bit(x: float, y: float) -> int:
	var v := super(x, y)
	return v & 1 if not CT.is_empty() and x > CT.bb[0] - CEL_R and x < CT.bb[2] + CEL_R and y > CT.bb[1] - CEL_R and y < CT.bb[3] + CEL_R else v
func solid_at(x: float, y: float, car := false) -> bool:
	if not car and ct_in(x, y):
		for w in CT_PARA_PX:
			if seg_d2(x, y, w[0], w[1], w[2], w[3]) < 20: SOLID_HARD = true; SOLID_H = CT_PARA_H; return true
	return super(x, y, car)

## alberi: lungo il viale (tutti e due i lati) e i vialetti attorno all'uovo; via quelli che finivano su rampa e scale
func _ct_alberi() -> void:
	var zb: Array = []
	for z in [CT_RAMP, CT_STE, CT_STS, CT_WS, CT_PIZ, CT_SLAB]: zb.append(ctF(z))
	var LOWF := ctF(CT_LOW); var MIDF := ctF(CT_MID)
	var busy := func(x: float, y: float) -> bool:
		for p in zb:
			if pip(p, x * PXM, y * PXM): return true
		return false
	for k in REALT:
		var L: Array = REALT[k]
		for i in range(L.size() - 1, -1, -1):
			var x: float = L[i][0] / PXM; var y: float = L[i][1] / PXM
			if ct_in(L[i][0], L[i][1]) and (busy.call(x, y) or pip(LOWF, L[i][0], L[i][1]) or pip(MIDF, L[i][0], L[i][1])): L.remove_at(i)
	var VL := CT_VIALE.slice(0, 6)
	for i in range(1, VL.size()):
		var ax: float = VL[i - 1][0]; var ay: float = VL[i - 1][1]; var bx: float = VL[i][0]; var by: float = VL[i][1]
		var L := Vector2(bx - ax, by - ay).length(); var ux := (bx - ax) / L; var uy := (by - ay) / L
		var s := 4.0
		while s < L:
			for sd: int in [-1, 1]:
				var x := ax + ux * s - uy * sd * 4.6; var y := ay + uy * s + ux * sd * 4.6
				if busy.call(x, y) or solid_at(x * PXM, y * PXM) or (on_drive_road_at(x * PXM, y * PXM) and not pip(LOWF, x * PXM, y * PXM)): continue
				if pip(LOWF, x * PXM, y * PXM) or pip(MIDF, x * PXM, y * PXM): continue
				_add_tree(x * PXM, y * PXM, 24 + h2(int(i * 7 + s), sd + 3) * 10)
			s += 10
	var a := .3
	while a < 6.28:
		var x: float = CT_UOVO.x + cos(a) * 7.4; var y: float = CT_UOVO.y + sin(a) * 6.1
		if pip(LOWF, x * PXM, y * PXM) and not busy.call(x, y) and Vector2(x - CT_KIOSK.x, y - CT_KIOSK.y).length() > 3.5: _add_tree(x * PXM, y * PXM, 20 + h2(int(a * 10), 5) * 8)
		a += 1.05

# ------------------------------------------------------------------ disegno fisso (ctPaint)
func _ctM(v: float) -> float: return v * PXM
func _ct_path(g: Ctx, a: Array) -> void:
	g.begin_path()
	for i in a.size():
		if i: g.line_to(a[i][0] * PXM, a[i][1] * PXM)
		else: g.move_to(a[i][0] * PXM, a[i][1] * PXM)
	g.close_path()
func _ct_pathF(g: Ctx, p: PackedFloat32Array) -> void:
	g.begin_path()
	for i in range(0, p.size(), 2):
		if i: g.line_to(p[i], p[i + 1])
		else: g.move_to(p[i], p[i + 1])
	g.close_path()
## stroke spesso con gradiente o motivo: Ctx li sa solo riempire, quindi il contorno diventa un poligono (giunti e terminali tondi)
func _ct_fat(g: Ctx, pts: Array, w: float, style: Variant) -> void:
	var l := PackedVector2Array()
	for q in pts: l.append(Vector2(q[0] * PXM, q[1] * PXM))
	var polys := Geometry2D.offset_polyline(l, w / 2, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND)
	if polys.is_empty(): return
	var verso := Geometry2D.is_polygon_clockwise(polys[0]); g.fill_style = style
	for q in polys:
		if Geometry2D.is_polygon_clockwise(q) == verso: g.fill_path(q)
## lastricato a lastre lungo l'asse della piazza. Disegna solo le lastre vicine al riquadro del ritaglio (le altre il ritaglio le butterebbe),
## ma consuma R come il web, così i colori restano gli stessi
func _ct_pave(g: Ctx, set_path: Callable, clip_bb: Rect2, R: Rnd, base: String, dark: String, sz: float) -> void:
	var B: Array = CT.bb; var AX := atan2(.743, .669)
	g.save(); set_path.call(); g.clip(); g.fill_style = base; g.fill_rect(B[0], B[1], B[2] - B[0], B[3] - B[1])
	var ox := _ctM(CT_AREA[0][0] + 44); var oy := _ctM(CT_AREA[0][1] + 44); g.translate(ox, oy); g.rotate(AX)
	var T := Transform2D(AX, Vector2(ox, oy)); var bb := clip_bb.grow(sz * 2)
	var y := -700.0
	while y < 700:
		var x := -700 + fmod(y / sz, 2.0) * sz / 2
		while x < 700:
			var c := Ctx.shade(base, (R.n() - .5) * .14)
			if bb.has_point(T * Vector2(x + sz * .8, y + sz / 2)): g.fill_style = c; g.fill_rect(x + .8, y + .8, sz * 1.6 - 1.6, sz - 1.6)
			x += sz * 1.6
		y += sz
	g.stroke_style = dark; g.line_width = .8; y = -700.0
	var Ti := T.affine_inverse(); var lo := 1e9; var hi := -1e9
	for v in [bb.position, bb.end, Vector2(bb.position.x, bb.end.y), Vector2(bb.end.x, bb.position.y)]: var q: Vector2 = Ti * v; lo = minf(lo, q.y); hi = maxf(hi, q.y)
	while y < 700:
		if y > lo and y < hi: g.begin_path(); g.move_to(-700, y); g.line_to(700, y); g.stroke()
		y += sz
	g.restore()
func _ct_bbA(a: Array) -> Rect2:
	var r := Rect2(a[0][0] * PXM, a[0][1] * PXM, 0, 0)
	for q in a: r = r.expand(Vector2(q[0] * PXM, q[1] * PXM))
	return r
func _ct_bbF(p: PackedFloat32Array) -> Rect2:
	var r := Rect2(p[0], p[1], 0, 0)
	for i in range(0, p.size(), 2): r = r.expand(Vector2(p[i], p[i + 1]))
	return r
func ct_paint(g: Ctx) -> void:
	var R := Rnd.new(41)
	if CT.sq:
		var sqp: PackedFloat32Array = CT.sq.p
		_ct_pave(g, func() -> void: _ct_pathF(g, sqp), _ct_bbF(sqp), R, "#d6cfc2", "rgba(110,100,85,.25)", 16)
		# la mezzaluna in fondo a sud-est: archi concentrici di pietra scura
		g.save(); _ct_pathF(g, sqp); g.clip(); g.stroke_style = "rgba(120,105,90,.45)"; var r := 40
		while r < 330:
			g.line_width = 3 if r % 68 else 6; g.begin_path(); g.arc(_ctM(CT_MEZZ[0]), _ctM(CT_MEZZ[1]), r, PI * .9, PI * 1.75); g.stroke(); r += 34
		g.stroke_style = "rgba(255,255,255,.18)"; g.line_width = 2; r = 57
		while r < 330:
			g.begin_path(); g.arc(_ctM(CT_MEZZ[0]), _ctM(CT_MEZZ[1]), r, PI * .9, PI * 1.75); g.stroke(); r += 68
		g.restore()
	# ---- il viale in salita: selciato, più scuro in basso (nord-ovest), ombra del pendio sul lato della piazza ----
	var VL := CT_VIALE
	var vpath := func() -> void:
		g.begin_path()
		for i in VL.size():
			if i: g.line_to(_ctM(VL[i][0]), _ctM(VL[i][1]))
			else: g.move_to(_ctM(VL[i][0]), _ctM(VL[i][1]))
	g.line_cap = 1; g.join("round"); g.stroke_style = "#8f877a"; g.line_width = _ctM(7.2); vpath.call(); g.stroke(); g.save(); g.line_width = _ctM(6.6); g.stroke_style = "#a39a8b"; vpath.call(); g.stroke()
	if _ct_cobble == null:
		var t := Tela.nuova(tele, 24, 24, false)
		t.dipingi(func(cg: Ctx) -> void:
			cg.fill_style = "#a39a8b"; cg.fill_rect(0, 0, 24, 24)
			for i in 4:
				for j in 4:
					cg.fill_style = Ctx.shade("#a39a8b", (((i * 7 + j * 3) % 5) - 2) * .05); cg.begin_path(); cg.ellipse(3 + i * 6 + (j % 2) * 3, 3 + j * 6, 2.6, 2.3, 0, 0, 6.283); cg.fill()
					cg.stroke_style = "rgba(60,50,40,.35)"; cg.line_width = .6; cg.stroke())
		_ct_cobble = Ctx.pattern(t.get_texture())
	_ct_fat(g, VL, _ctM(6.4), _ct_cobble)
	var sl := Ctx.linear(_ctM(VL[0][0]), _ctM(VL[0][1]), _ctM(VL[5][0]), _ctM(VL[5][1])); sl.add_color_stop(0, "rgba(20,15,10,.42)"); sl.add_color_stop(.55, "rgba(20,15,10,.15)"); sl.add_color_stop(1, "rgba(255,250,235,.12)")
	_ct_fat(g, VL, _ctM(6.6), sl)
	# gradini del pendio: righe chiare di traverso
	g.stroke_style = "rgba(255,255,255,.14)"; g.line_width = 1.2
	for i in range(1, VL.size()):
		var ax: float = VL[i - 1][0]; var ay: float = VL[i - 1][1]; var bx: float = VL[i][0]; var by: float = VL[i][1]
		var L := Vector2(bx - ax, by - ay).length(); var ux := (bx - ax) / L; var uy := (by - ay) / L
		var s := 0.0
		while s < L:
			var x := ax + ux * s; var y := ay + uy * s; g.begin_path(); g.move_to(_ctM(x - uy * 3.1), _ctM(y + ux * 3.1)); g.line_to(_ctM(x + uy * 3.1), _ctM(y - ux * 3.1)); g.stroke(); s += 2.4
	g.restore()
	# ---- livello di mezzo: la piazzetta del Bar Italia (cotto a spina), l'aiuola, i tavolini ----
	_ct_pave(g, func() -> void: _ct_path(g, CT_MID), _ct_bbA(CT_MID), R, "#c9a48a", "rgba(90,50,30,.3)", 9); g.fill_style = "rgba(20,25,40,.07)"; _ct_path(g, CT_MID); g.fill()
	var A := CT_AIUOLA; var aw := _ctM(A.w); var ah := _ctM(A.h)
	g.save(); g.translate(_ctM(A.x), _ctM(A.y)); g.rotate(A.a); g.fill_style = "rgba(0,0,0,.25)"; rrc_g(g, -aw / 2 + 3, -ah / 2 + 4, aw, ah, 8)
	g.fill_style = "#9a958a"; rrc_g(g, -aw / 2, -ah / 2, aw, ah, 8); g.fill_style = "#5f8f3c"; rrc_g(g, -aw / 2 + 3, -ah / 2 + 3, aw - 6, ah - 6, 6)
	for i in 9:
		g.fill_style = "#3f7a34" if i % 3 else "#e8c3e8"; g.begin_path(); g.arc(-_ctM(1.6) + i * _ctM(.4), (-1 if i % 2 else 1) * _ctM(.35), _ctM(.35), 0, 6.283); g.fill()
	g.restore()
	for q in CT_TAV if not senza_ogg else []:
		var x: float = q[0]; var y: float = q[1]
		g.fill_style = "rgba(0,0,0,.25)"; g.begin_path(); g.arc(_ctM(x) + 3, _ctM(y) + 4, _ctM(.75), 0, 6.283); g.fill()
		for k in 3:
			var a := k * 2.1 + .3; m_chair(g, _ctM(x + cos(a) * 1.15), _ctM(y + sin(a) * 1.15), a + PI, "#2f5a8a")
		m_disc(g, _ctM(x), _ctM(y), _ctM(.7), "#e8e4da")
	# ---- livello basso: porfido scuro, l'uovo con la fontanella, i vialetti ----
	_ct_pave(g, func() -> void: _ct_path(g, CT_LOW), _ct_bbA(CT_LOW), R, "#8c867d", "rgba(40,35,30,.35)", 7)
	var U := CT_UOVO
	g.save(); _ct_path(g, CT_LOW); g.clip(); g.translate(_ctM(U.x), _ctM(U.y)); g.rotate(U.a)
	g.stroke_style = "#bfb3a0"; g.line_width = _ctM(1.6); g.begin_path(); g.ellipse(0, 0, _ctM(U.rx + 1.6), _ctM(U.ry + 1.6), 0, 0, 6.283); g.stroke()
	g.fill_style = "#d8cdb8"; g.begin_path(); g.ellipse(0, 0, _ctM(U.rx), _ctM(U.ry), 0, 0, 6.283); g.fill()
	g.stroke_style = "rgba(120,100,80,.5)"; g.line_width = 1.5; var a := 0.0
	while a < 6.28:
		g.begin_path(); g.move_to(cos(a) * _ctM(1.6), sin(a) * _ctM(1.6)); g.line_to(cos(a) * _ctM(U.rx), sin(a) * _ctM(U.ry)); g.stroke(); a += .393
	for k: float in [.45, .75]:
		g.begin_path(); g.ellipse(0, 0, _ctM(U.rx * k), _ctM(U.ry * k), 0, 0, 6.283); g.stroke()
	g.stroke_style = "#8a7a66"; g.line_width = 3; g.begin_path(); g.ellipse(0, 0, _ctM(U.rx), _ctM(U.ry), 0, 0, 6.283); g.stroke(); g.restore()
	var fx := _ctM(CT_FONT.x); var fy := _ctM(CT_FONT.y); var fr := _ctM(CT_FONT.r)
	g.fill_style = "rgba(0,0,0,.3)"; g.circle(fx + 3, fy + 4, fr + 3); g.fill_style = "#b9ad94"; g.circle(fx, fy, fr + 3)
	g.fill_style = "#3f7fa6"; g.circle(fx, fy, fr); g.fill_style = "rgba(255,255,255,.3)"; g.circle(fx - fr * .3, fy - fr * .3, fr * .35); g.fill_style = "#8a8f96"; g.circle(fx, fy, 2.5)
	# ---- scale: la scalinata larga, quella del Piz Stop, quella che gira attorno alla rampa (scendono verso "d") ----
	var stairs := func(z: Array, dx: float, dy: float, step: float) -> void:
		g.save(); _ct_path(g, z); g.clip(); g.fill_style = "#cfc4ad"; g.fill(); var lo := 1e9; var hi := -1e9
		for q in z:
			var s0: float = q[0] * dx + q[1] * dy; lo = minf(lo, s0); hi = maxf(hi, s0)
		var s := lo
		while s < hi:
			var k := (s - lo) / (hi - lo); var cx := dx * s; var cy := dy * s
			g.stroke_style = Color(70 / 255.0, 55 / 255.0, 40 / 255.0, .25 + .35 * k); g.line_width = 2; g.begin_path(); g.move_to(_ctM(cx - dy * 80), _ctM(cy + dx * 80)); g.line_to(_ctM(cx + dy * 80), _ctM(cy - dx * 80)); g.stroke()
			g.fill_style = Color(0, 0, 0, .18 * k); g.begin_path(); g.move_to(_ctM(cx - dy * 80), _ctM(cy + dx * 80)); g.line_to(_ctM(cx + dy * 80), _ctM(cy - dx * 80))
			g.line_to(_ctM(cx + dy * 80 + dx * step), _ctM(cy - dx * 80 + dy * step)); g.line_to(_ctM(cx - dy * 80 + dx * step), _ctM(cy + dx * 80 + dy * step)); g.fill()
			s += step
		g.restore(); g.stroke_style = "rgba(0,0,0,.35)"; g.line_width = 2; _ct_path(g, z); g.stroke()
	stairs.call(CT_WS, -.625, -.78, .55); stairs.call(CT_PIZ, .333, -.943, .5); stairs.call(CT_STE, CT_U[0], CT_U[1], .55); stairs.call(CT_STS, -CT_V[0], -CT_V[1], .55)
	# ---- la rampa: asfalto che scende al buio, cordoli, frecce ----
	var ra := ctW(0, 0); var rb := ctW(CT_RL, 0); var gr := Ctx.linear(_ctM(ra[0]), _ctM(ra[1]), _ctM(rb[0]), _ctM(rb[1])); gr.add_color_stop(0, "#4a4c51"); gr.add_color_stop(.6, "#2b2c30"); gr.add_color_stop(1, "#0e0e10")
	g.fill_style = gr; _ct_path(g, CT_RAMP); g.fill(); g.stroke_style = "#b9b3a6"; g.line_width = _ctM(.35); g.stroke(); g.fill_style = "rgba(255,255,255,.55)"
	for t: float in [5, 12]:
		var w := ctW(t, 0); g.save(); g.translate(_ctM(w[0]), _ctM(w[1])); g.rotate(atan2(CT_U[1], CT_U[0])); g.begin_path(); g.move_to(_ctM(1.6), 0); g.line_to(-_ctM(.4), -_ctM(.9)); g.line_to(-_ctM(.4), -_ctM(.35)); g.line_to(-_ctM(1.6), -_ctM(.35))
		g.line_to(-_ctM(1.6), _ctM(.35)); g.line_to(-_ctM(.4), _ctM(.35)); g.line_to(-_ctM(.4), _ctM(.9)); g.close_path(); g.fill(); g.restore()
	var v := -3.2
	while v < 3.2:
		var w := ctW(.2, v); g.fill_style = "#1b1b1e" if int((v + 3.2) / .8) % 2 else "#e8c13a"; g.circle(_ctM(w[0]), _ctM(w[1]), _ctM(.28)); v += .8
	# ---- muretti e ringhiere, con l'ombra verso il basso ----
	g.line_cap = 0
	for q in CT_PARA if not senza_ogg else []:
		var pa: Array = q[0]; var pb: Array = q[1]
		g.stroke_style = "rgba(0,0,0,.32)"; g.line_width = _ctM(.7); g.begin_path(); g.move_to(_ctM(pa[0]) + 4, _ctM(pa[1]) + 5); g.line_to(_ctM(pb[0]) + 4, _ctM(pb[1]) + 5); g.stroke()
		g.stroke_style = "#8d8578"; g.line_width = _ctM(.45); g.begin_path(); g.move_to(_ctM(pa[0]), _ctM(pa[1])); g.line_to(_ctM(pb[0]), _ctM(pb[1])); g.stroke()
		g.stroke_style = "#d9d0bd"; g.line_width = _ctM(.2); g.begin_path(); g.move_to(_ctM(pa[0]), _ctM(pa[1])); g.line_to(_ctM(pb[0]), _ctM(pb[1])); g.stroke()
		g.fill_style = "#5a5f66"; var L := Vector2(pb[0] - pa[0], pb[1] - pa[1]).length(); var s := 0.0
		while s <= L:
			g.fill_rect(_ctM(pa[0] + (pb[0] - pa[0]) * s / L) - 1.5, _ctM(pa[1] + (pb[1] - pa[1]) * s / L) - 1.5, 3, 3); s += 1.6
	# il basso è più in ombra
	g.fill_style = "rgba(15,20,35,.2)"; _ct_path(g, CT_LOW); g.fill()
	if senza_ogg: return
	# ---- la fioriera tonda in cima alla scalinata, il pavimento del gazebo coi tavolini ----
	var x := _ctM(CT_FIOR.x); var y := _ctM(CT_FIOR.y); var r := _ctM(CT_FIOR.r)
	g.fill_style = "rgba(0,0,0,.3)"; g.circle(x + 4, y + 5, r); g.fill_style = "#c9c0ad"; g.circle(x, y, r); g.fill_style = "#6b5a3a"; g.circle(x, y, r - 5)
	for i in 14:
		var aa := i * .45; var rr := (i % 3) * 5; g.fill_style = "#4f8f3c" if i % 4 else "#d9a441"; g.circle(x + cos(aa) * rr, y + sin(aa) * rr, 5)
	g.save(); g.translate(_ctM(CT_GAZ.x), _ctM(CT_GAZ.y)); g.rotate(CT_GAZ.a); var W2 := _ctM(CT_GAZ.w / 2); var H2 := _ctM(CT_GAZ.h / 2)
	g.fill_style = "#8a6a48"; g.fill_rect(-W2, -H2, 2 * W2, 2 * H2); g.stroke_style = "rgba(0,0,0,.25)"; g.line_width = 1
	var gx := -W2
	while gx < W2:
		g.begin_path(); g.move_to(gx, -H2); g.line_to(gx, H2); g.stroke(); gx += 5
	for q in [[-.3, -.3], [.3, -.3], [-.3, .3], [.3, .3]]:
		var tx: float = q[0] * 2 * W2; var ty: float = q[1] * 2 * H2
		for k in 2: m_chair(g, tx + (7 if k else -7), ty, PI if k else 0.0, "#6b4a33")
		m_disc(g, tx, ty, 5, "#cfc6b4")
	g.restore()
	# ---- i paletti di Canalis ----
	for q in [CT_PALETTI, CT_STRETTA]:
		var pa: Array = q[0]; var pb: Array = q[1]
		for k in 6:
			var px := _ctM(pa[0] + (pb[0] - pa[0]) * k / 5.0); var py := _ctM(pa[1] + (pb[1] - pa[1]) * k / 5.0)
			g.fill_style = "rgba(0,0,0,.3)"; g.circle(px + 2, py + 3, 3); g.fill_style = "#3a3d42"; g.circle(px, py, 3); g.fill_style = "#e8e4da"; g.circle(px, py, 1.2)

# ------------------------------------------------------------------ sopra (a ogni fotogramma)
func _ct_stato() -> Array:  # 0.13.3: cambia quando passi sotto la soletta della rampa o il gazebo
	var o: E = player.in_car if player.in_car else player
	return [ct_on_ramp(o.x, o.y) and ctR(o.x / PXM, o.y / PXM)[0] > CT_RL - 6, Vector2(o.x - _ctM(CT_GAZ.x), o.y - _ctM(CT_GAZ.y)).length() < _ctM(4)]
func _ct_zampillo(x: Ctx) -> void:
	var fx := _ctM(CT_FONT.x); var fy := _ctM(CT_FONT.y); var h := 6 + 2 * sin(time * 3); x.stroke_style = "rgba(225,242,255,.8)"; x.line_width = 1.4
	x.begin_path(); x.move_to(fx, fy); x.quadratic_curve_to(fx + 2, fy - h, fx + 4, fy - 1); x.move_to(fx, fy); x.quadratic_curve_to(fx - 2, fy - h, fx - 4, fy - 1); x.stroke()
func ct_hi(x: Ctx) -> void:
	var o: E = player.in_car if player.in_car else player
	# la soletta sopra l'imbocco della rampa: ci si passa sotto
	var under: bool = ct_on_ramp(o.x, o.y) and ctR(o.x / PXM, o.y / PXM)[0] > CT_RL - 6
	x.save(); x.global_alpha = .45 if under else 1.0; x.fill_style = "rgba(0,0,0,.35)"; x.translate(4, 6); _ct_path(x, CT_SLAB); x.fill(); x.translate(-4, -6)
	x.fill_style = "#a8a59d"; _ct_path(x, CT_SLAB); x.fill(); x.stroke_style = "#6f6c66"; x.line_width = 2; x.stroke()
	var sw := ctW(CT_RL - 5, 0); x.fill_style = "rgba(255,255,255,.12)"; x.circle(_ctM(sw[0]), _ctM(sw[1]), 3); x.restore()
	# la P blu dell'ingresso, sulla soletta e sul palo in cima alla rampa
	for q in [[CT_RL - 4.4, 0, 1], [1, 4.8, .8]]:
		var w := ctW(q[0], q[1]); var s: float = q[2]; x.save(); x.translate(_ctM(w[0]), _ctM(w[1])); x.scale(s, s); x.fill_style = "rgba(0,0,0,.3)"; x.fill_rect(-9, -7, 24, 24); x.fill_style = "#1e5bd0"; x.fill_rect(-12, -12, 24, 24)
		x.stroke_style = "#fff"; x.line_width = 2; x.stroke_rect(-10.5, -10.5, 21, 21); x.fill_style = "#fff"; x.font("900 18px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_text("P", 0, 1); x.restore()
	if suolo_fermo() or Vector2(o.x - _ctM(CT_RS[0]), o.y - _ctM(CT_RS[1])).length() < 500:
		var w := ctW(1, 4.8); x.font("800 8px Rubik, sans-serif"); x.line_width = 3; x.stroke_style = "rgba(0,0,0,.8)"; x.text_align = 1; x.text_baseline = 1
		x.stroke_text("PARCHEGGIO", _ctM(w[0]), _ctM(w[1]) + 16); x.fill_style = "#fff"; x.fill_text("PARCHEGGIO", _ctM(w[0]), _ctM(w[1]) + 16)
	# il chiosco delle scale pedonali del parcheggio
	x.save(); x.translate(_ctM(CT_KIOSK.x), _ctM(CT_KIOSK.y)); var kw := _ctM(CT_KIOSK.w); var kh := _ctM(CT_KIOSK.h)
	x.fill_style = "rgba(0,0,0,.3)"; x.fill_rect(-kw / 2 + 4, -kh / 2 + 5, kw, kh); x.fill_style = "#8f969e"; x.fill_rect(-kw / 2, -kh / 2, kw, kh)
	x.fill_style = "#6f757c"; x.fill_rect(-kw / 2 + 2, -kh / 2 + 2, kw - 4, kh - 4); x.fill_style = "rgba(170,215,235,.8)"; x.fill_rect(-kw / 2, -kh / 2 + 4, 3, kh - 8); x.fill_style = "#1e5bd0"; x.fill_rect(-6, -6, 12, 12)
	x.fill_style = "#fff"; x.font("900 10px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_text("P", 0, 1); x.restore()
	# il tetto del gazebo: trasparente quando ci sei sotto
	var inG := Vector2(o.x - _ctM(CT_GAZ.x), o.y - _ctM(CT_GAZ.y)).length() < _ctM(4)
	x.save(); x.translate(_ctM(CT_GAZ.x), _ctM(CT_GAZ.y)); x.rotate(CT_GAZ.a); x.global_alpha = .3 if inG else 1.0; var W2 := _ctM(CT_GAZ.w / 2 + .4); var H2 := _ctM(CT_GAZ.h / 2 + .4)
	x.fill_style = "rgba(0,0,0,.3)"; x.fill_rect(-W2 + 6, -H2 + 8, 2 * W2, 2 * H2)
	x.fill_style = "#6b4a33"; x.begin_path(); x.move_to(-W2, -H2); x.line_to(W2, -H2); x.line_to(W2 - H2 * .6, 0); x.line_to(W2, H2); x.line_to(-W2, H2); x.line_to(-W2 + H2 * .6, 0); x.close_path(); x.fill()
	x.fill_style = "#8a5f3e"; x.begin_path(); x.move_to(-W2, -H2); x.line_to(W2, -H2); x.line_to(W2 - H2 * .6, 0); x.line_to(-W2 + H2 * .6, 0); x.close_path(); x.fill()
	x.stroke_style = "#4a3020"; x.line_width = 1.5; x.begin_path(); x.move_to(-W2 + H2 * .6, 0); x.line_to(W2 - H2 * .6, 0); x.stroke(); x.restore()
	# la fontanella dell'uovo: zampillo
	if not suolo_fermo(): _ct_zampillo(x)
	# insegna di Canalis Sport sul palazzo nuovo
	var a: Array = CANALIS_M[1]; var b: Array = CANALIS_M[2]; x.save(); x.translate(_ctM((a[0] + b[0]) / 2), _ctM((a[1] + b[1]) / 2)); x.rotate(atan2(b[1] - a[1], b[0] - a[0])); x.translate(0, -9)
	x.fill_style = "rgba(0,0,0,.35)"; x.fill_rect(-27, -3, 56, 12); x.fill_style = "#1d1d1f"; x.fill_rect(-28, -6, 56, 12); x.stroke_style = "#e8473b"; x.line_width = 1; x.stroke_rect(-27, -5, 54, 10)
	x.fill_style = "#fff"; x.font("800 6.5px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_text("CANALIS SPORT", 0, .4); x.restore()

# ------------------------------------------------------------------ il parcheggio sotterraneo (interno; 10 unità = 1 m)
## Lungo come la piazza e arrotondato in fondo. Tre corsie: quella centrale per girare, le due laterali coi posti, i pilastri in mezzo.
## Si entra in macchina dalla rampa (porta in basso a sinistra) o a piedi dalle scale del chiosco (in alto, posto lasciato libero).
func _garage() -> void:
	GARAGE = {name = "Parcheggio Cantareddu", garage = true, w = 885.0, h = 250.0, floors = [], walls = [], solids = [], chairs = [], npcs = [], svc = [], cars = [], stalls = [],
		door = {x = 80.0, w = 72.0}, spawn = [80, 215], ped = {x = 206.0, y = 20.0}, pedSpawn = [206, 100]}
	var G_: Dictionary = GARAGE; var poly: Array = [Vector2(0, 0), Vector2(760, 0)]
	for a in range(-80, 81, 10):
		var r := a * PI / 180; poly.append(Vector2(760 + 125 * cos(r), 125 + 125 * sin(r)))
	poly.append(Vector2(760, 250)); poly.append(Vector2(0, 250)); G_.poly = poly; G_.polyF = _flatv(poly)
	var n := 1; var x := 40
	while x <= 735:
		if not (x > 180 and x < 232): G_.stalls.append({x = x, y = 38, a = -PI / 2, n = n}); n += 1
		x += 26
	x = 150
	while x <= 735:
		G_.stalls.append({x = x, y = 214, a = PI / 2, n = n}); n += 1; x += 26
	x = 99
	while x <= 740:
		for y in [72, 178]:
			if not (y > 100 and x < 130): G_.solids.append({r = [x - 5, y - 5, 10, 10], k = "pilastro"})
		x += 78
	var R := Rnd.new(173)
	for s in G_.stalls:
		if R.n() < .55:
			var c := make_car(s.x, s.y, s.a, ""); c.model = pick(["panda", "berlina", "panda", "pickup", "berlina"]); G_.cars.append(c)
func paint_garage(g: Ctx, G_: Dictionary) -> void:
	var R := Rnd.new(77); var w: float = G_.w; var h: float = G_.h; var PV := PackedVector2Array(G_.poly)
	g.fill_style = "#08080a"; g.fill_rect(-4000, -4000, w + 8000, h + 8000)
	g.save(); g.begin_path(); g.path(PV, true); g.clip()
	g.fill_style = "#3a3b40"; g.fill_rect(0, 0, w, h)
	for i in 900:
		g.fill_style = "rgba(0,0,0,.14)" if R.n() < .5 else "rgba(255,255,255,.04)"
		var ex := R.n() * w; var ey := R.n() * h; var rx := 2 + R.n() * 9; var ry := 1 + R.n() * 4; var rot := R.n() * 3
		g.begin_path(); g.ellipse(ex, ey, rx, ry, rot, 0, 6.283); g.fill()
	# corsia centrale più chiara, frecce dei due sensi
	g.fill_style = "rgba(255,255,255,.04)"; g.fill_rect(0, 78, w, 94); g.stroke_style = "rgba(240,200,60,.5)"; g.line_width = 2; g.set_line_dash([14, 10]); g.begin_path(); g.move_to(130, 125); g.line_to(745, 125); g.stroke(); g.set_line_dash([])
	g.fill_style = "rgba(240,240,235,.45)"
	for q in [[300, 100, 0], [560, 100, 0], [300, 150, PI], [560, 150, PI], [80, 150, -PI / 2]]:
		g.save(); g.translate(q[0], q[1]); g.rotate(q[2]); g.begin_path(); g.move_to(12, 0); g.line_to(-2, -7); g.line_to(-2, -3); g.line_to(-14, -3); g.line_to(-14, 3); g.line_to(-2, 3); g.line_to(-2, 7); g.close_path(); g.fill(); g.restore()
	# posti: righe bianche e numeri
	g.stroke_style = "rgba(240,240,235,.6)"; g.line_width = 1.2; g.font("700 9px Rubik, sans-serif"); g.text_align = 1; g.text_baseline = 1
	for s in G_.stalls:
		var up: bool = s.a < 0; var y0 := 8 if up else 186; var y1 := 66 if up else 244
		g.begin_path(); g.move_to(s.x - 13, y0); g.line_to(s.x - 13, y1); g.move_to(s.x + 13, y0); g.line_to(s.x + 13, y1); g.stroke()
		g.fill_style = "rgba(240,240,235,.55)"; g.fill_text(str(s.n), s.x, 62 if up else 190)
	# scale pedonali (in alto, verso l'uovo)
	g.fill_style = "#6f6c66"; g.fill_rect(184, 6, 44, 46); var y := 8
	while y < 50:
		g.fill_style = Color(0, 0, 0, .1 + (50 - y) / 50.0 * .3); g.fill_rect(184, y, 44, 2); y += 5
	g.fill_style = "#7be38f"; g.fill_rect(188, 54, 36, 3); g.fill_style = "rgba(255,255,255,.8)"; g.font("700 7px Rubik, sans-serif"); g.fill_text("↑ SCALE · USCITA A PIEDI", 206, 64)
	# pilastri
	for o in G_.solids:
		var r: Array = o.r; g.fill_style = "rgba(0,0,0,.45)"; g.fill_rect(r[0] + 3, r[1] + 4, r[2], r[3]); g.fill_style = "#8d8a84"; g.fill_rect(r[0], r[1], r[2], r[3]); g.fill_style = "#e8c13a"; g.fill_rect(r[0], r[1] + r[3] - 3, r[2], 3)
		g.fill_style = "#1b1b1e"; var k := 0
		while k < r[2]:
			g.fill_rect(r[0] + k, r[1] + r[3] - 3, 2, 3); k += 4
	# la P grande vicino all'ingresso e la rampa che sale verso la luce
	g.font("900 34px Rubik, sans-serif"); g.fill_style = "rgba(60,120,220,.35)"; g.fill_text("P", 80, 110)
	var d: Dictionary = G_.door; var lg := Ctx.linear(0, h, 0, h - 70); lg.add_color_stop(0, "rgba(255,240,200,.3)"); lg.add_color_stop(1, "rgba(255,240,200,0)"); g.fill_style = lg; g.fill_rect(d.x - d.w / 2, h - 70, d.w, 70)
	g.fill_style = "#e8c13a"; var xx: float = d.x - d.w / 2
	while xx < d.x + d.w / 2:
		g.fill_rect(xx, h - 6, 6, 4); xx += 12
	g.restore()
	# muri di cemento spessi
	g.save(); g.begin_path(); g.path(PV, true); g.clip(); _band(g, G_.poly, 16, "#5f5f63"); _band(g, G_.poly, 11, "#77777a"); g.restore()
	g.stroke_style = "#1d1d20"; g.line_width = 2; g.join("round"); g.begin_path(); g.path(PV, true); g.stroke(); g.join("miter")
	g.fill_style = "#08080a"; g.fill_rect(d.x - d.w / 2, h - 8, d.w, 8 + 14)
func _int_a(x: Ctx, I: Dictionary) -> void:
	if I == GARAGE and not I.get("_item"):
		var it := Ctx.nuovo_item(); var c := Ctx.new(it); c.oversample = xi.oversample; paint_garage(c, I); c.flush(); I._item = it; I._ctx = c
	super(x, I)
func _int_b(x: Ctx, I: Dictionary) -> void:
	if I == GARAGE: return
	super(x, I)
## ogni tanto un neon sfarfalla: le luci si disegnano a ogni fotogramma
func draw_garage(x: Ctx, I: Dictionary) -> void:
	x.composite("lighter"); var lx := 60
	while lx < 760:
		for y: int in [38, 125, 214]:
			var fl := ((1.0 if sin(time * 23 + lx) > .2 else .25) if (lx * 7 + y) % 9 == 0 else 1.0)
			var gr := Ctx.radial(lx, y, 2, lx, y, 70); gr.add_color_stop(0, Color(200 / 255.0, 230 / 255.0, 1, .16 * fl)); gr.add_color_stop(1, "rgba(200,230,255,0)")
			x.fill_style = gr; x.fill_rect(lx - 70, y - 70, 140, 140); x.fill_style = Color(230 / 255.0, 245 / 255.0, 1, .8 * fl); x.fill_rect(lx - 16, y - 1.5, 32, 3)
		lx += 100
	x.composite("source-over"); x.font("700 9px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 0; x.fill_style = "rgba(255,255,255,.7)"; x.fill_text("↓ USCITA", I.door.x, I.h - 18)
func enter_garage_ct(ped: bool) -> void:
	var G_: Dictionary = GARAGE; var c = player.in_car; int_return = CT_KOUT if ped else CT_OUT; INT = G_
	if c:
		cars.erase(c); c.x = G_.door.x; c.y = G_.h - 34; c.a = -PI / 2; c.vx = 0; c.vy = -60; c.lv = -1; c.br = null; player.x = c.x; player.y = c.y
	else:
		var s: Array = G_.pedSpawn if ped else G_.spawn; player.x = s[0]; player.y = s[1]; player.a = PI / 2 if ped else -PI / 2
	cam_x = player.x; cam_y = player.y; sfx("door"); show_district(G_.name)
## si entra: in macchina o a piedi arrivando in fondo alla rampa, sotto la soletta; a piedi anche dalla porta del chiosco
func cant_update() -> void:
	if INT or CT.is_empty(): return
	var o: E = player.in_car if player.in_car else player; var r := ctR(o.x / PXM, o.y / PXM)
	if r[0] > CT_RL - 1.6 and r[0] < CT_RL + 1 and absf(r[1]) < 3.2: enter_garage_ct(false); return
	if not player.in_car and Vector2(player.x - CT_KDOOR[0] * PXM, player.y - CT_KDOOR[1] * PXM).length() < 15: enter_garage_ct(true)
## dal parcheggio: dalla rampa si torna in cima alla rampa, dalle scale pedonali si torna davanti al chiosco
func osp_tick(dt: float) -> void:
	super(dt)
	if INT == null or INT != GARAGE or player.in_car or dlg_open: return
	if Vector2(player.x - GARAGE.ped.x, player.y - GARAGE.ped.y).length() < 16: int_return = CT_KOUT; exit_interior()
func exit_interior() -> void:
	if INT != null and INT == GARAGE and int_return == CT_KOUT and player.y > GARAGE.h - 20: int_return = CT_OUT
	super()
