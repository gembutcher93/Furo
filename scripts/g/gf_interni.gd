extends "res://scripts/g/ge_cantaro.gd"
## interni.js (0.28–0.29): interni generati dal contorno vero dell'edificio.
## Pianta = poligono OSM dell'edificio girato con la porta in basso (i blocchi grandi si ritagliano attorno alla porta), muri spessi,
## finestre sui lati che danno sulla strada, nei locali grandi il retro (magazzino, cucina, bagno, ufficio). Pavimenti veri e una libreria
## di mobili disegnati in codice (MOB). Seme legato all'edificio: ogni locale resta sempre uguale. Piante scritte a mano: data/interni.json.
## Il web dipinge tutto in un'immagine; qui si disegna una volta negli elementi fissi dell'interno (_int_a), che è lo stesso.
## Unità: 17 per metro (le persone del gioco sono grandi).

const IHALF := 88.0
const IDEEP := 235.0
const IKM := 1.7
const IWALL := 7.0
const IDOOR := 28.0
const Mobili3D := preload("res://scripts/Mobili3D.gd")
const GEN_SKIP := ["pizzeria", "cardinale", "gelateria", "centrale"]
var GEN_REQ := {bar = ["bancone", "bottiglie"], farmacia = ["vetrinaBanco", "scaffale", "croce", "espositore"], forno = ["vetrinaBanco"], tabacchi = ["vetrinaBanco", "scaffale"], ristorante = ["tavolo", "cassa"],
	ufficio = ["sportello", "scrivania"], funebre = ["scrivania", "poltrona"], armeria = ["vetrinaBanco", "rastrelliera"], abiti = ["scaffale", "cassa", "stender"], scarpe = ["scaffale", "cassa", "tavoloScarpe"],
	market = ["gondola", "cassa"], ferramenta = ["scaffale", "cassa"], fioraio = ["vasoFiori", "cassa"], parrucchiere = ["poltrona", "specchio", "cassa"], negozio = ["scaffale", "cassa"]}
var GEN_BANCO := ["bancone", "vetrinaBanco", "cassa", "sportello"]
var PIANTE := {}

func dopo_core() -> void:
	super()
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/interni.json"))
	if j is Dictionary:
		for k in j:
			if not str(k).begins_with("_"): PIANTE[k] = j[k]

static func _re(re: String, t: String) -> bool: return RegEx.create_from_string(re).search(t) != null
static func _i32(v: int) -> int: return ((v & 0xFFFFFFFF) ^ 0x80000000) - 0x80000000
static func _pk(R: Rnd, a: Array): return a[int(R.n() * a.size())]

# ------------------------------------------------------------------ che tipo di interno
func gen_kind(p: Dictionary) -> String:
	var t: String = str(p.get("t", "")) + " " + p.n.to_lower(); var k := shop_kind(p)
	if _re("funeral|funebr|onoranz", t): return "funebre"
	if p.c == 5 or p.c == 6 or _re("bank|banca|banco di|post_office|poste|townhall|comune|carabinier|police|finanza|insurance|assicura|travel_agency|agenzia viaggi|office|notai|commercialist", t): return "ufficio"
	if _re("shoes|calzat", t): return "scarpe"
	if k in ["abiti", "bar", "ristorante", "armeria", "market", "forno", "farmacia", "tabacchi", "ferramenta", "fioraio", "parrucchiere"]: return k
	return "negozio"

# ------------------------------------------------------------------ geometria (punti come Vector2)
static func poly_clip(P: Array, inside: Callable, cut: Callable) -> Array:
	var out: Array = []
	for i in P.size():
		var a: Vector2 = P[i]; var b: Vector2 = P[(i + 1) % P.size()]; var ia: bool = inside.call(a); var ib: bool = inside.call(b)
		if ia: out.append(a)
		if ia != ib: out.append(cut.call(a, b))
	return out
static func clip_rect(P: Array, x0: float, y0: float, x1: float, y1: float) -> Array:
	var lx := func(a: Vector2, b: Vector2, x: float) -> Vector2: return Vector2(x, a.y + (b.y - a.y) * (x - a.x) / (b.x - a.x))
	var ly := func(a: Vector2, b: Vector2, y: float) -> Vector2: return Vector2(a.x + (b.x - a.x) * (y - a.y) / (b.y - a.y), y)
	P = poly_clip(P, func(p: Vector2) -> bool: return p.x >= x0, func(a: Vector2, b: Vector2) -> Vector2: return lx.call(a, b, x0))
	P = poly_clip(P, func(p: Vector2) -> bool: return p.x <= x1, func(a: Vector2, b: Vector2) -> Vector2: return lx.call(a, b, x1))
	P = poly_clip(P, func(p: Vector2) -> bool: return p.y >= y0, func(a: Vector2, b: Vector2) -> Vector2: return ly.call(a, b, y0))
	return poly_clip(P, func(p: Vector2) -> bool: return p.y <= y1, func(a: Vector2, b: Vector2) -> Vector2: return ly.call(a, b, y1))
## toglie i punti che fanno schegge e scalini minuscoli dei dati
static func poly_simp(Q: Array, amin: float) -> Array:
	Q = Q.duplicate(); var k := true
	while k and Q.size() > 3:
		k = false; var bi := -1; var ba := amin; var n := Q.size()
		for i in n:
			var a: Vector2 = Q[(i + n - 1) % n]; var b: Vector2 = Q[i]; var c: Vector2 = Q[(i + 1) % n]; var ar := absf((b.x - a.x) * (c.y - a.y) - (c.x - a.x) * (b.y - a.y)) / 2
			if ar < ba: ba = ar; bi = i
		if bi >= 0: Q.remove_at(bi); k = true
	return Q
static func poly_dist(F: PackedFloat32Array, x: float, y: float) -> float:
	var m := 1e18; var n := F.size()
	for k in range(0, n, 2): var k2 := (k + 2) % n; m = minf(m, seg_d2(x, y, F[k], F[k + 1], F[k2], F[k2 + 1]))
	return sqrt(m)
## dentro il contorno (test nativo) e dentro il contorno a distanza >= d dal muro: il contorno ristretto di d
## (offset_polygon con giunti tondi = i punti a distanza >= d dal bordo), calcolato una volta per stanza
static func _in(I: Dictionary, x: float, y: float) -> bool:
	if not I.has("polyV"):
		var v := PackedVector2Array()
		for i in range(0, I.polyF.size(), 2): v.append(Vector2(I.polyF[i], I.polyF[i + 1]))
		I.polyV = v
	return Geometry2D.is_point_in_polygon(Vector2(x, y), I.polyV)
static func _in_d(I: Dictionary, x: float, y: float, d: float) -> bool:
	if not _in(I, x, y): return false
	if not I.has("_sh"): I._sh = {}
	if not I._sh.has(d): I._sh[d] = Geometry2D.offset_polygon(I.polyV, -d, Geometry2D.JOIN_ROUND)
	var p := Vector2(x, y)
	for q: PackedVector2Array in I._sh[d]:
		if Geometry2D.is_point_in_polygon(p, q): return true
	return false
static func _flatv(Q: Array) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	for q: Vector2 in Q: o.append(q.x); o.append(q.y)
	return o
## celle dove si può arredare e il rettangolo più grande fatto solo di quelle (0.29)
func gen_mask(I: Dictionary) -> Dictionary:
	var g := 3; var nx := ceili(I.w / g); var ny := ceili(I.h / g); var m := PackedByteArray(); m.resize(nx * ny); var d := IWALL + 3
	for j in ny:
		for i in nx:
			var x := i * g + g / 2.0; var y := j * g + g / 2.0; m[j * nx + i] = 1 if _in_d(I, x, y, d) else 0
	return {g = g, nx = nx, ny = ny, m = m}
func max_rect_m(M: Dictionary, ya: float, yb: float, need_x = null):
	var g: int = M.g; var nx: int = M.nx; var ny: int = M.ny; var m: PackedByteArray = M.m
	var j0 := maxi(0, ceili(ya / g)); var j1 := mini(ny - 1, floori(yb / g) - 1); var h := PackedInt32Array(); h.resize(nx); var best = null; var ba := 0.0
	# con need_x valgono solo i rettangoli con x0 <= need_x <= x1: i fino a imax, area solo da kmin (stesso risultato, molto meno lavoro)
	var imax := nx - 1; var kmin := 0
	if need_x != null: imax = mini(nx - 1, floori(need_x / g)); kmin = maxi(0, ceili(need_x / g) - 1)
	var bj := 0; var bi := 0; var bk := 0; var bh := 0
	for j in range(j0, j1 + 1):
		var row := j * nx
		for i in nx: h[i] = h[i] + 1 if m[row + i] else 0
		for i in imax + 1:
			if h[i] == 0: continue
			var mh := 1000000000
			for k in range(i, nx):
				var hk := h[k]
				if hk == 0: break
				if hk < mh: mh = hk
				if k < kmin: continue
				var wx := (k + 1 - i) * g; var a := float(wx) * minf(mh * g, wx + 120) * g
				if a > ba: ba = a; bj = j; bi = i; bk = k; bh = mh
	if ba > 0: best = {x0 = float(bi * g), x1 = float((bk + 1) * g), y0 = float((bj - bh + 1) * g), y1 = float((bj + 1) * g)}
	return best if best and best.x1 - best.x0 >= 24 and best.y1 - best.y0 >= 18 else null
func gen_inside(I: Dictionary, x: float, y: float, w: float, h: float) -> bool:
	for c in [[x, y], [x + w, y], [x, y + h], [x + w, y + h]]:
		if not _in_d(I, c[0], c[1], IWALL - 2.5): return false
	return true
## l'edificio del locale: quello che contiene il punto, o il più vicino alla porta
func gen_footprint(p: Dictionary) -> Dictionary:
	var d0 = door_of(p); var d: Dictionary = d0 if d0 else {x = p.x, y = p.y}; var best: F = null; var bd := 1e18
	var cx := floori(d.x / BCS); var cy := floori(d.y / BCS)
	for j in range(cy - 1, cy + 2):
		for i in range(cx - 1, cx + 2):
			for f: F in bgrid.get(j * BGW + i, EMPTY):
				if f.L != 4 or f.hard: continue
				var P := f.p; var m := -1.0 if pip(P, p.x, p.y) else 1e18
				if m > 0:
					for k in range(0, P.size(), 2): var k2 := (k + 2) % P.size(); m = minf(m, seg_d2(d.x, d.y, P[k], P[k + 1], P[k2], P[k2 + 1]))
				if m < bd: bd = m; best = f
	return {f = best if bd < 60 * 60 else null, d = d}
## pianta in coordinate dell'interno: porta in basso (y = I.h), x da 0 a I.w; to_world per tornare indietro (finestre)
func gen_plan(p: Dictionary, R: Rnd) -> Dictionary:
	var fp := gen_footprint(p); var f: F = fp.f; var d: Dictionary = fp.d; var P: Array = []; var ax: float; var ay: float; var nx: float; var ny: float
	if f:
		var W := f.p; var n := W.size() / 2; var bi := 0; var bm := 1e18
		for k in n:
			var k2 := (k + 1) % n; var m := seg_d2(d.x, d.y, W[2 * k], W[2 * k + 1], W[2 * k2], W[2 * k2 + 1])
			if m < bm: bm = m; bi = k
		var k2 := (bi + 1) % n; var Ax := W[2 * bi]; var Ay := W[2 * bi + 1]; var Bx := W[2 * k2]; var By := W[2 * k2 + 1]; var L := Vector2(Bx - Ax, By - Ay).length()
		if L == 0: L = 1
		nx = -(By - Ay) / L; ny = (Bx - Ax) / L
		var t := clamp_(((d.x - Ax) * (Bx - Ax) + (d.y - Ay) * (By - Ay)) / (L * L), .05, .95); ax = Ax + (Bx - Ax) * t; ay = Ay + (By - Ay) * t
		if pip(W, ax + nx * 6, ay + ny * 6): nx = -nx; ny = -ny
		for k in n: P.append(Vector2(W[2 * k], W[2 * k + 1]))
	else:  # senza edificio nei dati: una stanza un po' storta inventata, sempre uguale
		ax = d.x; ay = d.y; var a: float = d.get("a", 0.0); nx = cos(a); ny = sin(a); var tx := -ny; var ty := nx; var w := 55 + R.n() * 30; var dp := 90 + R.n() * 40; var sk := (R.n() - .5) * 20
		P = [Vector2(ax - tx * w, ay - ty * w), Vector2(ax + tx * w, ay + ty * w), Vector2(ax + tx * (w + sk) - nx * dp, ay + ty * (w + sk) - ny * dp), Vector2(ax - tx * (w - sk * .5) - nx * (dp + sk), ay - ty * (w - sk * .5) - ny * (dp + sk))]
	# girata: la normale verso la strada diventa +y
	var th := PI / 2 - atan2(ny, nx); var c := cos(th); var s := sin(th)
	var Q: Array = []
	for q: Vector2 in P: var x := (q.x - ax) * IKM; var y := (q.y - ay) * IKM; Q.append(Vector2(c * x - s * y, s * x + c * y))
	Q = poly_simp(clip_rect(Q, -IHALF, -IDEEP, IHALF, 0), 40)
	var x0 := 1e9; var x1 := -1e9; var y0 := 1e9
	for q: Vector2 in Q: x0 = minf(x0, q.x); x1 = maxf(x1, q.x); y0 = minf(y0, q.y)
	# locali troppo stretti o poco profondi: si allargano un poco
	var sx := maxf(1, 100 / maxf(1, x1 - x0)); var sy := maxf(1, 120 / maxf(1, -y0))
	x0 *= sx; x1 *= sx; y0 *= sy
	var w := ceilf(x1 - x0); var h := ceilf(-y0)
	var Q2: Array = []
	for q: Vector2 in Q: Q2.append(Vector2(q.x * sx - x0, q.y * sy + h))
	var to_world := func(X: float, Y: float) -> Vector2:
		var xx := (X + x0) / sx; var yy := (Y - h) / sy; return Vector2(ax + (c * xx + s * yy) / IKM, ay + (-s * xx + c * yy) / IKM)
	# i lati nati dal ritaglio (confini con i locali accanto) non hanno finestre
	var is_x := func(v: float) -> bool: return absf(v - (-IHALF * sx - x0)) < 1.5 or absf(v - (IHALF * sx - x0)) < 1.5
	var cut := func(a: Vector2, b: Vector2) -> bool: return (is_x.call(a.x) and is_x.call(b.x) and absf(a.x - b.x) < 1.5) or (absf(a.y - (h - IDEEP * sy)) < 1.5 and absf(b.y - (h - IDEEP * sy)) < 1.5)
	return {Q = Q2, w = w, h = h, doorX = clamp_(-x0, IDOOR / 2 + IWALL + 2, w - IDOOR / 2 - IWALL - 2), to_world = to_world, bld = f, cut = cut}

# ------------------------------------------------------------------ libreria di mobili (luce da in alto a sinistra)
func rrc_g(g: Ctx, x: float, y: float, w: float, h: float, r: float) -> void: g.begin_path(); g.round_rect(x, y, w, h, r); g.fill()
func m_box(g: Ctx, x: float, y: float, w: float, h: float, col: Variant, r := 0.0, lift := .22) -> void:
	g.save(); g.translate(x, y); g.fill_style = "rgba(0,0,0,.28)"; rrc_g(g, 2, 3, w, h, r); g.fill_style = col; rrc_g(g, 0, 0, w, h, r)
	var gr := Ctx.linear(0, 0, w, h); gr.add_color_stop(0, Color(1, 250 / 255.0, 235 / 255.0, lift)); gr.add_color_stop(.5, "rgba(255,250,235,0)"); gr.add_color_stop(1, "rgba(0,0,0,.18)"); g.fill_style = gr; rrc_g(g, 0, 0, w, h, r)
	g.stroke_style = "rgba(0,0,0,.35)"; g.line_width = .6; g.begin_path(); g.round_rect(0, 0, w, h, r); g.stroke(); g.restore()
func m_disc(g: Ctx, x: float, y: float, r: float, col: Variant) -> void:
	g.fill_style = "rgba(0,0,0,.28)"; g.circle(x + 1.5, y + 2, r); var gr := Ctx.radial(x - r * .35, y - r * .35, r * .1, x, y, r); gr.add_color_stop(0, Ctx.shade(col, .25)); gr.add_color_stop(1, Ctx.shade(col, -.18))
	g.fill_style = gr; g.begin_path(); g.arc(x, y, r, 0, 6.283); g.fill(); g.stroke_style = "rgba(0,0,0,.35)"; g.line_width = .5; g.stroke()
func m_chair(g: Ctx, x: float, y: float, a: float, col: Variant) -> void:
	g.save(); g.translate(x, y); g.rotate(a); m_box(g, -3.6, -3.6, 7.2, 7.2, col, 1.5); g.restore()
const MERCE := {scatole = ["#c9a574", "#a8845a", "#d9c09a"], abiti = ["#2c5aa0", "#b8312f", "#f2f0ea", "#1d1d1f", "#7a8a4a", "#d98a3a", "#8e44ad"], scarpe = ["#f2f0ea", "#1d1d1f", "#c0392b", "#2c5aa0", "#d9a441", "#6b4a33"],
	alimentari = ["#e8473b", "#f2b632", "#2f9e57", "#2c5aa0", "#f4f1ea", "#d98a3a"], farmaci = ["#f4f6f7", "#d9eef2", "#2f9e57", "#e8ecef"], metallo = ["#8f969e", "#b9bec6", "#5a5d63", "#c0392b"],
	pane = ["#d9a441", "#c98a3a", "#e8c17a"], fiori = ["#e8473b", "#f2b632", "#f2d1dc", "#ffffff", "#8e44ad"], riviste = ["#e8473b", "#2c5aa0", "#f2b632", "#f4f1ea", "#2f9e57"], libri = ["#b8312f", "#2c5aa0", "#e0a526", "#2f7d4f", "#ddd"]}
## un mobile della libreria (MOB del web) in coordinate locali: 0..w × 0..h. Restituisce false se il tipo non c'è
func mob(g: Ctx, k: String, w: float, h: float, o: Dictionary) -> bool:
	var legno: Variant = o.get("legno", "#6b4a33")
	match k:
		"bancone":  # corpo in legno, piano in marmo, macchina del caffè, spillatori, cassa, tazzine
			m_box(g, 0, 0, w, h, legno, 2); g.fill_style = o.get("piano", "#e9e4da"); rrc_g(g, 1.5, 1.5, w - 3, h - 3, 1.5); g.fill_style = "rgba(120,110,100,.18)"
			for i in 6: g.fill_rect(2 + fmod(i * 13, w - 4), 2 + fmod(i * 7, h - 4), 3, .5)
			var long := h > w; var at := func(f: float) -> Vector2: return Vector2(w / 2, f * h) if long else Vector2(f * w, h / 2)
			var q: Vector2 = at.call(.12); g.save(); g.translate(q.x, q.y); m_box(g, -6, -4.5, 12, 9, "#5a5d63", 1); g.fill_style = "#c9ccd2"; g.fill_rect(-4, -3, 8, 2); g.fill_style = "#222"; g.circle(-2.2, 1.6, 1.1); g.circle(2.2, 1.6, 1.1); g.restore()
			if o.get("spina"):
				q = at.call(.42)
				for kk in range(-1, 2): m_disc(g, q.x if long else q.x + kk * 3, q.y + kk * 3 if long else q.y, 1.2, "#c9ccd2")
			q = at.call(.78); g.save(); g.translate(q.x, q.y); m_box(g, -4, -3, 8, 6, "#2b2b2e", 1); g.fill_style = "#7be38f"; g.fill_rect(-2.5, -2, 5, 1.4); g.restore()
			for i in 4: q = at.call(.25 + i * .1); m_disc(g, q.x + (2.5 if long else 0.0), q.y + (0.0 if long else 2.5), 1, "#f4f1ea")
		"bottiglie":
			m_box(g, 0, 0, w, h, Ctx.shade(legno, -.15), 1); var long := h > w; var n := floori((h if long else w) / 2.6); var C := ["#2f7d4f", "#7a1f1f", "#e0a526", "#c9ccd2", "#3a2a1e", "#8fbf6a", "#b8312f"]; var R := Rnd.new(o.get("seed", 3))
			for i in n:
				var c: String = C[int(R.n() * C.size())]; var x := w * .5 if long else 2 + i * 2.6; var y := 2 + i * 2.6 if long else h * .5
				m_disc(g, x, y, 1.05, c); g.fill_style = "rgba(255,255,255,.5)"; g.fill_rect(x - .4, y - .6, .4, .4)
		"sgabello": m_disc(g, w / 2, h / 2, w / 2, "#3a3d42"); m_disc(g, w / 2, h / 2, w / 2 - 1.2, o.get("pelle", "#8a2a24"))
		"tavolo":
			var r := minf(w, h) / 2
			if o.get("tondo"): m_disc(g, w / 2, h / 2, r, o.get("col", "#cfc6b4")); g.fill_style = "rgba(255,255,255,.2)"; g.circle(w / 2 - r * .3, h / 2 - r * .3, r * .35)
			else: m_box(g, 0, 0, w, h, o.get("col", "#cfc6b4"), 1.5)
			if o.get("apparecchiato"):
				g.fill_style = o.get("tovaglia", "#f4f1ea")
				if o.get("tondo"): g.circle(w / 2, h / 2, r - 1.5)
				else: rrc_g(g, 1.2, 1.2, w - 2.4, h - 2.4, 1)
				if o.get("quadri"):
					g.fill_style = "rgba(176,58,46,.55)"; var i := 0.0
					while i < w - 2:
						var j := 0.0
						while j < h - 2:
							if fmod((i + j) / 4, 2) < 1: g.fill_rect(1.2 + i, 1.2 + j, 2, 2)
							j += 4
						i += 4
				var pp := [[w * .5, 3.4], [w * .5, h - 3.4], [3.4, h * .5], [w - 3.4, h * .5]].slice(0, o.get("posti", 4))
				for q in pp: m_disc(g, q[0], q[1], 2.1, "#fbfaf6"); g.stroke_style = "rgba(0,0,0,.15)"; g.begin_path(); g.arc(q[0], q[1], 1.3, 0, 6.283); g.stroke()
				m_disc(g, w / 2 + 2, h / 2 - 1.5, 1, "rgba(200,225,235,.9)")
			elif o.get("tazze"): m_disc(g, w / 2 - 2, h / 2, 1.2, "#f4f1ea"); m_disc(g, w / 2 + 2.4, h / 2 + 1, 1.1, "#d9a441")
		"frigoGelati":
			m_box(g, 0, 0, w, h, "#e8ecef", 2); g.fill_style = "rgba(160,210,235,.6)"; rrc_g(g, 1.5, 1.5, w - 3, h - 3, 1.5); var C := ["#f2d1dc", "#fbe3a1", "#c99a6b", "#b8e0b0", "#f4f1ea", "#6b4a33"]
			for i in 6: g.fill_style = C[i]; g.fill_rect(2.5 + (i % 3) * (w - 5) / 3, 2.5 + int(i / 3) * (h - 5) / 2, (w - 5) / 3 - 1, (h - 5) / 2 - 1)
		"slot": m_box(g, 0, 0, w, h, "#2a2340", 1.5); g.fill_style = "#ffcf3a"; g.fill_rect(2, 2, w - 4, 3); g.fill_style = "#ff5fd2"; g.fill_rect(2, h - 4, w - 4, 2); g.fill_style = "rgba(120,220,255,.8)"; g.fill_rect(3, 6, w - 6, h - 11)
		"balilla":
			m_box(g, 0, 0, w, h, "#5b3a24", 2); g.fill_style = "#2f8a3c"; rrc_g(g, 2, 2, w - 4, h - 4, 1); g.stroke_style = "rgba(255,255,255,.7)"; g.line_width = .5; g.stroke_rect(3, 3, w - 6, h - 6); g.begin_path(); g.move_to(w / 2, 3); g.line_to(w / 2, h - 3); g.stroke()
			g.stroke_style = "#c9ccd2"; g.line_width = .7
			for i in range(1, 8):
				var x := i * w / 8; g.begin_path(); g.move_to(x, -2); g.line_to(x, h + 2); g.stroke()
				for j in 3: g.fill_style = "#c0392b" if i % 2 else "#2c5aa0"; g.fill_rect(x - 1, h * (.25 + j * .25) - 1, 2, 2)
		"fornoLegna":
			m_box(g, 0, 0, w, h, "#8a7a6a", 4); g.fill_style = "#a8452f"; g.begin_path(); g.ellipse(w / 2, h / 2, w / 2 - 3, h / 2 - 3, 0, 0, 6.283); g.fill(); g.fill_style = "#3a2018"; g.begin_path(); g.ellipse(w / 2, h - 6, w * .22, 4, 0, 0, 6.283); g.fill()
			var gr := Ctx.radial(w / 2, h - 6, 0, w / 2, h - 6, w * .3); gr.add_color_stop(0, "rgba(255,170,60,.9)"); gr.add_color_stop(1, "rgba(255,120,40,0)"); g.fill_style = gr; g.fill_rect(0, h * .4, w, h * .6)
		"cucina":
			m_box(g, 0, 0, w, h, "#b9bec6", 1.5)
			for i in maxi(2, floori(w / 12)): g.fill_style = "#2b2b2e"; g.circle(6 + i * 11, h / 2, 3.6); g.stroke_style = "#5a5d63"; g.line_width = .6; g.begin_path(); g.arc(6 + i * 11, h / 2, 2, 0, 6.283); g.stroke()
		"lavello": m_box(g, 0, 0, w, h, "#c9ccd2", 1.5); g.fill_style = "#8f969e"; rrc_g(g, 2, 2, w - 4, h - 4, 2); g.fill_style = "#e8ecef"; g.fill_rect(w / 2 - .6, 1, 1.2, 3)
		"frigo": m_box(g, 0, 0, w, h, "#eef0f2", 1.5, .35); g.fill_style = "#b9bec6"; g.fill_rect(w - 3, 2, 1.2, h - 4)
		"scaffale":  # scaffale pieno di merce del tipo giusto
			m_box(g, 0, 0, w, h, o.get("legno", "#8a6a48"), 1); var long := h > w; var L := h if long else w; var D := w if long else h; var R := Rnd.new(o.get("seed", 5)); var T: String = o.get("merce", "scatole")
			var C: Array = MERCE.get(T, ["#888"]); var st := 1.6 if T == "abiti" else (4.0 if T == "scarpe" else 2.6); var i := 0.0
			while i < L - 2:
				var c: String = C[int(R.n() * C.size())]; var x := 1.2 if long else 1 + i; var y := 1 + i if long else 1.2
				var sz := 1.3 if T == "abiti" else (3.4 if T == "scarpe" else 2.2); var ww := D - 2.4 if long else sz; var hh := sz if long else D - 2.4
				g.fill_style = c
				if T == "scarpe": g.begin_path(); g.ellipse(x + ww / 2, y + hh / 2, ww * .45, hh * .35, 0, 0, 6.283); g.fill()
				else: g.fill_rect(x, y, ww, hh)
				i += st
			g.fill_style = "rgba(255,255,255,.12)"; g.fill_rect(0, 0, 1 if long else w, h if long else 1)
		"stender":
			g.stroke_style = "#8f969e"; g.line_width = 1; g.begin_path(); g.arc(w / 2, h / 2, w / 2 - 1, 0, 6.283); g.stroke(); var R := Rnd.new(o.get("seed", 7)); var C := ["#2c5aa0", "#b8312f", "#f2f0ea", "#1d1d1f", "#7a8a4a", "#d98a3a"]; var a := 0.0
			while a < 6.28: g.fill_style = C[int(R.n() * C.size())]; g.save(); g.translate(w / 2 + cos(a) * (w / 2 - 1), h / 2 + sin(a) * (w / 2 - 1)); g.rotate(a); g.fill_rect(-1.6, -.6, 3.2, 1.2); g.restore(); a += .35
		"manichino": m_disc(g, w / 2, h / 2, w / 2, o.get("col", "#b8312f")); m_disc(g, w / 2, h / 2, w * .2, "#e8dcc8")
		"camerino":
			m_box(g, 0, 0, w, h, "#d9d2c3", 1); g.fill_style = "#7a1f3a"; g.fill_rect(0, h - 3, w, 3); var i := 1.0
			while i < w: g.fill_style = "rgba(0,0,0,.18)"; g.fill_rect(i, h - 3, .8, 3); i += 2.5
			g.fill_style = "rgba(255,255,255,.4)"; g.fill_rect(2, 2, w - 4, 1.5)
		"tavoloScarpe":
			m_box(g, 0, 0, w, h, "#e8e4da", 1.5); var R := Rnd.new(o.get("seed", 9)); var C := ["#f2f0ea", "#1d1d1f", "#c0392b", "#2c5aa0", "#d9a441"]
			for i in floori(w / 7):
				g.fill_style = C[int(R.n() * C.size())]
				for dy in [-1.7, 1.7]: g.begin_path(); g.ellipse(4 + i * 7, h / 2 + dy, 2.8, 1.4, 0, 0, 6.283); g.fill()
		"pouf": m_disc(g, w / 2, h / 2, w / 2, "#6b4a33")
		"specchio": m_box(g, 0, 0, w, h, "#c9b98e", 1); g.fill_style = "rgba(190,215,230,.85)"; g.fill_rect(1.2, 1.2, w - 2.4, h - 2.4); g.fill_style = "rgba(255,255,255,.6)"; g.fill_rect(2, 2, minf(w, h) * .3, 1)
		"cassa":
			m_box(g, 0, 0, w, h, o.get("legno", "#6b4a33"), 1.5); g.fill_style = o.get("piano", "#d9d2c3"); rrc_g(g, 1.2, 1.2, w - 2.4, h - 2.4, 1)
			g.save(); g.translate(w * .7, h / 2); m_box(g, -3.5, -2.5, 7, 5, "#2b2b2e", 1); g.fill_style = "#7be38f"; g.fill_rect(-2.5, -1.6, 5, 1.2); g.restore()
		"vetrinaBanco":
			m_box(g, 0, 0, w, h, o.get("legno", "#4a3020"), 1.5); g.fill_style = "rgba(170,215,235,.55)"; rrc_g(g, 1.5, 1.5, w - 3, h - 3, 1); g.fill_style = "rgba(255,255,255,.5)"; g.fill_rect(2.5, 2.5, w - 5, .7)
			var R := Rnd.new(o.get("seed", 11)); var me: String = o.get("merce", "")
			if me == "pane":
				for i in ceili(w / 5): g.fill_style = ["#d9a441", "#c98a3a", "#e8c17a"][int(R.n() * 3)]; g.begin_path(); g.ellipse(4 + i * 5, h / 2, 2, 1.3, R.n(), 0, 6.283); g.fill()
			elif me == "armeria":  # scatole e accessori, niente armi in vista
				for i in ceili(w / 9): g.fill_style = "#3a3d42"; g.fill_rect(4 + i * 9, h / 2 - 1.5, 6, 3); g.fill_style = "#c9a574"; g.fill_rect(4 + i * 9, h / 2 - .5, 2, 1)
			else:
				for i in ceili(w / 6): g.fill_style = ["#f2f0ea", "#d9a441", "#2c5aa0", "#c0392b"][int(R.n() * 4)]; g.fill_rect(3 + i * 6, h / 2 - 1.2, 3.5, 2.4)
		"rastrelliera":  # chiusa a chiave
			m_box(g, 0, 0, w, h, "#3a3d42", 1); g.fill_style = "#24262a"; rrc_g(g, 1.2, 1.2, w - 2.4, h - 2.4, .8); g.stroke_style = "#8f969e"; g.line_width = .6; var long := h > w; var i := 2.0
			while i < (h if long else w) - 1:
				g.begin_path()
				if long: g.move_to(1.5, i); g.line_to(w - 1.5, i)
				else: g.move_to(i, 1.5); g.line_to(i, h - 1.5)
				g.stroke(); i += 2.5
			g.fill_style = "#d9a441"; g.fill_rect(w / 2 - 1.2, h / 2 - 1, 2.4, 2)
		"scrivania":
			m_box(g, 0, 0, w, h, o.get("legno", "#6b4a33"), 1.5); g.fill_style = "rgba(255,255,255,.08)"; g.fill_rect(1, 1, w - 2, h - 2)
			if o.get("pc"): g.save(); g.translate(w * .35, h * .35); m_box(g, -4, -1.2, 8, 2.4, "#2b2b2e", .5); g.fill_style = "#3a3d42"; g.fill_rect(-4.5, 2.2, 9, 3); g.restore()
			if o.get("catalogo"): g.fill_style = "#4a2a3a"; g.fill_rect(w * .55, h * .3, 6, 4.5); g.fill_style = "#d9c9a8"; g.fill_rect(w * .55 + .6, h * .3 + .6, 4.8, 3.3)
			if o.get("lampada"): m_disc(g, w - 4, 4, 2.2, "#d9a441")
			g.fill_style = "#f4f1ea"; g.fill_rect(w * .15, h * .55, 5, 3.5)
		"poltrona":
			var c: Variant = o.get("col", "#6b2a2a"); m_box(g, 0, 0, w, h, c, 3); g.fill_style = Ctx.shade(c, .15); rrc_g(g, 2.2, 2.2, w - 4.4, h - 4.4, 2); g.fill_style = Ctx.shade(c, -.25); g.fill_rect(0, 0, w, 2.2)
		"divano":
			var c: Variant = o.get("col", "#4a3a5a"); m_box(g, 0, 0, w, h, c, 3); g.fill_style = Ctx.shade(c, .12)
			for i in 3: rrc_g(g, 2 + i * (w - 4) / 3, 3, (w - 4) / 3 - 1, h - 5, 1.5)
			g.fill_style = Ctx.shade(c, -.25); g.fill_rect(0, 0, w, 2.6)
		"tavolino":
			m_box(g, 0, 0, w, h, o.get("col", "#5a4030"), 1.5)
			if o.get("fiori"):
				m_disc(g, w / 2, h / 2, 2.4, "#f4f1ea"); var a := 0.0
				while a < 6.28: m_disc(g, w / 2 + cos(a) * 1.6, h / 2 + sin(a) * 1.6, 1, ["#f2d1dc", "#ffffff", "#e8c3e8"][int(a * 2) % 3]); a += 1.05
		"vasoFiori":
			m_disc(g, w / 2, h / 2, w / 2, "#c9b98e"); var C: Array = o.get("colori", ["#f4f1ea", "#f2d1dc", "#e8c3e8", "#fbe3a1"]); var a := 0.0
			while a < 6.28: m_disc(g, w / 2 + cos(a) * w * .25, h / 2 + sin(a) * w * .25, w * .16, C[int(a * 3) % C.size()]); a += .7
			m_disc(g, w / 2, h / 2, w * .15, "#6f8a3a")
		"pianta":
			m_disc(g, w / 2, h / 2, w * .3, "#8a5a3a"); var C := ["#2f5a2a", "#3f7a34", "#4f8f3c", "#2a4a24"]; var a := 0.0
			while a < 6.28: g.save(); g.translate(w / 2, h / 2); g.rotate(a); g.fill_style = C[int(a * 5) % 4]; g.begin_path(); g.ellipse(w * .28, 0, w * .26, w * .1, 0, 0, 6.283); g.fill(); g.restore(); a += .6
		"tappeto":
			g.fill_style = o.get("col", "#7a2a2a"); rrc_g(g, 0, 0, w, h, 1); g.stroke_style = o.get("bordo", "#d9b46a"); g.line_width = 1.2; g.stroke_rect(2.5, 2.5, w - 5, h - 5); g.stroke_style = "rgba(255,255,255,.15)"; g.line_width = .6; g.stroke_rect(5, 5, w - 10, h - 10)
		"sportello":
			m_box(g, 0, 0, w, h, "#c9c2b4", 1); g.fill_style = "#e8e4da"; rrc_g(g, 1, 1, w - 2, h - 2, 1); var n := maxi(2, floori(w / 26))
			for i in n + 1: g.fill_style = "rgba(160,200,220,.7)"; g.fill_rect(i * (w / n) - .8, -2.5, 1.6, h * .45)
			for i in n: g.fill_style = "rgba(170,215,235,.45)"; g.fill_rect(i * (w / n) + 1.5, -2.5, w / n - 3, 2)
		"eliminacode": m_box(g, 0, 0, w, h, "#c0392b", 1); g.fill_style = "#f4f1ea"; g.fill_rect(1.5, 1.5, w - 3, 2)
		"schedario":
			m_box(g, 0, 0, w, h, "#8f969e", 1); g.stroke_style = "rgba(0,0,0,.35)"; g.line_width = .5; var long := h > w; var i := 4.0
			while i < (h if long else w):
				g.begin_path()
				if long: g.move_to(1, i); g.line_to(w - 1, i)
				else: g.move_to(i, 1); g.line_to(i, h - 1)
				g.stroke(); i += 5
		"scatole":
			var R := Rnd.new(o.get("seed", 13)); var i := 0.0
			while i < w:
				var j := 0.0
				while j < h:
					if R.n() < .8: m_box(g, i + .5, j + .5, 7, 7, ["#c9a574", "#a8845a", "#d9c09a"][int(R.n() * 3)], .5)
					j += 8
				i += 8
		"wc": m_box(g, 0, 0, w, h * .35, "#eef0f2", 1); g.fill_style = "#f4f6f7"; g.begin_path(); g.ellipse(w / 2, h * .62, w * .4, h * .36, 0, 0, 6.283); g.fill(); g.stroke_style = "rgba(0,0,0,.25)"; g.line_width = .5; g.stroke()
		"gondola": mob(g, "scaffale", w, h, {merce = o.get("merce", "alimentari"), seed = o.get("seed", 5), legno = "#c9ccd2"})
		"lavatesta": m_box(g, 0, 0, w, h, "#2b2b2e", 2); g.fill_style = "#eef0f2"; g.begin_path(); g.ellipse(w / 2, h * .35, w * .32, h * .22, 0, 0, 6.283); g.fill()
		"quadro":
			m_box(g, 0, 0, w, h, "#7a5a3a", .5); var R := Rnd.new(o.get("seed", 17)); g.fill_style = ["#6f8aa8", "#8aa86f", "#c9a574", "#a86f6f"][int(R.n() * 4)]; g.fill_rect(1.2, 1.2, w - 2.4, h - 2.4)
			g.fill_style = "rgba(255,255,255,.25)"; g.fill_rect(1.2, 1.2, w - 2.4, (h - 2.4) * .4)
		"insegna":
			m_box(g, 0, 0, w, h, o.get("col", "#2b2b2e"), 1); g.fill_style = o.get("testo", "#f2b632"); g.font("800 %spx Rubik, sans-serif" % minf(h * .7, 6)); g.text_align = 1; g.text_baseline = 1; g.fill_text(o.get("l", ""), w / 2, h / 2 + .3)
		"croce":  # croce verde della farmacia, accesa
			var gr := Ctx.radial(w / 2, h / 2, 0, w / 2, h / 2, w * .8); gr.add_color_stop(0, "rgba(80,230,120,.45)"); gr.add_color_stop(1, "rgba(80,230,120,0)"); g.fill_style = gr; g.fill_rect(-w * .3, -h * .3, w * 1.6, h * 1.6)
			var t := w * .32; g.fill_style = "#1f7a3a"; g.fill_rect(w / 2 - t / 2 - .6, -.6, t + 1.2, h + 1.2); g.fill_rect(-.6, h / 2 - t / 2 - .6, w + 1.2, t + 1.2); g.fill_style = "#4ee07a"; g.fill_rect(w / 2 - t / 2, 0, t, h); g.fill_rect(0, h / 2 - t / 2, w, t)
			g.fill_style = "rgba(255,255,255,.55)"; g.fill_rect(w / 2 - t / 2 + .6, .6, t * .35, h - 1.2)
		"espositore":  # espositore girevole con le scatole
			m_disc(g, w / 2, h / 2, w / 2, "#e8ecef"); var R := Rnd.new(o.get("seed", 21)); var C := ["#f4f6f7", "#2f9e57", "#d9eef2", "#e8473b", "#f2b632", "#6fa8dc"]; var a := 0.0
			while a < 6.28: g.fill_style = C[int(R.n() * C.size())]; g.save(); g.translate(w / 2 + cos(a) * w * .33, h / 2 + sin(a) * w * .33); g.rotate(a); g.fill_rect(-1.6, -1.2, 3.2, 2.4); g.restore(); a += .52
			m_disc(g, w / 2, h / 2, w * .14, "#8f969e")
		"bersaglio":
			m_box(g, 0, 0, w, h, "#e8e4da", .5); var r := w * .42; var i := 0
			while r > .5: g.fill_style = "#f4f1ea" if i % 2 else "#1d1d1f"; g.circle(w / 2, h / 2, r); r -= w * .1; i += 1
		_: return mob_extra(g, k, w, h, o)
	return true
## mobili aggiunti dai moduli dopo (stazione...)
func mob_extra(_g: Ctx, _k: String, _w: float, _h: float, _o: Dictionary) -> bool: return false

# ------------------------------------------------------------------ pavimenti
func paint_floor(g: Ctx, type: String, w: float, h: float, R: Rnd) -> void:
	g.save(); var base: String = {graniglia = "#d8cfbf", cementine = "#e5ddcc", piastrelle = "#e8e6e1", parquet = "#a87a4f", cotto = "#b8664a", linoleum = "#c9cfc6"}.get(type, "#ddd")
	var P := 14.0; g.fill_style = base; g.fill_rect(-P, -P, w + 2 * P, h + 2 * P)
	match type:
		"graniglia":
			var C := ["rgba(80,70,60,.35)", "rgba(255,255,255,.5)", "rgba(160,110,80,.35)", "rgba(60,80,90,.3)"]
			for i in int((w * h) / 5): g.fill_style = C[int(R.n() * 4)]; g.fill_rect(R.n() * w, R.n() * h, .6 + R.n() * .9, .6 + R.n() * .9)
			g.stroke_style = "rgba(0,0,0,.07)"; g.line_width = .4; var x := 0.0
			while x < w: g.begin_path(); g.move_to(x, 0); g.line_to(x, h); g.stroke(); x += 20
			var y := 0.0
			while y < h: g.begin_path(); g.move_to(0, y); g.line_to(w, y); g.stroke(); y += 20
			g.stroke_style = "rgba(120,60,40,.35)"; g.line_width = 2.5; g.stroke_rect(10, 10, w - 20, h - 20)
		"cementine":
			var T := 12.0; var c1: String = ["#6a8aa0", "#a0523a", "#5a7a5a", "#3a4a6a"][int(R.n() * 4)]; var c2: String = ["#e0c070", "#d9d2c3", "#c08060"][int(R.n() * 3)]; var x := 0.0
			while x < w:
				var y := 0.0
				while y < h:
					g.fill_style = "#ece5d4" if fmod((x + y) / T, 2) else "#e2d9c6"; g.fill_rect(x, y, T, T); g.global_alpha = .55; g.fill_style = c1
					g.begin_path(); g.move_to(x + T / 2, y + 1.5); g.line_to(x + T - 1.5, y + T / 2); g.line_to(x + T / 2, y + T - 1.5); g.line_to(x + 1.5, y + T / 2); g.close_path(); g.fill()
					g.fill_style = c2; g.circle(x + T / 2, y + T / 2, 1.8); g.fill_style = c1
					for cc in [[x, y], [x + T, y], [x, y + T], [x + T, y + T]]: g.circle(cc[0], cc[1], 1.6)
					g.global_alpha = 1; y += T
				x += T
			g.stroke_style = "rgba(0,0,0,.12)"; g.line_width = .3; x = 0.0
			while x < w: g.begin_path(); g.move_to(x, 0); g.line_to(x, h); g.stroke(); x += T
			var y := 0.0
			while y < h: g.begin_path(); g.move_to(0, y); g.line_to(w, y); g.stroke(); y += T
		"piastrelle":
			var T := 10.0; var x := 0.0
			while x < w:
				var y := 0.0
				while y < h: g.fill_style = Color(0, 0, 0, .02 + R.n() * .04); g.fill_rect(x, y, T, T); y += T
				x += T
			g.stroke_style = "rgba(120,115,105,.45)"; g.line_width = .5; x = 0.0
			while x < w: g.begin_path(); g.move_to(x, 0); g.line_to(x, h); g.stroke(); x += T
			var y := 0.0
			while y < h: g.begin_path(); g.move_to(0, y); g.line_to(w, y); g.stroke(); y += T
		"parquet":
			var pw := 4.2; var y := 0.0; var i := 0
			while y < h:
				var x := -fmod(i * 13, 30)
				while x < w:
					var L := 18 + R.n() * 22; g.fill_style = Ctx.shade(base, (R.n() - .5) * .22); g.fill_rect(x, y, L, pw); g.fill_style = "rgba(0,0,0,.25)"; g.fill_rect(x, y, .4, pw)
					g.fill_style = "rgba(60,30,10,.12)"; g.fill_rect(x + 3, y + pw * .4, L - 6, .35); x += L
				g.fill_style = "rgba(0,0,0,.2)"; g.fill_rect(0, y, w, .35); y += pw; i += 1
		"cotto":
			var T := 12.0; var y := 0.0; var j := 0
			while y < h:
				var x := -(j % 2) * T / 2
				while x < w: g.fill_style = Ctx.shade(base, (R.n() - .5) * .25); g.fill_rect(x + .4, y + .4, T - .8, T / 2 - .8); x += T
				y += T / 2; j += 1
		"linoleum":
			for i in int((w * h) / 30): g.fill_style = "rgba(255,255,255,.18)" if R.n() < .5 else "rgba(0,0,0,.06)"; g.fill_rect(R.n() * w, R.n() * h, 1.2, 1.2)
			g.stroke_style = "rgba(0,0,0,.08)"; g.line_width = .6; var x := 0.0
			while x < w: g.begin_path(); g.move_to(x, 0); g.line_to(x, h); g.stroke(); x += 36
	g.restore()

# ------------------------------------------------------------------ generatore
func gen_interior1(p: Dictionary, old: Dictionary, salt: int) -> Dictionary:
	var seed: int = absi(_i32(int(p.x) * 73856093) ^ _i32(int(p.y) * 19349663)) % 100000 + 1 + salt * 7919
	var R := Rnd.new(seed); var K := gen_kind(p); var pl := gen_plan(p, R)
	var I := {name = old.get("name", p.n), kind = K, gen = 1, w = pl.w, h = pl.h, poly = pl.Q, polyF = _flatv(pl.Q), floors = [], walls = [], solids = [], chairs = [], npcs = [], svc = [], stairs = [], items = [], rooms = [], lights = [], talk = old.get("talk"), party = old.get("party"), sign = null if K == "farmacia" else old.get("sign")}
	I.door = {x = pl.doorX, w = IDOOR}; I.spawn = [pl.doorX, I.h - 20]
	var legno: String = _pk(R, ["#6b4a33", "#8a6a48", "#4a3020", "#7a5236", "#5a3d2a", "#9a7552"]); I.pareti = ["#ece4d2", "#e8dcc6", "#efe9dc", "#e2d6c0", "#e9e0cf"][int(R.n() * 5)]
	# finestre: lati che danno sulla strada, più la vetrina accanto alla porta
	var Q: Array = pl.Q; var n := Q.size(); I.win = []
	for i in n:
		var a: Vector2 = Q[i]; var b: Vector2 = Q[(i + 1) % n]; var L := a.distance_to(b)
		if L < 26 or pl.cut.call(a, b): continue
		var mx := (a.x + b.x) / 2; var my := (a.y + b.y) / 2; var nx := (b.y - a.y) / L; var ny := -(a.x - b.x) / L
		if _in(I, mx + nx * 4, my + ny * 4): nx = -nx; ny = -ny
		var door := absf(my - I.h) < 1 and absf(ny - 1) < .05; var wpt: Vector2 = pl.to_world.call(mx + nx * 50, my + ny * 50)
		if door or on_road_at(wpt.x, wpt.y): I.win.append({a = a, b = b, nx = nx, ny = ny, L = L, door = door})
	# ---- zone: davanti (il locale) e, se è profondo, il retro con una o due stanze ----
	var ymin := 1e9
	for q: Vector2 in Q: ymin = minf(ymin, q.y)
	var M := gen_mask(I); var rect := func(ya: float, yb: float, nxx = null): return max_rect_m(M, ya, yb, nxx)
	var depth: float = I.h - ymin; var PL = PIANTE.get(p.n); var wy = null
	if (not PL and depth >= 175 and K != "ufficio") or depth >= 230:
		wy = roundf(ymin + clamp_(depth * .3, 58, 95)); var fr = rect.call(wy + IWALL + 3, I.h, pl.doorX)
		if fr and rect.call(ymin, wy - IWALL):
			var gapX := clamp_(fr.x0 + 16 if R.n() < .5 else fr.x1 - 16, fr.x0 + 12, fr.x1 - 12); I.walls.append([0, wy - 3, gapX - 13, 6]); I.walls.append([gapX + 13, wy - 3, I.w - gapX - 13, 6])
			var br = rect.call(ymin, wy - IWALL); var backs: Array = {bar = ["Magazzino", "Bagno"], ristorante = ["Cucina", "Bagno"], funebre = ["Ufficio", "Bagno"], armeria = ["Retro", "Bagno"]}.get(K, ["Magazzino", "Bagno"])
			if br and br.x1 - br.x0 > 110:
				var lft: bool = gapX < (br.x0 + br.x1) / 2; var vx := roundf(br.x1 - 38 if lft else br.x0 + 38); I.walls.append([vx - 3, ymin - 4, 6, wy - ymin - 20])
				var big := {x0 = br.x0, x1 = vx - 6, y0 = br.y0, y1 = br.y1} if lft else {x0 = vx + 6, x1 = br.x1, y0 = br.y0, y1 = br.y1}
				var small := {x0 = vx + 6, x1 = br.x1, y0 = br.y0, y1 = br.y1} if lft else {x0 = br.x0, x1 = vx - 6, y0 = br.y0, y1 = br.y1}
				I.rooms.append({n = backs[0], r = big}); I.rooms.append({n = backs[1], r = small})
			elif br: I.rooms.append({n = backs[0], r = br})
		else: wy = null
	var y_from: float = wy + IWALL + 3 if wy != null else ymin
	var F = rect.call(y_from, I.h, pl.doorX)
	if not F: F = rect.call(y_from, I.h)
	if not F: F = {x0 = IWALL + 4, x1 = I.w - IWALL - 4, y0 = (wy if wy != null else ymin) + 12, y1 = I.h - 12}
	I.front = F
	# ---- arredo ----
	var items: Array = I.items; var dx: float = pl.doorX
	var corr := func(x: float, y: float, w: float, h: float) -> bool: return x < dx + IDOOR / 2 + 10 and x + w > dx - IDOOR / 2 - 10 and y + h > I.h - 46
	var hit := func(x: float, y: float, w: float, h: float) -> bool:
		for o in items:
			if not o.get("nob") and x < o.x + o.w + 3 and x + w + 3 > o.x and y < o.y + o.h + 3 and y + h + 3 > o.y: return true
		return false
	var add := func(k: String, x: float, y: float, w: float, h: float, o := {}):
		if not gen_inside(I, x, y, w, h) or (not o.get("force") and (corr.call(x, y, w, h) or (not o.get("nob") and hit.call(x, y, w, h)))): return null
		var it := {k = k, x = x, y = y, w = w, h = h, seed = int(R.n() * 1e4), legno = legno}
		for kk in o:
			if o[kk] != null: it[kk] = o[kk]  # come o.col || '#...' nel web: i valori vuoti lasciano quello di base
		items.append(it)
		if not o.get("nob"): I.solids.append({r = [x, y, w, h], k = "gen"})
		return it
	var staff := func(x: float, y: float, a: float, o := {}) -> Dictionary:
		var nn := {x = x, y = y, a = a, look = bartender()}; nn.merge(o, true); I.npcs.append(nn); return nn
	var seat := func(x: float, y: float, a: float, act := "beve") -> void:
		if R.n() < .3: I.npcs.append({x = x, y = y, a = a, look = bartender(), seated = true, act = act, ph = R.n() * 6})
	var usedS := {}
	var svc_at := func(x: float, y: float, i: int) -> void:
		var os: Array = old.get("svc", [])
		if i < os.size(): usedS[i] = 1; var s: Dictionary = os[i].duplicate(); s.x = x; s.y = y; I.svc.append(s)
	var tables := func(x0: float, y0: float, x1: float, y1: float, o: Dictionary) -> void:
		var sp: float = o.get("sp", 34); var nT := 0; var y := y0 + sp / 2
		while y < y1 - 10:
			var x := x0 + sp / 2
			while x < x1 - 8:
				if nT >= o.get("max", 7): return
				var s: float = o.get("s", 16.0 if o.get("tondo") else 20.0); var tx := x - s / 2; var ty := y - s / 2
				if add.call("tavolo", tx, ty, s, s, {tondo = o.get("tondo", false), apparecchiato = o.get("app", false), quadri = o.get("quadri", false), col = o.get("col"), tazze = not o.get("app") and R.n() < .6, tovaglia = o.get("tovaglia")}):
					for c in [[tx - 6, y, 0.0], [tx + s + 6, y, PI], [x, ty - 6, PI / 2], [x, ty + s + 6, -PI / 2]].slice(0, o.get("posti", 2)):
						add.call("sedia", c[0] - 3.6, c[1] - 3.6, 7.2, 7.2, {a = c[2], col = o.get("sedia", Ctx.shade(legno, .1)), nob = true}); seat.call(c[0], c[1], c[2])
					nT += 1; I.lights.append([x, y, 26])
				x += sp
			y += sp
	var wall_shelves := func(merce: String, d: float, sides: Array) -> void:
		for s in sides:
			if s == "L": add.call("scaffale", F.x0 - 2, F.y0 + 4, d, maxf(20, F.y1 - F.y0 - 52), {merce = merce})
			if s == "R": add.call("scaffale", F.x1 - d + 2, F.y0 + 4, d, maxf(20, F.y1 - F.y0 - 52), {merce = merce})
			if s == "T": add.call("scaffale", F.x0 + d + 4, F.y0 - 2, F.x1 - F.x0 - 2 * d - 8, d, {merce = merce})
	var fw: float = F.x1 - F.x0; var fh: float = F.y1 - F.y0; var left := R.n() < .5; var floor := "piastrelle"
	if K == "bar":
		floor = "graniglia" if R.n() < .45 else ("piastrelle" if R.n() < .5 else "cementine"); var cx: float = F.x0 if left else F.x1 - 8; var bl := minf(fh * .62, 110)
		add.call("bottiglie", cx, F.y0 + 4, 8, bl, {force = true}); var kx: float = F.x0 + 26 if left else F.x1 - 38
		add.call("bancone", kx, F.y0 + 8, 12, bl - 8, {force = true, spina = true, piano = _pk(R, ["#e9e4da", "#d9d2c3", "#2b2b2e"])})
		staff.call(F.x0 + 16 if left else F.x1 - 16, F.y0 + bl * .45, 0.0 if left else PI, {act = "asciuga", ph = R.n() * 6}); svc_at.call(kx + 22 if left else kx - 10, F.y0 + bl * .45, 0)
		var y: float = F.y0 + 16
		while y < F.y0 + bl - 8: add.call("sgabello", kx + 15 if left else kx - 9, y - 3, 6, 6, {nob = true}); y += 15
		add.call("frigoGelati", kx - 6, F.y0 + bl + 4, 24, 13)
		var tx0 := kx + 36 if left else 0.0; var tx1: float = I.w if left else kx - 26; tables.call(tx0, y_from, tx1, I.h - 10, {tondo = R.n() < .6, posti = 2})
		if R.n() < .5: add.call("slot", F.x1 - 14 if left else F.x0 + 2, F.y1 - 60, 12, 16)
		else: add.call("balilla", (tx0 + tx1) / 2 - 16, F.y1 - 62, 32, 18)
		svc_at.call(kx + 22 if left else kx - 10, F.y0 + bl - 4, 1); I.lights.append([kx + 6, F.y0 + bl * .3, 34]); I.lights.append([kx + 6, F.y0 + bl * .7, 34])
	elif K == "ristorante":
		floor = "cotto" if R.n() < .5 else "graniglia"; var q := R.n() < .5
		var pst := 4 if R.n() < .5 else 2; var tov: String = "#f4f1ea" if q else _pk(R, ["#f4f1ea", "#efe0c8"])
		tables.call(F.x0, F.y0, F.x1, F.y1 - 12, {app = true, quadri = q, posti = pst, sp = 36, s = 20, tovaglia = tov})
		add.call("cassa", F.x0 if left else F.x1 - 30, F.y1 - 34, 30, 12, {force = true}); staff.call(F.x0 + 15 if left else F.x1 - 15, F.y1 - 44, PI / 2)
		svc_at.call(F.x0 + 15 if left else F.x1 - 15, F.y1 - 16, 0); svc_at.call(F.x0 + 40 if left else F.x1 - 40, F.y1 - 16, 1)
		I.npcs.append(walker_g([[F.x0 + 20, F.y0 + 20], [F.x1 - 20, F.y0 + 20], [F.x1 - 20, F.y1 - 50], [F.x0 + 20, F.y1 - 50]]))
	elif K == "funebre":  # sobrio e rispettoso: scrivania, sala d'attesa, fiori e piante, luci calde. Niente bare in vista
		floor = "parquet"; var dl: bool = dx < (F.x0 + F.x1) / 2; var dy: float = F.y0 + 20; var ddx: float = F.x1 - 52 if dl else F.x0 + 6
		add.call("tappeto", ddx - 6, dy - 6, 58, 46, {nob = true, col = "#5a3a3a", bordo = "#c9a574"}); add.call("scrivania", ddx, dy, 44, 18, {catalogo = true, lampada = true, legno = "#4a3020"})
		var lk := bartender(); lk.shirtHex = "#2b2b30"; lk.top = "giubbotto"; staff.call(ddx + 22, dy - 7, PI / 2, {look = lk})
		for sx in [10, 30]: add.call("sedia", ddx + sx - 4, dy + 24, 8, 8, {a = -PI / 2, col = "#5a3d2a"})
		var wx: float = F.x0 + 2 if dl else F.x1 - 18
		for k in 3: add.call("poltrona", wx, dy - 8 + k * 20, 16, 16, {col = "#7a5040"})
		add.call("tavolino", wx + 19 if dl else wx - 15, dy + 14, 12, 12, {fiori = true})
		add.call("vasoFiori", F.x1 - 14 if dl else F.x0, F.y1 - 48, 13, 13, {colori = ["#f4f1ea", "#ffffff", "#e8e0f0"]}); add.call("pianta", F.x0 if dl else F.x1 - 14, F.y1 - 30, 13, 13); add.call("quadro", ddx + 12, F.y0 - 6, 20, 4, {nob = true})
		add.call("vasoFiori", ddx + 46, dy + 2, 12, 12, {colori = ["#f4f1ea", "#fbe3a1"]})
		I.lights.append([ddx + 22, dy + 8, 40]); I.lights.append([wx + 8, dy + 30, 30]); I.calm = 1; I.talk = [["narr", "Un ambiente silenzioso e ordinato: luci calde, fiori freschi, poltrone per chi aspetta. Qui si parla piano."]]
	elif K == "ufficio":
		floor = "linoleum"; var sy: float = F.y0 + maxf(30, fh * .42); var sw := minf(fw - 30, 150); var sx: float = (F.x0 + F.x1) / 2 - sw / 2; add.call("sportello", sx, sy, sw, 12, {force = true})
		var nS := maxi(2, floori(sw / 26))
		for i in nS: var lk := bartender(); lk.shirtHex = _pk(R, ["#f2f0ea", "#c9d3e6", "#2c3e66"]); staff.call(sx + (i + .5) * sw / nS, sy - 9, PI / 2, {look = lk})
		for i in nS: add.call("scrivania", sx + (i + .5) * sw / nS - 11, F.y0 + 2, 22, 12, {pc = true})
		add.call("schedario", F.x0, F.y0, 10, minf(60, sy - F.y0 - 14))
		for r in 2:
			for c in floori((fw - 60) / 12): add.call("sedia", F.x0 + 30 + c * 12, F.y1 - 70 + r * 16, 8, 8, {a = -PI / 2, col = "#3a4a6a", nob = false})
		add.call("eliminacode", dx + IDOOR / 2 + 14, F.y1 - 48, 8, 10, {force = true}); add.call("pianta", F.x1 - 16, F.y1 - 50, 14, 14); I.lights.append([sx + sw / 2, sy, 60])
		for i in 2:
			if R.n() < .7: I.npcs.append({x = F.x0 + 34 + i * 24, y = F.y1 - 66, a = -PI / 2, look = bartender(), seated = true})
		I.talk = [["narr", "Si prende il numero all'ingresso e si aspetta il proprio turno."]]
	elif K == "armeria":
		floor = "cementine" if R.n() < .5 else "graniglia"; var vy: float = F.y0 + maxf(26, fh * .4); var vw := minf(fw - 36, 120); add.call("vetrinaBanco", (F.x0 + F.x1) / 2 - vw / 2, vy, vw, 14, {merce = "armeria", force = true})
		staff.call((F.x0 + F.x1) / 2, vy - 10, PI / 2); svc_at.call((F.x0 + F.x1) / 2, vy + 24, 0); add.call("rastrelliera", F.x0 + 10, F.y0 - 2, fw - 20, 10, {force = true}); add.call("rastrelliera", F.x0 - 2, F.y0 + 14, 10, fh * .5); add.call("rastrelliera", F.x1 - 8, F.y0 + 14, 10, fh * .5)
		add.call("scaffale", F.x0 - 2, F.y1 - 70, 10, 40, {merce = "scatole"}); add.call("bersaglio", F.x1 - 16, F.y1 - 60, 12, 12, {nob = true}); add.call("insegna", (F.x0 + F.x1) / 2 - 24, F.y0 + 16, 48, 8, {l = "ARMERIA", nob = true})
		I.talk = old.get("talk"); I.lights.append([(F.x0 + F.x1) / 2, vy, 40])
	else:  # negozi: merce del tipo giusto sugli scaffali lungo i muri, al centro esposizione, cassa vicino alla porta
		var T: String = {abiti = "abiti", scarpe = "scarpe", market = "alimentari", forno = "pane", farmacia = "farmaci", tabacchi = "riviste", ferramenta = "metallo", fioraio = "fiori", parrucchiere = "scatole", negozio = "libri" if _re("(?i)libr|book", p.n) else "scatole"}.get(K, "scatole")
		var fl := {abiti = "parquet" if R.n() < .5 else "graniglia", scarpe = "parquet", market = "linoleum", forno = "cementine", farmacia = "piastrelle", tabacchi = "graniglia", ferramenta = "linoleum", fioraio = "cotto", parrucchiere = "piastrelle"}
		floor = fl[K] if fl.has(K) else ("graniglia" if R.n() < .5 else "cementine")
		if K == "parrucchiere":
			var y: float = F.y0 + 6
			while y < F.y1 - 60:
				add.call("specchio", F.x0 - 2 if left else F.x1 - 4, y, 6, 20, {force = true}); add.call("poltrona", F.x0 + 8 if left else F.x1 - 24, y + 2, 16, 16, {col = "#2b2b2e"})
				if R.n() < .6: I.npcs.append({x = F.x0 + 16 if left else F.x1 - 16, y = y + 10, a = PI if left else 0.0, look = bartender(), seated = true})
				y += 26
			add.call("lavatesta", F.x1 - 22 if left else F.x0 + 2, F.y0 + 2, 20, 24); staff.call(F.x0 + 34 if left else F.x1 - 34, F.y0 + 20, PI if left else 0.0)
		else: wall_shelves.call(T, 12.0 if K == "market" else 10.0, ["L", "R", "T"] if fh > 90 else ["L", "R"])
		var cX0: float = F.x0 + 20; var cX1: float = F.x1 - 20; var cY0: float = F.y0 + 22; var cY1: float = F.y1 - 56
		var bancoK := K == "forno" or K == "farmacia" or K == "tabacchi"
		if K == "abiti":
			var y := cY0 + 12
			while y < cY1:
				var x := cX0 + 12
				while x < cX1 - 8: add.call("stender", x - 9, y - 9, 18, 18, {nob = false}); x += 30
				y += 30
			add.call("camerino", F.x1 - 28 if left else F.x0, F.y0 + 2, 28, 24, {force = true})
			for mx in [dx - IDOOR / 2 - 24, dx + IDOOR / 2 + 12]: add.call("manichino", mx, I.h - IWALL - 16, 12, 12, {col = _pk(R, ["#b8312f", "#2c5aa0", "#1d1d1f"]), force = true})
		elif K == "scarpe":
			var y := cY0 + 6
			while y < cY1: add.call("tavoloScarpe", (cX0 + cX1) / 2 - 20, y, 40, 14); y += 28
			add.call("pouf", cX0 + 2, cY1 - 12, 10, 10); add.call("pouf", cX1 - 12, cY1 - 12, 10, 10); add.call("specchio", F.x1 - 4 if left else F.x0 - 2, F.y0 + 30, 6, 22, {force = true})
		elif K == "market":
			var x := cX0 + 6
			while x < cX1 - 10: add.call("gondola", x, cY0, 12, maxf(30, cY1 - cY0 - 10), {merce = "alimentari"}); x += 30
			add.call("frigo", F.x0 + 14, F.y0 - 2, F.x1 - F.x0 - 28, 10, {force = true})
		elif bancoK:
			var vw := minf(fw - 30, 110); add.call("vetrinaBanco", (F.x0 + F.x1) / 2 - vw / 2, F.y0 + 24, vw, 14, {merce = "pane" if K == "forno" else "", force = true}); staff.call((F.x0 + F.x1) / 2, F.y0 + 15, PI / 2)
			if K == "tabacchi": add.call("scaffale", F.x1 - 12, F.y1 - 80, 10, 40, {merce = "riviste"})
			if K == "farmacia":  # la croce verde accesa sopra il banco, l'espositore in mezzo
				add.call("croce", (F.x0 + F.x1) / 2 - 7, F.y0 + 1, 14, 14, {nob = true}); var ex: float = F.x1 - 34 if dx < (F.x0 + F.x1) / 2 else F.x0 + 16
				if not add.call("espositore", ex, F.y1 - 82, 18, 18):
					if not add.call("espositore", ex, F.y0 + 48, 18, 18): add.call("espositore", (F.x0 + F.x1) / 2 - 9, F.y0 + 48, 18, 18)
				I.lights.append([(F.x0 + F.x1) / 2, F.y0 + 8, 30])
		elif K == "fioraio":
			var x := cX0
			while x < cX1: add.call("vasoFiori", x, cY0 + 10, 14, 14); x += 18
			add.call("tavolino", (F.x0 + F.x1) / 2 - 16, cY0 + 40, 32, 16, {fiori = true})
		elif K == "ferramenta":
			var x := cX0 + 6
			while x < cX1 - 10: add.call("scaffale", x, cY0, 12, maxf(30, cY1 - cY0 - 10), {merce = "metallo", legno = "#8f969e"}); x += 30
		elif K == "negozio":
			var y := cY0 + 8
			while y < cY1: add.call("tavolino", (cX0 + cX1) / 2 - 16, y, 32, 16, {col = "#d9d2c3"}); y += 30
		var cassaX: float = F.x0 + 2 if left else F.x1 - 34
		if not bancoK: add.call("cassa", cassaX, F.y1 - 42, 32, 12, {force = true})
		if not (bancoK or K == "parrucchiere"): staff.call(cassaX + 16, F.y1 - 50, PI / 2)
		svc_at.call((F.x0 + F.x1) / 2 if bancoK else cassaX + 16, F.y0 + 50 if bancoK else F.y1 - 20, 0)
		if K != "parrucchiere" and fw > 70: I.npcs.append(walker_g([[F.x0 + 18, F.y0 + 30], [F.x0 + 18, F.y1 - 70], [F.x1 - 18, F.y1 - 70], [F.x1 - 18, F.y0 + 30]], "scaffali"))
		I.lights.append([(F.x0 + F.x1) / 2, (F.y0 + F.y1) / 2, maxf(fw, fh) * .45])
	# piante un po' dappertutto, se c'è posto
	for c in [[F.x0, F.y1 - 30], [F.x1 - 14, F.y1 - 30], [F.x1 - 14, F.y0]]: add.call("pianta", c[0], c[1], 13, 13)
	# il retro: arredo per stanza
	for rm in I.rooms:
		var r: Dictionary = rm.r; var rw: float = r.x1 - r.x0; var rh: float = r.y1 - r.y0
		if rm.n == "Bagno": add.call("wc", r.x0 + 2, r.y0 + 2, 10, 14, {force = true}); add.call("lavello", r.x1 - 14, r.y0 + 2, 12, 9, {force = true})
		elif rm.n == "Cucina":
			add.call("cucina", r.x0 + 2, r.y0 + 2, minf(rw - 4, 46), 12, {force = true}); add.call("lavello", r.x1 - 18, r.y0 + 2, 16, 10, {force = true})
			if rw > 70: add.call("fornoLegna", r.x0 + 4, r.y1 - 30, 30, 26, {force = true})
			add.call("frigo", r.x1 - 14, r.y1 - 26, 12, 22, {force = true}); staff.call(r.x0 + 20, r.y0 + 20, -PI / 2)
		elif rm.n == "Ufficio" or rm.n == "Archivio": add.call("scrivania", r.x0 + 6, r.y0 + 6, 32, 14, {pc = true}); add.call("schedario", r.x1 - 12, r.y0 + 2, 10, minf(40, rh - 6), {force = true})
		else: add.call("scatole", r.x0 + 2, r.y0 + 2, minf(rw - 4, 40), minf(rh - 4, 24), {force = true}); add.call("scaffale", r.x1 - 12, r.y0 + 2, 10, maxf(16, rh - 8), {merce = "scatole", force = true})
	# i mobili che non possono mancare: se la disposizione non li ha messi, si cerca un posto libero nella stanza
	var SZ := {stender = [18, 18], gondola = [12, 30, {merce = "alimentari"}], scaffale = [10, 30, {merce = "scatole"}], cassa = [32, 12], tavoloScarpe = [40, 14], vasoFiori = [14, 14], espositore = [18, 18], poltrona = [16, 16], specchio = [6, 20], scrivania = [30, 14], tavolo = [20, 20]}
	for k in GEN_REQ.get(K, []):
		if not SZ.has(k) or items.any(func(o) -> bool: return o.k == k): continue
		var sz: Array = SZ[k]; var w: float = sz[0]; var h: float = sz[1]; var o: Dictionary = sz[2] if sz.size() > 2 else {}; var ok = null
		for f in [1.0, .7]:
			var y := ymin
			while y < I.h - h * f and not ok:
				var x := 0.0
				while x < I.w - w * f and not ok: ok = add.call(k, x, y, w * f, h * f, o.duplicate()); x += 5
				y += 5
		if ok and k == "cassa" and not I.npcs.any(func(nn) -> bool: return not nn.get("seated")): staff.call(ok.x + w / 2, ok.y - 8, -PI / 2)
	# gli altri servizi del locale (BEVI, lavoretti...) accanto al primo
	if K != "ufficio" and K != "funebre":
		var s0: Dictionary = I.svc[0] if I.svc.size() else {x = (F.x0 + F.x1) / 2, y = F.y1 - 30}; var os: Array = old.get("svc", [])
		for i in os.size():
			if not usedS.has(i): var s: Dictionary = os[i].duplicate(); s.x = s0.x; s.y = s0.y + 22 * I.svc.size(); I.svc.append(s)
	I.floor = floor; I.legno = legno
	# le persone in mezzo ai mobili si spostano dove c'è posto
	for q in I.npcs:
		if q.get("seated") or q.get("route"): continue
		if int_free_on(I, q.x, q.y, 6): continue
		var d := 4.0; var ok := false
		while d < 60 and not ok:
			var a := 0.0
			while a < 6.28 and not ok:
				var x: float = q.x + cos(a) * d; var y: float = q.y + sin(a) * d
				if int_free_on(I, x, y, 6): q.x = x; q.y = y; ok = true
				a += .5
			d += 4
	# i servizi devono stare dove si arriva a piedi dalla porta: se no, sul punto raggiungibile più vicino
	var Rh := gen_reach(I)
	for s in I.svc:
		var bd := 1e9; var bx: float = s.x; var by: float = s.y
		for c: int in Rh.q:
			var x: float = (c % Rh.nx) * Rh.g + Rh.g / 2.0; var y: float = (c / Rh.nx) * Rh.g + Rh.g / 2.0; var dd: float = (x - s.x) ** 2 + (y - s.y) ** 2
			if dd < bd: bd = dd; bx = x; by = y
		if bd > 16 * 16: s.x = bx; s.y = by
	_luce_diffusa(I)
	return I
## 0.29: dove non arriva una lampada, una luce diffusa più tenue
func _luce_diffusa(I: Dictionary) -> void:
	var y := 6.0
	while y < I.h:
		var x := 6.0
		while x < I.w:
			if _in_d(I, x, y, IWALL + 3) and not gen_lit(I, x, y): I.lights.append([x, y, 40, 1])
			x += 12
		y += 12
## prova più disposizioni finché il controllo non trova niente da ridire; se nessuna è perfetta, la migliore
func gen_interior(p: Dictionary, old: Dictionary) -> Dictionary:
	var best := {}
	for s in 8:
		var I := gen_interior1(p, old, s); I.probs = gen_check(I)
		if I.probs.is_empty(): return I
		if best.is_empty() or I.probs.size() < best.probs.size(): best = I
	return best
## int_free per una stanza data, senza toccare INT (il generatore gira in un thread): come g3 + il contorno
func int_free_on(I: Dictionary, x: float, y: float, r: float) -> bool:
	if x - r < 0 or x + r > I.w or y - r < 0: return false
	var d: Dictionary = I.door
	if y + r > I.h and not (x - r > d.x - d.w / 2 and x + r < d.x + d.w / 2): return false
	for s in I.solids:
		var q: Array = s.r
		if x + r > q[0] and x - r < q[0] + q[2] and y + r > q[1] and y - r < q[1] + q[3]: return false
	for w in I.walls:
		if x + r > w[0] and x - r < w[0] + w[2] and y + r > w[1] and y - r < w[1] + w[3]: return false
	for n in I.npcs:
		if not n.get("seated") and Vector2(x - n.x, y - n.y).length() < r + 6: return false
	if not I.has("polyF"): return true
	var RR := r + IWALL
	for k in 9:
		var a := k * .785; var px := x + (cos(a) * RR if k else 0.0); var py := y + (sin(a) * RR if k else 0.0)
		if py > I.h - IWALL - 2 and absf(px - d.x) < d.w / 2 + 2: continue
		if not _in(I, px, py): return false
	return true
## int_safe_spot di g3 per una stanza data (punto libero più vicino da cui si arriva alla porta)
func _safe_spot_on(I: Dictionary, x: float, y: float, r := 10.0) -> Vector2:
	var g := 6; var nx := ceili(I.w / g); var ny := ceili(I.h / g) + 1; var seen := PackedByteArray(); seen.resize(nx * ny); var q: Array[int] = []
	for i in nx:
		if int_free_on(I, i * g + g / 2.0, (ny - 1) * g + g / 2.0, r): seen[(ny - 1) * nx + i] = 1; q.append((ny - 1) * nx + i)
	if q.is_empty(): return Vector2(x, y)
	var best := q[0]; var bd := 1e18; var h := 0
	while h < q.size():
		var c := q[h]; var i := c % nx; var j := c / nx; var cx := i * g + g / 2.0; var cy := j * g + g / 2.0; var dd := (cx - x) ** 2 + (cy - y) ** 2
		if dd < bd: bd = dd; best = c
		for o in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
			var a: int = i + o[0]; var b: int = j + o[1]
			if a < 0 or b < 0 or a >= nx or b >= ny: continue
			var k := b * nx + a
			if not seen[k] and int_free_on(I, a * g + g / 2.0, b * g + g / 2.0, r): seen[k] = 1; q.append(k)
		h += 1
	return Vector2((best % nx) * g + g / 2.0, (best / nx) * g + g / 2.0)
## da dove si arriva a piedi partendo dalla porta (celle da 4 unità); out = si torna fuori dalla porta
func gen_reach(I: Dictionary) -> Dictionary:
	var g := 4; var nx := ceili(I.w / g); var ny := ceili(I.h / g) + 3; var seen := PackedByteArray(); seen.resize(nx * ny); var q: Array[int] = []; var out := false
	var sp := _safe_spot_on(I, I.spawn[0], I.spawn[1]); var c0 := int(sp.y / g) * nx + int(sp.x / g)
	if c0 >= 0 and c0 < nx * ny: q.append(c0); seen[c0] = 1
	var h := 0
	while h < q.size():
		var c := q[h]; var i := c % nx; var j := c / nx; h += 1
		if j * g + g / 2.0 > I.h - IWALL - 4 and absf(i * g + g / 2.0 - I.door.x) < I.door.w / 2: out = true
		for o in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
			var a: int = i + o[0]; var b: int = j + o[1]; var k := b * nx + a
			if a < 0 or b < 0 or a >= nx or b >= ny or seen[k]: continue
			if b * g + g / 2.0 <= I.h and int_free_on(I, a * g + g / 2.0, b * g + g / 2.0, 7): seen[k] = 1; q.append(k)
	return {g = g, nx = nx, q = q, out = out}
static func reach_near(Rh: Dictionary, x: float, y: float, d: float) -> bool:
	var g: int = Rh.g; var nx: int = Rh.nx
	for c: int in Rh.q:
		if ((c % nx) * g + g / 2.0 - x) ** 2 + ((c / nx) * g + g / 2.0 - y) ** 2 <= d * d: return true
	return false
## un punto è illuminato se sta sotto una lampada o nella luce di una finestra
func gen_lit(I: Dictionary, x: float, y: float) -> bool:
	for L in I.lights:
		if (x - L[0]) ** 2 + (y - L[1]) ** 2 < (L[2] * .95) ** 2: return true
	for w in I.win:
		var mx: float = (w.a.x + w.b.x) / 2; var my: float = (w.a.y + w.b.y) / 2
		if seg_d2(x, y, w.a.x, w.a.y, w.b.x, w.b.y) < 40 * 40 and (x - mx) * w.nx + (y - my) * w.ny <= 0: return true
	return false
func gen_check(I: Dictionary) -> Array:
	var P: Array = []; var it: Array = I.get("items", [])
	if not I.has("polyF"): return ["senza contorno"]
	for k in GEN_REQ.get(I.kind, []):
		if not it.any(func(o) -> bool: return o.k == k): P.append("manca " + k)
	for o in it:
		if not gen_inside(I, o.x, o.y, o.w, o.h): P.append("mobile fuori forma (" + o.k + ")"); break
	var Rh := gen_reach(I)
	if not Rh.out: P.append("uscita irraggiungibile")
	var b := 0; var y: float = I.h - 30
	while y < I.h - 4:
		if not int_free_on(I, I.door.x, y, 7): b += 1
		y += 3
	if b: P.append("mobili davanti alla porta")
	var staff: Array = I.npcs.filter(func(n) -> bool: return not n.get("seated"))
	if GEN_REQ.has(I.kind) and staff.is_empty(): P.append("senza personale")
	for n in I.npcs:
		if not _in_d(I, n.x, n.y, 4): P.append("persona fuori forma"); break
	for n in staff:
		if not n.get("route") and not gen_lit(I, n.x, n.y): P.append("personale al buio"); break
	for n in staff:
		if not n.get("route") and not reach_near(Rh, n.x, n.y, 42): P.append("personale irraggiungibile"); break
	for s in I.svc:
		if not reach_near(Rh, s.x, s.y, 8): P.append("servizio irraggiungibile"); break
	var bc: Array = []  # 0.13.3: ciclo, non filter: la lambda nel thread dava ogni tanto "Bad address index"
	for o in it: if GEN_BANCO.has(o.k): bc.append(o)
	if bc.size() and I.kind != "funebre":
		for s in I.svc:
			var d := 1e9
			for o in bc: d = minf(d, Vector2(maxf(maxf(o.x - s.x, 0), s.x - o.x - o.w), maxf(maxf(o.y - s.y, 0), s.y - o.y - o.h)).length())
			if d > 46: P.append("servizio lontano dal banco (" + str(s.get("label", "")) + ")"); break
	for L in I.lights:
		if not _in(I, L[0], L[1]): P.append("luce fuori forma"); break
	var dark := 0; y = 6.0
	while y < I.h:
		var x := 6.0
		while x < I.w:
			if _in_d(I, x, y, IWALL + 3) and not gen_lit(I, x, y): dark += 1
			x += 12
		y += 12
	if dark: P.append("zone buie (" + str(dark) + ")")
	return P
## commesso o cameriere che gira (il commesso si ferma davanti agli scaffali)
func walker_g(route: Array, act := "") -> Dictionary:
	return {x = route[0][0], y = route[0][1], a = 0.0, look = bartender(), route = route, ri = 1, walk = 0.0, wait = 0.0, path = [], act = act}
## piante scritte a mano (data/interni.json)
func planned_interior(p: Dictionary, old: Dictionary, PL: Dictionary) -> Dictionary:
	var R := Rnd.new(7)
	var I := {name = PL.get("nome", old.get("name", p.n)), kind = PL.get("tipo", gen_kind(p)), gen = 1, w = float(PL.w), h = float(PL.h), floors = [], walls = [], solids = [], chairs = [], npcs = [], svc = [], stairs = [], items = [], rooms = [], lights = [],
		talk = old.get("talk"), party = old.get("party"), sign = old.get("sign"), pareti = PL.get("pareti", "#ece4d2"), floor = PL.get("pavimento", "graniglia"), legno = PL.get("legno", "#6b4a33"), win = []}
	for m in PL.get("muri", []): I.walls.append(m.duplicate())
	var poly: Array = []
	for q in PL.get("contorno", [[0, 0], [PL.w, 0], [PL.w, PL.h], [0, PL.h]]): poly.append(Vector2(q[0], q[1]))
	I.poly = poly; I.polyF = _flatv(poly); I.door = {x = float(PL.porta), w = IDOOR}; I.spawn = [float(PL.porta), PL.h - 20.0]; I.front = {x0 = 0.0, x1 = float(PL.w), y0 = 0.0, y1 = float(PL.h)}
	for m in PL.get("mobili", []):
		var o: Dictionary = m[5] if m.size() > 5 else {}; var it := {k = m[0], x = float(m[1]), y = float(m[2]), w = float(m[3]), h = float(m[4]), seed = int(R.n() * 1e4), legno = I.legno}; it.merge(o, true); I.items.append(it)
		if not o.get("nob"): I.solids.append({r = [m[1], m[2], m[3], m[4]], k = "gen"})
	for s in PL.get("persone", []): I.npcs.append({x = float(s[0]), y = float(s[1]), a = float(s[2]) if s.size() > 2 else 0.0, look = bartender(), seated = s.size() > 3 and bool(s[3])})
	var os: Array = old.get("svc", []); var sv: Array = PL.get("servizi", [])
	for i in sv.size():
		if i < os.size(): var o: Dictionary = os[i].duplicate(); o.x = float(sv[i][0]); o.y = float(sv[i][1]); I.svc.append(o)
	for r in PL.get("stanze", []): I.rooms.append({n = r[0], r = {x0 = float(r[1]), y0 = float(r[2]), x1 = float(r[3]), y1 = float(r[4])}})
	for l in PL.get("luci", []): I.lights.append(l)
	return I

# ------------------------------------------------------------------ disegno (una volta, negli elementi fissi dell'interno)
func _poly_path(g: Ctx, poly: Array) -> void:
	g.begin_path()
	for q: Vector2 in poly: g.line_to(q.x, q.y)
	g.close_path()
## contorno spesso ritagliato alla stanza (il canvas ritaglia i pixel, Ctx solo la linea di centro): una fascia piena per lato
## (che si ritaglia bene) e un disco per angolo (giunti tondi)
func _band(g: Ctx, poly: Array, w: float, col: Variant, giunti := true) -> void:
	g.fill_style = col; var n := poly.size()
	for i in n:
		var a: Vector2 = poly[i]; var b: Vector2 = poly[(i + 1) % n]; var d := b - a
		if d.length() < .01: continue
		var o := Vector2(-d.y, d.x).normalized() * (w / 2)
		g.begin_path(); g.move_to(a.x + o.x, a.y + o.y); g.line_to(b.x + o.x, b.y + o.y); g.line_to(b.x - o.x, b.y - o.y); g.line_to(a.x - o.x, a.y - o.y); g.close_path(); g.fill()
		if giunti: g.circle(a.x, a.y, w / 2)
## 0.14.2: gm = mobili che nel 3D hanno un modello (li vede solo il 2D, Ctx.S_SOLO2D), gs = quello che sta sopra (luci, muri)
func paint_interior(g: Ctx, I: Dictionary, gm: Ctx = null, gs: Ctx = null) -> void:
	var R := Rnd.new(int(I.w * 31 + I.h * 17)); var PAD := 14.0; var poly: Array = I.poly
	g.fill_style = "#0d0e10"; g.fill_rect(-4000, -4000, I.w + 8000, I.h + 8000)
	g.save(); _poly_path(g, poly); g.clip(); paint_floor(g, I.floor, I.w, I.h, R)
	# retro: pavimento diverso
	for rm in I.rooms:
		var r: Dictionary = rm.r; g.save(); g.begin_path(); g.rect(r.x0 - 6, r.y0 - 10, r.x1 - r.x0 + 12, r.y1 - r.y0 + 12); g.clip()
		paint_floor(g, "piastrelle" if rm.n == "Bagno" or rm.n == "Cucina" else ("parquet" if rm.n == "Ufficio" else "linoleum"), I.w, I.h, R); g.restore()
	# luce dalle finestre sul pavimento e dalla porta
	for w in I.win:
		var mx: float = (w.a.x + w.b.x) / 2; var my: float = (w.a.y + w.b.y) / 2; var gr := Ctx.linear(mx, my, mx - w.nx * 50, my - w.ny * 50); gr.add_color_stop(0, "rgba(255,244,210,.32)"); gr.add_color_stop(1, "rgba(255,244,210,0)")
		g.fill_style = gr; var k := .9 if w.door else .6; var ax: float = mx + (w.a.x - mx) * k; var ay: float = my + (w.a.y - my) * k; var bx: float = mx + (w.b.x - mx) * k; var by: float = my + (w.b.y - my) * k
		g.begin_path(); g.move_to(ax, ay); g.line_to(bx, by); g.line_to(bx - w.nx * 45 + (bx - ax) * .15, by - w.ny * 45 + (by - ay) * .15); g.line_to(ax - w.nx * 45 - (bx - ax) * .15, ay - w.ny * 45 - (by - ay) * .15); g.close_path(); g.fill()
	# mobili: prima quelli a terra (tappeti), poi gli altri
	for pass_ in 2:
		for o in I.items:
			if (o.k == "tappeto") != (pass_ == 0): continue
			var x: Ctx = gm if gm and Mobili3D.tipo(I, o.k) != "" else g
			if o.k == "sedia": m_chair(x, o.x + o.w / 2, o.y + o.h / 2, o.get("a", 0.0), o.get("col", "#6b4a33")); continue
			x.save(); x.translate(o.x, o.y); mob(x, o.k, o.w, o.h, o); x.restore()
	if gs: g.restore(); g = gs; g.save(); _poly_path(g, poly); g.clip()
	# aloni delle lampade
	g.composite("lighter")
	for L in I.lights:
		var r: float = L[2]; var gr := Ctx.radial(L[0], L[1], 0, L[0], L[1], r)
		gr.add_color_stop(0, "rgba(255,230,180,.07)" if L.size() > 3 and L[3] else ("rgba(255,190,110,.2)" if I.get("calm") else "rgba(255,225,160,.16)")); gr.add_color_stop(1, "rgba(255,225,160,0)"); g.fill_style = gr; g.fill_rect(L[0] - r, L[1] - r, 2 * r, 2 * r)
	g.composite("source-over")
	# ombra dei muri sul pavimento (luce da in alto a sinistra)
	g.save(); g.translate(2.5, 3.5); _band(g, poly, IWALL * 2 + 8, "rgba(0,0,0,.22)", false); g.restore(); g.restore()
	# muri spessi: fuori il bordo scuro, dentro l'intonaco; muri interni
	g.save(); _poly_path(g, poly); g.clip(); _band(g, poly, IWALL * 2 + 2, Ctx.shade(I.pareti, -.25)); _band(g, poly, IWALL * 2 - 1.5, I.pareti); g.restore()
	g.join("round"); g.stroke_style = "rgba(30,22,16,.9)"; g.line_width = 1.6; _poly_path(g, poly); g.stroke(); g.join("miter")
	g.save(); _poly_path(g, poly); g.clip()
	for w in I.walls: g.fill_style = "rgba(0,0,0,.25)"; g.fill_rect(w[0] + 2, w[1] + 3, w[2], w[3])
	for w in I.walls: g.fill_style = I.pareti; g.fill_rect(w[0], w[1], w[2], w[3]); g.stroke_style = Ctx.shade(I.pareti, -.3); g.line_width = .6; g.stroke_rect(w[0], w[1], w[2], w[3])
	g.restore()
	# finestre nel muro (vetro azzurro), la porta d'ingresso con lo zerbino
	for w in I.win:
		var L: float = w.L; var ux: float = (w.b.x - w.a.x) / L; var uy: float = (w.b.y - w.a.y) / L; g.stroke_style = "rgba(170,215,235,.95)"; g.line_width = 3; var t := 10.0
		while t < L - 10:
			var s := minf(22, L - 10 - t)
			if not (w.door and absf((w.a.x + ux * (t + s / 2)) - I.door.x) < IDOOR / 2 + 8): g.begin_path(); g.move_to(w.a.x + ux * t, w.a.y + uy * t); g.line_to(w.a.x + ux * (t + s), w.a.y + uy * (t + s)); g.stroke()
			t += 34
	var d: Dictionary = I.door; g.fill_style = "#0d0e10"; g.fill_rect(d.x - d.w / 2, I.h - IWALL - 1, d.w, IWALL + PAD); g.fill_style = "#3a2a20"; g.fill_rect(d.x - d.w / 2 + 3, I.h - 16, d.w - 6, 8)
	g.fill_style = "rgba(255,244,210,.25)"; g.fill_rect(d.x - d.w / 2, I.h - IWALL - 1, d.w, IWALL + 1)
	# nomi delle stanze, scritti piano sul pavimento
	g.font("700 6px Rubik, sans-serif"); g.text_align = 1; g.text_baseline = 1
	for rm in I.rooms: g.fill_style = "rgba(0,0,0,.28)"; g.fill_text(rm.n, (rm.r.x0 + rm.r.x1) / 2, rm.r.y1 - 6)
	paint_extra(g, I)
## ritocchi dei moduli dopo (la vetrata dei binari della stazione)
func paint_extra(_g: Ctx, _I: Dictionary) -> void: pass
var _gen_on := RID()
func _int_a(x: Ctx, I: Dictionary) -> void:
	if I.get("_item"): RenderingServer.canvas_item_set_parent(I._item, x.item); _gen_on = I._item; return
	if I.get("gen"): paint_interior(x, I); return
	super(x, I)
func _int_fissi_via() -> void:
	if _gen_on.is_valid(): RenderingServer.canvas_item_set_parent(_gen_on, RID()); _gen_on = RID()
	super()
func _int_b(x: Ctx, I: Dictionary) -> void:
	if I.get("gen"): return
	super(x, I)

# ------------------------------------------------------------------ agganci
## Generare e dipingere un interno costa 100–400 ms: si fa in un thread che parte quando ti avvicini alla porta (gen_prefetch);
## all'ingresso si aspetta solo se non ha ancora finito. Il disegno è registrato (Ctx.registra) e mandato al RenderingServer qui,
## in un elemento suo (I._item) che resta pronto per le volte dopo.
var GEN_TASKS := {}
var _solo_avvio := false
func make_shop_interior(p: Dictionary) -> Dictionary:
	var old := super(p); var k := shop_kind(p); var cu: String = p.get("custom", "")
	if GEN_SKIP.has(k) or cu in ["polizia", "hangar", "ospedale", "ospedale2", "ps"] or old.get("kind") == "hangar" or old.get("gen"): return old
	gen_start(p, func() -> Dictionary:
		var PL = PIANTE.get(p.n)
		return planned_interior(p, old, PL) if PL else gen_interior(p, old))
	return {} if _solo_avvio else gen_wait(p)
## avvia il thread: crea(): Dictionary fa la pianta, poi la si dipinge
func gen_start(p: Dictionary, crea: Callable) -> void:
	if GEN_TASKS.has(p.i): return
	door_of(p)  # la porta si calcola qui (scrive in p)
	var it := Ctx.nuovo_item(); var cc: Array = []
	for i in 3:
		var k := it if i == 0 else Ctx.nuovo_item()
		if i: RenderingServer.canvas_item_set_parent(k, it)
		if i == 1: RenderingServer.canvas_item_set_visibility_layer(k, Ctx.S_SOLO2D)
		var c := Ctx.new(k); c.registra = true; c.oversample = xi.oversample; cc.append(c)
	var t := {it = it, c = cc, I = {}}
	t.id = WorkerThreadPool.add_task(_gen_lavoro.bind(t, crea), false, "interno")
	GEN_TASKS[p.i] = t
func _gen_lavoro(t: Dictionary, crea: Callable) -> void:
	var I: Dictionary = crea.call(); paint_interior(t.c[0], I, t.c[1], t.c[2])
	for c: Ctx in t.c: c.flush()
	t.I = I
func gen_wait(p: Dictionary) -> Dictionary:
	var t: Dictionary = GEN_TASKS[p.i]; GEN_TASKS.erase(p.i)
	WorkerThreadPool.wait_for_task_completion(t.id)
	for c: Ctx in t.c: c.riproduci(); c.registra = false; c.testi_riproduci(); c.flush()
	var I: Dictionary = t.I; I._item = t.it; I._ctx = t.c; return I
func gen_prefetch(p: Dictionary) -> void:
	_solo_avvio = true; make_shop_interior(p); _solo_avvio = false
var _pref_t := 0.0
func _prefetch_tick(dt: float) -> void:
	_pref_t -= dt
	if _pref_t > 0 or INT or dlg_open: return
	_pref_t = .3
	for k in GEN_TASKS:
		if not WorkerThreadPool.is_task_completed(GEN_TASKS[k].id): return  # uno alla volta
	for p in POIS:
		if absf(p.x - player.x) > 220 or absf(p.y - player.y) > 220 or p.get("int") or GEN_TASKS.has(p.i) or not enterable(p): continue
		gen_prefetch(p); return
## collisioni: dentro il contorno (meno il muro), muri interni e mobili come prima; la porta resta aperta
func int_free(x: float, y: float, r: float, for_car := false) -> bool:
	if not super(x, y, r, for_car): return false
	var I = INT
	if not I or not I.has("polyF"): return true
	var RR := r + IWALL
	for k in 9:
		var a := k * .785; var px := x + (cos(a) * RR if k else 0.0); var py := y + (sin(a) * RR if k else 0.0)
		if py > I.h - IWALL - 2 and absf(px - I.door.x) < I.door.w / 2 + 2: continue
		if not _in(I, px, py): return false
	return true
## gli uffici, la banca, il Comune e le caserme ora si aprono anche loro
func enterable(p: Dictionary) -> bool:  # G0.12: il risultato resta nel POI (la RegEx si compilava a ogni fotogramma per ogni locale)
	if not p.has("_ent"): p._ent = super(p) or ((p.c == 5 or p.c == 6) and not _re("(?i)commissariato", p.n))
	return p._ent
## vita: commessi e camerieri che girano, il barista che asciuga i bicchieri, i clienti che bevono
func osp_tick(dt: float) -> void:
	super(dt); _prefetch_tick(dt)
	var I = INT
	if not I or not I.get("gen") or dlg_open: return
	for n in I.npcs:
		if not n.get("route"): continue
		if n.wait > 0:
			n.wait -= dt; n.path = []
			if n.act == "scaffali": n.a = atan2(n.route[n.ri][1] - n.y, n.route[n.ri][0] - n.x) + PI / 2
			continue
		var p: Array = n.route[n.ri]; var dx: float = p[0] - n.x; var dy: float = p[1] - n.y; var L := Vector2(dx, dy).length(); var v := 22 * dt; n.a = atan2(dy, dx); n.walk += dt * 10; n.path = [0]
		if L <= v:
			n.x = p[0]; n.y = p[1]; n.ri = (n.ri + 1) % n.route.size()
			if randf() < .6: n.wait = 1.5 + randf() * 3
		else: n.x += dx / L * v; n.y += dy / L * v
func osp_draw_int_top(c: Ctx, I: Dictionary) -> void:
	super(c, I)
	if not I.get("gen"): return
	for n in I.npcs:
		if n.get("act") == "asciuga":
			var t: float = time * 2 + n.get("ph", 0.0); var ca := cos(n.a); var sa := sin(n.a); var x: float = n.x + ca * 7; var y: float = n.y + sa * 7 + sin(t * 3) * 1.2
			c.fill_style = "rgba(200,225,235,.9)"; c.circle(x, y, 1.6); c.fill_style = "#f4f1ea"; c.fill_rect(x - 2.5 + sin(t * 5), y - .6, 3, 1.4)
		elif n.get("act") == "beve" and n.get("seated"):
			var t := fmod(time + n.get("ph", 0.0), 7.0)
			if t < 1.4: var ca := cos(n.a); var sa := sin(n.a); var k := sin(t / 1.4 * PI); c.fill_style = "#f4f1ea"; c.circle(n.x + ca * (6 - 3 * k), n.y + sa * (6 - 3 * k), 1.4)
