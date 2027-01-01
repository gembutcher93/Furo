extends "res://scripts/g/g1_disegno.gd"
## people.js della web app: personaggi vettoriali visti dall'alto, rivolti verso +x.
## Ogni combinazione aspetto + fotogramma si dipinge una volta in un atlante (cache LRU) e poi si usa come sprite.

const PS := 4.0
const PBOX := 28.0
const OUTL := "rgba(30,19,12,.92)"
const SILVER := "#dfe4ea"
# da story.js
const SKINS := ["#f3d2b3", "#e6b893", "#cf9a6c", "#b07a4f", "#8a5a36", "#5e3b22"]
const HAIRCOLS := ["#121010", "#3b2414", "#6b4325", "#a8753e", "#d8c08a", "#8c8c8c", "#7a1f1f"]
const CLOTHES := ["#1d1d1f", "#f2f0ea", "#b8312f", "#2c5aa0", "#2f7d4f", "#e0a526", "#6e4aa8", "#5a5048"]
const PANTS := ["#24262b", "#2f3d5c", "#4a3f33", "#6b6b6b", "#1f3a2c"]
const HAIRSTYLES := ["rasato", "corti", "lunghiLisci", "cresta", "coda", "pelato", "undercut", "tirati", "sfumati", "ricci", "afro", "chignon", "raccolti", "lunghiMossi", "caschetto", "dreadlock"]
const LOOK_KEYS := ["sex", "skin", "skinHex", "hair", "hairHex", "hs", "style", "beard", "glasses", "septum", "plugs", "lip", "nose", "rings", "forehead", "tattoo",
	"top", "shirt", "shirtHex", "print", "jersey", "trim", "bottom", "pants", "pantsHex", "gloves", "width", "arm", "mask", "badge", "sides", "cap", "capHex", "scrub", "bag", "hood"]

var p_atlas: Tela
var p_budget := 0
var pshadow: Texture2D

## valore "vero" alla JS (null, false, 0 e "" contano come assenti)
static func jv(L: Dictionary, k: String, d = null):
	var v = L.get(k)
	if v == null or (v is bool and not v) or ((v is int or v is float) and v == 0) or (v is String and v == ""): return d
	return v

func attach_moduli() -> void:
	super()
	p_atlas = Tela.nuova(tele, 2048, 2048); p_atlas.come_atlante(int(PBOX * PS), int(PBOX * PS))
	var t := Tela.nuova(tele, 64, 64)
	t.dipingi(func(g: Ctx) -> void:
		var gr := Ctx.radial(32, 32, 4, 32, 32, 32)
		gr.add_color_stop(0, "rgba(20,10,4,.42)"); gr.add_color_stop(.6, "rgba(20,10,4,.25)"); gr.add_color_stop(1, "rgba(20,10,4,0)")
		g.fill_style = gr; g.fill_rect(0, 0, 64, 64))
	pshadow = t.get_texture()

## 0.14.3: col 3D i passanti piatti sono lontani: niente pittura qui (5-17 ms), per qualche fotogramma solo ombra finché il thread finisce
func person_budget() -> void: p_budget = 0 if vista3d.has_area() else 2
func fine_render_moduli() -> void:
	super()
	_persone_pronte(); p_budget = 2
	p_atlas.fine_fotogramma()

## confronto alla JS: tipi diversi = diverso (in GDScript int == String dà errore)
static func jeq(L: Dictionary, k: String, v: String) -> bool:
	var x = L.get(k)
	return x is String and x == v

static func _arr(L: Dictionary, k: String, arr: Array, d: String) -> String:
	var v = L.get(k)
	if (v is int or v is float) and int(v) >= 0 and int(v) < arr.size(): return arr[int(v)]
	return d

func look_key(L: Dictionary) -> String:
	var k = L.get("_k")
	if k: return k
	var s := ""
	for key in LOOK_KEYS: s += str(L.get(key, "")) + "|"
	L["_k"] = s
	return s
func look_changed(L: Dictionary) -> void: L.erase("_k")

## fotogrammi: 0-7 camminata, 8 fermo, 9-12 colpo, 13 sdraiato, 14 seduto
func p_frame(o: Dictionary) -> int:
	if o.get("lying"): return 13
	if o.get("sit"): return 14
	var atk: float = o.get("atk", 0.0)
	if atk > 0: return 9 + mini(3, int(sin(minf(1, atk) * PI) * 4))
	var walk: float = o.get("walk", 0.0)
	if not walk: return 8
	var t := walk / 6.2832
	return int((t - floorf(t)) * 8)

## disegna la persona nel sistema già ruotato del chiamante; o.a = angolo nel mondo (per l'ombra)
func draw_person(c: Ctx, L, o: Dictionary) -> void:
	# città 3D (G0.10): le persone del mondo che non sono pedoni (personaggi fissi, nemici, clienti…) si fanno in 3D
	if vista3d.has_area() and not o.has("ped") and (dyn.values().has(c) or c == get("xi2")):
		persone_3d.append([c.t.origin, c.t.get_rotation(), L, o]); return
	var f := p_frame(o); var a: float = o.get("a", 0.0)
	var w: float = jv(L, "width", 1.0) * (.86 if jeq(L, "sex", "f") else 1.0); var hh: float = jv(L, "h", 1.0)
	if hh != 1: c.save(); c.scale(hh, hh)
	var lx := 1.6 * cos(a) + 2.4 * sin(a); var ly := -1.6 * sin(a) + 2.4 * cos(a)
	var rx := 13.0 if f == 13 else 5.5 * w + 1.5; var ry := 7.0 if f == 13 else 8.6 * w + 1
	c.draw_image(pshadow, lx - rx, ly - ry, rx * 2, ry * 2)
	var band: String = o.get("bandana", "")
	var cell := -1 if f == 13 else person_sprite(L, f, band)
	if cell >= 0:
		var r := p_atlas.rect_di(cell)
		c.draw_image_region(p_atlas.get_texture(), r.position.x, r.position.y, r.size.x, r.size.y, -PBOX / 2, -PBOX / 2, PBOX, PBOX)
	elif cell == -1: paint_person(c, L, f, band)
	var atk: float = o.get("atk", 0.0); var wpn: int = o.get("weapon", 0)
	if atk > 0 and wpn:
		var e := sin(minf(1, atk) * PI); var sh := (6.3 if jeq(L, "sex", "f") else 6.7) * w; var hx := 2.5 + e * 7.5; var hy := sh * .75 - e * 2
		c.save(); c.translate(hx, hy)
		if wpn == 1 or wpn == 3: c.rotate(-0.9 + atk * 1.6); c.translate(2.8, 0); c.scale(.48, .48); paint_knife(c, "resolza" if wpn == 3 else "leppa")
		if wpn > 3: c.scale(.6, .6); c.translate(8, 0); paint_knife(c, get("WEAPONS")[wpn].k)
		if wpn == 2: c.fill_style = "#c9ccd2"; c.fill_rect(0, -.8, 9, 1.6); c.stroke_style = OUTL; c.line_width = .4; c.stroke_rect(0, -.8, 9, 1.6)
		c.restore()
	if hh != 1: c.restore()

## sprite della persona: se manca si dipinge in un thread (fino a 8 insieme) e intanto si usa un altro fotogramma
## già pronto della stessa persona; se non ce n'è nessuno, al massimo p_budget pitture dirette per fotogramma.
var p_lavori := {}  # chiave -> {id, c}
func person_sprite(L: Dictionary, f: int, band: String) -> int:
	var lk := look_key(L)
	var k := lk + "#" + str(f) + band
	var i := p_atlas.trova(k)
	if i >= 0: return i
	if L.get("jersey"):  # numero sulla maglia: testo, si dipinge qui
		if p_budget <= 0: return -1
		p_budget -= 1
		return p_atlas.aggiungi(k, func(g: Ctx) -> void: g.scale(PS, PS); g.translate(PBOX / 2, PBOX / 2); paint_person(g, L, f, band))
	if not p_lavori.has(k) and p_lavori.size() < 8:
		var c := Ctx.new(p_atlas._item); c.registra = true
		var Ld := L.duplicate(true)
		p_lavori[k] = {c = c, id = WorkerThreadPool.add_task(func() -> void:
			c.scale(PS, PS); c.translate(PBOX / 2, PBOX / 2); paint_person(c, Ld, f, band); c.flush(), false, "persona")}
	for g in [8, 0, 4, 2, 6, 1, 3, 5, 7]:  # un altro fotogramma già pronto della stessa persona
		var j := p_atlas.trova(lk + "#" + str(g) + band)
		if j >= 0: return j
	if p_budget <= 0: return -2
	p_budget -= 1
	return -1
func aspetta_compiti_moduli() -> void:
	super()
	for k in p_lavori: WorkerThreadPool.wait_for_task_completion(p_lavori[k].id)
	p_lavori.clear()
## a ogni fotogramma: le persone dipinte nei thread entrano nell'atlante
func _persone_pronte() -> void:
	for k in p_lavori.keys():
		var J: Dictionary = p_lavori[k]
		if not WorkerThreadPool.is_task_completed(J.id): continue
		WorkerThreadPool.wait_for_task_completion(J.id); p_lavori.erase(k)
		if p_atlas.trova(k) >= 0: continue
		var c: Ctx = J.c
		p_atlas.aggiungi(k, func(g: Ctx) -> void: c.riproduci(g.t, p_atlas._item))

# ------------------------------------------------------------------ pittura
func p_vol(g: Ctx, cx: float, cy: float, r: float, k := 1.0) -> void:
	var gr := Ctx.radial(cx, cy, r * .05, cx, cy, r)
	gr.add_color_stop(0, Color(1, 244 / 255.0, 222 / 255.0, .3 * k)); gr.add_color_stop(.5, Color(1, 244 / 255.0, 222 / 255.0, 0)); gr.add_color_stop(1, Color(38 / 255.0, 18 / 255.0, 6 / 255.0, .4 * k))
	g.fill_style = gr; g.fill()
func p_fill(g: Ctx, col, cx: float, cy: float, r: float, k: float, lw := 0.0) -> void:
	g.fill_style = col; g.fill()
	if r: p_vol(g, cx, cy, r, k)
	g.stroke_style = OUTL; g.line_width = lw if lw else .55; g.stroke()
func p_caps(g: Ctx, x1: float, y1: float, x2: float, y2: float, wd: float, col, line := false) -> void:
	g.cap("round"); g.stroke_style = OUTL; g.line_width = wd + 1.1; g.begin_path(); g.move_to(x1, y1); g.line_to(x2, y2); g.stroke()
	g.stroke_style = col; g.line_width = wd; g.stroke()
	if line: g.stroke_style = "rgba(255,244,222,.22)"; g.line_width = wd * .35; g.begin_path(); g.move_to(x1 - .3, y1 - .3); g.line_to(x2 - .3, y2 - .3); g.stroke()
func p_dot(g: Ctx, x: float, y: float, r: float, col) -> void:
	g.begin_path(); g.arc(x, y, r, 0, 6.2832); g.fill_style = col; g.fill()
func p_torso(g: Ctx, dp: float, sh: float) -> void:
	g.begin_path(); g.move_to(dp * .96, -sh * .5); g.quadratic_curve_to(dp * 1.08, 0, dp * .96, sh * .5); g.bezier_curve_to(dp * .88, sh * .88, dp * .5, sh, -dp * .08, sh)
	g.bezier_curve_to(-dp * .72, sh, -dp, sh * .84, -dp, sh * .5); g.quadratic_curve_to(-dp * 1.05, 0, -dp, -sh * .5); g.bezier_curve_to(-dp, -sh * .84, -dp * .72, -sh, -dp * .08, -sh)
	g.bezier_curve_to(dp * .5, -sh, dp * .88, -sh * .88, dp * .96, -sh * .5); g.close_path()
func p_back(g: Ctx, dp: float, sh: float, col) -> void:
	g.stroke_style = col; g.line_width = .35; g.begin_path(); g.move_to(-dp * .95, 0); g.line_to(-dp * .35, 0)
	for s: int in [-1, 1]: g.move_to(-dp * .2, s * sh * .18); g.quadratic_curve_to(-dp * .55, s * sh * .45, -dp * .3, s * sh * .78)
	g.stroke()

func paint_person(g: Ctx, L: Dictionary, f: int, band: String) -> void:
	var fem: bool = jeq(L, "sex", "f"); var w: float = jv(L, "width", 1.0) * (.86 if fem else 1.0)
	var skin: String = jv(L, "skinHex", _arr(L, "skin", SKINS, SKINS[1]))
	var hair: String = jv(L, "hairHex", _arr(L, "hair", HAIRCOLS, HAIRCOLS[0]))
	var top: String = jv(L, "top", "maglietta")
	var shirt: String = jv(L, "shirtHex", _arr(L, "shirt", CLOTHES, "#444"))
	var pants: String = jv(L, "pantsHex", _arr(L, "pants", PANTS, "#333"))
	var skirt: bool = jeq(L, "bottom", "gonna")
	var hs: String = jv(L, "hs", _arr(L, "style", HAIRSTYLES, "corti"))
	var bulk := .7 if top == "giubbotto" else (.45 if top == "felpa" or top == "cappotto" else 0.0)
	var sh := (6.3 if fem else 6.7) * w + bulk; var dp := (3.5 if fem else 3.9) * sqrt(w) + bulk * .5; var hr := 3.3 if fem else 3.5; var hx := .6
	var shoe := "#1c1714"; var long_sl := top == "felpa" or top == "giubbotto" or top == "cappotto"
	var dark := func(c) -> Color: return Ctx.shade(c, -.3)
	g.join("round")
	if f == 13: paint_lying(g, L, fem, w, skin, hair, shirt, pants, skirt, sh, hs, hr); return
	var stride := 0.0; var ext := -1.0; var sit := f == 14
	if f < 8: stride = sin(f / 8.0 * 6.2832) * 4.6
	if f >= 9 and f <= 12: ext = (f - 9) / 3.0
	for s: int in [-1, 1]:
		var fy: float = s * 2.6; var fx: float = 6.0 if sit else s * stride; var leg_c: String = skin if skirt else pants
		if sit: p_caps(g, 0, s * 2.4, 5, s * 2.6, 2.7, leg_c, true)
		elif absf(fx) > .4: p_caps(g, 0, s * 2.4, fx, fy, 2.6, leg_c, true)
		g.begin_path(); g.ellipse(fx + .9, fy, 2.2, 1.35, 0, 0, 6.2832); p_fill(g, shoe, fx + .9, fy, 2.2, .8, .45)
	if top == "cappotto":
		g.begin_path(); g.ellipse(-1.3, 0, dp + 2, sh * .92, 0, 0, 6.2832); p_fill(g, dark.call(shirt), -1.3, 0, sh, .9)
		g.stroke_style = "rgba(0,0,0,.25)"; g.line_width = .4; g.begin_path(); g.move_to(-dp - 2.6, 0); g.line_to(-1, 0); g.stroke()
	elif skirt: g.begin_path(); g.ellipse(-.3, 0, dp + .9, sh * .8, 0, 0, 6.2832); p_fill(g, pants, -.3, 0, sh * .8, 1)
	var FA: Array = []
	for s: int in [-1, 1]:
		var shx := -.2; var shy: float = s * (sh - 1.9); var hx2: float; var hy2: float
		if sit: hx2 = 5.4; hy2 = s * (sh - 2.6)
		elif s == 1 and ext >= 0: hx2 = 2.5 + ext * 7.5; hy2 = sh * .75 - ext * 2
		else: hx2 = 2.4 - s * stride * .8; hy2 = s * (sh + .25)
		var aw: float = (2.3 if fem else 2.55) * sqrt(w) * jv(L, "arm", 1.0) + bulk * .4; var ex := shx + (hx2 - shx) * .45; var ey := shy + (hy2 - shy) * .45 + s * .5
		p_caps(g, shx, shy, ex, ey, aw, skin if top == "canotta" else shirt, true)
		if L.get("jersey"):
			var tx := shx + (ex - shx) * .85; var ty := shy + (ey - shy) * .85; p_caps(g, tx, ty, ex, ey, aw + .1, jv(L, "trim", "#6d1a24"))
		FA.append([s, ex, ey, hx2, hy2, aw])
	if top == "canotta":
		p_torso(g, dp, sh); p_fill(g, skin, 0, 0, sh, .9); p_torso(g, dp * .92, sh * .72); p_fill(g, shirt, 0, 0, sh * .72, 1)
	else: p_torso(g, dp, sh); p_fill(g, shirt, 0, 0, sh, 1.1)
	p_back(g, dp, sh, "rgba(0,0,0,.18)" if top == "canotta" else Ctx.shade(shirt, -.35))
	if L.get("bag"):
		g.stroke_style = L.bag; g.line_width = .7; g.begin_path(); g.move_to(-dp * .6, -sh * .75); g.line_to(dp * .75, sh * .55); g.stroke(); g.fill_style = L.bag; g.fill_rect(dp * .45, sh * .35, 2.2, 2.6); g.stroke_style = OUTL; g.line_width = .3; g.stroke_rect(dp * .45, sh * .35, 2.2, 2.6)
	if L.get("badge"):
		g.fill_style = "#e2c35a"; g.fill_rect(-1.3, -sh + .9, 2.6, 1.7); g.stroke_style = OUTL; g.line_width = .3; g.stroke_rect(-1.3, -sh + .9, 2.6, 1.7); g.fill_style = "#1b2a44"; g.fill_rect(-.6, -sh + 1.4, 1.2, .7)
	if L.get("scrub"):
		g.fill_style = L.scrub; g.begin_path(); g.move_to(dp * .98, -2); g.line_to(dp * .15, 0); g.line_to(dp * .98, 2); g.close_path(); g.fill(); g.stroke_style = OUTL; g.line_width = .3; g.stroke()
	if fem:
		for s: int in [-1, 1]: g.begin_path(); g.ellipse(dp * .72, s * sh * .32, 2.3, 2, 0, 0, 6.2832); p_fill(g, shirt, dp * .72 + .3, s * sh * .32, 2.5, 1.3, .45)
	for fa in FA:
		var s: int = fa[0]; var ex: float = fa[1]; var ey: float = fa[2]; var hx2: float = fa[3]; var hy2: float = fa[4]; var aw: float = fa[5]
		var blk: bool = jeq(L, "tattoo", "blackwork") and s == 1
		p_caps(g, ex, ey, hx2, hy2, aw * .9, shirt if long_sl else ("#1b191a" if blk else skin), true)
		if not long_sl and blk:
			var ln := Vector2(hx2 - ex, hy2 - ey).length()
			if ln == 0: ln = 1
			var ux := (hx2 - ex) / ln; var uy := (hy2 - ey) / ln; g.stroke_style = skin; g.global_alpha = .55; g.line_width = .24
			var t := .12
			while t < .9:
				var x := ex + (hx2 - ex) * t; var y := ey + (hy2 - ey) * t
				g.begin_path(); g.move_to(x - uy * aw * .38, y + ux * aw * .38); g.line_to(x + ux * .6, y + uy * .6); g.line_to(x + uy * aw * .38, y - ux * aw * .38); g.stroke(); t += .16
			g.global_alpha = 1
		elif not long_sl and (jeq(L, "tattoo", "mani") or jeq(L, "tattoo", "braccia")):
			g.stroke_style = "rgba(25,25,30,.7)"; g.line_width = .3
			var t := .1
			while t < .95:
				var x := ex + (hx2 - ex) * t; var y := ey + (hy2 - ey) * t; g.begin_path(); g.arc(x, y, aw * .3, t * 9, t * 9 + 2.4); g.stroke(); t += .2
		if long_sl: g.begin_path(); g.arc(ex + (hx2 - ex) * .82, ey + (hy2 - ey) * .82, aw * .47, 0, 6.2832); g.fill_style = dark.call(shirt); g.fill()
		g.begin_path(); g.arc(hx2, hy2, 1.35, 0, 6.2832); p_fill(g, jv(L, "gloves", skin), hx2, hy2, 1.35, .8, .45)
		if jeq(L, "tattoo", "mani") and not L.get("gloves"):
			g.stroke_style = "rgba(25,25,30,.8)"; g.line_width = .28; g.begin_path(); g.arc(hx2, hy2, .75, 0, 4); g.move_to(hx2 + .9, hy2 - .6); g.line_to(hx2 + 1.2, hy2 + .6); g.stroke()
		if L.get("rings") and not L.get("gloves"): p_dot(g, hx2 + .9, hy2 - .5, .32, SILVER); p_dot(g, hx2 + .6, hy2 + .7, .3, SILVER)
	if L.get("jersey"):
		g.save(); g.translate(hx - hr - .5, 0); g.rotate(PI / 2); g.font("900 1.7px Arial, sans-serif"); g.text_align = 1; g.text_baseline = 1; g.fill_style = jv(L, "trim", "#6d1a24")
		var ds: String = str(L.jersey)
		for i in ds.length(): g.fill_text(ds[i], (i - (ds.length() - 1) / 2.0) * 2.5, 0)
		g.restore()
	if L.get("print"):
		g.save(); g.translate(-dp * .45, 0); g.fill_style = L.print; g.begin_path(); g.arc(0, 0, 1.7, 0, 6.2832); g.fill(); g.fill_style = shirt; g.begin_path(); g.arc(.3, -.6, .45, 0, 6.2832); g.fill(); g.begin_path(); g.arc(.3, .6, .45, 0, 6.2832); g.fill()
		g.fill_style = L.print; g.fill_rect(-2.6, -.35, 1.2, .7); g.restore()
	var hood: bool = L.get("hood", 0) and top == "felpa"
	if top == "felpa" and not hood:
		g.begin_path(); g.ellipse(-dp - .2, 0, 2.3, 3.7, 0, 0, 6.2832); p_fill(g, dark.call(shirt), -dp - .2, 0, 3.7, .9, .45); g.begin_path(); g.ellipse(-dp + .3, 0, 1.2, 2.6, 0, 0, 6.2832); g.fill_style = "rgba(0,0,0,.35)"; g.fill()
		g.stroke_style = Ctx.shade(shirt, .5); g.line_width = .35
		for s: int in [-1, 1]: g.begin_path(); g.move_to(dp * .55, s * 1.4); g.line_to(dp + .4, s * 1.5); g.stroke()
	if top == "giubbotto":
		g.stroke_style = "rgba(220,220,225,.7)"; g.line_width = .35; g.begin_path(); g.move_to(2, 0); g.line_to(dp + .3, 0); g.stroke()
		g.stroke_style = "rgba(255,255,255,.18)"; g.line_width = .6
		for s: int in [-1, 1]: g.begin_path(); g.move_to(-dp * .4, s * sh * .45); g.line_to(dp * .2, s * sh * .7); g.stroke()
		g.begin_path(); g.ellipse(hx - .4, 0, hr + .9, hr + 1.2, 0, 0, 6.2832); p_fill(g, dark.call(shirt), hx, 0, hr + 1.2, .8, .45)
	if top == "cappotto":
		g.fill_style = dark.call(shirt)
		for s: int in [-1, 1]: g.begin_path(); g.move_to(hx + 1, s * 1.2); g.line_to(dp + .4, s * .4); g.line_to(dp * .3, s * 3.6); g.close_path(); g.fill(); g.stroke_style = OUTL; g.line_width = .4; g.stroke()
	# capelli lunghi sulla schiena (0.26): dopo busto e vestiti, ondeggiano col passo; col cappuccio alzato restano dentro
	if not L.get("mask") and not hood:
		var sw := sin((f / 8.0 - .15) * 6.2832) * 4.6 if f < 8 else 0.0; var k := sw * .035
		g.save(); g.transform(1, k, 0, 1, 0, -k * hx); paint_hair_back(g, hs, hair, hx, hr, sw); g.restore()
	if L.get("mask"): paint_mask(g, hx, hr); return
	for s: int in [-1, 1]: g.begin_path(); g.ellipse(hx - .3, s * (hr - .05), .95, .8, 0, 0, 6.2832); p_fill(g, Ctx.shade(skin, -.05), hx - .3, s * hr, .95, .5, .35)
	g.begin_path(); g.arc(hx, 0, hr, 0, 6.2832); p_fill(g, skin, hx, 0, hr, 1)
	if L.get("beard"):
		var t := .85 if jeq(L, "beard", "curata") else 1.1; g.fill_style = Ctx.shade(hair, -.1) if jeq(L, "beard", "curata") else hair; g.global_alpha = .9
		for aa in [[.8, 1.55], [-1.55, -.8], [-.28, .28]]: g.begin_path(); g.arc(hx, 0, hr, aa[0], aa[1]); g.arc(hx + .15, 0, hr - t, aa[1], aa[0], true); g.close_path(); g.fill()
		g.global_alpha = 1
	paint_hair(g, hs, hair, hx, hr, skin)
	if L.get("sides"):
		g.stroke_style = hair; g.cap("round"); g.line_width = 1.25; g.begin_path(); g.arc(hx - .1, 0, hr - .55, 1.15, 6.2832 - 1.15); g.stroke(); g.stroke_style = Ctx.shade(hair, -.25); g.line_width = .3; g.begin_path(); g.arc(hx - .1, 0, hr + .05, 1.2, 6.2832 - 1.2); g.stroke()
	if hood:
		var hc: String = shirt; g.begin_path(); g.ellipse(hx - .9, 0, hr + 1.35, hr + 1.15, 0, 0, 6.2832); p_fill(g, hc, hx - 1.4, 0, hr + 1.4, 1.1, .45)
		g.stroke_style = Ctx.shade(hc, -.3); g.line_width = .3; g.begin_path(); g.move_to(hx - hr - 1.8, 0); g.line_to(hx + .2, 0); g.stroke()
		if LONG_HS.has(hs):
			g.fill_style = hair
			for s: int in [-1, 1]: g.begin_path(); g.ellipse(hx + hr * .35, s * (hr * .78), 1.1, .55, s * .3, 0, 6.2832); g.fill()
		g.begin_path(); g.ellipse(hx + .75, 0, hr * .72, hr * .78, 0, 0, 6.2832); g.fill_style = skin; g.fill(); g.stroke_style = Ctx.shade(hc, -.45); g.line_width = .45; g.begin_path(); g.ellipse(hx + .75, 0, hr * .78, hr * .84, 0, -1.9, 1.9); g.stroke()
	if L.get("cap"):
		var cc: String = jv(L, "capHex", "#2a2a30"); g.begin_path(); g.ellipse(hx - .75, 0, hr + .25, hr + .55, 0, 0, 6.2832); p_fill(g, cc, hx - 1, 0, hr + .6, 1, .45)
		g.stroke_style = Ctx.shade(cc, -.35); g.line_width = .25
		for k in range(-2, 3): g.begin_path(); g.move_to(hx - hr - .3, k * 1.1); g.line_to(hx + .9, k * 1.25); g.stroke()
		g.stroke_style = Ctx.shade(cc, .18); g.line_width = 1.1; g.begin_path(); g.arc(hx - .75, 0, hr - .2, -.95, .95); g.stroke()
	if band != "": g.fill_style = band; g.fill_rect(hx - 1.4, -hr - .2, 2.6, hr * 2 + .4); g.fill_rect(hx - hr - 1.8, -.5, 1.8, .5); g.fill_rect(hx - hr - 1.6, .3, 1.6, .5)
	if L.get("plugs"):
		for s: int in [-1, 1]:
			p_dot(g, hx - .35, s * (hr + .35), .5, "#08080a"); g.stroke_style = "rgba(255,255,255,.4)"; g.line_width = .14; g.begin_path(); g.arc(hx - .35, s * (hr + .35), .5, 0, 6.2832); g.stroke()
	var fx := hx + hr; var bald := hs == "pelato" or hs == "rasato"; var brow = "#4a3426" if bald else Ctx.shade(hair, -.15)
	for s: int in [-1, 1]:
		var ex := hx + hr * .8 * cos(.55); var ey: float = s * hr * .8 * sin(.55)
		g.stroke_style = brow; g.line_width = .42; g.begin_path(); g.arc(hx, 0, hr * .58, minf(s * .28, s * .82), maxf(s * .28, s * .82)); g.stroke()
		g.fill_style = "#1a120d"; g.begin_path(); g.ellipse(ex, ey, .42, .52, 0, 0, 6.2832); g.fill(); g.fill_style = "rgba(255,255,255,.75)"; g.fill_rect(ex + .08, ey - .28, .2, .2)
	if L.get("forehead"):
		var x := hx + hr * .47
		for cl in [["rgba(40,28,22,.55)", .55], ["#fbfaf6", .3]]:
			g.stroke_style = cl[0]; g.line_width = cl[1]; g.begin_path(); g.move_to(x - .35, -.55); g.line_to(x + .25, 0); g.line_to(x - .35, .55); g.move_to(x + .2, 0); g.line_to(x - .7, 0); g.stroke()
	g.fill_style = "rgba(70,35,15,.25)"; g.begin_path(); g.ellipse(fx + .1, .4, .95, .7, 0, -1.7, 1.7); g.fill()
	g.begin_path(); g.ellipse(fx - .35, 0, 1.15, .78, 0, -PI / 2, PI / 2); g.close_path(); g.fill_style = skin; g.fill()
	g.begin_path(); g.ellipse(fx - .35, 0, 1.15, .78, 0, -1.25, 1.25); g.stroke_style = OUTL; g.line_width = .38; g.stroke()
	g.fill_style = "rgba(255,246,228,.4)"; g.begin_path(); g.ellipse(fx + .1, -.18, .38, .22, 0, 0, 6.2832); g.fill()
	var stud := func(x: float, y: float, r: float) -> void: p_dot(g, x, y, r + .14, "rgba(20,20,24,.8)"); p_dot(g, x, y, r, SILVER)
	if L.get("septum"):
		g.cap("round")
		for cl in [["rgba(20,20,24,.8)", .55], [SILVER, .32]]: g.stroke_style = cl[0]; g.line_width = cl[1]; g.begin_path(); g.arc(fx + .72, 0, .45, -1.9, 1.9); g.stroke()
	if L.get("nose"): stud.call(fx + .25, -.6, .27)
	if L.get("lip"): stud.call(fx - .25, -1.1, .27); stud.call(fx - .25, 1.1, .27)
	var gl = L.get("glasses")
	if gl is String and gl == "fronte":
		for sg: int in [-1, 1]:
			var ex := hx + .2; var ey: float = sg * 1.05; g.begin_path(); g.ellipse(ex, ey, .85, .7, 0, 0, 6.2832); g.fill_style = "rgba(200,225,240,.55)"; g.fill(); g.stroke_style = "rgba(255,255,255,.8)"; g.line_width = .18; g.stroke()
		g.stroke_style = "#c9ccd2"; g.line_width = .2; g.begin_path(); g.move_to(hx + .2, -.35); g.line_to(hx + .2, .35); g.stroke()
	elif gl is String and (gl == "oro" or gl == "tondi"):
		var oro: bool = gl == "oro"; g.stroke_style = "#d4ad45" if oro else "#141414"; g.line_width = .38 if oro else .7
		for sg: int in [-1, 1]:
			var ex := hx + hr * .8 * cos(.55) + .1; var ey: float = sg * hr * .8 * sin(.55) * 1.05; g.begin_path()
			if oro: g.ellipse(ex - .1, ey + sg * .12, .95, 1.3, sg * .25, 0, 6.2832)
			else: g.arc(ex, ey, 1.15, 0, 6.2832)
			g.fill_style = "rgba(215,190,120,.28)" if oro else "rgba(120,140,160,.3)"; g.fill(); g.stroke(); g.begin_path(); g.move_to(ex - .4, ey + sg * 1.1); g.line_to(hx - .3, sg * (hr - .05)); g.stroke()
			g.fill_style = "rgba(255,255,255,.85)"; g.fill_rect(ex + .15, ey - .55, .35, .3)
		g.begin_path(); g.move_to(hx + hr * .8 * cos(.55) + .35, -.5); g.line_to(hx + hr * .8 * cos(.55) + .35, .5); g.stroke()
	elif gl:
		g.stroke_style = "#08080a"; g.line_width = .62
		for s: int in [-1, 1]:
			var ex := hx + hr * .8 * cos(.55) + .15; var ey: float = s * hr * .8 * sin(.55)
			g.begin_path(); g.ellipse(ex, ey, .8, 1.05, 0, 0, 6.2832); g.fill_style = "rgba(160,200,225,.3)"; g.fill(); g.stroke()
			g.begin_path(); g.move_to(ex - .2, ey + s * 1.05); g.line_to(hx - .3, s * (hr - .05)); g.stroke()
		g.begin_path(); g.move_to(hx + hr * .8 * cos(.55) + .3, -.45); g.line_to(hx + hr * .8 * cos(.55) + .3, .45); g.stroke()

func hair_cap(g: Ctx, hx: float, hr: float, a0: float, grow := .25) -> void:
	g.begin_path(); g.arc(hx - .25, 0, hr + grow, a0, 6.2832 - a0); g.quadratic_curve_to(hx + hr * .35, 0, (hx - .25) + cos(a0) * (hr + grow), sin(a0) * (hr + grow)); g.close_path()
func strands(g: Ctx, hair: String, x0: float, x1: float, yw: float, n: int, wave := false) -> void:
	g.stroke_style = Ctx.shade(hair, .22); g.global_alpha = .55; g.line_width = .28
	for i in n:
		var y := -yw + 2 * yw * (i + .5) / n; g.begin_path(); g.move_to(x0, y * .7)
		if wave: g.bezier_curve_to((x0 * 2 + x1) / 3, y + .8, (x0 + x1 * 2) / 3, y - .8, x1, y)
		else: g.line_to(x1, y)
		g.stroke()
	g.global_alpha = 1
const LONG_HS := {lunghiLisci = 1, lunghiMossi = 1, coda = 1, chignon = 1, raccolti = 1, afro = 1, dreadlock = 1}
func paint_hair_back(g: Ctx, hs: String, hair: String, hx: float, hr: float, sw: float) -> void:
	if hs == "lunghiLisci" or hs == "lunghiMossi":
		var e := hs == "lunghiMossi"; var x1 := hx - hr - 5.6; var yw := hr + 1.7; g.begin_path(); g.move_to(hx + .6, -hr - .3)
		g.bezier_curve_to(hx - 2, -yw - .4, x1 + 2, -yw + .3, x1 + .4, -yw + 1.4)
		if e:
			for i in 5:
				var y := -yw + .6 + (2 * yw - 1.2) * (i + 1) / 5; g.quadratic_curve_to(x1 - 1.2, y - (2 * yw) / 10, x1, y)
		else: g.quadratic_curve_to(x1 - 1.2, 0, x1 + .4, yw - 1.4)
		g.bezier_curve_to(x1 + 2, yw - .3, hx - 2, yw + .4, hx + .6, hr + .3); g.close_path(); p_fill(g, hair, hx - 2.5, 0, yw + 2, .8); strands(g, hair, hx - 1, x1 + .5, yw - .6, 7, e)
	elif hs == "coda": p_caps(g, hx - hr + .4, 0, hx - hr - 4.4, sw * .35, 2.1, hair, true); p_dot(g, hx - hr - .2, 0, .7, "#c0392b")
	elif hs == "dreadlock":
		for i in 11:
			var an := PI * (.45 + 1.1 * i / 10); var l := 4.4 + (i % 3) * 1.1; var x0 := hx - .6 + cos(an) * 2; var y0 := sin(an) * 2
			p_caps(g, x0, y0, x0 + cos(an) * l, y0 + sin(an) * l, 1.15, hair, false); p_dot(g, x0 + cos(an) * l * .6, y0 + sin(an) * l * .6, .42, "#c8a24a")
	elif hs == "chignon":
		g.begin_path(); g.arc(hx - hr - .7, 0, 1.9, 0, 6.2832); p_fill(g, hair, hx - hr - .7, 0, 1.9, 1.1); g.stroke_style = Ctx.shade(hair, .25); g.line_width = .3; g.begin_path(); g.arc(hx - hr - .7, 0, 1.1, 0, 4.5); g.stroke()
func paint_hair(g: Ctx, hs: String, hair: String, hx: float, hr: float, _skin: String) -> void:
	if hs == "pelato":
		g.save(); g.begin_path(); g.ellipse(hx - .7, -.6, 1.5, 1, -.5, 0, 6.2832); g.fill_style = "rgba(255,250,235,.45)"; g.fill(); g.restore(); return
	if hs == "rasato" or hs == "cresta" or hs == "undercut":
		hair_cap(g, hx, hr, 1.05, .05); g.global_alpha = .38; g.fill_style = hair; g.fill(); g.global_alpha = 1
	if hs == "rasato": return
	if hs == "tirati":
		hair_cap(g, hx, hr, 1.1, .15); g.fill_style = hair; g.global_alpha = .42; g.fill(); g.global_alpha = 1
		g.begin_path(); g.move_to(hx + hr * .62, -1.3); g.bezier_curve_to(hx + .2, -hr * .78, hx - hr * .7, -hr * .72, hx - hr * .95, -.5); g.quadratic_curve_to(hx - hr * 1.05, 0, hx - hr * .95, .5)
		g.bezier_curve_to(hx - hr * .7, hr * .72, hx + .2, hr * .78, hx + hr * .62, 1.3); g.quadratic_curve_to(hx + hr * .8, 0, hx + hr * .62, -1.3); g.close_path(); p_fill(g, hair, hx - .4, 0, hr, 1.2, .4)
		strands(g, hair, hx + hr * .55, hx - hr * .9, hr * .55, 6); g.stroke_style = "rgba(255,255,255,.18)"; g.line_width = .35; g.begin_path(); g.move_to(hx + hr * .3, -.5); g.quadratic_curve_to(hx - .5, -.9, hx - hr * .7, -.6); g.stroke(); return
	if hs == "undercut":
		g.begin_path(); g.ellipse(hx - .3, .8, hr * .88, hr * .7, .25, 0, 6.2832); p_fill(g, hair, hx - .3, .8, hr, 1.2); g.stroke_style = Ctx.shade(hair, .22); g.line_width = .28
		for i in range(-2, 3): g.begin_path(); g.move_to(hx + 1.5, i * .7); g.quadratic_curve_to(hx, i * .7 + 1.2, hx - 1.8, i * .6 + 2.2); g.stroke()
		return
	if hs == "cresta":
		g.begin_path(); g.move_to(hx + hr * .7, 0)
		for i in 9:
			var x := hx + hr * .7 - (2 * hr + 1.6) * i / 8; g.line_to(x, -1.5 if i % 2 else -.8)
		for i in range(8, -1, -1):
			var x := hx + hr * .7 - (2 * hr + 1.6) * i / 8; g.line_to(x, 1.5 if i % 2 else .8)
		g.close_path(); p_fill(g, hair, hx - 1, 0, hr, 1.2); return
	if hs == "ricci" or hs == "afro":
		var af := hs == "afro"; var R := hr + 1.5 if af else hr + .5; var cx := hx - (1.0 if af else .5); var n := 15 if af else 11; var br := 1.5 if af else 1.15
		g.begin_path(); g.arc(cx, 0, R - br * .4, 0.0 if af else 1.1, 6.2832 if af else 5.18); g.close_path(); g.fill_style = hair; g.fill()
		for i in n:
			var an := (0.0 if af else 1.15) + (6.2832 if af else 4.05) * i / (n - (0 if af else 1)); var x := cx + cos(an) * (R - br * .5); var y := sin(an) * (R - br * .5)
			g.begin_path(); g.arc(x, y, br, 0, 6.2832); p_fill(g, hair, x - .3, y - .3, br, 1, .35)
		for i in 6:
			var an := i * 1.05; var x := cx + cos(an) * R * .4; var y := sin(an) * R * .4; g.begin_path(); g.arc(x, y, br * .9, 0, 6.2832); p_fill(g, hair, x, y, br, 1, .3)
		return
	if hs == "caschetto":
		g.begin_path(); g.arc(hx - .3, 0, hr + .85, 1.2, 5.08); g.line_to(hx + hr * .55, -hr * .75); g.line_to(hx + hr * .55, hr * .75); g.close_path(); p_fill(g, hair, hx - .5, 0, hr + 1, 1.1)
		strands(g, hair, hx + hr * .5, hx - hr, hr * .75, 6); return
	if hs == "sfumati":
		hair_cap(g, hx, hr, 1.1, .15); g.fill_style = hair; g.global_alpha = .45; g.fill(); g.global_alpha = 1
		g.begin_path(); g.ellipse(hx - .6, 0, hr * .85, hr * .66, 0, 0, 6.2832); p_fill(g, hair, hx - .6, 0, hr * .85, 1, .35); strands(g, hair, hx + hr * .5, hx - hr * .9, hr * .5, 4); return
	hair_cap(g, hx, hr, 1.05, .4); p_fill(g, hair, hx - .5, 0, hr + .4, 1.2)
	if hs == "lunghiLisci" or hs == "lunghiMossi":
		g.stroke_style = Ctx.shade(hair, .3); g.line_width = .35; g.begin_path(); g.move_to(hx + hr * .45, 0); g.line_to(hx - hr, 0); g.stroke(); strands(g, hair, hx + hr * .3, hx - hr, hr * .8, 6, hs == "lunghiMossi")
	elif hs == "raccolti":
		g.begin_path(); g.arc(hx - 1, 0, 1.9, 0, 6.2832); p_fill(g, hair, hx - 1.3, -.3, 1.9, 1.3); g.stroke_style = Ctx.shade(hair, .25); g.line_width = .3; g.begin_path(); g.arc(hx - 1, 0, 1, 0, 4.5); g.stroke()
	else: strands(g, hair, hx + hr * .4, hx - hr, hr * .7, 5)
func paint_mask(g: Ctx, hx: float, hr: float) -> void:
	var r := hr + .9; g.begin_path(); g.arc(hx - .2, 0, r, 0, 6.2832); g.fill_style = "#17161d"; g.fill(); p_vol(g, hx - .2, 0, r, 1.2); g.stroke_style = OUTL; g.line_width = .55; g.stroke()
	g.begin_path(); g.arc(hx - .2, 0, r, -1.15, 1.15); g.arc(hx + .6, 0, r - 1.6, 1.05, -1.05, true); g.close_path(); var gr := Ctx.linear(hx, -r, hx, r)
	gr.add_color_stop(0, "#ff3fb4"); gr.add_color_stop(.45, "#3a1a5a"); gr.add_color_stop(.55, "#123a3a"); gr.add_color_stop(1, "#39ff9a"); g.fill_style = gr; g.fill(); g.stroke_style = "#0a0a0e"; g.line_width = .4; g.stroke()
	g.stroke_style = "rgba(255,255,255,.55)"; g.line_width = .3; g.begin_path(); g.arc(hx + .2, 0, r - .6, -.8, -.3); g.stroke()
	g.stroke_style = "#39ff9a"; g.line_width = .35; g.begin_path(); g.move_to(hx + r - 2.4, 0); g.line_to(hx - r + .4, 0); g.stroke()
	g.stroke_style = "#ff3fb4"; g.begin_path(); g.arc(hx - .2, 0, r - .5, 1.9, 2.6); g.stroke(); g.begin_path(); g.arc(hx - .2, 0, r - .5, -2.6, -1.9); g.stroke()
func paint_lying(g: Ctx, _L: Dictionary, fem: bool, _w: float, skin: String, hair: String, shirt: String, pants: String, skirt: bool, sh: float, hs: String, hr: float) -> void:
	var sw := sh * .8
	for s: int in [-1, 1]:
		p_caps(g, -2, s * 2.1, -10.5, s * 2.3, 2.6, skin if skirt else pants, true); g.begin_path(); g.ellipse(-11.4, s * 2.3, 1.2, 1.4, 0, 0, 6.2832); p_fill(g, "#1c1714", -11.4, s * 2.3, 1.4, .8, .4)
	if skirt: g.begin_path(); g.ellipse(-3.2, 0, 3.6, sw * .85, 0, 0, 6.2832); p_fill(g, pants, -3.2, 0, sw, 1)
	for s: int in [-1, 1]: p_caps(g, 4, s * (sw + .6), -3.4, s * (sw + .9), 2.4, skin, true)
	g.begin_path(); g.round_rect(-2.2, -sw, 8, sw * 2, 3); p_fill(g, shirt, 1.8, 0, sw, 1)
	if fem:
		for s: int in [-1, 1]: g.begin_path(); g.arc(3, s * sw * .42, 1.8, 0, 6.2832); p_fill(g, shirt, 3, s * sw * .42, 1.8, 1.2, .4)
	if hs != "pelato" and hs != "rasato":
		var lu := hs.begins_with("lunghi")
		g.begin_path(); g.ellipse(9, 0, hr + (2.6 if lu else .8), hr + (2.2 if lu else .6), 0, 0, 6.2832); p_fill(g, hair, 9, 0, hr + 2, 1)
	g.begin_path(); g.arc(8.3, 0, hr * .92, 0, 6.2832); p_fill(g, skin, 8.3, 0, hr, 1)
	g.begin_path(); g.ellipse(8.3, 0, .7, .9, 0, 0, 6.2832); g.fill_style = Ctx.shade(skin, -.15); g.fill()

# ------------------------------------------------------------------ coltelli sardi (story.js paintKnife)
func paint_knife(c: Ctx, kind: String) -> void:
	var L := 7.4 if kind == "resolza" else 11.0; var H := 6.8 if kind == "resolza" else 7.0; var O := "rgba(25,18,12,.9)"; c.join("round")
	c.begin_path(); c.move_to(-1.6, -1.3); c.quadratic_curve_to(-H * .6, -1.55, -H - 1, -.75); c.quadratic_curve_to(-H - 2.5, .1, -H - 1.9, 1.5); c.quadratic_curve_to(-H - 1.1, 2.1, -H - .4, 1.35)
	c.quadratic_curve_to(-H * .55, 1.7, -1.6, 1.3); c.close_path()
	var hg := Ctx.linear(-H - 2, 0, -1.6, 0); hg.add_color_stop(0, "#3a2d22"); hg.add_color_stop(.25, "#cdb88c"); hg.add_color_stop(.45, "#5b4634"); hg.add_color_stop(.7, "#dcc89c"); hg.add_color_stop(1, "#6e5640")
	c.fill_style = hg; c.fill(); c.stroke_style = O; c.line_width = .35; c.stroke()
	c.stroke_style = "rgba(40,28,18,.35)"; c.line_width = .22; c.begin_path(); c.move_to(-2.4, -.5); c.quadratic_curve_to(-H * .6, -.2, -H, .4); c.move_to(-3, .6); c.quadratic_curve_to(-H * .6, .9, -H - .6, 1); c.stroke()
	if kind == "resolza":
		c.fill_style = "#e9edf0"
		for x in [-3.4, -H + .2]: c.begin_path(); c.arc(x, 0, .38, 0, 6.283); c.fill()
	var gg := Ctx.linear(0, -1.6, 0, 1.6); gg.add_color_stop(0, "#f7f9fb"); gg.add_color_stop(.5, "#9aa3ad"); gg.add_color_stop(1, "#e2e7ec")
	c.fill_style = gg; c.begin_path(); c.move_to(-1.8, -1.45); c.line_to(0, -1.3); c.line_to(0, 1.3); c.line_to(-1.8, 1.45); c.close_path(); c.fill(); c.stroke_style = O; c.line_width = .3; c.stroke()
	c.stroke_style = "rgba(60,60,70,.45)"; c.line_width = .15; c.begin_path(); c.move_to(-1.2, -1.2); c.line_to(-1.2, 1.2); c.move_to(-.6, -1.2); c.line_to(-.6, 1.2); c.stroke()
	if kind == "resolza": c.fill_style = "#5d646c"; c.begin_path(); c.arc(-.9, .15, .4, 0, 6.283); c.fill()
	c.begin_path(); c.move_to(0, -1.05); c.line_to(L * .55, -1.12); c.quadratic_curve_to(L * .9, -1, L, -.05); c.quadratic_curve_to(L * .78, 1.95, L * .35, 1.55); c.quadratic_curve_to(L * .12, 1.3, 0, 1.05); c.close_path()
	var bg := Ctx.linear(0, -1.2, 0, 1.7); bg.add_color_stop(0, "#f4f6f8"); bg.add_color_stop(.55, "#c4cad1"); bg.add_color_stop(1, "#8f98a2"); c.fill_style = bg; c.fill(); c.stroke_style = O; c.line_width = .3; c.stroke()
	c.stroke_style = "rgba(255,255,255,.75)"; c.line_width = .22; c.begin_path(); c.move_to(.4, .75); c.quadratic_curve_to(L * .35, 1.2, L * .8, .45); c.stroke()
