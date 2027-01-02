extends "res://scripts/g/gzb_torneo.gd"
## 0.16.1: posti veri dalle foto di Gem (chiesa di Gesù Bambino di Praga, scuole medie, palazzetto, stadio, campetti e giardini di San Gavino,
## scuola Deledda) e attrezzi veri nei campi. Qui forme, collisioni (solo con la città 3D), nomi e pitture a terra; i modelli stanno in
## scripts/Luoghi3D.gd, il terreno in data/correzioni.json (sgav-…, stadio-…, praga-…, pala-…). Metri rispetto a (30000, 25000).

func carica_strada(rdi: int) -> F:
	for f: F in ROADS: if f.rdi == rdi: return f
	return null
## linea parallela a una strada, a `off` m dal bordo della carreggiata; lato +1 = a destra di chi la percorre (y in giù)
func fianco(rdi: int, lato: float, off: float) -> PackedVector2Array:
	var f := carica_strada(rdi); var P := to_v2(f.p); var out := PackedVector2Array(); var D_ := (f.w / 2 + off * PXM) * lato
	for i in P.size():
		var a := P[maxi(i - 1, 0)]; var b := P[mini(i + 1, P.size() - 1)]; var d := (b - a).normalized(); var s := (P[mini(i, P.size() - 2) + 1] - P[mini(i, P.size() - 2)]).normalized()
		out.append(P[i] + Vector2(-d.y, d.x) * D_ / maxf(.5, d.dot(s)))
	return out
## pezzi di una spezzata tenendo fuori i varchi [[punto px, mezza larghezza m]] e quello che esce dal riquadro
func pezzi_di(P: PackedVector2Array, varchi: Array, R := Rect2()) -> Array:
	var out := []; var cur := PackedVector2Array()
	for i in P.size() - 1:
		var n := maxi(1, ceili(P[i].distance_to(P[i + 1]) / 5.0))
		for k in n + int(i == P.size() - 2):
			var q := P[i].lerp(P[i + 1], float(k) / n)
			if (R.has_area() and not R.has_point(q)) or varchi.any(func(v) -> bool: return q.distance_to(v[0]) < v[1] * PXM):
				if cur.size() > 1: out.append(cur)
				cur = PackedVector2Array(); continue
			if cur.size() > 1 and absf((cur[-1] - cur[-2]).angle_to(q - cur[-1])) < .002: cur[-1] = q
			else: cur.append(q)
	if cur.size() > 1: out.append(cur)
	return out

# ------------------------------------------------------------------ campi: porte, canestri e reti veri (le misure vengono da attrezzi_di)
var ATTREZZI: Array = []      # {k, x, y (px), a (verso fuori dal campo), w, p (m), s, volley}
func _campi() -> void:
	var visti := {}
	for l in gridL[0].values():
		for f: F in l:
			if f.L != 0 or f.t != 5 or visti.has(f.id): continue
			visti[f.id] = 1
			if not f.obb_done: obb_of(f)
			if f.kind == null: f.kind = area_kind(f)
			if not f.kind in CAMPI: continue
			var k: String = f.kind; var g := 0.0
			if k == "stadio": k = "calcio"; g = -40.0; STADIO_F = f
			_attrezzi(attrezzi_di(k, 2 * f.hl + g, 2 * f.hw + g), Vector2(f.cx, f.cy), f.ang, f)
var STADIO_F: F = null        # Stadio Masala: nel 3D il prato è grande quanto il campo vero
func _attrezzi(l: Array, c: Vector2, ang: float, f: F = null) -> void:
	for o: Dictionary in l:
		var q := c + Vector2(o.x, o.y).rotated(ang); var a: float = ang + (PI if o.get("d", 1) < 0 else 0.0); var lato := Vector2.from_angle(a + PI / 2)
		if f: for i in 40: if not pip_f(f, q.x, q.y): q = q.move_toward(c, 10)  # campi storti: la porta resta sull'erba
		var z := {k = o.k, x = q.x, y = q.y, a = a, w = o.get("w", 0.0) / PXM, p = o.get("p", 0.0) / PXM, s = o.get("s", 1.0), volley = o.get("volley", false)}; ATTREZZI.append(z)
		match o.k:
			"porta": for t: float in [-.5, .5]: ferma(q + lato * o.w * t, .13, .13, a, minf(2.44, maxf(2.0, z.w / 3)))
			"canestro": ferma(q + Vector2.from_angle(a) * 5, .15, .15, a, 3.0)
			"rete":
				for t: float in [-.5, .5]: ferma(q + lato * o.w * t, .13, .13, a, 2.5 if z.volley else 1.07)
				if not z.volley: ferma(q, .1, z.w / 2, a, 1.0, true)

# ------------------------------------------------------------------ chiesa di Gesù Bambino di Praga
const PRAGA := Vector2(1029.1, 616.0)
const PRAGA_Q := 455.0
const PRAGA_A := -.325        # verso l'ingresso (est, un po' a nord): la scelta è da confermare con Gem
func praga(d: float, lato: float) -> Vector2: var v := PRAGA + Vector2(d, lato).rotated(PRAGA_A); return q4(v.x, v.y)
func _praga() -> void:
	GRADINATE.append({a = praga(15.0, 0), b = praga(13.6, 0), hw = 3.0, n = 4, qa = PRAGA_Q, qb = PRAGA_Q + .6, tipo = "praga"})
	GRADINATE.append({a = praga(13.6, 0), b = praga(10.2, 0), hw = 3.0, n = 1, qa = PRAGA_Q + .6, qb = PRAGA_Q + .6, tipo = "piano"})
	for s: float in [-3.05, 3.05]: ferma(praga(11.8, s), 1.8, .12, PRAGA_A, 3.6)
	for s: float in [-2.6, 2.6]: ferma(praga(13.3, s), .15, .15, PRAGA_A, 3.6)
	for k in 8: var v := PRAGA + Vector2.from_angle(PRAGA_A + PI / 8 + k * PI / 4) * 12.1; ferma(q4(v.x, v.y), .3, .22, PRAGA_A + PI / 8 + k * PI / 4, 3.0)
	# ringhiera su muretto lungo via San Leonardo, con un varco per il sagrato, e dietro la fila di cipressi e cedri
	PRAGA_REC = pezzi_di(fianco(528, -1, 1.6), [[q4(1051, 594), 2.5]], Rect2(q4(1006, 560), Vector2(560, 380)))
	for P in PRAGA_REC: ferma_linea(Array(P), .15, 1.5)
	for P in pezzi_di(fianco(528, -1, 4.2), [[q4(1051, 597), 4.0]], Rect2(q4(1010, 560), Vector2(520, 380))):
		var L := 0.0
		for i in P.size() - 1:
			var l: float = P[i].distance_to(P[i + 1])
			while L < l:
				var ced := ALBERI.size() % 3 == 0; _albero(P[i].lerp(P[i + 1], L / l), 2.8, 1.5 if ced else 8.0 + h2(ALBERI.size(), 5) * 2.5, 3 if ced else -1); L += 46.0
			L -= l
	_pulito([[1006, 588], [1043, 592.6], [1065, 593], [1065, 619], [1041, 620], [1030, 632], [1016, 626], [1014, 606]])
	_duro.append(_poli(SAGRATO))
	DECOR.append({x = q4(1052, 608).x, y = q4(1052, 608).y, r = 180.0, fisso = true, solo3d = true, lo = _paint_sagrato})
var PRAGA_REC: Array = []
const SAGRATO := [[1040.2, 606.5], [1041.5, 600], [1049, 600], [1049, 594.5], [1053, 594.5], [1053, 600], [1062.3, 600], [1062.3, 619], [1043, 619], [1040.2, 615.5]]
func _paint_sagrato(x: Ctx) -> void: _mattoni(x, SAGRATO, "#a9604a", "#8f4f3d", 5.0)
func _poli(l: Array) -> PackedVector2Array: return PackedVector2Array(l.map(func(p) -> Vector2: return q4(p[0], p[1])))
## pavimento a quadri: fondo e fughe, ritagliati sul contorno
func _mattoni(x: Ctx, l: Array, fondo: String, fuga: String, passo: float, ang := 0.0) -> void:
	var P := _poli(l); var b := Rect2(P[0], Vector2.ZERO)
	for p in P: b = b.expand(p)
	x.fill_style = fondo; x.fill_path(P); x.save(); x.clip_path(P); var c := b.get_center(); x.translate(c.x, c.y); x.rotate(ang); var R := b.size.length() / 2; x.stroke_style = fuga; x.line_width = .5; x.begin_path(); var k := -R
	while k < R: x.move_to(k, -R); x.line_to(k, R); x.move_to(-R, k); x.line_to(R, k); k += passo
	x.stroke(); x.restore()

# ------------------------------------------------------------------ alberi messi a mano: [px, raggio, quanto è alto, specie, tronco]
var ALBERI: Array = []  # specie -1 = cipresso (quanto è alto in metri)
func _albero(q: Vector2, r: float, alto: float, specie: int) -> void:
	if on_road_at(q.x, q.y): return
	ALBERI.append([q, r, alto, specie]); ferma(q, .2, .2, 0, 3.0)
## dove i posti sono rifatti non nascono gli alberi a caso della mappa
var _niente_alberi: Array = []  # [rettangolo, contorno]
func _pulito(l: Array) -> void:
	var P := _poli(l); var b := Rect2(P[0], Vector2.ZERO)
	for p in P: b = b.expand(p)
	_niente_alberi.append([b.grow(15), P])
func alberi_cella(ci: int, cx: int, cy: int) -> PackedFloat32Array:
	var l := super(ci, cx, cy); var r := Rect2(cx * CS, cy * CS, CS, CS)
	for z in _niente_alberi if _t3d else []:
		if not (z[0] as Rect2).intersects(r): continue
		var out := PackedFloat32Array()
		for i in range(0, l.size(), 4): if not Geometry2D.is_point_in_polygon(Vector2(l[i], l[i + 1]), z[1]): out.append_array(l.slice(i, i + 4))
		l = out
	return l
func niente_alberi(q: Vector2) -> bool: return _niente_alberi.any(func(z) -> bool: return (z[0] as Rect2).has_point(q) and Geometry2D.is_point_in_polygon(q, z[1]))
## sul sintetico, sul cemento e sui vialetti niente ciuffi d'erba 3D
func senza_ciuffi(x: float, y: float) -> bool:
	for f: F in cell_l(0, gi(floori(x / CS), floori(y / CS))): if f.t == 5 and x > f.bb[0] and x < f.bb[2] and y > f.bb[1] and y < f.bb[3] and pip_f(f, x, y): return true
	var q := Vector2(x, y)
	for P in _duro: if Geometry2D.is_point_in_polygon(q, P): return true
	return Rect2(q4(530, 88), Vector2(850, 1000)).has_point(q) and _viale_d(q / PXM - O4) < 1.5
var _duro: Array = []

# ------------------------------------------------------------------ scuole medie e palazzetto
const MEDIE_CANCELLO := Vector2(1098.4, 552)
const MEDIE_CORTE := [[1088.5, 528], [1097, 530], [1097.2, 545], [1096.6, 560], [1093, 573], [1086, 579.5], [1066, 587.5], [1046, 587.5], [1040, 569], [1069, 563.5], [1070, 557], [1073.5, 559], [1094, 556]]
var MEDIE_REC: Array = []
var PALA_REC: Array = []
func _medie() -> void:
	MEDIE_REC = pezzi_di(fianco(9271, 1, 1.3), [[q4(MEDIE_CANCELLO.x, MEDIE_CANCELLO.y), 2.6]])
	for P in MEDIE_REC: ferma_linea(Array(P), .15, 1.7)
	ferma(q4(1095.2, 547.6), 1.1, 1.0, 0, 2.7)  # guardiola
	for t in [[1093.6, 534, 3.4, 1.2, 3], [1094.6, 541, 2.6, 1.0, 0], [1092.5, 565, 3.6, 1.2, 3], [1084, 571, 3.0, 1.0, 0], [1072, 577, 3.0, 1.1, 0], [1056, 577, 3.6, 1.2, 3]]: _albero(q4(t[0], t[1]), t[2], t[3], t[4])
	DECOR.append({x = q4(1080, 556).x, y = q4(1080, 556).y, r = 420.0, fisso = true, solo3d = true, lo = func(x: Ctx) -> void:
		var P := _poli(MEDIE_CORTE); x.fill_style = "#77777a"; x.fill_path(P); x.stroke_style = "#5f5f62"; x.line_width = 1.5; x.stroke_path(P, true)
		_strisce(x, 9271, q4(MEDIE_CANCELLO.x, MEDIE_CANCELLO.y))})
	_duro.append(_poli(MEDIE_CORTE)); _pulito([[1088, 520], [1098, 522], [1100, 560], [1094, 575], [1088, 556]]); _pulito([[1106, 490], [1152, 484], [1156, 520], [1142, 545], [1128, 556], [1108, 556]])
	# palazzetto: recinto lungo la strada e davanti all'ingresso
	PALA_REC = pezzi_di(fianco(7724, -1, 1.6) if carica_strada(7724).p[1] < carica_strada(7724).p[-1] else fianco(7724, 1, 1.6), [], Rect2(q4(1095, 492), Vector2(200, 360)))
	PALA_REC += pezzi_di(fianco(9271, -1, 1.6), [[q4(1104, 541), 2.2]], Rect2(q4(1095, 528), Vector2(200, 280)))
	for P in PALA_REC: ferma_linea(Array(P), .15, 1.5)
	ferma(q4(1108, 522), .2, .2, 0, 9.0)
	for t in [[1107.5, 500, 2.8, 1.0, 0], [1108, 512, 3.0, 1.0, 3], [1108, 533, 2.6, 1.0, 0], [1142, 531, 2.8, 1.0, 0], [1140, 539, 2.6, 1.0, 0]]: _albero(q4(t[0], t[1]), t[2], t[3], t[4])
## strisce pedonali di traverso alla strada nel punto più vicino a q
func _strisce(x: Ctx, rdi: int, q: Vector2) -> void:
	var f := carica_strada(rdi); var P := to_v2(f.p); var bd := INF; var c := q; var d := Vector2.RIGHT
	for i in P.size() - 1:
		var z := Geometry2D.get_closest_point_to_segment(q, P[i], P[i + 1])
		if z.distance_to(q) < bd: bd = z.distance_to(q); c = z; d = (P[i + 1] - P[i]).normalized()
	x.save(); x.translate(c.x, c.y); x.rotate(d.angle()); x.fill_style = "rgba(238,236,228,.9)"; var k := -f.w / 2 + 3
	while k < f.w / 2 - 4: x.fill_rect(-13, k, 26, 4.5); k += 9
	x.restore()

# ------------------------------------------------------------------ Stadio Masala
var ST := {}                  # c, u (lungo), v (verso la tribuna), L, W (m), cancello
func st(u: float, v: float) -> Vector2: return ST.c + (ST.u * u + ST.v * v) * PXM
func _stadio_vero() -> void:
	if STADIO_F == null: return
	var f := STADIO_F; var u := Vector2.from_angle(f.ang); var v := u.orthogonal(); var c := Vector2(f.cx, f.cy)
	if v.dot(q4(1167, 509) - c) < 0: v = -v
	if u.y < 0: u = -u
	ST = {c = c, u = u, v = v, L = 2 * f.hl / PXM, W = 2 * f.hw / PXM, f = f}
	var a: float = ST.L / 2 + 1.7; var b: float = ST.W / 2 + 1.7
	ST.cancello = st(a, b - 9); ST.rec = pezzi_di(PackedVector2Array([st(a, b), st(a, -b), st(-a, -b), st(-a, b), st(a, b)]), [[ST.cancello, 1.8]])
	for P in ST.rec: ferma_linea(Array(P), .1, 2.5, true)
	ST.fari = [st(a + 2.5, b + 1.5), st(a + 2.5, -b - 2.0), st(-a - 2.5, -b - 2.0), st(-a - 2.5, b + 2.5)]
	for q: Vector2 in ST.fari: ferma(q, .4, .4, 0, 18.0)
	ST.panche = [st(-9, b - 1.5), st(9, b - 1.5)]
	for q: Vector2 in ST.panche: ferma(q, 2.6, .6, u.angle(), 2.0)
	_niente_alberi.append([Rect2(c, Vector2.ZERO).grow(800), PackedVector2Array([st(a + 4, b + 13), st(a + 4, -b - 4), st(-a - 4, -b - 4), st(-a - 4, b + 13)])])
	DECOR.append({x = c.x, y = c.y, r = 700.0, fisso = true, solo3d = true, lo = _paint_stadio})
func _paint_stadio(x: Ctx) -> void:
	var f: F = ST.f; var L := 2 * f.hl; var W_ := 2 * f.hw
	x.save(); x.translate(f.cx, f.cy); x.rotate(f.ang); x.begin_path(); x.rect(-L / 2 - 15, -W_ / 2 - 15, L + 30, W_ + 30); x.clip()
	x.fill_style = "#8f8b80"; x.fill_rect(-L / 2 - 15, -W_ / 2 - 15, L + 30, W_ + 30); x.fill_style = "#2f6a35"; x.fill_rect(-L / 2, -W_ / 2, L, W_); x.fill_style = "#2b6331"
	for i in range(0, 12, 2): x.fill_rect(-L / 2 + i * L / 12, -W_ / 2, L / 12, W_)
	_erba = false; soccer(x, L - 40, W_ - 40); _erba = true; x.restore()
var _erba := true
func grass_stripes(g: Ctx, L: float, W_: float, n: int, c1: String, c2: String) -> void: if _erba: super(g, L, W_, n, c1, c2)

# ------------------------------------------------------------------ San Gavino: due campi su due terrazze
const SG_A := Vector2(507, 50.5)
const SG_B := Vector2(496.5, 70.5)
const SG_C := Vector2(527, 86.5)
const SG_D := Vector2(537.5, 66)
const SG_E1 := Vector2(554.1, 72.2)
const SG_E2 := Vector2(542, 95.2)
const SG_SPO := Vector2(509, 85.5)
const SG_N := Vector2(.8868, .4622)   # lungo il calcetto, verso est
const SG_S := Vector2(-.4622, .8868)  # di traverso, verso sud
const SG_Q0 := 360.0
const SG_Q1 := 362.0
const SG_Q2 := 367.8
const SG_ANG := .4805
const SG_FARI := [[SG_B, .5, -.5, 11.0], [SG_C, -.5, -.4, 11.0], [SG_A, .4, 1.3, 11.0], [SG_D, -.5, 6.2, 11.0], [SG_E2, .2, -.3, 12.0], [SG_E1, .2, .4, 12.0]]
func sg(p: Vector2, e: float, s: float) -> Vector2: var v := p + SG_N * e + SG_S * s; return q4(v.x, v.y)
var SG_GRAD_M := Vector2.ZERO
func _san_gavino() -> void:
	SG_GRAD_M = (sg(SG_E1, 1.2, -.3) + sg(SG_E2, 1.2, .3)) / 2
	var su := SG_GRAD_M + SG_N * 88; var hw := sg(SG_E1, 1.2, -.3).distance_to(sg(SG_E2, 1.2, .3)) / 20
	GRADINATE.append({a = sg(SG_D, 1.45, 1), b = sg(SG_D, 1.45, 5), hw = 1.05, n = 12, qa = SG_Q0, qb = SG_Q1, tipo = "sgav"})
	for s: float in [-.5, .5]: var o := SG_S * hw * 10 * s; GRADINATE.append({a = SG_GRAD_M + o, b = su + o, hw = .9, n = 20, qa = SG_Q1, qb = SG_Q2, tipo = "sgav"})
	GRADINATE.append({a = SG_GRAD_M, b = su, hw = hw, n = 10, qa = SG_Q1, qb = SG_Q2, tipo = "gradoni"})
	# gradinata bassa lungo il lato nord del calcetto: due file, si scavalcano
	ferma((sg(SG_A, 1.5, .45) + sg(SG_D, -2.5, .45)) / 2, sg(SG_A, 1.5, 0).distance_to(sg(SG_D, -2.5, 0)) / 20, .45, SG_ANG, .8)
	# muretto verde con la rete alta tra i due campi, dalla scaletta in giù
	SG_RETE = [sg(SG_D, .6, 5.3), sg(SG_C, .6, .6)]; ferma_linea(SG_RETE, .12, 4.5, true); ferma_linea(SG_RETE, .12, .6)
	SG_FIANCHI = [[sg(SG_E1, 1.2, -.1), sg(SG_E1, 10.4, -.1)], [sg(SG_E2, 1.2, .1), sg(SG_E2, 10.0, .2)]]
	for l in SG_FIANCHI: ferma_linea(l, .08, 1.0)
	var c0 := sg(SG_E1, 10.3, .2); var c1 := sg(SG_E2, 9.8, .2); SG_CIMA = [[c0, c0.lerp(c1, .42)], [c0.lerp(c1, .58), c1]]
	for l in SG_CIMA: ferma_linea(l, .08, 1.0)
	for t: float in [.42, .58]: ferma(c0.lerp(c1, t), .3, .3, SG_ANG, 2.2)
	ferma(sg(SG_SPO, 0, 0), 10, 3, SG_ANG, 3.2); ferma(sg(SG_SPO, 14, 0), 1.6, 1.3, SG_ANG, 2.7)
	for l in SG_FARI: ferma(sg(l[0], l[1], l[2]), .16, .16, 0, 11.0)
	# basket e pallavolo sullo stesso cemento: le misure escono dalla stessa funzione degli altri campi
	var c := (sg(SG_D, 0, 0) + sg(SG_E2, 0, 0)) / 2
	_attrezzi(attrezzi_di("basket", 301, 174), c, SG_ANG + PI / 2); _attrezzi([{k = "rete", x = 0.0, y = 0.0, w = 102.0, s = 1.0, volley = true}], c, SG_ANG + PI / 2)
	_pulito([[494, 71], [506, 48], [556, 70], [569, 77], [552, 103], [541, 98], [526, 90], [518, 97], [497, 86]])
	_duro.append(PackedVector2Array([sg(SG_D, .4, 0), sg(SG_C, .4, 0), sg(SG_E2, 10, 0), sg(SG_E1, 10, 0)]))
	DECOR.append({x = c.x, y = c.y, r = 260.0, fisso = true, solo3d = true, lo = func(x: Ctx) -> void:
		x.save(); x.translate(c.x, c.y); x.rotate(SG_ANG + PI / 2); x.join("miter"); x.cap("butt"); x.fill_style = "#b9b6ae"; x.fill_rect(-133, -92, 266, 184); x.stroke_style = "rgba(90,88,82,.35)"; x.line_width = .5; x.begin_path()
		for i in 7: x.move_to(-132 + i * 44, -92); x.line_to(-132 + i * 44, 92)
		for j in 5: x.move_to(-133, -88 + j * 44); x.line_to(133, -88 + j * 44)
		x.stroke(); var K := celle_court(301, 174, 280, 150); hoops(x, K.w, K.h, K.s); x.stroke_style = "#d9a72e"; x.line_width = 1.0; x.stroke_rect(-90, -45, 180, 90); x.begin_path()
		for k: int in [-30, 0, 30]: x.move_to(k, -45); x.line_to(k, 45)
		x.stroke(); x.restore()})
var SG_RETE: Array = []
var SG_FIANCHI: Array = []
var SG_CIMA: Array = []

# ------------------------------------------------------------------ i giardini
const GIARD := [[612.5, 150.5], [611.5, 178], [604, 183.3], [597, 185.9], [577.5, 185.9], [568.1, 180.7], [560.4, 166.4], [547.3, 137.2], [535.5, 118.7], [534, 113], [553.2, 110.1], [574.6, 91.2], [583.6, 106.6], [588.2, 113.6]]
const GIARD_G1 := Vector2(551.1, 145.5)   # via Brigata Sassari
const GIARD_G2 := Vector2(572.3, 93.2)    # angolo di piazza Deledda
const SLARGO := Vector2(561.5, 126)
const SLARGO2 := Vector2(586, 164)
const SCUOLA_G := Vector2(590.6, 121.4)   # cancello della scuola, sotto i pilastri
const VIALI := [[[551.1, 145.5], [556, 137], [561.5, 126]], [[572.3, 93.2], [569, 104], [565, 116], [561.5, 126]], [[561.5, 126], [572, 126.5], [582, 123.5], [590.6, 121.4]], [[561.5, 126], [569, 140], [578, 153], [586, 164]]]
const GIOCHI := [["scivolo", 551.5, 117.5, 20.0], ["altalena", 547.5, 123.5, 60.0], ["casetta", 556.5, 113.8, -35.0], ["molla", 551.5, 122.5, 0.0], ["panca", 556.0, 119.0, 130.0]]
const AIUOLE := [[[565.5, 129.6], [571, 129.6], [574.5, 136], [570.8, 137.5]], [[568, 117.5], [572.5, 108], [577, 112.5], [576.5, 120.5], [569, 122.3]], [[577, 160.5], [573.5, 166.5], [579, 171.5], [582, 167.5]]]
const LAMP4 := [[553.3, 138.5], [566.6, 118.5], [568.8, 103], [577.5, 127.6], [567.5, 142.5], [583.5, 158.8], [557, 121.5], [586.5, 125.8]]
var GIARD_REC: Array = []
func _viale_d(p: Vector2) -> float:  # m dal vialetto più vicino
	var d := minf(p.distance_to(SLARGO) - 3.5, p.distance_to(SLARGO2) - 2.0)
	for l in VIALI: for i in l.size() - 1: d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(l[i][0], l[i][1]), Vector2(l[i + 1][0], l[i + 1][1]))))
	return d
func _giardini() -> void:
	GIARD_REC = pezzi_di(_poli(GIARD), [[q4(GIARD_G1.x, GIARD_G1.y), 1.7], [q4(GIARD_G2.x, GIARD_G2.y), 1.4]])
	for P in GIARD_REC: ferma_linea(Array(P), .16, 2.2)
	for g in [[GIARD_G1, 1.95, GIARD[7], GIARD[6]], [GIARD_G2, 1.65, GIARD[10], GIARD[11]]]:
		var d := (Vector2(g[3][0], g[3][1]) - Vector2(g[2][0], g[2][1])).normalized()
		for s: float in [-1, 1]: var p: Vector2 = g[0] + d * g[1] * s; ferma(q4(p.x, p.y), .3, .3, d.angle(), 2.6); GIARD_PIL.append([p, d.angle()])
	for t in GIOCHI: ferma(q4(t[1], t[2]), {altalena = 1.7, casetta = 1.0, panca = .8}.get(t[0], .6), {altalena = .5, casetta = .9, panca = .3}.get(t[0], .5), deg_to_rad(t[3]), 1.9 if t[0] == "casetta" else 1.0)
	for A in AIUOLE: for i in A.size(): ferma_linea([q4(A[i][0], A[i][1]), q4(A[(i + 1) % A.size()][0], A[(i + 1) % A.size()][1])], .16, .45)
	for l in LAMP4: ferma(q4(l[0], l[1]), .15, .15, 0, 4.0)
	# recinzione bassa ai lati dell'ingresso della scuola e i suoi due pilastri
	for l in SCUOLA_REC: ferma_linea([q4(l[0][0], l[0][1]), q4(l[1][0], l[1][1])], .15, 1.3)
	for p in SCUOLA_PIL: ferma(q4(p[0], p[1]), .35, .35, SCUOLA_ANG, 3.0)
	var P2 := PackedVector2Array(GIARD.map(func(p) -> Vector2: return Vector2(p[0], p[1]))); P2.append_array([Vector2(594, 127), Vector2(602.5, 124), Vector2(610.5, 149.5)])
	var messi: Array = []; var kk := 0
	for ij in 132:  # 20-25 alberi sparsi, lontani dai vialetti
		var i := ij % 11; var j := ij / 11
		var p := Vector2(534 + i * 7.4 + h2(i, j + 40) * 4.5, 92 + j * 8.0 + h2(j, i + 80) * 4.5); kk += 1
		if messi.size() >= 24 or not Geometry2D.is_point_in_polygon(p, P2) or _viale_d(p) < 2.8 or h2(kk, 77) < .22: continue
		var b := INF
		for k in P2.size(): b = minf(b, p.distance_to(Geometry2D.get_closest_point_to_segment(p, P2[k], P2[(k + 1) % P2.size()])))
		if b < 3.0 or GIOCHI.any(func(t) -> bool: return Vector2(t[1], t[2]).distance_to(p) < 3.6) or AIUOLE.any(func(A) -> bool: return Geometry2D.is_point_in_polygon(p, Geometry2D.offset_polygon(PackedVector2Array(A.map(func(q) -> Vector2: return Vector2(q[0], q[1]))), .8)[0])): continue
		messi.append(p); _albero(q4(p.x, p.y), 2.6 + h2(kk, 5) * 1.6, 1.15, 0 if kk % 4 else 3)
	_pulito(GIARD + [[594, 127], [602.5, 124], [610.5, 149.5]])
	DECOR.append({x = q4(574, 140).x, y = q4(574, 140).y, r = 620.0, fisso = true, solo3d = true, lo = _paint_giardini})
var GIARD_PIL: Array = []
const SCUOLA_ANG := 1.176
const SCUOLA_REC := [[[588.5, 114.9], [589.75, 118.6]], [[591.55, 124.1], [593.2, 127.4]]]
const SCUOLA_PIL := [[589.9, 119.1], [591.4, 123.6]]
func _paint_giardini(x: Ctx) -> void:
	x.fill_style = "#6c9a4a"; x.fill_path(_poli(GIARD + [[589, 115], [594, 127], [602.9, 124.4], [610.9, 150.2]])); x.cap("round"); x.join("round")
	for g in 2:
		x.stroke_style = ["#b7a98b", "#dccfb2"][g]; x.fill_style = ["#b7a98b", "#dccfb2"][g]
		for l in VIALI: x.line_width = [25.0, 21.0][g]; x.stroke_path(_poli(l), false)
		for s in [[SLARGO, 5.6], [SLARGO2, 3.6]]: var c := q4(s[0].x, s[0].y); x.begin_path(); x.arc(c.x, c.y, s[1] * PXM - 2 * g, 0, PI2); x.fill()
	var k := q4(552, 119.5); x.fill_style = "#c9996a"; x.begin_path(); x.arc(k.x, k.y, 62, 0, PI2); x.fill()  # terra morbida sotto i giochi
	x.fill_style = "#c3b9a4"; x.fill_path(_poli([[589, 115], [594, 127], [603.5, 123.5], [598, 110.5]]))

# ------------------------------------------------------------------ tutto insieme
func dopo_core() -> void:
	super(); _campi(); _praga(); _medie(); _stadio_vero(); _san_gavino(); _giardini()
	for z: Rect2 in [Rect2(1000, 555, 110, 75), Rect2(1085, 485, 65, 105), Rect2(1140, 450, 130, 155), Rect2(490, 45, 85, 60), Rect2(530, 88, 85, 100)]: _q_zone.append(Rect2(q4(z.position.x, z.position.y), z.size * PXM))
	for p in POIS: if p.c == 8 and p.n == "Gesù Bambino di Praga": p.giu = true  # il nome sotto l'icona: sopra finiva sulla strada e sembrava quello delle medie
	_luogo("Scuole medie", 7, 1065, 541, 1093.6, 551); _luogo("Palazzetto dello Sport", 7, 1131.7, 508, 1126, 529)
func _luogo(n: String, c: int, x: float, y: float, dx: float, dy: float) -> void:
	POIS.append({i = 9000 + POIS.size(), c = c, n = n, t = "", custom = "", x = q4(x, y).x, y = q4(x, y).y, door = {x = q4(dx, dy).x, y = q4(dx, dy).y, a = 0.0}, _ent = false})
