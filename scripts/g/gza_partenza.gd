extends "res://scripts/g/gy2_caccia.gd"
## 0.15.2: la partenza vera. D. terrazza sopra i portici di piazza Garibaldi, su cui si cammina (stesso sistema dei ponti: `br`, `lv` = 1 sopra,
## 0 sotto), con la scala e la porta del Teatro; piazza con l'isola nuova. E. dal Logudoro alla Curva del Gobbo. Santa Lucia.
## Vale solo con la città 3D accesa: il 2D resta com'era. Modelli in scripts/Partenza3D.gd. Misure in metri; s = lungo i portici da nord, v = verso la piazza.

class Terrazza extends Bridge:
	var P: Portico
	var L := 0.0
	var larga := 0.0
	var tratti: Array = []  # [s0, s1, quota]: pezzi in piano, in mezzo qualche gradino
	var scala := {}         # s0 piede, s1 cima, s2 fine del pianerottolo, v0, v1, qa, qb
	var ost: Array = []     # tavoli e fioriere [s0, s1, v0, v1]
	func sv(x: float, y: float) -> Vector2:
		var dx := x - P.x; var dy := y - P.y
		return Vector2(dx * P.c + dy * P.s + P.hl, dx * P.ox + dy * P.oy) / 10.0
	func xy(s: float, v: float) -> Vector2: return Vector2(P.x + P.c * (s * 10 - P.hl) + P.ox * v * 10, P.y + P.s * (s * 10 - P.hl) + P.oy * v * 10)
	func piano(s: float) -> float:
		for i in tratti.size() - 1:
			var g := gradini(i); var b: float = tratti[i][1]; var m := g.x * .14
			if s < b - m: return tratti[i][2]
			if s < b + m: return tratti[i][2] + g.y * (floorf((s - b + m) / .28) + 1)
		return tratti[-1][2]
	func gradini(i: int) -> Vector2: var d: float = tratti[i + 1][2] - tratti[i][2]; var n := maxi(1, ceili(absf(d) / .165 - .01)); return Vector2(n, d / n)
	func quota(x: float, y: float) -> float:
		var q := sv(x, y)
		if scala and q.y > larga: return scala.qb if q.x > scala.s1 else lerpf(scala.qa, scala.qb, clampf(ceilf((q.x - scala.s0) / (scala.s1 - scala.s0) * 26) / 26, 0, 1))
		return piano(clampf(q.x, 0, L))
	func sopra(x: float, y: float) -> bool:
		var q := sv(x, y)
		return (q.x > -.1 and q.x < L + .1 and q.y > -.1 and q.y < larga + .1) or (scala and q.x > scala.s0 - .4 and q.x < scala.s2 + .2 and q.y > larga and q.y < scala.v1 + .2)
	func libera(x: float, y: float, m: float) -> bool:
		var q := sv(x, y)
		if q.x > m + .1 and q.x < L - m - .1 and q.y > m and q.y < larga - .2 - m:
			for o in ost: if q.x > o[0] - m and q.x < o[1] + m and q.y > o[2] - m and q.y < o[3] + m: return false
			return true
		if scala.is_empty(): return false
		if q.x > scala.s1 + m and q.x < scala.s2 - m and q.y >= larga - .2 - m and q.y < scala.v1 - .1 - m: return true
		return q.y > scala.v0 + m and q.y < scala.v1 - .1 - m and q.x >= scala.s0 - .7 and q.x < scala.s2 - m
var TERRAZZE: Array[Terrazza] = []
const TEATRO_S := 41.0

func su_terrazza(o) -> bool: return o != null and o is E and o.lv == 1 and o.br is Terrazza
## metri tra il terreno e i piedi di chi sta sulla terrazza (lo leggono il 3D e le armi)
func alza(o) -> float: return o.br.quota(o.x, o.y) - quota(o.x, o.y) - scala_su(o.x, o.y) if not INT and su_terrazza(o) else 0.0

func dopo_core() -> void:
	super(); _partenza_ferma(); _comune_ferma()
	place_poi({n = "Bar Polo", c = 0, t = "cafe", x = 30259, y = 25153, dx = 30261, dy = 25160.2, a = PI / 2})
func carica() -> void:
	super(); _fai_terrazze()
	if citta3d > 0: player.a = 1.95
## partita nuova: si comincia guardando il Comune
func begin_game(step: int, pos = null) -> void:
	if step == 0 and citta3d > 0: player.a = 1.95
	super(step, pos)
func ritocca(ops: Array) -> Rect2: var r := super(ops); _fai_terrazze(); return r  # dall'editor: la terrazza segue il terreno
func _fai_terrazze() -> void:
	if GRADINATE.all(func(s) -> bool: return s.tipo != "logudoro"):
		var q := quota(302910, 251606); GRADINATE.append({a = q4(291, 159.5), b = q4(290.95, 157.9), hw = 1.75, n = 3, qa = q, qb = q + .45, tipo = "logudoro"})
	var nuove: Array[Terrazza] = []  # l'elenco si cambia in un colpo: lo leggono anche i thread della città
	for P: Portico in PORTICI:
		if not P.terr or P.dout < 15: continue
		var T := Terrazza.new(); T.P = P; T.L = P.hl / 5; T.larga = P.dout / 10; T.cx = P.cx; T.cy = P.cy; var gar: bool = P == PORTICI[0]
		var tagli: Array = [0.0, 15.0, 31.0, 34.0, 47.5, 61.0, 74.0, T.L] if gar else range(0, int(T.L), 14).map(func(a): return float(a)) + [T.L]
		for i in tagli.size() - 1:
			var h := -INF
			for k in 5:
				for v: float in [.3, T.larga]: var q := T.xy(lerpf(tagli[i], tagli[i + 1], k / 4.0), v); h = maxf(h, quota(q.x, q.y))
			T.tratti.append([tagli[i], tagli[i + 1], snappedf(h + 3.7, .01)])
		if gar:
			T.tratti[2][2] = (T.tratti[1][2] + T.tratti[3][2]) / 2
			var pie := T.xy(23.8, 5.1); T.scala = {s0 = 24.3, s1 = 31.3, s2 = 33.6, v0 = T.larga, v1 = T.larga + 2.1, qa = quota(pie.x, pie.y), qb = T.tratti[2][2]}
			for k in 4: T.ost.append([44.5 + k * 3.2, 45.9 + k * 3.2, 2.0, 3.2])  # tavoli del ristorante
			for p in POIS:
				if p.n == "Il Teatro": var d := T.xy(TEATRO_S, .9); p.su3d = {x = d.x, y = d.y, q = T.piano(TEATRO_S)}; p.erase("door3d")
		nuove.append(T)
	TERRAZZE = nuove

# ------------------------------------------------------------------ sopra e sotto
func upd_lv(o: E) -> void:
	if not _t3d or INT:
		if o.br is Terrazza: o.br = null; o.lv = -1
	else:
		if su_terrazza(o):
			if o.br.sopra(o.x, o.y): return
			o.br = null; o.lv = -1
		for T in TERRAZZE:
			if absf(o.x - T.cx) > T.P.r + 30 or absf(o.y - T.cy) > T.P.r + 30: continue
			var q := T.sv(o.x, o.y); var S := T.scala
			if S and q.x > S.s0 - .3 and q.x < S.s0 + 1.4 and q.y > S.v0 and q.y < S.v1 and o.model == "": o.br = T; o.lv = 1; o.br_set = true; return
			if q.x > 0 and q.x < T.L and q.y > -.2 and q.y < T.larga: o.br = T; o.lv = 0; o.br_set = true; return
		if o.br is Terrazza: o.br = null; o.lv = -1
	super(o)
func br_blk(o: E, x: float, y: float, r: float) -> bool: return false if o.br is Terrazza else super(o, x, y, r)
func free_circle(x: float, y: float, r: float) -> bool:
	if not INT and su_terrazza(cur_o):
		var T: Terrazza = cur_o.br
		if T.libera(x, y, .35): return true
		if T.scala and T.sv(x, y).x < T.scala.s0: var o := cur_o; cur_o = null; var ok := super(x, y, r); cur_o = o; return ok and T.sv(x, y).y > T.larga
		return false
	return super(x, y, r)
var _liv: E = null  # chi sta saltando
func livello(x: float, y: float) -> float:
	var o: E = _liv if _liv else cur_o
	return o.br.quota(x, y) if not INT and su_terrazza(o) and o.br.sopra(x, y) else super(x, y)
func salto_trova(o: E, dx: float, dy: float, corsa: float, versi := SBIECO) -> Dictionary: _liv = o; var S := super(o, dx, dy, corsa, versi); _liv = null; return S
func salto_avanza(o: E, dt: float) -> void: _liv = o; super(o, dt); _liv = null
## dalla terrazza: la ringhiera si scavalca (e sotto si cade), il resto no
func ostacolo(x: float, y: float, r: float) -> float:
	if INT or not su_terrazza(cur_o): return super(x, y, r)
	var T: Terrazza = cur_o.br
	if T.libera(x, y, .35): return 0.0
	var q := T.sv(x, y); var bordo: float = T.scala.v1 if T.scala and q.x > T.scala.s0 - .7 and q.x < T.scala.s2 + .7 else T.larga
	if q.y > bordo + .7 or (T.scala and q.x < T.scala.s0 and q.y > T.larga): var o := cur_o; cur_o = null; var h := super(x, y, r); cur_o = o; return h
	return 1.0 if q.y > T.larga - .6 and q.x > .4 and q.x < T.L - .4 else INF

# ------------------------------------------------------------------ colpi: la soletta li ferma
func piedi(o) -> float: return super(o) + alza(o)
func _cima(x: float, y: float) -> float:
	if _t3d:
		for T in TERRAZZE:
			var q := T.sv(x, y)
			if q.x > 0 and q.x < T.L and q.y > 0 and q.y < T.larga: return T.piano(q.x) - .3
	return super(x, y)
func _pendenza_tiro(chi: E, a: float) -> float: return 0.0 if su_terrazza(chi) else super(chi, a)
func vola(chi: E, x: float, y: float, z0: float, a: float, pend: float, L: float) -> Dictionary:
	var R := super(chi, x, y, z0, a, pend, L)
	if INT or not _t3d: return R
	var d := Vector2.from_angle(a)
	for T in TERRAZZE:
		if absf(x - T.cx) > T.P.r + L or absf(y - T.cy) > T.P.r + L: continue
		var s := 0.0; var lato := 0.0
		while s < R.d:
			var q := T.sv(x + d.x * s, y + d.y * s)
			if q.x > 0 and q.x < T.L and q.y > 0 and q.y < T.larga:
				var l := signf(z0 + pend * s / PXM - T.piano(q.x) + .15)
				if lato != 0 and l != lato: R.d = s; R.cosa = "muro"; break
				lato = l
			s += 3
	return R

# ------------------------------------------------------------------ porte di sopra e di sotto; chi insegue prende la scala
var _cerco := false
func porta_vera(p: Dictionary):
	if _cerco and p.has("su3d") != su_terrazza(player) and (p.has("su3d") or su_terrazza(player)): return null
	return super(p)
func near_door(): _cerco = _t3d; var d = super(); _cerco = false; return d
var _da_su: Terrazza = null
func enter_door(d) -> void: _da_su = player.br if su_terrazza(player) else null; super(d)
func exit_interior() -> void:
	var T := _da_su; _da_su = null; var p: Dictionary = int_return; super()
	if T and _t3d and not INT: player.x = p.x; player.y = p.y; player.br = T; player.lv = 1; cam_x = p.x; cam_y = p.y
func insegui(f: E, dx: float, dy: float, d: float, v: float, dt: float) -> void:
	var a := su_terrazza(f); var b := su_terrazza(player)
	if not _t3d or INT: super(f, dx, dy, d, v, dt); return
	if not (a or b):  # tutti e due a terra: la scala in mezzo si gira
		for t in TERRAZZE:
			if t.scala.is_empty() or Vector2(f.x - t.cx, f.y - t.cy).length() > t.P.r + 100: continue
			var F: Vector2 = t.sv(f.x, f.y); var P2: Vector2 = t.sv(f.x + dx, f.y + dy); var s0: float = t.scala.s0 + .5; var s1: float = t.scala.s2 + .8
			if Geometry2D.segment_intersects_segment(F, P2, Vector2(s0, 3.2), Vector2(s1, 6.3)) == null and Geometry2D.segment_intersects_segment(F, P2, Vector2(s0, 6.3), Vector2(s1, 3.2)) == null: continue
			var capo: float = s1 + 1.6 if F.x + P2.x > s0 + s1 else s0 - 1.2
			var w: Vector2 = t.xy(capo, 2.2 if (P2.y if absf(F.x - capo) < .5 else F.y) < 4.7 else 7.3); dx = w.x - f.x; dy = w.y - f.y; d = maxf(1, Vector2(dx, dy).length())
		super(f, dx, dy, d, v, dt); return
	var T: Terrazza = f.br if a else player.br
	if T.scala and Vector2(player.x - f.x - dx, player.y - f.y - dy).length() < 60:
		var S := T.scala; var vm: float = (S.v0 + S.v1) / 2; var sm: float = (S.s1 + S.s2) / 2; var qf := T.sv(f.x, f.y); var qp := T.sv(player.x, player.y)
		var fs := a and qf.y > T.larga - .3; var ps := b and qp.y > T.larga - .3; var M := Vector2.INF
		if not a: M = Vector2(S.s0 + .6, vm) if qf.y > S.v0 + .3 and qf.y < S.v1 and qf.x > S.s0 - 1.6 else Vector2(S.s0 - 1.1, vm)
		elif fs and not (ps and (qf.x < S.s1 or qp.x < S.s1)): M = Vector2(sm, T.larga - 1.2) if b and absf(qf.x - sm) < .4 else (Vector2(sm, vm) if b else Vector2(S.s0 - 1, vm))
		elif not fs and (ps or not b): M = Vector2(sm, vm) if absf(qf.x - sm) < .4 else Vector2(sm, 2.0)
		if M != Vector2.INF: var q := T.xy(M.x, M.y); dx = q.x - f.x; dy = q.y - f.y; d = maxf(1, Vector2(dx, dy).length())
	var c0 := cur_o; cur_o = f if a else null; super(f, dx, dy, d, v, dt); cur_o = c0; upd_lv(f)

# ------------------------------------------------------------------ D. la piazza: isola a riquadri, aiuole, auto in diagonale
const ISOLA := [[294.9, 172.3], [307.2, 169.7], [341.0, 233.2], [342.0, 240.0], [341.1, 241.4], [337.4, 243.2], [334.3, 243.1]]
const AIUOLA_SUD := [[329.2, 233.3], [333.4, 236.4], [337.7, 236.2], [340.3, 232.6], [341.3, 239.9], [340.6, 241.0], [337.3, 242.6], [334.6, 242.5]]
const AIUOLA_NORD := [[296.0, 173.3], [306.5, 171.0], [309.0, 176.2], [300.4, 181.0]]
const ALBERONE := [301.6, 175.6]
const PALMA := [305.6, 174.6]
const POSTI_S := [3.0, 21.0, 36.5, 46.0, 50.5, 84.0]  # da, a, da, a...: in mezzo la scala e le strisce
var GAR_PARK: Array = []
func gar(s: float, v: float) -> Vector2: return Vector2(PORT_V[0][0] + POR_U[0] * s + POR_O[0] * v, PORT_V[0][1] + POR_U[1] * s + POR_O[1] * v) * PXM
func posti_gar() -> Array:  # [punto, verso]: a 45 gradi, il muso verso i portici
	var out := []; var a := atan2(-POR_O[1] - POR_U[1], -POR_O[0] - POR_U[0])
	for i in range(0, POSTI_S.size(), 2):
		var s: float = POSTI_S[i] + 1.8
		while s < POSTI_S[i + 1] - 1.5: out.append([gar(s, 6.5), a]); s += 3.5
	return out
func _partenza_ferma() -> void:
	if PORTICI.is_empty(): return
	PORTICI[0].terr = true
	_q_zone.append(Rect2(q4(262, 120), Vector2(900, 1420)))
	for P: Portico in PORTICI:
		if P.terr: ferma(Vector2(P.x, P.y) - Vector2(P.ox, P.oy) * 17, P.hl / 10, 1.55, P.ang, INF); break  # il muro in fondo ai portici
	var sc := gar(29.65, 5.05); ferma(sc, 4.0, 1.0, atan2(POR_U[1], POR_U[0]), INF)
	for A in [AIUOLA_SUD, AIUOLA_NORD]: var q: Array = A.map(func(p) -> Vector2: return q4(p[0], p[1])); q.append(q[0]); ferma_linea(q, .2, .5)
	ferma(q4(ALBERONE[0], ALBERONE[1]), .4, .4, 0, INF); ferma(q4(PALMA[0], PALMA[1]), .25, .25, 0, INF)
	for d in DECOR: if Vector2(d.x, d.y).distance_to(Vector2(FONT_GAR[0], FONT_GAR[1]) * PXM) < 1 and d.r == 70: d.solo2d = true  # la fontana non c'è più
	var c := gar(43, 12); DECOR.append({x = c.x, y = c.y, r = 620.0, fisso = true, solo3d = true, lo = _paint_gar})
func _paint_gar(x: Ctx) -> void:
	# isola a grandi riquadri chiari, grigio e bianco
	var I := PackedVector2Array(ISOLA.map(func(p) -> Vector2: return q4(p[0], p[1]))); x.save(); x.begin_path(); x.path(I, true); x.clip(); x.fill_style = "#e9e5db"; x.fill_path(I)
	for i in range(-2, 22):
		for j in range(-2, 8):
			if (i + j) & 1: continue
			x.fill_style = "#c6c3bb" if posmod(i * 3 + j, 4) else "#b9b6ae"; x.begin_path()
			for e in [[0, 0], [1, 0], [1, 1], [0, 1]]: var q := gar((i + e[0]) * 4.2, 13 + (j + e[1]) * 4.2); x.line_to(q.x, q.y)
			x.close_path(); x.fill()
	x.restore(); x.stroke_style = "#d8d2c4"; x.line_width = 3; x.begin_path(); x.path(I, true); x.stroke()
	for A in [AIUOLA_SUD, AIUOLA_NORD]: x.fill_style = "#5b4a34"; x.fill_path(PackedVector2Array(A.map(func(p) -> Vector2: return q4(p[0], p[1]))))
	# la fascia davanti ai portici: via le righe di prima, stalli blu in diagonale
	var fascia := PackedVector2Array([gar(-2, 4.05), gar(90, 4.05), gar(90, 9.4), gar(-2, 9.4)]); x.fill_style = ROADCOL[4]; x.fill_path(fascia)
	x.fill_style = "#c9bfa9"; x.fill_path(PackedVector2Array([gar(21.8, 4.05), gar(35.6, 4.05), gar(34.8, 7.0), gar(22.6, 7.0)]))  # marciapiede attorno alla scala
	x.stroke_style = "#3f6fb5"; x.line_width = 1.5; x.begin_path()
	for q in posti_gar():
		for k: float in [-1.0, 1.0]:
			var w := Vector2(POR_U[0], POR_U[1]) * 17.5 * k; var e := Vector2.from_angle(q[1]) * 29; var a: Vector2 = q[0] + w + e; var b: Vector2 = q[0] + w - e; x.move_to(a.x, a.y); x.line_to(b.x, b.y)
	x.stroke(); x.fill_style = "rgba(240,238,230,.88)"
	for i in 9:  # strisce pedonali in mezzo e in fondo a nord
		for z in [[47.0, 4.4], [-1.6, 4.4]]: var v: float = z[1] + i * 1.15; x.fill_path(PackedVector2Array([gar(z[0], v), gar(z[0] + 2.8, v), gar(z[0] + 2.8, v + .55), gar(z[0], v + .55)]))
func cambia_modo() -> void:
	super()
	if PARK_SLOTS.is_empty(): return
	if GAR_PARK.is_empty(): GAR_PARK = [PARK_SLOTS, posti_gar().map(func(q) -> Dictionary: return {x = q[0].x, y = q[0].y, a = q[1], full = h2(int(q[0].x), 3) < .72, car = null})]
	for l in GAR_PARK:
		for q in l:
			if q.car and cars.has(q.car) and q.car != player.in_car and not q.car.ai: cars.erase(q.car)
			q.car = null
	PARK_SLOTS = GAR_PARK[int(_t3d)]

# ------------------------------------------------------------------ E. dal Logudoro alla Curva del Gobbo, e Santa Lucia (modelli in Partenza3D.palazzi)
const COM_ISOLA := [[204.6, 145], [205.3, 152.4], [206.6, 155.5], [208.5, 156], [210.3, 165.8], [210.7, 169.3], [216.6, 169.5], [218.6, 168.2], [216, 164.3], [210.6, 155.6], [208, 150.5]]
const COM_AIUOLA := [[213, 175], [225.5, 174.8], [229, 176], [226, 182.5], [216.3, 189]]
const COM_ALBERI := [[212.4, 162.5, 2.5, 2], [217.5, 180.5, 3.3, 0], [222.6, 178.2, 2.9, 0], [206.4, 118.5, 4.8, 2], [277.3, 162.2, 2.5, 2], [293.4, 161.9, 2.6, 2], [304.6, 159.6, 2.3, 2]]  # x, y, raggio, tipo
const COM_PALME := [[206.3, 151.0, 8.0], [214.4, 167.0, 5.5], [214.8, 177.4, 9.5], [226.3, 177.0, 6.5]]
const COM_MASSI := [[212.0, 167.6, .7], [209.2, 156.9, .5], [215.8, 176.0, .8], [219.6, 176.0, .6], [224.3, 180.6, .7]]
const COM_CESP := [[209.9, 158.6, .7], [211.8, 168.5, .8], [215.9, 168.4, .6], [217.6, 176.4, .9], [221.2, 175.8, .7], [224.5, 176.2, .8], [219.5, 184.0, .9], [205.8, 148.4, .6]]
const COM_DIVIETI := [[225.3, 172.6, -PI / 2], [218.0, 167.5, .5]]
const POL_MURO := [[229.7, 155.6], [230.4, 160.2], [233.0, 163.4], [237.3, 165.0], [243.5, 164.7]]
const POLO_TAV := [[253.8, 162.3], [256.2, 162.1], [258.4, 161.9], [263.8, 161.5], [266.2, 161.3]]
const LOG_BUS := [285.0, 163.4]
const LUCIA_C := [447.0, 578.0]
const COM_AUTO := [[207.35, 159.0], [208.45, 164.3]]          # polizia locale, accanto al Comune
const CONDO_AUTO := [[223.0, 101.5], [223.0, 106.0], [223.0, 115.9], [223.1, 120.3], [223.2, 124.3], [223.3, 131.2], [223.3, 135.7]]  # 0.16.1: la casetta a 30219,25142 è stata tolta
const DISCESA_AUTO := [[260.8, 126.5], [261.0, 130.0], [261.2, 137.0]]
var COM_PARK: Array = []
func _comune_ferma() -> void:
	_q_zone.append(Rect2(q4(180, 90), Vector2(1360, 1000))); _q_zone.append(Rect2(q4(440, 550), Vector2(270, 400)))
	var giro := func(L: Array) -> Array: return L.map(func(p) -> Vector2: return q4(p[0], p[1]))
	for t in COM_ALBERI: ferma(q4(t[0], t[1]), .3, .3, 0, INF)
	for t in COM_PALME: ferma(q4(t[0], t[1]), .25, .25, 0, INF)
	for t in COM_MASSI: ferma(q4(t[0], t[1]), t[2] * .7, t[2] * .7, 0, .6)
	ferma_linea(giro.call(POL_MURO), .13, 1.3)
	for v in POLO_TAV: ferma(q4(v[0], v[1]), .4, .4, 0, .8)
	for v in [[281.0, 161.6], [299.5, 160.4]]: ferma(q4(v[0], v[1]), .9, .25, 0, .5)
	ferma(q4(LUCIA_C[0], LUCIA_C[1]), 1.95, 1.8, 0, INF)
	var c := q4(215, 150); DECOR.append({x = c.x, y = c.y, r = 620.0, fisso = true, solo3d = true, lo = _paint_comune})
func _paint_comune(x: Ctx) -> void:
	var P := func(L: Array) -> PackedVector2Array: return PackedVector2Array(L.map(func(p) -> Vector2: return q4(p[0], p[1])))
	x.fill_style = ROADCOL[4]; x.fill_path(P.call([[206, 155], [208.6, 155.8], [210.5, 166], [208.2, 166.4]]))  # dove sta la polizia locale
	for A in [COM_ISOLA, COM_AIUOLA]: x.fill_style = "#86a25a"; x.fill_path(P.call(A))
	# marciapiedi larghi: davanti a bar e commissariato e davanti al Logudoro
	for A in [[[230.2, 156], [231.0, 160.0], [233.4, 163], [237.5, 164.6], [245, 165.6], [262, 166.2], [268.6, 165], [269.2, 158.4], [250, 160.3], [237.5, 161.5], [232.5, 158]], [[273.4, 157.8], [275.4, 165.2], [290, 164.6], [307, 161.0], [311.5, 157.8], [311.5, 156.4]]]: x.fill_style = "#c9bfa9"; x.fill_path(P.call(A)); x.stroke_style = "#b3a892"; x.line_width = 1; x.begin_path(); x.path(P.call(A), true); x.stroke()
	# parcheggio davanti ai condomini e sulla discesa
	x.fill_style = "#8d8880"; x.fill_path(P.call([[220.9, 99], [225.3, 98.6], [226.2, 121], [226.4, 140], [221.2, 140]])); x.stroke_style = "#e8e5db"; x.line_width = 1.3; x.begin_path()
	for i in 9: var y := 99.6 + i * 4.5; var a := q4(221.1, y + 3.4); var b := q4(224.9, y - .4); x.move_to(a.x, a.y); x.line_to(b.x, b.y)
	for i in 5: var y := 124.7 + i * 3.5; var a := q4(258.4, y); var b := q4(263.4, y); x.move_to(a.x, a.y); x.line_to(b.x, b.y)
	x.stroke()
func cant_update() -> void:
	super()
	if _t3d and not INT and COM_PARK.is_empty(): _comune_auto()
func _comune_auto() -> void:
	var metti := func(L: Array, ang: float, seme: int, col := "") -> void:
		for i in L.size():
			var v := q4(L[i][0], L[i][1]); var c := make_car(v.x, v.y, ang + (h2(i, seme + 1) - .5) * .06, "", col if col else CARCOLS[int(h2(i, seme + 2) * CARCOLS.size())]); c.model = "berlina" if col else ["panda", "berlina", "panda", "pickup"][int(h2(i, seme + 3) * 4)]; c.keep = true; cars.append(c); COM_PARK.append(c)
	metti.call(COM_AUTO, atan2(17, 3.5), 51, "#f2f4f6"); metti.call(CONDO_AUTO, -PI / 4, 61); metti.call(DISCESA_AUTO, 0.0, 71)
