extends "res://scripts/g/g9_intro.gd"
## ospstrade.js (0.25–0.26): le strade dell'ospedale come sono davvero. Via Roma sotto, la salitina (via San Michele) fino al bivio,
## la strada interna passando dalla sbarra di Rai (unico passaggio in macchina), 10 posti lungo il muraglione, la piazzetta di
## Santi Cosma e Damiano col secondo ingresso, il parcheggio grande con la sbarra a pagamento, il lato ovest a senso unico in uscita.

const CADUTA_MURAGLIONE := false  # true: chi sfonda la ringhiera a tutta velocità cade sulla strada di sotto
const P_PARK := 2  # euro della sbarra del parcheggio grande

## muri: solidi per tutti, poligoni sottili lungo una spezzata. 0.13.4: alt = altezza in m (INF = non si scavalca); un punto può
## avere la sua, [x, y, altezza], e tra due punti il muro sale o scende
func wall_line(pts: Array, th: float, alt := INF) -> Array:
	var out: Array = []
	for i in range(1, pts.size()):
		var a := Mm(pts[i - 1][0], pts[i - 1][1]); var b := Mm(pts[i][0], pts[i][1]); var L := Vector2(b.x - a.x, b.y - a.y).length()
		add_solid(box_poly((a.x + b.x) / 2, (a.y + b.y) / 2, atan2(b.y - a.y, b.x - a.x), L / 2 + th, th), pts[i - 1][2] if pts[i - 1].size() > 2 else alt, pts[i][2] if pts[i].size() > 2 else alt); out.append(a)
	out.append(Mm(pts[-1][0], pts[-1][1])); return out

## sbarramenti solo per la macchina del giocatore (bollardi, sbarre abbassate, recinzione): a piedi si passa. Spessi apposta
var CARBLK: Array = []
var _cb: Array = []
var FOOTBLK: Array = []
func car_blk(p1: Array, p2: Array, r: float, on := Callable()) -> Dictionary:
	var a := Mm(p1[0], p1[1]); var b := Mm(p2[0], p2[1])
	var s := {x1 = a.x, y1 = a.y, x2 = b.x, y2 = b.y, r = r, on = on, cx = (a.x + b.x) / 2, cy = (a.y + b.y) / 2, R = Vector2(b.x - a.x, b.y - a.y).length() / 2 + r + 40}
	CARBLK.append(s); _cb.append([a.x, a.y, b.x, b.y, r]); return s
## 0.13.4: sbarre che fermano anche chi va a piedi (sottili come sono davvero: quelle per le auto sono spesse apposta)
func foot_blk(p1: Array, p2: Array, alt: float, on: Callable) -> void:
	var s := car_blk(p1, p2, 4, on); CARBLK.pop_back(); _cb.pop_back(); s.alt = alt; FOOTBLK.append(s)
func blk_hit(L: Array, x: float, y: float, r: float) -> bool:
	for s in L:
		if absf(x - s.cx) > s.R or absf(y - s.cy) > s.R: continue
		if (not s.on.is_valid() or s.on.call()) and seg_d2(x, y, s.x1, s.y1, s.x2, s.y2) < (s.r + r) * (s.r + r): return true
	return false
func _cel_bit(x: float, y: float) -> int:
	var v := super(x, y)
	return v & ~1 if v & 1 and _seg_zona("B", _cb, x, y) else v
func car_blocked(x: float, y: float) -> bool:
	if super(x, y): return true
	return not INT and cur_o and cur_o == player.in_car and blk_hit(CARBLK, x, y, 0)
## la sbarra abbassata ferma anche chi va a piedi (si passa dal pedonale accanto al gabbiotto, o si scavalca)
func free_circle(x: float, y: float, r: float) -> bool:
	if not super(x, y, r): return false
	return INT or not blk_hit(FOOTBLK, x, y, r)
func ostacolo(x: float, y: float, r: float) -> float:
	var h := super(x, y, r)
	if not INT:
		for s in FOOTBLK: if blk_hit([s], x, y, r): h = maxf(h, s.alt)
	return h

var MUR_PTS: Array = []
var MUR: Array = []
var SB_TIP := {}
var SB_MURO: Array = []
var SB_BOLL: Array = []
var SLOTS: Array = []
var OSP_DOOR2 := {}
var PIAZZETTA: Array = []
var PB_M: Array = []
var PB := {}
var PB_REC: Array = []
var SALITA: Array = []
var DISCESA: Array = []
var DISC_BB := Rect2()
var OW_GATES: Array = []

func OGG_DATI_ORIG(id: String) -> Array: return get("OGG_ORIG").get(id, P(id))
func dopo_core() -> void:
	super()
	MUR_PTS = P("osp.muraglione"); MUR = wall_line(MUR_PTS, 8, 1.0)  # 0.13.5: ringhiera; dal basso non si sale perché il piano è più alto (livello)
	var sb0: Array = OGG_DATI_ORIG("osp.sbarra_rai"); SB_TIP = {x = sb0[0] * PXM, y = sb0[1] * PXM + SB.len}  # il muretto dopo la sbarra resta dov'è
	SB_MURO = P("osp.muro_sbarra_fine"); SB_BOLL = P("osp.bollardi_pedonale")
	wall_line([[SB_MURO[0], (SB_TIP.y + 8) / PXM], SB_MURO], 8, 1.0); MURETTI3D.append([SB_MURO[0] * PXM, SB_TIP.y + 12, SB_MURO[0] * PXM, SB_MURO[1] * PXM, .5, 1.0, "#bdb5a4"])
	for ab in SB_BOLL: car_blk(ab[0], ab[1], 8)
	var sb_blk := [SB.x / PXM, SB.y / PXM]; var sb_fin := [sb_blk[0] + cos(SB.a) * SB.len / PXM, sb_blk[1] + sin(SB.a) * SB.len / PXM]
	var sb_giu := func() -> bool: return SB.open < .7
	car_blk(sb_blk, sb_fin, 12, sb_giu); foot_blk(sb_blk, sb_fin, 1.0, sb_giu)
	SB.wait = 0.0
	# dopo la sbarra: 10 posti auto lungo il muraglione, sei occupati
	for s in P("osp.posti_auto"): SLOTS.append({x = s[0] * PXM, y = s[1] * PXM, a = float(s[2])})
	var k := 0
	for i in [1, 2, 4, 5, 7, 9]:
		var s: Dictionary = SLOTS[i]; var q := Vector2(s.x, s.y); var m := q; var dm := INF
		for j in range(1, MUR_PTS.size()):  # 0.13.5: in 3D il muraglione è alto davvero, il muso non deve spuntare dalla faccia
			var v := Geometry2D.get_closest_point_to_segment(q, Vector2(MUR_PTS[j - 1][0], MUR_PTS[j - 1][1]) * PXM, Vector2(MUR_PTS[j][0], MUR_PTS[j][1]) * PXM)
			if v.distance_to(q) < dm: dm = v.distance_to(q); m = v
		if citta3d > 0: q += (q - m).normalized() * maxf(0.0, 30.0 - dm)
		var c := make_car(q.x, q.y, s.a + (PI if k % 2 else 0.0), "", pick(CARCOLS)); c.model = pick(["panda", "berlina", "berlina", "pickup"]); c.keep = true; cars.append(c); k += 1
	# piazzetta di Santi Cosma e Damiano e secondo ingresso dell'ospedale
	var pd: Array = P("osp.porta_piazzetta"); OSP_DOOR2 = wall_door(pd[0], pd[1], 0, 1)
	POIS.append({i = 9003 + POIS.size(), c = 4, n = "Ospedale · ingresso della piazzetta", t = "hospital", custom = "ospedale2", x = OSP_DOOR2.x, y = OSP_DOOR2.y - 30, door = OSP_DOOR2, int = H0})
	for p in P("osp.piazzetta"): PIAZZETTA.append(Vector2(p[0] * PXM, p[1] * PXM))
	# parcheggio grande: sbarra automatica a pagamento all'ingresso, recinto per le auto
	PB_M = P("osp.sbarra_parcheggio"); PB = {x = PB_M[0] * PXM, y = PB_M[1] * PXM, a = PB_M[2] if PB_M.size() > 2 else PI / 2, len = 62.0, open = 0.0, wait = 0.0, paid = 0, warn = 0}
	var pb_fin := [PB_M[0] + cos(PB.a) * 6.2, PB_M[1] + sin(PB.a) * 6.2]; var pb_ini := [PB_M[0], PB_M[1]]; PB_M = OGG_DATI_ORIG("osp.sbarra_parcheggio")
	wall_line([[PB_M[0], PB_M[1] - 1], [PB_M[0], PB_M[1] - 4]], 8, 1.0); MURETTI3D.append([PB_M[0] * PXM, (PB_M[1] - 1) * PXM, PB_M[0] * PXM, (PB_M[1] - 4) * PXM, .5, 1.0, "#bdb5a4"])
	var n0 := CARBLK.size()
	var pb_giu := func() -> bool: return PB.open < .7
	car_blk(pb_ini, pb_fin, 12, pb_giu); foot_blk(pb_ini, pb_fin, 1.0, pb_giu)
	for ab in P("osp.recinto_parcheggio"): car_blk(ab[0], ab[1], 10)
	PB_REC = CARBLK.slice(maxi(n0, CARBLK.size() - 4))
	for p in P("osp.salita"): SALITA.append(Vector2(p[0] * PXM, p[1] * PXM))
	# lato ovest a senso unico (0.26): la discesa a sud della piazzetta passa dentro un edificio per 16 m in OSM, qui si apre un corridoio
	for p in P("osp.discesa"): DISCESA.append(Vector2(p[0] * PXM, p[1] * PXM))
	DISC_BB = Rect2(DISCESA[3].x - 400, DISCESA[3].y - 400, 800, 800)
	for gg in P("osp.paletti_uscita"):
		var m := Mm(gg[0][0], gg[0][1]); var ux: float = gg[1][0]; var uy: float = gg[1][1]
		var g := {x = m.x, y = m.y, ux = ux, uy = uy, px = -uy, py = ux, hw = float(gg[2]) * PXM, open = 0.0, warn = -99.0}
		g.out = func() -> bool:
			var c = player.in_car
			if not c or c.heli or c.plane: return false
			return c.vx * ux + c.vy * uy < -15 and Vector2(c.x - g.x, c.y - g.y).length() < 160
		car_blk([(g.x - g.px * g.hw) / PXM, (g.y - g.py * g.hw) / PXM], [(g.x + g.px * g.hw) / PXM, (g.y + g.py * g.hw) / PXM], 10, func() -> bool:
			return not g.out.call() and not (g.open > .6 and player.in_car and player.in_car.vx * ux + player.in_car.vy * uy < 0))
		OW_GATES.append(g)
	var m4 := Mm(MUR_PTS[4][0], MUR_PTS[4][1])
	DECOR.append({x = m4.x, y = m4.y, r = 700, fisso = true, misto = true, lo = _strade_lo})
	DECOR.append({x = m4.x, y = m4.y, r = 700, solo2d = true, hi = _strade_hi})
	DECOR.append({x = PB.x, y = PB.y + 300, r = 520, fisso = true, solo2d = true, lo = func(x: Ctx) -> void:
		x.save(); x.stroke_style = "rgba(60,60,60,.85)"; x.line_width = 2; x.set_line_dash([3, 3])
		for s in PB_REC: x.begin_path(); x.move_to(s.x1, s.y1); x.line_to(s.x2, s.y2); x.stroke()
		x.set_line_dash([]); x.restore()})
	DECOR.append({x = PB.x, y = PB.y, r = 120, mobile = true, solo2d = true, hi = func(x: Ctx) -> void:
		draw_bar_arm(x, PB); var mm := Mm(PB_M[0] - 1.5, PB_M[1] - 1.8); x.fill_style = "rgba(0,0,0,.3)"; x.fill_rect(mm.x - 3, mm.y - 2, 8, 8); x.fill_style = "#2c5aa0"; x.fill_rect(mm.x - 4, mm.y - 4, 8, 8)
		x.fill_style = "#fff"; x.font("800 5px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_text("P", mm.x, mm.y); x.fill_style = "#f2b632"; x.font("700 3px Rubik, sans-serif"); x.fill_text(str(P_PARK) + " €", mm.x, mm.y + 5.5)})
	DECOR.append({x = DISCESA[1].x + 150, y = DISCESA[1].y + 130, r = 520, mobile = true, solo2d = true, hi = _paletti})

## la discesa si apre (solo dove i muri non sono "duri")
func solid_at(x: float, y: float, car := false) -> bool:
	var r := super(x, y, car)
	if r and not SOLID_HARD and DISC_BB.has_point(Vector2(x, y)):
		for i in range(1, DISCESA.size()):
			if seg_d2(x, y, DISCESA[i - 1].x, DISCESA[i - 1].y, DISCESA[i].x, DISCESA[i].y) < 289: return false
	return r

## la sbarra si alza per le auto del traffico che arrivano; per la tua solo se ti fermi un attimo davanti (Rai deve vederti)
func sb_tick(dt: float) -> void:
	var up := false
	for k in cars:
		if k == player.in_car or k.ai == "": continue
		if absf(k.x - SB.x) < 200 and absf(k.y - SB.y) < 200 and Vector2(k.x - SB.x, k.y - SB.y).length() < 170: up = true; break
	var c = player.in_car if player.in_car and not player.in_car.heli else null
	if c and Vector2(c.x - SB.x, c.y - SB.y).length() < 150:
		if Vector2(c.vx, c.vy).length() < 70: SB.wait += dt
		if SB.wait > .5 or SB.open > .5: up = true
	else: SB.wait = 0.0
	SB.open += ((1.0 if up else 0.0) - SB.open) * minf(1, dt * (3.0 if up else 1.2))
func pb_tick(dt: float) -> void:
	var c = player.in_car if player.in_car and not player.in_car.heli else null; var up := false
	for k in cars:
		if k == player.in_car or k.ai == "": continue
		if absf(k.x - PB.x) < 160 and absf(k.y - PB.y) < 160: up = true; break
	if c and Vector2(c.x - PB.x - cos(PB.a) * 30, c.y - PB.y - sin(PB.a) * 30).length() < 120:
		var inside: bool = (c.x - PB.x) * sin(PB.a) - (c.y - PB.y) * cos(PB.a) > 8
		if Vector2(c.vx, c.vy).length() < 80: PB.wait += dt
		if PB.wait > .4 and not PB.paid:
			if inside: PB.paid = 1  # si esce gratis
			elif player.money >= P_PARK: give_money(-P_PARK, "Parcheggio"); PB.paid = 1; sfx("pick"); tone(1500, .08, "square", .06)
			elif not PB.warn: PB.warn = 1; banner("Parcheggio a pagamento", "Servono " + str(P_PARK) + " €: la sbarra resta giù", 2000); sfx("hurt")
		if PB.paid: up = true
	else: PB.wait = 0.0; PB.paid = 0; PB.warn = 0
	PB.open += ((1.0 if up else 0.0) - PB.open) * minf(1, dt * (2.6 if up else 1.2))

## danni dell'auto del giocatore: colpi forti contro i muri; oltre 100 esplode
func car_explode(c: E) -> void:
	noise(1.4, .7, 260); sfx("big"); flash_hurt(); banner("BOOM", "La macchina è andata", 2200); cars.erase(c)
	player.in_car = null; player.hp -= 55; player.last_hurt = time
func mur_tick(_dt: float) -> void:
	var c = player.in_car
	if not c or c.heli or c.plane: return
	var s := Vector2(c.vx, c.vy).length(); var X: Dictionary = c.x_
	if X.has("lastS") and X.lastS - s > 160: X.dmg = X.get("dmg", 0.0) + (X.lastS - s) / 14
	if CADUTA_MURAGLIONE and X.get("lastS", 0.0) > 230 and X.lastS - s > 150:
		var best := -1; var bd := 26.0 * 26
		for i in range(1, MUR.size()):
			var d := seg_d2(c.x, c.y, MUR[i - 1].x, MUR[i - 1].y, MUR[i].x, MUR[i].y)
			if d < bd: bd = d; best = i
		if best > 0:
			var a: Dictionary = MUR[best - 1]; var b: Dictionary = MUR[best]; var L := Vector2(b.x - a.x, b.y - a.y).length(); var nx: float = (b.y - a.y) / L; var ny: float = -(b.x - a.x) / L
			var tx: float = c.x + nx * 90; var ty: float = c.y + ny * 90
			if not car_hits(tx, ty, c.a):
				c.x = tx; c.y = ty; c.vx *= .2; c.vy *= .2; X.dmg = X.get("dmg", 0.0) + 65; player.hp -= 20; player.last_hurt = time; noise(.6, .5, 400); sfx("big"); banner("Giù dal muraglione!", "Che volo", 1800)
	X.lastS = s
	if X.get("dmg", 0.0) >= 100: car_explode(c)

func osp_tick(dt: float) -> void:
	super(dt)
	if not INT: pb_tick(dt); mur_tick(dt)
	for g in OW_GATES:
		var want := 1.0 if g.out.call() else 0.0; g.open += (want - g.open) * minf(1, dt * (6.0 if want else 2.0))
		var c = player.in_car
		if not want and c and not c.heli and not c.plane and Vector2(c.x - g.x, c.y - g.y).length() < 70 and c.vx * g.ux + c.vy * g.uy > 20 and time - g.warn > 3:
			g.warn = time; banner("Senso vietato", "Qui si esce soltanto: si entra dalla sbarra di Rai", 2000)

# ------------------------------------------------------------------ disegno: dislivelli leggibili dall'alto
func draw_bar_arm(x: Ctx, s: Dictionary) -> void:
	var ang: float = s.a - s.open * 1.35; x.save(); x.translate(s.x, s.y)
	x.fill_style = "rgba(0,0,0,.3)"; x.fill_rect(-2, 1, 7, 7); x.fill_style = "#d9d6cf"; x.fill_rect(-3.5, -3.5, 7, 7); x.stroke_style = "#555"; x.line_width = .8; x.stroke_rect(-3.5, -3.5, 7, 7)
	x.rotate(ang); var L: float = s.len * (1 - .45 * s.open); x.fill_style = "rgba(0,0,0,.25)"; x.fill_rect(4, 3, L, 3)
	var u := 0.0
	while u < L: x.fill_style = "#d23c2c" if int(u / 6) % 2 else "#f6f4ee"; x.fill_rect(u + 2, -1.4, minf(6, L - u), 2.8); u += 6
	x.restore()
func _strade_lo(x: Ctx) -> void:
	# salitina: asfalto più chiaro e righe del pendio
	x.save(); x.cap("round"); x.join("round"); x.stroke_style = "rgba(255,255,255,.06)"; x.line_width = 46; x.begin_path()
	for p in SALITA: x.line_to(p.x, p.y)
	x.stroke(); x.stroke_style = "rgba(0,0,0,.10)"; x.line_width = 1.2
	for i in range(1, SALITA.size()):
		var a: Vector2 = SALITA[i - 1]; var b: Vector2 = SALITA[i]; var L := a.distance_to(b); var ux := (b.x - a.x) / L; var uy := (b.y - a.y) / L
		var u := 10.0
		while u < L:
			var px := a.x + ux * u; var py := a.y + uy * u; x.begin_path(); x.move_to(px - uy * 20, py + ux * 20); x.line_to(px + uy * 20, py - ux * 20); x.stroke(); u += 26
	# muraglione: faccia del muro (verso la strada di sotto) e ombra sulla salitina
	for i in range(1, 0 if senza_ogg else MUR.size()):
		var a: Dictionary = MUR[i - 1]; var b: Dictionary = MUR[i]; var L := Vector2(b.x - a.x, b.y - a.y).length(); var nx: float = (b.y - a.y) / L; var ny: float = -(b.x - a.x) / L; var h := minf(1, mini(i, MUR.size() - i) / 2.2)
		var mx: float = (a.x + b.x) / 2; var my: float = (a.y + b.y) / 2
		var g := Ctx.linear(mx, my, mx + nx * 40 * h, my + ny * 40 * h); g.add_color_stop(0, "rgba(0,0,0,.42)"); g.add_color_stop(1, "rgba(0,0,0,0)")
		x.fill_style = g; x.begin_path(); x.move_to(a.x, a.y); x.line_to(b.x, b.y); x.line_to(b.x + nx * 40 * h, b.y + ny * 40 * h); x.line_to(a.x + nx * 40 * h, a.y + ny * 40 * h); x.fill()
		x.fill_style = "#8d877b"; x.begin_path(); x.move_to(a.x, a.y); x.line_to(b.x, b.y); x.line_to(b.x + nx * 9 * h, b.y + ny * 9 * h); x.line_to(a.x + nx * 9 * h, a.y + ny * 9 * h); x.fill()
	# posti auto
	x.stroke_style = "rgba(245,245,240,.75)"; x.line_width = 1.4
	for s in SLOTS: x.save(); x.translate(s.x, s.y); x.rotate(s.a); x.stroke_rect(-23, -13, 46, 26); x.restore()
	# piazzetta in pietra
	x.fill_style = "#b9ad98"; x.begin_path()
	for p in PIAZZETTA: x.line_to(p.x, p.y)
	x.close_path(); x.fill(); x.save(); x.clip(); x.stroke_style = "rgba(90,75,60,.25)"; x.line_width = .8
	var b0: Vector2 = PIAZZETTA[0]
	for i in range(-260, 300, 9): x.begin_path(); x.move_to(b0.x + i, b0.y - 60); x.line_to(b0.x + i + 60, b0.y + 160); x.stroke()
	x.restore(); x.restore()
func _strade_hi(x: Ctx) -> void:
	# cima del muraglione e ringhiera arrugginita sul bordo del piano dell'ospedale
	x.save(); x.cap("round"); x.join("round"); x.stroke_style = "#c9c2b2"; x.line_width = 6; x.begin_path()
	for p in MUR: x.line_to(p.x, p.y)
	x.stroke(); x.stroke_style = "#7a4a2c"; x.line_width = 1.3; x.begin_path()
	for p in MUR: x.line_to(p.x, p.y - 1.5)
	x.stroke(); x.fill_style = "#5b3622"
	for i in range(1, MUR.size()):
		var a: Dictionary = MUR[i - 1]; var b: Dictionary = MUR[i]; var L := Vector2(b.x - a.x, b.y - a.y).length(); var u := 0.0
		while u < L: x.fill_rect(a.x + (b.x - a.x) * u / L - 1, a.y + (b.y - a.y) * u / L - 2.5, 2, 2); u += 12
	# bollardi del passaggio pedonale e muretto dopo la sbarra
	x.fill_style = "#e8e4da"
	for ab in SB_BOLL:
		for t in [.33, .67]:
			var p := Mm(ab[0][0] + (ab[1][0] - ab[0][0]) * t, ab[0][1] + (ab[1][1] - ab[0][1]) * t); x.circle(p.x, p.y, 1.6)
	var t0 := Mm(SB_MURO[0], SB_MURO[1] - 8.6); var u0 := Mm(SB_MURO[0], SB_MURO[1] - 1.5); x.stroke_style = "#bdb5a4"; x.line_width = 6; x.begin_path(); x.move_to(t0.x, t0.y); x.line_to(u0.x, u0.y); x.stroke(); x.restore()
func _paletti(x: Ctx) -> void:
	for g in OW_GATES:
		for k in [-1, 0, 1]:  # paletti a scomparsa
			var px: float = g.x + g.px * k * g.hw * .8; var py: float = g.y + g.py * k * g.hw * .8; var h: float = 1 - g.open
			x.fill_style = "rgba(0,0,0,.3)"; x.circle(px + 1.5, py + 2, 3); x.fill_style = "#e9e6df" if h > .3 else "#7d7a72"; x.circle(px, py, 2.6)
			if h > .3: x.fill_style = "#c0392b"; x.circle(px, py, 1.3)
		# cartello del senso vietato, lato fuori
		var sx: float = g.x - g.ux * 30 + g.px * (g.hw + 10); var sy: float = g.y - g.uy * 30 + g.py * (g.hw + 10); x.fill_style = "#555"; x.fill_rect(sx - .8, sy - .8, 1.6, 1.6)
		x.fill_style = "#c0392b"; x.circle(sx, sy - 6, 5.5); x.fill_style = "#fff"; x.fill_rect(sx - 3.6, sy - 7, 7.2, 2)
