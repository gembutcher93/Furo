extends "res://scripts/g/gp_salto.gd"
## 0.13.5: Ozieri a terrazze. tools/terrazze.py calcola una volta sola le quote delle strade, le piazze in piano e i muri tra un livello e
## l'altro e li scrive in data/terrazze.bin (si correggono in data/terrazze-regole.json; data/terrazze.json è lo stesso in chiaro).
## Qui: lettura, quota() che conosce i muri (di qua e di là la quota giusta), collisioni e salto. Mesh in Terrazze3D.gd.
## Muri e ringhiere fermano solo con la città 3D accesa: il 2D puro e la guida (h_at) restano com'erano.

const MURETTO_H := .8          # m sopra il livello alto, dove al posto della ringhiera c'è un muretto
const RINGHIERA_H := 1.0
const BORDO_H := .5            # cima del muro senza ringhiera: ferma chi cammina, si scavalca
const MURO_R := 4.0            # px: mezzo spessore per le collisioni
const GRADINO := .4            # m: sotto è un cordolo, si passa
var TN := 0                    # punti per lato della griglia (0 = niente terrazze)
var TX0 := 0.0; var TY0 := 0.0 # px dell'angolo
var TP := 12.5                 # px tra due punti
var TBASE := 0.0
var TNQ := 0
var TQ := PackedByteArray()    # quote: u16 in cm sopra TBASE
var TLIV := PackedByteArray()  # quanto è fitta la mesh nel quadrato da 5 m
var TFLAG := PackedByteArray() # celle tagliate da un muro
var TG := {}                   # lato tagliato (punto * 2 + verso) -> Vector3(dove 0..1, quota di qua, quota di là)
var TMU: Array = []            # muri: {a aspetto, s solido, p [x, y, sotto, sopra, ringhiera] in m, u metri dall'inizio, muretto}
var TMB := {}                  # blocco 3D -> tratti Vector2i(muro, tratto)
var _tseg := {}                # riquadro da 50 m -> tratti solidi [x1, y1, x2, y2, salto1, salto2, cima, quota media]
var _t3d := false              # muri attivi (città 3D accesa)

func carica_quote() -> void:
	super()
	if FileAccess.file_exists("res://data/terrazze.bin"): _carica_terrazze(FileAccess.get_file_as_bytes("res://data/terrazze.bin").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
func _carica_terrazze(d: PackedByteArray) -> void:
	if d.size() < 40 or d.slice(0, 4).get_string_from_ascii() != "FT01": push_error("terrazze.bin non valido"); return
	TX0 = d.decode_float(4) * PXM; TY0 = d.decode_float(8) * PXM; TP = d.decode_float(12) * PXM; var n := d.decode_u32(16); TBASE = d.decode_float(20); TNQ = d.decode_u32(24)
	var o := 32; var np := d.decode_u32(28); var im := Image.new(); im.load_png_from_buffer(d.slice(o, o + np)); o += np
	if im.get_format() != Image.FORMAT_LA8: im.convert(Image.FORMAT_LA8)
	TQ = im.get_data(); TLIV = d.slice(o, o + TNQ * TNQ); o += TNQ * TNQ
	TG.clear(); TFLAG.resize(n * n); TFLAG.fill(0)
	var m := d.decode_u32(o); o += 4
	for i in m:
		var k := d.decode_u32(o); TG[k] = Vector3(d.decode_u8(o + 4) / 255.0, TBASE + d.decode_u16(o + 6) * .01, TBASE + d.decode_u16(o + 8) * .01); o += 12
		var c := k >> 1; TFLAG[c] = 1; c -= 1 if k & 1 else n
		if c >= 0: TFLAG[c] = 1
	TMU.clear(); TMB.clear(); _tseg.clear(); _fini[3].clear()
	m = d.decode_u32(o); o += 4
	for i in m:
		var M := {a = d.decode_u8(o), s = d.decode_u8(o + 1) > 0, muretto = false, p = PackedFloat32Array(), u = PackedFloat32Array()}; var q := d.decode_u16(o + 2); o += 4; var u := 0.0
		for j in q:
			M.p.append_array([d.decode_float(o), d.decode_float(o + 4), TBASE + d.decode_u16(o + 8) * .01, TBASE + d.decode_u16(o + 10) * .01, d.decode_float(o + 12)]); o += 16
			if j: u += Vector2(M.p[j * 5] - M.p[j * 5 - 5], M.p[j * 5 + 1] - M.p[j * 5 - 4]).length()
			M.u.append(u)
		M.muretto = M.a == 1 and i % 2 == 0  # la pietra a secco ha spesso il muretto al posto del ferro
		TMU.append(M)
		for j in q - 1: _tratto(M, i, j)
	TN = n
func _tratto(M: Dictionary, i: int, j: int) -> void:
	var p: PackedFloat32Array = M.p; var k := j * 5; var x1 := p[k] * PXM; var y1 := p[k + 1] * PXM; var x2 := p[k + 5] * PXM; var y2 := p[k + 6] * PXM
	TMB.get_or_add(floori((y1 + y2) / 2 / 2500.0) * 100000 + floori((x1 + x2) / 2 / 2500.0), []).append(Vector2i(i, j))
	var h1 := p[k + 3] - p[k + 2]; var h2 := p[k + 8] - p[k + 7]
	if not M.s or maxf(h1, h2) < GRADINO: return
	var cima := (MURETTO_H if M.muretto else RINGHIERA_H) if p[k + 4] > 0 and p[k + 9] > 0 else BORDO_H
	var s := [x1, y1, x2, y2, h1, h2, cima, (p[k + 2] + p[k + 3] + p[k + 7] + p[k + 8]) / 4]
	for cy in range(floori((minf(y1, y2) - 12) / BCS), floori((maxf(y1, y2) + 12) / BCS) + 1):
		for cx in range(floori((minf(x1, x2) - 12) / BCS), floori((maxf(x1, x2) + 12) / BCS) + 1): _tseg.get_or_add(cy * BGW + cx, []).append(s)

# ------------------------------------------------------------------ quote
## l'unica funzione che dà la quota a tutti (terreno, persone, auto, oggetti, porte, salto). Fuori dal paese resta quella di prima
func quota(x: float, y: float) -> float:
	var gx := (x - TX0) / TP; var gy := (y - TY0) / TP
	if TN == 0 or gx < 0 or gy < 0 or gx >= TN - 1 or gy >= TN - 1: return super(x, y)
	return quota_t(x, y) if TERR3D.is_empty() else quota_t(x, y) + _ritocco(x, y)
## la stessa senza i ritocchi del pennello Terreno, solo dentro il riquadro delle terrazze (gr_ritocchi ci lavora sopra)
func quota_t(x: float, y: float) -> float:
	var gx := clampf((x - TX0) / TP, 0, TN - 1.001); var gy := clampf((y - TY0) / TP, 0, TN - 1.001)
	var i := int(gx); var j := int(gy); var k := j * TN + i; var fx := gx - i; var fy := gy - j
	if TFLAG[k]: return _quota_tagliata(j, i, Vector2(fx, fy))
	k *= 2; var s := TN * 2
	# 0.13.6: gli stessi due triangoli della mesh (sui pendii ripidi l'interpolazione dei quattro angoli stava fino a 21 cm più in alto)
	var a := TQ.decode_u16(k); var c := TQ.decode_u16(k + s + 2)
	if fx >= fy: var b := TQ.decode_u16(k + 2); return TBASE + .01 * (a + (b - a) * fx + (c - b) * fy)
	var d := TQ.decode_u16(k + s); return TBASE + .01 * (a + (d - a) * fy + (c - d) * fx)
func quota_hud(x: float, y: float) -> float: return quota(x, y) if _t3d else super(x, y)
const ANG := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
## una cella tagliata: [centro, zone]; zona = [punti (0..1) in senso orario, quote, quota al centro]: i triangoli sono centro + due punti di fila
## (la mesh e la quota usano gli stessi)
func zone_cella(j: int, i: int) -> Array:
	var P := PackedVector2Array(); var H := PackedFloat32Array(); var tagli: Array = []; var k := j * TN + i; var cen := Vector2.ZERO; var med := 0.0
	for n in 4:
		var a: Vector2 = ANG[n]; var h := TBASE + TQ.decode_u16(((j + int(a.y)) * TN + i + int(a.x)) * 2) * .01; P.append(a); H.append(h); med += h / 4
		var g = TG.get([k * 2, (k + 1) * 2 + 1, (k + TN) * 2, k * 2 + 1][n])
		if g == null: continue
		var b: Vector2 = ANG[(n + 1) % 4]; var q: Vector2 = a.lerp(b, g.x if n < 2 else 1.0 - g.x); cen += q
		P.append(q); H.append(g.y if n < 2 else g.z); tagli.append(P.size()); P.append(q); H.append(g.z if n < 2 else g.y)
	var Z: Array = []; var m := P.size(); var nt := tagli.size()
	cen = cen / nt if nt > 1 else Vector2(.5, .5)
	for t in nt:
		var a: int = tagli[t]; var b: int = tagli[(t + 1) % nt] + (m if t == nt - 1 else 0); var p := PackedVector2Array(); var h := PackedFloat32Array()
		for q in range(a, b): p.append(P[q % m]); h.append(H[q % m])
		Z.append([p, h, med if nt == 1 else (h[0] + h[-1]) / 2])
	return [cen, Z]
func _quota_tagliata(j: int, i: int, f: Vector2) -> float:
	var Z := zone_cella(j, i); var c: Vector2 = Z[0]; var v := f - c; var best := -INF; var out := TBASE
	for z: Array in Z[1]:
		var P: PackedVector2Array = z[0]; var H: PackedFloat32Array = z[1]
		for n in P.size() - 1:
			var a := P[n] - c; var b := P[n + 1] - c; var d := a.cross(b)
			if absf(d) < 1e-9: continue
			var wa := v.cross(b) / d; var wb := a.cross(v) / d; var m := minf(minf(wa, wb), 1 - wa - wb)
			if m > best: best = m; out = z[2] + wa * (H[n] - z[2]) + wb * (H[n + 1] - z[2])
			if m >= 0: return out
	return out

# ------------------------------------------------------------------ collisioni (solo con la città 3D accesa)
func update(dt: float) -> void:
	var on: bool = c3d != null and c3d.attiva
	if on != _t3d: _t3d = on; cambia_modo()
	super(dt)
func cambia_modo() -> void: _celle.clear(); _zone.clear()
func _muro_a(x: float, y: float, r: float) -> Array:
	for s: Array in fine(3, _tseg, x, y):
		if seg_d2(x, y, s[0], s[1], s[2], s[3]) < r * r: return s
	return EMPTY
func _cel_bit(x: float, y: float) -> int:
	return 0 if _t3d and _muro_a(x, y, MURO_R + CEL_R) else super(x, y)
func solid_at(x: float, y: float, car := false) -> bool:
	var casa: bool = super(x, y, car)
	if _t3d and not (casa and SOLID_HARD):
		var s := _muro_a(x, y, MURO_R)
		if s:
			var a := Vector2(s[0], s[1]); var d := Vector2(s[2], s[3]) - a; var h: float = lerpf(s[4], s[5], clampf((Vector2(x, y) - a).dot(d) / maxf(d.length_squared(), .01), 0, 1))
			# 0.15.0: cur_o si legge solo dal thread principale: è un oggetto contato, letto mentre cambia chiudeva Godot (i thread della città passano di qui)
			if h >= GRADINO:
				SOLID_HARD = true; SOLID_H = INF if casa else (s[6] if OS.get_thread_caller_id() == _filo and cur_o and quota(cur_o.x, cur_o.y) > s[7] else h + s[6])  # dall'alto solo la ringhiera, dal basso tutto il muro
				return true
	return casa

# ------------------------------------------------------------------ i tre posti (solo con la città 3D): Curva del Gobbo, piazza San Francesco, via Trento
const GOBBO_ALBERI := [[30189.3, 25078, 1.5], [30188.6, 25086, 1.9], [30189.5, 25092, 1.5], [30184.5, 25074, 1.7], [30184, 25083, 1.4], [30183.5, 25098, 1.6]]  # x, y, raggio della chioma (m)
const GOBBO_ARBUSTI := [[30190.6, 25073.5], [30190.8, 25075.5], [30190.9, 25080.5], [30190.6, 25082.5], [30191, 25084], [30190.8, 25089], [30190.5, 25090.5], [30187, 25071], [30186, 25069.8], [30182.5, 25072], [30181.8, 25078.5], [30182.3, 25088], [30182, 25094]]
const GOBBO_STALLI := [30193.3, 25073.0, 30194.0, 25095.5, 4]  # riga lungo il muro, quanti
const SF_LAMPIONI := [[30301.5, 25255.5, 2.3], [30307.5, 25266.5, 2.7], [30297.5, 25268, 0.0]]
func attach(m: Node2D) -> void:
	super(m); m.get_tree().root.set_canvas_cull_mask_bit(4, false)  # Ctx.S_SOLO3D: lo vedono solo le piastrelle del suolo 3D
func dopo_core() -> void:
	super()
	if TN == 0: return
	DECOR.append({x = 301940.0, y = 250840.0, r = 200, fisso = true, solo3d = true, lo = _stalli_gobbo})
	for f in ROADS:
		if f.rdi == CIOTTOLI_VIA:
			var P := _ciottoli_linea(f); var b := Rect2(P[0], Vector2.ZERO)
			for q in P: b = b.expand(q)
			var c := b.get_center(); DECOR.append({x = c.x, y = c.y, r = maxf(b.size.x, b.size.y) / 2 + 60, fisso = true, solo3d = true, lo = _ciottoli.bind(P, f.w / 2 - .5)})
func _stalli_gobbo(x: Ctx) -> void:
	var a := Vector2(GOBBO_STALLI[0], GOBBO_STALLI[1]) * PXM; var b := Vector2(GOBBO_STALLI[2], GOBBO_STALLI[3]) * PXM; var u := (b - a).normalized(); var n := Vector2(-u.y, u.x)
	if n.x < 0: n = -n
	x.save(); x.stroke_style = "#3f7fc4"; x.line_width = 1.4; x.begin_path(); x.move_to(a.x + n.x * 20, a.y + n.y * 20); x.line_to(b.x + n.x * 20, b.y + n.y * 20)
	for i in int(GOBBO_STALLI[4]) + 1: var p := a.lerp(b, i / float(GOBBO_STALLI[4])); x.move_to(p.x, p.y); x.line_to(p.x + n.x * 20, p.y + n.y * 20)
	x.stroke(); x.restore()
## 0.16.1: l'acciottolato di San Francesco è solo su questa via e scende fino a CIOTTOLI_FINE, subito dopo la curva a gomito (se Gem lo vuole
## più su o più giù si sposta questo punto, in metri); da lì asfalto
const CIOTTOLI_VIA := 1802
const CIOTTOLI_FINE := Vector2(30262, 25195)
## la linea da pavimentare: dall'alto fino a CIOTTOLI_FINE, accorciata dove comincia la carreggiata di un'altra strada
func _ciottoli_linea(f: F) -> PackedVector2Array:
	var V := to_v2(f.p); var fine := CIOTTOLI_FINE * PXM; var P := PackedVector2Array([V[0]]); var bi := 0; var bd := INF; var bq := V[0]
	for i in V.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(fine, V[i], V[i + 1])
		if q.distance_to(fine) < bd: bd = q.distance_to(fine); bi = i; bq = q
	for i in range(1, bi + 1): P.append(V[i])
	P.append(bq)
	while P.size() > 1:  # in cima: via quello che sta sopra un'altra strada che arriva allo stesso incrocio
		var d := (P[1] - P[0]).normalized()
		if P[0].distance_to(P[1]) < 4: P.remove_at(0); continue
		if not _su_altra(f, P[0]): break
		P[0] += d * 2
	return P
func _su_altra(f: F, q: Vector2) -> bool:
	for o: F in ROADS:
		if is_same(o, f) or o.cls == "steps" or q.x < o.bb[0] - 60 or q.x > o.bb[2] + 60 or q.y < o.bb[1] - 60 or q.y > o.bb[3] + 60: continue
		for i in range(2, o.p.size(), 2): if Geometry2D.get_closest_point_to_segment(q, Vector2(o.p[i - 2], o.p[i - 1]), Vector2(o.p[i], o.p[i + 1])).distance_to(q) < o.w / 2 + 2: return true
	return false
## acciottolato con le guide di pietra: due strisce lungo la via e una fascia ogni 5 m
func _ciottoli(x: Ctx, P: PackedVector2Array, hw: float) -> void:
	var R := Rnd.new(5); x.save(); x.line_join = 1
	var linea := func(off: float, w: float, col: String) -> void:
		x.stroke_style = col; x.line_width = w; x.begin_path()
		for i in P.size():
			var d := (P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]).normalized(); var q := P[i] + Vector2(-d.y, d.x) * off
			if i: x.line_to(q.x, q.y)
			else: x.move_to(q.x, q.y)
		x.stroke()
	linea.call(0.0, hw * 2, "#8d8473")
	for i in P.size() - 1:
		var L := P[i].distance_to(P[i + 1]); var d := (P[i + 1] - P[i]) / maxf(L, .1); var n := Vector2(-d.y, d.x); var s := 0.0
		while s < L:  # ciottoli chiari e scuri sparsi: la grana vera la dà lo shader del suolo
			var o := R.n() * 2 - 1; var c := P[i] + d * s + n * o * hw * .95; x.fill_style = "#a59a86" if R.n() < .5 else "#766e60"; x.fill_rect(c.x - 1, c.y - .8, 2, 1.6); s += .7
	for o: float in [-hw + 2, -hw * .33, hw * .33, hw - 2]: linea.call(o, 3.0, "#b9ae98")
	var tot := 0.0; var pross := 0.0; x.stroke_style = "#c2b8a3"; x.line_width = 4.5
	for i in P.size() - 1:
		var L := P[i].distance_to(P[i + 1]); var d := (P[i + 1] - P[i]) / maxf(L, .1); var n := Vector2(-d.y, d.x)
		while pross <= tot + L: var c := P[i] + d * (pross - tot); x.begin_path(); x.move_to(c.x - n.x * hw, c.y - n.y * hw); x.line_to(c.x + n.x * hw, c.y + n.y * hw); x.stroke(); pross += 50.0
		tot += L
	for k: int in [0, P.size() - 1]:  # dove finisce, una fascia di lastre di traverso
		var d := (P[mini(k + 1, P.size() - 1)] - P[maxi(k - 1, 0)]).normalized(); var n := Vector2(-d.y, d.x); x.stroke_style = "#a79c86"; x.line_width = 4.0; x.begin_path(); x.move_to(P[k].x - n.x * (hw + 1), P[k].y - n.y * (hw + 1)); x.line_to(P[k].x + n.x * (hw + 1), P[k].y + n.y * (hw + 1)); x.stroke()
		x.stroke_style = "#6f6656"; x.line_width = .5
		for j in 9: var o: Vector2 = P[k] + n * hw * (j - 4) / 4.0; x.begin_path(); x.move_to(o.x - d.x * 2, o.y - d.y * 2); x.line_to(o.x + d.x * 2, o.y + d.y * 2); x.stroke()
	x.restore()

## un'auto ferma qui tocca un muro? (prova automatica)
func muro_auto(x: float, y: float, a: float) -> bool:
	for p in CARPTS:
		var q := Vector2(x, y) + p.rotated(a); var s := _muro_a(q.x, q.y, MURO_R)
		if s and maxf(s[4], s[5]) >= GRADINO and solid_at(q.x, q.y, true) and SOLID_HARD: return true
	return false
func ponte_vicino(x: float, y: float) -> bool:
	for B: Bridge in BRIDGES: if Vector2(x - B.cx, y - B.cy).length() < B.lh + B.wh + 40: return true
	return false

# ------------------------------------------------------------------ mappa come la vede il gioco, per tools/terrazze.py (DebugShot --esporta-terreno=file.json)
## strade (carreggiata + marciapiede), palazzi, muri che ci sono già, piazze, porte 3D e tutti i punti da raggiungere; metri
func esporta_terreno(file: String) -> void:
	var m := func(p: PackedFloat32Array) -> Array: return Array(p).map(func(v: float) -> float: return snappedf(v / PXM, .001))
	var J := {W = WX / PXM, H = WY / PXM, strade = [], case = [], muri = [], aree = [], ponti = [], punti = [], tettoie = []}
	for f in ROADS: J.strade.append({id = f.rdi, cls = f.cls, pr = f.pr, w = f.w / PXM, m = _marciapiede(f) / PXM, pw = f.pw / PXM, n = f.name, cut = f.cut, p = m.call(f.p)})
	for f in BLDS: J.case.append({id = f.bi, por = f.por != null, p = m.call(f.p)})
	var visti := {}
	for l in bgrid.values():
		for f: F in l:
			if f.hard and not visti.has(f): visti[f] = 1; J.muri.append({alt = minf(f.alt, 99.0), p = m.call(f.p)})
	visti.clear()
	for l in gridL[0].values():
		for f: F in l:
			if not visti.has(f): visti[f] = 1; J.aree.append({t = f.t, si = f.si, p = m.call(f.p)})
	for f in TETTOIE: J.tettoie.append(m.call(f.p))
	for B: Bridge in BRIDGES: J.ponti.append([B.cx / PXM, B.cy / PXM, B.ux, B.uy, B.lh / PXM, B.wh / PXM, B.pr])
	var punto := func(n: String, x: float, y: float, porta := false) -> void: J.punti.append({n = n, x = x / PXM, y = y / PXM, porta = porta})
	punto.call("Studio", STUDIO_3D.x, STUDIO_3D.y, true)
	for p in POIS:
		if enterable(p) and porta_vera(p): var d = porta_vera(p); punto.call(str(p.n), d.x, d.y, true)
	for q in [["Partenza", SPAWN], ["Ospedale", OSP_DOOR], ["Pronto soccorso", PS_DOOR], ["Commissariato", POL_DOOR]]: punto.call(q[0], q[1].x, q[1].y)
	for n in NPCS: var s: Dictionary = npc_spot(n); punto.call("Commissioni: " + n.who, s.x, s.y)
	for k in QDEST: punto.call("Consegna: " + k, QDEST[k].x * PXM, QDEST[k].y * PXM)
	for q in PPOS: var w: Dictionary = wall_spot(q[0] * PXM, q[1] * PXM); punto.call("Manifesto", w.x, w.y)
	for s in STOPS: var p: Dictionary = stop_spot(s); punto.call("Fermata " + str(s.n), p.x, p.y)
	for c in cars: if c.ai == "": punto.call("Auto ferma", c.x, c.y)
	var f := FileAccess.open(file, FileAccess.WRITE); f.store_string(JSON.stringify(J)); f.close()
	print("ESPORTA: %d strade, %d case, %d muri, %d aree, %d punti" % [J.strade.size(), J.case.size(), J.muri.size(), J.aree.size(), J.punti.size()])
