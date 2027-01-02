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
var _sparo := false  # 0.16.1: una rete (ottavo valore vero) ferma chi cammina, non i colpi
func ferma(c: Vector2, hl: float, hw: float, ang: float, alt: float, rete := false) -> void:
	var o := [c.x, c.y, cos(ang), sin(ang), hl * PXM, hw * PXM, alt, rete]; var r := (hl + hw) * PXM + 10
	for i in range(floori((c.x - r) / Q_CEL), floori((c.x + r) / Q_CEL) + 1):
		for j in range(floori((c.y - r) / Q_CEL), floori((c.y + r) / Q_CEL) + 1):
			var k := Vector2i(i, j)
			if not _qs.has(k): _qs[k] = []
			_qs[k].append(o)
## muretto o ringhiera lungo una linea (px)
func ferma_linea(P: Array, hw: float, alt: float, rete := false) -> void:
	for i in P.size() - 1: var d: Vector2 = P[i + 1] - P[i]; ferma((P[i] + P[i + 1]) / 2, d.length() / PXM / 2 + hw * .5, hw, d.angle(), alt, rete)
func solid_at(x: float, y: float, car := false) -> bool:
	if super(x, y, car): return true
	if not _t3d: return false
	for o: Array in _qs.get(Vector2i(floori(x / Q_CEL), floori(y / Q_CEL)), []):
		if _sparo and o[7]: continue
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
	super(); _satta(); _duomo(); _cantareddu_vera()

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
	metti.call(SATTA_AUTO, atan2(.84, -.54), 5); metti.call(DUO_AUTO.map(func(q) -> Array: var v := duo(q[0], q[1]) / PXM - O4; return [v.x, v.y]), DUO_O.angle(), 31)

# ------------------------------------------------------------------ B. Duomo dell'Immacolata: s = m lungo la facciata da nord, d = m verso la piazza
const DUO_N := Vector2(492.5, 247.0)
const DUO_U := Vector2(.2524, .9676)
const DUO_O := Vector2(-.9676, .2524)
const DUO_C := 9.0       # centro della facciata; il campanile sta a sud, tra 18,7 e 23,8
const DUO_Q := 393.4     # sagrato
const DUO_Q0 := 389.8    # piede della scalinata
const DUO_BALAUSTRA := [[7.7, 1.0], [7.75, 2.1], [8.15, 3.0], [8.2, 3.3], [7.8, 4.3], [8.0, 5.4], [8.75, 6.3]]  # metà larghezza, d: curva due volte
const DUO_AUTO := [[2.5, 13.4], [5.2, 13.4], [7.9, 13.4], [13.3, 13.4], [16.0, 13.4]]
const DUO_ALBERI := [[10.6, 14.2, 2.0], [18.9, 13.6, 2.2]]
const DUO_DERNA := [[472.9, 248.3], [473.9, 252.5], [475.2, 257.5], [476.0, 259.5], [476.9, 263.5], [477.9, 270.3]]
var DUOMO := {}
var tri_duomo := []  # triangoli di pietra, colori pieni, dettagli (spariscono da lontano), tetti
func duo(s: float, d: float) -> Vector2: return (O4 + DUO_N + DUO_U * s + DUO_O * d) * PXM
func _duomo() -> void:
	for f in BLDS: if f.bi == 7448: DUOMO = {f = f}
	if DUOMO.is_empty(): return
	GRADINATE.append({a = duo(DUO_C, 6.3), b = duo(DUO_C, 1.1), hw = 7.4, n = 22, qa = DUO_Q0, qb = DUO_Q, tipo = "duomo"}); _q_zone.append(Rect2(q4(470, 240), Vector2(330, 360)))
	for s: float in [-1.0, 1.0]: ferma_linea(DUO_BALAUSTRA.map(func(q) -> Vector2: return duo(DUO_C + q[0] * s, q[1])), .16, INF)
	ferma_linea([duo(.1, .2), duo(.1, 1.0), duo(DUO_C - 7.7, 1.0)], .14, INF); ferma_linea([duo(DUO_C + 7.7, 1.0), duo(18.2, 1.0), duo(18.2, .2)], .14, INF)
	for q in DUO_ALBERI: ferma(duo(q[0], q[1]), .25, .25, 0, INF)
	ferma_linea(DUO_DERNA.map(func(q) -> Vector2: return q4(q[0], q[1])), .1, 1.0)
	DECOR.append({x = duo(9, 8).x, y = duo(9, 8).y, r = 210.0, fisso = true, solo3d = true, lo = _paint_duomo})
## piazza Episcopio: lastre grigie, con la corsia segnata da due file più chiare
func _paint_duomo(x: Ctx) -> void:
	var P := PackedVector2Array([q4(474.3, 250.5), q4(484.3, 246.4), q4(492.3, 246.6), duo(23.6, 0), duo(24.2, 9.5), q4(478.6, 271.6)]); var R := Rnd.new(71)
	x.save(); x.fill_style = "#9a958a"; x.begin_path(); x.path(P, true); x.fill()
	var bb := Rect2(P[0], Vector2.ZERO)
	for v in P: bb = bb.expand(v)
	var u := DUO_U; var w := DUO_O; var c := bb.get_center()
	for i in range(-24, 25):
		for j in range(-15, 16):
			var q := c + u * (i + .5 * (j & 1)) * 9.0 + w * j * 9.0
			if not Geometry2D.is_point_in_polygon(q, P): continue
			x.fill_style = ["#a29d91", "#948f84", "#9d988b", "#8c887e"][int(R.n() * 4)]; x.begin_path()
			for e in [[-4.3, -4.3], [4.3, -4.3], [4.3, 4.3], [-4.3, 4.3]]: var z: Vector2 = q + u * e[0] + w * e[1]; x.line_to(z.x, z.y)
			x.close_path(); x.fill()
	x.stroke_style = "#c3bcab"; x.line_width = 4
	for d: float in [6.9, 11.0]: x.begin_path(); var a := duo(1, d); var b := duo(18.5, d); x.move_to(a.x, a.y); x.line_to(b.x, b.y); x.stroke()
	x.restore()

# ------------------------------------------------------------------ C. piazza Cantareddu: cordolo, fasce, aiuole tonde, lampioni, chiesetta, scalinata della terrazza
const CANT_BORDO := [[414.4, 400.6], [422.4, 405.8], [427.0, 408.6], [431.4, 410.7], [435.3, 412.1], [439.2, 412.7], [443.0, 412.5], [446.6, 411.6], [449.4, 410.3], [451.7, 408.7], [453.6, 406.5], [454.9, 404.1], [456.0, 401.5], [456.5, 399.0], [455.9, 396.0]]
const CANT_AIUOLE := [[437.9, 406.1, 1.9, 0], [449.6, 399.6, 2.0, 1], [427.6, 404.4, 1.9, 2], [424.6, 392.4, 1.5, 2]]  # x, y, raggio, cosa c'è: 0 un albero che c'era già, 1 un albero, 2 fiori
const CANT_LAMPIONI := [[421.3, 402.6], [432.8, 408.6], [444.4, 409.4], [452.9, 402.2], [430.5, 391.0]]
const CANT_FIORIERE := [[424.6, 405.2], [436.2, 410.4], [448.0, 407.9], [420.4, 389.4]]
const CHIESA_E := Vector2(.5645, .8254)   # lungo il palazzo rosa, verso il suo angolo sulla piazza
const CHIESA_N := Vector2(-.8254, .5645)  # verso la piazza
const CHIESA_C := Vector2(439.9, 388.5)   # dove tocca il palazzo; 7 m di facciata, 4,6 di profondità
const CHIESA_ARCO := [[-4.2, 5.0], [-2.6, 6.0], [-.6, 6.6], [1.5, 6.7], [3.6, 6.3], [5.4, 5.3], [6.6, 3.9], [7.0, 2.2]]  # ringhiera: lungo il palazzo, verso la piazza
const CANT_TERR := Vector2(391.9, 383.1)  # terrazza dei tavolini: s lungo il bordo della strada, n verso la piazzetta
func cant_k(s: float, n: float) -> Vector2: return (O4 + CANT_TERR + Vector2(.8164, .5774) * s + Vector2(.5774, -.8164) * n) * PXM
func chiesa(e: float, n: float) -> Vector2: return (O4 + CHIESA_C + CHIESA_E * e + CHIESA_N * n) * PXM
func _cantareddu_vera() -> void:
	if CT.is_empty(): return
	_q_zone.append(Rect2(q4(390, 378), Vector2(680, 360)))
	GRADINATE.append({a = cant_k(21.4, .9), b = cant_k(19, .9), hw = 1.9, n = 7, qa = 376.05, qb = 377.1, tipo = "cant"})
	for q in CANT_AIUOLE:
		for i in 4: var v := q4(q[0], q[1]); ferma(v, q[2] * .98, q[2] * .41, i * PI / 4, .5)
	for q in CANT_LAMPIONI: ferma(q4(q[0], q[1]), .2, .2, 0, INF)
	for q in CANT_FIORIERE: ferma(q4(q[0], q[1]), .45, .45, 0, .75)
	ferma(chiesa(0, 2.3), 3.5, 2.3, CHIESA_E.angle(), INF); ferma_linea(CHIESA_ARCO.map(func(q) -> Vector2: return chiesa(q[0], q[1])), .15, 1.0)
	ferma_linea([cant_k(18.9, 2.95), cant_k(21.5, 2.95)], .15, .9)
	DECOR.append({x = q4(436, 401).x, y = q4(436, 401).y, r = 260.0, fisso = true, solo3d = true, lo = _paint_cant})
## cubetti grigi e grandi fasce chiare che s'intrecciano: stelle dai lati curvi, come nella piazza vera
func _paint_cant(x: Ctx) -> void:
	var P := PackedVector2Array(); var R := Rnd.new(23)
	for q in CANT_BORDO: P.append(q4(q[0], q[1]))
	for q in [[453.6, 386.4], [443, 393], [433.6, 379.4], [430, 378.4], [421.6, 384.5], [421.4, 388.5], [419, 398]]: P.append(q4(q[0], q[1]))
	x.save(); x.begin_path(); x.path(P, true); x.clip(); x.fill_style = "#8f8b86"; x.fill_rect(304140, 253780, 440, 360)
	for i in 5200:
		x.fill_style = ["#9a9690", "#86827d", "#a19b92", "#7f7c79"][i % 4]; x.fill_rect(304140 + R.n() * 440, 253780 + R.n() * 360, 3.4, 2.6)
	x.stroke_style = "#d9d1bf"; x.line_width = 8; x.line_join = 1
	for S in [[425.5, 399.0, 7.6, .3], [436.5, 399.6, 8.6, .75], [446.8, 402.4, 7.8, .2], [431.5, 387.6, 6.4, .9], [441.5, 410.6, 6.2, .55]]:
		var c := q4(S[0], S[1])
		for k in 5:
			x.begin_path()
			var a: Vector2 = c + Vector2.from_angle(S[3] + TAU * k / 5) * S[2] * PXM; var b: Vector2 = c + Vector2.from_angle(S[3] + TAU * (k + 1) / 5) * S[2] * PXM
			for j in 9: var t := j / 8.0; var m: Vector2 = (a + b) / 2 * .45 + c * .55; var v: Vector2 = a.lerp(m, t).lerp(m.lerp(b, t), t); x.line_to(v.x, v.y)
			x.stroke()
	x.restore()
	x.save(); x.stroke_style = "#cfc8b8"; x.line_width = 5; x.begin_path()
	for q in CANT_BORDO: var v := q4(q[0], q[1]); x.line_to(v.x, v.y)
	x.stroke(); x.restore()
