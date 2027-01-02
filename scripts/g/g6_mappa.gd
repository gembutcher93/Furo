extends "res://scripts/g/g5_storia.gd"
## Minimappa e mappa grande di core.js: mapImg (1 px = 16 m) dipinta una volta, punti d'interesse, missioni, polizia, freccia del giocatore.
## Il disegno a schermo lo fa Hud.gd chiamando draw_mini() e draw_big() con un Ctx in coordinate dello schermo.

const MS := 1.0 / 160
const PCOL := ["#f2b632", "#ff7a45", "#5fb7c9", "#b8b8b8", "#4ade80", "#3a8bff", "#e9e6df", "#c084fc", "#d9c9a3"]
const PLBL := ["Bar e caffè", "Ristoranti", "Negozi", "Benzina", "Salute", "Carabinieri", "Uffici", "Scuole", "Chiese"]
var map_tela: Texture2D
var p_hide := {}

## mapImg: si dipinge una volta, a pezzi da 4 ms per fotogramma (parte appena la mappa è caricata, mentre si vedono
## schermata iniziale, intro e menu); finché non è pronta la minimappa mostra solo il fondo.
var _map_pronta := false
var _map_in_corso := false
func map_img() -> Texture2D:
	if _map_pronta: return map_tela
	if not _map_in_corso: prepara_mappa()
	return null
func prepara_mappa() -> void:
	if _map_in_corso or _map_pronta: return
	_map_in_corso = true
	var letta := [null]; var tk := WorkerThreadPool.add_task(func() -> void: letta[0] = Pronti.immagine("mappetta"), fretta(), "mappa piccola")
	while not WorkerThreadPool.is_task_completed(tk): await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(tk)
	if letta[0]: map_tela = ImageTexture.create_from_image(letta[0]); _map_pronta = true; return
	var t0 := Time.get_ticks_msec(); var pezzi := 1
	var lim := Time.get_ticks_usec() + 4000
	var vt := Tela.nuova(tele, VG.w * 3, VG.h * 3, false)
	var vm := ShaderMaterial.new(); vm.shader = load("res://shaders/vegmini.gdshader")
	vm.set_shader_parameter("veg_tex", veg_img); vm.set_shader_parameter("veg_size", Vector2(VG.w, VG.h)); vm.set_shader_parameter("vcell", VCELL)
	vt.shader_pieno(vm)
	var mt := Tela.nuova(tele, ceili(WX * MS), ceili(WY * MS), false)
	var m := mt.ctx
	RenderingServer.canvas_item_clear(mt._item); m.reset()
	m.fill_style = "#8f8c55"; m.fill_rect(0, 0, mt.size.x, mt.size.y)
	m.draw_image(vt.get_texture(), -HCELL * MS / 2, -HCELL * MS / 2, VG.w * HCELL * MS, VG.h * HCELL * MS)
	m.scale(MS, MS); m.cap("round"); m.join("round")
	var fs: Array = []; var seen := {}
	for c in grid.values():
		for f: F in c:
			if not seen.has(f.id): seen[f.id] = true; fs.append(f)
		if Time.get_ticks_usec() > lim: await get_tree().process_frame; lim = Time.get_ticks_usec() + (8000 if started else 4000); pezzi += 1
	var ar: Array = []
	for f: F in fs:
		if f.L == 0 and f.t != 2 and f.t != 3 and f.t != 10 and f.t != 12 and f.t != 9: ar.append(f)
	ar.sort_custom(func(a: F, b: F) -> bool: return a.o < b.o)
	for f: F in ar:
		m.fill_style = AREA_COL[f.t]; m.fill_path(f.pv)
		if Time.get_ticks_usec() > lim: await get_tree().process_frame; lim = Time.get_ticks_usec() + (8000 if started else 4000); pezzi += 1
	if ombre_tex:  # ombreggiatura dei rilievi vera, più tenue che nel gioco (sotto acque e strade, che restano leggibili)
		m.global_alpha = Furo.OMBRE_MAPPA; m.draw_image(ombre_tex, -OC / 2, -OC / 2, ombre_tex.get_width() * OC, ombre_tex.get_height() * OC); m.global_alpha = 1
	for f: F in fs:
		if f.L == 1 and f.t != 2: m.stroke_style = "#4a86ad"; m.line_width = maxf(80.0 if f.t == 1 else 24.0, 90); m.stroke_path(f.pv, false)
	var ro: Array = []
	for f: F in fs:
		if f.L == 2: ro.append(f)
	ro.sort_custom(func(a: F, b: F) -> bool: return a.pr < b.pr)
	for f: F in ro:
		if f.pv.is_empty(): f.pv = to_v2(f.p)
		m.stroke_style = "#f4e2a6" if f.pr >= 5 else ("#c3a574" if f.pr == 1 else ("#cbbf9f" if f.pr == 0 else "#e4e0d4"))
		m.line_width = maxf(f.w * 1.4, 200.0 if f.pr >= 5 else (120.0 if f.pr >= 2 else 70.0)); m.stroke_path(f.pv, false)
		if Time.get_ticks_usec() > lim: await get_tree().process_frame; lim = Time.get_ticks_usec() + (8000 if started else 4000); pezzi += 1
	for f: F in fs:
		if f.L == 3: m.stroke_style = "#6f675a" if f.t else "#3b332c"; m.line_width = 110; m.stroke_path(f.pv, false)
	m.fill_style = "#8e5a45"
	for f: F in BLDS:
		m.fill_path(f.pv)
		if Time.get_ticks_usec() > lim: await get_tree().process_frame; lim = Time.get_ticks_usec() + (8000 if started else 4000); pezzi += 1
	m.flush()
	mt.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var im := mt.get_texture().get_image(); mt.queue_free(); vt.queue_free()
	tk = WorkerThreadPool.add_task(func() -> void: Pronti.scrivi_immagine("mappetta", im); im.generate_mipmaps(), false, "mappa piccola")
	while not WorkerThreadPool.is_task_completed(tk): await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(tk)
	map_tela = ImageTexture.create_from_image(im); _map_pronta = true
	print("G: mappa piccola dipinta in %d ms (%d pezzi)" % [Time.get_ticks_msec() - t0, pezzi])

func dots(c: Ctx, ox: float, oy: float, sc: float, freccia := true) -> void:
	for car in cars:
		if car.ai != "police": continue
		c.fill_style = "#ff3030" if int(time * 6) % 2 else "#3a8bff"; c.circle((car.x - ox) * sc, (car.y - oy) * sc, 5)
	if freccia: c.save(); c.translate((player.x - ox) * sc, (player.y - oy) * sc); c.rotate(player.a); freccia_mini(c); c.restore()
func freccia_mini(c: Ctx) -> void:
	c.fill_style = "#fff"; c.stroke_style = "#000"; c.line_width = 2; c.join("miter")
	c.begin_path(); c.move_to(10, 0); c.line_to(-7, -7); c.line_to(-3, 0); c.line_to(-7, 7); c.close_path(); c.fill(); c.stroke()

func mini_raggio() -> float: return 6000.0  # px attorno al giocatore (il torneo guarda più da vicino)
## minimappa: c è un Ctx con l'origine nell'angolo della minimappa, lato `lato` px CSS (la web app usa una tela 236×236 per 118 px)
func draw_mini(c: Ctx, lato: float) -> void:
	var k := lato / 236.0
	c.save(); c.scale(k, k)
	var R := mini_raggio(); var w := 236.0; var sc := w / (R * 2); var ox := player.x - R; var oy := player.y - R
	c.fill_style = "#8f8c55"; c.fill_rect(0, 0, w, w)
	c.draw_image_region(map_img(), ox * MS, oy * MS, R * 2 * MS, R * 2 * MS, 0, 0, w, w)
	for m in MISS:
		var x: float = (m.x - ox) * sc; var y: float = (m.y - oy) * sc; var out := x < 10 or y < 10 or x > w - 10 or y > w - 10
		if out: var a := atan2(y - w / 2, x - w / 2); var r := w / 2 - 12; x = w / 2 + cos(a) * r; y = w / 2 + sin(a) * r
		c.fill_style = "#ff4a3d"; c.stroke_style = "#fff"; c.line_width = 2; c.begin_path(); c.arc(x, y, 7 if out else 9, 0, PI2); c.fill(); c.stroke()
	demo_mini(c, ox, oy, sc, w)
	dots(c, ox, oy, sc, false)  # 0.13.3: la freccia del giocatore è un elemento suo (Hud): si gira senza ridisegnare la mappa
	c.restore()
## tutto quello da cui dipende la minimappa, a passi di un quarto di px: Hud la ridisegna solo quando cambia
var _marche: Array = []; var _marche_t := -1.0
func chiave_mini(lato: float) -> Array:
	if absf(time - _marche_t) > 0.5: _marche_t = time; _marche = osp_marks().map(func(m) -> Vector2: return Vector2(m.x, m.y))  # scorre tutti i posti: due volte al secondo
	var q := mini_raggio() * 2 / lato / 4.0; var k: Array = [int(time * 6) % 2, map_img() != null, sq_fatte.size()]
	var via: Array = MISS.map(func(m) -> Vector2: return Vector2(m.x, m.y)); via.append_array(_marche); via.append(Vector2(player.x, player.y))
	var pol := false
	for car in cars:
		if car.ai == "police" and absf(car.x - player.x) < 6500 and absf(car.y - player.y) < 6500: pol = true; via.append(Vector2(car.x, car.y))
	if not pol: k[0] = 0
	for v: Vector2 in via: k.append(Vector2i((v / q).round()))
	return k
func demo_mini(c: Ctx, ox: float, oy: float, sc: float, w: float) -> void:
	if not sq_open(): return
	var lst: Array = []
	for n in NPCS:
		if not sq_fatte.has(n.id): lst.append({x = n.x * PXM, y = n.y * PXM})
	lst.append_array(osp_marks())
	for n in lst:
		var x: float = (n.x - ox) * sc; var y: float = (n.y - oy) * sc
		if x < 0 or y < 0 or x > w or y > w: continue
		c.fill_style = "#f2b632"; c.stroke_style = "#111"; c.line_width = 1.5; c.begin_path(); c.arc(x, y, 6, 0, PI2); c.fill(); c.stroke()
		c.fill_style = "#111"; c.font("900 9px Rubik"); c.text_align = 1; c.text_baseline = 1; c.fill_text("!", x, y + .5)

# ------------------------------------------------------------------ mappa grande
var bW := 915.0
var bH := 412.0
func big_min_s() -> float: return minf(bW / WX, bH / WY) * 0.95
func big_clamp() -> void:
	bv.s = clamp_(bv.s, big_min_s(), bW / 1200); bv.cx = clamp_(bv.cx, 0, WX); bv.cy = clamp_(bv.cy, 0, WY)
func to_w(sx: float, sy: float) -> Vector2: return Vector2(bv.cx + (sx - bW / 2) / bv.s, bv.cy + (sy - bH / 2) / bv.s)
func zoom_at(sx: float, sy: float, f: float) -> void:
	var w0 := to_w(sx, sy); bv.s *= f; big_clamp(); var w1 := to_w(sx, sy); bv.cx += w0.x - w1.x; bv.cy += w0.y - w1.y; big_clamp()
func big_tap(sx: float, sy: float) -> void:
	var best := ""; var bd := 26.0 * 26.0
	var test := func(o, html: String) -> void:
		var x: float = (o.x - bv.cx) * bv.s + bW / 2; var y: float = (o.y - bv.cy) * bv.s + bH / 2; var d := (x - sx) ** 2 + (y - sy) ** 2
		if d < bd: bd = d; best = html
	for m in MISS: test.call(m, m.t + "\n" + m.d)
	if bv.s > bW / 60000:
		for p in POIS:
			if not p_hide.has(p.c): test.call(p, p.n + "\n" + PLBL[p.c])
	test.call(player, "Sei qui")
	big_info = best
func big_missione() -> void:
	if MISS.is_empty():
		if M1_step >= 6: big_info = "Missione 2\nDisponibile nel gioco completo"
		return
	var m: Dictionary = MISS[0]; bv.cx = m.x; bv.cy = m.y; bv.s = bW / 3000; big_clamp(); big_info = m.t + "\n" + m.d
func big_dove() -> void: bv.cx = player.x; bv.cy = player.y; bv.s = maxf(bv.s, bW / 30000); big_clamp()
## 0.13.7: strade, palazzi, nomi e punti stanno su un'immagine più larga dello schermo (BIG_M per lato). Si ridipinge quando lo zoom si
## ferma o si esce dal bordo, a pezzi da 3 ms su una seconda immagine; intanto quella che c'è si sposta e si scala
const BIG_M := 0.15
var _bg: Array = []        # {t: Tela, cx, cy, s}: quella che si vede, poi quella in cantiere
var _bg_k := 0             # cosa c'era quando è stata dipinta (categorie nascoste, segni)
var _bg_l: Array = []      # lavori che mancano
var _bg_z := [0.0, 0.0]    # ultimo zoom visto e da quando è fermo
var BM := Vector2.ZERO     # margine oltre lo schermo per chi dipinge l'immagine
func big_fuori(x: float, y: float, m: float) -> bool: return x < -BM.x - m or y < -BM.y - m or x > bW + BM.x + m or y > bH + BM.y + m
func big_libera() -> void:
	for q in _bg: q.t.queue_free()
	_bg.clear(); _bg_l.clear()
func _big_segni() -> Array:  # chi ha qualcosa da dire (si aggiunge con le missioni secondarie)
	var lst: Array = []
	if sq_open():
		for n in NPCS: if not sq_fatte.has(n.id): lst.append({x = n.x * PXM, y = n.y * PXM})
		lst.append_array(osp_marks())
	return lst
func draw_big(c: Ctx) -> void:
	if bv_reset: bv_reset = false; bv.cx = player.x; bv.cy = player.y; bv.s = bW / 30000; big_clamp()
	var s: float = bv.s; var ox: float = bW / 2 - s * bv.cx; var oy: float = bH / 2 - s * bv.cy
	var ora := Time.get_ticks_msec() / 1000.0
	if s != _bg_z[0]: _bg_z = [s, ora]
	var k := hash([p_hide.keys(), bW, bH, c.oversample, loaded])
	var va: Dictionary = _bg[0] if _bg.size() and _bg[0].s > 0 else {}
	if _bg_l.is_empty():
		var rifai: bool = va.is_empty() or k != _bg_k or (va.s != s and (ora - _bg_z[1] > .15 or s / va.s > 1.8 or va.s / s > 1.2))
		if not rifai:  # vicino al bordo dell'immagine: se ne prepara un'altra prima di uscirne
			var m: Vector2 = Vector2(bW, bH) * BIG_M * .6; rifai = va.s == s and (absf(bv.cx - va.cx) * s > m.x or absf(bv.cy - va.cy) * s > m.y)
		if rifai: _bg_k = k; _big_comincia(c.oversample)
	_big_avanza()
	c.fill_style = "#8f8c55"; c.fill_rect(0, 0, bW, bH)
	va = _bg[0] if _bg.size() and _bg[0].s > 0 else {}
	if map_img() and (va.is_empty() or va.s != s or absf(bv.cx - va.cx) * s > bW * BIG_M or absf(bv.cy - va.cy) * s > bH * BIG_M):  # fuori dall'immagine: la mappa piccola
		c.save(); c.transform(s, 0, 0, s, ox, oy); c.draw_image(map_img(), 0, 0, map_tela.get_width() / MS, map_tela.get_height() / MS); c.restore()
	if va:
		var q: float = s / va.s; var w := bW * (1 + 2 * BIG_M) * q; var h := bH * (1 + 2 * BIG_M) * q
		c.draw_image(va.t.get_texture(), roundf((bW / 2 + (va.cx - bv.cx) * s - w / 2) * c.oversample) / c.oversample, roundf((bH / 2 + (va.cy - bv.cy) * s - h / 2) * c.oversample) / c.oversample, w, h)
	c.text_align = 1; c.text_baseline = 1; c.join("round")
	for m in MISS:
		var x: float = m.x * s + ox; var y: float = m.y * s + oy; var r := 11 + 2 * sin(time * 4)
		c.fill_style = "rgba(255,74,61,.25)"; c.circle(x, y, r + 10)
		c.fill_style = "#ff4a3d"; c.stroke_style = "#fff"; c.line_width = 2; c.begin_path()
		for i in 10:
			var a := -PI / 2 + i * PI / 5; var rr := r * 0.45 if i % 2 else r; c.line_to(x + cos(a) * rr, y + sin(a) * rr)
		c.close_path(); c.fill(); c.stroke()
	for n in _big_segni():
		var x: float = n.x * s + ox; var y: float = n.y * s + oy
		c.fill_style = "#f2b632"; c.stroke_style = "#111"; c.line_width = 2; c.begin_path(); c.arc(x, y, 8, 0, PI2); c.fill(); c.stroke()
		c.fill_style = "#111"; c.font("900 11px Rubik"); c.text_align = 1; c.text_baseline = 1; c.fill_text("!", x, y + .5)
	dots(c, -ox / s, -oy / s, s)
func _big_comincia(ov: float) -> void:
	var px := Vector2i((Vector2(bW, bH) * (1 + 2 * BIG_M) * ov).ceil())
	while _bg.size() < 2: var t := Tela.nuova(self, px.x, px.y, false); t.render_target_update_mode = SubViewport.UPDATE_DISABLED; _bg.append({t = t, cx = 0.0, cy = 0.0, s = 0.0})
	var N: Dictionary = _bg[1]; var tl: Tela = N.t
	if tl.size != px: tl.size = px
	N.cx = bv.cx; N.cy = bv.cy; N.s = bv.s; RenderingServer.canvas_item_clear(tl._item); var c: Ctx = tl.ctx; c.reset(); c.scale(ov, ov); c.translate(bW * BIG_M, bH * BIG_M)
	_big_lavori(c)
func _big_avanza() -> void:
	if _bg_l.is_empty(): return
	var t0 := Time.get_ticks_usec(); BM = Vector2(bW, bH) * BIG_M
	while _bg_l.size() and Time.get_ticks_usec() - t0 < 3000: (_bg_l.pop_front() as Callable).call()
	BM = Vector2.ZERO
	if _bg_l.is_empty(): _bg[1].t.ctx.flush(); _bg[1].t.render_target_update_mode = SubViewport.UPDATE_ONCE; _bg.reverse()
## i lavori dell'immagine, ognuno breve: fondo, strade, palazzi, nomi e punti
func _big_lavori(c: Ctx) -> void:
	var cx: float = bv.cx; var cy: float = bv.cy; var s: float = bv.s; var ox: float = bW / 2 - s * cx; var oy: float = bH / 2 - s * cy; var M := Vector2(bW, bH) * BIG_M; var G2 := {RO = [], BL = []}
	_bg_l.append(func() -> void:
		c.fill_style = "#8f8c55"; c.fill_rect(-M.x, -M.y, bW + 2 * M.x, bH + 2 * M.y)
		if map_img(): c.save(); c.transform(s, 0, 0, s, ox, oy); c.draw_image(map_img(), 0, 0, map_tela.get_width() / MS, map_tela.get_height() / MS); c.restore())
	if bW / s < 45000: _bg_l.append(_big_raccogli.bind(c, G2, Rect2(cx - (bW / 2 + M.x) / s, cy - (bH / 2 + M.y) / s, (bW + 2 * M.x) / s, (bH + 2 * M.y) / s), s, ox, oy))
	else: _bg_l.append(_big_scritte.bind(c, s, ox, oy))
func _big_raccogli(c: Ctx, G2: Dictionary, v: Rect2, s: float, ox: float, oy: float) -> void:
	var vx0_ := v.position.x; var vy0_ := v.position.y; var vx1_ := v.end.x; var vy1_ := v.end.y
	stamp += 1; var RO: Array = G2.RO; var BL: Array = G2.BL
	for cy in range(floori(vy0_ / CS), floori(vy1_ / CS) + 1):
		for cx in range(floori(vx0_ / CS), floori(vx1_ / CS) + 1):
			for f: F in cell(gi(cx, cy)):
				if f.stamp == stamp or (f.L != 2 and f.L != 4): continue
				f.stamp = stamp; var b := f.bb
				if b[2] < vx0_ or b[0] > vx1_ or b[3] < vy0_ or b[1] > vy1_: continue
				if f.L == 2: RO.append(f)
				else: BL.append(f)
	RO.sort_custom(func(a: F, b: F) -> bool: return a.pr < b.pr)
	var fette: Array = []
	for d in range(0, RO.size(), 40): fette.append(_big_strade.bind(c, RO.slice(d, d + 40), s, ox, oy))
	for d in range(0, BL.size(), 80): fette.append(_big_palazzi.bind(c, BL.slice(d, d + 80), s, ox, oy))
	fette.append(_big_scritte.bind(c, s, ox, oy)); _bg_l = fette + _bg_l
func _big_strade(c: Ctx, L: Array, s: float, ox: float, oy: float) -> void:
	c.save(); c.transform(s, 0, 0, s, ox, oy); c.cap("round"); c.join("round")
	for f: F in L:
		if f.pr == 0: continue
		if f.pv.is_empty(): f.pv = to_v2(f.p)
		c.stroke_style = "#f4e2a6" if f.pr >= 5 else ("#c3a574" if f.pr == 1 else "#ece8dc"); c.line_width = maxf(f.w, 2.2 / s); c.stroke_path(f.pv, false)
	c.restore(); c.flush()
func _big_palazzi(c: Ctx, L: Array, s: float, ox: float, oy: float) -> void:
	c.save(); c.transform(s, 0, 0, s, ox, oy); c.fill_style = "#a05a42"
	for f: F in L: c.fill_path(f.pv)
	c.restore(); c.flush()
func _big_scritte(c: Ctx, s: float, ox: float, oy: float) -> void:
	var X := func(x: float) -> float: return x * s + ox
	var Y := func(y: float) -> float: return y * s + oy
	c.text_align = 1; c.text_baseline = 1; c.join("round")
	c.font("%dpx Bungee, Impact, sans-serif" % clampi(roundi(s * 2600), 13, 34))
	for d in DIST:
		var x: float = X.call(d.x); var y: float = Y.call(d.y) - (60.0 if s > bW / 20000 else 0.0)
		if big_fuori(x, y, 200): continue
		c.line_width = 6; c.stroke_style = "rgba(0,0,0,.75)"; c.stroke_text(d.t, x, y); c.fill_style = "#ffe9a8"; c.fill_text(d.t, x, y)
	if s > bW / 60000:
		var big_ := s > bW / 8000; var boxes: Array = []; c.font("600 12px Rubik, sans-serif")
		for p in POIS:
			if p_hide.has(p.c): continue
			var x: float = X.call(p.x); var y: float = Y.call(p.y)
			if big_fuori(x, y, 20): continue
			c.fill_style = PCOL[p.c]; c.stroke_style = "#111"; c.line_width = 1.5; c.begin_path(); c.arc(x, y, 6 if big_ else 4, 0, PI2); c.fill(); c.stroke()
		if big_:
			for p in POIS:
				if p_hide.has(p.c): continue
				var x: float = X.call(p.x); var y: float = Y.call(p.y) + (15 if p.get("giu", false) else -14)
				if big_fuori(x, y, 80): continue
				var w := c.measure_text(p.n) / 2 + 3; var bx := [x - w, y - 8, x + w, y + 8]; var hit := false
				for q in boxes:
					if bx[0] < q[2] and bx[2] > q[0] and bx[1] < q[3] and bx[3] > q[1]: hit = true; break
				if hit: continue
				boxes.append(bx); c.line_width = 4; c.stroke_style = "rgba(0,0,0,.75)"; c.stroke_text(p.n, x, y); c.fill_style = "#fff"; c.fill_text(p.n, x, y)
	demo_big(c, X, Y, s)
func demo_big(c: Ctx, X: Callable, Y: Callable, s: float) -> void:
	if s > bW / 30000:
		for st in STOPS:
			var x: float = X.call(st.x); var y: float = Y.call(st.y)
			if big_fuori(x, y, 10): continue
			c.fill_style = "#1d4fa8"; c.stroke_style = "#fff"; c.line_width = 1.5; c.fill_rect(x - 4, y - 4, 8, 8); c.stroke_rect(x - 4, y - 4, 8, 8)
	for st in STAZ:
		var x: float = X.call(st.x); var y: float = Y.call(st.y)
		if big_fuori(x, y, 12): continue
		c.fill_style = "#2a2d33"; c.stroke_style = "#fff"; c.line_width = 1.5; c.begin_path(); c.arc(x, y, 8, 0, PI2); c.fill(); c.stroke()
		c.font("10px Rubik"); c.text_align = 1; c.text_baseline = 1; c.fill_style = "#fff"; c.fill_text("🚆", x, y + .5)

# ------------------------------------------------------------------ agganci per l'HUD (ospedale, ritratti, intro, menu)
func esci_al_menu() -> void:
	set_pause(false); started = false; INT = null; player.in_car = null; SIDE = null; QST = null; MISS.clear(); foes.clear(); crate = null
	NIGHT.on = 0; NIGHT.v = 0; GUARDS.clear(); main_obj = ""; dlg_open = false; call_open = false; end_open = ""
	show_menu()
func rivedi_intro() -> void: pass
func menu_bg(x: Ctx, w: float, h: float) -> void:
	var g := Ctx.radial(w / 2, h * .38, 0, w / 2, h * .38, maxf(w, h) * .7)
	g.add_color_stop(0, "#5a2410"); g.add_color_stop(.45, "#2a0f08"); g.add_color_stop(.8, "#0b0606"); g.add_color_stop(1, "#0b0606")
	x.fill_style = g; x.fill_rect(0, 0, w, h)
func intro_draw_screen(_x: Ctx, _w: float, _h: float, _hud) -> void: pass
func osp_draw_screen(_x: Ctx, _w: float, _h: float) -> void: pass
func osp_overlay(_hud) -> void: pass
func por_on() -> bool: return false
func draw_portraits(_x: Ctx, _r: Rect2, _hud) -> void: pass

## DebugShot: salta menu e intro e parte come lo script della web app (passo 6, fine della prova già vista)
func debug_prepara(a: Dictionary) -> void:
	if not a.has("menu"):
		LS[DEMO_FINE] = 1
		hide_menu(); drone_stop(); player.name = "Amsicora"; player.inv = {}; begin_game(int(a.get("passo", "6")))
		banner_st = null
	super(a)

# ------------------------------------------------------------------ pulsanti touch (head.html: classi incar, act, dlgon, inside, svc, garage)
func btn_visibile(n: String) -> bool:
	var inside: bool = INT != null
	match n:
		"car":
			if inside: return near_service() != null or INT.get("garage", false)
			return true
		"hand": return player.in_car != null and (not inside or INT.get("garage", false))
		"atk": return player.in_car == null
		"wpn": return player.in_car == null
		"act": return ACT != null
	return false
func btn_testo(n: String) -> Array:
	if n == "act": return [ACT.label if ACT else "", "", ""]
	if n == "wpn": return [WEAPONS[player.weapon].ic, "", ""]  # G0.13: "leppa"/"resolza" li disegna Comandi come la ruota (prima un 🔪 fisso)
	if n == "car" and INT and near_service(): return [near_service().label, "#7be38f", ""]
	return super(n)
func premi(n: String) -> void:
	if paused and n != "hand": return
	match n:
		"act":
			if ACT and not dlg_open: ACT.fn.call()
		"wpn":
			if wheel_open: wheel_close()
			else: wheel_apri()
		_: super(n)
func joy_attivo() -> bool: return not paused or false
func debug_moduli(a: Dictionary) -> void:
	super(a)
	debug_moduli2(a)
	if a.has("punto"):
		var q: PackedStringArray = a.punto.split(",")
		debug_punto(float(q[0]), float(q[1]))
		dopo_timer(2.0, func() -> void: debug_alberi_strada(float(q[0]), float(q[1])))
	if a.has("alberi"):
		dopo_timer(3.0, func() -> void:
			var p := Vector2(30311 * PXM, 25273 * PXM)
			for ci in tree_cells:
				var l: PackedFloat32Array = tree_cells[ci].trees
				for i in range(0, l.size(), 4):
					if Vector2(l[i], l[i + 1]).distance_to(p) < 200: print("ALBERO ", ci, " ", l[i], " ", l[i + 1], " r=", l[i + 2], " t=", l[i + 3]))
func debug_moduli2(a: Dictionary) -> void:
	match a.get("fai", ""):
		"studio": enter_interior(STUDIO_INT, {x = STUDIO.x, y = STUDIO.y}); cam_x = INT.w / 2; cam_z = minf(W / (INT.w + 60), H / 170) * user_zoom
	if a.has("vel") and player.in_car:
		var c: E = player.in_car; c.vx = cos(c.a) * float(a.vel) * PXM; c.vy = sin(c.a) * float(a.vel) * PXM
func debug_punto(xm: float, ym: float) -> void:
	var X := xm * PXM; var Y := ym * PXM
	print("PUNTO free=", free_circle(X, Y, 10), " solid=", solid_at(X, Y), " water=", water_at(X, Y), " area=", area_at(X, Y), " road=", on_road_at(X, Y), " corners=", [solid_at(X - 10, Y - 10), solid_at(X + 10, Y - 10), solid_at(X - 10, Y + 10), solid_at(X + 10, Y + 10)], " water_c=", water_at(X, Y))
func debug_alberi_strada(xm: float, ym: float) -> void:
	var p := Vector2(xm * PXM, ym * PXM)
	for ci in tree_cells:
		var l: PackedFloat32Array = tree_cells[ci].trees
		for i in range(0, l.size(), 4):
			if Vector2(l[i], l[i + 1]).distance_to(p) < 150: print("ALB ", l[i], ",", l[i + 1], " t=", l[i + 3], " road=", on_road_at(l[i], l[i + 1]), " ok=", _tree_ok(l[i], l[i + 1]), " forest=", forest_v(l[i], l[i + 1]))
