class_name Ctx
extends RefCounted
## Il canvas 2D del browser sopra il RenderingServer di Godot.
## Stesse chiamate di ctx nella web app (fill_rect, arc, fill, stroke, save, restore...), così il disegno si traduce riga per riga.
## I punti dei percorsi si trasformano subito (come nel canvas); i comandi vanno sull'elemento `item` con trasformazione identità.

const OUTLINE_K := 1.0  # quanto spessore di contorno dare al testo rispetto a lineWidth

const S_FERMO := 4   # strati di visibilità del mondo 2D (0.13.3): quello che sta fermo e quello che si muove (Suolo3D)
const S_MOBILE := 8
const S_SOLO2D := 32  # 0.14.1: si vede solo nel 2D (oggetti che col 3D sono veri): le piastrelle e il velo di Suolo3D non lo guardano
const S_SOLO3D := 16  # 0.13.5: si vede solo sul suolo della città 3D (DECOR con solo3d)
var item: RID
var t := Transform2D.IDENTITY
var line_width := 1.0
var line_cap := 0     # 0 butt, 1 round, 2 square
var line_join := 0    # 0 miter, 1 round, 2 bevel
var global_alpha := 1.0
var dash := PackedFloat32Array()
var dash_offset := 0.0
var text_align := 0     # 0 left/start, 1 center, 2 right/end
var text_baseline := 0  # 0 alphabetic, 1 middle, 2 top, 3 bottom
var tint := Color.WHITE   # filtro di colore per le immagini (ritratto scurito)
var oversample := 1.0   # pixel reali per unità (scala della finestra × zoom): il testo si rasterizza a questa risoluzione
var lighter := false    # globalCompositeOperation 'lighter' (si disegna su un elemento a parte, additivo)
var _font: Font
var _font_size := 10.0
var _fill: Variant = Color.BLACK
var _stroke: Variant = Color.BLACK
var _clip: Array = []   # poligoni (spazio dell'elemento); vuoto = niente ritaglio
var _clip_info := {}    # accelerazione del ritaglio (un solo poligono): rettangolo interno se convesso, griglia di celle interne se no
var _stack: Array = []
var _subs: Array = []    # [PackedVector2Array, chiuso]
var _cur := PackedVector2Array()
var _cur_closed := false
var _has_cur := false
## 'lighter': da quando serve, si disegna su elementi figli in sequenza (normale, additivo, normale…) così l'ordine resta giusto
var _figli: Array = []   # [rid, additivo]
var _fi := -1
static var _mat_add: CanvasItemMaterial

var fill_style: Variant:
	get: return _fill
	set(v): _fill = col(v) if v is String else v
var stroke_style: Variant:
	get: return _stroke
	set(v): _stroke = col(v) if v is String else v

func _init(target: RID = RID()) -> void:
	item = target

# ---------------------------------------------------------------- colori CSS
static var _cols := {}
static var _cols_m := Mutex.new()  # le aree dipinte si calcolano anche nei thread
static func col(s: String) -> Color:
	_cols_m.lock(); var c: Variant = _cols.get(s); _cols_m.unlock()
	if c != null: return c
	var r := Color.BLACK
	var x := s.strip_edges()
	if x.begins_with("#"):
		var h := x.substr(1)
		if h.length() == 3: h = h[0] + h[0] + h[1] + h[1] + h[2] + h[2]
		r = Color.html(h)
	elif x.begins_with("rgb"):
		var p := x.substr(x.find("(") + 1).trim_suffix(")").split(",")
		r = Color(float(p[0]) / 255.0, float(p[1]) / 255.0, float(p[2]) / 255.0, float(p[3]) if p.size() > 3 else 1.0)
	elif x.begins_with("hsl"):
		var p := x.substr(x.find("(") + 1).trim_suffix(")").replace("%", "").split(",")
		r = _hsl(float(p[0]) / 360.0, float(p[1]) / 100.0, float(p[2]) / 100.0, float(p[3]) if p.size() > 3 else 1.0)
	elif x == "transparent": r = Color(0, 0, 0, 0)
	else: r = Color.from_string(x, Color.BLACK)
	_cols_m.lock(); _cols[s] = r; _cols_m.unlock()
	return r

static func _hsl(h: float, s: float, l: float, a: float) -> Color:
	var q := l * (1 + s) if l < 0.5 else l + s - l * s
	var p := 2 * l - q
	var f := func(tt: float) -> float:
		tt = fposmod(tt, 1.0)
		if tt < 1.0 / 6: return p + (q - p) * 6 * tt
		if tt < 0.5: return q
		if tt < 2.0 / 3: return p + (q - p) * (2.0 / 3 - tt) * 6
		return p
	return Color(f.call(h + 1.0 / 3), f.call(h), f.call(h - 1.0 / 3), a)

## shade() della web app: schiarisce (a>0) o scurisce (a<0) verso il bianco o il nero.
static func shade(hex: Variant, a: float) -> Color:
	var c: Color = col(hex) if hex is String else hex
	var f := 0.0 if a < 0 else 1.0
	var k := absf(a)
	return Color(roundf((c.r + (f - c.r) * k) * 255) / 255, roundf((c.g + (f - c.g) * k) * 255) / 255, roundf((c.b + (f - c.b) * k) * 255) / 255, c.a)

# ---------------------------------------------------------------- stato
## all'uscita: le cache statiche (texture delle sfumature, materiale additivo) vanno svuotate prima che si spenga
## il RenderingServer, altrimenti si liberano dopo e il registro si riempie di "Attempted to free invalid ID"
static func svuota_cache() -> void:
	Grad._tex.clear(); _mat_add = null; _fonts.clear(); _cols.clear()
	var l := _rid.keys(); l.reverse()  # prima i figli (creati dopo)
	for r: RID in l: RenderingServer.free_rid(r)
	_rid.clear()

## registro degli elementi e dei canvas creati a mano sul RenderingServer: all'uscita si liberano quelli rimasti
static var _rid := {}
static var _rid_m := Mutex.new()
static func nuovo_item() -> RID:
	var r := RenderingServer.canvas_item_create(); _rid_m.lock(); _rid[r] = true; _rid_m.unlock(); return r
static func nuovo_canvas() -> RID:
	var r := RenderingServer.canvas_create(); _rid_m.lock(); _rid[r] = true; _rid_m.unlock(); return r
static func libera(r: RID) -> void:
	_rid_m.lock(); _rid.erase(r); _rid_m.unlock(); RenderingServer.free_rid(r)

## stato iniziale di un canvas nuovo
func reset() -> void:
	t = Transform2D.IDENTITY; _fill = Color.BLACK; _stroke = Color.BLACK; line_width = 1.0; line_cap = 0; line_join = 0
	global_alpha = 1.0; dash = PackedFloat32Array(); dash_offset = 0.0; text_align = 0; text_baseline = 0; _clip = []; _clip_info = {}; _stack.clear(); lighter = false
	_keep.clear()
	for c in _figli: RenderingServer.canvas_item_clear(c[0])
	_fi = -1
	begin_path()

func save() -> void:
	_stack.append([t, _fill, _stroke, line_width, line_cap, line_join, global_alpha, dash, dash_offset, _font, _font_size, text_align, text_baseline, _clip, lighter, _clip_info])

func restore() -> void:
	if _stack.is_empty(): return
	var s: Array = _stack.pop_back()
	t = s[0]; _fill = s[1]; _stroke = s[2]; line_width = s[3]; line_cap = s[4]; line_join = s[5]
	global_alpha = s[6]; dash = s[7]; dash_offset = s[8]; _font = s[9]; _font_size = s[10]
	text_align = s[11]; text_baseline = s[12]; _clip = s[13]; lighter = s[14]; _clip_info = s[15]

func translate(x: float, y: float) -> void: t = t.translated_local(Vector2(x, y))
func rotate(a: float) -> void: t = t * Transform2D(a, Vector2.ZERO)
func scale(sx: float, sy: float) -> void: t = t.scaled_local(Vector2(sx, sy))
func set_transform(a: float, b: float, c: float, d: float, e: float, f: float) -> void: t = Transform2D(Vector2(a, b), Vector2(c, d), Vector2(e, f))
func transform(a: float, b: float, c: float, d: float, e: float, f: float) -> void: t = t * Transform2D(Vector2(a, b), Vector2(c, d), Vector2(e, f))
func set_line_dash(d: Array) -> void: dash = PackedFloat32Array(d)
func cap(s: String) -> void: line_cap = 1 if s == "round" else (2 if s == "square" else 0)
func join(s: String) -> void: line_join = 1 if s == "round" else (2 if s == "bevel" else 0)
func composite(s: String) -> void: lighter = s == "lighter"

func _scale() -> float: return sqrt(absf(t.determinant()))

# ---------------------------------------------------------------- percorsi
func begin_path() -> void:
	_subs.clear(); _cur = PackedVector2Array(); _cur_closed = false; _has_cur = false

func _flush_sub() -> void:
	if _cur.size() > 0: _subs.append([_cur, _cur_closed])
	_cur = PackedVector2Array(); _cur_closed = false

func move_to(x: float, y: float) -> void:
	_flush_sub(); _cur.append(t * Vector2(x, y)); _has_cur = true

func line_to(x: float, y: float) -> void:
	if not _has_cur: move_to(x, y); return
	_cur.append(t * Vector2(x, y)); _cur_closed = false

func close_path() -> void:
	if _cur.size() == 0: return
	var first := _cur[0]
	_cur_closed = true
	_flush_sub()
	_cur.append(first)  # il punto corrente torna all'inizio del sottopercorso
	_has_cur = true

func _segs(r_dev: float, sweep: float) -> int:
	return clampi(int(ceil(absf(sweep) / TAU * clampf(r_dev * 0.9 + 10.0, 10.0, 72.0))), 2, 96)

func arc(x: float, y: float, r: float, a0: float, a1: float, ccw := false) -> void:
	var sw := _sweep(a0, a1, ccw)
	var n := _segs(r * _scale(), sw)
	var last := n if absf(sw) < TAU - 0.001 else n - 1  # cerchio pieno (anche PI2 = 6,283 della web app): niente punto doppio in fondo
	var chiuso := last < n and _cur.size() < 2  # 0.13.3: il cerchio pieno è chiuso (nel contorno restava una tacca a destra)
	for i in last + 1:
		var a := a0 + sw * i / n
		var p := t * Vector2(x + cos(a) * r, y + sin(a) * r)
		if i == 0 and not _has_cur: _flush_sub(); _has_cur = true
		_cur.append(p)
	_cur_closed = chiuso  # 0.13.7: dopo _flush_sub, che lo azzera (il bordo oltre 1,5 px riempiva tutto il cerchio)

static func _sweep(a0: float, a1: float, ccw: bool) -> float:
	if not ccw:
		if a1 - a0 >= TAU: return TAU
		var s := fposmod(a1 - a0, TAU)
		return s
	if a0 - a1 >= TAU: return -TAU
	return -fposmod(a0 - a1, TAU)

func ellipse(x: float, y: float, rx: float, ry: float, rot: float, a0: float, a1: float, ccw := false) -> void:
	var sw := _sweep(a0, a1, ccw)
	var n := _segs(maxf(rx, ry) * _scale(), sw)
	var cr := cos(rot); var sr := sin(rot)
	var last := n if absf(sw) < TAU - 0.0001 else n - 1
	_cur_closed = last < n and _cur.size() < 2
	for i in last + 1:
		var a := a0 + sw * i / n
		var ex := cos(a) * rx; var ey := sin(a) * ry
		var p := t * Vector2(x + ex * cr - ey * sr, y + ex * sr + ey * cr)
		if i == 0 and not _has_cur: _flush_sub(); _has_cur = true
		_cur.append(p)

func rect(x: float, y: float, w: float, h: float) -> void:
	move_to(x, y); line_to(x + w, y); line_to(x + w, y + h); line_to(x, y + h); close_path()
	move_to(x, y)

func round_rect(x: float, y: float, w: float, h: float, r: Variant) -> void:
	var rr: float = r if (r is float or r is int) else float(r[0])
	if w < 0: x += w; w = -w
	if h < 0: y += h; h = -h
	rr = minf(rr, minf(w, h) / 2)
	if rr <= 0.0: rect(x, y, w, h); return
	_flush_sub(); _has_cur = false
	arc(x + w - rr, y + rr, rr, -PI / 2, 0)
	arc(x + w - rr, y + h - rr, rr, 0, PI / 2)
	arc(x + rr, y + h - rr, rr, PI / 2, PI)
	arc(x + rr, y + rr, rr, PI, PI * 1.5)
	close_path()
	move_to(x, y)

func quadratic_curve_to(cx: float, cy: float, x: float, y: float) -> void:
	if not _has_cur: move_to(cx, cy)
	var p0 := _cur[_cur.size() - 1]
	var p1 := t * Vector2(cx, cy); var p2 := t * Vector2(x, y)
	var n := clampi(int((p0.distance_to(p1) + p1.distance_to(p2)) / 3.0) + 2, 2, 24)
	for i in range(1, n + 1):
		var s := float(i) / n
		_cur.append(p0 * (1 - s) * (1 - s) + p1 * 2 * (1 - s) * s + p2 * s * s)

func bezier_curve_to(c1x: float, c1y: float, c2x: float, c2y: float, x: float, y: float) -> void:
	if not _has_cur: move_to(c1x, c1y)
	var p0 := _cur[_cur.size() - 1]
	var p1 := t * Vector2(c1x, c1y); var p2 := t * Vector2(c2x, c2y); var p3 := t * Vector2(x, y)
	var n := clampi(int((p0.distance_to(p1) + p1.distance_to(p2) + p2.distance_to(p3)) / 3.0) + 2, 2, 28)
	for i in range(1, n + 1):
		var s := float(i) / n; var u := 1.0 - s
		_cur.append(p0 * u * u * u + p1 * 3 * u * u * s + p2 * 3 * u * s * s + p3 * s * s * s)

## percorso già pronto (Path2D della web app): punti nello spazio del mondo, trasformati adesso
func path(p: PackedVector2Array, closed: bool) -> void:
	begin_path()
	_cur = t * p if t != Transform2D.IDENTITY else p.duplicate()
	_cur_closed = closed; _has_cur = true

# ---------------------------------------------------------------- riempimento
func fill() -> void:
	_flush_sub()
	for s in _subs:
		var p: PackedVector2Array = s[0]
		if p.size() >= 3: _fill_poly(p, _fill)
	# il punto corrente resta, ma i sottopercorsi sono già stati raccolti: rimettili
	_restore_subs_after_paint()

var _painted_subs: Array = []
func _restore_subs_after_paint() -> void:
	pass

func fill_path(p: PackedVector2Array) -> void:
	if p.size() >= 3: _fill_poly(t * p if t != Transform2D.IDENTITY else p, _fill)

func fill_rect(x: float, y: float, w: float, h: float) -> void:
	if w == 0 or h == 0: return
	var p := PackedVector2Array([t * Vector2(x, y), t * Vector2(x + w, y), t * Vector2(x + w, y + h), t * Vector2(x, y + h)])
	if _clip.is_empty() and _fill is Color and not lighter:
		var c: Color = _fill; c.a *= global_alpha
		if c.a <= 0.002: return
		_tri(_target(), p, PackedInt32Array([0, 1, 2, 0, 2, 3]), c)
		return
	_fill_poly(p, _fill, true)

func clear_rect(_x: float, _y: float, _w: float, _h: float) -> void:
	pass  # gli elementi si svuotano da fuori (canvas_item_clear)

# ---------------------------------------------------------------- lotto di triangoli (una draw call per elemento e texture)
var _bp := PackedVector2Array()
var _bc := PackedColorArray()
var _bu := PackedVector2Array()
var _bi := PackedInt32Array()
var _btex := RID()
var _btgt := RID()
var _keep: Array = []
var _buv := false

## 0.13.3: con misura = true `lim` è il riquadro di quello che si disegna dentro `campo` (serve al velo del suolo 3D)
static var misura := false
static var campo := Rect2()
static var lim := Rect2()
static func _segna(r: Rect2) -> void:
	if r.intersects(campo): lim = lim.merge(r) if lim.has_area() else r

func _tri(tgt: RID, pts: PackedVector2Array, idx: PackedInt32Array, c: Color, uvs := PackedVector2Array(), tex := RID()) -> void:
	if misura and not registra: _segna(_bbox(pts).grow(.5))
	if tgt != _btgt or tex != _btex or _bp.size() + pts.size() > 60000: flush()
	_btgt = tgt; _btex = tex
	var base := _bp.size()
	_bp.append_array(pts)
	var n := pts.size()
	var k := _bc.size(); _bc.resize(k + n)
	for i in n: _bc[k + i] = c
	if tex.is_valid():
		_buv = true
		_bu.append_array(uvs)
	for i in idx: _bi.append(i + base)

## registra = true: flush() non chiama il RenderingServer ma tiene i triangoli (per disegnare in un thread);
## riproduci() li manda poi dal thread principale
var registra := false
var registrati: Array = []
## off: trasformazione aggiunta davanti (per spostare il disegno in una cella dell'atlante); tgt: elemento dove mandarli
func riproduci(off := Transform2D.IDENTITY, tgt := RID()) -> void:
	for r in registrati:
		var it: RID = tgt if tgt.is_valid() else r[0]
		if off != Transform2D.IDENTITY: RenderingServer.canvas_item_add_set_transform(it, off)
		if r.size() > 6:
			var tx: Texture2D = (r[6] as Grad)._texture(); _keep.append(tx)
			RenderingServer.canvas_item_add_triangle_array(it, r[1], r[2], r[3], r[4], PackedInt32Array(), PackedFloat32Array(), tx.get_rid())
		elif r[5].is_valid(): RenderingServer.canvas_item_add_triangle_array(it, r[1], r[2], r[3], r[4], PackedInt32Array(), PackedFloat32Array(), r[5])
		else: RenderingServer.canvas_item_add_triangle_array(it, r[1], r[2], r[3])
		if off != Transform2D.IDENTITY: RenderingServer.canvas_item_add_set_transform(it, Transform2D.IDENTITY)
	registrati.clear()

## manda al RenderingServer i triangoli accumulati
func flush() -> void:
	if registra:
		if _bi.size() > 0 and _btgt.is_valid(): registrati.append([_btgt, _bi, _bp, _bc, _bu, _btex])
	elif _bi.size() > 0 and _btgt.is_valid():
		if _btex.is_valid(): RenderingServer.canvas_item_add_triangle_array(_btgt, _bi, _bp, _bc, _bu, PackedInt32Array(), PackedFloat32Array(), _btex)
		else: RenderingServer.canvas_item_add_triangle_array(_btgt, _bi, _bp, _bc)
	_bp = PackedVector2Array(); _bc = PackedColorArray(); _bu = PackedVector2Array(); _bi = PackedInt32Array(); _btex = RID(); _buv = false

func _target() -> RID:
	if _fi < 0 and not lighter: return item
	if _fi >= 0 and _figli[_fi][1] == lighter: return _figli[_fi][0]
	_fi += 1
	if _fi >= _figli.size():
		var it := nuovo_item(); RenderingServer.canvas_item_set_parent(it, item)
		_figli.append([it, not lighter])
	var f: Array = _figli[_fi]
	if f[1] != lighter:
		if _mat_add == null: _mat_add = CanvasItemMaterial.new(); _mat_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		RenderingServer.canvas_item_set_material(f[0], _mat_add.get_rid() if lighter else RID()); f[1] = lighter
	return f[0]

func _fill_poly(p: PackedVector2Array, style: Variant, convex := false) -> void:
	var polys: Array
	var pb := Rect2() if _clip.is_empty() else _bbox(p)
	var libero := _clip.is_empty() or _nel_clip(pb)
	if libero: polys = [p]
	else:
		polys = []
		for c: PackedVector2Array in _clip:
			var cb := _bbox(c)
			if not pb.intersects(cb): continue
			if _dentro(p, pb, c): polys.append(p)
			else: polys.append_array(Geometry2D.intersect_polygons(p, c))
	for q: PackedVector2Array in polys:
		var idx: PackedInt32Array
		if convex and q.size() == 4 and libero: idx = PackedInt32Array([0, 1, 2, 0, 2, 3])
		else:
			if q.size() > 2 and q[0].distance_squared_to(q[q.size() - 1]) < 0.0001: q = _dedup(q)
			idx = _triangola(q)
			if idx.is_empty():
				q = _dedup(q)
				if q.size() < 3: continue
				idx = _triangola(q)
				if idx.is_empty():
					for m in Geometry2D.merge_polygons(q, PackedVector2Array()):
						if not Geometry2D.is_polygon_clockwise(m) or true:
							var i2 := Geometry2D.triangulate_polygon(m)
							if not i2.is_empty(): _emit(m, i2, style)
					continue
		_emit(q, idx, style)

## triangolazione in coordinate locali: con coordinate grandi (300 000 px) quella di Godot perde precisione
static func _triangola(q: PackedVector2Array) -> PackedInt32Array:
	var o := q[0]
	if absf(o.x) < 4096 and absf(o.y) < 4096: return Geometry2D.triangulate_polygon(q)
	return Geometry2D.triangulate_polygon(Transform2D(0, -o) * q)

static func _bbox(p: PackedVector2Array) -> Rect2:
	var r := Rect2(p[0], Vector2.ZERO)
	for v in p: r = r.expand(v)
	return r

## la forma p sta tutta dentro il ritaglio c? (vertici dentro e nessun vertice di c nel suo riquadro)
static func _dentro(p: PackedVector2Array, pb: Rect2, c: PackedVector2Array) -> bool:
	for v in p:
		if not Geometry2D.is_point_in_polygon(v, c): return false
	for v in c:
		if pb.has_point(v): return false
	return true

static func _dedup(p: PackedVector2Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	for v in p:
		if o.is_empty() or o[o.size() - 1].distance_squared_to(v) > 0.0001: o.append(v)
	if o.size() > 1 and o[0].distance_squared_to(o[o.size() - 1]) < 0.0001: o.resize(o.size() - 1)
	return o

func _emit(pts: PackedVector2Array, idx: PackedInt32Array, style: Variant) -> void:
	var tgt := _target()
	if style is Color:
		var c: Color = style; c.a *= global_alpha
		if c.a <= 0.002: return
		_tri(tgt, pts, idx, c)
		return
	var inv := t.affine_inverse()
	var uvs := PackedVector2Array(); uvs.resize(pts.size())
	if registra and style is Grad:
		# nei thread le texture delle sfumature non si possono creare (vengono bianche): si crea al momento di riprodurre
		(style as Grad).uv_coords(pts, inv, uvs)
		flush()
		var c2 := Color(tint.r, tint.g, tint.b, global_alpha); var cols := PackedColorArray(); cols.resize(pts.size()); cols.fill(c2)
		registrati.append([tgt, idx, pts, cols, uvs, RID(), style])
		return
	var tex: Texture2D = style.uv(pts, inv, uvs)
	if _keep.is_empty() or _keep[_keep.size() - 1] != style: _keep.append(style)  # la texture deve vivere finché il disegno resta
	_tri(tgt, pts, idx, Color(tint.r, tint.g, tint.b, global_alpha), uvs, tex.get_rid())

# ---------------------------------------------------------------- contorni
func stroke() -> void:
	_flush_sub()
	for s in _subs: _stroke_poly(s[0], s[1])

func stroke_path(p: PackedVector2Array, closed: bool) -> void:
	_stroke_poly(t * p if t != Transform2D.IDENTITY else p, closed)

func stroke_rect(x: float, y: float, w: float, h: float) -> void:
	var p := PackedVector2Array([t * Vector2(x, y), t * Vector2(x + w, y), t * Vector2(x + w, y + h), t * Vector2(x, y + h)])
	var j := line_join; line_join = 0
	_stroke_poly(p, true)
	line_join = j

func _stroke_poly(p: PackedVector2Array, closed: bool) -> void:
	if p.size() < 2: return
	var c: Color
	if _stroke is Color: c = _stroke
	else: c = _stroke.mid_color()
	c.a *= global_alpha
	if c.a <= 0.002: return
	var w := line_width * _scale()
	if w <= 0: return
	var lines: Array = []
	if not dash.is_empty():
		var q := p
		if closed: q = p.duplicate(); q.append(p[0])
		lines = _dashes(q, _scale())
		closed = false
	else: lines = [p]
	if not _clip.is_empty() and not _nel_clip(_bbox(p).grow(w)):
		var cl: Array = []
		for l: PackedVector2Array in lines:
			var l2 := l
			if closed: l2 = l.duplicate(); l2.append(l[0])
			for c2 in _clip: cl.append_array(Geometry2D.intersect_polyline_with_polygon(l2, c2))
		lines = cl
		closed = false
	for l: PackedVector2Array in lines:
		if l.size() < 2: continue
		if w <= 1.5:
			var l3 := l
			if closed: l3 = l.duplicate(); l3.append(l[0])
			_thin(l3, w, c)
		elif not closed and l.size() > 3 and l[0].distance_to(l[-1]) < .01:  # 0.16.0: un anello uscito intero dal ritaglio (col contorno di sotto perdeva il buco e si riempiva)
			_ring(l, w, c)
		elif not closed:
			# linea aperta: contorno esatto calcolato in C++ (giunti e terminali come il canvas)
			var polys := Geometry2D.offset_polyline(l, w / 2, Geometry2D.JOIN_ROUND if line_join == 1 else (Geometry2D.JOIN_SQUARE if line_join == 2 else Geometry2D.JOIN_MITER),
				[Geometry2D.END_BUTT, Geometry2D.END_ROUND, Geometry2D.END_SQUARE][line_cap])
			if polys.is_empty(): continue
			var verso := Geometry2D.is_polygon_clockwise(polys[0])
			for q in polys:
				if Geometry2D.is_polygon_clockwise(q) != verso: continue  # buchi (anelli)
				var idx := _triangola(q)
				if idx.is_empty(): continue
				_tri(_target(), q, idx, c)
		elif line_join == 1 and w > 6:
			_thick(l, closed, w, c)
		else:
			_ring(l, w, c)

## linea sottile: un quadrilatero per segmento
func _thin(p: PackedVector2Array, w: float, c: Color) -> void:
	var hw := w * 0.5
	var pts := PackedVector2Array(); var idx := PackedInt32Array()
	for i in range(1, p.size()):
		var a := p[i - 1]; var b := p[i]
		var d := b - a
		var l := d.length()
		if l < 0.00001: continue
		var nn := Vector2(-d.y, d.x) / l * hw
		var k := pts.size()
		pts.append(a + nn); pts.append(b + nn); pts.append(b - nn); pts.append(a - nn)
		idx.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	if idx.size(): _tri(_target(), pts, idx, c)

## contorno chiuso: striscia con giunti a spigolo (veloce, va bene per i contorni sottili)
func _ring(p: PackedVector2Array, w: float, c: Color) -> void:
	var q := _dedup(p)
	var n := q.size()
	if n < 2: return
	var hw := w * 0.5
	var pts := PackedVector2Array(); pts.resize(n * 2)
	for i in n:
		var a := q[(i - 1 + n) % n]; var v := q[i]; var b := q[(i + 1) % n]
		var d0 := (v - a).normalized(); var d1 := (b - v).normalized()
		var n0 := Vector2(-d0.y, d0.x); var n1 := Vector2(-d1.y, d1.x)
		var m := (n0 + n1)
		var ml := m.length()
		var off: Vector2
		if ml < 0.0001: off = n1 * hw
		else:
			m /= ml
			var cs := m.dot(n1)
			off = m * hw / maxf(cs, 0.25)
		pts[2 * i] = v + off; pts[2 * i + 1] = v - off
	var idx := PackedInt32Array()
	for i in n:
		var j := (i + 1) % n
		idx.append_array([2 * i, 2 * j, 2 * j + 1, 2 * i, 2 * j + 1, 2 * i + 1])
	_tri(_target(), pts, idx, c)

## contorno spesso: un quadrilatero per segmento più giunti e terminali (tondi, a punta o tagliati)
func _thick(p: PackedVector2Array, closed: bool, w: float, c: Color) -> void:
	var hw := w * 0.5
	var pts := PackedVector2Array(); var idx := PackedInt32Array()
	var n := p.size()
	var segn := n if closed else n - 1
	var dirs: Array[Vector2] = []
	for i in segn:
		var a := p[i]; var b := p[(i + 1) % n]
		var d := b - a
		var l := d.length()
		dirs.append(d / l if l > 0.00001 else Vector2.ZERO)
	for i in segn:
		var d := dirs[i]
		if d == Vector2.ZERO: continue
		var a := p[i]; var b := p[(i + 1) % n]
		if not closed and line_cap == 2:
			if i == 0: a -= d * hw
			if i == segn - 1: b += d * hw
		var nn := Vector2(-d.y, d.x) * hw
		var k := pts.size()
		pts.append(a + nn); pts.append(b + nn); pts.append(b - nn); pts.append(a - nn)
		idx.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	# giunti
	var first := 0 if closed else 1
	var last := n if closed else n - 1
	for i in range(first, last):
		var d0: Vector2 = dirs[(i - 1 + segn) % segn]; var d1: Vector2 = dirs[i % segn]
		if d0 == Vector2.ZERO or d1 == Vector2.ZERO: continue
		var v := p[i]
		var cr := d0.cross(d1)
		if absf(cr) < 0.0001 and d0.dot(d1) > 0: continue
		if line_join == 1: _disk(pts, idx, v, hw)
		else:
			var s := -1.0 if cr > 0 else 1.0  # lato esterno
			var n0 := Vector2(-d0.y, d0.x) * hw * s; var n1 := Vector2(-d1.y, d1.x) * hw * s
			var k := pts.size()
			pts.append(v); pts.append(v + n0); pts.append(v + n1)
			idx.append_array([k, k + 1, k + 2])
			if line_join == 0:
				var m := (n0 + n1).normalized()
				var cosh := m.dot(n0.normalized())
				if cosh > 0.1:  # limite 10 come il canvas
					var tip := v + m * hw / cosh
					pts.append(tip)
					idx.append_array([k + 1, k + 3, k + 2])
	if not closed and line_cap == 1:
		_disk(pts, idx, p[0], hw); _disk(pts, idx, p[n - 1], hw)
	if idx.is_empty(): return
	_tri(_target(), pts, idx, c)

static func _disk(pts: PackedVector2Array, idx: PackedInt32Array, v: Vector2, r: float) -> void:
	var n := clampi(int(r * 1.2) + 6, 6, 32)
	var k := pts.size()
	pts.append(v)
	for i in n: pts.append(v + Vector2(cos(TAU * i / n), sin(TAU * i / n)) * r)
	for i in n: idx.append_array([k, k + 1 + i, k + 1 + (i + 1) % n])

func _dashes(p: PackedVector2Array, sc: float) -> Array:
	var out: Array = []
	var pat := dash
	if pat.size() % 2 == 1: pat = pat + pat
	var total := 0.0
	for v in pat: total += v * sc
	if total <= 0: return [p]
	var pos := fposmod(dash_offset * sc, total)
	var di := 0
	var rem := pat[0] * sc
	while pos > 0:
		if pos >= rem: pos -= rem; di = (di + 1) % pat.size(); rem = pat[di] * sc
		else: rem -= pos; pos = 0
	var cur := PackedVector2Array()
	var on := di % 2 == 0
	if on: cur.append(p[0])
	for i in range(1, p.size()):
		var a := p[i - 1]; var b := p[i]
		var l := a.distance_to(b)
		var s := 0.0
		while l - s > rem:
			s += rem
			var q := a.lerp(b, s / l)
			if on: cur.append(q); out.append(cur); cur = PackedVector2Array()
			else: cur = PackedVector2Array([q])
			on = not on
			di = (di + 1) % pat.size(); rem = pat[di] * sc
		rem -= l - s
		if on: cur.append(b)
	if on and cur.size() > 1: out.append(cur)
	return out

# ---------------------------------------------------------------- forme veloci
func circle(x: float, y: float, r: float) -> void:
	if (not _clip.is_empty() and not _nel_clip(Rect2(t * Vector2(x, y), Vector2.ZERO).grow(r * _scale() + 1))) or not (_fill is Color):
		begin_path(); arc(x, y, r, 0, TAU); fill(); return
	var c: Color = _fill; c.a *= global_alpha
	if c.a <= 0.002 or r <= 0: return
	var n := _segs(r * _scale(), TAU)
	var pts := PackedVector2Array(); pts.resize(n + 1)
	pts[0] = t * Vector2(x, y)
	for i in n: pts[i + 1] = t * Vector2(x + cos(TAU * i / n) * r, y + sin(TAU * i / n) * r)
	var idx := PackedInt32Array(); idx.resize(n * 3)
	for i in n: idx[3 * i] = 0; idx[3 * i + 1] = 1 + i; idx[3 * i + 2] = 1 + (i + 1) % n
	_tri(_target(), pts, idx, c)

# ---------------------------------------------------------------- ritaglio
static var _clip_noti := {}
func clip() -> void:
	_flush_sub()
	var polys: Array = []
	for s in _subs:
		if (s[0] as PackedVector2Array).size() >= 3: polys.append(s[0])
	if _clip.is_empty(): _clip = polys
	else:
		var out: Array = []
		for a in _clip:
			for b in polys: out.append_array(Geometry2D.intersect_polygons(a, b))
		_clip = out
	if _clip.is_empty(): _clip = [PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])]
	if _clip.size() != 1: _clip_info = {}; return
	if Thread.is_main_thread():  # 0.13.3: i ritagli dell'HUD sono sempre gli stessi: il rettangolo interno si calcola una volta
		var h := hash(_clip[0])
		if not _clip_noti.has(h):
			if _clip_noti.size() > 200: _clip_noti.clear()
			_clip_noti[h] = {poly = _clip[0], q = 0}
		_clip_info = _clip_noti[h]
	else: _clip_info = {poly = _clip[0], q = 0}

## r (spazio dell'elemento) sta tutto dentro il ritaglio? Se sì si disegna senza ritagliare: stesso risultato, molto meno lavoro.
## Poligono convesso: rettangolo interno. Non convesso: dopo 48 domande si fa una griglia 48×48 di celle sicuramente interne
## (centro dentro e nessun lato vicino); le celle toccate da un lato e le loro vicine restano "da ritagliare".
func _nel_clip(r: Rect2) -> bool:
	if _clip_info.is_empty(): return false
	var I := _clip_info
	if not I.has("in"): I.in = _dentro_rett(I.poly)
	var ri: Rect2 = I.in
	if ri.has_area(): return ri.encloses(r)
	I.q += 1
	if I.q < 48: return false
	if not I.has("g"): _griglia_clip(I)
	var g: PackedByteArray = I.g
	if g.is_empty(): return false
	var o: Vector2 = I.o; var c: float = I.c; var nx: int = I.nx; var ny: int = I.ny
	var x0 := floori((r.position.x - o.x) / c); var x1 := floori((r.end.x - o.x) / c)
	var y0 := floori((r.position.y - o.y) / c); var y1 := floori((r.end.y - o.y) / c)
	if x0 < 0 or y0 < 0 or x1 >= nx or y1 >= ny: return false
	if (x1 - x0 + 1) * (y1 - y0 + 1) > 16: return false
	for yy in range(y0, y1 + 1):
		for xx in range(x0, x1 + 1):
			if g[yy * nx + xx] == 0: return false
	return true
static func _griglia_clip(I: Dictionary) -> void:
	var p: PackedVector2Array = I.poly
	var bb := _bbox(p)
	var n := 48
	var c := maxf(bb.size.x, bb.size.y) / n
	if c <= 0: I.g = PackedByteArray(); return
	var nx := ceili(bb.size.x / c) + 1; var ny := ceili(bb.size.y / c) + 1
	var bordo := PackedByteArray(); bordo.resize(nx * ny)
	var m := p.size()
	for i in m:
		var a := p[i]; var b := p[(i + 1) % m]
		var passi := maxi(1, ceili(a.distance_to(b) / (c * 0.25)))
		for k in passi + 1:
			var q := a.lerp(b, float(k) / passi)
			var cx := floori((q.x - bb.position.x) / c); var cy := floori((q.y - bb.position.y) / c)
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var xx := cx + dx; var yy := cy + dy
					if xx >= 0 and yy >= 0 and xx < nx and yy < ny: bordo[yy * nx + xx] = 1
	var g := PackedByteArray(); g.resize(nx * ny)
	for yy in ny:
		for xx in nx:
			if bordo[yy * nx + xx] == 0 and Geometry2D.is_point_in_polygon(bb.position + Vector2((xx + .5) * c, (yy + .5) * c), p): g[yy * nx + xx] = 1
	I.g = g; I.o = bb.position; I.c = c; I.nx = nx; I.ny = ny
## il rettangolo più grande (centrato nel riquadro) tutto dentro un poligono convesso; vuoto se non è convesso
static func _dentro_rett(c: PackedVector2Array) -> Rect2:
	var n := c.size()
	if n < 3: return Rect2()
	var segno := 0.0
	for i in n:
		var a := c[i]; var b := c[(i + 1) % n]; var d := c[(i + 2) % n]
		var cr := (b - a).cross(d - b)
		if absf(cr) < 1e-9: continue
		if segno == 0: segno = signf(cr)
		elif signf(cr) != segno: return Rect2()
	var bb := _bbox(c)
	var k := 0.0; var passo := maxf(0.5, minf(bb.size.x, bb.size.y) / 64)
	while k < minf(bb.size.x, bb.size.y) / 2:
		var r := bb.grow(-k)
		if Geometry2D.is_point_in_polygon(r.position, c) and Geometry2D.is_point_in_polygon(r.end, c) and Geometry2D.is_point_in_polygon(Vector2(r.end.x, r.position.y), c) and Geometry2D.is_point_in_polygon(Vector2(r.position.x, r.end.y), c):
			return r.grow(-0.01)
		k += passo
	return Rect2()

func clip_path(p: PackedVector2Array) -> void:
	path(p, true); clip()

# ---------------------------------------------------------------- immagini
func draw_image(tex: Texture2D, dx: float, dy: float, dw := -1.0, dh := -1.0) -> void:
	if tex == null: return
	if registra: push_error("Ctx: draw_image in modo registra"); return
	if dw < 0: dw = tex.get_width(); dh = tex.get_height()
	flush()
	if misura: _segna(t * Rect2(dx, dy, dw, dh))
	RenderingServer.canvas_item_add_set_transform(_target(), t)
	RenderingServer.canvas_item_add_texture_rect(_target(), Rect2(dx, dy, dw, dh), tex.get_rid(), false, Color(1, 1, 1, global_alpha))
	RenderingServer.canvas_item_add_set_transform(_target(), Transform2D.IDENTITY)

func draw_image_region(tex: Texture2D, sx: float, sy: float, sw: float, sh: float, dx: float, dy: float, dw: float, dh: float) -> void:
	if tex == null: return
	flush()
	if not _clip.is_empty():  # G0.13: come nel browser, l'immagine rispetta il ritaglio (minimappa tonda)
		var q := PackedVector2Array([t * Vector2(dx, dy), t * Vector2(dx + dw, dy), t * Vector2(dx + dw, dy + dh), t * Vector2(dx, dy + dh)])
		if not _nel_clip(_bbox(q)):
			var inv := t.affine_inverse(); var ts := Vector2(tex.get_width(), tex.get_height())
			for c: PackedVector2Array in _clip:
				for pz: PackedVector2Array in Geometry2D.intersect_polygons(c, q):
					var uv := PackedVector2Array(); uv.resize(pz.size())
					for i in pz.size():
						var l := inv * pz[i]
						uv[i] = (Vector2(sx, sy) + (l - Vector2(dx, dy)) / Vector2(dw, dh) * Vector2(sw, sh)) / ts
					RenderingServer.canvas_item_add_polygon(_target(), pz, PackedColorArray([Color(1, 1, 1, global_alpha)]), uv, tex.get_rid())
			return
	if misura: _segna(t * Rect2(dx, dy, dw, dh))
	RenderingServer.canvas_item_add_set_transform(_target(), t)
	RenderingServer.canvas_item_add_texture_rect_region(_target(), Rect2(dx, dy, dw, dh), tex.get_rid(), Rect2(sx, sy, sw, sh), Color(1, 1, 1, global_alpha))
	RenderingServer.canvas_item_add_set_transform(_target(), Transform2D.IDENTITY)

# ---------------------------------------------------------------- testo
static var _fonts := {}
static var rubik: FontFile
static var bungee: FontFile

## font della web app: "600 26px Rubik, sans-serif", "160px Bungee, Impact"
func font(spec: String) -> void:
	_spec = spec
	if registra: return  # nel thread il font non si apre: il testo si disegna dopo (testi_riproduci)
	var k: Array = _fonts.get(spec, [])
	if k.is_empty():
		var w := 400
		var size := 10.0
		var bung := spec.contains("Bungee")
		for tok in spec.split(" "):
			if tok.ends_with("px"): size = float(tok.trim_suffix("px"))
			elif tok == "bold": w = 700
			elif tok.is_valid_int() and int(tok) >= 100: w = int(tok)
		k = [(Engine.get_main_loop().root.get_node("Furo").font_bungee() if bung else Engine.get_main_loop().root.get_node("Furo").font_rubik(w)), size]
		_fonts[spec] = k
	_font = k[0]; _font_size = k[1]

func _text_xf(s: String, x: float, y: float) -> Array:
	var sc := _scale() * oversample
	var px := maxi(1, int(round(_font_size * sc)))
	var k := _font_size / px  # da pixel del font a unità locali
	var wid := _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * k
	var ox := 0.0
	if text_align == 1: ox = -wid / 2
	elif text_align == 2: ox = -wid
	var asc := _font.get_ascent(px) * k; var des := _font.get_descent(px) * k
	var oy := 0.0
	if text_baseline == 1: oy = (asc - des) / 2
	elif text_baseline == 2: oy = asc
	elif text_baseline == 3: oy = -des
	if misura and not registra: _segna(t * Rect2(x + ox, y + oy - asc, wid, asc + des).grow(4))
	var xf := t.translated_local(Vector2(x + ox, y + oy)).scaled_local(Vector2(k, k))
	return [xf, px]

func measure_text(s: String) -> float:
	if _font == null: font("10px Rubik")
	var px := maxi(1, int(round(_font_size)))
	return _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * _font_size / px

## in modo registra il testo si tiene da parte (il font va disegnato dal thread principale): testi_riproduci() dopo riproduci()
var testi: Array = []
var _spec := ""
func testi_riproduci() -> void:
	var t0 := t
	for e in testi:
		font(e[0]); text_align = e[1]; text_baseline = e[2]; fill_style = e[3]; t = e[4]; global_alpha = 1.0; fill_text(e[5], e[6], e[7])
	t = t0; testi.clear()
func fill_text(s: String, x: float, y: float) -> void:
	if registra:
		var cc: Color = _fill if _fill is Color else Color.WHITE
		cc.a *= global_alpha; testi.append([_spec, text_align, text_baseline, cc, t, s, x, y]); return
	if _font == null: font("10px Rubik")
	var c: Color = _fill if _fill is Color else Color.WHITE
	c.a *= global_alpha
	var a := _text_xf(s, x, y)
	flush()
	RenderingServer.canvas_item_add_set_transform(_target(), a[0])
	_font.draw_string(_target(), Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, a[1], c)
	RenderingServer.canvas_item_add_set_transform(_target(), Transform2D.IDENTITY)

func stroke_text(s: String, x: float, y: float) -> void:
	if _font == null: font("10px Rubik")
	var c: Color = _stroke if _stroke is Color else Color.BLACK
	c.a *= global_alpha
	var a := _text_xf(s, x, y)
	var px: int = a[1]
	var ow := maxi(1, int(round(line_width * px / _font_size * OUTLINE_K)))
	flush()
	RenderingServer.canvas_item_add_set_transform(_target(), a[0])
	_font.draw_string_outline(_target(), Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ow, c)
	RenderingServer.canvas_item_add_set_transform(_target(), Transform2D.IDENTITY)

# ---------------------------------------------------------------- sfumature e motivi
static func linear(x0: float, y0: float, x1: float, y1: float) -> Grad:
	var g := Grad.new(); g.radial = false; g.a = Vector2(x0, y0); g.b = Vector2(x1, y1); return g

static func radial(x0: float, y0: float, r0: float, x1: float, y1: float, r1: float) -> Grad:
	var g := Grad.new(); g.radial = true; g.a = Vector2(x1, y1); g.r0 = r0; g.r1 = r1; return g

static func pattern(tex: Texture2D) -> Pat:
	var p := Pat.new(); p.tex = tex; return p


class Grad:
	extends RefCounted
	var radial := false
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var r0 := 0.0
	var r1 := 1.0
	var stops: Array = []  # [offset, Color]
	static var _tex := {}

	func add_color_stop(o: float, c: Variant) -> void:
		stops.append([o, Ctx.col(c) if c is String else c])

	func color_at(x: float) -> Color:
		if stops.is_empty(): return Color(0, 0, 0, 0)
		if x <= stops[0][0]: return stops[0][1]
		for i in range(1, stops.size()):
			if x <= stops[i][0]:
				var s0: Array = stops[i - 1]; var s1: Array = stops[i]
				var f: float = (x - s0[0]) / maxf(0.00001, s1[0] - s0[0])
				return (s0[1] as Color).lerp(s1[1], f)
		return stops[stops.size() - 1][1]

	func mid_color() -> Color: return color_at(0.5)

	func _key() -> String:
		var k := "r%.3f" % (r0 / maxf(r1, 0.0001)) if radial else "l"
		for s in stops: k += "|%.3f:%s" % [s[0], (s[1] as Color).to_html()]
		return k

	static var _tex_m := Mutex.new()  # le persone si dipingono anche nei thread
	func _texture() -> Texture2D:
		var k := _key()
		_tex_m.lock()
		var tx: Texture2D = _tex.get(k)
		_tex_m.unlock()
		if tx: return tx
		# texture native di Godot (prima pixel per pixel in GDScript: ~10 ms per ogni sfumatura tonda nuova).
		# Radiale: quadrato di 4·r1 per lato, t = distanza dal centro in raggi r1 (fill_to a 1/4 del lato); la sfumatura parte a r0/r1.
		# Lineare: la striscia copre t da -2 a 3. Le tappe si spostano di conseguenza; prima e dopo l'ultima tappa il colore resta fermo.
		var gr := Gradient.new(); var rr := r0 / maxf(r1, 0.0001) if radial else 0.0
		var offs := PackedFloat32Array(); var cols := PackedColorArray()
		for s in stops:
			var o: float = clampf(s[0], 0.0, 1.0)
			offs.append(rr + o * (1.0 - rr) if radial else (o + 2.0) / 5.0); cols.append(s[1])
		if offs.is_empty(): offs.append(0.0); cols.append(Color(0, 0, 0, 0))
		gr.offsets = offs; gr.colors = cols
		var tex: Texture2D
		if radial:
			var g2 := GradientTexture2D.new(); g2.gradient = gr; g2.width = 128; g2.height = 128; g2.fill = GradientTexture2D.FILL_RADIAL
			g2.fill_from = Vector2(0.5, 0.5); g2.fill_to = Vector2(0.75, 0.5); tex = g2
		else:
			var g1 := GradientTexture1D.new(); g1.gradient = gr; g1.width = 1024; tex = g1
		var ct := CanvasTexture.new()
		ct.diffuse_texture = tex
		ct.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		ct.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
		_tex_m.lock(); _tex[k] = ct; _tex_m.unlock()
		return ct

	## coordinate di texture per i punti (spazio elemento); inv = da elemento a spazio utente
	func uv(pts: PackedVector2Array, inv: Transform2D, uvs: PackedVector2Array) -> Texture2D:
		uv_coords(pts, inv, uvs)
		return _texture()
	func uv_coords(pts: PackedVector2Array, inv: Transform2D, uvs: PackedVector2Array) -> void:
		if radial:
			for i in pts.size():
				var u := (inv * pts[i] - a) / (4.0 * r1)
				uvs[i] = u + Vector2(0.5, 0.5)
		else:
			var d := b - a
			var l2 := maxf(d.length_squared(), 0.000001)
			for i in pts.size():
				var tt := (inv * pts[i] - a).dot(d) / l2
				uvs[i] = Vector2((tt + 2.0) / 5.0, 0.5)


class Pat:
	extends RefCounted
	var tex: Texture2D
	var xf := Transform2D.IDENTITY
	var _ct: CanvasTexture

	func set_transform(x: Transform2D) -> void: xf = x
	func mid_color() -> Color: return Color(0.5, 0.5, 0.5)

	func uv(pts: PackedVector2Array, inv: Transform2D, uvs: PackedVector2Array) -> Texture2D:
		if _ct == null:
			_ct = CanvasTexture.new(); _ct.diffuse_texture = tex
			_ct.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			_ct.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var ix := xf.affine_inverse()
		var sz := Vector2(tex.get_width(), tex.get_height())
		for i in pts.size(): uvs[i] = (ix * (inv * pts[i])) / sz
		return _ct
