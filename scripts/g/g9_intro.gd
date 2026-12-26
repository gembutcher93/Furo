extends "res://scripts/g/g8_ritratti.gd"
## intro.js della web app: sette scene vettoriali dal 215 a.C. a Othieri oggi (circa 70 s), schermata "Tocca per iniziare",
## sfondo animato del menu (scena 7 all'alba con Tanit) e audio dell'intro (vento, launeddas, tamburo, accordo finale).
## Ogni scena dipinge una volta i piani fermi su tele fuori schermo (un lavoro per fotogramma), poi a ogni fotogramma
## si spostano solo i piani (parallasse), le figure e le particelle. Si disegna sullo schermo con il Ctx dell'HUD.

const INTRO_KEY := "furo_intro_vista"
var IV := {W = 915.0, H = 412.0, SH = 412.0, bar = 0.0, U = 4.0, d = 1.5, mx = 0.0, my = 0.0, L = [], k = -1, cx = 0.0, cy = 0.0, z = 1.0, sx = 0.0, sy = 0.0, shake = 0.0, flash = 0.0, menuT = 0, stemA = 0.0, spr = null, freeze = false}
var intro_attiva := false
var intro_t := 0.0
var boot_open := false
var ix: Ctx   # il Ctx dell'HUD durante l'intro e il menu
var _vecchie: Array = []  # tele da liberare

func intro_on() -> bool: return intro_attiva or boot_open or scelta_tema
func menu_on() -> bool: return super() or boot_open or scelta_tema
var scelta_tema := false  # G0.13: al primo avvio si sceglie l'interfaccia dopo "Tocca per iniziare" (intanto la mappa carica)

static func iease(v: float) -> float:
	v = clampf(v, 0, 1); return v * v * (3 - 2 * v)
class Srnd:
	var s := 1
	func _init(seed: int) -> void: s = absi(seed) % 2147483646 + 1
	func n() -> float:
		s = (s * 16807) % 2147483647; return s / 2147483647.0

# ------------------------------------------------------------------ piani (tele fuori schermo)
func layer(fn: Callable) -> Dictionary:
	var d: float = IV.d
	var t := Tela.nuova(tele, int(ceil((IV.W + 2 * IV.mx) * d)), int(ceil((IV.SH + 2 * IV.my) * d)))
	t.dipingi(func(g: Ctx) -> void: g.set_transform(d, 0, 0, d, IV.mx * d, IV.my * d); fn.call(g, IV.W, IV.SH, IV.U))
	return {tela = t, tex = t.get_texture()}
func tint(L: Dictionary, col: String, a: float) -> void:
	var t: Tela = L.tela.tinta(Ctx.col(col), a); L.tela = t; L.tex = t.get_texture()
func full(g: Ctx) -> void: g.fill_rect(-IV.mx, -IV.my, IV.W + 2 * IV.mx, IV.SH + 2 * IV.my)
func vgrad(y0: float, y1: float, st: Array) -> Ctx.Grad:
	var gr := Ctx.linear(0, y0, 0, y1)
	for s in st: gr.add_color_stop(s[0], s[1])
	return gr
func sky(g: Ctx, st: Array) -> void: g.fill_style = vgrad(-IV.my, IV.SH + IV.my, st); full(g)
func glow(g: Ctx, x: float, y: float, r: float, rgb: String, a: float) -> void:
	var gr := Ctx.radial(x, y, 0, x, y, r); var c := rgb.split(",")
	var col := Color(float(c[0]) / 255, float(c[1]) / 255, float(c[2]) / 255)
	gr.add_color_stop(0, Color(col, a)); gr.add_color_stop(.35, Color(col, a * .4)); gr.add_color_stop(1, Color(col, 0))
	g.fill_style = gr; g.fill_rect(x - r, y - r, 2 * r, 2 * r)
var SOFT := {}
## in modalità 'lighter' il bagliore si dipinge su fondo nero (additivo giusto, senza attenuarlo due volte con l'alpha)
func soft(rgb: String) -> Texture2D:
	var add := ix != null and ix.lighter; var k := rgb + ("+" if add else "")
	if not SOFT.has(k):
		var t := Tela.nuova(tele, 64, 64, not add)
		t.dipingi(func(g: Ctx) -> void:
			if add: g.fill_style = "#000"; g.fill_rect(0, 0, 64, 64)
			glow(g, 32, 32, 32, rgb, 1))
		SOFT[k] = t.get_texture()
	return SOFT[k]
func stars(g: Ctx, n: int, seed: int, y_max: float) -> void:
	var R := Srnd.new(seed)
	for i in n:
		var x: float = -IV.mx + R.n() * (IV.W + 2 * IV.mx); var y: float = -IV.my + R.n() * (y_max + IV.my); var r := 1.4 if R.n() < .08 else R.n() * .8 + .35
		g.global_alpha = .3 + R.n() * .65; g.fill_style = "#ffe7c2" if R.n() < .15 else "#dfe8ff"; g.fill_rect(x, y, r, r)
	g.global_alpha = 1
func ridge_y(x: float, y: float, amp: float, seed: float, fr := 1.0) -> float:
	var u: float = x / IV.W * fr
	return y - amp * (.55 * sin(u * 3.1 + seed) + .3 * sin(u * 7.3 + seed * 2.1) + .15 * sin(u * 17 + seed * 3.7))
func ridge(g: Ctx, y: float, amp: float, seed: float, col: String, fr := 1.0) -> void:
	var x0: float = -IV.mx; var x1: float = IV.W + IV.mx; var b: float = IV.SH + IV.my
	g.fill_style = col; g.begin_path(); g.move_to(x0, b)
	var x := x0
	while x <= x1 + 4: g.line_to(x, ridge_y(x, y, amp, seed, fr)); x += 4
	g.line_to(x1, b); g.close_path(); g.fill()
func shape(g: Ctx, col, yf: Callable, step := 4.0) -> void:
	var x0: float = -IV.mx; var x1: float = IV.W + IV.mx; var b: float = IV.SH + IV.my
	g.fill_style = col; g.begin_path(); g.move_to(x0, b)
	var x := x0
	while x <= x1 + 4: g.line_to(x, yf.call(x)); x += step
	g.line_to(x1, b); g.close_path(); g.fill()
func tufts(g: Ctx, x0: float, x1: float, yf: Callable, n: int, h: float, col: String, R: Srnd, ysp := 0.0) -> void:
	g.stroke_style = col; g.line_width = 1; g.begin_path()
	for i in n:
		var x := x0 + R.n() * (x1 - x0); var y: float = yf.call(x) + R.n() * ysp; var hh := h * (.5 + R.n() * .8)
		for j in 3:
			var dx := (R.n() - .5) * hh * .9; g.move_to(x, y); g.quadratic_curve_to(x + dx * .3, y - hh * .6, x + dx, y - hh)
	g.stroke()

# ------------------------------------------------------------------ pietra a secco
const PIET := [[170, 150, 110], [150, 128, 92], [160, 146, 118], [128, 118, 104], [176, 160, 126], [138, 122, 96], [120, 112, 100], [158, 140, 108], [146, 136, 120], [164, 138, 98]]
func stone_col(R: Srnd, k: float) -> Color:
	var c: Array = PIET[int(R.n() * PIET.size())]; k *= .8 + R.n() * .4
	return Color8(mini(255, int(c[0] * k)), mini(255, int(c[1] * k)), mini(255, int(c[2] * k)))
func stone(g: Ctx, x1: float, y1: float, x2: float, y2: float, x3: float, y3: float, x4: float, y4: float, R: Srnd, fill, mort, mw: float, hl) -> void:
	var h := (y1 - y4 + y2 - y3) / 2; var w := (x2 - x1 + x3 - x4) / 2; var b := .3
	g.begin_path(); g.move_to(x1, y1)
	g.quadratic_curve_to((x1 + x2) / 2, (y1 + y2) / 2 + h * b * R.n(), x2, y2); g.quadratic_curve_to((x2 + x3) / 2 + w * b * .5 * R.n(), (y2 + y3) / 2, x3, y3)
	g.quadratic_curve_to((x3 + x4) / 2, (y3 + y4) / 2 - h * b * R.n(), x4, y4); g.quadratic_curve_to((x4 + x1) / 2 - w * b * .5 * R.n(), (y4 + y1) / 2, x1, y1); g.close_path()
	g.fill_style = fill; g.fill()
	if mw: g.line_width = mw; g.stroke_style = mort; g.join("round"); g.stroke()
	if hl:
		g.begin_path(); g.move_to(x4 + w * .15, y4 + h * .14); g.quadratic_curve_to((x3 + x4) / 2, (y3 + y4) / 2 + h * .06, x3 - w * .15, y3 + h * .14); g.stroke_style = hl; g.line_width = maxf(.6, h * .09); g.stroke()
func lichen(g: Ctx, x: float, y: float, s: float, R: Srnd) -> void:
	g.fill_style = "rgba(226,138,44,.85)" if R.n() < .65 else "rgba(200,176,72,.8)"; g.begin_path(); g.ellipse(x, y, s * (.5 + R.n()), s * (.35 + R.n() * .5), R.n() * 3, 0, TAU); g.fill()
func course(g: Ctx, x: float, yb: float, y0: float, y1: float, r0: float, r1: float, R: Srnd, o: Dictionary, cut = null) -> void:
	var h := y1 - y0; var la: float = o.get("la", -.65); var cv: float = o.get("curv", .07); var mw := maxf(.7, h * .13); var gap: float = o.get("gap", 0.0)
	var th := -PI / 2 - R.n() * .2
	while th < PI / 2:
		var t2 := th + minf(.6, maxf(.1, h / ((r0 + r1) / 2) * (.9 + R.n() * 1.9)))
		if t2 > PI / 2: t2 = PI / 2
		var tm := (th + t2) / 2
		if cut == null or y1 <= cut.call(tm):
			var ins := gap * (t2 - th) / 2; var a := maxf(th, -PI / 2) + ins; var b := t2 - ins
			var s1 := sin(a); var s2 := sin(b); var c1 := cos(a); var c2 := cos(b); var ya := yb - y0; var yt := yb - y1
			var lit := maxf(0, cos(tm - la)); var k: float = (o.get("amb", .48) + o.get("dif", .62) * lit) * o.get("k", 1.0) * (.86 + .14 * minf(1, y0 / o.get("H", 1.0)))
			stone(g, x + r0 * s1, ya - r0 * cv * c1, x + r0 * s2, ya - r0 * cv * c2, x + r1 * s2, yt - r1 * cv * c2, x + r1 * s1, yt - r1 * cv * c1, R, stone_col(R, k), o.get("mort", "#2a241c"), mw,
				Color(1, 238 / 255.0, 205 / 255.0, (lit - .45) * .55 * o.get("hl", 1.0)) if lit > .45 else null)
			if o.get("lich") and R.n() < o.lich: lichen(g, x + r0 * (s1 + s2) / 2 + (R.n() - .5) * r0 * (s2 - s1) * .5, ya - h * (.3 + R.n() * .4) - r0 * cv * cos(tm), h * .16, R)
		th = t2
func doorway(g: Ctx, x: float, yb: float, dh: float, R: Srnd, o: Dictionary) -> void:
	var dw := dh * .48; var dc := "#0d0a08"
	g.fill_style = dc; g.begin_path(); g.move_to(x - dw / 2, yb); g.line_to(x - dw * .42, yb - dh); g.line_to(x + dw * .42, yb - dh); g.line_to(x + dw / 2, yb); g.close_path(); g.fill()
	stone(g, x - dw * 1.1, yb - dh, x + dw * 1.1, yb - dh, x + dw * 1.02, yb - dh * 1.32, x - dw * 1.02, yb - dh * 1.32, R, stone_col(R, 1.08 * o.get("k", 1.0)), o.get("mort", "#2a241c"), 1, "rgba(255,240,210,.3)")
	g.fill_style = dc; g.fill_rect(x - dw * .24, yb - dh * 1.7, dw * .48, dh * .32)
func tower(g: Ctx, x: float, yb: float, rb: float, rt: float, H_: float, o: Dictionary) -> void:
	var R := Srnd.new(o.get("seed", 1)); var ruin: float = o.get("ruin", 0.0); var top: float = H_ * (1 - ruin * o.get("drop", .32)); var sd: float = o.get("seed", 1); o.H = H_
	var hw := func(y: float) -> float: return rb + (rt - rb) * y / H_
	var jg: float = o.get("jag", 1.0)
	var cut = null
	if ruin > 0: cut = func(tm: float) -> float: return top - ruin * H_ * jg * (.03 + .11 * absf(sin(tm * 2.3 + sd)) + .07 * absf(sin(tm * 5.1 + sd * 1.7)))
	var y := 0.0; var h0: float = o.get("h0", H_ * .075)
	while y < top - .5:
		var h := maxf(h0 * (1 - .42 * y / H_) * (.72 + R.n() * .56), H_ * .026)
		var y1 := top if top - y - h < H_ * .02 else minf(y + h, top)
		course(g, x, yb, y, y1, hw.call(y), hw.call(y1), R, o, cut); y = y1
	if o.get("door"): doorway(g, x + o.get("doorX", 0.0) * rb, yb, H_ * .14, R, o)
	for s in o.get("slits", []):
		var yy: float = s[1] * H_
		if yy > top - H_ * .1: continue
		g.fill_style = "#0d0a08"; g.fill_rect(x + hw.call(yy) * sin(s[0]) - H_ * .007, yb - yy - H_ * .035 - hw.call(yy) * .07 * cos(s[0]), H_ * .014, H_ * .07)
	if o.get("terrace") and not ruin:
		var mh := H_ * .05; var ph := H_ * .11; var r1 := rt * 1.24; var cv: float = o.get("curv", .07)
		g.fill_style = o.get("mort", "#2a241c"); g.begin_path(); g.move_to(x - rt, yb - H_); g.line_to(x - r1, yb - H_ - mh); g.line_to(x + r1, yb - H_ - mh); g.line_to(x + rt, yb - H_); g.close_path(); g.fill()
		var o2 := o.duplicate(); o2.gap = .34; o2.k = o.get("k", 1.0) * .8; o2.hl = 0.0
		course(g, x, yb, H_, H_ + mh, rt, r1, R, o2)
		course(g, x, yb, H_ + mh, H_ + mh + ph * .55, r1, r1, R, o); course(g, x, yb, H_ + mh + ph * .55, H_ + mh + ph, r1, r1, R, o)
		g.stroke_style = Color(1, 236 / 255.0, 200 / 255.0, .25 * o.get("hl", 1.0)); g.line_width = 1; g.begin_path(); g.ellipse(x, yb - H_ - mh - ph - r1 * cv, r1, r1 * cv, 0, PI, TAU); g.stroke()
func wall_(g: Ctx, xa: float, ya: float, xb: float, yb: float, H_: float, o: Dictionary) -> void:
	var R := Srnd.new(o.get("seed", 3)); var ruin: float = o.get("ruin", 0.0); var top := H_ * (1 - ruin * .62); var dx := xb - xa; var dy := yb - ya; var len := Vector2(dx, dy).length(); var k0: float = o.get("lit", .8)
	var y := 0.0
	while y < top - .5:
		var h := maxf(H_ * .15 * (1 - .3 * y / H_), 2.2); var y1 := minf(y + h, top); var u := -R.n() * .05
		while u < 1:
			var u2 := u + h * (1.3 + R.n() * 1.5) / len
			if u2 > 1: u2 = 1
			var um := (u + u2) / 2; var cy := top - ruin * H_ * (.08 + .3 * absf(sin(um * 9 + o.get("seed", 3)))) if ruin else 1e9
			if y1 <= cy:
				var a := maxf(u, 0); var x1 := xa + dx * a; var y1a := ya + dy * a; var x2 := xa + dx * u2; var y2a := ya + dy * u2
				stone(g, x1, y1a - y, x2, y2a - y, x2, y2a - y1, x1, y1a - y1, R, stone_col(R, k0 * o.get("k", 1.0) * (.86 + .14 * y / H_)), o.get("mort", "#2a241c"), maxf(.7, h * .13), Color(1, 238 / 255.0, 205 / 255.0, .2 * o.get("hl", 1.0)) if k0 > .7 else null)
				if o.get("lich") and R.n() < o.lich: lichen(g, (x1 + x2) / 2, (y1a + y2a) / 2 - (y + y1) / 2, h * .16, R)
			u = u2
		y = y1
	if o.get("parapet") and not ruin:
		g.stroke_style = Color(1, 236 / 255.0, 200 / 255.0, .22 * o.get("hl", 1.0)); g.line_width = 1; g.begin_path(); g.move_to(xa, ya - H_); g.line_to(xb, yb - H_); g.stroke()
func _m(o: Dictionary, ex: Dictionary) -> Dictionary:
	var r := o.duplicate(); r.merge(ex, true); return r
func nuraghe(g: Ctx, cx: float, yb: float, S: float, o: Dictionary) -> void:
	var r: float = o.get("ruin", 0.0); var L: float = o.get("la", -.6); var R0 := Srnd.new(77)
	if o.get("ground"):
		g.fill_style = o.ground; g.begin_path(); g.move_to(cx - 1.25 * S, yb + .2 * S); g.quadratic_curve_to(cx - 1.0 * S, yb + .03 * S, cx - .8 * S, yb + .01 * S); g.line_to(cx - .5 * S, yb - .13 * S); g.line_to(cx + .5 * S, yb - .13 * S); g.line_to(cx + .8 * S, yb + .01 * S); g.quadratic_curve_to(cx + 1.0 * S, yb + .03 * S, cx + 1.25 * S, yb + .2 * S); g.close_path(); g.fill()
	var T := func(dx: float, dy: float, rb: float, rt: float, H_: float, seed: int, ex: Dictionary) -> void:
		var oo := _m(o, {seed = seed, terrace = not r, drop = .6}); oo.merge(ex, true); tower(g, cx + dx * S, yb + dy * S, rb * S, rt * S, H_ * S, oo)
	T.call(-.4, -.1, .16, .11, .37, 11, {slits = [[.3, .5]]}); T.call(.4, -.1, .16, .11, .37, 12, {})
	wall_(g, cx - .4 * S, yb - .1 * S, cx - .68 * S, yb, .26 * S, _m(o, {seed = 21, lit = .95 if L < 0 else .55, ruin = r, parapet = 1}))
	wall_(g, cx + .4 * S, yb - .1 * S, cx + .68 * S, yb, .26 * S, _m(o, {seed = 22, lit = .55 if L < 0 else .95, ruin = r, parapet = 1}))
	tower(g, cx, yb - .06 * S, .3 * S, .165 * S, S, _m(o, {seed = 5, terrace = not r, slits = [[.45, .5], [-.35, .68], [.1, .82]], drop = .3}))
	wall_(g, cx - .68 * S, yb, cx + .68 * S, yb, .28 * S, _m(o, {seed = 23, lit = .8, ruin = r, parapet = 1}))
	if r < .8: doorway(g, cx + .08 * S, yb, .1 * S, Srnd.new(9), o)
	T.call(-.68, 0, .19, .12, .4, 13, {slits = [[-.2, .45]]}); T.call(.68, 0, .19, .12, .4, 14, {slits = [[.25, .5]]})
	if o.get("ground"):
		var sg := Ctx.linear(0, yb - .05 * S, 0, yb + .03 * S); sg.add_color_stop(0, "rgba(0,0,0,0)"); sg.add_color_stop(1, "rgba(0,0,0,.45)"); g.fill_style = sg; g.fill_rect(cx - .9 * S, yb - .05 * S, 1.8 * S, .05 * S)
		g.fill_style = o.ground; g.begin_path(); g.move_to(cx - .78 * S, yb + .03 * S)
		var xx := -.78
		while xx <= .78: g.line_to(cx + xx * S, yb - .004 * S - absf(sin(xx * 41)) * .012 * S); xx += .02
		g.line_to(cx + .78 * S, yb + .03 * S); g.close_path(); g.fill()
		tufts(g, cx - .76 * S, cx + .76 * S, func(_x: float) -> float: return yb + .004 * S, 90, .035 * S, o.get("grass", "rgba(10,16,12,.85)"), R0, .02 * S)
func hut(g: Ctx, x: float, yb: float, r: float, o: Dictionary) -> void:
	var R := Srnd.new(o.get("seed", 9)); var wr: float = o.get("ruin", 0.0); var wh := r * .62
	if wr >= .99:
		var N := maxi(10, int(r * 1.7))
		for back in [1, 0]:
			for i in N:
				var t := float(i) / N * TAU; var s := sin(t)
				if (s < 0) != bool(back): continue
				var sx := x + r * cos(t); var sy := yb + r * .3 * s; var z := r * .16 * (.8 + R.n() * .5)
				stone(g, sx - z, sy, sx + z, sy, sx + z * .8, sy - z * 1.2, sx - z * .8, sy - z * 1.1, R, stone_col(R, .72 if back else .98), "rgba(30,26,18,.6)", .8, null)
		return
	tower(g, x, yb, r, r * .96, wh, _m(o, {h0 = wh * .25, ruin = wr, drop = .7, curv = .12}))
	if wr < .3:
		var ey := yb - wh * .98; var er := r * 1.16; var ay := ey - r * 1.55; var gr := Ctx.linear(x - er, 0, x + er, 0)
		gr.add_color_stop(0, o.get("roofL", "#9a7a48")); gr.add_color_stop(.5, "#64502e"); gr.add_color_stop(1, "#2e2416"); g.fill_style = gr
		g.begin_path(); g.move_to(x - er, ey); g.quadratic_curve_to(x - er * .35, ey - r * .8, x, ay); g.quadratic_curve_to(x + er * .35, ey - r * .8, x + er, ey); g.quadratic_curve_to(x, ey + r * .24, x - er, ey); g.fill()
		g.stroke_style = "rgba(24,16,8,.35)"; g.line_width = .6; g.begin_path()
		for i in 15:
			var u := -1 + i / 14.0 * 2; g.move_to(x, ay); g.quadratic_curve_to(x + u * er * .38, ey - r * .55, x + u * er, ey + (1 - u * u) * r * .22)
		g.stroke()
		g.stroke_style = "#2a1d10"; g.line_width = maxf(1, r * .07); g.begin_path(); g.move_to(x - r * .14, ay - r * .2); g.line_to(x + r * .06, ay + r * .06); g.move_to(x + r * .14, ay - r * .18); g.line_to(x - r * .05, ay + r * .06); g.stroke()
		g.fill_style = "#0d0a08"; g.begin_path(); g.move_to(x - r * .17, yb); g.line_to(x - r * .14, yb - wh * .8); g.line_to(x + r * .14, yb - wh * .8); g.line_to(x + r * .17, yb); g.fill()
func boulders(g: Ctx, x: float, yb: float, w: float, n: int, R: Srnd) -> void:
	for i in n:
		var bx := x + (R.n() - .5) * w * 2.2; var by := yb + R.n() * w * .3; var s := w * (.025 + R.n() * .05)
		stone(g, bx - s, by, bx + s, by, bx + s * .8, by - s * 1.1, bx - s * .9, by - s * 1.05, R, stone_col(R, .62 + R.n() * .45), "rgba(24,18,12,.6)", 1, "rgba(255,240,210,.22)")

# ------------------------------------------------------------------ figure in sagoma (bronzetti)
func fig(g: Ctx, o: Dictionary) -> void:
	var c = o.get("col", "#0f0a08"); var m: bool = o.get("mono", false); var ph: float = o.get("run", -1.0); var run := ph >= 0; var amp: float = o.get("amp", 1.0); var P := TAU
	g.save(); g.fill_style = c; g.stroke_style = c; g.cap("round"); g.join("round")
	var tt: float = o.get("t", 0.0)
	if run: g.translate(0, -absf(cos(ph * P)) * 3 * amp)
	else: g.translate(sin(tt * .9) * 1.2, sin(tt * 1.7) * .7)
	var lean: float = o.get("lean", .3 if run else .05 * sin(tt * 1.1) + .03); var nx := lean * 28; var ny := -80.0; var hx := nx + 2.5; var hy := ny - 8.5
	if o.has("cape"):
		var w: float = o.cape; var lg: float = o.get("capeL", 1.0); var by := -14.0 if lg > 1 else -38.0
		g.begin_path(); g.move_to(nx - 3, ny + 1); g.quadratic_curve_to(nx - 17 - 5 * sin(w), ny + 24, -17 * lg - 8 * sin(w * 1.3 + 1), by); g.quadratic_curve_to(-9 - 4 * sin(w + 2), by + 3, -4, -52); g.close_path(); g.fill()
	g.line_width = 8
	for i in 2:
		var p := ph * P + i * PI
		var th := .65 * amp * sin(p) if run else (-.07 if i else .09) + (1.0 if i else -1.0) * .03 * sin(tt * .9)
		var bd := amp * maxf(0, cos(p)) if run else 0.0
		var kx := 23 * sin(th); var ky := -47 + 23 * cos(th); var fx := kx + 24 * sin(th - bd); var fy := ky + 24 * cos(th - bd)
		g.begin_path(); g.move_to(0, -47); g.line_to(kx, ky); g.line_to(fx, fy); g.stroke(); g.line_width = 4.5; g.begin_path(); g.move_to(fx - 1.5, fy); g.line_to(fx + 5.5, fy + .3); g.stroke(); g.line_width = 8
	g.begin_path(); g.move_to(-8, -56); g.line_to(8 + lean * 6, -56); g.line_to(12, -37); g.line_to(-11, -37); g.close_path(); g.fill()
	g.begin_path(); g.move_to(-6.5, -52); g.line_to(6.5, -52); g.line_to(nx + 8.5, ny + 3); g.line_to(nx - 7.5, ny + 3); g.close_path(); g.fill()
	g.line_width = 5; g.begin_path(); g.move_to(nx + .5, ny + 3); g.line_to(hx - .5, hy + 4); g.stroke(); g.begin_path(); g.arc(hx, hy, 7, 0, P); g.fill()
	match o.get("helm", ""):
		"corna":
			g.begin_path(); g.arc(hx, hy - .5, 7.6, PI, P); g.fill(); g.line_width = 2.8; g.begin_path(); g.move_to(hx + 3, hy - 6); g.quadratic_curve_to(hx + 16, hy - 12, hx + 13, hy - 28)
			g.move_to(hx - 3, hy - 6); g.quadratic_curve_to(hx - 16, hy - 11, hx - 12, hy - 27); g.stroke()
		"roma":
			g.begin_path(); g.arc(hx, hy - .5, 8, PI * .95, P * 1.02); g.fill(); g.fill_rect(hx - 9, hy - 1, 4, 7); g.fill_style = c if m else "#7a1a12"; g.begin_path(); g.ellipse(hx - 1, hy - 11, 2.4, 5, 0, 0, P); g.fill(); g.fill_style = c
		"capo":
			g.begin_path(); g.move_to(hx - 6, hy - 4); g.quadratic_curve_to(hx - 12, hy + 6, hx - 9, hy + 15); g.line_to(hx - 3, hy + 6); g.fill(); g.begin_path(); g.move_to(hx + 3, hy + 3); g.line_to(hx + 9.5, hy + 9); g.line_to(hx + 1, hy + 10); g.fill()
			g.line_width = 1.6; g.begin_path(); g.move_to(hx - 7, hy - 3); g.line_to(hx + 7, hy - 4); g.stroke()
	g.line_width = 6.5; var sx := nx + 1; var sy := ny + 5
	var arm := func(x: float, y: float) -> void: g.begin_path(); g.move_to(sx, sy); g.line_to((sx + x) / 2, (sy + y) / 2 + 4); g.line_to(x, y); g.stroke()
	var spear := func(x1: float, y1: float, x2: float, y2: float) -> void:
		g.line_width = 2.2; g.begin_path(); g.move_to(x1, y1); g.line_to(x2, y2); g.stroke(); var a := atan2(y2 - y1, x2 - x1)
		g.begin_path(); g.move_to(x2 + cos(a) * 9, y2 + sin(a) * 9); g.line_to(x2 + cos(a + 1.75) * 2.6, y2 + sin(a + 1.75) * 2.6); g.line_to(x2 + cos(a - 1.75) * 2.6, y2 + sin(a - 1.75) * 2.6); g.close_path(); g.fill(); g.line_width = 6.5
	match o.get("wpn", ""):
		"fwd": arm.call(nx + 15, ny + 14); spear.call(nx - 34, ny + 20, nx + 50, ny + 6)
		"up": arm.call(nx + 7, ny - 20); spear.call(nx + 2, ny + 42, nx + 15, ny - 54)
		"rest":
			var q: float = o.get("raise", 0.0); var sw := sin(tt * 1.4) * 1.5
			var l := func(a: float, b: float) -> float: return a + (b - a) * q
			arm.call(l.call(nx + 11, nx + 7), l.call(ny + 24, ny - 22) + sw); spear.call(l.call(nx + 14, nx + 2), l.call(-2, ny + 40) + sw, l.call(nx + 15, nx + 16), l.call(ny - 46, ny - 58) + sw)
		"pilum": arm.call(nx + 14, ny + 8); spear.call(nx - 26, ny + 14, nx + 46, ny - 4)
		"sling":
			var a: float = o.get("sa", 0.0); var qx := nx + 5; var qy := ny - 18; arm.call(qx, qy); g.line_width = 1; g.begin_path(); g.move_to(qx, qy); g.line_to(qx + 14 * cos(a), qy + 14 * sin(a)); g.stroke()
			g.begin_path(); g.arc(qx + 14 * cos(a), qy + 14 * sin(a), 2.3, 0, P); g.fill()
	match o.get("shield", ""):
		"tondo":
			g.fill_style = c if m else o.get("shc", "#3a2216"); g.begin_path(); g.ellipse(nx + 9, ny + 20, 8.5, 12.5, 0, 0, P); g.fill()
			if not m: g.fill_style = "#8a6a3a"; g.circle(nx + 10, ny + 20, 2.2)
		"scudo":
			g.fill_style = c if m else "#6e1a12"; g.begin_path(); g.move_to(nx + 5, -73); g.quadratic_curve_to(nx + 11, -76, nx + 17, -73); g.line_to(nx + 17, -22); g.quadratic_curve_to(nx + 11, -19, nx + 5, -22); g.close_path(); g.fill()
			if not m: g.stroke_style = "#b8862e"; g.line_width = 1.1; g.stroke(); g.fill_style = "#d2a54a"; g.circle(nx + 11, -47, 2.6)
	g.restore()
func fig_rim(g: Ctx, x: float, y: float, s: float, face: float, o: Dictionary, rim: String, ox: float, oy: float) -> void:
	g.save(); g.translate(x, y); g.scale(s * face / 100, s / 100); g.save(); g.translate(ox * 100 * face / s, oy * 100 / s)
	var c = o.get("col"); o.mono = true; o.col = rim; fig(g, o); o.mono = false; o.col = c; g.restore(); fig(g, o); g.restore()
func fig_sprite(o: Dictionary, hs: float, face: float, rim: String, ox: float, oy: float) -> Dictionary:
	var w := hs * 1.6; var h := hs * 1.4; var d: float = IV.d
	var t := Tela.nuova(tele, int(ceil(w * d)), int(ceil(h * d)))
	var ax := w * .42 if face > 0 else w * .58; var ay := h * .93
	var oo := o.duplicate(true)
	t.dipingi(func(g: Ctx) -> void: g.set_transform(d, 0, 0, d, 0, 0); fig_rim(g, ax, ay, hs, face, oo, rim, ox, oy))
	_vecchie.append(t)
	return {tex = t.get_texture(), ax = ax, ay = ay, cw = w, ch = h, hs = hs}
func draw_spr(c: Dictionary, x: float, y: float, k: float) -> void: ix.draw_image(c.tex, x - c.ax * k, y - c.ay * k, c.cw * k, c.ch * k)
func sprites():
	if IV.spr: return IV.spr
	var hs: float = IV.SH * .16; var rim := "#ffcf8a"; var s := {run = [], run2 = [], walk = [], wall = []}
	var A := {helm = "corna", shield = "tondo", wpn = "fwd", col = "#1a0d08"}; var B := {shield = "tondo", wpn = "sling", col = "#1a0d08"}
	for f in 8:
		A.run = f / 8.0; s.run.append(fig_sprite(A, hs, 1, rim, 0, -1.3)); B.run = f / 8.0; B.sa = f / 8.0 * TAU * 2; s.run2.append(fig_sprite(B, hs, 1, rim, 0, -1.3))
	var Rw := {helm = "roma", shield = "scudo", wpn = "pilum", col = "#170b07", lean = .1, amp = .55}
	for f in 4: Rw.run = f / 4.0; s.walk.append(fig_sprite(Rw, hs, -1, rim, 0, -1.3))
	Rw.run = -1.0; Rw.lean = .22
	for f in 2: Rw.wpn = "fwd" if f else "pilum"; s.wall.append(fig_sprite(Rw, hs, -1, rim, 0, -1.3))
	IV.spr = s; return s

# ------------------------------------------------------------------ particelle
const QN := 200
var QX := PackedFloat32Array(); var QY := PackedFloat32Array(); var QVX := PackedFloat32Array(); var QVY := PackedFloat32Array(); var QL := PackedFloat32Array(); var QM := PackedFloat32Array(); var QS := PackedFloat32Array(); var QD := PackedInt32Array(); var QK := PackedInt32Array()
var p_ring := 0
func _q_init() -> void:
	for a in [QX, QY, QVX, QVY, QL, QM, QS]: a.resize(QN)
	QD.resize(QN); QK.resize(QN); QL.fill(0)
func p_add(k: int, x: float, y: float, vx: float, vy: float, life: float, s: float, dep: float) -> void:
	var i := p_ring; p_ring = (p_ring + 1) % QN; QK[i] = k; QX[i] = x; QY[i] = y; QVX[i] = vx; QVY[i] = vy; QL[i] = life; QM[i] = life; QS[i] = s; QD[i] = roundi(dep * 100)
func p_step(dt: float) -> void:
	var S: float = IV.SH; var U: float = IV.U
	for i in QN:
		if QL[i] <= 0: continue
		QL[i] -= dt; QX[i] += QVX[i] * dt; QY[i] += QVY[i] * dt
		match QK[i]:
			0: QVX[i] += sin(QL[i] * 7 + i) * U * 6 * dt
			1, 2: QS[i] += U * 1.4 * dt
			3:
				QVY[i] += S * 1.15 * dt; var d := QD[i] / 100.0
				if QY[i] > S * (.585 + (d - .5) * .76): QL[i] = 0; p_add(2, QX[i], QY[i], U * (randf() - .5) * 2, -U * 1.5, 1.1, U * .9, d)
func p_draw(dep: float) -> void:
	var dd := roundi(dep * 100); var set_ := false
	for i in QN:
		if QL[i] <= 0 or QD[i] != dd: continue
		if not set_: icam(dep); set_ = true
		var a := QL[i] / QM[i]; var s := QS[i]; var x := QX[i]; var y := QY[i]
		match QK[i]:
			0: ix.composite("lighter"); ix.global_alpha = a; ix.fill_style = "#ffb04a"; ix.fill_rect(x, y, s, s)
			1: ix.composite("source-over"); ix.global_alpha = a * .2; ix.draw_image(soft("130,130,140"), x - s, y - s, 2 * s, 2 * s)
			2: ix.composite("source-over"); ix.global_alpha = a * .5; ix.draw_image(soft("176,112,70"), x - s, y - s, 2 * s, 2 * s)
			3: ix.composite("source-over"); ix.global_alpha = 1; ix.fill_style = "#1a0d08"; ix.fill_rect(x - s / 2, y - s / 2, s, s); ix.global_alpha = .35; ix.fill_rect(x - QVX[i] * .025, y - QVY[i] * .025, s * .6, s * .6)
			4: ix.composite("source-over"); ix.global_alpha = a * .3; ix.fill_style = "#c8d2e6"; ix.fill_rect(x, y, s * 4, .8)
	ix.global_alpha = 1; ix.composite("source-over")

# ------------------------------------------------------------------ camera e piani
func icam(p: float) -> void:
	var z: float = 1 + (IV.z - 1) * p; var W_: float = IV.W; var S: float = IV.SH
	ix.set_transform(z, 0, 0, z, (W_ / 2 + IV.sx * p - (W_ / 2 + IV.cx * p) * z), (S / 2 + IV.bar + IV.sy * p - (S / 2 + IV.cy * p) * z))
func blit(c, p: float, a = null) -> void:
	if c == null: return
	icam(p)
	if a != null: ix.global_alpha = a
	ix.draw_image(c.tex, -IV.mx, -IV.my, IV.W + 2 * IV.mx, IV.SH + 2 * IV.my); ix.global_alpha = 1
func itext(txt: String, lt: float, t1: float, t2: float, y: float, big: bool) -> void:
	var a := minf(lt - t1, t2 - lt) / .8
	if a <= 0: return
	a = minf(a, 1); var W_: float = IV.W; var sz := roundi(minf(W_ * (.07 if big else .052), 36.0 if big else 25.0))
	ix.set_transform(1, 0, 0, 1, 0, 0); ix.font("%d %dpx Rubik, sans-serif" % [700 if big else 500, sz]); ix.text_align = 1; ix.text_baseline = 1
	var yy: float = IV.bar + y + (1 - a) * 8
	var righe: Array = [[txt, yy]]
	if ix.measure_text(txt) > W_ * .9:
		var b := -1
		for i in txt.length():
			if txt[i] == " " and (b < 0 or absf(i - txt.length() / 2.0) < absf(b - txt.length() / 2.0)): b = i
		righe = [[txt.substr(0, b), yy - sz * .62], [txt.substr(b + 1), yy + sz * .62]]
	for r in righe:  # ombra morbida (shadowBlur 12) fatta con passate trasparenti
		ix.stroke_style = Color(0, 0, 0, .18 * a); ix.join("round")
		for lw in [12.0, 8.0, 4.0]: ix.line_width = lw; ix.stroke_text(r[0], W_ / 2, r[1])
		ix.global_alpha = a; ix.fill_style = "#f8efdc" if big else "#f2c58a"; ix.fill_text(r[0], W_ / 2, r[1]); ix.global_alpha = 1

# ------------------------------------------------------------------ 1. notte nuragica
var S1 := {fires = [[.4, .683], [.7, .727], [.14, .708], [.92, .676]], war = {helm = "corna", shield = "tondo", wpn = "rest", cape = 0.0, col = "#06070c", shc = "#0b0e18"},
	huts = [[.26, .645, 3], [.4, .665, 3.4], [.8, .645, 3.1], [.92, .662, 3.6], [.14, .69, 3.9], [.53, .7, 4], [.7, .71, 4.3], [.33, .735, 4.7], [.06, .745, 4.4], [.88, .75, 4.8]]}
func hill_y(x: float) -> float: return IV.SH * .592 + IV.SH * .1 * pow(absf((x - IV.W * .6) / (IV.W * .75)), 1.6) + IV.U * .6 * sin(x / IV.W * 11)
func s1_sky() -> Dictionary:
	return layer(func(g: Ctx, W_: float, S: float, U_: float) -> void:
		sky(g, [[0, "#01030a"], [.32, "#071230"], [.5, "#16285a"], [.56, "#22376a"], [.62, "#0d1530"], [1, "#05070d"]]); stars(g, 190, 3, S * .48)
		glow(g, W_ * .2, S * .2, U_ * 30, "170,190,255", .22); g.fill_style = "#eef2fb"; g.circle(W_ * .2, S * .2, U_ * 4.4)
		g.fill_style = "rgba(120,135,170,.28)"
		for c in [[-.3, -.5, 1.1], [.6, .2, .8], [.1, .9, .6], [-1.2, .6, .5]]: g.circle(W_ * .2 + c[0] * U_ * 1.6, S * .2 + c[1] * U_ * 1.6, c[2] * U_)
		g.fill_style = "rgba(150,170,220,.07)"
		for c in [[.35, .12, .5], [.7, .2, .4], [.1, .28, .45], [.85, .08, .3]]: g.begin_path(); g.ellipse(W_ * c[0], S * c[1], W_ * c[2] / 2, U_ * 1.4, 0, 0, TAU); g.fill())
func s1_far() -> Dictionary:
	return layer(func(g: Ctx, W_: float, S: float, U_: float) -> void:
		var hz := S * .5; var R := Srnd.new(8); g.fill_style = vgrad(hz, S * .85, [[0, "#13234a"], [1, "#03060f"]]); g.fill_rect(-IV.mx, hz, W_ + 2 * IV.mx, S - hz + IV.my)
		g.fill_style = "#d7e4ff"
		for i in 46:
			var f := i / 46.0; var w := U_ * (.6 + R.n() * 2.4) * (1 - f * .4); g.global_alpha = .7 * (1 - f); g.fill_rect(W_ * .2 - w / 2 + (R.n() - .5) * U_ * 3 * f, hz + 2 + f * f * S * .12 + R.n() * 2, w, .9 + f)
		g.global_alpha = 1
		g.fill_style = "#0b1531"; g.begin_path(); g.move_to(W_ * .36, hz + 1)
		var x := W_ * .36
		while x <= W_ + IV.mx + 4:
			var k := iease((x - W_ * .36) / (W_ * .25)); g.line_to(x, hz + 1 - k * (U_ * 5 + U_ * 2.2 * sin(x / W_ * 7 + 1) + U_ * 1.4 * sin(x / W_ * 17))); x += 4
		g.line_to(W_ + IV.mx, hz + 1); g.close_path(); g.fill())
func s1_mid() -> Dictionary:
	var L := layer(func(g: Ctx, W_: float, S: float, U_: float) -> void:
		var R := Srnd.new(31); var gf := vgrad(S * .56, S * .95, [[0, "#24352a"], [1, "#0a130e"]]); shape(g, gf, hill_y)
		nuraghe(g, W_ * .58, S * .6, S * .3, {la = -.75, mort = "#1b1812", ground = gf})
		for h in S1.huts: hut(g, W_ * h[0], S * h[1], h[2] * U_, {seed = int(h[0] * 100) + 7, la = -.75})
		tufts(g, -IV.mx, W_ + IV.mx, func(x: float) -> float: return hill_y(x) + U_ * 2, 170, U_ * 1.6, "rgba(8,14,10,.8)", R, S * .25))
	tint(L, "#0a1838", .5); return L
func s1_near() -> Dictionary:
	return layer(func(g: Ctx, W_: float, S: float, U_: float) -> void:
		var R := Srnd.new(41); var mx: float = IV.mx
		g.fill_style = "#04060b"; g.begin_path(); g.move_to(W_ * .34, S + IV.my); g.line_to(W_ * .42, S * .9); g.quadratic_curve_to(W_ * .5, S * .83, W_ * .6, S * .81)
		g.quadratic_curve_to(W_ * .74, S * .785, W_ * .86, S * .79); g.quadratic_curve_to(W_ * .96, S * .775, W_ + mx, S * .76); g.line_to(W_ + mx, S + IV.my); g.close_path(); g.fill()
		g.stroke_style = "rgba(120,140,190,.5)"; g.line_width = 1.3; g.begin_path(); g.move_to(W_ * .42, S * .9); g.quadratic_curve_to(W_ * .5, S * .83, W_ * .6, S * .81); g.quadratic_curve_to(W_ * .74, S * .785, W_ * .86, S * .79); g.stroke()
		g.fill_style = "#03050a"; g.begin_path(); g.move_to(-mx, S + IV.my); g.line_to(-mx, S * .9); g.quadratic_curve_to(W_ * .15, S * .87, W_ * .42, S * .94); g.line_to(W_ * .42, S + IV.my); g.close_path(); g.fill()
		tufts(g, -mx, W_ * .4, func(x: float) -> float: return S * .89 + x / W_ * S * .06, 70, U_ * 3, "#03050a", R, U_ * 2)
		tufts(g, W_ * .45, W_ + mx, func(_x: float) -> float: return S * .79, 50, U_ * 2.4, "#04060b", R, U_))
func flames(x: float, y: float, h: float, t: float) -> void:
	ix.fill_style = "#ff7a1e"
	for j in range(-1, 2):
		var hh := h * (1 - .3 * absf(j)) * (.85 + .25 * sin(t * 17 + j * 2)); var bx := x + j * h * .35
		ix.begin_path(); ix.move_to(bx - h * .25, y); ix.quadratic_curve_to(bx + sin(t * 11 + j) * h * .15, y - hh * .6, bx + sin(t * 9 + j) * h * .2, y - hh); ix.quadratic_curve_to(bx + h * .1, y - hh * .4, bx + h * .25, y); ix.fill()
	ix.fill_style = "#ffe09a"; ix.begin_path(); ix.ellipse(x, y - h * .2, h * .22, h * .3, 0, 0, TAU); ix.fill()
func s1_draw(lt: float, dt: float, L: Array) -> void:
	var W_: float = IV.W; var S: float = IV.SH; var U_: float = IV.U; var u := lt / 10
	IV.cx = W_ * (.05 - .1 * iease(u)); IV.z = 1 + .07 * u
	blit(L[0], 0); blit(L[1], .15); blit(L[2], .45)
	icam(.45); ix.composite("lighter")
	for i in S1.fires.size():
		var f: Array = S1.fires[i]; var x = W_ * f[0]; var y = S * f[1]; var fl = .8 + .14 * sin(lt * 13 + i * 2.1) + .08 * sin(lt * 31 + i); var r = U_ * 13 * fl
		ix.global_alpha = .5; ix.draw_image(soft("255,120,40"), x - r, y - r * .8, 2 * r, 1.6 * r); ix.global_alpha = 1; flames(x, y, U_ * 1.6 * fl, lt + i)
		if randf() < dt * 9: p_add(0, x + (randf() - .5) * U_, y - U_ * 1.5, (randf() - .5) * U_ * 3, -U_ * (6 + randf() * 6), 1.6 + randf(), U_ * .35, .45)
		if randf() < dt * 3: p_add(1, x, y - U_ * 2.5, U_ * (.8 + randf()), -U_ * (3 + randf() * 2), 3.5, U_ * 1.5, .45)
	ix.composite("source-over"); p_draw(.45)
	blit(L[3], 1); icam(1); S1.war.cape = lt * 2.4; S1.war.t = lt; fig_rim(ix, W_ * .8, S * .795, S * .2, -1, S1.war, "#8ea4d6", -1.3, -.7)
	itext("Sardegna, 215 a.C.", lt, 1.2, 8.8, S * .09, true)

# ------------------------------------------------------------------ 2. le navi
var S2 := {ships = [[.8, .487, .13, 0, 0], [.25, .49, .1, .4, 0], [.66, .535, .3, 1.2, .4], [1.1, .61, .85, 2.2, .9]]}
func ship(g: Ctx, ph: float) -> void:
	g.join("round"); g.stroke_style = "#1c0b07"; g.line_width = .9; g.begin_path()
	for i in 13:
		var x := -34 + i * 5.6; var a := sin(ph * TAU + i * .15); g.move_to(x, -5); g.line_to(x - 6 + a * 5, 9)
	g.stroke()
	g.fill_style = "#2a120b"; g.begin_path(); g.move_to(-58, 1.5); g.line_to(-47, -1); g.quadratic_curve_to(-48, -9, -44, -12); g.line_to(-40, -8); g.line_to(38, -8); g.quadratic_curve_to(48, -12, 50, -24); g.quadratic_curve_to(51, -31, 45, -31)
	g.quadratic_curve_to(48, -27, 45, -17); g.quadratic_curve_to(42, -4, 32, 4); g.quadratic_curve_to(-10, 6, -44, 3); g.close_path(); g.fill()
	g.stroke_style = "#7a3a1c"; g.line_width = 1.2; g.begin_path(); g.move_to(-44, -3); g.line_to(36, -3); g.stroke(); g.fill_style = "#a07a3a"; g.begin_path(); g.move_to(-58, 1.5); g.line_to(-49, -1); g.line_to(-49, 3.2); g.close_path(); g.fill()
	g.stroke_style = "#1c0b07"; g.line_width = 1.6; g.begin_path(); g.move_to(0, -8); g.line_to(0, -62); g.move_to(-24, -58); g.line_to(24, -58); g.stroke()
	var sg := Ctx.linear(-22, 0, 22, 0); sg.add_color_stop(0, "#f6c88a"); sg.add_color_stop(1, "#b0683a"); g.fill_style = sg
	g.begin_path(); g.move_to(-22, -57); g.line_to(22, -57); g.quadratic_curve_to(26, -40, 20, -24); g.line_to(-20, -24); g.quadratic_curve_to(-17, -40, -22, -57); g.fill()
	g.fill_style = "rgba(140,30,20,.75)"; g.fill_rect(-10, -57, 5, 33); g.fill_rect(5, -57, 5, 33)
	g.stroke_style = "rgba(30,12,8,.6)"; g.line_width = .5; g.begin_path(); g.move_to(0, -62); g.line_to(-46, -12); g.move_to(0, -62); g.line_to(44, -14); g.stroke()
func mk_ships() -> Array:
	var Lb: float = IV.W * .85; var w := Lb * 1.25; var h := Lb * .8; var d: float = IV.d; var out: Array = []
	for f in 4:
		var t := Tela.nuova(tele, int(ceil(w * d)), int(ceil(h * d)))
		t.dipingi(func(g: Ctx) -> void: g.set_transform(d * Lb / 100, 0, 0, d * Lb / 100, w * .5 * d, h * .82 * d); ship(g, f / 4.0))
		_vecchie.append(t); out.append({tex = t.get_texture(), ax = w * .5, ay = h * .82, cw = w, ch = h, L = Lb})
	return out
func s2by(x: float) -> float: return IV.SH * .8 + IV.U * 1.5 * sin(x / IV.W * 5 + 1)
func s2_sky() -> Dictionary:
	return layer(func(g: Ctx, W_: float, S: float, U_: float) -> void:
		var R := Srnd.new(21); sky(g, [[0, "#14060d"], [.25, "#3d0d16"], [.42, "#9a2a1a"], [.49, "#e2642a"], [.52, "#ffb456"], [.56, "#7a2014"], [1, "#1a0605"]])
		glow(g, W_ * .55, S * .49, U_ * 45, "255,140,60", .5); g.fill_style = "#ffd88a"; g.begin_path(); g.arc(W_ * .55, S * .49, U_ * 8, PI, 0); g.fill()
		for i in 9:
			var x: float = -IV.mx + R.n() * (W_ + 2 * IV.mx); var y := S * (.06 + R.n() * .32); var rx := W_ * (.12 + R.n() * .22); var ry := U_ * (.5 + R.n() * 1.1)
			g.fill_style = "rgba(70,12,24,.5)"; g.begin_path(); g.ellipse(x, y, rx, ry, 0, 0, TAU); g.fill()
			g.fill_style = "rgba(255,140,80,.22)"; g.begin_path(); g.ellipse(x, y + ry * .5, rx * .8, ry * .35, 0, 0, TAU); g.fill())
func s2_sea() -> Dictionary:
	return layer(func(g: Ctx, W_: float, S: float, U_: float) -> void:
		var hz := S * .49; var R := Srnd.new(12); g.fill_style = vgrad(hz, S + IV.my, [[0, "#a8381c"], [.15, "#5a1810"], [.6, "#1e0806"], [1, "#0a0304"]]); g.fill_rect(-IV.mx, hz, W_ + 2 * IV.mx, S - hz + IV.my)
		g.fill_style = "#ffc56a"
		for i in 70:
			var f := i / 70.0; var w := U_ * (1 + R.n() * 4) * (1 - f * .5); g.global_alpha = .75 * (1 - f) + .05; g.fill_rect(W_ * .55 - w / 2 + (R.n() - .5) * U_ * (2 + f * 12), hz + 1 + f * f * S * .4, w, 1 + f * 1.5)
		g.global_alpha = 1; g.stroke_style = "rgba(255,170,110,.12)"; g.line_width = 1; g.begin_path()
		for i in 120:
			var y := hz + 4 + R.n() * R.n() * S * .5; var x: float = -IV.mx + R.n() * (W_ + 2 * IV.mx); var w := U_ * (1 + R.n() * 3) * (1 + (y - hz) / S * 3); g.move_to(x, y); g.line_to(x + w, y)
		g.stroke())
func s2_beach() -> Dictionary:
	return layer(func(g: Ctx, W_: float, S: float, U_: float) -> void:
		var R := Srnd.new(13); shape(g, vgrad(S * .78, S + IV.my, [[0, "#6a3018"], [.15, "#3a180c"], [1, "#120604"]]), s2by)
		g.stroke_style = "rgba(255,170,100,.35)"; g.line_width = 1.4; g.begin_path()
		var x: float = -IV.mx
		while x <= W_ + IV.mx: g.line_to(x, s2by(x) + 1); x += 4
		g.stroke()
		g.fill_style = "rgba(10,4,2,.6)"
		for i in 40: g.begin_path(); g.ellipse(-IV.mx + R.n() * (W_ + 2 * IV.mx), S * (.83 + R.n() * .17), U_ * (.3 + R.n() * .9), U_ * (.15 + R.n() * .4), 0, 0, TAU); g.fill())
func s2_draw(lt: float, _dt: float, L: Array) -> void:
	var W_: float = IV.W; var S: float = IV.SH; var U_: float = IV.U; var u := lt / 8
	IV.z = 1 + .06 * u; IV.cx = W_ * .03 * u; blit(L[0], 0); blit(L[1], .12)
	var SP: Array = L[3]
	for i in S2.ships.size():
		var s: Array = S2.ships[i]; var a := minf(1, (lt - s[3]) / 1.6)
		if a <= 0: continue
		icam(s[4] * .6 + .12); ix.global_alpha = a
		var len: float = W_ * s[2] * (1 + .15 * u); var x: float = W_ * s[0] - W_ * (.02 + s[2] * .07) * lt; var y: float = S * s[1] + sin(lt * 1.7 + i) * U_ * s[2]; var c: Dictionary = SP[int(fmod(lt * 1.4 + i * .3, 1.0) * 4)]
		ix.fill_style = "rgba(20,5,3,.55)"; ix.fill_rect(x - len * .45, y + len * .025, len * .85, len * .012 + .6); draw_spr(c, x, y, len / c.L)
	ix.global_alpha = 1; blit(L[2], 1)
	icam(1); ix.stroke_style = "rgba(255,220,180,.5)"; ix.line_width = 1.2
	for k in 2:
		var ph := fmod(lt * .33 + k * .5, 1.0); ix.global_alpha = 1 - ph; ix.begin_path()
		var x: float = -IV.mx
		while x <= W_ + IV.mx: ix.line_to(x, s2by(x) - U_ * 2.4 * (1 - ph) + sin(x * .05 + k) * U_ * .3); x += 8
		ix.stroke()
	ix.global_alpha = 1
	if lt > 3:
		var SPR: Dictionary = IV.spr
		for r in 3:
			var p := .75 + r * .12; var hs := S * (.13 + r * .05); var y := S * (.845 + r * .055); icam(p)
			for i in 7:
				var x := W_ * 1.12 + i * hs * .42 + r * hs * .2 - (lt - 3) * W_ * .09
				if x < -IV.mx - hs or x > W_ + IV.mx + hs: continue
				var fr: Dictionary = SPR.walk[int(fmod(lt * 2.2 + i * .37 + r * .21, 1.0) * 4)]; draw_spr(fr, x, y, hs / fr.hs)

# ------------------------------------------------------------------ 3. il richiamo
var S3 := {str = [[.02, .5, .38, .66, .12, .62, .45], [.98, .515, .62, .67, .86, .63, .45], [.28, .555, .45, .7, .28, .66, .7], [.8, .57, .56, .72, .72, .67, .7], [.52, .6, .5, .77, .58, .7, 1]],
	amsi = {helm = "capo", wpn = "rest", cape = 0.0, capeL = 1.3, col = "#120a0a"}, iosto = {helm = "corna", shield = "tondo", wpn = "rest", cape = 0.0, col = "#140b0a"}}
func s3_sky() -> Dictionary:
	return layer(func(g: Ctx, W_: float, S: float, U_: float) -> void:
		sky(g, [[0, "#1a0f2c"], [.3, "#4a2440"], [.48, "#a8482e"], [.56, "#e88a3c"], [.62, "#f7c070"], [1, "#f7c070"]]); glow(g, W_ * .62, S * .55, U_ * 42, "255,196,120", .6)
		g.stroke_style = "rgba(255,190,140,.22)"; g.line_width = 1.2; var R := Srnd.new(33); g.begin_path()
		for i in 14:
			var x: float = -IV.mx + R.n() * (W_ + 2 * IV.mx); var y := S * (.08 + R.n() * .35); g.move_to(x, y); g.line_to(x + W_ * (.1 + R.n() * .25), y + R.n() * 2)
		g.stroke())
func s3_far() -> Dictionary:
	return layer(func(g: Ctx, _W: float, S: float, U_: float) -> void: ridge(g, S * .5, U_ * 4, 1.3, "#9a5a62", 1.2); ridge(g, S * .555, U_ * 5, 2.7, "#7a4252", 1); ridge(g, S * .615, U_ * 6, 4.1, "#5a2e40", .9))
func s3_mid() -> Dictionary:
	return layer(func(g: Ctx, _W: float, S: float, U_: float) -> void:
		var R := Srnd.new(34); ridge(g, S * .68, U_ * 7, 5.3, "#3c1e2a", .8); ridge(g, S * .77, U_ * 5, 6.6, "#2a141c", .7)
		tufts(g, -IV.mx, IV.W + IV.mx, func(x: float) -> float: return ridge_y(x, S * .77, U_ * 5, 6.6, .7), 140, U_ * 1.4, "#1c0c12", R, S * .2))
func s3_near() -> Dictionary:
	return layer(func(g: Ctx, W_: float, S: float, _U: float) -> void:
		wall_(g, -IV.mx, S * 1.1, W_ + IV.mx, S * 1.1, S * .38, {seed = 71, lit = .6, k = .75, mort = "#160e0a", hl = .5})
		g.stroke_style = "rgba(255,196,120,.75)"; g.line_width = 1.6; g.begin_path(); g.move_to(-IV.mx, S * .72); g.line_to(W_ + IV.mx, S * .72); g.stroke())
func marks(a: int, b: int, lt: float, p: float) -> void:
	var W_: float = IV.W; var S: float = IV.SH; var U_: float = IV.U; icam(p); ix.fill_style = "#2a1220"
	for s in range(a, b):
		var q: Array = S3.str[s]; var d: float = q[6]; var n := 26
		for i in n:
			var u := fmod(lt * .05 * (1 + (i % 3) * .15) + float(i) / n, 1.0); var v := 1 - u
			var x: float = W_ * (v * v * q[0] + 2 * v * u * q[4] + u * u * q[2]) + sin(i * 7.3) * U_ * 1.2 * d; var y: float = S * (v * v * q[1] + 2 * v * u * q[5] + u * u * q[3]); var h := U_ * 1.3 * d * (.8 + .4 * u)
			ix.fill_rect(x - h * .18, y - h, h * .36, h); ix.fill_rect(x - h * .15, y - h * 1.28, h * .3, h * .3); ix.fill_rect(x + h * .3, y - h * 1.7, h * .09, h * 1.5)
func s3_draw(lt: float, dt: float, L: Array) -> void:
	var W_: float = IV.W; var S: float = IV.SH; var u := lt / 10
	IV.cy = S * (.03 - .05 * iease(u)); IV.z = 1.05 - .05 * u; IV.cx = -W_ * .02 * u
	blit(L[0], 0); blit(L[1], .12); marks(0, 2, lt, .12); blit(L[2], .4); marks(2, 5, lt, .4)
	if randf() < dt * 5:
		var q: Array = S3.str[2 + randi() % 3]; p_add(2, W_ * q[2] + (randf() - .5) * W_ * .08, S * q[3], IV.U * 2, -IV.U, 2.2, IV.U * 2, .4)
	p_draw(.4)
	icam(1); var A: Dictionary = S3.amsi; var I: Dictionary = S3.iosto; A.cape = lt * 3.1; A.t = lt; A.raise = iease((lt - 4) / .9); I.t = lt + 1.7
	fig_rim(ix, W_ * .36, S * .86, S * .44, 1, A, "#ffd08a", 1.2, -1)
	I.cape = lt * 3.3 + 1; fig_rim(ix, W_ * .72, S * .88, S * .39, 1, I, "#ffd08a", 1.2, -1); blit(L[3], 1)
	itext("Amsicora chiama i sardi alla rivolta.", lt, 2.6, 9.2, S * .16, true)

# ------------------------------------------------------------------ 4. la battaglia
var S4 := {init = 0, rom = [], sar = [], near = [], ii = 0}
const IMP := [5, 5.6, 6.1, 6.7, 7.6, 8.5, 9.3, 10.1, 11, 11.8]
static func s4slow(lt: float) -> float: return .25 if lt > 5 and lt < 7 else 1.0
static func s4warp(t: float) -> float: return t if t < 5 else (5 + (t - 5) * .25 if t < 7 else t - 1.5)
func s4_sky() -> Dictionary:
	return layer(func(g: Ctx, W_: float, S: float, U_: float) -> void:
		var R := Srnd.new(43); sky(g, [[0, "#240a08"], [.28, "#6a1e12"], [.44, "#c4562a"], [.53, "#f09a48"], [.58, "#f3b05c"], [1, "#f3b05c"]])
		glow(g, W_ * .5, S * .4, U_ * 55, "255,200,120", .55); g.fill_style = "rgba(255,226,170,.92)"; g.circle(W_ * .5, S * .4, U_ * 9)
		for i in 8: g.fill_style = "rgba(120,50,25,.16)"; g.begin_path(); g.ellipse(-IV.mx + R.n() * (W_ + 2 * IV.mx), S * (.2 + R.n() * .35), W_ * (.2 + R.n() * .3), U_ * (1 + R.n() * 2), 0, 0, TAU); g.fill())
func s4_far() -> Dictionary:
	return layer(func(g: Ctx, W_: float, S: float, U_: float) -> void:
		var R := Srnd.new(44); ridge(g, S * .45, U_ * 4, 2.2, "#8a4428", 1.1); ridge(g, S * .495, U_ * 3, 3.5, "#6a321e", .9)
		for i in 560:
			var x: float = -IV.mx + R.n() * (W_ + 2 * IV.mx); var rom := x > W_ * .55; var yy := S * (.508 + R.n() * .022); var h := U_ * (.45 + R.n() * .6)
			g.fill_style = "#6a1a10" if rom and R.n() < .6 else "#3a160c"; g.fill_rect(x, yy - h, U_ * .42, h)
			if R.n() < .5: g.fill_style = "rgba(40,16,10,.8)"; g.fill_rect(x + U_ * .12, yy - h * 2.3, U_ * .12, h * 1.4))
func s4_ground() -> Dictionary:
	return layer(func(g: Ctx, W_: float, S: float, U_: float) -> void:
		var R := Srnd.new(45); shape(g, vgrad(S * .52, S + IV.my, [[0, "#7a3c20"], [.3, "#4a2214"], [1, "#1a0a06"]]), func(x: float) -> float: return S * .532 + U_ * .8 * sin(x / W_ * 6), 6)
		tufts(g, -IV.mx, W_ + IV.mx, func(_x: float) -> float: return S * .55, 280, U_ * 1.2, "rgba(40,16,8,.55)", R, S * .37))
func s4_init() -> void:
	var R := Srnd.new(46); S4.rom = []; S4.sar = []; S4.near = []; S4.ii = 0
	for r in 3:
		for i in 11: S4.rom.append([r, .6 + i * .075 + r * .03, R.n() * 6])
		for i in 12: S4.sar.append([r, -(.1 + i * .11 + R.n() * .05) - r * .05, .15 + R.n() * .04, .54 + R.n() * .03 - r * .01, R.n(), R.n() < .3])
	for st in [.4, 1.6, 2.8, 4.1, 7.6, 9.1, 10.6]: S4.near.append([st, {helm = "corna", shield = "tondo", wpn = "fwd", col = "#150a06", run = 0.0}])
	S4.init = 1
func s4_draw(lt: float, dt: float, L: Array) -> void:
	var W_: float = IV.W; var S: float = IV.SH; var U_: float = IV.U
	if not S4.init: s4_init()
	var a := s4warp(lt); var SPR: Dictionary = IV.spr; var slow := s4slow(lt)
	IV.cx = W_ * (-.05 + .09 * iease(lt / 6)); IV.z = 1.03 + .1 * iease((lt - 4.3) / .8) * (1 - iease((lt - 6.8) / 1.2))
	while S4.ii < IMP.size() and a >= IMP[S4.ii]:
		var big: bool = S4.ii == 0; IV.shake = U_ * (3.2 if big else 1.6)
		if big: IV.flash = .35
		ia_impact(big)
		for j in (14 if big else 6): p_add(2, W_ * (.5 + randf() * .12), S * (.58 + randf() * .06), U_ * (randf() - .5) * 8, -U_ * (2 + randf() * 4), 2 + randf() * 1.5, U_ * (2.5 + randf() * 3), .5)
		S4.ii += 1
	if suono:
		if lt > 5 and lt < 5.1: suono.i_lp = 520
		if lt > 7 and lt < 7.15: suono.i_lp = 16000
	IV.sx = (randf() - .5) * 2 * IV.shake; IV.sy = (randf() - .5) * 2 * IV.shake; IV.shake *= exp(-7 * dt)
	blit(L[0], 0); blit(L[1], .15); blit(L[2], .5)
	for q in 2:
		if lt > .8 and lt < 12.5 and randf() < dt * slow * 14: p_add(3, -IV.mx + randf() * W_ * .35, S * (.42 + randf() * .1), W_ * (.5 + randf() * .3), -S * (.42 + randf() * .18), 3, U_ * .75, .5)
	if a > 5 and randf() < dt * slow * 16: p_add(2, W_ * (.48 + randf() * .16), S * (.59 + randf() * .05), U_ * (randf() - .5) * 5, -U_ * 2.5, 2.6, U_ * (2 + randf() * 2.5), .5)
	for r in 3:
		var p := .42 + r * .05; var y := S * (.585 + r * .035); var hs := S * (.1 + r * .025); icam(p)
		for m in S4.rom:
			if m[0] != r: continue
			var x: float = W_ * m[1] + (sin(a * 5 + m[2]) * U_ * .6 - U_ * 1.2 if a > 5 else 0.0)
			var fr: Dictionary = SPR.wall[1 if a > 5 and fmod(a * 1.8 + m[2], 2.0) > 1.6 else 0]; draw_spr(fr, x, y + sin(a * 2 + m[2]) * .5, hs / fr.hs)
		for s in S4.sar:
			if s[0] != r: continue
			var x: float = W_ * (s[1] + s[2] * a); var cl: float = W_ * s[3]; var at := x >= cl
			if at: x = cl + sin(a * 4 + s[4] * 9) * U_ * 1.5
			var set_: Array = SPR.run2 if s[5] else SPR.run; var fr: Dictionary = set_[int(fmod((a * .9 if at else a * 1.7) + s[4], 1.0) * 8)]
			if x > -IV.mx - hs: draw_spr(fr, x, y, hs / fr.hs)
	p_draw(.5)
	icam(1)
	for n in S4.near:
		var x: float = -W_ * .3 + W_ * .55 * (a - n[0])
		if x < -W_ * .4 or x > W_ * 1.4: continue
		n[1].run = fmod(a * 1.5 + n[0], 1.0); fig_rim(ix, x, S * (.97 + fmod(n[0], 1.0) * .04), S * (.32 + fmod(n[0], .7) * .06), 1, n[1], "#ffcf8a", 0, -1.8)
	if randf() < dt * slow * 3: p_add(3, -IV.mx, S * (.4 + randf() * .2), W_ * 1.2, -S * .3, 1.6, U_ * 1.3, 1)
	p_draw(1)
	if IV.flash > .01:
		ix.set_transform(1, 0, 0, 1, 0, 0); ix.global_alpha = IV.flash; ix.fill_style = "#fff4dc"; ix.fill_rect(0, 0, IV.W, IV.H); ix.global_alpha = 1; IV.flash *= exp(-5 * dt)

# ------------------------------------------------------------------ 5. la caduta
var S5 := {io = {helm = "corna", shield = "tondo", wpn = "rest", col = "#05070c", shc = "#0a0d16"}, am = {helm = "capo", wpn = "rest", cape = 0.0, capeL = 2, col = "#04060a"}, dust = 0}
func s5_sky() -> Dictionary:
	return layer(func(g: Ctx, W_: float, S: float, U_: float) -> void:
		sky(g, [[0, "#04060c"], [.35, "#0e1526"], [.6, "#25304a"], [.68, "#36425e"], [1, "#0a0d15"]]); stars(g, 90, 5, S * .45)
		var mx := W_ * .66; var my := S * .27; var r := U_ * 12; glow(g, mx, my, r * 5, "200,215,240", .35); g.fill_style = "#e9edf3"; g.circle(mx, my, r)
		g.fill_style = "rgba(150,160,180,.28)"
		for c in [[-.3, -.2, .25], [.25, .1, .2], [-.05, .35, .15], [.35, -.35, .12], [-.45, .25, .1]]: g.circle(mx + c[0] * r, my + c[1] * r, c[2] * r))
func s5_far() -> Dictionary:
	return layer(func(g: Ctx, _W: float, S: float, U_: float) -> void: ridge(g, S * .6, U_ * 3.5, 7.1, "#121a2a", 1); ridge(g, S * .645, U_ * 2.5, 8.3, "#0c1220", .8))
func s5_mid_a() -> Dictionary:
	return layer(func(g: Ctx, W_: float, S: float, U_: float) -> void:
		var R := Srnd.new(55); var myf := func(x: float) -> float: return S * .6 + S * .12 * pow(absf(x - W_ * .62) / W_, 1.3)
		shape(g, "#070a12", myf)
		g.stroke_style = "rgba(190,205,235,.5)"; g.line_width = 1.2; g.begin_path()
		var x := W_ * .35
		while x <= W_ * .9: g.line_to(x, myf.call(x)); x += 4
		g.stroke(); g.stroke_style = "#070a12"; g.line_width = 1.6; g.begin_path()
		for i in 14:
			var xx: float = -IV.mx + R.n() * (W_ + 2 * IV.mx); var y: float = myf.call(xx) + R.n() * S * .2; var a := (R.n() - .5) * .8; var l := U_ * (5 + R.n() * 6); g.move_to(xx, y); g.line_to(xx + sin(a) * l, y - cos(a) * l)
		g.stroke(); g.fill_style = "#070a12"
		for i in 6: g.begin_path(); g.ellipse(-IV.mx + R.n() * (W_ + 2 * IV.mx), S * (.75 + R.n() * .2), U_ * 2.5, U_ * 1, R.n(), 0, TAU); g.fill())
func s5_mid_b() -> Dictionary:
	var L := layer(func(g: Ctx, W_: float, S: float, _U: float) -> void:
		shape(g, "#121826", func(x: float) -> float: return S * .66 + S * .05 * pow(absf(x - W_ * .47) / W_, 1.2) * 3)
		nuraghe(g, W_ * .47, S * .665, S * .27, {la = .8, mort = "#14161c", ground = "#121826", grass = "#0c101a"}))
	tint(L, "#0c1424", .6); return L
func s5_near() -> Dictionary:
	return layer(func(g: Ctx, W_: float, S: float, U_: float) -> void:
		var R := Srnd.new(57); var yf := func(x: float) -> float: return S * .9 + U_ * 1.2 * sin(x / W_ * 4)
		shape(g, "#04060a", yf); tufts(g, -IV.mx, W_ + IV.mx, yf, 120, U_ * 3, "#04060a", R, U_))
func s5_draw(lt: float, dt: float, L: Array) -> void:
	var W_: float = IV.W; var S: float = IV.SH; var U_: float = IV.U
	IV.z = 1 + .04 * lt / 8; blit(L[0], 0); blit(L[1], .12); var b := iease((lt - 3.1) / .9)
	if b < 1:
		blit(L[2], .4, 1 - b); var f := iease((lt - 1) / 1.8); var sw := sin(lt * 4) * .06 if lt < 1 else 0.0
		icam(.4); ix.global_alpha = 1 - b; ix.save(); ix.translate(W_ * .62, S * .6); ix.rotate(sw - f * 1.48)
		fig_rim(ix, 0, 0, S * .3, 1, S5.io, "#cfd8ea", -1, -1); ix.restore(); ix.global_alpha = 1
		if f > .95 and not S5.dust:
			S5.dust = 1
			for j in 8: p_add(2, W_ * .62 - S * .2 + randf() * S * .1, S * .6, U_ * (randf() - .5) * 4, -U_ * 2, 2.5, U_ * 2, .4)
	if b > 0: blit(L[3], .4, b)
	p_draw(.4)
	if randf() < dt * 8: p_add(4, -IV.mx, S * (.4 + randf() * .55), W_ * (.45 + randf() * .3), U_ * (randf() - .5), 3, U_ * (1 + randf()), .7)
	p_draw(.7)
	if b > 0:
		blit(L[4], 1, b); icam(1); ix.global_alpha = b; S5.am.cape = lt * 3.6; S5.am.t = lt; fig_rim(ix, W_ * .3, S * .95, S * .38, 1, S5.am, "#c9d3e8", 1.2, -1); ix.global_alpha = 1
	itext("Perse la guerra. Non si arrese mai.", lt, 4.2, 7.8, S * .13, true)

# ------------------------------------------------------------------ 6. i secoli
const S6R := [0, .42, .78, 1]
const S6H := [0, .55, .85, 1]
func s6_sky() -> Dictionary:
	return layer(func(g: Ctx, W_: float, S: float, U_: float) -> void:
		sky(g, [[0, "#3a6ab0"], [.45, "#8ab4dc"], [.55, "#d6e4ea"], [1, "#d6e4ea"]]); g.fill_style = "rgba(255,255,255,.35)"; var R := Srnd.new(62)
		for i in 7: g.begin_path(); g.ellipse(-IV.mx + R.n() * (W_ + 2 * IV.mx), S * (.08 + R.n() * .25), W_ * (.08 + R.n() * .12), U_ * (1 + R.n() * 1.5), 0, 0, TAU); g.fill())
func s6_far(road: bool) -> Dictionary:
	return layer(func(g: Ctx, W_: float, S: float, U_: float) -> void:
		var hz := S * .5; g.fill_style = vgrad(hz, S, [[0, "#4a7aa6"], [1, "#2a4a6a"]]); g.fill_rect(-IV.mx, hz, W_ + 2 * IV.mx, S - hz + IV.my)
		var cy := func(x: float) -> float: return hz + 1 - iease((x - W_ * .36) / (W_ * .25)) * (U_ * 5 + U_ * 2.2 * sin(x / W_ * 7 + 1) + U_ * 1.4 * sin(x / W_ * 17))
		g.fill_style = "#7a8a5a"; g.begin_path(); g.move_to(W_ * .36, hz + 1)
		var x := W_ * .36
		while x <= W_ + IV.mx + 4: g.line_to(x, cy.call(x)); x += 4
		g.line_to(W_ + IV.mx, hz + 1); g.close_path(); g.fill()
		if road:
			g.stroke_style = "#4c4c50"; g.line_width = U_ * .8; g.begin_path(); x = W_ * .4
			while x <= W_ + IV.mx: g.line_to(x, (cy.call(x) + hz) / 2 + U_ * .4 * sin(x / W_ * 9)); x += 6
			g.stroke(); g.stroke_style = "#e8e4d0"; g.line_width = U_ * .14; g.set_line_dash([U_ * .6, U_ * .9]); g.stroke(); g.set_line_dash([])
			g.stroke_style = "#3a3a3a"; g.line_width = .8; g.begin_path(); x = W_ * .48
			while x < W_ + IV.mx:
				var y: float = (cy.call(x) + hz) / 2; g.move_to(x, y - U_ * .6); g.line_to(x, y - U_ * 3); x += W_ * .11
			g.stroke())
func s6_mid(i: int) -> Dictionary:
	return layer(func(g: Ctx, W_: float, S: float, U_: float) -> void:
		var R := Srnd.new(61 + i); var r: float = S6R[i]; var gf := vgrad(S * .56, S * .95, [[0, "#7a8a44" if i > 1 else "#6a8a3e"], [1, "#3a4e24"]]); shape(g, gf, hill_y)
		nuraghe(g, W_ * .58, S * .6, S * .3, {la = -.75, ruin = r, lich = r * .5, mort = "#3a3226", ground = gf, grass = "rgba(130,130,50,.9)" if i > 1 else "rgba(50,80,34,.9)"})
		if r > 0: boulders(g, W_ * .58, S * .6, S * .3, int(r * 30), R)
		for h in S1.huts: hut(g, W_ * h[0], S * h[1], h[2] * U_, {seed = int(h[0] * 100) + 7, la = -.75, ruin = S6H[i]})
		tufts(g, -IV.mx, W_ + IV.mx, func(x: float) -> float: return hill_y(x) + U_, 140 + i * 170, U_ * (1.4 + i * .4), "rgba(150,150,60,.7)" if i > 1 else "rgba(60,90,40,.7)", R, S * .3)
		if i == 3:
			g.fill_style = "#3e5a2a"
			for j in 9:
				var x: float = -IV.mx + R.n() * (W_ + 2 * IV.mx); var y := hill_y(x) + S * (.03 + R.n() * .15); g.begin_path(); g.ellipse(x, y - U_ * 1.5, U_ * (2 + R.n() * 2), U_ * (1.4 + R.n()), 0, 0, TAU); g.fill())
func s6_draw(lt: float, _dt: float, L: Array) -> void:
	var W_: float = IV.W; var S: float = IV.SH; var U_: float = IV.U; var ph := .069 * (16 * lt - lt * lt); var cyc := fmod(ph, 1.0); var day := clampf(sin(cyc * TAU) * 2 + .5, 0, 1)
	IV.z = 1.04; IV.cx = -W_ * .01 * lt
	blit(L[0], 0)
	if cyc < .5:
		icam(0); var sx := -W_ * .1 + W_ * 1.2 * (cyc / .5); var sy := S * .5 - S * .38 * sin(cyc / .5 * PI); var r := U_ * 14
		ix.composite("lighter"); ix.draw_image(soft("255,225,160"), sx - r, sy - r, 2 * r, 2 * r); ix.composite("source-over")
	var st := iease((lt - .5) / 6.6) * 3; var i := mini(2, int(st)); var f := st - i; blit(L[1], .15); var ra := clampf(st - 1.6, 0, 1)
	if ra > 0: blit(L[2], .15, ra)
	blit(L[3 + i], .45)
	if f > 0: blit(L[4 + i], .45, f)
	ix.set_transform(1, 0, 0, 1, 0, 0); var na := .62 * (1 - day)
	if na > .01: ix.global_alpha = na; ix.fill_style = "#080e26"; ix.fill_rect(0, 0, IV.W, IV.H)
	ix.global_alpha = .1 * (.5 + .5 * sin(lt * 2.9)); ix.fill_style = "#c8a040"; ix.fill_rect(0, 0, IV.W, IV.H); ix.global_alpha = 1
	var y := roundi(-215 + 2241 * iease(lt / 7.3))
	itext("oggi" if lt > 7.3 else (str(-y) + " a.C." if y < 0 else str(y) + " d.C."), lt, .3, 7.9, S * .9, false)

# ------------------------------------------------------------------ 7. Othieri, oggi
var S7 := {ty = 0.0, rect = null}
func s7_sky(dawn: bool) -> Dictionary:
	return layer(func(g: Ctx, _W: float, S: float, _U: float) -> void:
		if not dawn: sky(g, [[0, "#02030a"], [.4, "#0a1230"], [.6, "#1a1f44"], [1, "#120f22"]]); stars(g, 160, 9, S * .55)
		else: sky(g, [[0, "#1a0e24"], [.25, "#4a1e30"], [.42, "#b8462a"], [.52, "#f08a3a"], [.58, "#ffc070"], [1, "#ffc070"]]))
func s7_far() -> Dictionary:
	return layer(func(g: Ctx, _W: float, S: float, U_: float) -> void: ridge(g, S * .5, U_ * 4, 9.2, "#3a2434", .9); ridge(g, S * .545, U_ * 3.5, 10.4, "#2a1a28", 1.1))
func belltower(g: Ctx, x: float, yb: float, w: float, h: float, col: String, dark: String, lit) -> void:
	g.fill_style = col; g.fill_rect(x - w / 2, yb - h, w, h); g.fill_style = dark
	for dx in [-.22, .22]:
		g.begin_path(); g.move_to(x + dx * w - w * .13, yb - h * .72); g.line_to(x + dx * w - w * .13, yb - h * .84); g.arc(x + dx * w, yb - h * .84, w * .13, PI, 0); g.line_to(x + dx * w + w * .13, yb - h * .72); g.fill()
	g.fill_style = col; g.fill_rect(x - w * .6, yb - h * .7, w * 1.2, h * .025); g.fill_rect(x - w * .6, yb - h * 1.0, w * 1.2, h * .03)
	g.begin_path(); g.move_to(x - w * .45, yb - h); g.quadratic_curve_to(x - w * .4, yb - h * 1.2, x, yb - h * 1.26); g.quadratic_curve_to(x + w * .4, yb - h * 1.2, x + w * .45, yb - h); g.fill()
	g.stroke_style = col; g.line_width = 1; g.begin_path(); g.move_to(x, yb - h * 1.26); g.line_to(x, yb - h * 1.36); g.move_to(x - w * .12, yb - h * 1.32); g.line_to(x + w * .12, yb - h * 1.32); g.stroke()
	if lit: g.stroke_style = lit; g.begin_path(); g.move_to(x - w / 2, yb - h); g.line_to(x - w / 2, yb); g.stroke()
func s7_town(dawn: bool) -> Dictionary:
	return layer(func(g: Ctx, W_: float, S: float, U_: float) -> void:
		var R := Srnd.new(71)
		var hill := func(x: float) -> float: return S * .6 - S * .05 * exp(-pow((x - W_ * .22) / (W_ * .3), 2)) - S * .035 * exp(-pow((x - W_ * .82) / (W_ * .28), 2))
		shape(g, "#3a2420" if dawn else "#11132a", hill)
		var pal: Array = [[196, 150, 110], [214, 176, 130], [180, 120, 90], [220, 196, 160], [170, 140, 120]] if dawn else [[60, 66, 96], [70, 74, 104], [54, 58, 86], [76, 80, 110]]
		var roof_c := "#6a3020" if dawn else "#25223a"; var haze: Array = [200, 110, 70] if dawn else [30, 34, 66]
		for r in 14:
			var f := minf(1, r / 10.0); var hs := U_ * (1.2 + f * 2.2); var x: float = -IV.mx + R.n() * hs
			if r == 3:
				belltower(g, W_ * .36, hill.call(W_ * .36) + 3 * S * .016, U_ * 3, U_ * 15, "#5a3a2e" if dawn else "#262a48", "#1a0e0a" if dawn else "#0a0b18", "rgba(255,190,110,.6)" if dawn else null)
				var dx := W_ * .6; var dy: float = hill.call(dx) + 3 * S * .016; g.fill_style = "#5e4032" if dawn else "#2a2c4a"; g.fill_rect(dx - U_ * 3, dy - U_ * 6, U_ * 6, U_ * 6)
				g.begin_path(); g.ellipse(dx, dy - U_ * 6, U_ * 3, U_ * 3.2, 0, PI, 0); g.fill(); g.fill_rect(dx - U_ * .5, dy - U_ * 10.5, U_, U_ * 1.6)
			if r == 6: belltower(g, W_ * .76, hill.call(W_ * .76) + 6 * S * .016, U_ * 3.4, U_ * 18, "#62402e" if dawn else "#2a2e4c", "#1a0e0a" if dawn else "#0a0b18", "rgba(255,190,110,.6)" if dawn else null)
			while x < W_ + IV.mx:
				var w := hs * (1.1 + R.n() * 1.4); var h := hs * (.8 + R.n() * 1.1); var yb: float = hill.call(x + w / 2) + r * S * .016 + hs * .3
				if R.n() < .08:
					g.fill_style = "#2a2a18" if dawn else "#0c1018"; g.circle(x + w / 2, yb - hs * .6, hs * .7); x += w; continue
				var c: Array = pal[int(R.n() * pal.size())]; var k := (.62 if dawn else .9) * (.85 + R.n() * .2); var hz := (1 - f) * .45
				g.fill_style = Color8(int(c[0] * k * (1 - hz) + haze[0] * hz), int(c[1] * k * (1 - hz) + haze[1] * hz), int(c[2] * k * (1 - hz) + haze[2] * hz)); g.fill_rect(x, yb - h, w, h)
				if R.n() < .6:
					g.fill_style = roof_c; g.begin_path(); g.move_to(x - hs * .08, yb - h); g.line_to(x + w * .5, yb - h - hs * .35); g.line_to(x + w + hs * .08, yb - h); g.fill()
					if dawn: g.stroke_style = "rgba(255,180,110,.55)"; g.line_width = .8; g.begin_path(); g.move_to(x, yb - h); g.line_to(x + w * .5, yb - h - hs * .35); g.stroke()
				var wl := .08 if dawn else .38
				var wy := yb - h + hs * .25
				while wy < yb - hs * .3:
					var wx := x + hs * .2
					while wx < x + w - hs * .25:
						var on := R.n() < wl; g.fill_style = "#ffd27a" if on else "rgba(10,8,12,.45)"; g.fill_rect(wx, wy, hs * .16, hs * .2); wx += hs * .45
					wy += hs * .42
				x += w + R.n() * hs * .25)
func s7_near() -> Dictionary:
	return layer(func(g: Ctx, W_: float, S: float, U_: float) -> void:
		var R := Srnd.new(73); var yf := func(x: float) -> float: return S * .78 + U_ * 2 * sin(x / W_ * 3 + .5) + U_ * .6 * sin(x / W_ * 13)
		shape(g, "#140c10", yf)
		tower(g, W_ * .04, S * .98, U_ * 26, U_ * 19, S * .36, {seed = 91, ruin = 1, drop = .2, jag = 2.6, lich = .45, la = .6, k = .5, mort = "#120a08", hl = .7}); boulders(g, W_ * .3, S * .86, S * .2, 9, R)
		tufts(g, -IV.mx, W_ + IV.mx, func(x: float) -> float: return S * .78 + U_ * 2 * sin(x / W_ * 3 + .5), 150, U_ * 2.6, "#0c0608", R, S * .15)
		g.stroke_style = "rgba(255,170,100,.45)"; g.line_width = 1.2; g.begin_path()
		var x := W_ * .15
		while x <= W_ + IV.mx: g.line_to(x, yf.call(x)); x += 4
		g.stroke())
func s7_tanit() -> Dictionary:
	var T: float = IV.SH * .36; var d: float = IV.d; var s := T * .42
	var t := Tela.nuova(tele, int(ceil(T * d)), int(ceil(T * d)))
	t.dipingi(func(g: Ctx) -> void:
		g.set_transform(d, 0, 0, d, T / 2 * d, T * .62 * d)
		glow(g, 0, -s * .45, T * .5, "255,150,50", .55)
		for pass_ in 2:  # bagliore (shadowBlur) e segno
			g.global_alpha = .35 if pass_ == 0 else 1.0; var ext := s * .04 if pass_ == 0 else 0.0
			g.fill_style = "#ffab3a"; g.stroke_style = "#ffab3a"; g.cap("round"); g.join("round")
			g.begin_path(); g.move_to(0, -s * .58 - ext); g.line_to(s * .3 + ext, ext); g.line_to(-s * .3 - ext, ext); g.close_path(); g.fill()
			g.line_width = s * .075 + ext * 2; g.begin_path(); g.move_to(-s * .37, -s * .76); g.quadratic_curve_to(-s * .37, -s * .6, -s * .22, -s * .6); g.line_to(s * .22, -s * .6); g.quadratic_curve_to(s * .37, -s * .6, s * .37, -s * .76); g.stroke()
			g.line_width = s * .08 + ext * 2; g.begin_path(); g.arc(0, -s * .88, s * .12, 0, TAU); g.stroke()
		g.global_alpha = 1; g.fill_style = "rgba(255,226,170,.55)"; g.begin_path(); g.move_to(0, -s * .44); g.line_to(s * .15, -s * .08); g.line_to(-s * .15, -s * .08); g.close_path(); g.fill())
	return {tela = t, tex = t.get_texture(), T = T}
func s7_draw(lt: float, _dt: float, L: Array) -> void:
	var W_: float = IV.W; var S: float = IV.SH; var U_: float = IV.U; var dn := iease((lt - .8) / 5.5)
	IV.z = 1.06 - .06 * iease(lt / 9); IV.cy = -S * .02 * iease(lt / 9)
	if S7.rect == null:
		S7.rect = stemma_rect(); var r: Rect2 = S7.rect
		S7.ty = maxf(S * .2, minf(S * .42, r.position.y + r.size.y * .52 - IV.bar)) if r.size.y > 0 else S * .3
	blit(L[0], 0)
	if dn > 0: blit(L[1], 0, dn)
	var tr := iease((lt - 1.8) / 5.2); var ty: float = S * .68 + (S7.ty - S * .68) * tr; var T: float = L[6].T
	icam(.08); ix.composite("lighter"); var lr := U_ * (20 + 90 * tr)
	ix.global_alpha = .5 * tr + .08; ix.draw_image(soft("255,150,60"), W_ / 2 - lr, ty - lr * .8, 2 * lr, 1.6 * lr); ix.global_alpha = minf(1, tr * 1.6); ix.draw_image(L[6].tex, W_ / 2 - T / 2, ty - T * .62, T, T); ix.global_alpha = 1; ix.composite("source-over")
	blit(L[2], .15); blit(L[3], .35)
	if dn > 0: blit(L[4], .35, dn)
	if tr > 0:
		icam(.35); ix.composite("lighter"); ix.global_alpha = .3 * tr; var r2 := W_ * (.4 + .8 * tr); ix.draw_image(soft("255,140,60"), W_ / 2 - r2, ty - r2 * .5, 2 * r2, r2 * 1.2); ix.global_alpha = 1; ix.composite("source-over")
	blit(L[5], 1)
	itext("Othieri, oggi.", lt, 3, 7.6, S * .1, true); itext("Qualcuno sta per rialzare la testa.", lt, 3.8, 7.6, S * .1 + minf(W_ * .07, 36) * 1.5, false)
	IV.stemA = iease((lt - 7.8) / 1.6)
	if lt >= 9.6 and not IV.menuT: IV.menuT = 1; show_menu()
## dove l'HUD mette lo stemma nel menu (stesso calcolo di Hud._menu)
func stemma_rect() -> Rect2:
	var W_: float = IV.W; var H_: float = IV.H
	var n := 5 if load_save() else 4
	var bh := 14 * 2 + n * 47 + (n - 1) * 10.0; var sp := 2.0 * H_ / 100
	var stem_h := clampf(H_ - bh - 26 - sp * 3 - 20, 60, 400)
	var tex: Texture2D = hud_stemma
	if tex == null: return Rect2()
	var sw := minf(minf(W_ * .96, 640.0), stem_h * tex.get_width() / tex.get_height()); var shh := sw * tex.get_height() / tex.get_width()
	return Rect2(W_ / 2 - sw / 2, sp, sw, shh)
var hud_stemma: Texture2D
func draw_stemma(a: float) -> void:
	var r := stemma_rect(); var W_: float = IV.W; var H_: float = IV.H
	ix.set_transform(1, 0, 0, 1, 0, 0); ix.global_alpha = a * .35; ix.fill_style = "#0b0505"; ix.fill_rect(0, 0, W_, H_)
	if r.size.x <= 0:
		ix.global_alpha = a; ix.font("%dpx Bungee, Impact, sans-serif" % roundi(W_ * .2)); ix.text_align = 1; ix.text_baseline = 1; ix.fill_style = "#f2b632"; ix.fill_text("FURO", W_ / 2, H_ * .3); ix.global_alpha = 1; return
	var c := r.get_center(); var R := maxf(r.size.x, r.size.y) * .75
	ix.composite("lighter"); ix.global_alpha = a * .55; ix.draw_image(soft("255,140,50"), c.x - R, c.y - R, 2 * R, 2 * R); ix.composite("source-over")
	ix.global_alpha = a; var k := 1.04 - .04 * a; var w := r.size.x * k; var h := r.size.y * k; ix.draw_image(hud_stemma, c.x - w / 2, c.y - h / 2, w, h); ix.global_alpha = 1

# ------------------------------------------------------------------ audio dell'intro
const MEL := [0, 2, 4, 2, 0, 4, 5, 4, 2, 4, 7, 5, 4, 2, 0, -1, 0, 2, 4, 4, 5, 7, 5, 4]
const IAL := [[.3, .42], [.22, .3], [.16, .58], [.12, .48], [.55, 0], [.28, .2], [.14, .5]]
var DR: Array = []
var ia := {nt = 0.0, ni = 0, di = 0, clock = 0.0}
func _dr() -> void:
	var t := .6
	while t < 10: DR.append([t, .35]); t += 2.4
	t = 10.3
	while t < 18: DR.append([t, .45]); t += 1.5
	t = 18.3; var iv := 1.25
	while t < 28: DR.append([t, .55 + (t - 18) * .03]); t += iv; iv = maxf(.4, iv * .9)
	t = 28
	while t < 41.5:
		if t < 33 or t > 35: DR.append([t, .85])
		t += .4 if t < 33 else .3
	DR.append([61, .6]); DR.append([63.5, .7])
func ia_start() -> void:
	if not suono or muted: return
	suono.intro_on = true; suono.i_lp = 16000; ia.nt = 0.0; ia.ni = 0; ia.di = 0; ia.clock = 0.0
func ia_scene(k: int) -> void:
	if not suono or not suono.intro_on: return
	var l: Array = IAL[k]; suono.i_wind_t = l[0]; suono.i_bord_t = l[1]; suono.i_bord_k = .2 if k == 4 else .8
func ia_step(t: float, dt: float) -> void:
	if not suono or not suono.intro_on: return
	ia.clock += dt
	while ia.nt < ia.clock + .02:
		var n: int = MEL[ia.ni % MEL.size()]; suono.i_mel = 440 * pow(2, n / 12.0)
		if ia.ni % 4 == 0: suono.i_mel2 = 659.3 if ia.ni % 8 else 587.3
		ia.nt += .26 if ia.ni % 3 == 2 else .17; ia.ni += 1
	while ia.di < DR.size() and DR[ia.di][0] <= t:
		if t - DR[ia.di][0] < .15: ia_drum(DR[ia.di][1])
		ia.di += 1
func ia_drum(v: float) -> void: tone(78, .6, "sine", v, 36); noise(.12, v * .35, 260)
func ia_impact(big: bool) -> void:
	if not suono or not suono.intro_on: return
	ia_drum(1.0 if big else .6); noise(.8 if big else .35, .7 if big else .35, 380.0 if big else 900.0)
	for i in (4 if big else 2): dopo_timer(i * .03 + .001, func() -> void: tone(1400 + randi() % 17 * 100, .18, "square", .04))
func ia_chord() -> void:
	if muted: return
	if suono: suono.accordo()
func ia_stop() -> void:
	if suono: suono.intro_on = false; suono.i_wind_t = 0; suono.i_bord_t = 0

# ------------------------------------------------------------------ regia
var SC: Array = []
var INTRO_LEN := 0.0
func _sc() -> void:
	SC = [{d = 10.0, jobs = [s1_sky, s1_far, s1_mid, s1_near], draw = s1_draw}, {d = 8.0, jobs = [s2_sky, s2_sea, s2_beach, mk_ships, sprites], draw = s2_draw},
		{d = 10.0, jobs = [s3_sky, s3_far, s3_mid, s3_near], draw = s3_draw}, {d = 15.0, jobs = [s4_sky, s4_far, s4_ground, sprites], draw = s4_draw},
		{d = 8.0, jobs = [s5_sky, s5_far, s5_mid_a, s5_mid_b, s5_near], draw = s5_draw},
		{d = 8.0, jobs = [s6_sky, s6_far.bind(false), s6_far.bind(true), s6_mid.bind(0), s6_mid.bind(1), s6_mid.bind(2), s6_mid.bind(3)], draw = s6_draw},
		{d = 11.0, jobs = [s7_sky.bind(false), s7_sky.bind(true), s7_far, s7_town.bind(false), s7_town.bind(true), s7_near, s7_tanit], draw = s7_draw}]
	INTRO_LEN = 0.0
	for s in SC: s.t0 = INTRO_LEN; INTRO_LEN += s.d
func intro_resize(w: float, h: float, menu := false) -> void:
	IV.d = minf(get_tree().root.get_final_transform().get_scale().x, 1.6)
	IV.W = w; IV.H = h; IV.bar = 0.0 if menu else roundf(h * (.09 if h > w else .07)); IV.SH = h - 2 * IV.bar
	IV.U = minf(w, IV.SH * .75) / 100; IV.mx = roundf(w * .1); IV.my = roundf(IV.SH * .06); _libera(); IV.L = []; IV.spr = null; S7.rect = null
func _libera() -> void:
	for t in _vecchie: if is_instance_valid(t): t.queue_free()
	_vecchie = []
	for L in IV.L:
		if L == null: continue
		_libera_scena(L)
func _libera_scena(L: Array) -> void:
	for c in L:
		if c is Dictionary and c.has("tela") and is_instance_valid(c.tela): c.tela.queue_free()
		elif c is Array:
			for q in c: if q is Dictionary and q.has("tela") and is_instance_valid(q.tela): q.tela.queue_free()
func ensure(k: int) -> Array:
	while IV.L.size() <= k: IV.L.append(null)
	if IV.L[k] == null: IV.L[k] = []
	var L: Array = IV.L[k]; var J: Array = SC[k].jobs
	while L.size() < J.size(): L.append(null)
	for j in J.size():
		if L[j] == null: L[j] = J[j].call()
	return L
func bake_step(k: int) -> void:
	if k >= SC.size(): return
	while IV.L.size() <= k: IV.L.append(null)
	if IV.L[k] == null: IV.L[k] = []
	var L: Array = IV.L[k]; var J: Array = SC[k].jobs
	while L.size() < J.size(): L.append(null)
	for j in J.size():
		if L[j] == null: L[j] = J[j].call(); return
func intro_frame(dt: float) -> void:
	if not intro_attiva: return
	dt = minf(dt, .1); intro_t += dt; var t := intro_t
	if t >= INTRO_LEN: end_intro(true); return
	var k := 0
	while k < SC.size() - 1 and t >= SC[k + 1].t0: k += 1
	if k != IV.k:
		IV.k = k
		if k > 0 and IV.L.size() > k - 1 and IV.L[k - 1] != null: _libera_scena(IV.L[k - 1]); IV.L[k - 1] = null
		QL.fill(0); ia_scene(k); S4.init = 0; S5.dust = 0
		if k == 6: S7.rect = null
	var S: Dictionary = SC[k]; var lt: float = t - S.t0; var L := ensure(k)
	if lt > .4: bake_step(k + 1)
	ia_step(t, dt)
	if k == 6 and lt >= 7.8 and lt - dt < 7.8: ia_chord()
	p_step(dt * s4slow(lt) if k == 3 else dt)
	IV.cx = 0.0; IV.cy = 0.0; IV.sx = 0.0; IV.sy = 0.0; IV.z = 1.0; IV.stemA = 0.0
	ix.set_transform(1, 0, 0, 1, 0, 0); ix.fill_style = "#000"; ix.fill_rect(0, 0, IV.W, IV.H)
	S.draw.call(lt, dt, L)
	var fi := .7 if k else 1.8; var fo := .7 if k < SC.size() - 1 else 0.0
	var fa := 1 - lt / fi if lt < fi else 0.0
	if fo and S.d - lt < fo: fa = maxf(fa, 1 - (S.d - lt) / fo)
	ix.set_transform(1, 0, 0, 1, 0, 0)
	if fa > 0: ix.global_alpha = fa; ix.fill_style = "#000"; ix.fill_rect(0, 0, IV.W, IV.H); ix.global_alpha = 1
	ix.fill_style = "#000"; ix.fill_rect(0, 0, IV.W, IV.bar); ix.fill_rect(0, IV.H - IV.bar, IV.W, IV.bar)
	if IV.stemA > 0: draw_stemma(IV.stemA)
func start_intro() -> void:
	intro_attiva = true; intro_t = 0.0; IV.k = -1; IV.menuT = 0; QL.fill(0); drone_stop(); ia_start(); _intro_size_pending = true
var _intro_size_pending := false
func end_intro(to_menu: bool) -> void:
	var was := intro_attiva; intro_attiva = false
	if was and to_menu and IV.menuT: MB.bar0 = IV.bar; MB.tyS = S7.ty + IV.bar
	if was: ia_stop(); ls_set(INTRO_KEY, "1"); _libera(); IV.L = []; IV.spr = null
	if to_menu and not menu_aperto: show_menu()
## all'uscita: scene dell'intro e sfondo del menu liberati come quando si esce dall'intro (spezza i riferimenti circolari)
func chiudi_intro() -> void:
	if intro_attiva: intro_attiva = false; _libera(); IV.L = []; IV.spr = null
	menu_bg_stop()
func rivedi_intro() -> void: sfx("tick"); hide_menu(); menu_bg_stop(); start_intro()

# ------------------------------------------------------------------ sfondo del menu
var MB := {L = null, t = 0.0, acc = 0.0, tyS = -1.0, bar0 = 0.0, last = []}
func menu_bg_start(w: float, h: float) -> void:
	intro_resize(w, h, true); IV.bar = -roundf(IV.SH * .1)
	MB.L = [s7_sky(true), s7_far(), s7_town(true), s7_near(), s7_tanit()]; MB.t = 0.0; MB.acc = 1.0; QL.fill(0)
func menu_bg_stop() -> void:
	if MB.L: _libera_scena(MB.L)
	MB.L = null; MB.tyS = -1.0; MB.bar0 = 0.0
func hide_menu() -> void: super(); menu_bg_stop()
var c3d: Node  # Citta3D (G0.8)
var m3d: Node  # Menu3D (G0.7): la conca in 3D; finché non è pronta resta lo sfondo dipinto
func menu_bg(x: Ctx, w: float, h: float) -> void:
	ix = x
	if m3d and m3d.pronto:
		m3d.usato = Engine.get_process_frames(); m3d.misura(Vector2(w, h) * get_tree().root.get_final_transform().get_scale())
		x.set_transform(1, 0, 0, 1, 0, 0); x.draw_image(m3d.texture(), 0, 0, w, h)
		if MB.L: menu_bg_stop()
		return
	if MB.L == null or absf(IV.W - w) > 1 or absf(IV.H - h) > 1: menu_bg_start(w, h)
	var dt := get_process_delta_time(); MB.t += dt
	var W_: float = IV.W; var S: float = IV.SH; var U_: float = IV.U; var t: float = MB.t; var L: Array = MB.L
	var tr := iease(t / 2.5); var pu := .5 + .5 * sin(t * 1.2); var ty_e := S * .6; var ty0: float = MB.tyS - IV.bar
	var ty: float = ty0 + (ty_e - ty0) * tr if MB.tyS >= 0 else ty_e; var T: float = L[4].T * (1 - .4 * tr)
	IV.z = 1.03; IV.cx = W_ * .03 * sin(t * .09); IV.cy = S * .008 * sin(t * .13); IV.sx = 0.0; IV.sy = 0.0
	x.set_transform(1, 0, 0, 1, 0, 0); x.fill_style = "#140c10"; x.fill_rect(0, 0, w, h); blit(L[0], 0); blit(L[1], .15)
	icam(.08); x.composite("lighter"); var lr := U_ * (85 + 12 * pu); x.global_alpha = .4 + .18 * pu; x.draw_image(soft("255,150,60"), W_ / 2 - lr, ty - lr * .8, 2 * lr, 1.6 * lr)
	x.global_alpha = .82 + .18 * pu; x.draw_image(L[4].tex, W_ / 2 - T / 2, ty - T * .62, T, T); x.global_alpha = 1; x.composite("source-over")
	blit(L[2], .35)
	icam(.35); x.composite("lighter"); x.global_alpha = .2 + .1 * pu; var r2 := W_ * 1.1; x.draw_image(soft("255,140,60"), W_ / 2 - r2, ty - r2 * .5, 2 * r2, r2 * 1.2); x.global_alpha = 1; x.composite("source-over")
	blit(L[3], 1)
	if randf() < dt * 3: p_add(0, randf() * W_, S * (.65 + randf() * .35), (randf() - .5) * U_, -U_ * (2 + randf() * 3), 4 + randf() * 3, U_ * (.25 + randf() * .2), .6)
	p_step(dt); p_draw(.6)
	if MB.bar0 > 0 and tr < 1:
		var b: float = MB.bar0 * (1 - tr); x.set_transform(1, 0, 0, 1, 0, 0); x.fill_style = "#000"; x.fill_rect(0, 0, W_, b); x.fill_rect(0, IV.H - b, W_, b)
	x.set_transform(1, 0, 0, 1, 0, 0)

# ------------------------------------------------------------------ schermata "Tocca per iniziare" e intro sull'HUD
func dopo_core() -> void:
	super()
	if not _intro_pronta: _q_init(); _dr(); _sc(); _intro_pronta = true
## G0.6: prima della mappa (in _ready, mentre la mappa si legge nel thread) servono solo salvataggi, audio e scene
## dell'intro: così "Tocca per iniziare" compare subito e intro e menu girano mentre il resto si carica.
var _intro_pronta := false
func prima_della_mappa(m: Node2D) -> void:
	_ls_load()
	muted = bool(ls_get("furo_muto", false))
	carica_impostazioni()
	if not _prova: Engine.max_fps = clampi(int(ls_get("furo_maxfps", 60)), 30, 120)
	if not suono: suono = load("res://scripts/Suono.gd").new(); suono.name = "Suono"; m.add_child(suono); suono.muto = muted
	_q_init(); _dr(); _sc(); _intro_pronta = true
	boot_open = true; menu_aperto = false; paused = true
## a mappa caricata: avvio() della storia riapre il menu; qui si rimette dov'era il giocatore (schermata iniziale, intro o menu)
func avvio() -> void:
	var b := boot_open; var m := menu_aperto
	if not m3d: m3d = load("res://scripts/Menu3D.gd").new(); m3d.name = "Menu3D"; add_child(m3d)  # mesh in un thread
	if not c3d: c3d = load("res://scripts/Citta3D.gd").new(); c3d.name = "Citta3D"; add_child(c3d)  # prova della città 3D (G0.8): accesa dalle Impostazioni
	super()
	if b: menu_aperto = false; boot_open = true; paused = true; drone_stop()
	elif intro_attiva: menu_aperto = m; drone_stop()
	else: menu_aperto = true
func boot_tocca() -> void:
	boot_open = false
	if ls_get("furo_tema", null) == null: scelta_tema = true; return
	_dopo_boot()
func _dopo_boot() -> void:
	if str(ls_get(INTRO_KEY, "")) == "1": show_menu()
	else: start_intro()
func tema_scelto() -> void: scelta_tema = false; _dopo_boot()
func intro_draw_screen(x: Ctx, w: float, h: float, hud) -> void:
	ix = x; hud_stemma = hud.stemma
	if boot_open: _boot(x, w, h, hud); return
	if scelta_tema: hud._scelta_tema(true); return
	if _intro_size_pending or absf(IV.W - w) > 1 or absf(IV.H - h) > 1: intro_resize(w, h); _intro_size_pending = false
	intro_frame_seek()
	intro_frame(get_process_delta_time() if not IV.freeze else 0.0)
	x.set_transform(1, 0, 0, 1, 0, 0); x.composite("source-over")
	if intro_attiva and not menu_aperto:
		var bw = hud.tw("Salta ›", "700 13px Rubik") + 28; var r = Rect2(w - 12 - bw, 12 + hud.ins.y, bw, 34)
		hud.rr(r, 17, "rgba(16,19,24,.74)", "rgba(255,255,255,.16)"); hud.t("Salta ›", r.get_center().x, r.get_center().y, "700 13px Rubik", "#f6f1e4", 1, 1)
		hud.hit(r, func(_p) -> void: end_intro(true))
var boot_logo: Texture2D
var _logo_grigio: Texture2D
var _detto := false
## 0.13.2: caricamento vero prima di "Tocca per iniziare". Pesi = secondi misurati sul PC (0.13.3, GTX 1060); la fase in corso
## avanza col tempo verso il 90% (1 − e^(−t/peso), col peso allungato se il telefono è più lento della mappa sul PC), quella
## finita vale 1; la barra non torna mai indietro e arriva in fondo solo quando tutto è pronto. Una fase che non finisce entro
## 4 volte il suo tempo (almeno 40 s) si salta e si scrive nel log: lo schermo non resta mai fermo.
const FASI := [
	["mappa", 3.6, "Leggo le strade di Othieri…"],
	["mappa piccola", 0.5, "Dipingo la mappa…"],
	["menu 3D", 0.3, "Alzo le colline e le case…"],
	["personaggi", 1.7, "Sveglio la gente del paese…"],
	["materiali", 0.6, "Preparo i colori…"],
	["partenza", 3.4, "Sistemo le vie dove comincerai…"],
]
var car_fine := {}      # fase -> ms dall'apertura a cui è finita
var car_saltate: Array = []
var car_p := 0.0        # avanzamento (mai indietro)
var car_vis := 0.0      # quello disegnato (insegue car_p)
var car_pronto := false
var _car_3d := false
var _car_t0 := 0      # primo fotogramma della schermata (prima c'è solo l'avvio del motore)    # blocchi 3D della partenza già chiesti
func fretta() -> bool: return boot_open and not car_pronto
func _fase_pronta(nome: String) -> bool:
	match nome:
		"mappa": return loaded and c3d != null  # letta e attaccata (avvio fatto)
		"mappa piccola": return _map_pronta
		"menu 3D": return m3d != null and m3d.pronto
		"personaggi": return c3d != null and c3d.personaggi_pronti() and (citta3d == 0 or c3d.scalda_personaggi())
		"materiali": return citta3d == 0 or (c3d != null and c3d.scalda())
		"partenza":
			if citta3d == 0: return partenza_2d
			if c3d == null or not c3d.porte_fatte: return false
			if not _car_3d: _car_3d = true; c3d.prepara_partenza3d(punti_partenza())
			return c3d.partenza_avanza() >= 1.0 and partenza_2d  # palazzi (thread) e suolo insieme
	return true
func _caricamento() -> void:
	if car_pronto: return
	var ora := Time.get_ticks_msec()
	if _car_t0 == 0: _car_t0 = ora
	var t_map: float = car_fine.get("mappa", 0)
	var lento := maxf(1.0, ((t_map - _car_t0) / 1000.0) / FASI[0][1]) if t_map > 0 else 1.0
	var tot := 0.0; var fatto := 0.0; var tutte := true
	for f in FASI:
		var nome: String = f[0]; var peso: float = f[1]
		tot += peso
		if car_fine.has(nome): fatto += peso; continue
		var inizio := float(_car_t0) if nome == "mappa" else t_map
		if nome != "mappa" and t_map == 0: tutte = false; continue
		if _fase_pronta(nome):
			car_fine[nome] = ora; fatto += peso
			print("CARICAMENTO %s pronta a %d ms (%d ms)" % [nome, ora, ora - int(inizio)])
			continue
		var dt := (ora - inizio) / 1000.0
		if dt > maxf(40.0, peso * lento * 4.0):
			car_fine[nome] = ora; car_saltate.append(nome); fatto += peso
			push_warning("Caricamento: fase \"%s\" saltata dopo %.0f s" % [nome, dt]); print("CARICAMENTO %s SALTATA a %d ms" % [nome, ora])
			continue
		tutte = false
		fatto += peso * 0.9 * (1.0 - exp(-dt / (peso * lento)))
	car_p = maxf(car_p, minf(fatto / tot, 0.995))
	if tutte:
		car_p = 1.0; car_pronto = true
		var d := ""
		for f in FASI: d += "%s %.1f s · " % [f[0], (car_fine[f[0]] - (float(_car_t0) if f[0] == "mappa" else float(car_fine.mappa))) / 1000.0]
		print("CARICAMENTO pronto a %d ms dall'apertura · %s%s" % [ora, d, ("saltate: " + ", ".join(car_saltate)) if car_saltate else "nessuna saltata"])
func _frase() -> String:
	for f in FASI:
		if not car_fine.has(f[0]): return f[2]
	return ""
func _boot(x: Ctx, w: float, h: float, hud) -> void:
	_caricamento()
	car_vis = minf(car_p, car_vis + get_process_delta_time() * (0.6 if car_p >= 1.0 else 0.35))
	if car_p >= 1.0 and car_vis > 0.985: car_vis = 1.0
	var g := Ctx.radial(w / 2, h * .38, 0, w / 2, h * .38, maxf(w, h) * .62)
	g.add_color_stop(0, "#5a2410"); g.add_color_stop(.45, "#2a0f08"); g.add_color_stop(.8, "#0b0606"); g.add_color_stop(1, "#0b0606")
	x.fill_style = g; x.fill_rect(0, 0, w, h)
	if boot_logo == null:
		boot_logo = load("res://assets/logo/furo-simbolo-boot.png")
		var im: Image = boot_logo.get_image()
		if im:
			if im.is_compressed(): im.decompress()
			im.adjust_bcs(1.0, 0.9, 0.0); _logo_grigio = ImageTexture.create_from_image(im)
	var lw := minf(minf(w * .7, h * .46), 360.0); var tot := lw + 6 + 18 + 22 + 24 + 6 + 16
	var y := h / 2 - tot / 2
	var pronto := car_vis >= 1.0 and _intro_pronta and SC.size() > 0
	x.composite("lighter"); x.global_alpha = .35 * (0.3 + 0.7 * car_vis); x.draw_image(soft("255,140,40"), w / 2 - lw * .7, y - lw * .2, lw * 1.4, lw * 1.4); x.global_alpha = 1; x.composite("source-over")
	if boot_logo:
		# stemma spento (12%, grigio) che si riempie di colore dal basso; anello sottile ocra attorno
		if _logo_grigio: x.global_alpha = .12; x.draw_image(_logo_grigio, w / 2 - lw / 2, y, lw, lw); x.global_alpha = 1
		var tw := float(boot_logo.get_width()); var th := float(boot_logo.get_height())
		var p := car_vis
		if p > 0.002: x.draw_image_region(boot_logo, 0, th * (1 - p), tw, th * p, w / 2 - lw / 2, y + lw * (1 - p), lw, lw * p)
		if not pronto:
			var rr := lw * .53
			x.line_width = 2.0; x.stroke_style = "rgba(242,197,138,.16)"; x.begin_path(); x.arc(w / 2, y + lw / 2, rr, 0, TAU); x.stroke()
			x.stroke_style = "#d9a441"; x.begin_path(); x.arc(w / 2, y + lw / 2, rr, -PI / 2, -PI / 2 + TAU * maxf(p, 0.005)); x.stroke()
	y += lw + 6
	hud.t("O T H I E R I", w / 2, y + 9, "700 15px Rubik", "#f2c58a", 1, 1); y += 18 + 22
	if pronto:
		x.global_alpha = .35 + .65 * (.5 + .5 * cos(Time.get_ticks_msec() / 1000.0 * TAU / 1.4))
		hud.t("Tocca per iniziare", w / 2, y + 12, "700 18px Rubik", "#f6f1e4", 1, 1); x.global_alpha = 1
	else:
		hud.t("%d%%" % int(car_vis * 100), w / 2, y + 12, "700 18px Rubik", "#f6f1e4", 1, 1)
	y += 30; hud.t("Meglio con l'audio acceso" if pronto else _frase(), w / 2, y + 8, "13px Rubik", "#b9b2a2", 1, 1)
	if pronto: hud.hit(Rect2(0, 0, w, h), func(_p) -> void: boot_tocca())
	if pronto and not _detto: _detto = true; print("G: \"Tocca per iniziare\" a %d ms dall'apertura" % Time.get_ticks_msec())

# ------------------------------------------------------------------ prove: --intro=<s> salta a quell'istante (introSeek), --boot lascia la schermata iniziale
func debug_prepara(a: Dictionary) -> void:
	if a.has("boot"): return
	if a.get("fai", "") == "interfaccia": boot_open = false; scelta_tema = true; return  # G0.13: scelta dell'interfaccia del primo avvio
	if a.has("bench"): debug_bench()
	boot_open = false
	if a.has("menu"): show_menu()
	if a.get("fai", "") == "creatore":
		show_menu(); hide_menu(); open_creator()
		if a.has("seme"): seed(int(a.seme)); creator_casuale()  # G0.11: un personaggio a caso ma sempre lo stesso (foto)
		if a.has("look"):  # G0.12: --look=top:maglietta,build:magra,h:1.105 (valori del look da provare)
			for kv in str(a.look).split(","):
				var q := kv.split(":"); player.look[q[0]] = float(q[1]) if q[1].is_valid_float() else q[1]
			look_changed(player.look)
		return
	if a.has("intro"):
		hide_menu(); drone_stop(); start_intro(); _intro_seek = float(a.intro); IV.freeze = true; return
	super(a)
var _intro_seek := -1.0
func intro_frame_seek() -> void:
	if _intro_seek < 0 or not intro_attiva or _intro_size_pending: return
	intro_t = maxf(0, _intro_seek - 1.2); ia.di = DR.size(); _intro_seek = -1.0
	for i in 23: _intro_passo(.05)
func _intro_passo(dt: float) -> void: intro_frame(dt)
## --bench: tempo delle prove di collisione su punti fissi intorno alla partenza (per misurare le ottimizzazioni)
func debug_bench() -> void:
	seed(7); var pts: Array = []
	for i in 20000: pts.append(Vector2(player.x + randf_range(-3000, 3000), player.y + randf_range(-3000, 3000)))
	var t0 := Time.get_ticks_usec(); var n := 0
	for p in pts: if car_blocked(p.x, p.y): n += 1
	var t1 := Time.get_ticks_usec(); var m := 0
	for p in pts: if on_drive_road_at(p.x, p.y): m += 1
	var t2 := Time.get_ticks_usec(); var s := 0
	for p in pts: if solid_at(p.x, p.y, true): s += 1
	print("BENCH car_blocked %.2f µs (%d bloccati) · on_drive_road_at %.2f µs (%d) · solid_at %.2f µs (%d)" % [(t1 - t0) / 20000.0, n, (t2 - t1) / 20000.0, m, (Time.get_ticks_usec() - t2) / 20000.0, s])
