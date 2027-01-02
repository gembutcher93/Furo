extends Node
## core.js della web app tradotto in GDScript, funzione per funzione: dati della mappa, griglie, collisioni,
## vegetazione, animali, grafo stradale, giocatore, auto e traffico, pedoni, input, update e camera.
## Unità come nella web app: 10 px = 1 m (PXM), coordinate di data.json × U. Il disegno è in g1_disegno.gd.
## Gli script in scripts/g/ si estendono uno dopo l'altro nell'ordine dei moduli della web app; l'autoload G è l'ultimo.

const U := 5.0
const PXM := 10.0
const CS := 1000.0
const BCS := 500.0
const PI2 := 6.283

var D: Dictionary
var WX := 0.0
var WY := 0.0
var GW := 0
var GH := 0
var BGW := 0
var BGH := 0

## un elemento della mappa (aree, acque, strade, ferrovie, edifici, tettoie, ostacoli)
class F:
	var marc := -1.0  # G0.12: marciapiede per lato in px scelto con l'editor (-1 = come la web app: 11 px sulle strade di città)
	var id := 0
	var asp := 0  # 0.13.6: numero suo e stabile di un palazzo, per l'aspetto (id è un contatore: cambia se si aggiunge una strada)
	var L := 0
	var t := 0
	var o := 0.0
	var p := PackedFloat32Array()
	var pv := PackedVector2Array()  # gli stessi punti come Vector2 (per disegnare)
	var bb := PackedFloat32Array([0, 0, 0, 0])
	var stamp := 0
	var cls := ""
	var pr := 0
	var w := 0.0
	var ow := 0
	var name := ""
	var urb := 0
	var pw := 0.0
	var cut := false
	var k := 0
	var ri := 0
	var ang := 0.0
	var cx := 0.0
	var cy := 0.0
	var hl := 0.0
	var hw := 0.0
	var area := 0.0
	var rect := false
	var fuel := false
	var col := ""
	var por = null
	var sp := ""
	var kind = null
	var hard := false
	var alt := INF   # 0.13.4: altezza in m di un ostacolo (add_solid); alt2 = al capo opposto (muri che cambiano altezza)
	var alt2 := INF
	var tables: Array = []
	var obb_done := false
	var bande: Array = []  # indice a fasce per i poligoni grandi (pip veloce, stesso risultato)
	var banda_h := 0.0
	var rdi := -1  # indice nei dati (D.R, D.B, D.SQ): le correzioni dell'editor li cercano così (0.30)
	var bi := -1
	var si := -1
	var pav := ""  # pavimento della piazza scelto nell'editor
	var flat = null  # Callable: tetto piatto disegnato a parte (ospedale, 0.25)
	var sd = null  # ombre dei gradini (0.31)
	var steep = null  # tratti in salita (0.31)
	var vr = null  # raggio libero sui vertici (drive_core)

## giocatore, auto, pedoni, animali, nemici: oggetti come quelli della web app
## srnd della web app (intro.js): generatore di Park-Miller
class Srnd:
	var s := 1
	func _init(seed: int) -> void: s = absi(seed) % 2147483646 + 1
	func n() -> float:
		s = s * 16807 % 2147483647
		return s / 2147483647.0
class E:
	var x := 0.0
	var y := 0.0
	var a := 0.0
	var vx := 0.0
	var vy := 0.0
	var sp := 0.0
	var lv := -1
	var br = null
	var br_set := false
	var ai := ""
	var police := false
	var model := ""
	var color := ""
	var acc := 0.0
	var max := 0.0
	var e := 0
	var dir := 1
	var k := 1
	var stuck := 0.0
	var rev := 0.0
	var rev_steer := 1.0
	var path = null
	var pi := 0
	var path_t := 0.0
	var last_fs = null
	var walk := 0.0
	var hp := 100.0
	var max_hp := 100.0
	var state := ""
	var t := 0.0
	var seed := 0.0
	var fx := 0.0
	var fy := 0.0
	var side := 1
	var temper := ""
	var cd := 0.0
	var atk := 0.0
	var wind := 0.0
	var hurt := 0.0
	var shirt := ""
	var hair := ""
	var look = null
	var type := ""
	var moving := false
	var ha := 0.0
	var heli := false
	var alt := 0.0
	var in_car = null
	var last_hurt := -99.0
	var hit_cd := 0.0
	var money := 0
	var name := ""
	var weapon := 0
	var inv := {}
	var atk_cd := 0.0
	var lying := false
	var sit := false
	var salto = null   # 0.13.4: salto in corso (gp_salto), z = m sopra il terreno, pausa = fermo dopo una caduta
	var z := 0.0
	var pausa := 0.0
	var keep := false  # non sparisce quando è lontana (furgoni delle missioni, Panda, 0.23)
	var plane := false
	var slp := 0.0  # pendenza sotto i piedi (0.31)
	var run := 0.0
	var lean := 0.0
	var fiato := 0.0
	var res := 0.0  # secondi dall'ultimo passo (0.13.3: chi è lontano si muove a passi alterni, il 3D anticipa la posizione)
	var tk := -1  # tratto della meta (ped_target)
	var tg := Vector2.ZERO
	var top := false  # pedone disegnato sopra i tetti
	var tet := false
	var x_: Dictionary = {}  # campi rari

# ------------------------------------------------------------------ utilità
static func clamp_(v: float, a: float, b: float) -> float: return a if v < a else (b if v > b else v)
static func pick(a: Array): return a[randi() % a.size()]
static func ang_diff(a: float, b: float) -> float:
	var d := a - b
	while d > PI: d -= TAU
	while d < -PI: d += TAU
	return d
static func _u32(v: int) -> int: return v & 0xFFFFFFFF
static func _i32(v: int) -> int:
	v &= 0xFFFFFFFF
	return v - 0x100000000 if v >= 0x80000000 else v
static func _imul(a: int, b: int) -> int: return _i32((a & 0xFFFFFFFF) * (b & 0xFFFFFFFF))
## hash della web app (Math.imul), stessi numeri: tutto modulo 2^32 senza chiamate (in GDScript costano)
static func h2(x: float, y: float) -> float:
	var n: int = (int(x) * 374761393 + int(y) * 668265263) & 0xFFFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
	n = n ^ (n >> 16)
	return n / 4294967296.0
static func dec(a: Array, s: int) -> PackedFloat32Array:
	var n := (a.size() - s) / 2
	var o := PackedFloat32Array(); o.resize(n * 2)
	var x := 0.0; var y := 0.0
	for i in n:
		x += a[s + 2 * i]; y += a[s + 2 * i + 1]
		o[2 * i] = x * U; o[2 * i + 1] = y * U
	return o
static func bb_of(p: PackedFloat32Array) -> PackedFloat32Array:
	var x0 := 1e12; var y0 := 1e12; var x1 := -1e12; var y1 := -1e12
	for i in range(0, p.size(), 2):
		var x := p[i]; var y := p[i + 1]
		if x < x0: x0 = x
		if x > x1: x1 = x
		if y < y0: y0 = y
		if y > y1: y1 = y
	return PackedFloat32Array([x0, y0, x1, y1])
static func to_v2(p: PackedFloat32Array) -> PackedVector2Array:
	var o := PackedVector2Array(); o.resize(p.size() / 2)
	for i in o.size(): o[i] = Vector2(p[2 * i], p[2 * i + 1])
	return o
## c'è un segmento della polilinea p più vicino di sqrt(lim) a (x, y)? (seg_d2 in linea: in GDScript le chiamate costano)
static func _seg_vicino(p: PackedFloat32Array, x: float, y: float, lim: float) -> bool:
	var r := sqrt(lim)
	var ax := p[0]; var ay := p[1]
	for i in range(2, p.size(), 2):
		var bx := p[i]; var by := p[i + 1]
		if not ((x < ax - r and x < bx - r) or (x > ax + r and x > bx + r) or (y < ay - r and y < by - r) or (y > ay + r and y > by + r)):
			var dx := bx - ax; var dy := by - ay; var L := dx * dx + dy * dy
			if L == 0: L = 1
			var t := clampf(((x - ax) * dx + (y - ay) * dy) / L, 0, 1)
			var qx := ax + t * dx - x; var qy := ay + t * dy - y
			if qx * qx + qy * qy < lim: return true
		ax = bx; ay = by
	return false
static func seg_d2(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> float:
	var dx := bx - ax; var dy := by - ay
	var L := dx * dx + dy * dy
	if L == 0: L = 1
	var t := clamp_(((px - ax) * dx + (py - ay) * dy) / L, 0, 1)
	var qx := ax + t * dx - px; var qy := ay + t * dy - py
	return qx * qx + qy * qy
static func pip(p: PackedFloat32Array, x: float, y: float) -> bool:
	var c := false
	var n := p.size() / 2
	var j := n - 1
	for i in n:
		var xi := p[2 * i]; var yi := p[2 * i + 1]; var xj := p[2 * j]; var yj := p[2 * j + 1]
		if ((yi > y) != (yj > y)) and (x < (xj - xi) * (y - yi) / (yj - yi) + xi): c = not c
		j = i
	return c

## pip con indice a fasce orizzontali: per i poligoni con tanti vertici guarda solo i lati che attraversano la fascia di y
static func pip_f(f: F, x: float, y: float) -> bool:
	var p := f.p
	var n := p.size() / 2
	if n < 48: return pip(p, x, y)
	if f.bande.is_empty():
		var nb := clampi(n / 8, 8, 512)
		f.banda_h = maxf(0.001, (f.bb[3] - f.bb[1]) / nb)
		f.bande.resize(nb)
		for b in nb: f.bande[b] = PackedInt32Array()
		var j0 := n - 1
		for i in n:
			var ya := minf(p[2 * i + 1], p[2 * j0 + 1]); var yb := maxf(p[2 * i + 1], p[2 * j0 + 1])
			for b in range(clampi(int((ya - f.bb[1]) / f.banda_h), 0, nb - 1), clampi(int((yb - f.bb[1]) / f.banda_h), 0, nb - 1) + 1):
				f.bande[b].append(i)
			j0 = i
	if y < f.bb[1] or y > f.bb[3]: return false
	var lista: PackedInt32Array = f.bande[clampi(int((y - f.bb[1]) / f.banda_h), 0, f.bande.size() - 1)]
	var c := false
	for i in lista:
		var j := i - 1 if i > 0 else n - 1
		var xi := p[2 * i]; var yi := p[2 * i + 1]; var xj := p[2 * j]; var yj := p[2 * j + 1]
		if ((yi > y) != (yj > y)) and (x < (xj - xi) * (y - yi) / (yj - yi) + xi): c = not c
	return c

# ------------------------------------------------------------------ rilievi
var HG: Dictionary
var HGB: PackedByteArray
var HGV: PackedByteArray
var HCELL := 0.0
func h_valid(i: int) -> int: return (HGV[i >> 3] >> (7 - (i & 7))) & 1
## 0.31: il terreno ritoccato con l'editor (correzioni 'terreno' e 'livello') si somma all'altimetria
func h_at(x: float, y: float) -> float: return h_at0(x, y) + (terr_d(x, y) if TERR_ON and TERR_BB.has_point(Vector2(x, y)) else 0.0)
func terr_d(x: float, y: float) -> float:
	var c := TERR_CELL; var gx := x / c - .5; var gy := y / c - .5; var i := floori(gx); var j := floori(gy); var fx := gx - i; var fy := gy - j
	var c0 := j * 65536 + i
	var d: float = (TERR_I.get(c0, 0.0) * (1 - fx) + TERR_I.get(c0 + 1, 0.0) * fx) * (1 - fy) + (TERR_I.get(c0 + 65536, 0.0) * (1 - fx) + TERR_I.get(c0 + 65537, 0.0) * fx) * fy
	for q in TERR_Q:
		var b: PackedFloat32Array = q.bb; var m := 30.0 if q.sc else 0.0
		if x < b[0] - m or x > b[2] + m or y < b[1] - m or y > b[3] + m: continue
		if pip(q.p, x, y): d += q.h; continue
		if q.sc:
			var e := 1e18; var qp: PackedFloat32Array = q.p
			for k in range(0, qp.size(), 2):
				var k2 := (k + 2) % qp.size()
				e = minf(e, seg_d2(x, y, qp[k], qp[k + 1], qp[k2], qp[k2 + 1]))
			e = sqrt(e)
			if e < 30: d += q.h * (1 - e / 30)
	return d
var _hgw := 0; var _hgh := 0; var _hgmn := 0.0; var _hgst := 0.0  # HG.w, h, mn, st
func h_at0(x: float, y: float) -> float:
	var w := _hgw; var hh := _hgh
	var gx := clamp_(x / HCELL, 0, w - 1.001); var gy := clamp_(y / HCELL, 0, hh - 1.001)
	var ix := int(gx); var iy := int(gy); var fx := gx - ix; var fy := gy - iy; var i := iy * w + ix
	return _hgmn + _hgst * ((HGB[i] * (1 - fx) + HGB[i + 1] * fx) * (1 - fy) + (HGB[i + w] * (1 - fx) + HGB[i + w + 1] * fx) * fy)

## Quote vere (G0.7): TINITALY 1.1 dell'INGV, griglia da tools/quote.py (data/quote.bin, passo 40 m, decimetri sopra QMN).
## HG/h_at restano quelli della web app (guida e pedoni in salita identici a Resolza); quota() e pendenza() sono pronte
## per quando la guida userà le pendenze vere.
var QW := 0
var QH := 0
var QC := 400.0  # passo in unità del gioco (px)
var QMN := 0.0
var QB := PackedByteArray()
var ombre := true  # interruttore nelle Impostazioni (g5)
var ombre_img: Image  # ombreggiatura a 20 m (data/ombre.rilievo), letta nel thread della mappa
## 0.13.3, prova prestazioni: pezzi spenti (ombre, suolo, logica, hud, audio, pers…) e cosa è successo nel fotogramma (blocchi, personaggi,
## piastrelle, interni); eventi_prima = il fotogramma precedente, quello che il dt di adesso misura
var prove := {}
var eventi: PackedStringArray = []
var eventi_prima: PackedStringArray = []
func ev(s: String) -> void: eventi.append(s)
## 0.13.4: lo stesso, ma solo se il lavoro cominciato a t0 (µs) è durato almeno min_ms
func ev_t(s: String, t0: int, min_ms := 1.0) -> void:
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	if ms >= min_ms: eventi.append("%s %.1f ms" % [s, ms])
## ms del fotogramma misurato dal dt di adesso: logica, mondo, HUD, città 3D (Main); perché = eventi + questi numeri + l'attesa (schermo e GPU)
var tempi_prima := [0.0, 0.0, 0.0, 0.0]
var sezioni_prima := {}
## 0.14.2: la sezione che ha pesato di più nel fotogramma misurato dal dt di adesso
func colpevole(ms: float) -> String:
	var T := tempi_prima; var att := maxf(0, ms - T[0] - T[1] - T[2] - T[3]); var m: float = maxf(maxf(maxf(T[0], T[1]), maxf(T[2], T[3])), att)
	if m == att: return "attesa: schermo o GPU"
	if m == T[2]: return "HUD"
	if m == T[3]: return "città 3D"
	var k0 := ""; var v0 := 0.0
	for k: String in sezioni_prima: if k not in ["c3d", "hud", "audio"] and k.begins_with("r_") == (m == T[1]) and sezioni_prima[k] > v0: k0 = k; v0 = sezioni_prima[k]
	return ("mondo: " if m == T[1] else "logica: ") + (k0 if k0 != "" else "altro")
func perche(ms: float) -> String:
	var T := tempi_prima
	var s := "logica %.1f, mondo %.1f, HUD %.1f, città 3D %.1f, attesa %.1f ms" % [T[0], T[1], T[2], T[3], maxf(0, ms - T[0] - T[1] - T[2] - T[3])]
	var ks := sezioni_prima.keys().filter(func(k) -> bool: return k != "c3d" and k != "hud"); ks.sort_custom(func(a, b) -> bool: return sezioni_prima[a] > sezioni_prima[b])
	return ", ".join([colpevole(ms)] + Array(eventi_prima)) + " (" + s + ("; " + ", ".join(ks.slice(0, 3).map(func(k) -> String: return "%s %.1f" % [k, sezioni_prima[k]])) if ks.size() else "") + ")"
func carica_quote() -> void:
	var d := FileAccess.get_file_as_bytes("res://data/quote.bin").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	if d.size() < 20 or d.slice(0, 4).get_string_from_ascii() != "FQ01": push_error("quote.bin non valido"); return
	QW = d.decode_u32(4); QH = d.decode_u32(8); QC = d.decode_float(12) * PXM; QMN = d.decode_float(16)
	QB = d.slice(20)
	ombre_img = Image.new(); ombre_img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/ombre.rilievo"))
func _q(i: int, j: int) -> float: return QB.decode_u16((clampi(j, 0, QH - 1) * QW + clampi(i, 0, QW - 1)) * 2) * 0.1
## quota in metri sul livello del mare nel punto (x, y) del gioco (px), interpolata
func quota(x: float, y: float) -> float:
	if QW == 0: return 0.0
	return quota0(x, y) + _ritocco(x, y)
## ritocchi dell'editor (celle3d) sommati alla quota
func _ritocco(x: float, y: float) -> float:
	if TERR3D.is_empty() or not TERR3D_BB.has_point(Vector2(x, y)): return 0.0
	var c := TERR_CELL; var gx := x / c - .5; var gy := y / c - .5; var i := floori(gx); var j := floori(gy); var fx := gx - i; var fy := gy - j
	var g := func(a: int, b: int) -> float: return TERR3D.get(str(a) + "," + str(b), 0.0)
	return (g.call(i, j) * (1 - fx) + g.call(i + 1, j) * fx) * (1 - fy) + (g.call(i, j + 1) * (1 - fx) + g.call(i + 1, j + 1) * fx) * fy
func quota_hud(x: float, y: float) -> float: return quota0(x, y)
func quota0(x: float, y: float) -> float:
	if QW == 0: return 0.0
	var gx := clampf(x / QC, 0, QW - 1.001); var gy := clampf(y / QC, 0, QH - 1.001)
	var i := int(gx); var j := int(gy); var fx := gx - i; var fy := gy - j
	return QMN + (_q(i, j) * (1 - fx) + _q(i + 1, j) * fx) * (1 - fy) + (_q(i, j + 1) * (1 - fx) + _q(i + 1, j + 1) * fx) * fy
## pendenza nel punto (x, y): Vector2 con la salita in metri per metro lungo x e lungo y (length() = pendenza, 0,1 = 10%)
func pendenza(x: float, y: float) -> Vector2:
	var e := QC * 0.5
	return Vector2(quota(x + e, y) - quota(x - e, y), quota(x, y + e) - quota(x, y - e)) / (2 * e / PXM)

# ------------------------------------------------------------------ griglie (sparse: chiave → array)
var grid := {}
var fid := 0
const EMPTY: Array = []
func gi(cx: int, cy: int) -> int:
	return (clampi(cy, -1, GH - 2) + 1) * GW + clampi(cx, -1, GW - 2) + 1
func cell(i: int) -> Array: return grid.get(i, EMPTY)
## pezzo di polilinea (al massimo 16 punti) con il suo riquadro: serve solo a trovare in fretta i segmenti vicini
class Pz:
	var f: F
	var i0 := 0  # primo punto del pezzo nella polilinea intera
	var lim := 0.0
	var p := PackedFloat32Array()
	var bb := PackedFloat32Array()
var road_grid := {}   # celle CS -> pezzi di strade
var river_grid := {}  # celle CS -> pezzi di fiumi (t=1)
static func _pz_largo(a: Pz, r: float) -> Pz:
	var z := Pz.new(); z.f = a.f; z.i0 = a.i0; z.p = a.p; z.bb = _largo(a.bb, r); return z
static func _largo(b: PackedFloat32Array, r: float) -> PackedFloat32Array: return PackedFloat32Array([b[0] - r, b[1] - r, b[2] + r, b[3] + r])
static func pezzi(f: F, pad: float) -> Array:
	var out: Array = []
	var p := f.p
	var n := p.size() / 2
	var i := 0
	while i < n - 1:
		var j := mini(i + 16, n - 1)
		var z := Pz.new(); z.f = f; z.i0 = i; z.p = p.slice(2 * i, 2 * j + 2)
		var b := bb_of(z.p); b[0] -= pad; b[1] -= pad; b[2] += pad; b[3] += pad; z.bb = b
		out.append(z)
		i = j
	return out
func _metti(g: Dictionary, z: Pz, cs: float, w: int) -> void:
	var b := z.bb
	if w == 0:
		for y in range(maxi(floori(b[1] / cs), -1), mini(floori(b[3] / cs), GH - 2) + 1):
			for x in range(maxi(floori(b[0] / cs), -1), mini(floori(b[2] / cs), GW - 2) + 1):
				var i := gi(x, y)
				if not g.has(i): g[i] = []
				g[i].append(z)
	else:
		for y in range(maxi(0, floori(b[1] / cs)), mini(BGH - 1, floori(b[3] / cs)) + 1):
			for x in range(maxi(0, floori(b[0] / cs)), mini(BGW - 1, floori(b[2] / cs)) + 1):
				var i := y * w + x
				if not g.has(i): g[i] = []
				g[i].append(z)

## griglie per tipo (L): stessi elementi di grid, senza scorrere gli altri
var gridL := [{}, {}, {}, {}, {}, {}]
func cell_l(L: int, i: int) -> Array: return gridL[L].get(i, EMPTY)
func each_cell(b: PackedFloat32Array, fn: Callable) -> void:
	var x0 := floori(b[0] / CS); var x1 := floori(b[2] / CS); var y0 := floori(b[1] / CS); var y1 := floori(b[3] / CS)
	for y in range(maxi(y0, -1), mini(y1, GH - 2) + 1):
		for x in range(maxi(x0, -1), mini(x1, GW - 2) + 1): fn.call(gi(x, y))
func add_f(f: F) -> F:
	f.id = fid; fid += 1; f.stamp = 0
	var x0 := floori(f.bb[0] / CS); var x1 := floori(f.bb[2] / CS); var y0 := floori(f.bb[1] / CS); var y1 := floori(f.bb[3] / CS)
	for y in range(maxi(y0, -1), mini(y1, GH - 2) + 1):
		for x in range(maxi(x0, -1), mini(x1, GW - 2) + 1):
			var i := gi(x, y)
			if not grid.has(i): grid[i] = []
			grid[i].append(f)
			var gl: Dictionary = gridL[f.L]
			if not gl.has(i): gl[i] = []
			gl[i].append(f)
	return f

const AREA_ORDER := {9: 0.0, 13: 0.5, 12: 1.0, 3: 1.0, 10: 2.0, 11: 2.0, 1: 3.0, 2: 4.0, 7: 5.0, 4: 6.0, 6: 7.0, 5: 8.0, 0: 9.0, 8: 10.0}
const AREA_COL := {10: "#6f7a3c", 11: "#a39e92", 12: "#9fae5c", 0: "#3f7fa6", 1: "#86aa55", 2: "#3d6a33", 3: "#b8a660", 4: "#a39d92", 5: "#5f9e48", 6: "#7d7d7a", 7: "#8d9c6e", 8: "#55b9da", 9: "#b3ad9a", 13: "#c4b9a4"}
## rettangolo orientato di un poligono (asse lungo = u)
static func obb_of(f: F) -> void:
	var p := f.p
	var bl := 0.0; var ang := 0.0
	var n := p.size() / 2
	for i in n:
		var j := (i + 1) % n
		var dx := p[2 * j] - p[2 * i]; var dy := p[2 * j + 1] - p[2 * i + 1]; var l := dx * dx + dy * dy
		if l > bl: bl = l; ang = atan2(dy, dx)
	var ux := cos(ang); var uy := sin(ang)
	var a0 := 1e12; var a1 := -1e12; var b0 := 1e12; var b1 := -1e12
	for i in n:
		var a := p[2 * i] * ux + p[2 * i + 1] * uy; var bb := -p[2 * i] * uy + p[2 * i + 1] * ux
		if a < a0: a0 = a
		if a > a1: a1 = a
		if bb < b0: b0 = bb
		if bb > b1: b1 = bb
	var ca := (a0 + a1) / 2; var cb := (b0 + b1) / 2
	var hl := (a1 - a0) / 2; var hw := (b1 - b0) / 2; var ar := 0.0
	for i in n:
		var j := (i + 1) % n
		ar += p[2 * i] * p[2 * j + 1] - p[2 * j] * p[2 * i + 1]
	f.ang = ang; f.cx = ca * ux - cb * uy; f.cy = ca * uy + cb * ux; f.hl = hl; f.hw = hw; f.area = absf(ar / 2)
	f.rect = f.area / (4 * hl * hw + 1) > 0.82
	if hw > hl: f.ang = ang + PI / 2; f.hl = hw; f.hw = hl
	f.obb_done = true
const PRIO := {motorway = 7, trunk = 7, footway = 0, path = 0, cycleway = 0, steps = 0, track = 1, service = 2, pedestrian = 3, living_street = 4, residential = 4, unclassified = 4, tertiary_link = 5, tertiary = 5, secondary_link = 6, secondary = 6, primary_link = 7, primary = 7}
const ROADCOL := {0: "#d4c6a4", 1: "#ad8f60", 2: "#4a4c51", 3: "#c9b795", 4: "#3f4146", 5: "#3c3e43", 6: "#393b40", 7: "#36383d"}
const ROOFS := ["#b5583a", "#a24c33", "#c06a43", "#9c5a3e", "#b8714e", "#a8452f", "#b9633f", "#97503a"]
var ROADS: Array[F] = []
var BLDS: Array[F] = []
var TETTOIE: Array[F] = []
func add_tettoia(p: PackedFloat32Array, fuel: bool, col := "") -> F:
	var f := F.new(); f.L = 5; f.fuel = fuel; f.col = col; f.p = p; f.pv = to_v2(p); f.bb = bb_of(p); obb_of(f)
	add_f(f); TETTOIE.append(f); return f
var bgrid := {}
## 0.14.2: le stesse liste, ma per riquadri da 10 m: solo chi tocca quel riquadro, nello stesso ordine (i riquadri da 50 m in centro hanno
## decine di case e centinaia di muri, e si guardavano tutti a ogni prova). Si riempiono quando servono e solo dal thread che comanda
## (_filo: quello del caricamento, poi il principale); gli altri thread leggono le liste da 50 m. Il risultato è lo stesso.
const FINE := 100.0
var _filo := -1
var _fini: Array[Dictionary] = [{}, {}, {}, {}]  # case e ostacoli, carreggiate, passaggi pedonali, muraglioni
func fine(n: int, grossa: Dictionary, x: float, y: float) -> Array:
	if OS.get_thread_caller_id() != _filo: return grossa.get(floori(y / BCS) * BGW + floori(x / BCS), EMPTY)
	var i := floori(x / FINE); var j := floori(y / FINE); var k := j * 65536 + i; var v = _fini[n].get(k)
	if v != null: return v
	var out: Array = []; var x0 := i * FINE - 1; var y0 := j * FINE - 1; var x1 := x0 + FINE + 2; var y1 := y0 + FINE + 2
	for e in grossa.get(floori(y / BCS) * BGW + floori(x / BCS), EMPTY):
		if n == 3:
			if minf(e[0], e[2]) - 12 > x1 or maxf(e[0], e[2]) + 12 < x0 or minf(e[1], e[3]) - 12 > y1 or maxf(e[1], e[3]) + 12 < y0: continue
		else:
			var b: PackedFloat32Array = e.bb
			if b[0] > x1 or b[2] < x0 or b[1] > y1 or b[3] < y0: continue
		out.append(e)
	if out.is_empty(): out = EMPTY
	_fini[n][k] = out; return out
func bcell(x: float, y: float) -> Array: return bgrid.get(floori(y / BCS) * BGW + floori(x / BCS), EMPTY)
func bg_add(f: F) -> F:
	if _fini[0].size(): _fini[0].clear()
	var b := f.bb
	for y in range(maxi(0, floori(b[1] / BCS)), mini(BGH - 1, floori(b[3] / BCS)) + 1):
		for x in range(maxi(0, floori(b[0] / BCS)), mini(BGW - 1, floori(b[2] / BCS)) + 1):
			var i := y * BGW + x
			if not bgrid.has(i): bgrid[i] = []
			bgrid[i].append(f)
	return f
## ostacoli invisibili (ringhiere, sedute, pilastri, panchine)
## alt = altezza in m (0.13.4): fino a 1,2 si scavalca, fino a 2 ci si arrampica, INF = non si passa. alt2: altezza al capo opposto
## del rettangolo di box_poly, per i muri che salgono o scendono (nel mezzo si interpola)
func add_solid(p: PackedFloat32Array, alt := INF, alt2 := -1.0) -> F:
	var f := F.new(); f.alt = alt; f.alt2 = alt if alt2 < 0 else alt2; f.p = p; f.pv = to_v2(p); f.bb = bb_of(p); f.hard = true
	return bg_add(f)
func alt_di(f: F, x: float, y: float) -> float:
	if f.alt == f.alt2: return f.alt
	var a := Vector2(f.p[0], f.p[1]); var d := Vector2(f.p[2], f.p[3]) - a
	return lerpf(f.alt, f.alt2, clampf((Vector2(x, y) - a).dot(d) / d.length_squared(), 0, 1))
## altezze degli ostacoli con uno stile o un nome (muri dell'editor e oggetti posati); "altezza" nei dati vince
const ALTEZZE := {siepe = 1.1, muro = 1.8, muretto = .8, ringhiera = 1.0, recinzione = 1.6, panchina = .5, fontana = .55, cespuglio = .8, cassonetto = 1.1, tavolino = .8}
static func box_poly(cx: float, cy: float, a: float, hl: float, hw: float) -> PackedFloat32Array:
	var c := cos(a); var s := sin(a); var p := PackedFloat32Array(); p.resize(8)
	var k := 0
	for uv in [[-hl, -hw], [hl, -hw], [hl, hw], [-hl, hw]]:
		p[2 * k] = cx + uv[0] * c - uv[1] * s; p[2 * k + 1] = cy + uv[0] * s + uv[1] * c; k += 1
	return p

# ------------------------------------------------------------------ portici
class Portico:
	var terr := false  # 0.15.2: sopra c'è una terrazza scoperta (gza_partenza), non il palazzo
	var cx := 0.0
	var cy := 0.0
	var x := 0.0
	var y := 0.0
	var c := 0.0
	var s := 0.0
	var ox := 0.0
	var oy := 0.0
	var hl := 0.0
	var hw := 0.0
	var dout := 0.0
	var r := 0.0
	var sp := 0.0
	var open := 0.0
	var it_pav := RID()   # elementi disegnati una volta (g1_disegno)
	var it_bld := RID()
	var it_slab := RID()
	var it_top := RID()
	var mod := -1.0
	var ang := 0.0
	var k := 1
	var blds: Array = []
	var slab := PackedFloat32Array()
var PORTICI: Array = []
var citta3d := 0  # 0 = 2D, 1 = città 3D di giorno, 2 = al tramonto (Impostazioni; prima in g5_storia)
var PU := 0.0
var PV := 0.0
func portico_at(x: float, y: float):
	for P: Portico in PORTICI:
		if absf(x - P.cx) > P.r or absf(y - P.cy) > P.r: continue
		var dx := x - P.cx; var dy := y - P.cy
		PU = dx * P.c + dy * P.s; PV = dx * P.ox + dy * P.oy
		if absf(PU) < P.hl and absf(PV) < P.hw: return P
	return null
func pillar_hit(P: Portico) -> bool: return PV > P.hw - 7 and absf(fmod(PU + P.hl, P.sp) - P.sp / 2) < 3.5
var SOLID_H := INF  # 0.13.4: altezza in m di quello che ha toccato l'ultimo solid_at (vale solo se ha risposto sì)
var SOLID_HARD := false  # l'ultimo solid_at ha toccato un ostacolo duro (muro, ringhiera, portico) e non solo un edificio
func solid_at(x: float, y: float, car := false) -> bool:
	SOLID_HARD = true; SOLID_H = INF
	if not (x > 20 and y > 20 and x < WX - 20 and y < WY - 20): return true
	if PORTICI.size():
		var P_ = portico_at(x, y)
		if P_: return true if car else pillar_hit(P_)
	SOLID_HARD = false
	var hit := false
	for f: F in fine(0, bgrid, x, y):
		var b := f.bb
		if x < b[0] or x > b[2] or y < b[1] or y > b[3]: continue
		if pip_f(f, x, y):
			if f.hard: SOLID_HARD = true; SOLID_H = INF if hit else alt_di(f, x, y); return true
			hit = true
	return (car or not ped_at(x, y)) if hit else false

# ------------------------------------------------------------------ passaggi pedonali
const PEDW := {steps = 15.0, footway = 12.0, path = 12.0, pedestrian = 12.0, cycleway = 12.0}
var PEDFIX: Array = [[30506, 25430, 23]]  # P('scala.vicolo_studio')
var pgrid := {}
func ped_at(x: float, y: float):
	for z: Pz in fine(2, pgrid, x, y):
		var b := z.bb
		if x < b[0] or x > b[2] or y < b[1] or y > b[3]: continue
		var p := z.p; var lim := z.f.pw * z.f.pw
		if _seg_vicino(p, x, y, lim): return z.f
	return null
var agrid := {}
func on_road_at(x: float, y: float) -> bool:
	for z: Pz in road_grid.get(gi(floori(x / CS), floori(y / CS)), EMPTY):
		var b := z.bb; var f := z.f; var m := f.w / 2 + 12 - 160
		if x < b[0] - m or x > b[2] + m or y < b[1] - m or y > b[3] + m: continue
		var lim := (f.w / 2 + 12) ** 2; var p := z.p
		if _seg_vicino(p, x, y, lim): return true
	return false
func area_at(x: float, y: float) -> int:
	if not (x > 0 and y > 0 and x < WX and y < WY): return -1
	var r := -1
	for f: F in agrid.get(floori(y / BCS) * BGW + floori(x / BCS), EMPTY):
		var b := f.bb
		if x < b[0] or x > b[2] or y < b[1] or y > b[3]: continue
		if pip_f(f, x, y):
			if f.t != 2: return 0
			r = 2
	if r < 0:
		for z: Pz in river_grid.get(gi(floori(x / CS), floori(y / CS)), EMPTY):
			if true:
				var b := z.bb
				if x < b[0] or x > b[2] or y < b[1] or y > b[3]: continue
				var p := z.p
				for i in range(2, p.size(), 2):
					if seg_d2(x, y, p[i - 2], p[i - 1], p[i], p[i + 1]) < 1600: return 0
	return r
func water_at(x: float, y: float) -> bool: return area_at(x, y) == 0 and not on_road_at(x, y)
var drive_grid := {}
func on_drive_road_at(x: float, y: float) -> bool:
	for z: Pz in fine(1, drive_grid, x, y):
		var b := z.bb
		if x < b[0] or x > b[2] or y < b[1] or y > b[3]: continue
		if _seg_vicino(z.p, x, y, z.lim): return true
	return false
func slope_at(x: float, y: float) -> float:
	var w: int = HG.w; var hh: int = HG.h
	var i := clampi(roundi(x / HCELL), 0, w - 1); var j := clampi(roundi(y / HCELL), 0, hh - 1)
	var g := func(a: int, b: int) -> float: return HGB[clampi(b, 0, hh - 1) * w + clampi(a, 0, w - 1)] * HG.st
	return Vector2(g.call(i + 1, j) - g.call(i - 1, j), g.call(i, j + 1) - g.call(i, j - 1)).length() / (2 * HG.c)

# ------------------------------------------------------------------ ponti e sottopassi
class Bridge:
	var cx := 0.0
	var cy := 0.0
	var ux := 0.0
	var uy := 0.0
	var ang := 0.0
	var lh := 0.0
	var w := 0.0
	var wh := 0.0
	var zh := 0.0
	var pr := 0
	var st := 0
var BRIDGES: Array = []
var bridge_grid := {}
var BU := 0.0
var BV := 0.0
func BRIDGE(x1: float, y1: float, x2: float, y2: float, cls: String, wm := 0.0) -> Bridge:
	var dx := x2 - x1; var dy := y2 - y1; var L := sqrt(dx * dx + dy * dy)
	if L == 0: L = 1
	var w: float = (wm if wm else D.rw[(D.cls as Array).find(cls)]) * PXM
	var B := Bridge.new(); B.cx = (x1 + x2) / 2; B.cy = (y1 + y2) / 2; B.ux = dx / L; B.uy = dy / L; B.ang = atan2(dy, dx)
	B.lh = L / 2 + 10; B.w = w; B.wh = w / 2 + 11; B.pr = PRIO[cls]; B.zh = B.wh + 30
	var r := Vector2(B.lh + 60, B.zh + 40).length()
	for cy in range(floori((B.cy - r) / CS), floori((B.cy + r) / CS) + 1):
		for cx in range(floori((B.cx - r) / CS), floori((B.cx + r) / CS) + 1):
			var k := gi(cx, cy)
			if not bridge_grid.has(k): bridge_grid[k] = []
			bridge_grid[k].append(B)
	BRIDGES.append(B); return B
func bridge_at(x: float, y: float):
	var c: Array = bridge_grid.get(gi(floori(x / CS), floori(y / CS)), EMPTY)
	for B: Bridge in c:
		var rx := x - B.cx; var ry := y - B.cy; var u := rx * B.ux + ry * B.uy; var v := ry * B.ux - rx * B.uy
		if absf(u) < B.lh and absf(v) < B.zh: BU = u; BV = v; return B
	return null
func upd_lv(o: E) -> void:
	var B = bridge_at(o.x, o.y)
	if not B: o.lv = -1; o.br = null; o.br_set = true; return
	if o.br != B:
		o.lv = (1 if absf(BV) < B.wh else 0) if not o.br_set else (1 if absf(BU) / B.lh > absf(BV) / B.zh else 0)
		o.br = B; o.br_set = true
func br_blk(o: E, x: float, y: float, r: float) -> bool:
	var B = o.br
	if not B or o.lv < 0: return false
	var rx: float = x - B.cx; var ry: float = y - B.cy; var u: float = absf(rx * B.ux + ry * B.uy); var v: float = absf(ry * B.ux - rx * B.uy)
	# sopra: la ringhiera è un rettangolo dritto, ma i ponti lunghi curvano: lungo la mezzeria della strada del ponte non blocca
	return (u < B.lh and v > B.wh - r and v < B.zh + 40 and not drive_core(x, y, B.pr)) if o.lv == 1 else (v < B.wh + r and u > B.lh - 4 - r and u < B.lh + 60)
func lv_clash(a: E, b: E) -> bool: return a.br != null and a.br == b.br and a.lv >= 0 and b.lv >= 0 and a.lv != b.lv
var cur_o: E = null
## zone rialzate (piazza Cantareddu): {p, bb, allow: Callable}
var RAISED: Array = []
var MURETTI3D: Array = []  # 0.13.4: muretti che ferma chi va a piedi, da vedere anche in 3D [x0, y0, x1, y1 (px), largo, alto (m), colore]
## corridoio delle strade carrabili (0.26): nelle vie strette le case di OSM sporgono sulla carreggiata. Lungo la mezzeria,
## per 1,7 m a destra e a sinistra (2,8 m intorno ai vertici e agli incroci), gli edifici non fermano le auto (muri, ringhiere e portici sì)
const DRIVE_CORE := 17.0
func drive_core(x: float, y: float, pr := -1) -> bool:
	for z: Pz in fine(1, drive_grid, x, y):
		var f := z.f; var b := z.bb
		if x < b[0] or x > b[2] or y < b[1] or y > b[3] or f.pr < 4 or (pr >= 0 and f.pr != pr): continue
		var r := f.w / 2 if pr >= 0 else minf(f.w / 2, DRIVE_CORE)
		if _seg_vicino(z.p, x, y, r * r): return true
		if pr < 0:
			if f.vr == null: f.vr = vertex_r(f.p)
			var vr: PackedFloat32Array = f.vr; var p := z.p; var i0 := z.i0
			for i in range(0, p.size(), 2):
				var dx := x - p[i]; var dy := y - p[i + 1]
				if dx * dx + dy * dy < vr[i0 + (i >> 1)]: return true
	return false
## raggio libero (al quadrato) su ogni vertice: 2,8 m, 3,6 m dove la strada gira più di 60 gradi
static func vertex_r(p: PackedFloat32Array) -> PackedFloat32Array:
	var n := p.size() / 2; var r := PackedFloat32Array(); r.resize(n); r.fill(784)
	for k in range(1, n - 1):
		var a1 := atan2(p[2 * k + 1] - p[2 * k - 1], p[2 * k] - p[2 * k - 2]); var a2 := atan2(p[2 * k + 3] - p[2 * k + 1], p[2 * k + 2] - p[2 * k])
		if absf(ang_diff(a2, a1)) > 1.05: r[k] = 1296
	return r
## G0.10: la parte di palazzo che arriva a terra coincide con la collisione del 2D. Dalla 0.26 lungo le strade carrabili
## c'è un corridoio (G.drive_core: 1,7 m per parte dalla mezzeria, 2,8–3,6 m sui vertici) dove le case di OSM non fermano
## le auto: qui si toglie dal contorno. Restituisce i pezzi rimasti in px, oppure [] se il palazzo non tocca nessun corridoio.
func corridoi_vicini(bb: PackedFloat32Array) -> Array:
	var visti := {}; var out: Array = []
	for cy in range(floori((bb[1] - 40) / CS), floori((bb[3] + 40) / CS) + 1):
		for cx in range(floori((bb[0] - 40) / CS), floori((bb[2] + 40) / CS) + 1):
			for r in cell(gi(cx, cy)):
				if r.L != 2 or r.pr < 4 or visti.has(r): continue
				visti[r] = true
				var rr := minf(r.w / 2, DRIVE_CORE); var p: PackedFloat32Array = r.p; var vr := vertex_r(p)
				var polys: Array = []
				for i in range(0, p.size() - 2, 2):
					var a := Vector2(p[i], p[i + 1]); var b := Vector2(p[i + 2], p[i + 3])
					if maxf(a.x, b.x) < bb[0] - 40 or minf(a.x, b.x) > bb[2] + 40 or maxf(a.y, b.y) < bb[1] - 40 or minf(a.y, b.y) > bb[3] + 40: continue
					polys.append_array(Geometry2D.offset_polyline(PackedVector2Array([a, b]), rr, Geometry2D.JOIN_MITER, Geometry2D.END_BUTT))
				for i in range(0, p.size(), 2):
					var c := Vector2(p[i], p[i + 1]); var rv := sqrt(vr[i >> 1])
					if c.x < bb[0] - rv or c.x > bb[2] + rv or c.y < bb[1] - rv or c.y > bb[3] + rv: continue
					var cerchio := PackedVector2Array()
					for k in 8: cerchio.append(c + Vector2(cos(TAU * (k + .5) / 8), sin(TAU * (k + .5) / 8)) * rv)  # ottagono: spigoli dritti sulla facciata
					polys.append(cerchio)
				out.append_array(polys)
	return out
func senza_corridoio(f) -> Array:
	var cor := corridoi_vicini(f.bb)
	if cor.is_empty(): return []
	var pezzi: Array = [f.pv]; var toccato := false
	for c in cor:
		var nuovi: Array = []
		for q in pezzi:
			if Geometry2D.intersect_polygons(q, c).is_empty(): nuovi.append(q); continue
			toccato = true
			for r in Geometry2D.clip_polygons(q, c):
				if r.size() >= 3: nuovi.append(r)
		pezzi = nuovi
	if not toccato: return []
	# niente buchi (un corridoio tutto dentro la casa): si tengono solo i contorni esterni
	var fuori: Array = []
	for q in pezzi:
		var buco := false
		for o in pezzi:
			if o != q and Geometry2D.is_point_in_polygon(q[0], o): buco = true; break
		if not buco: fuori.append(q)
	return fuori
func car_blocked(x: float, y: float) -> bool:
	if INT: return not int_free(x, y, 1, true)
	if solid_at(x, y, true) and (SOLID_HARD or not drive_core(x, y)): return true
	for z in RAISED:
		var b: PackedFloat32Array = z.bb
		if x > b[0] and x < b[2] and y > b[1] and y < b[3] and pip(z.p, x, y) and not z.allow.call(x, y) and not on_drive_road_at(x, y): return true
	if cur_o and cur_o.br and br_blk(cur_o, x, y, 0): return true
	# sulla carreggiata le prove sotto danno tutte "libero": si fa prima questa (stesso risultato, molto meno lavoro)
	if on_drive_road_at(x, y): return false
	var s = ped_at(x, y)
	if s and s.cls == "steps":
		var ok := false
		for z in RAISED:
			if z.allow.call(x, y): ok = true; break
		if not ok: return true
	if area_at(x, y) == 0: return true
	if veg_c(x, y) != 3 and forest_at(x, y): return true
	return false
func free_circle(x: float, y: float, r: float) -> bool:
	if INT: return int_free(x, y, r)
	if cur_o and cur_o.br and br_blk(cur_o, x, y, r): return false
	return not _sol(x - r, y - r) and not _sol(x + r, y - r) and not _sol(x - r, y + r) and not _sol(x + r, y + r) and not _sol(x, y) and not water_at(x, y)
## 0.13.4: altezza di quello che ferma un cerchio (le stesse prove di free_circle più i tronchi): 0 = libero, INF = non si scavalca
func ostacolo(x: float, y: float, r: float) -> float:
	if INT: return 0.0 if int_free(x, y, r) else INF
	var h := 0.0
	for i in 5:
		if _sol(x + OST_X[i] * r, y + OST_Y[i] * r):
			h = maxf(h, SOLID_H)
			if h == INF: return h
	return INF if (cur_o and cur_o.br and br_blk(cur_o, x, y, r)) or trunk_hit(x, y, 6) or water_at(x, y) else h
const OST_X := [0, -1, 1, -1, 1]
const OST_Y := [0, -1, -1, 1, 1]
func _sol(x: float, y: float) -> bool: return not cel(x, y) & 2 and solid_at(x, y)

# ------------------------------------------------------------------ vegetazione
var VG: Dictionary
var VEG: PackedByteArray
var VCELL := 0.0
static func vnoise(x: float, y: float) -> float:
	var ix := floorf(x); var iy := floorf(y); var fx := x - ix; var fy := y - iy
	var sx := fx * fx * (3 - 2 * fx); var sy := fy * fy * (3 - 2 * fy)
	var a := h2(ix, iy); var b := h2(ix + 1, iy); var c := h2(ix, iy + 1); var d := h2(ix + 1, iy + 1)
	return (a + (b - a) * sx) * (1 - sy) + (c + (d - c) * sx) * sy
func veg_f(x: float, y: float) -> float:
	var w: int = VG.w
	var gx := clamp_(x / VCELL, 0, w - 1.001); var gy := clamp_(y / VCELL, 0, VG.h - 1.001)
	var ix := int(gx); var iy := int(gy); var fx := gx - ix; var fy := gy - iy; var i := iy * w + ix
	return (((VEG[i] >> 4) * (1 - fx) + (VEG[i + 1] >> 4) * fx) * (1 - fy) + ((VEG[i + w] >> 4) * (1 - fx) + (VEG[i + w + 1] >> 4) * fx) * fy) / 15.0
## confini morbidi (0.23): ogni classe ha un peso = bilineare delle 4 celle vicine più un rumore suo a due scale; vince il più alto
## (la classe 6, bosco, per i confini vale come la macchia)
func veg_c(x: float, y: float) -> int:
	var wx := x + (vnoise(x / 900, y / 900) - .5) * 360; var wy := y + (vnoise(x / 900 + 31, y / 900 + 17) - .5) * 360
	var w: int = VG.w
	var gx := clamp_(wx / VCELL, 0, w - 1.001); var gy := clamp_(wy / VCELL, 0, VG.h - 1.001)
	var ix := int(gx); var iy := int(gy); var fx := gx - ix; var fy := gy - iy; var i := iy * w + ix
	var cc := [VEG[i] & 15, VEG[i + 1] & 15, VEG[i + w] & 15, VEG[i + w + 1] & 15]
	var ww := [(1 - fx) * (1 - fy), fx * (1 - fy), (1 - fx) * fy, fx * fy]
	var C: Array = []; var S: Array = []
	for q in 4:
		var c: int = 2 if cc[q] == 6 else cc[q]
		var k := C.find(c)
		if k < 0: C.append(c); S.append(ww[q])
		else: S[k] += ww[q]
	if C.size() == 1: return C[0]
	var b := 0; var bs := -1e9
	for k in C.size():
		var c: int = C[k]
		var v: float = S[k] + (vnoise(x / 240 + c * 13.1, y / 240 + c * 7.7) - .5) * .62 + (vnoise(x / 55 + c * 5.3, y / 55 + c * 3.1) - .5) * .26
		if v > bs: bs = v; b = k
	return C[b]
func forest_v(x: float, y: float) -> float:
	return veg_f(x, y) + (vnoise(x / 260 + 7, y / 260) - .5) * 0.5 + (vnoise(x / 70, y / 70 + 3) - .5) * 0.2
func forest_at(x: float, y: float) -> bool: return forest_v(x, y) > 0.5

## campi, parcheggi, piscine, cimiteri, piazze e distributori: niente alberi finti sopra
func paved_at(x: float, y: float) -> bool:
	var ci := gi(floori(x / CS), floori(y / CS))
	for f: F in cell_l(5, ci):
		if f.fuel and absf(x - f.cx) < f.hl + f.hw + 60 and absf(y - f.cy) < f.hl + f.hw + 60: return true
	for f: F in cell_l(0, ci):
		var b := f.bb
		if f.L == 5 and f.fuel:
			if absf(x - f.cx) < f.hl + f.hw + 60 and absf(y - f.cy) < f.hl + f.hw + 60: return true
			continue
		if f.L != 0 or not (f.t >= 5 and f.t <= 8 or f.t == 13) or x < b[0] or x > b[2] or y < b[1] or y > b[3]: continue
		if pip_f(f, x, y): return true
	return false

# alberi: posizioni per cella (calcolate nei thread da g1_disegno), tronchi per le collisioni
var tree_cells := {}  # ci -> {trees: PackedFloat32Array [x,y,r,tipo...], trunks: PackedFloat32Array [x,y,r...]}
var REALT := {}
func trunks_near(x: float, y: float, R: float, fn: Callable) -> void:
	var cx := floori(x / CS); var cy := floori(y / CS)
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			var t = tree_cells.get(gi(cx + ox, cy + oy))
			if not t: continue
			var k: PackedFloat32Array = t.trunks
			for i in range(0, k.size(), 3):
				if absf(k[i] - x) < R and absf(k[i + 1] - y) < R: fn.call(k[i], k[i + 1], k[i + 2])
func trunk_hit(x: float, y: float, r: float) -> bool:
	var cx := floori(x / CS); var cy := floori(y / CS)
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			var t = tree_cells.get(gi(cx + ox, cy + oy))
			if not t: continue
			var k: PackedFloat32Array = t.trunks
			for i in range(0, k.size(), 3):
				if absf(k[i] - x) < 60 and absf(k[i + 1] - y) < 60 and Vector2(k[i] - x, k[i + 1] - y).length() < k[i + 2] + r: return true
	return false

# ------------------------------------------------------------------ animali
var animals: Array[E] = []
func make_animal(type: String, x: float, y: float) -> E:
	var A: Array = {boar = [55, 70], sheep = [14, 32], cow = [80, 22], hare = [10, 60], partridge = [8, 20], dog = [999, 80]}[type]
	var a := E.new(); a.type = type; a.x = x; a.y = y; a.a = randf() * 6.28; a.hp = A[0]; a.max_hp = A[0]; a.sp = A[1]
	a.state = "wander"; a.t = randf() * 3; a.walk = 0; a.cd = 0; a.hurt = 0; a.seed = randf() * 999
	a.color = pick(["#f1ede4", "#7a4a2a", "#2a2422"]) if type == "cow" else ""
	return a
func spawn_animals() -> void:
	if INT: return
	for i in range(animals.size() - 1, -1, -1):
		var a := animals[i]
		if Vector2(a.x - player.x, a.y - player.y).length() > 1700 or (a.state == "dead" and a.t <= 0): animals.remove_at(i)
	var alive := 0
	for a in animals:
		if a.state != "dead": alive += 1
	if alive >= 14: return
	for k in 3:
		var an := randf() * 6.283; var r := 450 + randf() * 700; var x := player.x + cos(an) * r; var y := player.y + sin(an) * r
		if on_road_at(x, y) or solid_at(x, y) or area_at(x, y) == 0: continue
		if forest_at(x, y):
			if randf() < 0.35: animals.append(make_animal("boar", x, y))
			return
		var cl := veg_c(x, y)
		if cl == 0 and randf() < 0.25:
			var n := 3 + int(randf() * 5)
			for j in n:
				var px := x + (randf() - .5) * 90; var py := y + (randf() - .5) * 90
				if not solid_at(px, py): animals.append(make_animal("sheep", px, py))
			return
		if (cl == 0 or cl == 5) and randf() < 0.12:
			var n := 1 + int(randf() * 3)
			for j in n: animals.append(make_animal("cow", x + (randf() - .5) * 120, y + (randf() - .5) * 120))
			return
func animal_free(a: E, x: float, y: float) -> bool:
	if solid_at(x, y) or water_at(x, y): return false
	if a.type == "boar" and a.state == "wander" and not forest_at(x, y): return false
	if a.type != "boar" and a.state == "wander" and on_road_at(x, y): return false
	return true
func update_animals(dt: float) -> void:
	for a in animals:
		if a.state == "dead": a.t -= dt; continue
		a.hurt = maxf(0, a.hurt - dt); a.cd -= dt
		var dx := player.x - a.x; var dy := player.y - a.y; var d := Vector2(dx, dy).length()
		if d == 0: d = 1
		var sp := 0.0
		if player.in_car and not aloft():
			var s := Vector2(player.in_car.vx, player.in_car.vy).length()
			if d < (30 if a.type == "cow" else 22) and s > 60:
				kill_animal(a, true)
				if a.type == "cow": player.in_car.vx *= .55; player.in_car.vy *= .55
				continue
		if a.type == "boar":
			if a.state == "wander" and not player.in_car and d < 150 and a.hp > a.max_hp * .35: a.state = "charge"
			if a.state == "charge":
				if player.in_car or d > 420: a.state = "wander"
				else:
					a.a = atan2(dy, dx); sp = 140
					if d < 20 and a.cd <= 0:
						a.cd = 1.1; player.hp -= 9 + randf() * 5; player.last_hurt = time; sfx("hurt"); flash_hurt(); sfx("grunt")
						var nx := player.x + dx / d * 16; var ny := player.y + dy / d * 16
						if free_circle(nx, ny, 7): player.x = nx; player.y = ny
						a.state = "back"; a.t = 0.55
			elif a.state == "back":
				a.t -= dt; a.a = atan2(-dy, -dx); sp = 90
				if a.t <= 0: a.state = "charge"
			elif a.state == "flee":
				a.t -= dt; a.a = atan2(-dy, -dx); sp = 150
				if a.t <= 0: a.state = "wander"
		elif a.state == "flee":
			a.t -= dt; a.a = atan2(-dy, -dx); sp = 60.0 if a.type == "cow" else 95.0
			if a.t <= 0: a.state = "wander"
		elif d < (220 if player.in_car else 110): a.state = "flee"; a.t = 2.5
		if a.state == "wander":
			a.t -= dt
			if a.t <= 0: a.t = 2 + randf() * 4; a.moving = randf() < .6; a.a += (randf() - .5) * 2.4
			sp = a.sp * .5 if a.moving else 0.0
		if sp > 0:
			var nx := a.x + cos(a.a) * sp * dt; var ny := a.y + sin(a.a) * sp * dt
			if animal_free(a, nx, ny): a.x = nx; a.y = ny; a.walk += dt * sp * .25
			else: a.a += 1.8 + randf(); a.t = minf(a.t, .6)
func kill_animal(a: E, by_car: bool) -> void:
	a.state = "dead"; a.t = 40; sfx("down")
	if a.type == "boar": give_money(12, "Cinghiale")
	elif not by_car or randf() < .5: crime(1)
func hit_animals(hit: Callable, dmg: float) -> bool:
	var any := false
	for a in animals:
		if a.state == "dead" or not hit.call(a): continue
		any = true; a.hp -= dmg; a.hurt = .2
		if a.hp <= 0: kill_animal(a, false)
		elif a.type == "boar":
			if a.hp < a.max_hp * .35: a.state = "flee"; a.t = 4
			else: a.state = "charge"
		else: a.state = "flee"; a.t = 3
	return any

## in volo (elicottero, aereo) non si tocca niente a terra (0.26)
func aloft() -> bool:
	var v = player.in_car
	return v != null and (v.heli or v.plane) and v.alt > .06

# ------------------------------------------------------------------ soldi
var money_pop = null  # {t, txt}
func give_money(n: int, why := "") -> void:
	player.money = maxi(0, player.money + n)
	if n: money_pop = {t = 2.2, txt = ("+" if n > 0 else "") + str(n) + " €" + (" · " + why if why != "" else "")}

# ------------------------------------------------------------------ grafo stradale
var NODES := PackedFloat32Array()
var NN := 0
class Edge:
	var a := 0
	var b := 0
	var cls := ""
	var ow := 0
	var drive := 0
	var ped := 0
	var p := PackedFloat32Array()
	var n := 0
	var w := 0.0
	var len := 0.0
	var lane := 0.0   # corsia del traffico (gv_fluido.lane_off, 0.26; dalla 0.14.2 calcolata al caricamento), col 2D...
	var lane3 := 0.0  # ...e col 3D
var EDGES: Array[Edge] = []
var ADJ: Array = []  # [[e, dir], ...]
var egrid := {}
var ngrid := {}
func ep(E_: Edge, dir: int, k: int) -> Vector2:
	var i := k if dir > 0 else E_.n - 1 - k
	return Vector2(E_.p[2 * i], E_.p[2 * i + 1])
func nearest_drive_node(x: float, y: float) -> int:
	var best := -1; var bd := 1e18
	var cx := floori(x / CS); var cy := floori(y / CS)
	var r := 0
	while r < 40 and best < 0:
		for yy in range(cy - r, cy + r + 1):
			for xx in range(cx - r, cx + r + 1):
				for n in ngrid.get(gi(xx, yy), EMPTY):
					var ok := false
					for o in ADJ[n]:
						if EDGES[o[0]].drive: ok = true; break
					if not ok: continue
					var d := (NODES[2 * n] - x) ** 2 + (NODES[2 * n + 1] - y) ** 2
					if d < bd: bd = d; best = n
		r += 1
	return best
## A* per le volanti
func astar(s: int, t: int):
	if s < 0 or t < 0: return null
	var gS := {}; var came := {}; var came_e := {}; var closed := {}
	gS[s] = 0.0
	var tx := NODES[2 * t]; var ty := NODES[2 * t + 1]
	var H: Array = [[0.0, s]]
	var it := 0
	while H.size() and it < 6000:
		it += 1
		var u: int = _hpop(H)[1]
		if u == t: break
		if closed.has(u): continue
		closed[u] = true
		for o in ADJ[u]:
			var E_ := EDGES[o[0]]
			if not E_.drive: continue
			var v := E_.b if o[1] > 0 else E_.a
			var g: float = gS[u] + E_.len
			if g < gS.get(v, INF):
				gS[v] = g; came[v] = u; came_e[v] = o[0]
				_hpush(H, [g + Vector2(NODES[2 * v] - tx, NODES[2 * v + 1] - ty).length(), v])
	if not came.has(t) and s != t: return null
	var chain: Array = []
	var v := t
	while v != s: chain.append(v); v = came[v]
	chain.reverse()
	var way := PackedFloat32Array()
	var u := s
	for w in chain:
		var E_ := EDGES[came_e[w]]
		var dir := 1 if E_.a == u else -1
		for k in range(1, E_.n):
			var q := ep(E_, dir, k); way.append(q.x); way.append(q.y)
		u = w
	return way
static func _hpush(H: Array, x: Array) -> void:
	H.append(x)
	var i := H.size() - 1
	while i > 0:
		var p := (i - 1) >> 1
		if H[p][0] <= H[i][0]: break
		var tmp = H[p]; H[p] = H[i]; H[i] = tmp; i = p
static func _hpop(H: Array) -> Array:
	var top: Array = H[0]
	var l: Array = H.pop_back()
	if H.size():
		H[0] = l
		var i := 0
		while true:
			var a := 2 * i + 1; var b := a + 1; var m := i
			if a < H.size() and H[a][0] < H[m][0]: m = a
			if b < H.size() and H[b][0] < H[m][0]: m = b
			if m == i: break
			var tmp = H[m]; H[m] = H[i]; H[i] = tmp; i = m
	return top

# ------------------------------------------------------------------ stato
var SPAWN := {x = 0.0, y = 0.0, n = 0}
var player := E.new()
var cars: Array[E] = []
var peds: Array[E] = []
var wanted := 0
var last_crime := -99.0
var last_decay := 0.0
var time := 0.0
var bust_t := 0.0
var paused := true
var started := false
var spawn_t := 0.0
var INT = null  # interno in cui si trova il giocatore (interior.js)
const CARCOLS := ["#d23c3c", "#2f6fd6", "#e8c13a", "#3fae5a", "#e9e6df", "#2a2a2e", "#8e44ad", "#e67e22", "#5fb7c9", "#9a9a9a"]
const SHIRTS := ["#c0392b", "#2980b9", "#27ae60", "#8e44ad", "#f39c12", "#ecf0f1", "#34495e", "#d35400", "#16a085", "#7f8c8d"]
const HAIR := ["#2b1d14", "#4a3020", "#111", "#b08a4a", "#888"]
func pick_model() -> String:
	var r := randf()
	return "panda" if r < .34 else ("berlina" if r < .64 else ("pickup" if r < .76 else ("furgone" if r < .87 else "ape")))
func make_car(x: float, y: float, a: float, ai: String, color := "") -> E:
	var c := E.new(); c.x = x; c.y = y; c.a = a; c.ai = ai; c.police = ai == "police"
	c.model = "carabinieri" if ai == "police" else ("panda" if color != "" else pick_model())
	c.color = "#16233f" if ai == "police" else (color if color != "" else pick(CARCOLS))
	c.acc = 520.0 if ai == "police" else (300.0 if ai == "traffic" else 440.0)
	c.max = 390.0 if ai == "police" else (260.0 if ai == "traffic" else 370.0)
	c.e = 0; c.dir = 1; c.k = 1
	return c
const CARPTS: Array[Vector2] = [Vector2(21, 9), Vector2(21, -9), Vector2(-21, 9), Vector2(-21, -9), Vector2(21, 0), Vector2(-21, 0), Vector2(0, 10), Vector2(0, -10)]
func car_hits(x: float, y: float, a: float) -> bool:
	var ca := cos(a); var sa := sin(a); var fuori: bool = INT == null and (cur_o == null or cur_o.br == null)
	for p in CARPTS:
		var px := x + p.x * ca - p.y * sa; var py := y + p.x * sa + p.y * ca
		if fuori and cel(px, py) & 1: continue
		if car_blocked(px, py): return true
	return false

## 0.13.3: griglia delle collisioni a celle di 1 m, riempita quando serve e valida per tutta la partita (i dati sono fermi).
## Bit 1 = tutta la cella è carreggiata senza ostacoli (l'auto passa), bit 2 = nessun ostacolo per chi va a piedi. 0 = non si sa: si fa
## la prova vera. Le celle dicono solo "libero" quando è certo, quindi il risultato è lo stesso (DebugShot --bench lo controlla).
const CEL := 10.0
const CEL_R := 7.1  # raggio del cerchio che contiene la cella
var _celle := {}
var _zone := {}  # ostacoli sparsi (segmenti {x1, y1, x2, y2, r}) vicini a ogni riquadro da 50 m
func cel(x: float, y: float) -> int:
	var k := floori(y / CEL) * 131072 + floori(x / CEL)
	var v: int = _celle.get(k, -1)
	if v < 0: v = _cel_bit((floorf(x / CEL) + .5) * CEL, (floorf(y / CEL) + .5) * CEL); _celle[k] = v
	return v
## i moduli che estendono solid_at o car_blocked tolgono qui i loro bit
func _cel_bit(x: float, y: float) -> int:
	if not (x > 40 and y > 40 and x < WX - 40 and y < WY - 40): return 0
	for P: Portico in PORTICI:
		if absf(x - P.cx) <= P.r + CEL_R and absf(y - P.cy) <= P.r + CEL_R: return 0
	var casa := false
	for f: F in bcell(x, y):
		var b := f.bb
		if x < b[0] - CEL_R or x > b[2] + CEL_R or y < b[1] - CEL_R or y > b[3] + CEL_R: continue
		if poli_vicino(f.p, x, y, CEL_R):
			if f.hard: return 0
			casa = true
	if casa:  # dentro una casa ma tutta nel corridoio della strada (drive_core): l'auto passa
		for z: Pz in drive_grid.get(floori(y / BCS) * BGW + floori(x / BCS), EMPTY):
			var f := z.f
			if f.pr >= 4 and _seg_vicino(z.p, x, y, maxf(0, minf(f.w / 2, DRIVE_CORE) - CEL_R) ** 2): return 1
		return 0
	for z: Pz in drive_grid.get(floori(y / BCS) * BGW + floori(x / BCS), EMPTY):
		var b := z.bb
		if x < b[0] or x > b[2] or y < b[1] or y > b[3]: continue
		if _seg_vicino(z.p, x, y, (sqrt(z.lim) - CEL_R) ** 2): return 3
	return 2
## un segmento della lista passa a meno di r (più il suo r) dal punto; nome = chiave della lista
func _seg_zona(nome: String, lista: Array, x: float, y: float) -> bool:
	for s in _zona(nome, lista, x, y):
		if seg_d2(x, y, s[0], s[1], s[2], s[3]) < (s[4] + CEL_R) ** 2: return true
	return false
func _zona(nome: String, lista: Array, x: float, y: float) -> Array:
	# 0.15.0: gli altri thread (città 3D) non toccano la tabella: scritta mentre qualcuno la legge chiudeva Godot
	var mio := OS.get_thread_caller_id() == _filo; var k := nome + str(floori(y / BCS) * BGW + floori(x / BCS)) if mio else ""; var l = _zone.get(k) if mio else null
	if l == null:
		var c := Vector2(floorf(x / BCS) + .5, floorf(y / BCS) + .5) * BCS; l = []
		for s in lista:
			if Rect2(s[0], s[1], 0, 0).expand(Vector2(s[2], s[3])).grow(s[4] + CEL_R + BCS / 2).has_point(c): l.append(s)
		if mio: _zone[k] = l
	return l
## il punto è dentro il poligono o a meno di r dal bordo
static func poli_vicino(p: PackedFloat32Array, x: float, y: float, r: float) -> bool:
	if pip(p, x, y): return true
	var n := p.size(); var ax := p[n - 2]; var ay := p[n - 1]
	for i in range(0, n, 2):
		var bx := p[i]; var by := p[i + 1]
		if seg_d2(x, y, ax, ay, bx, by) < r * r: return true
		ax = bx; ay = by
	return false

# ------------------------------------------------------------------ fisica auto
func step_car(c: E, inp: Dictionary, dt: float) -> void:
	cur_o = null if INT else c
	step_car2(c, inp, dt)
	cur_o = null
	if not INT: upd_lv(c)
func step_car2(c: E, inp: Dictionary, dt: float) -> void:
	var fx := cos(c.a); var fy := sin(c.a); var fs := c.vx * fx + c.vy * fy; var lx := c.vx - fx * fs; var ly := c.vy - fy * fs
	var th: float = inp.throttle
	if th > 0: fs += (900.0 if fs < -5 else c.acc) * th * dt
	elif th < 0: fs += (-900.0 if fs > 5 else -260.0) * (-th) * dt
	else: fs -= fs * 1.2 * dt
	fs -= fs * 0.25 * dt
	if inp.hand: fs -= fs * 1.5 * dt
	var parked: bool = c != player.in_car and c.ai == ""
	# auto parcheggiata e ferma: niente cambia (stesso risultato, senza le prove di collisione)
	if parked and th == 0 and absf(c.vx) < 0.01 and absf(c.vy) < 0.01: c.vx = 0.0; c.vy = 0.0; c.sp = 0.0; return
	var sl := 0.0 if INT else (h_at(c.x + fx * 30, c.y + fy * 30) - h_at(c.x - fx * 30, c.y - fy * 30)) / 6
	if parked: fs *= exp(-8 * dt); lx *= exp(-8 * dt); ly *= exp(-8 * dt)
	else: fs -= 98 * sl * 3.4 * dt
	if sl > 0.02 and fs > 0: fs = minf(fs, c.max * (1 - clamp_((sl - 0.02) * 2.6, 0, 0.55)))
	if not INT and (c == player.in_car or c.ai == "police") and not on_road_at(c.x, c.y):
		var k := veg_c(c.x, c.y)
		fs -= fs * (2.6 if k == 2 else (1.0 if k == 1 else (0.0 if k == 3 else 0.6))) * dt
		if k == 2: fs = minf(fs, 150)
	fs = clamp_(fs, -130, c.max + 90)
	var sf := minf(1, absf(fs) / 110) * signf(fs)
	var na: float = c.a + inp.steer * (3.6 if inp.hand else 2.7) * sf * dt
	# traffico lontano dallo schermo: fisica semplificata, una sola prova al centro invece di 8 punti per 2-3 volte
	# (G0.6: Gem ha dato il permesso; vicino al giocatore resta tutto come la web app)
	if c.ai == "traffic" and c != player.in_car and lontano(c):
		var gl := exp(-9.0 * dt); var fx2 := cos(na); var fy2 := sin(na)
		var vx2 := fx2 * fs + lx * gl; var vy2 := fy2 * fs + ly * gl
		var nx2 := c.x + vx2 * dt; var ny2 := c.y + vy2 * dt
		if cel(nx2, ny2) & 1 or not car_blocked(nx2, ny2):
			c.a = na; c.vx = vx2; c.vy = vy2; c.x = nx2; c.y = ny2; c.sp = fs; return
	if na != c.a and not car_hits(c.x, c.y, na): c.a = na
	fx = cos(c.a); fy = sin(c.a)
	var g := exp(-(1.6 if inp.hand else 9.0) * dt); lx *= g; ly *= g
	c.vx = fx * fs + lx; c.vy = fy * fs + ly
	var nx := c.x + c.vx * dt; var ny := c.y + c.vy * dt
	if not car_hits(nx, ny, c.a): c.x = nx; c.y = ny
	elif not car_hits(nx, c.y, c.a): c.x = nx; c.vy *= -0.25; c.vx *= 0.85
	elif not car_hits(c.x, ny, c.a): c.y = ny; c.vx *= -0.25; c.vy *= 0.85
	else: c.vx *= -0.3; c.vy *= -0.3
	c.sp = fs

## fuori dalla vista dell'ultimo render con 250 px di margine (le auto vicine restano identiche alla web app)
var vista := Rect2()
func lontano(o: E) -> bool: return not vista.grow(250).has_point(Vector2(o.x, o.y))
var _dt6 := PackedFloat32Array([0, 0, 0, 0, 0, 0])  # gli ultimi sei passi (chi è fuori vista ne fa uno solo lungo)
var _passo := 0

# ------------------------------------------------------------------ IA traffico
const CRUISE := {motorway = 180, trunk = 170, primary = 150, primary_link = 110, secondary = 145, secondary_link = 110, tertiary = 125, tertiary_link = 100, unclassified = 115, residential = 95, living_street = 70}
func can_enter(o: Array) -> bool:
	var E_ := EDGES[o[0]]
	return E_.drive and (not E_.ow or o[1] == 1)
func next_edge(c: E) -> void:
	var E_ := EDGES[c.e]; var end := E_.b if c.dir > 0 else E_.a
	var opts: Array = []
	for o in ADJ[end]:
		if o[0] != c.e and can_enter(o): opts.append(o)
	if opts.is_empty(): c.dir = -c.dir; c.k = 1; return
	var o: Array = pick(opts); c.e = o[0]; c.dir = o[1]; c.k = 1
func traffic_target(c: E) -> Array:
	var E_ := EDGES[c.e]; var q := ep(E_, c.dir, c.k); var r := ep(E_, c.dir, c.k - 1)
	var dx := q.x - r.x; var dy := q.y - r.y; var l := Vector2(dx, dy).length()
	if l == 0: l = 1
	dx /= l; dy /= l
	var o := lane_off(E_)
	return [q.x - dy * o, q.y + dx * o, dx, dy]
## corsia del traffico (0.26): a destra sulle strade larghe; nelle vie strette (case vicine alla corsia) si va al centro
## (il conto è in gv_fluido._corsia)
func lane_off(E_: Edge) -> float: return E_.lane
func ai_traffic(c: E) -> Dictionary:
	var t := traffic_target(c)
	var g := 0
	while g < 4 and (Vector2(t[0] - c.x, t[1] - c.y).length() < 34 or (c.x - t[0]) * t[2] + (c.y - t[1]) * t[3] > 0):
		c.k += 1
		if c.k >= EDGES[c.e].n: next_edge(c)
		t = traffic_target(c); g += 1
	var d := ang_diff(atan2(t[1] - c.y, t[0] - c.x), c.a)
	var target: float = CRUISE.get(EDGES[c.e].cls, 90)
	if absf(d) > 0.45: target = minf(target, 60)
	var fx := cos(c.a); var fy := sin(c.a)
	target = davanti_tutti(c, fx, fy, target)
	var fs := c.vx * fx + c.vy * fy
	return {throttle = 0.75 if fs < target else (-0.7 if fs > target + 20 else 0.0), steer = clamp_(d * 2.5, -1, 1), hand = false}
func davanti_tutti(_c: E, _fx: float, _fy: float, target: float) -> float: return target  # gv_fluido
func pedoni_vicini(_c: E) -> Array: return peds
func _davanti(c: E, o: E, fx: float, fy: float, target: float) -> float:
	var rx := o.x - c.x; var ry := o.y - c.y
	if absf(rx) > 100 or absf(ry) > 100 or lv_clash(o, c): return target
	var ah := rx * fx + ry * fy
	if ah > 0 and ah < 90 and absf(-rx * fy + ry * fx) < 22: return minf(target, 0.0 if ah < 46 else 35.0)
	return target
func ai_police(c: E, dt: float) -> Dictionary:
	var tg: E = player.in_car if player.in_car else player
	var dx := tg.x - c.x; var dy := tg.y - c.y; var dist := Vector2(dx, dy).length(); var fs := c.vx * cos(c.a) + c.vy * sin(c.a)
	if wanted == 0: return {throttle = 0.0, steer = 0.0, hand = true}
	if c.rev > 0: c.rev -= dt; return {throttle = -1.0, steer = c.rev_steer, hand = false}
	if absf(fs) < 18 and dist > 70:
		c.stuck += dt
		if c.stuck > 1: c.rev = 0.8; c.stuck = 0; c.rev_steer = -1.0 if randf() < .5 else 1.0; c.path_t = 0
	else: c.stuck = 0
	var tx := tg.x; var ty := tg.y
	if dist > 320:
		c.path_t -= dt
		if c.path_t <= 0 or c.path == null:
			c.path_t = 1.5 + randf() * 0.5; c.path = astar(nearest_drive_node(c.x, c.y), nearest_drive_node(tg.x, tg.y)); c.pi = 0
			if c.path:
				var bi := 0; var bd := 1e18
				for i in range(0, mini(c.path.size(), 40), 2):
					var d: float = (c.path[i] - c.x) ** 2 + (c.path[i + 1] - c.y) ** 2
					if d < bd: bd = d; bi = i
				c.pi = bi
		if c.path:
			while c.pi < c.path.size() - 2 and Vector2(c.path[c.pi] - c.x, c.path[c.pi + 1] - c.y).length() < 55: c.pi += 2
			if c.pi < c.path.size(): tx = c.path[c.pi]; ty = c.path[c.pi + 1]
	var d := ang_diff(atan2(ty - c.y, tx - c.x), c.a)
	var slow := absf(d) > 0.9 and absf(fs) > 200
	return {throttle = ((-0.4 if slow else 1.0) if dist > 70 else (-1.0 if fs > 30 else 0.0)), steer = clamp_(d * 2.5, -1, 1), hand = false}

# ------------------------------------------------------------------ pedoni
func make_ped(x: float, y: float) -> E:
	var r := randf(); var sh: String = pick(SHIRTS); var hr: String = pick(HAIR)
	var p := E.new(); p.x = x; p.y = y; p.a = 0; p.sp = 20 + randf() * 14; p.state = "walk"; p.walk = randf() * 6
	p.shirt = sh; p.hair = hr; p.seed = randf() * 1000; p.e = -1; p.dir = 1; p.k = 1; p.side = -1 if randf() < .5 else 1
	p.hp = 30; p.max_hp = 30; p.temper = "rissoso" if r < .22 else ("pauroso" if r < .6 else "normale"); p.look = random_look(hr, sh)
	return p
## aspetto a caso per la gente in giro
func random_look(hr: String, sh: String) -> Dictionary:
	var fem := randf() < .5
	var MH := ["rasato", "corti", "cresta", "pelato", "undercut", "tirati", "sfumati", "ricci", "afro", "dreadlock", "corti", "sfumati"]
	var FH := ["lunghiLisci", "lunghiMossi", "coda", "chignon", "raccolti", "caschetto", "ricci", "afro", "lunghiLisci", "coda"]
	var L := {sex = "f" if fem else "m", skin = int(randf() * 6), hairHex = hr, hs = pick(FH if fem else MH), shirtHex = sh,
		top = pick(["maglietta", "maglietta", "maglietta", "felpa", "giubbotto", "canotta", "cappotto" if fem else "felpa"]),
		pants = int(randf() * 5), width = .92 + randf() * .16, h = .95 + randf() * .08}
	L.bottom = "gonna" if fem and randf() < .35 else 0
	L.beard = pick(["corta", "curata"]) if not fem and randf() < .3 else 0
	L.glasses = 1 if randf() < .12 else 0
	return L
func ped_off(E_: Edge) -> float:
	return E_.w * 0.3 if (E_.cls == "footway" or E_.cls == "pedestrian" or E_.cls == "path") else E_.w / 2 + 9
## meta sul bordo della strada; se lì c'è una casa (OSM le fa sporgere nelle vie strette) si stringe verso il centro (0.27).
## Si ricalcola solo quando cambia il tratto (p.tk)
func ped_target(p: E) -> Vector2:
	var key := p.e * 4096 + p.k * 2 + (1 if p.dir > 0 else 0) + (2048 if p.side > 0 else 0)
	if p.tk == key: return p.tg
	var E_ := EDGES[p.e]; var q := ep(E_, p.dir, p.k); var r := ep(E_, p.dir, p.k - 1)
	var dx := q.x - r.x; var dy := q.y - r.y; var l := Vector2(dx, dy).length()
	if l == 0: l = 1
	dx /= l; dy /= l
	var o := ped_off(E_) * p.side
	var t := q
	for f in [1.0, .7, .45, .2]:
		var x: float = q.x - dy * o * f; var y: float = q.y + dx * o * f
		if not solid_at(x, y): t = Vector2(x, y); break
	p.tk = key; p.tg = t; return t
## sopra i tetti solo dove si vede il passaggio (scale e vicoli che tagliano le case); dentro il contorno di una casa, sotto
func ped_on_top(p: E) -> bool:
	var roof := false
	for f: F in bcell(p.x, p.y):
		var b := f.bb
		if not f.hard and p.x >= b[0] and p.x <= b[2] and p.y >= b[1] and p.y <= b[3] and pip_f(f, p.x, p.y): roof = true; break
	if not roof: return true
	var w = ped_at(p.x, p.y); return w != null and w.cut
func ped_house_at(x: float, y: float) -> bool: return cel(x, y) == 0 and solid_at(x, y) and not SOLID_HARD and not drive_core(x, y)
func ped_in_house(p: E) -> bool: return ped_house_at(p.x, p.y)
func ped_next(p: E) -> void:
	var E_ := EDGES[p.e]; var end := E_.b if p.dir > 0 else E_.a
	var opts: Array = []
	for o in ADJ[end]:
		if o[0] != p.e and EDGES[o[0]].ped: opts.append(o)
	if opts.is_empty() or randf() < 0.08: p.dir = -p.dir; p.k = 1; p.side = -p.side; return
	var o: Array = pick(opts); p.e = o[0]; p.dir = o[1]; p.k = 1
func scare(p: E, sx: float, sy: float) -> void:
	var dx := p.x - sx; var dy := p.y - sy; var l := Vector2(dx, dy).length()
	if l == 0: l = 1
	p.state = "flee"; p.t = 2.5; p.fx = dx / l; p.fy = dy / l
func update_ped(p: E, dt: float) -> void:
	if p.state == "dead": p.t -= dt; return
	p.hurt = maxf(0, p.hurt - dt)
	if ped_special(p, dt): return
	if p.state == "hang": p.a = p.ha + sin(time * 1.3 + p.seed) * .35; return
	if p.state == "flee" or p.e < 0:
		p.t -= dt
		if p.t <= 0 and p.e >= 0: p.state = "walk"
		var nx := p.x + p.fx * 95 * dt; var ny := p.y + p.fy * 95 * dt
		if (cel(nx, ny) & 2 or not solid_at(nx, ny)) and not br_blk(p, nx, ny, 5): p.x = nx; p.y = ny
		else:
			var t := p.fx; p.fx = -p.fy; p.fy = t
		p.a = atan2(p.fy, p.fx); p.walk += dt * 14; return
	var tg := ped_target(p)
	if Vector2(tg.x - p.x, tg.y - p.y).length() < 6:
		p.k += 1
		if p.k >= EDGES[p.e].n: ped_next(p)
		tg = ped_target(p)
	var dx := tg.x - p.x; var dy := tg.y - p.y; var l := Vector2(dx, dy).length()
	if l == 0: l = 1
	# il passo entrerebbe in una casa (angolo di una via storta): punta alla mezzeria un po' più avanti, che resta libera
	if ped_house_at(p.x + dx / l * p.sp * dt * 3, p.y + dy / l * p.sp * dt * 3):
		var E_ := EDGES[p.e]; var q := ep(E_, p.dir, p.k); var r := ep(E_, p.dir, p.k - 1); var sx := q.x - r.x; var sy := q.y - r.y; var L2 := sx * sx + sy * sy
		if L2 == 0: L2 = 1
		var u := clampf(((p.x - r.x) * sx + (p.y - r.y) * sy) / L2 + 12 / sqrt(L2), 0, 1)
		dx = r.x + sx * u - p.x; dy = r.y + sy * u - p.y; l = Vector2(dx, dy).length()
		if l == 0: l = 1
	var nx := p.x + dx / l * p.sp * dt; var ny := p.y + dy / l * p.sp * dt
	if ped_house_at(nx, ny) and not ped_house_at(p.x, p.y):  # ancora dentro: dritto verso la mezzeria, o fermo
		var E_ := EDGES[p.e]; var q := ep(E_, p.dir, p.k); var r := ep(E_, p.dir, p.k - 1); var sx := q.x - r.x; var sy := q.y - r.y; var L2 := sx * sx + sy * sy
		if L2 == 0: L2 = 1
		var u := clampf(((p.x - r.x) * sx + (p.y - r.y) * sy) / L2, 0, 1)
		dx = r.x + sx * u - p.x; dy = r.y + sy * u - p.y; l = Vector2(dx, dy).length()
		if l == 0: l = 1
		nx = p.x + dx / l * p.sp * dt; ny = p.y + dy / l * p.sp * dt
		if ped_house_at(nx, ny): nx = p.x; ny = p.y; p.dir = -p.dir; p.k = E_.n - p.k; p.side = -p.side  # chiuso: torna indietro
	p.x = nx; p.y = ny; p.a = atan2(dy, dx); p.walk += dt * p.sp * 0.3

# ------------------------------------------------------------------ spawn
func edge_points_near(x: float, y: float, min_d: float, max_d: float, filter: Callable) -> Array:
	var cx := floori(x / CS); var cy := floori(y / CS); var R := ceili(max_d / CS)
	var seen := {}; var out: Array = []; var mi2 := min_d * min_d; var ma2 := max_d * max_d
	for yy in range(cy - R, cy + R + 1):
		for xx in range(cx - R, cx + R + 1):
			for ei in egrid.get(gi(xx, yy), EMPTY):
				if seen.has(ei): continue
				seen[ei] = true
				var E_ := EDGES[ei]
				if not filter.call(E_): continue
				var ep_ := E_.p
				for k in range(1, E_.n):
					var dx := ep_[2 * k] - x; var dy := ep_[2 * k + 1] - y; var d2 := dx * dx + dy * dy
					if d2 >= mi2 and d2 <= ma2: out.append([ei, k])
	return out
func spawn_car(ai: String, min_d: float, max_d: float) -> void:
	var pts := edge_points_near(player.x, player.y, min_d, max_d, func(E_: Edge) -> bool: return E_.drive and E_.cls != "living_street")
	var t := 0
	while t < 12 and pts.size():
		t += 1
		var pk: Array = pick(pts); var ei: int = pk[0]; var k: int = pk[1]; var E_ := EDGES[ei]
		var dir := 1 if E_.ow else (1 if randf() < .5 else -1)
		var kk := k if dir > 0 else E_.n - k
		if kk < 1 or kk >= E_.n: continue
		var c := make_car(0, 0, 0, ai, "#f2f2f2" if ai == "police" else "")
		c.e = ei; c.dir = dir; c.k = kk
		var r := ep(E_, dir, kk - 1); var q := ep(E_, dir, kk); var dx := q.x - r.x; var dy := q.y - r.y; var l := Vector2(dx, dy).length()
		if l == 0: l = 1
		var o := 0.0 if E_.ow else E_.w * 0.25
		c.x = r.x + dx * 0.5 - dy / l * o; c.y = r.y + dy * 0.5 + dx / l * o; c.a = atan2(dy, dx)
		if car_hits(c.x, c.y, c.a): continue
		var near := false
		for o2 in cars:
			if Vector2(o2.x - c.x, o2.y - c.y).length() < 80: near = true; break
		if near: continue
		cars.append(c); return
var _pp_pts: Array = []; var _pp_dove := Vector3.INF  # 0.14.2: l'elenco vale per tutti i pedoni dello stesso momento (prima tre volte di fila)
func spawn_ped() -> void:
	var ora := Vector3(player.x, player.y, _passo)
	if ora != _pp_dove: _pp_dove = ora; _pp_pts = edge_points_near(player.x, player.y, 450, 1100, func(E_: Edge) -> bool: return E_.ped)
	var pts := _pp_pts
	var t := 0
	while t < 8 and pts.size():
		t += 1
		var pk: Array = pick(pts); var ei: int = pk[0]; var k: int = pk[1]
		var p := make_ped(0, 0); p.e = ei; p.dir = 1 if randf() < .5 else -1; p.k = k if p.dir > 0 else EDGES[ei].n - k
		if p.k < 1 or p.k >= EDGES[ei].n: continue
		var E_ := EDGES[ei]; var r := ep(E_, p.dir, p.k - 1); var q := ep(E_, p.dir, p.k)
		var dx := q.x - r.x; var dy := q.y - r.y; var l := Vector2(dx, dy).length()
		if l == 0: l = 1
		var o := ped_off(E_) * p.side
		p.x = r.x - dy / l * o; p.y = r.y + dx / l * o
		if solid_at(p.x, p.y):
			p.x = r.x; p.y = r.y
			if ped_in_house(p): continue
		peds.append(p); return
func manage_spawns() -> void:
	for i in range(cars.size() - 1, -1, -1):
		var c := cars[i]
		if c == player.in_car or c.keep: continue
		var d := Vector2(c.x - player.x, c.y - player.y).length()
		if d > 2600 or (c.ai == "police" and wanted == 0 and d > 700): cars.remove_at(i)
	for i in range(peds.size() - 1, -1, -1):
		var p := peds[i]
		if Vector2(p.x - player.x, p.y - player.y).length() > 1500 or (p.state == "dead" and p.t <= 0): peds.remove_at(i)
	var nt := 0; var np := 0; var na := 0
	for c in cars:
		if c.ai == "traffic": nt += 1
		elif c.ai == "police": np += 1
	if nt < 12: spawn_car("traffic", 900, 1900)
	if wanted > 0 and np < mini(4, wanted): spawn_car("police", 700, 1500)
	for p in peds:
		if p.state != "dead": na += 1
	for k in 3:
		if na >= 34: break
		var before := peds.size()
		spawn_ped()
		if peds.size() > before: na += 1
	spawn_animals()

# ------------------------------------------------------------------ input
var joy_x := 0.0
## 0.13.1: rotazione della camera 3D alle spalle (rad, Citta3D). I comandi a schermo si girano con lei; 0 = nord in alto (come il web)
var giro_cam := 0.0
func giro_comandi(jx: float, jy: float) -> Vector2: return Vector2(jx, jy) if giro_cam == 0.0 else Vector2(jx, jy).rotated(-giro_cam)
var joy_y := 0.0
var joy_mag := 0.0
var hand_btn := false
var kd_over = null  # tasti di qualche decimo di secondo fa (sbronza, notte.js): se c'è, kd() legge questi
func kd(keys: Array) -> bool:
	if kd_over != null:
		for k in keys:
			if kd_over.has(k): return true
		return false
	for k in keys:
		if Input.is_physical_key_pressed(k): return true
	return false
func player_car_input(c: E) -> Dictionary:
	var hand := kd([KEY_SPACE]) or hand_btn
	var ku := kd([KEY_W, KEY_UP]); var kdn := kd([KEY_S, KEY_DOWN]); var kl := kd([KEY_A, KEY_LEFT]); var kr := kd([KEY_D, KEY_RIGHT])
	if ku or kdn or kl or kr: return {throttle = (1.0 if ku else 0.0) - (1.0 if kdn else 0.0), steer = (1.0 if kr else 0.0) - (1.0 if kl else 0.0), hand = hand}
	if joy_mag > 0.25:
		var ta := atan2(joy_y, joy_x) - giro_cam; var d := ang_diff(ta, c.a)
		if absf(d) < 2.2: return {throttle = joy_mag, steer = clamp_(d * 2.2, -1, 1), hand = hand}
		var d2 := ang_diff(ta, c.a + PI)
		return {throttle = -joy_mag, steer = -clamp_(d2 * 2.2, -1, 1), hand = hand}
	return {throttle = 0.0, steer = 0.0, hand = hand}

# ------------------------------------------------------------------ azioni
func nearest_car():
	var best = null; var bd := 60.0
	for c in cars:
		var d := Vector2(c.x - player.x, c.y - player.y).length()
		if d < bd: bd = d; best = c
	return best
func toggle_car() -> void:
	if paused or dlg_open: return
	if INT and INT.get("garage"):
		if player.in_car:
			var c: E = player.in_car; var ca := cos(c.a); var sa := sin(c.a)
			INT.cars.append(c)
			for o in [[sa * 30, -ca * 30], [-sa * 30, ca * 30], [-ca * 36, -sa * 36], [ca * 36, sa * 36]]:
				if int_free(c.x + o[0], c.y + o[1], 7): player.x = c.x + o[0]; player.y = c.y + o[1]; break
			player.in_car = null; return
		var best = null; var bd := 60.0
		for c in INT.cars:
			var d := Vector2(c.x - player.x, c.y - player.y).length()
			if d < bd: bd = d; best = c
		if best: INT.cars.erase(best); best.ai = ""; player.in_car = best
		return
	if INT:
		var s = near_service()
		if s: use_service(s)
		return
	var dd = near_door()
	if dd: enter_door(dd); return
	if player.in_car:
		var c: E = player.in_car; var ca := cos(c.a); var sa := sin(c.a)
		for o in [[sa * 30, -ca * 30], [-sa * 30, ca * 30], [-ca * 36, -sa * 36], [ca * 36, sa * 36]]:
			if free_circle(c.x + o[0], c.y + o[1], 7): player.x = c.x + o[0]; player.y = c.y + o[1]; break
		player.in_car = null; return
	var c = nearest_car()
	if not c: return
	if c.ai != "":
		var p := make_ped(c.x, c.y); scare(p, player.x, player.y); p.t = 4; peds.append(p)
		if c.ai == "police": crime(2)
		else:
			for o in cars:
				if o.ai == "police" and Vector2(o.x - player.x, o.y - player.y).length() < 600: crime(1); break
	c.ai = ""; c.acc = 440; c.max = 400.0 if c.police else 370.0; player.in_car = c
func crime(n: int) -> void:
	wanted = mini(5, wanted + n); last_crime = time; last_decay = time
func step_foot(dt: float) -> void:
	cur_o = null if INT else player
	step_foot2(dt)
	cur_o = null
	if not INT: upd_lv(player)
func step_foot2(dt: float) -> void:
	var jx := (1.0 if kd([KEY_D, KEY_RIGHT]) else 0.0) - (1.0 if kd([KEY_A, KEY_LEFT]) else 0.0)
	var jy := (1.0 if kd([KEY_S, KEY_DOWN]) else 0.0) - (1.0 if kd([KEY_W, KEY_UP]) else 0.0)
	var m := Vector2(jx, jy).length()
	if m > 0: jx /= m; jy /= m; m = 1
	if joy_mag > 0.15:
		var jm := joy_mag if joy_mag != 0 else 1.0
		jx = joy_x / jm; jy = joy_y / jm; m = joy_mag
	if giro_cam != 0.0: var gj := giro_comandi(jx, jy); jx = gj.x; jy = gj.y
	if m > 0:
		var slp := 0.0 if INT else (h_at(player.x + jx * 20, player.y + jy * 20) - h_at(player.x - jx * 20, player.y - jy * 20)) / 4
		player.slp = slp; player.run = m
		var sp := 95 * m * clamp_(1 - slp * 2.6, 1 - PENDENZA.piedi, 1 + PENDENZA.giu) * (1.0 if INT else (0.78 if forest_at(player.x, player.y) else (0.85 if veg_c(player.x, player.y) == 2 else 1.0)))
		var nx := player.x + jx * sp * dt; var ny := player.y + jy * sp * dt
		if free_circle(nx, player.y, 7) and (INT or not trunk_hit(nx, player.y, 6)): player.x = nx
		if free_circle(player.x, ny, 7) and (INT or not trunk_hit(player.x, ny, 6)): player.y = ny
		player.a = atan2(jy, jx); player.walk += dt * sp * 0.25
	for c in cars:
		var dx := player.x - c.x; var dy := player.y - c.y; var d := Vector2(dx, dy).length()
		if d < 22 and d > 0.1 and not lv_clash(player, c):
			var nx := c.x + dx / d * 22; var ny := c.y + dy / d * 22
			if free_circle(nx, ny, 7): player.x = nx; player.y = ny
func collisions() -> void:
	# 0.13.3: due auto parcheggiate e ferme si provano tra loro ogni 30 passi, non a ogni passo
	var tutte := _passo % 30 == 0; var mobili: Array[E] = []; var ferme: Array[E] = []
	for c in cars:
		if c.ai == "" and c.vx == 0 and c.vy == 0 and c != player.in_car and not tutte: ferme.append(c)
		else: mobili.append(c)
	var tutti := mobili + ferme
	for i in mobili.size():
		var a := mobili[i]
		for j in range(i + 1, tutti.size()):
			var b := tutti[j]; var dx := b.x - a.x
			if absf(dx) >= 30: continue
			var dy := b.y - a.y; var d2 := dx * dx + dy * dy; var R := 30.0
			if d2 < R * R and d2 > 0.01 and not lv_clash(a, b):
				var d := sqrt(d2); var nx := dx / d; var ny := dy / d; var ov := (R - d) / 2
				if not car_hits(a.x - nx * ov, a.y - ny * ov, a.a): a.x -= nx * ov; a.y -= ny * ov
				if not car_hits(b.x + nx * ov, b.y + ny * ov, b.a): b.x += nx * ov; b.y += ny * ov
				var rv := (b.vx - a.vx) * nx + (b.vy - a.vy) * ny
				if rv < 0:
					var jj := -1.3 * rv / 2; a.vx -= jj * nx; a.vy -= jj * ny; b.vx += jj * nx; b.vy += jj * ny
					if -rv > 140 and ((a == player.in_car and b.ai == "police") or (b == player.in_car and a.ai == "police")): crime(1)
	for c in mobili:
		var s := Vector2(c.vx, c.vy).length()
		if s < 65: continue
		for p: E in pedoni_vicini(c):
			if absf(p.x - c.x) >= 130 or absf(p.y - c.y) >= 130 or p.state == "dead" or lv_clash(p, c): continue
			var d := Vector2(p.x - c.x, p.y - c.y).length()
			if d < 22 and p.state != "ko":
				p.hp -= s * 0.22; p.hurt = .3
				if p.hp <= 0 or s > 260: p.state = "dead"; p.t = 30; p.a = randf() * 6.28; sfx("down")
				else: p.state = "ko"; p.t = 6 + randf() * 4; p.a = randf() * 6.28; sfx("hit")
				if c == player.in_car: crime(1)
			elif d < 130 and (p.state == "walk" or p.state == "flee"):
				var hx := cos(c.a); var hy := sin(c.a); var rx := p.x - c.x; var ry := p.y - c.y; var ah := rx * hx + ry * hy; var lat := -rx * hy + ry * hx
				if ah > 0 and absf(lat) < 34:
					var sg := 1.0 if lat >= 0 else -1.0
					p.state = "flee"; p.t = .7; p.fx = -hy * sg; p.fy = hx * sg
					if s > 200 and randf() < .02: sfx("grunt")
		if not player.in_car and player.hit_cd <= 0 and Vector2(player.x - c.x, player.y - c.y).length() < 25 and not lv_clash(player, c):
			player.hp -= s * 0.09; player.hit_cd = 0.6; player.last_hurt = time
			var dx := player.x - c.x; var dy := player.y - c.y; var d := Vector2(dx, dy).length()
			if d == 0: d = 1
			if free_circle(player.x + dx / d * 26, player.y + dy / d * 26, 7): player.x += dx / d * 26; player.y += dy / d * 26

# ------------------------------------------------------------------ game over
func arresto_auto() -> bool: return true  # 0.14.0 (gt_risse): a piedi ti arrestano i carabinieri scesi dalla macchina
var msg_text := ""  # "ARRESTATO" / "FATTO FUORI" mentre è a schermo
func game_over(text: String) -> void:
	paused = true; msg_text = text
	get_tree().create_timer(2.3, true).timeout.connect(func() -> void:
		msg_text = ""
		if player.in_car: player.in_car = null
		var m: int = player.money
		var tolti := clampi(roundi(m * .1), 0, 500) if text == "ARRESTATO" else roundi(m * .1)  # 0.14.0: arresto 10%, massimo 500 €
		give_money(-tolti, "Arresto" if text == "ARRESTATO" else "Spese mediche")
		var sp: Dictionary = story_respawn(); player.x = sp.x; player.y = sp.y; player.hp = 100; wanted = 0; bust_t = 0
		for i in range(cars.size() - 1, -1, -1):
			if cars[i].ai == "police": cars.remove_at(i)
		after_respawn(text); cam_x = player.x; cam_y = player.y; paused = false)

# ------------------------------------------------------------------ zone e vie
var DIST: Array = []
func district_at(x: float, y: float) -> String:
	var b = null; var bd := 1e18
	for d in DIST:
		var q := Vector2(x - d.x, y - d.y).length()
		if q < d.r and q < bd: bd = q; b = d
	if not b: return "Campagna"
	var t: String = b.t
	return (t.substr(0, 1) + t.substr(1).to_lower()).replace("s.n.", "San Nicolò").replace("nughedu", "Nughedu")
func street_at(x: float, y: float) -> String:
	var best := ""; var bd := 160.0 * 160.0
	for z: Pz in road_grid.get(gi(floori(x / CS), floori(y / CS)), EMPTY):
		var f := z.f
		if f.name == "": continue
		var b := z.bb
		if x < b[0] or x > b[2] or y < b[1] or y > b[3]: continue
		var p := z.p
		for i in range(2, p.size(), 2):
			var d := seg_d2(x, y, p[i - 2], p[i - 1], p[i], p[i + 1])
			if d < bd: bd = d; best = f.name
	return best

# ------------------------------------------------------------------ update
## 0.31: le pendenze, regolabili da qui. piedi = quanto rallenta al massimo in salita a piedi, giu = quanto si va più svelti in discesa,
## camera = quanto la camera si inclina e guarda verso la salita, vie = quanto si scuriscono le vie in salita e le frecce
const PENDENZA := {piedi = .15, giu = .08, camera = 1.0, vie = 1.0}
var vista3d := Rect2()  # città 3D (G0.8): rettangolo del suolo da disegnare (px del gioco); vuoto = gioco 2D normale
## G0.11: con la città 3D fumetti e nomi non si disegnano nel mondo 2D (finirebbero sul suolo sotto il 3D): vanno qui
## e l'HUD li scrive sopra la testa proiettando con la camera 3D. tipo: fumetto, nome, testo, excl
var scritte3d: Array = []
## su: metri sopra il suolo (-1 = secondo il tipo); G0.13: tipo "mobile" per i nomi di mobili, servizi e scale degli interni
func testo3d(t: String, px: float, py: float, tipo := "fumetto", col := "", su := -1.0) -> bool:
	if not vista3d.has_area(): return false
	if scritte3d.size() > 300: scritte3d = scritte3d.slice(200)  # se l'HUD non le consuma (pannelli aperti)
	scritte3d.append({t = t, x = px, y = py, tipo = tipo, col = col, su = su, f = Engine.get_process_frames()}); return true
var CAMT := {k = 0.0, a = 0.0, ox = 0.0, oy = 0.0}
var cam_x := 0.0
var cam_y := 0.0
var cam_z := 1.0
var cur_alt := 0
var W := 915.0
var H := 412.0
var base_z := 1.0
var cur_district := ""
var cur_street := ""
var info_t := 0.0
var user_zoom := 1.0
func update(dt: float) -> void:
	var _ta := Time.get_ticks_usec()
	demo_tick(dt)
	pp["azioni"] = pp.get("azioni", 0) + Time.get_ticks_usec() - _ta
	if INT: update_interior(dt); return
	_ta = Time.get_ticks_usec()
	time += dt; player.hit_cd -= dt
	if player.in_car and player.in_car.heli: heli_step(dt)
	elif player.in_car and player.in_car.plane: plane_step(dt)
	elif player.in_car:
		var c: E = player.in_car
		step_car(c, player_car_input(c), dt)
		player.x = c.x; player.y = c.y; player.a = c.a; player.lv = c.lv; player.br = c.br
	else: step_foot(dt)
	var _t0 := Time.get_ticks_usec()
	pp["giocatore"] = pp.get("giocatore", 0) + _t0 - _ta
	# G0.12, 0.13.3: traffico e pedoni fuori dalla vista (con 250 px di margine) si aggiornano a turno, uno su sei, col passo lungo
	# (10 volte al secondo). In vista, e chi ti insegue ovunque sia, a ogni passo come la web app
	_passo += 1; var turno := _passo % 6; var kk := 0; _dt6[turno] = dt
	# col 3D chi è in vista ma oltre 25 m dal giocatore fa un passo sì e uno no (30 al secondo)
	var meta := _passo % 2; var dt2 := dt + _dt6[(turno + 5) % 6]; var qui := Vector2(player.x, player.y); var in3d := vista3d.has_area()
	var dt6 := _dt6[0] + _dt6[1] + _dt6[2] + _dt6[3] + _dt6[4] + _dt6[5]; var vicino := vista.grow(250)
	for c in cars:
		kk += 1
		if c == player.in_car: continue
		if c.ai == "" and c.br_set and absf(c.vx) < 0.01 and absf(c.vy) < 0.01: c.vx = 0.0; c.vy = 0.0; c.sp = 0.0; continue  # parcheggiata
		var d2 := dt
		if c.ai == "traffic" and not vicino.has_point(Vector2(c.x, c.y)):
			if kk % 6 != turno: continue
			d2 = dt6
		elif in3d and c.ai == "traffic" and qui.distance_squared_to(Vector2(c.x, c.y)) > 62500:
			if kk % 2 != meta: c.res = dt; continue
			d2 = dt2
		c.res = 0.0
		var inp: Dictionary = ai_traffic(c) if c.ai == "traffic" else (ai_police(c, d2) if c.ai == "police" else (ai_goon(c, d2) if c.ai == "goon" else {throttle = 0.0, steer = 0.0, hand = true}))
		step_car(c, inp, d2)
	var _t1 := Time.get_ticks_usec()
	collisions()
	var _t2 := Time.get_ticks_usec()
	kk = 0
	for p in peds:
		kk += 1
		if not vicino.has_point(Vector2(p.x, p.y)):
			if kk % 6 != turno: continue
			update_ped(p, dt6); upd_lv(p)
		elif in3d and p.state == "walk" and qui.distance_squared_to(Vector2(p.x, p.y)) > 62500:
			if kk % 2 == meta: update_ped(p, dt2); upd_lv(p)
		else: update_ped(p, dt); upd_lv(p)
	var _t3 := Time.get_ticks_usec()
	update_animals(dt)
	var _t4 := Time.get_ticks_usec()
	pp["auto"] = pp.get("auto", 0) + _t1 - _t0; pp["coll"] = pp.get("coll", 0) + _t2 - _t1; pp["pedoni"] = pp.get("pedoni", 0) + _t3 - _t2; pp["animali"] = pp.get("animali", 0) + _t4 - _t3
	if wanted > 0 and time - last_crime > 16 and time - last_decay > 7: wanted -= 1; last_decay = time
	if time - player.last_hurt > 5: player.hp = minf(100, player.hp + 3 * dt)
	spawn_t -= dt
	if spawn_t <= 0:
		var _t5 := Time.get_ticks_usec()
		spawn_t = 0.4; manage_spawns()
		pp["spawn"] = pp.get("spawn", 0) + Time.get_ticks_usec() - _t5
	var near := false
	for c in cars:
		if c.ai != "police" or lv_clash(c, player): continue
		var d := Vector2(c.x - player.x, c.y - player.y).length()
		if not player.in_car and d < 46 and arresto_auto(): near = true
		if player.in_car and d < 62 and Vector2(player.in_car.vx, player.in_car.vy).length() < 30: near = true
	if near and wanted > 0 and not (player.in_car and (player.in_car.heli or player.in_car.plane)):
		bust_t += dt
		if bust_t > (1.3 if player.in_car else 0.5): game_over("ARRESTATO"); return
	else: bust_t = maxf(0, bust_t - dt)
	var _t6 := Time.get_ticks_usec()
	story_update(dt)
	pp["storia"] = pp.get("storia", 0) + Time.get_ticks_usec() - _t6
	if player.hp <= 0: game_over("FATTO FUORI"); return
	var tg: E = player.in_car if player.in_car else player
	var sp := Vector2(tg.vx, tg.vy).length() if player.in_car else 0.0
	var lx := tg.vx * 0.4 if player.in_car else 0.0; var ly := tg.vy * 0.4 if player.in_car else 0.0; var k := minf(1, dt * 4.5)
	if H > W: ly *= minf(H / W, 2.2) * 0.8  # in verticale (G0.7): più strada davanti sull'asse lungo; in orizzontale come la web app
	# in salita (0.31): la camera guarda un po' verso l'alto e si inclina appena; il personaggio si china e, se corre a lungo, ha il fiatone
	var air: bool = player.in_car != null and (player.in_car.heli or player.in_car.plane) and player.in_car.alt > .05
	var gx := 0.0 if air else (h_at(tg.x + 60, tg.y) - h_at(tg.x - 60, tg.y)) / 12; var gy := 0.0 if air else (h_at(tg.x, tg.y + 60) - h_at(tg.x, tg.y - 60)) / 12
	var gs := Vector2(gx, gy).length(); var q := minf(1, dt * 1.5)
	CAMT.k += (minf(.05, gs * .35) * PENDENZA.camera - CAMT.k) * q
	if gs > .01: CAMT.a = atan2(gy, gx)
	var off := minf(45, gs * 380) * PENDENZA.camera
	CAMT.ox += ((gx / gs * off if gs > .01 else 0.0) - CAMT.ox) * q; CAMT.oy += ((gy / gs * off if gs > .01 else 0.0) - CAMT.oy) * q
	var up := maxf(0, player.slp) if not player.in_car and player.run > .05 else 0.0
	player.lean += (clampf(up * 7, 0, 1) - player.lean) * minf(1, dt * 4)
	player.fiato = minf(12, player.fiato + dt) if player.run > .8 and up > .06 else maxf(0, player.fiato - dt * .6)
	player.run = 0
	# città 3D (G0.11): il personaggio sta sempre al centro. Lo spostamento in salita (CAMT.ox/oy, fino a 4,5 m), l'anticipo in auto e il
	# ritardo dell'inseguimento in 2D si notano appena, nella prospettiva 3D lo mettevano di lato. Il 2D resta come la web app.
	if vista3d.has_area(): cam_x = tg.x; cam_y = tg.y
	else: cam_x += (tg.x + lx + CAMT.ox - cam_x) * k; cam_y += (tg.y + ly + CAMT.oy - cam_y) * k
	var zt: float = base_z * user_zoom * ((((1.05 - 0.62 * player.in_car.alt) if player.in_car.plane else ((1.05 - 0.42 * player.in_car.alt) if player.in_car.heli else (1.05 - 0.4 * minf(1, sp / 370))))) if player.in_car else 1.75)
	cam_z += (zt - cam_z) * minf(1, dt * 1.8)
	info_t -= dt
	if info_t <= 0:
		info_t = 0.4
		var dn := district_at(player.x, player.y)
		if dn != cur_district: cur_district = dn; show_district(dn)
		cur_street = street_at(player.x, player.y); cur_alt = roundi(quota_hud(player.x, player.y))  # quota vera (la web app usava HG)

func set_zoom(z: float) -> void:
	user_zoom = clamp_(z, 0.5, 2.4)
	impostazioni_salva()
func resize(w: float, h: float) -> void:
	W = w; H = h
	base_z = clamp_(minf(W, H) / 650, 0.45, 1.4)
	if not started: cam_z = base_z * 1.3

# ------------------------------------------------------------------ caricamento
const LBL_DEFAULT := []
var LBL: Array = []
var POIS: Array = []
var MISS: Array = []
var loaded := false

# ------------------------------------------------------------------ oggetti della mappa e correzioni (oggetti.js, correzioni.js, 0.30–0.31)
## Ogni oggetto messo a mano sta in data/oggetti.json (letto con P('nome')); le correzioni approvate dell'editor stanno in
## data/correzioni.json (si copiano dal web con tools/sincronizza_web.mjs). Le bozze dell'editor restano nel web.
var OGG_DATI := {}
var OGG_COR := {}
var OGG_REG := {}
var CORR: Array = []
var TERR := {}
var TERR_I := {}  # le stesse celle con la chiave intera (j * 65536 + i)
var TERR_Q: Array = []
const TERR_CELL := 20.0
var TERR_ON := false
var TERR_BB := Rect2()  # fuori da qui terr_d è zero
var TERR3D_BB := Rect2()
var TERR3D := {}  # G0.12: "i,j" (celle da 2 m) -> metri sommati alla quota vera (solo la città 3D)
var CORR_IDX := {R = {}, B = {}, SQ = {}}
var CORR_ERR: Array = []
var R_DATI := 0  # strade in data.json prima delle aggiunte (i "cut" di derivati.json valgono per queste)
func carica_oggetti() -> void:
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/oggetti.json"))
	OGG_DATI = j.oggetti if j is Dictionary else {}
	var c = JSON.parse_string(FileAccess.get_file_as_string("res://data/correzioni.json")) if FileAccess.file_exists("res://data/correzioni.json") else null
	CORR = []
	var tutte: Array = c.get("correzioni", []) if c is Dictionary else []
	# G0.12: le bozze dell'editor (stesso formato) sopra quelle del gioco; stesso id = la bozza sostituisce
	var per_id := {}
	for i in tutte.size():
		if tutte[i] is Dictionary: per_id[tutte[i].get("id", "")] = i
	for b in correzioni_bozze():
		if not b is Dictionary: continue
		if per_id.has(b.get("id", "")): tutte[per_id[b.id]] = b
		else: tutte.append(b)
	for x in tutte:
		if x is Dictionary and not x.get("annullata", false) and not x.get("da_parte") and not x.get("elimina_bozza", false): CORR.append(x)
	for x in CORR:
		if x.tipo == "ogg" and x.has("ref"): OGG_COR[x.ref] = x
	for x in CORR:
		if x.tipo == "terreno" and x.has("celle"):
			var sc: float = float(x.get("cella", 2)) / 2.0
			if sc == 1.0:
				for k in x.celle: TERR[k] = TERR.get(k, 0.0) + float(x.celle[k])
			else:  # 0.33: celle più grandi si ripassano in celle da 2 m interpolando
				var ce: Dictionary = x.celle; var i0 := 1 << 30; var i1 := -(1 << 30); var j0 := 1 << 30; var j1 := -(1 << 30)
				for k in ce:
					var ij: PackedStringArray = k.split(","); i0 = mini(i0, int(ij[0])); i1 = maxi(i1, int(ij[0])); j0 = mini(j0, int(ij[1])); j1 = maxi(j1, int(ij[1]))
				var gc := func(I: int, J: int) -> float: return float(ce.get("%d,%d" % [I, J], 0.0))
				for ii in range(floori((i0 - 1) * sc), ceili((i1 + 2) * sc) + 1):
					for jj in range(floori((j0 - 1) * sc), ceili((j1 + 2) * sc) + 1):
						var X := (ii + .5) / sc - .5; var Y := (jj + .5) / sc - .5; var I := floori(X); var J := floori(Y); var fx := X - I; var fy := Y - J
						var d: float = (gc.call(I, J) * (1 - fx) + gc.call(I + 1, J) * fx) * (1 - fy) + (gc.call(I, J + 1) * (1 - fx) + gc.call(I + 1, J + 1) * fx) * fy
						if d: var kk := "%d,%d" % [ii, jj]; TERR[kk] = TERR.get(kk, 0.0) + d
		if x.tipo == "terreno" and x.get("celle3d") is Dictionary:  # G0.12: quote della città 3D ritoccate con l'editor
			for k in x.celle3d: TERR3D[k] = TERR3D.get(k, 0.0) + float(x.celle3d[k])
		if x.tipo == "livello" and x.get("altezza") and x.has("poligono") and x.poligono.size() > 2:
			var pp := PackedFloat32Array()
			for q in x.poligono: pp.append(q[0] * 10.0); pp.append(q[1] * 10.0)
			TERR_Q.append({p = pp, h = float(x.altezza), sc = x.get("bordo", "") == "scarpata", bb = bb_of(pp)})
	TERR_ON = TERR.size() > 0 or TERR_Q.size() > 0
	var bb: Array[Rect2] = []
	for k: String in TERR:
		TERR_I[k.get_slice(",", 1).to_int() * 65536 + k.get_slice(",", 0).to_int()] = TERR[k]
		bb.append(Rect2((k.get_slice(",", 0).to_float() - 1) * TERR_CELL, (k.get_slice(",", 1).to_float() - 1) * TERR_CELL, TERR_CELL * 3, TERR_CELL * 3))
	for q in TERR_Q: bb.append(Rect2(q.bb[0], q.bb[1], q.bb[2] - q.bb[0], q.bb[3] - q.bb[1]).grow(31))
	for i in bb.size(): TERR_BB = bb[i] if i == 0 else TERR_BB.merge(bb[i])
	for k in TERR3D:
		var ij: PackedStringArray = k.split(","); var r := Rect2(float(ij[0]) * TERR_CELL - TERR_CELL, float(ij[1]) * TERR_CELL - TERR_CELL, 3 * TERR_CELL, 3 * TERR_CELL)
		TERR3D_BB = r if not TERR3D_BB.has_area() else TERR3D_BB.merge(r)
func correzioni_bozze() -> Array: return []
## il valore dell'oggetto dai dati, con la correzione dell'editor sopra (elimina svuota le liste)
func P(id: String, def = null):
	if not OGG_DATI.has(id) and def == null and OGG_REG.has(id): return OGG_REG[id].duplicate(true) if OGG_REG[id] is Array else OGG_REG[id]
	var v = OGG_DATI[id].v if OGG_DATI.has(id) else def
	var c = OGG_COR.get(id)
	if c:
		if c.get("elimina", false):
			if v is Array: v = []
		elif c.has("v"): v = c.v
	if v == null: push_error("oggetto della mappa mancante: " + id); return null
	if not OGG_REG.has(id): OGG_REG[id] = v.duplicate(true) if v is Array else v
	return v.duplicate(true) if v is Array else v
## {x, y} in metri
func PXY(id: String, x: float, y: float) -> Vector2:
	var v = P(id, [x, y]); return Vector2(v[0], v[1])

static func _q2(m: float) -> int: return roundi(m * 2)
static func _enc(pts: Array) -> Array:
	var o: Array = []; var px := 0; var py := 0
	for q in pts:
		var x := _q2(q[0]); var y := _q2(q[1]); o.append(x - px); o.append(y - py); px = x; py = y
	return o
## punti in metri da un elemento dei dati (unità 0,5 m), da s in poi
static func _vert(a: Array, s: int, px: float, py: float) -> bool:  # un vertice a meno di 1 m dal punto?
	var x := 0.0; var y := 0.0
	for i in range(s, a.size() - 1, 2):
		x += a[i]; y += a[i + 1]
		if absf(x / 2 - px) < 1 and absf(y / 2 - py) < 1: return true
	return false
static func _decm(a: Array, s: int) -> Array:
	var o: Array = []; var x := 0.0; var y := 0.0; var i := s
	while i + 1 < a.size():
		x += a[i]; y += a[i + 1]; o.append([x / 2, y / 2]); i += 2
	return o
func _nodo(x: float, y: float, tol := 0, crea := true) -> int:
	var N: Array = D.N; var qx := _q2(x); var qy := _q2(y)
	for i in range(0, N.size(), 2):
		if absi(int(N[i]) - qx) <= tol and absi(int(N[i + 1]) - qy) <= tol: return i / 2
	if not crea: return -1
	N.append(qx); N.append(qy); return N.size() / 2 - 1
func _cls(n: String) -> int: return (D.cls as Array).find(n)
static func _d2m(a: Array, b: Array) -> float: return (a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2
static func _sd2m(q: Array, a: Array, b: Array) -> float: return seg_d2(q[0], q[1], a[0], a[1], b[0], b[1])
static func _on_line(q: Array, L: Array, t: float) -> bool:
	for i in range(1, L.size()):
		if _sd2m(q, L[i - 1], L[i]) <= t * t: return true
	return false
static func _cen(L: Array) -> Array:
	var x := 0.0; var y := 0.0
	for q in L: x += q[0]; y += q[1]
	return [x / L.size(), y / L.size()]

## correzioni.js: strade e scale, piazze, edifici, ponti (prima di costruire la mappa)
func applica_correzioni() -> void:
	var FOOT := ["footway", "path", "steps", "cycleway", "pedestrian"]
	for c in CORR:
		var e := ""
		match c.tipo:
			"strada": e = _corr_strada(c, FOOT)
			"area":
				var i := _trova_poly(D.SQ, 0, c.rif.centro) if c.get("rif") else -1
				if c.get("rif") and i < 0: e = "piazza non trovata"
				else:
					var ent: Array = [] if c.get("elimina", false) else _enc(c.poligono if c.has("poligono") else _decm(D.SQ[i], 0))
					if not c.get("elimina", false) and ent.size() < 6: e = "piazza senza contorno"
					else:
						if i >= 0: D.SQ[i] = ent
						else: D.SQ.append(ent); i = D.SQ.size() - 1
						CORR_IDX.SQ[i] = c.id
						if c.get("pavimento"):
							if not D.has("SQP"): D.SQP = {}
							D.SQP[str(i)] = c.pavimento
			"edificio":
				var i := _trova_poly(D.B, 1, c.rif.centro) if c.get("rif") else -1
				if c.get("rif") and i < 0: e = "edificio non trovato"
				else:
					var k: int = D.B[i][0] if i >= 0 else 0
					var ent: Array = [k] if c.get("elimina", false) else [k] + _enc(c.poligono if c.has("poligono") else _decm(D.B[i], 1))
					if i >= 0: D.B[i] = ent
					else: D.B.append(ent); i = D.B.size() - 1
					CORR_IDX.B[i] = c.id
					if c.get("piani") != null or c.get("altezza") != null or c.get("tetto") or c.get("intonaco") or c.get("persiane"):
						if not D.has("BH"): D.BH = {}
						D.BH[str(i)] = c  # piani, altezza e (G0.12, editor) tetto, intonaco, persiane: li legge Citta3D
			"ponte":
				if not D.has("BR"): D.BR = []
				var i := -1
				if c.get("rif"):
					for j in (D.BR as Array).size():
						var b: Array = D.BR[j]
						if b.size() < 5: continue
						var A := [b[0] / 2.0, b[1] / 2.0]; var B := [b[2] / 2.0, b[3] / 2.0]
						if (_d2m(A, c.rif.da) <= 1 and _d2m(B, c.rif.a) <= 1) or (_d2m(A, c.rif.a) <= 1 and _d2m(B, c.rif.da) <= 1): i = j; break
					if i < 0: e = "ponte non trovato"
				if e == "":
					if c.get("elimina", false):
						if i >= 0: D.BR[i] = []
					elif not c.get("da") or not c.get("a"): e = "ponte senza estremi"
					else:
						var k := _cls(c.get("classe", D.cls[D.BR[i][4]] if i >= 0 else "residential"))
						if k < 0: k = _cls("residential")
						var ent: Array = [_q2(c.da[0]), _q2(c.da[1]), _q2(c.a[0]), _q2(c.a[1]), k]
						if c.get("larghezza"): ent.append(c.larghezza)
						if i >= 0: D.BR[i] = ent
						else: D.BR.append(ent)
		if e != "": CORR_ERR.append({id = c.get("id"), tipo = c.tipo, e = e})
	if CORR_ERR.size(): push_warning("correzioni non applicate: " + str(CORR_ERR))
func _trova_poly(arr: Array, s: int, c: Array) -> int:
	var bi := -1; var bd := 9.0
	for i in arr.size():
		var a: Array = arr[i]  # 0.13.3: a più di un chilometro dal primo punto non si decodifica nemmeno
		if a.size() < s + 2 or absf(a[s] / 2.0 - c[0]) > 1000 or absf(a[s + 1] / 2.0 - c[1]) > 1000: continue
		var L := _decm(a, s)
		if L.size() < 3: continue
		var d := _d2m(_cen(L), c)
		if d < bd: bd = d; bi = i
	return bi
func _trova_strada(r) -> int:
	if not r or not r.get("a") or not r.get("b"): return -1
	for i in (D.R as Array).size():
		var e: Array = D.R[i]
		if e.size() < 8: continue
		var A0 := [e[4] / 2.0, e[5] / 2.0]
		if _d2m(A0, r.a) > 2.25 and _d2m(A0, r.b) > 2.25: continue
		if r.has("nome") and (D.names[e[2]] if e[2] >= 0 else "") != r.nome: continue
		var L := _decm(e, 4); var A: Array = L[0]; var B: Array = L[L.size() - 1]
		if (_d2m(A, r.a) <= 2.25 and _d2m(B, r.b) <= 2.25) or (_d2m(A, r.b) <= 2.25 and _d2m(B, r.a) <= 2.25): return i
	return -1
func _corr_strada(c: Dictionary, FOOT: Array) -> String:
	var nuova: bool = not c.get("rif")
	var i := -1 if nuova else _trova_strada(c.rif)
	if not nuova and i < 0: return "strada non trovata"
	var old = D.R[i] if i >= 0 else null
	var oldP = _decm(old, 4) if old else null
	var k: int = _cls(c.classe) if c.get("classe") else (old[0] if old else _cls("residential"))
	if k < 0: k = _cls("residential")
	if c.get("carrabile") == false and not FOOT.has(D.cls[k]): k = _cls("footway")
	if c.get("carrabile") == true and FOOT.has(D.cls[k]) and D.cls[k] != "steps": k = _cls("residential")
	var ow = c.sensoUnico if c.get("sensoUnico") != null else (old[1] if old else 0)
	var Pt = [] if c.get("elimina", false) else (c.punti if c.has("punti") else oldP)
	if not c.get("elimina", false) and (Pt == null or Pt.size() < 2): return "strada senza punti"
	var nm: int = old[2] if old else ((D.names as Array).find(c.nome) if c.get("nome") else -1)
	var ent: Array = [k, 0, -1, 0] if c.get("elimina", false) else [k, ow, nm, old[3] if old else 1] + _enc(Pt)
	if i >= 0: D.R[i] = ent
	else: D.R.append(ent); i = D.R.size() - 1
	CORR_IDX.R[i] = c.id
	if c.get("larghezza") != null:
		if not D.has("RWX"): D.RWX = {}
		D.RWX[str(i)] = c.larghezza
	var drive: int = (1 if c.carrabile else 0) if c.get("carrabile") != null else (0 if FOOT.has(D.cls[k]) else 1)
	var mine: Array = []
	if oldP:
		for j in (D.E as Array).size():
			var ej: Array = D.E[j]
			if ej.size() < 8 or not _on_line([ej[6] / 2.0, ej[7] / 2.0], oldP, .8): continue
			var Pe := _decm(D.E[j], 6); var tutti := Pe.size() >= 2
			for q in Pe:
				if not _on_line(q, oldP, .8): tutti = false; break
			if tutti: mine.append(j)
	var tpl: Array = (D.E[mine[0]] as Array).slice(2, 6) if mine.size() else [k, ow, drive, 1]
	tpl[0] = k; tpl[1] = ow; tpl[2] = drive
	if not c.has("punti") and not c.get("elimina", false):
		for j in mine: var e2: Array = D.E[j]; e2[2] = k; e2[3] = ow; e2[4] = drive
		return ""
	var keep := {}
	for j in mine: keep[D.E[j][0]] = true; keep[D.E[j][1]] = true
	mine.sort(); mine.reverse()
	for j in mine: (D.E as Array).remove_at(j)
	if c.get("elimina", false): return ""
	var a := _nodo(Pt[0][0], Pt[0][1], 1); var from := 0
	for q in range(1, Pt.size()):
		var n: int
		if q == Pt.size() - 1: n = _nodo(Pt[q][0], Pt[q][1], 1)
		else:
			n = _nodo(Pt[q][0], Pt[q][1], 1, false)
			if n < 0 or not keep.has(n): continue
		D.E.append([a, n] + tpl + _enc(Pt.slice(from, q + 1))); a = n; from = q
	return ""

## cantaro-strade.js (0.27): le strade del Parco del Cantaro che OSM non ha
func strade_cantaro() -> void:
	# 0.33: se il punto non è un vertice ma sta su un tratto (entro 0,6 m), lo si aggiunge lì
	var split := func(x: float, y: float) -> int:
		x = _q2(x) / 2.0; y = _q2(y) / 2.0
		for i in (D.E as Array).size():
			var e: Array = D.E[i]; var L := _decm(e, 6); var k := -1
			for j in L.size():
				if L[j][0] == x and L[j][1] == y: k = j; break
			if k < 0:
				for j in range(1, L.size()):
					if seg_d2(x, y, L[j - 1][0], L[j - 1][1], L[j][0], L[j][1]) < .36: L.insert(j, [x, y]); k = j; break
			if k <= 0 or k >= L.size() - 1: continue
			var n := _nodo(x, y)
			D.E[i] = [e[0], n] + e.slice(2, 6) + _enc(L.slice(0, k + 1)); D.E.append([n, e[1]] + e.slice(2, 6) + _enc(L.slice(k))); return n
		return _nodo(x, y)
	var road := func(c: String, pts: Array, drive: bool) -> void:
		D.R.append([_cls(c), 0, -1, 1] + _enc(pts))
		var a := _nodo(pts[0][0], pts[0][1]); var b := _nodo(pts[pts.size() - 1][0], pts[pts.size() - 1][1])
		D.E.append([a, b, _cls(c), 0, 1 if drive else 0, 1] + _enc(pts))
	var T1: Array = P("cantaro.strada_taglio")
	split.call(T1[0][0], T1[0][1])
	road.call("residential", T1, true)
	road.call("residential", P("cantaro.strada_est"), true)
	road.call("residential", P("cantaro.raccordo"), true)
	road.call("steps", P("cantaro.gradinata"), false)
	# i vialetti del parco (0.32, li disegna ge_cantaro; qui solo per far passeggiare la gente)
	for vv in P("cantaro.vialetti"):
		var v: Array = vv[0]; D.E.append([_nodo(v[0][0], v[0][1]), _nodo(v[v.size() - 1][0], v[v.size() - 1][1]), _cls("footway"), 0, 0, 1] + _enc(v))

## cantareddu-strade.js (0.29): via Eritrea finisce contro Canalis Sport, la strada della BNL finisce alla rampa
var CANALIS_M: Array = []
func strade_cantareddu() -> void:
	CANALIS_M = P("cantareddu.palazzo_canalis"); var ERITREA_END: Array = P("cantareddu.fine_via_eritrea"); var BNL_END: Array = P("cantareddu.fine_strada_bnl")
	var PASS: Array = P("cantareddu.passaggio_canalis")
	var near := func(L: Array, x: float, y: float) -> int:
		for i in L.size():
			if absf(L[i][0] - x) < 1 and absf(L[i][1] - y) < 1: return i
		return -1
	var nodo := func(x: float, y: float) -> int: D.N.append(_q2(x)); D.N.append(_q2(y)); return (D.N as Array).size() / 2 - 1
	for i in (D.R as Array).size():
		var r: Array = D.R[i]
		if r[2] < 0 or D.names[r[2]] != "Via Eritrea": continue
		var L := _decm(r, 4); var k: int = near.call(L, 30365, 25334)
		if k < 0 or near.call(L, 30387.5, 25364) < 0: continue
		D.R[i] = r.slice(0, 4) + _enc(L.slice(0, k + 1) + [ERITREA_END])
	var ne := (D.E as Array).size()
	for i in ne:
		var e: Array = D.E[i]
		if not _vert(e, 6, 30365, 25334): continue
		var L := _decm(e, 6)
		if near.call(L, 30365, 25334) < 0 or near.call(L, 30387, 25363) < 0: continue
		var k: int = near.call(L, 30365, 25334); var n: int = nodo.call(ERITREA_END[0], ERITREA_END[1])
		D.E[i] = [e[0], n] + e.slice(2, 6) + _enc(L.slice(0, k + 1) + [ERITREA_END])
		D.E.append([n, e[1], _cls("footway"), 0, 0, 1] + _enc([ERITREA_END] + PASS + [L[L.size() - 1]]))
	for e in D.E:
		if not _vert(e, 6, 30387, 25363): continue
		var L := _decm(e, 6)
		if near.call(L, 30387, 25363) == 0 and near.call(L, 30392.5, 25376.5) > 0: e[2] = _cls("footway"); e[4] = 0
	for i in (D.R as Array).size():
		var r: Array = D.R[i]
		if D.cls[r[0]] != "service": continue
		var L := _decm(r, 4)
		if near.call(L, 30393.5, 25347.5) < 0 or near.call(L, 30379.5, 25323.5) < 0: continue
		D.R[i] = r.slice(0, 4) + _enc(L.slice(0, near.call(L, 30379.5, 25323.5) + 1) + [BNL_END])
	D.B.append([0] + _enc(CANALIS_M))
## un passaggio pedonale taglia le case? (come core.js; per le strade che derivati.json non conosce)
func calcola_cut(f: F) -> void:
	var p := f.p; f.cut = false
	var i := 2
	while i < p.size() and not f.cut:
		var l := Vector2(p[i] - p[i - 2], p[i + 1] - p[i - 1]).length()
		if l == 0: l = 1
		var nx := -(p[i + 1] - p[i - 1]) / l; var ny := (p[i] - p[i - 2]) / l
		var d := 0.0
		while d <= l and not f.cut:
			for s in [-1, 0, 1]:
				var x: float = p[i - 2] + (p[i] - p[i - 2]) * d / l + nx * s * f.pw * .8; var y: float = p[i - 1] + (p[i + 1] - p[i - 1]) * d / l + ny * s * f.pw * .8
				for q: F in bcell(x, y):
					var b := q.bb
					if not q.hard and x >= b[0] and x <= b[2] and y >= b[1] and y <= b[3] and pip_f(q, x, y): f.cut = true; break
				if f.cut: break
			d += 8
		i += 2

## 0.13.3: le liste grandi di data.json (dopo le correzioni) come numeri interi di fila e punto d'inizio di ogni elemento
var GREZZI := {}
var _geo_l: Array = []  # geometria già decodificata (Pronti): [p, pv, bb] o, per le case, anche il rettangolo orientato
var _geo_n := 0
var _scale_l := {}      # id scala -> [pezzi, corti, id delle strade che la tagliano] (go_scale)
var _spezzate := {}     # id strada -> pezzi per blocco (g1 _assegna)
static func _impacca(l: Array) -> Array:
	var v := PackedInt32Array(); var o := PackedInt32Array([0])
	for a: Array in l:
		for q in a: v.append(int(q) if q != null else 0)
		o.append(v.size())
	return [v, o]
## un elemento com'era in data.json (editor)
func grezzo(k: String, i: int) -> Array: return Array((GREZZI[k][0] as PackedInt32Array).slice(GREZZI[k][1][i], GREZZI[k][1][i + 1]))
func _dec_g(k: String, i: int, s: int) -> PackedFloat32Array:
	var v: PackedInt32Array = GREZZI[k][0]; var a: int = GREZZI[k][1][i] + s; var n: int = (GREZZI[k][1][i + 1] - a) / 2
	var o := PackedFloat32Array(); o.resize(n * 2); var x := 0; var y := 0
	for j in n:
		x += v[a + 2 * j]; y += v[a + 2 * j + 1]; o[2 * j] = x * U; o[2 * j + 1] = y * U
	return o
func _geo(f: F, k: String, i: int, s: int, obb := false) -> void:
	var g: Array
	if _geo_n < _geo_l.size(): g = _geo_l[_geo_n]
	else:
		f.p = _dec_g(k, i, s); f.pv = to_v2(f.p); f.bb = bb_of(f.p)
		if obb: obb_of(f)
		g = [f.p, f.pv, f.bb, PackedFloat64Array([f.ang, f.cx, f.cy, f.hl, f.hw, f.area, 1.0 if f.rect else 0.0]) if obb else null]; _geo_l.append(g)
	_geo_n += 1
	f.p = g[0]; f.pv = g[1]; f.bb = g[2]
	if obb: var q: PackedFloat64Array = g[3]; f.ang = q[0]; f.cx = q[1]; f.cy = q[2]; f.hl = q[3]; f.hw = q[4]; f.area = q[5]; f.rect = q[6] > 0; f.obb_done = true

## griglie delle strade e dei fiumi per le collisioni: si riempiono in un altro thread mentre carica() legge le case
func _griglie_strade() -> void:
	# passaggi pedonali
	for f in ROADS:
		var w0: float = PEDW.get(f.cls, 0.0)
		if not w0: continue
		f.pw = maxf(w0, f.w / 2 if f.cls == "pedestrian" else 0.0)
		if f.cls == "steps" and D.get("RWX", {}).has(str(f.rdi)): f.pw = f.w / 2  # 0.13.6: scala con la larghezza scelta nell'editor
		for fx in PEDFIX:
			if Vector2(f.p[0] - fx[0] * PXM, f.p[1] - fx[1] * PXM).length() < 15: f.pw = fx[2]
		for z in pezzi(f, f.pw): _metti(pgrid, z, BCS, BGW)
	# pezzi per le collisioni: strade (margine 160 px, il raggio di street_at) e fiumi (40 px)
	for f in ROADS:
		var base := pezzi(f, 0)
		for z: Pz in base: _metti(road_grid, _pz_largo(z, 160), CS, 0)
		# solo carreggiate, margine esatto (metà larghezza + 12): on_drive_road_at guarda pochi pezzi
		if f.pr != 0:  # 36 = il raggio più largo dei vertici di drive_core
			for z0: Pz in base: var z := _pz_largo(z0, maxf(36, f.w / 2 + 12)); z.lim = (f.w / 2 + 12) ** 2; _metti(drive_grid, z, BCS, BGW)
	for w in gridL[1].values():
		for f: F in w:
			if f.t == 1 and not f.obb_done:
				f.obb_done = true  # segnato: una volta sola
				for z in pezzi(f, 40): _metti(river_grid, z, CS, 0)

## 0.13.6: colori, piani, tetti e finestre dipendono da f.asp. Per i palazzi che c'erano nella 0.13.4 è il numero che avevano lì
## (ASP0 + posto nei dati, saltando i 4 tolti allora), per quelli aggiunti dopo viene dalla posizione. Non cambia più niente se si
## aggiungono o tolgono strade, scale, muri o altri palazzi (prova automatica: fase Palazzi)
const ASP0 := 16704
const ASP_NUOVI := 17045
const ASP_TOLTI := [1549, 7216, 7446, 8250]
const ASP_TETTOIE := [447, 1274, 1547, 1548, 1578, 8809, 16249, 16308, 16368, 16383, 16644, 16682, 16727, 16771, 16782, 16788, 16850, 16851, 16852, 16853, 17025]
func _aspetto(f: F) -> int:
	if f.bi < ASP_NUOVI: return ASP0 + f.bi - ASP_TOLTI.bsearch(f.bi)
	return 100000 + int(h2(roundi(f.cx / 10), roundi(f.cy / 10)) * 1000000)
func carica() -> void:
	_filo = OS.get_thread_caller_id()
	var t0 := Time.get_ticks_msec()
	Pronti.inizia(correzioni_bozze()); var pr = Pronti.leggi("mappa"); var nuovo: bool = pr == null
	D = JSON.parse_string(FileAccess.get_file_as_string("res://data/data.json")) if nuovo else pr.D
	var rwx := {primary = 7.5, primary_link = 5.5, secondary = 7, secondary_link = 5.5, tertiary = 6.5, unclassified = 5.5, residential = 5, living_street = 4.5, service = 3.5, pedestrian = 5}
	var rw: Array = []
	for i in (D.cls as Array).size(): rw.append(rwx.get(D.cls[i], D.rw[i]))
	D.rw = rw
	carica_oggetti()
	if nuovo:
		R_DATI = (D.R as Array).size()
		var _tc := Time.get_ticks_msec(); strade_cantaro(); strade_cantareddu(); applica_correzioni(); print("G: strade aggiunte e correzioni in %d ms" % (Time.get_ticks_msec() - _tc))
		for k in ["A", "WW", "R", "RL", "B", "E"]: GREZZI[k] = _impacca(D[k]); D.erase(k)
		D.HG.b = Marshalls.base64_to_raw(D.HG.b); D.HG.v = Marshalls.base64_to_raw(D.HG.v); D.VG.b = Marshalls.base64_to_raw(D.VG.b)
	else: _scale_l = pr.scale; R_DATI = pr.r; CORR_IDX = pr.idx; CORR_ERR = pr.err; GREZZI = pr.grezzi; _geo_l = pr.geo; _spezzate = pr.spezzate; CANALIS_M = P("cantareddu.palazzo_canalis")
	PEDFIX = P("scala.vicolo_studio")
	WX = D.W * PXM; WY = D.H * PXM
	GW = ceili(WX / CS) + 3; GH = ceili(WY / CS) + 3
	BGW = ceili(WX / BCS) + 1; BGH = ceili(WY / BCS) + 1
	HG = D.HG; HGB = HG.b; HGV = HG.v; HCELL = HG.c * PXM; _hgw = HG.w; _hgh = HG.h; _hgmn = HG.mn; _hgst = HG.st
	VG = D.VG; VEG = VG.b; VCELL = HG.c * PXM
	carica_quote()
	var AS: Dictionary = D.get("AS", {})
	var gz: PackedInt32Array = GREZZI.A[0]; var go: PackedInt32Array = GREZZI.A[1]
	for i in go.size() - 1:
		var f := F.new(); f.L = 0; f.t = gz[go[i]]; f.o = AREA_ORDER[f.t]; _geo(f, "A", i, 1); f.sp = AS.get(str(i), "")
		add_f(f)
	var SQ: Array = D.get("SQ", []); var SQP: Dictionary = D.get("SQP", {})
	for si in SQ.size():
		var pq := dec(SQ[si], 0)
		if pq.size() < 6: continue
		var f := F.new(); f.L = 0; f.t = 13; f.o = AREA_ORDER[13]; f.p = pq; f.pv = to_v2(f.p); f.bb = bb_of(f.p); f.si = si; f.pav = SQP.get(str(si), ""); add_f(f)
	gz = GREZZI.WW[0]; go = GREZZI.WW[1]
	for i in go.size() - 1:
		var f := F.new(); f.L = 1; f.t = gz[go[i]]; _geo(f, "WW", i, 1); var r := 80.0 if f.t == 1 else (40.0 if f.t == 2 else 24.0)
		f.bb = _largo(f.bb, r); add_f(f)
	var RWX: Dictionary = D.get("RWX", {}); var per_rdi := {}
	gz = GREZZI.R[0]; go = GREZZI.R[1]
	for rdi in go.size() - 1:
		var o := go[rdi]
		if go[rdi + 1] - o < 8: continue
		var k := gz[o]; var nm := gz[o + 2]
		var f := F.new(); f.L = 2; _geo(f, "R", rdi, 4); f.pv = PackedVector2Array(); f.cls = D.cls[k]; f.w = (RWX[str(rdi)] if RWX.has(str(rdi)) else D.rw[k]) * PXM; f.ow = gz[o + 1]; f.rdi = rdi; per_rdi[rdi] = f
		f.name = D.names[nm] if nm >= 0 else ""; f.urb = gz[o + 3]; f.pr = PRIO[f.cls]; f.bb = _largo(f.bb, f.w)
		ROADS.append(add_f(f))
	gz = GREZZI.RL[0]; go = GREZZI.RL[1]
	for i in go.size() - 1:
		var f := F.new(); f.L = 3; f.t = gz[go[i]]; _geo(f, "RL", i, 1); f.bb = _largo(f.bb, 30); add_f(f)
	var comp := WorkerThreadPool.add_task(_griglie_strade, true)
	var RF: Dictionary = D.get("RF", {})
	gz = GREZZI.B[0]; go = GREZZI.B[1]
	for bi in go.size() - 1:
		if go[bi + 1] - go[bi] < 7: continue
		if RF.has(str(bi)): add_tettoia(_dec_g("B", bi, 1), RF[str(bi)] == 1); continue
		var f := F.new(); f.L = 4; f.k = gz[go[bi]]; f.bi = bi; _geo(f, "B", bi, 1, true)
		f.asp = _aspetto(f)
		f.ri = ROOFS.size() if f.k == 1 else int(h2(f.asp - ASP0 - ASP_TETTOIE.bsearch(bi) if bi < ASP_NUOVI else f.asp, 7) * ROOFS.size())
		add_f(f); BLDS.append(f)
	for f in BLDS: bg_add(f)
	WorkerThreadPool.wait_for_task_completion(comp)
	var der: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/derivati.json"))
	for i in der.cut:
		var f: F = per_rdi.get(int(i))
		if f and not CORR_IDX.R.has(int(i)): f.cut = true
	for f in ROADS:  # strade aggiunte o cambiate (Cantaro, correzioni): il conto di core.js
		if f.pw and (f.rdi >= R_DATI or CORR_IDX.R.has(f.rdi)): calcola_cut(f)
	var seen := {}
	for c in gridL[0].values():
		for f: F in c:
			if f.L != 0 or not (f.t == 0 or f.t == 8 or f.t == 2) or seen.has(f.id): continue
			seen[f.id] = true
			var b := f.bb
			for y in range(maxi(0, floori(b[1] / BCS)), mini(BGH - 1, floori(b[3] / BCS)) + 1):
				for x in range(maxi(0, floori(b[0] / BCS)), mini(BGW - 1, floori(b[2] / BCS)) + 1):
					var i := y * BGW + x
					if not agrid.has(i): agrid[i] = []
					agrid[i].append(f)
	for b in D.get("BR", []):
		if b.size() >= 5: BRIDGE(b[0] * U, b[1] * U, b[2] * U, b[3] * U, D.cls[b[4]], b[5] if b.size() > 5 else 0.0)
	# grafo
	NODES.resize((D.N as Array).size())
	for i in NODES.size(): NODES[i] = D.N[i] * U
	NN = NODES.size() / 2
	gz = GREZZI.E[0]; go = GREZZI.E[1]
	for i in go.size() - 1:
		var o := go[i]; var E_ := Edge.new(); E_.a = gz[o]; E_.b = gz[o + 1]; E_.cls = D.cls[gz[o + 2]]; E_.ow = gz[o + 3]; E_.drive = gz[o + 4]; E_.ped = gz[o + 5]
		E_.p = _dec_g("E", i, 6); E_.n = E_.p.size() / 2; E_.w = D.rw[gz[o + 2]] * PXM
		var l := 0.0
		for j in range(2, E_.p.size(), 2): l += Vector2(E_.p[j] - E_.p[j - 2], E_.p[j + 1] - E_.p[j - 1]).length()
		E_.len = l; EDGES.append(E_)
	ADJ.resize(NN)
	for i in NN: ADJ[i] = []
	for i in EDGES.size(): ADJ[EDGES[i].a].append([i, 1]); ADJ[EDGES[i].b].append([i, -1])
	for i in EDGES.size():
		var E_ := EDGES[i]; var last := -1
		for k in E_.n:
			var c := gi(floori(E_.p[2 * k] / CS), floori(E_.p[2 * k + 1] / CS))
			if not egrid.has(c): egrid[c] = []
			var arr: Array = egrid[c]
			if c != last and (arr.is_empty() or arr[arr.size() - 1] != i): arr.append(i)
			last = c
	for i in NN:
		var c := gi(floori(NODES[2 * i] / CS), floori(NODES[2 * i + 1] / CS))
		if not ngrid.has(c): ngrid[c] = []
		ngrid[c].append(i)
	for i in range(0, (D.T as Array).size(), 2):
		var x: float = D.T[i] * U; var y: float = D.T[i + 1] * U; var k := gi(floori(x / CS), floori(y / CS))
		if not REALT.has(k): REALT[k] = []
		REALT[k].append([x, y, 30 + h2(i, 3) * 16])
	for d in D.D: DIST.append({t = d[0], x = d[1] * U, y = d[2] * U, r = d[3] * PXM})
	for l in D.L: LBL.append({t = l[0], x = l[1] * U, y = l[2] * U})
	for i in (D.P as Array).size():
		var p: Array = D.P[i]
		POIS.append({i = i, c = p[0], x = p[1] * U, y = p[2] * U, n = D.PN[p[3]], t = D.PT[p[4]] if D.has("PT") else ""})
	for m in D.MS: MISS.append({t = m[0], d = m[1], x = m[2] * U, y = m[3] * U})
	# partenza
	var n := nearest_drive_node(D.spawn[0] * U, D.spawn[1] * U)
	SPAWN = {x = NODES[2 * n], y = NODES[2 * n + 1], n = n}
	player.x = SPAWN.x; player.y = SPAWN.y; player.a = -PI / 2; player.hp = 100; player.in_car = null; player.walk = 0; player.last_hurt = -99
	player.hit_cd = 0.0
	cam_x = SPAWN.x; cam_y = SPAWN.y
	# auto di partenza
	var oo = null
	for o in ADJ[SPAWN.n]:
		if EDGES[o[0]].drive: oo = o; break
	var x: float = SPAWN.x + 40; var y: float = SPAWN.y; var a := 0.0
	if oo:
		var E_ := EDGES[oo[0]]; var q := ep(E_, oo[1], 1); var dx: float = q.x - SPAWN.x; var dy: float = q.y - SPAWN.y; var l := Vector2(dx, dy).length()
		if l == 0: l = 1
		var t := minf(1, 90 / l)
		a = atan2(dy, dx); x = SPAWN.x + dx * t - dy / l * E_.w * 0.25; y = SPAWN.y + dy * t + dx / l * E_.w * 0.25
	cars.append(make_car(x, y, a, "", "#e8c13a"))
	for o in [[-sin(a) * -34, cos(a) * -34], [sin(a) * -34, -cos(a) * -34], [0, 40], [0, -40]]:
		if free_circle(x + o[0], y + o[1], 7): SPAWN.x = x + o[0]; SPAWN.y = y + o[1]; break
	player.x = SPAWN.x; player.y = SPAWN.y
	dopo_core()
	print("G: mappa caricata in %d ms (%d edifici, %d strade, %d archi)" % [Time.get_ticks_msec() - t0, BLDS.size(), ROADS.size(), EDGES.size()])
	carica_moduli()
	_celle.clear(); _zone.clear()
	for d in _fini: d.clear()  # i moduli hanno aggiunto ostacoli
	for k in 25: manage_spawns()
	cur_district = district_at(player.x, player.y); cur_street = street_at(player.x, player.y)
	prepara_posti()
	_prepara_blocchi()
	if nuovo: Pronti.scrivi("mappa", {D = D, r = R_DATI, idx = CORR_IDX, err = CORR_ERR, grezzi = GREZZI, geo = _geo_l, spezzate = _spezzate, scale = _scale_l})
	_geo_l = []; _spezzate = {}; _scale_l = {}
	loaded = true

## agganci per i moduli successivi (in JS erano funzioni globali definite più avanti)
func dopo_core() -> void: pass
func prepara_posti() -> void: pass
func limite_fps() -> void: pass
## 0.13.3: prima di "Tocca per iniziare" si vede solo l'anello che gira: i thread lavorano a priorità alta (quelli a priorità bassa
## sono il 30%) e il thread principale fa pezzi più lunghi. Dopo il tocco si torna ai pezzi da 3-4 ms
func fretta() -> bool: return false
func _prepara_blocchi() -> void: pass
func carica_moduli() -> void: pass
func demo_tick(_dt: float) -> void: pass
func update_interior(_dt: float) -> void: pass
func heli_step(_dt: float) -> void: pass
func plane_step(_dt: float) -> void: pass
func ai_goon(_c: E, _dt: float) -> Dictionary: return {throttle = 0.0, steer = 0.0, hand = true}
func story_update(_dt: float) -> void: pass
func story_respawn() -> Dictionary: return {x = SPAWN.x, y = SPAWN.y}
func after_respawn(_t: String) -> void: pass
func int_free(_x: float, _y: float, _r: float, _car := false) -> bool: return true
func near_service(): return null
func use_service(_s) -> void: pass
func near_door(): return null
func enter_door(_d) -> void: pass
func ped_special(_p: E, _dt: float) -> bool: return false
func sfx(_k: String) -> void: pass
func flash_hurt() -> void: pass
func show_district(_n: String) -> void: pass
func impostazioni_salva() -> void: pass
var dlg_open := false
var pp := {}
var ultimo_us := Vector2i.ZERO  # update e render dell'ultimo fotogramma (pannello di debug)
var prof := [0, 0, 0]  # µs di update, µs di render, fotogrammi (misure per DebugShot)

# ------------------------------------------------------------------ agganci del ciclo (Main) e dei comandi touch (Comandi)
func avvio() -> void:
	started = true; paused = false
	player.look = {sex = "m", skin = 1, hair = 1, style = 1, shirt = 0, pants = 0, top = "maglietta", width = 1}
func puo_aggiornare() -> bool: return not paused and not dlg_open
func dopo_render(_dt: float) -> void: pass
func camera_rot() -> float: return 0.0
func camera_off() -> Vector2: return Vector2.ZERO  # spostamento dello schermo in px (fumo, notte.js)
func tasto(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_E or e.physical_keycode == KEY_ENTER: toggle_car()
func menu_on() -> bool: return false
func joy_attivo() -> bool: return true
func attack() -> void: pass
func btn_visibile(n: String) -> bool:
	match n:
		"car": return true
		"hand": return player.in_car != null
		"atk", "wpn": return player.in_car == null
	return false
## [testo, sfondo, colore testo] ("" = quello del CSS)
func btn_testo(n: String) -> Array:
	match n:
		"car":
			var nc: bool = not player.in_car and nearest_car() != null
			var nd: bool = started and near_door() != null
			var svc = near_service() if INT else null
			var t: String = svc.label if svc else ("ENTRA" if nd else ("SCENDI" if player.in_car else "SALI"))
			if not player.in_car and not nc and not nd: return [t, "#7d7666", "#2a2a2a"]
			return [t, "", ""]
		"hand": return ["FRENO", "", ""]
		"atk": return ["COLPISCI", "", ""]
		"wpn": return ["✊", "", ""]
	return ["", "", ""]
func premi(n: String) -> void:
	match n:
		"car": toggle_car()
		"hand": hand_btn = true
		"atk": attack()
func rilascia(n: String) -> void:
	if n == "hand": hand_btn = false

# ------------------------------------------------------------------ prove automatiche (DebugShot)
func debug_prepara(a: Dictionary) -> void:
	if a.has("zoom"): user_zoom = float(a.zoom)
	if a.has("at"):
		var xy: PackedStringArray = a.at.split(",")
		var p := Vector2(float(xy[0]) * PXM, float(xy[1]) * PXM)
		if not free_circle(p.x, p.y, 7): p = Vector2(debug_libero(p.x, p.y))
		player.x = p.x; player.y = p.y
	if a.has("ang"): player.a = float(a.ang)
	match a.get("fai", ""):
		"auto", "guida":
			var c := make_car(player.x, player.y, player.a, "", "#e8c13a")
			if a.has("ang"): c.a = float(a.ang)
			cars.append(c); player.in_car = c
	cam_x = player.x; cam_y = player.y
	var tg: E = player.in_car if player.in_car else player
	cam_z = base_z * user_zoom * (1.05 if player.in_car else 1.75)
	debug_moduli(a)
func debug_moduli(_a: Dictionary) -> void: pass
func debug_libero(x: float, y: float) -> Vector2:
	var r := 10.0
	while r < 600:
		var an := 0.0
		while an < 6.283:
			var px := x + cos(an) * r; var py := y + sin(an) * r
			if free_circle(px, py, 10): return Vector2(px, py)
			an += 0.35
		r += 15
	return Vector2(x, y)
