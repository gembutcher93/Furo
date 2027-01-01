extends "res://scripts/g/gw_piazze.gd"
## 0.14.4: quattro posti veri (piazza Satta col tunnel, Duomo, piazza Cantareddu, Cantaro). Il terreno sta in data/correzioni.json
## (satta-…, duomo-…, cant-…, cantaro-…), i modelli in scripts/Posti3D.gd; qui le forme, le collisioni (solo con la città 3D: il 2D resta
## com'era), le gradinate in discesa e le pitture a terra. Coordinate in metri rispetto a (30000, 25000), come nelle piante.

const O4 := Vector2(30000, 25000)
func q4(x: float, y: float) -> Vector2: return (O4 + Vector2(x, y)) * PXM

# ------------------------------------------------------------------ forme che fermano: rettangoli girati, in una griglia da 4 m
const Q_CEL := 40.0
var _qs := {}  # cella -> [[x, y, cos, sin, mezza lunghezza, mezza larghezza, altezza m]] in px
var _q_zone: Array[Rect2] = []
func ferma(c: Vector2, hl: float, hw: float, ang: float, alt: float) -> void:
	var o := [c.x, c.y, cos(ang), sin(ang), hl * PXM, hw * PXM, alt]; var r := (hl + hw) * PXM + 10
	for i in range(floori((c.x - r) / Q_CEL), floori((c.x + r) / Q_CEL) + 1):
		for j in range(floori((c.y - r) / Q_CEL), floori((c.y + r) / Q_CEL) + 1):
			var k := Vector2i(i, j)
			if not _qs.has(k): _qs[k] = []
			_qs[k].append(o)
## muretto o ringhiera lungo una linea (px)
func ferma_linea(P: Array, hw: float, alt: float) -> void:
	for i in P.size() - 1: var d: Vector2 = P[i + 1] - P[i]; ferma((P[i] + P[i + 1]) / 2, d.length() / PXM / 2 + hw * .5, hw, d.angle(), alt)
func solid_at(x: float, y: float, car := false) -> bool:
	if super(x, y, car): return true
	if not _t3d: return false
	for o: Array in _qs.get(Vector2i(floori(x / Q_CEL), floori(y / Q_CEL)), []):
		var dx: float = x - o[0]; var dy: float = y - o[1]
		if absf(dx * o[2] + dy * o[3]) < o[4] and absf(dy * o[2] - dx * o[3]) < o[5]: SOLID_H = o[6]; SOLID_HARD = true; return true
	return false
func _cel_bit(x: float, y: float) -> int: return 0 if _t3d and _qs.has(Vector2i(floori(x / Q_CEL), floori(y / Q_CEL))) else super(x, y)
func _vicini_auto(R: Rect2, solo_muri := false) -> Array[Rect2]:
	var out := super(R, solo_muri)
	if _t3d and not solo_muri:
		for z in _q_zone: if z.intersects(R): out.append(z)
	return out

# ------------------------------------------------------------------ gradinate vere sopra un piano inclinato: da a (basso) a b (alto), n gradini
var GRADINATE: Array = []  # {a, b (px), hw (m), n, qa, qb, tipo}
func gradino(S: Dictionary, x: float, y: float) -> float:  # quota della pedata sotto il punto, NAN fuori
	var d: Vector2 = S.b - S.a; var L := d.length(); d /= L; var v: Vector2 = Vector2(x, y) - S.a; var t: float = v.dot(d) / L
	return NAN if t < 0 or t >= 1 or absf(v.cross(d)) > S.hw * PXM else S.qa + (floorf(t * S.n) + 1) / S.n * (S.qb - S.qa)
func scala_su(x: float, y: float) -> float:
	if _t3d:
		for S in GRADINATE:
			if absf(x - S.a.x) < 200 and absf(y - S.a.y) < 200:
				var h := gradino(S, x, y)
				if not is_nan(h): return maxf(0, h - quota(x, y))
	return super(x, y)

func dopo_core() -> void:
	super(); _satta()

# ------------------------------------------------------------------ A. piazza Satta: cortile della fontana, giardinetto, auto, palazzo col tunnel
class Passaggio:
	var open := 0.0
const GIARDINO := [[633.0, 436.2], [634.6, 435.5], [637.2, 437.0], [637.3, 441.2], [636.1, 442.7], [633.3, 443.3]]
const SATTA_AUTO := [[640.8, 447.6], [643.3, 449.2], [645.8, 450.8], [648.2, 452.4]]
const SATTA_VIA := [[631, 431], [635, 431.5], [639.3, 433.9], [640.6, 436.5], [640.6, 439.4], [644.5, 443.5], [659.1, 451.1]]
const SATTA_SLARGO := [[640, 438], [646, 441.5], [661.5, 448.5], [656.5, 454], [651, 457.5], [647, 455.5], [636, 447]]
const TUN_HW := 1.95
const TUN_ALTO := 3.9   # chiave dell'arco sopra il pavimento
var TUN := {}           # palazzo f, passaggio P, bocca a (piazza), b (corte), versi d e n (fuori, verso la piazza), u lungo la facciata
var SATTA_PARK: Array = []
func _satta() -> void:
	for f in BLDS: if f.bi == 7408: TUN = {f = f}
	if TUN.is_empty(): return
	var a := q4(659.1, 451.12); var b := q4(664.94, 458.42); TUN.merge({P = Passaggio.new(), a = a, b = b, d = (b - a).normalized(), u = Vector2(-.699, .715), n = Vector2(-.715, -.699)})
	GRADINATE.append({a = a + TUN.d * 8, b = b, hw = TUN_HW, n = 18, qa = 398.6, qb = 401.3, tipo = "tunnel"})
	_q_zone.append(Rect2(q4(615, 428), Vector2(560, 380)))
	var pp: Vector2 = a + TUN.n * 13 + TUN.u * -11; ferma(pp, .5, .5, TUN.u.angle(), .75)  # fioriera
	# cortile tondo: pilastrini e ringhiere, leoni, colonnine; i parapetti delle scale
	for s: float in [-1.0, 1.0]:
		var arco: Array = []
		for g: float in CORTE_ANG: arco.append(corte_p(g * s))
		ferma_linea(arco, .12, .95); ferma(grix_mondo(5.5, 3.05 * s), .55, .35, GRIX.a, .9); ferma(grix_mondo(4.75, 3.6 * s), .22, .22, GRIX.a, INF)
		for l in [PAR_IN, PAR_FUORI]: ferma_linea(l.map(func(q) -> Vector2: return grix_mondo(q[0], q[1] * s)), .14, INF)
	var G_: Array = GIARDINO.map(func(q) -> Vector2: return q4(q[0], q[1])); G_.append(G_[0]); ferma_linea(G_, .16, 1.5)
	DECOR.append({x = q4(645, 441).x, y = q4(645, 441).y, r = 260.0, fisso = true, solo3d = true, lo = _paint_satta})
const CORTE_R := 4.1
const CORTE_ANG := [15.0, 34.0, 53.0, 72.0]  # gradi dal verso della vasca: in mezzo il passaggio
const PAR_IN := [[4.25, 3.66], [2.95, 3.42], [1.35, 2.72]]      # [m dal muro, lato]: parapetto dal lato del cortile
const PAR_FUORI := [[4.35, 5.42], [3.05, 5.18], [1.75, 4.42], [.1, 4.15]]
func corte_p(g: float) -> Vector2: var r := deg_to_rad(g); return grix_mondo(4.6 + CORTE_R * cos(r), CORTE_R * sin(r))
## ciottoli con due fasce di lastre lisce fino all'arco, lastre nel cortile tondo, ombra nel passaggio
func _paint_satta(x: Ctx) -> void:
	var P: Array = SATTA_VIA.map(func(q) -> Vector2: return q4(q[0], q[1])); var R := Rnd.new(44)
	x.save(); x.line_join = 1
	var linea := func(off: float, w: float, col: String) -> void:
		x.stroke_style = col; x.line_width = w; x.begin_path()
		for i in P.size():
			var d: Vector2 = (P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]).normalized(); var q: Vector2 = P[i] + Vector2(-d.y, d.x) * off
			if i: x.line_to(q.x, q.y)
			else: x.move_to(q.x, q.y)
		x.stroke()
	x.fill_style = "#8d8473"; x.begin_path()  # lo slargo davanti ai palazzi
	var Q := PackedVector2Array(SATTA_SLARGO.map(func(q) -> Vector2: return q4(q[0], q[1])))
	for v in Q: x.line_to(v.x, v.y)
	x.close_path(); x.fill(); linea.call(0.0, 52.0, "#8d8473")
	for i in 2600:
		var c: Vector2
		if i % 2:
			c = q4(636 + R.n() * 26, 438 + R.n() * 20)
			if not Geometry2D.is_point_in_polygon(c, Q): continue
		else:
			var k := mini(int(R.n() * 6), 5); var d: Vector2 = P[k + 1] - P[k]; c = P[k] + d * R.n() + d.normalized().orthogonal() * (R.n() - .5) * 50
		x.fill_style = "#a59a86" if R.n() < .5 else "#766e60"; x.fill_rect(c.x - 1, c.y - .8, 2, 1.6)
	for o: float in [-14.0, 14.0]: linea.call(o, 5.0, "#c9bfab")
	var C := grix_mondo(4.6, 0); var r0 := CORTE_R * PXM
	x.fill_style = "#b3a890"; x.begin_path(); x.arc(C.x, C.y, r0 + 2, 0, PI2); x.fill(); x.stroke_style = "#8b8069"; x.line_width = .5
	var u := Vector2.from_angle(GRIX.a); var w := u.orthogonal()
	for k in range(-5, 6):
		var h := sqrt(maxf(0, r0 * r0 - pow(k * 8.0, 2))); var p := C + u * k * 8.0; x.begin_path(); x.move_to(p.x - w.x * h, p.y - w.y * h); x.line_to(p.x + w.x * h, p.y + w.y * h)
		var l := -h + R.n() * 12
		while l < h:
			var e := p + w * l
			if absf(k * 8 + 8) < r0 and l < sqrt(maxf(0, r0 * r0 - pow(k * 8.0 + 8, 2))): x.move_to(e.x, e.y); x.line_to(e.x + u.x * 8, e.y + u.y * 8)
			l += 9 + R.n() * 8
		x.stroke()
	var gr := Ctx.linear(TUN.a.x, TUN.a.y, TUN.b.x, TUN.b.y); gr.add_color_stop(0, "rgba(10,8,6,.25)"); gr.add_color_stop(.3, "rgba(10,8,6,.75)"); gr.add_color_stop(.8, "rgba(10,8,6,.7)"); gr.add_color_stop(1, "rgba(10,8,6,.1)")
	x.stroke_style = gr; x.line_width = TUN_HW * 20; x.begin_path(); x.move_to(TUN.a.x, TUN.a.y); x.line_to(TUN.b.x, TUN.b.y); x.stroke(); x.restore()
## dentro il passaggio (m lungo l'asse, m di lato)
func tun_dentro(x: float, y: float, largo := 0.0) -> bool:
	if TUN.is_empty(): return false
	var v: Vector2 = Vector2(x, y) - TUN.a; var t: float = v.dot(TUN.d); return t > -10 - largo and t < TUN.a.distance_to(TUN.b) + 10 + largo and absf(v.cross(TUN.d)) < TUN_HW * PXM + 4
func cant_update() -> void:
	super()
	if TUN.is_empty(): return
	var o: E = player.in_car if player.in_car else player
	TUN.P.open += ((1.0 if not INT and tun_dentro(o.x, o.y) else 0.0) - TUN.P.open) * .12
	if _t3d and not INT and SATTA_PARK.is_empty(): _quattro_auto()
## auto parcheggiate vere, solo nella città 3D
func _quattro_auto() -> void:
	var metti := func(l: Array, ang: float, seme: int) -> void:
		for i in l.size():
			var v := q4(l[i][0], l[i][1]); var c := make_car(v.x, v.y, ang + (PI if h2(i, seme) < .4 else 0.0) + (h2(i, seme + 1) - .5) * .08, "", CARCOLS[int(h2(i, seme + 2) * CARCOLS.size())])
			c.model = ["panda", "berlina", "panda", "pickup"][int(h2(i, seme + 3) * 4)]; c.keep = true; cars.append(c); SATTA_PARK.append(c)
	metti.call(SATTA_AUTO, atan2(.84, -.54), 5)
