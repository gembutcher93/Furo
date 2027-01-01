extends "res://scripts/g/gv_fluido.gd"
## 0.14.3: piazza San Sebastiano com'è davvero. Il terreno sta in data/correzioni.json (sseb-piano, sseb-fossa, sseb-cortile, sseb-market),
## i modelli in scripts/Piazze3D.gd; qui le collisioni, la rotonda e il parcheggio sotto la piazza (un interno "garage" come quello di Cantareddu).

const SSEB_PORTA := [30415.85, 25011.35]  # entrata del parcheggio: metà della campata aperta sul cortile (m)
const SSEB_N := Vector2(.746, -.666)      # verso il cortile
const SSEB_LARGA := 2.9                   # metà larghezza (m)
const ROTONDA := Vector2(30388.2, 25058.2)
const SPARTI := [[30401.0, 25052.3, -.24, 3.4], [30379.9, 25066.0, 2.2, 2.6], [30398.8, 25062.6, .25, 2.6]]  # spartitraffico tra le due carreggiate: x, y, verso fuori, m
var SSEB_G := {}
var SSEB_FUORI := {}

func dopo_core() -> void:
	super()
	var p := PackedFloat32Array()
	for i in 8: var v := (ROTONDA + Vector2(2.3, 0).rotated(TAU * i / 8)) * PXM; p.append(v.x); p.append(v.y)
	add_solid(p, .45)  # aiuola: ci si sale, le auto no
	var f := Vector2(SSEB_PORTA[0], SSEB_PORTA[1]) + SSEB_N * 5.5; SSEB_FUORI = {x = f.x * PXM, y = f.y * PXM, a = SSEB_N.angle()}
	_sseb_garage(); _grixoni()

# ------------------------------------------------------------------ Fontana Grixoni (1882), contro il muro tra piazza Vittorio Emanuele III e piazza Don Pietro Satta
## Riquadro (px) 4,2 x 10,8 m, x locale = verso la vasca; il modello è in Piazze3D._grixoni, le due scale in data/correzioni.json (grixoni-scala-…).
## Si vede e si tocca solo con la città 3D: il 2D resta com'era
var GRIX := {}
const GRIX_F0 := 1.9  # m dal muro al centro del riquadro
const GRIX_PALI := [[5.3, -4.4], [5.3, -2.2], [5.3, 0.0], [5.3, 2.2], [5.3, 4.4]]
const GRIX_PIENI := [[-.2, 2.9, -2.1, 2.1, INF], [2.45, 2.75, -3.9, 3.9, INF], [2.7, 3.95, -3.6, 3.6, .5]]  # corpo, parapetti delle scale, vasca: da, a (m dal muro), lato, altezza
func _grixoni() -> void:
	var v: Array = P("fontana.grixoni"); GRIX = {x = v[0] * PXM, y = v[1] * PXM, a = deg_to_rad(v[2]), hl = 21.0, hw = 54.0}
	_mappa("fontana.grixoni", "Fontana Grixoni", GRIX.x, GRIX.y, GRIX.a, GRIX.hl, GRIX.hw); BIGLBL.append({t = "Fontana Grixoni", x = GRIX.x, y = GRIX.y, a = 0.0})
func grix_mondo(f: float, l: float) -> Vector2: return Vector2(GRIX.x, GRIX.y) + Vector2(f - GRIX_F0, l).rotated(GRIX.a) * PXM
func _aud_tick() -> void:  # volume della fontana: si sente da 22 m in giù
	super()
	if suono: suono.amb.acqua = 0.0 if muted or paused or not started or INT or not loaded or not _t3d or menu_on() else .5 * pow(clampf(1 - Vector2(player.x - GRIX.x, player.y - GRIX.y).length() / 220.0, 0, 1), 2)
func _vicini_auto(R: Rect2, solo_muri := false) -> Array[Rect2]:
	var out := super(R, solo_muri); var q := Rect2(GRIX.x, GRIX.y, 0, 0).grow(86) if GRIX.size() else Rect2()
	if _t3d and not solo_muri and q.intersects(R): out.append(q)
	return out
func grix_vicino(x: float, y: float) -> bool: return _t3d and not GRIX.is_empty() and absf(x - GRIX.x) < 85 and absf(y - GRIX.y) < 85
func solid_at(x: float, y: float, car := false) -> bool:
	if super(x, y, car): return true
	if not grix_vicino(x, y): return false
	var l := (Vector2(x, y) - Vector2(GRIX.x, GRIX.y)).rotated(-GRIX.a) / PXM; l.x += GRIX_F0
	for r in GRIX_PIENI: if l.x > r[0] and l.x < r[1] and l.y > r[2] and l.y < r[3]: SOLID_H = r[4]; SOLID_HARD = true; return true
	for p in GRIX_PALI: if absf(l.x - p[0]) < .2 and absf(l.y - p[1]) < .2: SOLID_H = .9; SOLID_HARD = true; return true
	return false
func _cel_bit(x: float, y: float) -> int: return 0 if grix_vicino(x, y) else super(x, y)

func _sseb_garage() -> void:
	SSEB_G = {name = "Parcheggio San Sebastiano", garage = true, w = 430.0, h = 290.0, floors = [], walls = [], solids = [], chairs = [], npcs = [], svc = [], cars = [], stalls = [],
		door = {x = 215.0, w = 62.0}, spawn = [215, 255]}
	var I := SSEB_G; var P: Array = [Vector2(0, 290), Vector2(0, 40), Vector2(40, 0), Vector2(330, 0)]  # il lato a est è curvo come la piazza
	for a in range(-80, 1, 16): P.append(Vector2(330, 100) + Vector2(100, 100) * Vector2.from_angle(deg_to_rad(a)))
	P.append(Vector2(430, 290)); I.poly = P; I.polyF = _flatv(P)
	for x in range(90, 400, 83): for y in [88, 196]: I.solids.append({r = [x - 6, y - 6, 12, 12], k = "pilastro"})
	var R := Rnd.new(1432)
	for x in range(62, 345, 27): I.stalls.append({x = x, y = 36, a = -PI / 2})
	for x in [30, 57, 84, 111, 320, 347, 374, 401]: I.stalls.append({x = x, y = 254, a = PI / 2})
	for s in I.stalls:
		if R.n() < .6: var c := make_car(s.x, s.y, s.a + (R.n() - .5) * .12, ""); c.model = pick(["panda", "berlina", "panda", "pickup"]); I.cars.append(c)
func _paint_sseb(g: Ctx, I: Dictionary) -> void:
	var R := Rnd.new(91); var w: float = I.w; var h: float = I.h; var PV := PackedVector2Array(I.poly)
	g.fill_style = "#060607"; g.fill_rect(-4000, -4000, w + 8000, h + 8000)
	g.save(); g.begin_path(); g.path(PV, true); g.clip(); g.fill_style = "#33322f"; g.fill_rect(0, 0, w, h)
	for i in 420:  # cemento vecchio, macchie d'olio e di umido
		g.fill_style = "rgba(0,0,0,.2)" if R.n() < .6 else "rgba(190,170,130,.05)"
		var ex := R.n() * w; var ey := R.n() * h; var rx := 3 + R.n() * 14; var ry := 2 + R.n() * 7; g.begin_path(); g.ellipse(ex, ey, rx, ry, R.n() * 3, 0, 6.283); g.fill()
	g.stroke_style = "rgba(235,232,220,.28)"; g.line_width = 1.2  # righe quasi cancellate
	for s in I.stalls:
		var y0 := 10 if s.a < 0 else 228; var y1 := 62 if s.a < 0 else 280
		for d in [-13.5, 13.5]: g.begin_path(); g.move_to(s.x + d, y0 + R.n() * 8); g.line_to(s.x + d, y1 - R.n() * 12); g.stroke()
	for o in I.solids:
		var r: Array = o.r; g.fill_style = "rgba(0,0,0,.5)"; g.fill_rect(r[0] + 3, r[1] + 4, r[2], r[3]); g.fill_style = "#8a8377"; g.fill_rect(r[0], r[1], r[2], r[3]); g.fill_style = "rgba(70,55,40,.5)"; g.fill_rect(r[0], r[1] + 7, r[2], 5)
	var d: Dictionary = I.door; var lg := Ctx.linear(0, h, 0, h - 90); lg.add_color_stop(0, "rgba(255,240,205,.42)"); lg.add_color_stop(1, "rgba(255,240,205,0)"); g.fill_style = lg; g.fill_rect(d.x - d.w / 2, h - 90, d.w, 90)
	g.restore(); g.save(); g.begin_path(); g.path(PV, true); g.clip(); _band(g, I.poly, 14, "#55524c"); _band(g, I.poly, 9, "#6c6860"); g.restore()
	g.fill_style = "#33322f"; g.fill_rect(d.x - d.w / 2, h - 8, d.w, 8); g.fill_style = "rgba(255,240,205,.42)"; g.fill_rect(d.x - d.w / 2, h - 8, d.w, 8)
func _int_a(x: Ctx, I: Dictionary) -> void:
	if I.get("name") == SSEB_G.name and not I.get("_item"):
		var it := Ctx.nuovo_item(); var c := Ctx.new(it); c.oversample = xi.oversample; _paint_sseb(c, I); c.flush(); I._item = it; I._ctx = c
	super(x, I)
func _int_b(x: Ctx, I: Dictionary) -> void:
	if I.get("name") != SSEB_G.name: super(x, I)
func draw_garage(x: Ctx, I: Dictionary) -> void:
	if I.get("name") != SSEB_G.name: super(x, I); return
	for c in I.cars: x.fill_style = "rgba(150,135,110,.28)"; x.save(); x.translate(c.x, c.y); x.rotate(c.a); x.fill_rect(-20, -9, 40, 18); x.restore()  # polvere
	x.composite("lighter")
	for i in 8:  # pochi neon: due spenti, due che sfarfallano
		if i in [2, 7]: continue
		var lx := 70.0 + (i % 4) * 97; var y := 88.0 + (i / 4) * 108; var fl := (1.0 if sin(time * 21 + i * 2) + sin(time * 7.3 + i) > .1 else .12) if i in [1, 4] else .8
		var gr := Ctx.radial(lx, y, 2, lx, y, 75); gr.add_color_stop(0, Color(.86, .92, .78, .17 * fl)); gr.add_color_stop(1, "rgba(220,235,200,0)")
		x.fill_style = gr; x.fill_rect(lx - 75, y - 75, 150, 150); x.fill_style = Color(.9, .96, .84, .75 * fl); x.fill_rect(lx - 14, y - 1.5, 28, 3)
	x.composite("source-over"); x.font("700 9px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 0; x.fill_style = "rgba(255,255,255,.7)"; x.fill_text("↓ USCITA", I.door.x, I.h - 18)
## posizione rispetto all'entrata: x = m verso il cortile, y = m di lato
func sseb_porta(x: float, y: float) -> Vector2:
	var v := Vector2(x, y) / PXM - Vector2(SSEB_PORTA[0], SSEB_PORTA[1]); return Vector2(v.dot(SSEB_N), v.cross(SSEB_N))
func cant_update() -> void:
	super()
	if INT or SSEB_G.is_empty() or dlg_open: return
	var o: E = player.in_car if player.in_car else player; var r := sseb_porta(o.x, o.y)
	if r.x < .1 or r.x > (3.0 if player.in_car else 1.7) or absf(r.y) > SSEB_LARGA: return
	var c = player.in_car; var I := SSEB_G
	if c and Vector2(c.vx, c.vy).dot(SSEB_N) > 0: return  # sta uscendo
	int_return = SSEB_FUORI; INT = I
	if c: cars.erase(c); c.x = I.door.x; c.y = I.h - 34; c.a = -PI / 2; c.vx = 0; c.vy = -60; c.lv = -1; c.br = null; player.x = c.x; player.y = c.y
	else: player.x = I.spawn[0]; player.y = I.spawn[1]; player.a = -PI / 2
	cam_x = player.x; cam_y = player.y; sfx("door"); show_district(I.name)

## auto del traffico incastrate contro un muro (succedeva già prima, in via Vittorio Veneto): dopo un secondo e mezzo fanno un po' di
## retromarcia; se non basta tornano in mezzo alla loro corsia, di nascosto quando sono fuori vista
func ai_traffic(c: E) -> Dictionary:
	var inp: Dictionary = super(c); var X: Dictionary = c.x_; var v := Vector2(c.vx, c.vy).length()
	if X.get("rev", 0.0) > time: return {throttle = -.8, steer = X.revs, hand = false}
	if v > 40: X.erase("prove")
	if v > 12 or inp.throttle < .1: X.erase("fermo"); return inp
	if not X.has("fermo"): X.fermo = time; return inp
	if time - X.fermo < 1.5: return inp
	X.erase("fermo"); X.prove = X.get("prove", 0) + 1; X.rev = time + .9; X.revs = -1.0 if X.prove % 2 else 1.0
	if X.prove >= (3 if not vista.grow(60).has_point(Vector2(c.x, c.y)) else 6): _in_corsia(c)
	return inp
func _in_corsia(c: E) -> void:
	var E_ := EDGES[c.e]; var k := clampi(c.k, 1, E_.n - 1); var a := ep(E_, c.dir, k - 1); var b := ep(E_, c.dir, k); var A := Vector2(a.x, a.y); var B := Vector2(b.x, b.y)
	var d := (B - A).normalized(); var p := Geometry2D.get_closest_point_to_segment(Vector2(c.x, c.y), A, B) + Vector2(-d.y, d.x) * (0.0 if E_.ow else E_.w * .25)
	if car_hits(p.x, p.y, d.angle()) or cars.any(func(o: E) -> bool: return not is_same(o, c) and Vector2(o.x, o.y).distance_to(p) < 45): return
	c.x = p.x; c.y = p.y; c.a = d.angle(); c.vx = d.x * 30; c.vy = d.y * 30; c.x_.erase("prove"); c.x_.erase("rev")
