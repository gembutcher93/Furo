extends "res://scripts/g/g0_core.gd"
## Il disegno di core.js: render(), aree dipinte, strade, tetti, tettoie, portici, ponti, alberi, auto, animali, etichette.
## Quello che non cambia (aree, strade, edifici) si disegna una volta in blocchi da 250 m e resta nel RenderingServer;
## il resto si ridisegna a ogni fotogramma su elementi che si svuotano. Gli strati hanno lo z dell'ordine di render().

const BLK := 2500.0
const GCH := 5000.0
const GRES := 500
const SPR_M := 24.0
const LW := "rgba(255,255,255,.88)"

enum {Z_TERRENO = -100, Z_AREE = -91, Z_TE = -90, Z_ACQUE = -89, Z_FILARI = -88, Z_MARC = -87, Z_CORDOLO = -86, Z_ASF = -85, Z_STRISCE = -76, Z_FERR = -75,
	Z_SALITE = -77, Z_PAV = -71, Z_SOTTO = -70, Z_PONTI = -69, Z_MEZZO = -68, Z_OMBRE = -62, Z_TETTI = -61, Z_TETTI_DIN = -60, Z_TAGLI = -59, Z_PEDSOPRA = -58, Z_TETTOIE = -56,
	Z_ANIMALI = -55, Z_CHIOMA = -54, Z_TRONCHI = -53, Z_RILIEVO = -52, Z_GIOCATORE = -51, Z_ETICHETTE = -50}

var mondo: Node2D
var slot := {}   # z -> Node2D
var dyn := {}    # z -> Ctx sull'elemento dinamico dello strato
var chioma: Node2D
var chioma_mat: ShaderMaterial
var tele: Node
var stamp := 1

class Rnd:
	var s := 0
	func _init(seed: int) -> void: s = seed * 9301 + 49297
	func n() -> float:
		s = (s * 9301 + 49297) % 233280
		return s / 233280.0

# ------------------------------------------------------------------ preparazione
## prima della mappa: solo il nodo delle tele (servono già alla schermata iniziale e all'intro)
func attach_base(m: Node2D) -> void:
	mondo = m
	tele = Node.new(); tele.name = "Tele"; m.add_child(tele)
func attach(m: Node2D) -> void:
	_filo = OS.get_main_thread_id()
	if tele == null: attach_base(m)
	for z in [Z_TERRENO, Z_AREE, Z_TE, Z_ACQUE, Z_FILARI, Z_MARC, Z_CORDOLO] + range(Z_ASF, Z_ASF + 8) + [Z_SALITE, Z_STRISCE, Z_FERR, Z_PAV, Z_SOTTO, Z_PONTI, Z_MEZZO, Z_OMBRE, Z_TETTI, Z_TETTI_DIN, Z_TAGLI, Z_PEDSOPRA, Z_TETTOIE, Z_ANIMALI, Z_CHIOMA, Z_TRONCHI, Z_RILIEVO, Z_GIOCATORE, Z_ETICHETTE]:
		var n: Node2D
		n = Node2D.new()
		if z == Z_CHIOMA:
			chioma = n
			chioma_mat = ShaderMaterial.new(); chioma_mat.shader = load("res://shaders/chioma.gdshader")
		n.z_index = z; n.z_as_relative = false; n.name = "Z%d" % (z + 200)
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		m.add_child(n); slot[z] = n
		var it := Ctx.nuovo_item()
		RenderingServer.canvas_item_set_parent(it, n.get_canvas_item())
		RenderingServer.canvas_item_set_visibility_layer(it, Ctx.S_MOBILE)
		dyn[z] = Ctx.new(it)
	_prepara_texture()
	if not blocchi_pronti: _prepara_blocchi()
	attach_moduli()

func attach_moduli() -> void: pass

var roofpat: Array = []
var pat_acqua
var veg_img: ImageTexture
var ombre_tex: ImageTexture
var ground_mat: Shader
func _prepara_texture() -> void:
	# tegole (tilePat): un motivo da 36×16 per colore
	for base in ROOFS + ["#c79a72"]:
		var t := Tela.nuova(tele, 36, 16, false)
		t.dipingi(func(x: Ctx) -> void: _tile_pat(x, base))
		roofpat.append(Ctx.pattern(t.get_texture()))
	# vegetazione e altimetria come texture per gli shader
	veg_img = ImageTexture.create_from_image(Image.create_from_data(VG.w, VG.h, false, Image.FORMAT_R8, VEG))
	# ombreggiatura dei rilievi dalle quote vere (tools/quote.py); sostituisce shadeCv della web app, fatto sulle quote finte di HG
	if ombre_img and not ombre_img.is_empty(): ombre_tex = ImageTexture.create_from_image(ombre_img); ombre_img = null
	(slot[Z_RILIEVO] as Node2D).modulate.a = Furo.OMBRE_INTENSITA
	(slot[Z_RILIEVO] as Node2D).visible = ombre
	ground_mat = load("res://shaders/terreno.gdshader")
	var ta := Tela.nuova(tele, 192, 192, false)
	ta.dipingi(func(x: Ctx) -> void:
		x.cap("round")
		for i in 70:
			var px := h2(i, 41) * 192; var py := h2(41, i) * 192; var l := 8 + h2(i, 7) * 22
			x.stroke_style = "rgba(190,225,245,.22)" if i % 3 else "rgba(20,60,90,.18)"; x.line_width = 1.6
			for o in [-192, 0, 192]: x.begin_path(); x.move_to(px + o, py); x.quadratic_curve_to(px + o + l / 2, py - 2, px + o + l, py); x.stroke())
	pat_acqua = Ctx.pattern(ta.get_texture())
	car_atlas = Tela.nuova(tele, 2048, 1024); car_atlas.come_atlante(192, 96)

func _tile_pat(x: Ctx, base: String) -> void:
	x.fill_style = Ctx.shade(base, -0.32); x.fill_rect(0, 0, 36, 16)
	for r in 2:
		var oy := r * 8; var ox := 6 if r else 0
		for i in range(-1, 4):
			var tx := ox + i * 12
			var g := Ctx.linear(tx + 1, 0, tx + 11, 0)
			g.add_color_stop(0, Ctx.shade(base, -0.18)); g.add_color_stop(.45, Ctx.shade(base, 0.14)); g.add_color_stop(1, Ctx.shade(base, -0.22))
			x.fill_style = g; x.fill_rect(tx + 1, oy, 10, 7)
			x.fill_style = Ctx.shade(base, -0.4); x.fill_rect(tx + 1, oy + 6, 10, 1.2)
			x.fill_style = Color(0, 0, 0, 0.05 + ((i * 7 + r * 3) % 5) * 0.03); x.fill_rect(tx + 1, oy, 10, 7)

# ------------------------------------------------------------------ terreno (pezzi da 500 m fatti dallo shader)
var ground_cache := {}   # chiave -> Tela
var ground_lru: Array = []
var ground_pool: Array = []
func ground_chunk(cx: int, cy: int, made: Array) -> Texture2D:
	var key := "%d,%d" % [cx, cy]
	var t: Tela = ground_cache.get(key)
	if t:
		ground_lru.erase(key); ground_lru.append(key)
		return t.get_texture()
	if made[0] >= 2: return null
	made[0] += 1
	if ground_pool.size() < 24:
		t = Tela.nuova(tele, GRES, GRES, false)
		var m := ShaderMaterial.new(); m.shader = ground_mat
		m.set_shader_parameter("veg_tex", veg_img); m.set_shader_parameter("veg_size", Vector2(VG.w, VG.h)); m.set_shader_parameter("vcell", VCELL)
		t.set_meta("mat", m); ground_pool.append(t)
	else:
		var old: String = ground_lru.pop_front()
		t = ground_cache[old]; ground_cache.erase(old)
	var mat: ShaderMaterial = t.get_meta("mat")
	mat.set_shader_parameter("origine", Vector2(cx * GCH, cy * GCH))
	t.shader_pieno(mat); t.set_meta("nata", Engine.get_frames_drawn())
	ground_cache[key] = t; ground_lru.append(key)
	return t.get_texture()
func draw_ground(x: Ctx, vx0: float, vy0: float, vx1: float, vy1: float) -> void:
	x.fill_style = "#a39f5e"; x.fill_rect(vx0 - 10, vy0 - 10, vx1 - vx0 + 20, vy1 - vy0 + 20)
	var made := [0]
	for cy in range(floori(vy0 / GCH), floori(vy1 / GCH) + 1):
		for cx in range(floori(vx0 / GCH), floori(vx1 / GCH) + 1):
			var c := ground_chunk(cx, cy, made)
			if c: x.draw_image(c, cx * GCH - 1, cy * GCH - 1, GCH + 2, GCH + 2)

# ------------------------------------------------------------------ alberi (celle da 100 m, calcolate nei thread)
const TM := 90.0
const FOREST_COLS := ["#2c5427", "#335d2c", "#28492a", "#3a6330", "#2f5a33"]
var tree_items := {}    # ci -> RID
var tree_lru: Array = []
var tree_jobs := {}     # ci -> id del compito (in calcolo)
var tree_done: Array = []
var tree_mutex := Mutex.new()
func _tree_ok(x: float, y: float) -> bool:
	return not on_road_at(x, y) and not solid_at(x, y) and area_at(x, y) != 0 and not paved_at(x, y)
func make_trees(ci: int, cx: int, cy: int) -> void:
	var list := alberi_cella(ci, cx, cy)
	var trunks := PackedFloat32Array()
	for i in range(0, list.size(), 4):
		if list[i + 3] != 1: trunks.append_array([list[i], list[i + 1], maxf(3.5, list[i + 2] * 0.11)])
	tree_mutex.lock()
	tree_done.append([ci, list, trunks])
	tree_mutex.unlock()
## alberi di una cella da 100 m: [x, y, raggio, tipo] (0 bosco, 1 macchia, 2 albero); solo letture, va bene nei thread (anche la città 3D)
func alberi_cella(ci: int, cx: int, cy: int) -> PackedFloat32Array:
	var list := PackedFloat32Array()
	var gy := 0
	while gy < CS:
		var gx := 0
		while gx < CS:
			var x := cx * CS + gx + h2(cx * 977 + gx, cy * 131 + gy) * 48; var y := cy * CS + gy + h2(cy * 577 + gy, cx * 313 + gx) * 48
			var r0 := h2(int(x), int(y) + 5)
			var cl := veg_c(x, y)
			if forest_v(x, y) > 0.5:
				if _tree_ok(x, y): list.append_array([x, y, 30 + r0 * 22, 0])
			elif cl == 2 and r0 < 0.55:
				if _tree_ok(x, y): list.append_array([x, y, 13 + r0 * 16, 1])
			elif (cl == 5 and r0 < 0.3) or (cl == 3 and r0 < 0.2) or (cl == 0 and r0 < 0.035) or (cl == 1 and r0 < 0.006):
				if _tree_ok(x, y): list.append_array([x, y, 24 + r0 * 70, 2])
			gx += 52
		gy += 52
	for t in REALT.get(ci, []): list.append_array([t[0], t[1], t[2], 2])
	return list
## 0.15.1: una cella subito, sul thread principale (chi ha bisogno dei tronchi prima che la camera ci arrivi)
func alberi_ora(cx: int, cy: int) -> void:
	var ci := gi(cx, cy)
	if tree_cells.has(ci) or tree_jobs.has(ci): return
	make_trees(ci, cx, cy); tree_mutex.lock()
	for i in range(tree_done.size() - 1, -1, -1):
		if tree_done[i][0] == ci: tree_cells[ci] = {trees = tree_done[i][1], trunks = tree_done[i][2]}; tree_done.remove_at(i); break
	tree_mutex.unlock()
func _trees_pump(cells: Array) -> void:
	tree_mutex.lock()
	var done := tree_done; tree_done = []
	tree_mutex.unlock()
	for d in done:
		var ci: int = d[0]
		if tree_jobs.get(ci, -1) is int and tree_jobs[ci] >= 0: WorkerThreadPool.wait_for_task_completion(tree_jobs[ci])  # finito: non aspetta
		tree_jobs.erase(ci)
		tree_cells[ci] = {trees = d[1], trunks = d[2]}
		tree_items[ci] = RID(); tree_lru.append(ci)  # la chioma 2D si dipinge solo se serve (0.13.3: col 3D mai)
		while tree_lru.size() > 48:
			var old: int = tree_lru.pop_front()
			if tree_items[old].is_valid(): Ctx.libera(tree_items[old])
			tree_items.erase(old); tree_cells.erase(old)
	for c in cells:
		var ci: int = c[0]
		if c[1] < 0 or c[2] < 0: continue
		if tree_items.has(ci):
			tree_lru.erase(ci); tree_lru.append(ci)
			if not vista3d.has_area() and not tree_items[ci].is_valid() and tree_cells.has(ci):
				var it := Ctx.nuovo_item()
				RenderingServer.canvas_item_set_parent(it, chioma.get_canvas_item())
				RenderingServer.canvas_item_set_material(it, chioma_mat.get_rid())
				_paint_trees(it, tree_cells[ci].trees); tree_items[ci] = it
		elif not tree_jobs.has(ci):
			tree_jobs[ci] = WorkerThreadPool.add_task(make_trees.bind(ci, c[1], c[2]))  # ogni compito va aspettato una volta
func _paint_trees(it: RID, l: PackedFloat32Array) -> void:
	var x := Ctx.new(it)
	x.fill_style = Color(0, 0, 0, .3)
	for i in range(0, l.size(), 4): x.circle(l[i] + l[i + 2] * .25, l[i + 1] + l[i + 2] * .3, l[i + 2])
	for i in range(0, l.size(), 4):
		var k := int(h2(int(l[i]), int(l[i + 1])) * 5)
		var t := l[i + 3]
		x.fill_style = "#556b2e" if t == 1 else ("#4d6b2f" if t == 2 else FOREST_COLS[k]); x.circle(l[i], l[i + 1], l[i + 2])
	for i in range(0, l.size(), 4):
		var r := l[i + 2]
		x.fill_style = "rgba(140,160,80,.35)" if l[i + 3] == 1 else "rgba(150,190,90,.22)"; x.circle(l[i] - r * .3, l[i + 1] - r * .3, r * .55)
	x.flush()

# ------------------------------------------------------------------ blocchi statici
var blk_feats := {}   # chiave blocco -> {aree, te, acque, strade, ferrovie, edifici}
var blk_items := {}   # chiave -> Array di RID
var blk_lru: Array = []
var grandi: Array = []        # aree, acque e ferrovie più grandi di un blocco: un elemento ciascuna
var grandi_items := {}
func _bkey(x: float, y: float) -> int: return floori(y / BLK) * 100000 + floori(x / BLK)
func _bl(k: int) -> Dictionary:
	if not blk_feats.has(k): blk_feats[k] = {aree = [], te = [], acque = [], strade = [], ferrovie = [], edifici = []}
	return blk_feats[k]
var blocchi_pronti := false
## solo dati: si può fare nel thread del caricamento
func _prepara_blocchi() -> void:
	blocchi_pronti = true
	var seen := {}
	for c in grid.values():
		for f: F in c:
			if seen.has(f.id): continue
			seen[f.id] = true
			_assegna(f)
func _assegna(f: F) -> void:
	var b := f.bb
	var big := (b[2] - b[0]) > BLK * 1.8 or (b[3] - b[1]) > BLK * 1.8
	if f.L == 2:
		# strade: un pezzo per blocco (punto medio dei segmenti); i segmenti lunghi si spezzano ogni 100 m
		if _spezzate.has(f.id):  # già spezzate (Pronti)
			for q in _spezzate[f.id]: _bl(q[0]).strade.append(_pezzo(f, q[1], q[2], q[3]))
			return
		var p0 := f.p; var p := PackedFloat32Array([p0[0], p0[1]])
		for i in range(2, p0.size(), 2):
			var ax := p0[i - 2]; var ay := p0[i - 1]; var bx := p0[i]; var by := p0[i + 1]
			var n := ceili(Vector2(bx - ax, by - ay).length() / 1000.0)
			for k in range(1, n + 1): p.append(ax + (bx - ax) * k / n); p.append(ay + (by - ay) * k / n)
		var cur := PackedFloat32Array(); var ck := -1; var fatti: Array = []
		for i in range(2, p.size(), 2):
			var k := _bkey((p[i - 2] + p[i]) / 2, (p[i - 1] + p[i + 1]) / 2)
			if k != ck:
				if cur.size(): var q := _pezzo(f, cur); _bl(ck).strade.append(q); fatti.append([ck, q.p, q.pv, q.bb])
				cur = PackedFloat32Array([p[i - 2], p[i - 1]]); ck = k
			cur.append(p[i]); cur.append(p[i + 1])
		if cur.size(): var q := _pezzo(f, cur); _bl(ck).strade.append(q); fatti.append([ck, q.p, q.pv, q.bb])
		_spezzate[f.id] = fatti
		return
	var k := _bkey((b[0] + b[2]) / 2, (b[1] + b[3]) / 2)
	match f.L:
		0:
			if f.t == 2 or f.t == 3 or f.t == 10 or f.t == 12 or f.t == 9: return
			if big: grandi.append(f)
			else: _bl(k).aree.append(f)
		1:
			if big: grandi.append(f)
			else: _bl(k).acque.append(f)
		3:
			if big: grandi.append(f)
			else: _bl(k).ferrovie.append(f)
		4: _bl(k).edifici.append(f)
		5: _bl(k).te.append(f)
func _pezzo(f: F, p: PackedFloat32Array, pv := PackedVector2Array(), bb := PackedFloat32Array()) -> F:
	var q := F.new(); q.id = f.id; q.L = 2; q.cls = f.cls; q.pr = f.pr; q.w = f.w; q.ow = f.ow; q.urb = f.urb; q.pw = f.pw; q.cut = f.cut; q.name = f.name; q.marc = f.marc
	q.p = p; q.pv = pv if pv.size() else to_v2(p); q.bb = bb if bb.size() else bb_of(p)
	return q

var _ctx_aperti: Array = []
func _item(z: int, list: Array) -> Ctx:
	var it := Ctx.nuovo_item()
	RenderingServer.canvas_item_set_parent(it, (slot[z] as Node2D).get_canvas_item())
	RenderingServer.canvas_item_set_visibility_layer(it, Ctx.S_FERMO)
	list.append(it)
	var x := Ctx.new(it)
	_ctx_aperti.append(x)
	return x
func _chiudi_ctx() -> void:
	for x: Ctx in _ctx_aperti: x.flush()
	_ctx_aperti.clear()

## un blocco diventa una lista di lavori piccoli (un'area, una strada, un tetto), eseguiti in ordine:
## tutti subito se il blocco è già in vista, altrimenti pochi millisecondi per fotogramma (niente picchi)
func lavori_blocco(k: int) -> Dictionary:
	var items: Array = []; var J: Array = []
	if ombre_tex:  # ombreggiatura dei rilievi cotta nel blocco (G0.7): un rettangolo dell'immagine a 20 m, niente lavoro per fotogramma
		var xo := _item(Z_RILIEVO, items); var bx := k % 100000; var by := k / 100000
		J.append(func() -> void: _ombre_blocco(xo.item, Rect2(bx * BLK, by * BLK, BLK, BLK)))
	var B: Dictionary = blk_feats.get(k, {})
	if B.is_empty():
		var c0 := _ctx_aperti; _ctx_aperti = []
		return {items = items, jobs = J, ctxs = c0, i = 0, attese = []}
	var aree: Array = B.aree.duplicate()
	aree.sort_custom(func(a: F, b: F) -> bool:
		if a.o != b.o: return a.o < b.o
		if (a.pav != "") != (b.pav != ""): return b.pav != ""  # 0.14.3: un pavimento scelto con l'editor sta sopra alla piazza della mappa
		return (a.bb[2] - a.bb[0]) * (a.bb[3] - a.bb[1]) > (b.bb[2] - b.bb[0]) * (b.bb[3] - b.bb[1]))
	var attese: Array = []; _attese = attese
	if aree.size():
		var x := _item(Z_AREE, items)
		for f: F in aree:
			if _area_dipinta(f):
				# elemento suo, calcolato in un thread; le aree dopo vanno su un elemento nuovo (l'ordine resta quello della web app)
				var xd := _item(Z_AREE, items); var st := {f = f, x = xd, id = -1}
				attese.append(st)
				J.append(_avvia_area.bind(st))
				x = _item(Z_AREE, items)
			else: J.append(_draw_area_static.bind(x, f))
			if f.kind in CAMPI: J.append(draw_attrezzi.bind(_attrezzi_item(items), f)); x = _item(Z_AREE, items)
	if B.te.size():
		var x := _item(Z_TE, items)
		for t: F in B.te:
			if t.fuel: var xf := _item(Z_TE, items); RenderingServer.canvas_item_set_visibility_layer(xf.item, Ctx.S_SOLO2D); J.append(draw_fuel_floor.bind(xf, t)); continue  # 0.16.2: nel 3D c'è il distributore vero
			J.append(func() -> void:
				if t.tables.size():
					for tb in t.tables: _draw_table(x, tb[0], tb[1]))
	if B.acque.size():
		var x := _item(Z_ACQUE, items)
		for f in B.acque: J.append(draw_water.bind(x if f.t != 2 else _item(Z_FILARI, items), f))
	if B.strade.size(): _draw_roads(B.strade, items, J)
	if B.ferrovie.size():
		var x := _item(Z_FERR, items)
		for f in B.ferrovie: J.append(draw_rail.bind(x, f))
	if B.edifici.size():
		var xs := _item(Z_OMBRE, items); var xr := _item(Z_TETTI, items)
		xs.fill_style = "rgba(0,0,0,.28)"; xs.translate(12, 16)
		for f: F in B.edifici:
			if f.por: continue
			J.append(func() -> void:
				xs.fill_path(f.pv)
				if f.flat: f.flat.call(xr, f)  # tetto piatto disegnato a parte (ospedale)
				else: draw_roof(xr, f))
	var cuts: Array = []
	for f: F in B.strade:
		if f.cut: cuts.append(f)
	if cuts.size():
		var x := _item(Z_TAGLI, items)
		for f: F in cuts:
			if f.cls == "steps": x = _scala_lavori(J, x, f, Z_TAGLI, items)
			else: J.append(draw_cut.bind(x, f))
	var ctxs := _ctx_aperti; _ctx_aperti = []
	return {items = items, jobs = J, ctxs = ctxs, i = 0, attese = attese}
## esegue i lavori fino al limite di tempo (in µs, 0 = tutti); true quando il blocco è finito
func _lavora(L: Dictionary, fino: int) -> bool:
	var J: Array = L.jobs
	while L.i < J.size():
		(J[L.i] as Callable).call(); L.i += 1
		if fino > 0 and Time.get_ticks_usec() > fino: break
	if L.i < J.size(): return false
	for st: Dictionary in L.attese:
		if st.id < 0: continue
		if fino > 0 and not WorkerThreadPool.is_task_completed(st.id): return false
		WorkerThreadPool.wait_for_task_completion(st.id); st.id = -1
		(st.c as Ctx).riproduci()
		if fino > 0 and Time.get_ticks_usec() > fino: return false  # 0.14.3: una per volta: tutte insieme arrivavano a 46 ms
	L.attese = []
	for x: Ctx in L.ctxs: x.flush()
	return true
## aree con il disegno della web app (piazze, giardini, parcheggi, cimiteri, campi...): sono le più pesanti (fino a 150 ms
## sul PC per un giardino grande), quindi si calcolano in un thread. La piscina usa una sfumatura (texture): resta qui.
func _area_dipinta(f: F) -> bool:
	if not f.obb_done: obb_of(f)
	if f.kind == null: f.kind = area_kind(f)
	if f.kind == null: f.kind = false
	return f.kind is String and f.kind != "piscina"
func _avvia_area(st: Dictionary) -> void:
	var f: F = st.f
	if f.pv.is_empty(): f.pv = to_v2(f.p)
	var c := Ctx.new((st.x as Ctx).item); c.registra = true; st.c = c
	var fn: Callable = st.get("fn", _draw_area_static)
	st.id = WorkerThreadPool.add_task(func() -> void: fn.call(c, f); c.flush(), fretta(), "area")
## ombre_tex: punto (i, j) dell'immagine a x = i*OC, y = j*OC (passo 20 m); texel i copre (i - .5, i + .5)*OC
const OC := 200.0
func _ombre_blocco(it: RID, r: Rect2) -> void:
	# clip_uv spento: il filtro lineare legge anche i texel del blocco vicino, quindi niente giunture
	RenderingServer.canvas_item_add_texture_rect_region(it, r, ombre_tex.get_rid(), Rect2(r.position / OC + Vector2(.5, .5), r.size / OC), Color.WHITE, false, false)
func ombre_cambiate() -> void:
	if slot.has(Z_RILIEVO): (slot[Z_RILIEVO] as Node2D).visible = ombre
	mini_ombre_cambiate()
func mini_ombre_cambiate() -> void: pass
func build_block(k: int) -> void:
	var L := lavori_blocco(k); _lavora(L, 0); blk_items[k] = L.items

func _draw_area_static(x: Ctx, f: F) -> void:
	if not draw_area(x, f):
		# acqua (0.23): riva di sabbia bagnata, poi l'acqua con un riflesso chiaro lungo il bordo e increspature leggere
		if f.t == 0: x.stroke_style = "rgba(168,152,112,.9)"; x.line_width = 30; x.join("round"); x.cap("round"); x.stroke_path(f.pv, true)
		x.fill_style = AREA_COL[f.t]; x.fill_path(f.pv)
		if f.t == 0:
			x.fill_style = pat_acqua; x.fill_path(f.pv)
			x.stroke_style = "rgba(180,220,240,.3)"; x.line_width = 12; x.stroke_path(f.pv, true)
			x.stroke_style = "rgba(20,50,80,.5)"; x.line_width = 4; x.join("round"); x.cap("round"); x.stroke_path(f.pv, true)
func draw_water(x: Ctx, f: F) -> void:
	x.cap("round"); x.join("round")
	if f.t == 2:
		x.fill_style = "#2f5e2a"
		var p := f.p
		for i in range(2, p.size(), 2):
			var L := Vector2(p[i] - p[i - 2], p[i + 1] - p[i - 1]).length()
			var d := 0.0
			while d < L:
				x.circle(p[i - 2] + (p[i] - p[i - 2]) * d / L, p[i - 1] + (p[i + 1] - p[i - 1]) * d / L, 24)
				d += 70
		return
	var lw := 80.0 if f.t == 1 else 24.0
	x.stroke_style = "rgba(168,152,112,.9)"; x.line_width = lw + 20; x.stroke_path(f.pv, false)
	x.stroke_style = "#4a86ad"; x.line_width = lw; x.stroke_path(f.pv, false)
	x.stroke_style = "rgba(180,220,240,.28)"; x.line_width = lw * .3; x.stroke_path(f.pv, false)
func _draw_roads(RO: Array, items: Array, J: Array) -> void:
	RO.sort_custom(func(a: F, b: F) -> bool: return a.pr < b.pr)
	var xm := _item(Z_MARC, items); var xc := _item(Z_CORDOLO, items)
	for x in [xm, xc]: x.cap("round"); x.join("round")
	xm.stroke_style = "#aaa69c"; xc.stroke_style = "#8d897f"
	for f: F in RO:
		if f.marc > 0 or (f.marc < 0 and f.urb and f.pr >= 2 and f.cls != "pedestrian"):
			J.append(func() -> void:
				xm.line_width = f.w + (2 * f.marc if f.marc > 0 else 22.0); xm.stroke_path(f.pv, false)
				xc.line_width = f.w + 6; xc.stroke_path(f.pv, false))
	var xa := {}
	for f: F in RO:
		if not xa.has(f.pr):
			xa[f.pr] = _item(Z_ASF + f.pr, items); xa[f.pr].cap("round"); xa[f.pr].join("round")
		var x: Ctx = xa[f.pr]
		if f.cls == "steps": xa[f.pr] = _scala_lavori(J, x, f, Z_ASF + f.pr, items); continue
		J.append(func() -> void: x.stroke_style = ROADCOL[f.pr]; x.line_width = f.w; x.stroke_path(f.pv, false))
	if PENDENZA.vie:
		var xl: Ctx = null
		for f: F in RO:
			if f.cls == "steps": continue
			if not xl: xl = _item(Z_SALITE, items)
			J.append(func() -> void: if road_steep(f).size(): draw_salita(xl, f))  # 0.14.3: il conto delle pendenze sta nel lavoro, non nell'elenco
	var xs: Ctx = null
	for f: F in RO:
		if f.pr >= 4 and not f.ow and f.w >= 60:
			if not xs:
				xs = _item(Z_STRISCE, items); xs.stroke_style = "rgba(240,232,200,.75)"; xs.line_width = 2.5; xs.set_line_dash([28, 36]); xs.cap("butt")
			J.append(xs.stroke_path.bind(f.pv, false))
## 0.14.1: dove la città 3D ha i gradini veri il disegno dei gradini è solo del 2D; sul suolo 3D resta il pavimento liscio
func scala_vera(_f: F) -> bool: return false
func scala_strisce(f: F) -> Array: return [f.pv]
## 0.14.3: i gradini tratteggiati costavano fino a 9 ms l'uno: ogni scala ha un elemento suo, calcolato in un thread; torna l'elemento su cui
## continuano le strade dopo (così l'ordine resta lo stesso)
var _attese: Array = []
func _scala_lavori(J: Array, x: Ctx, f: F, z: int, items: Array) -> Ctx:
	var x2 := _item(z, items); var st := {f = f, x = x2, id = -1, fn = draw_steps}
	_attese.append(st); J.append(func() -> void: step_dir(f); _avvia_area(st))
	if not scala_vera(f): x = _item(z, items); x.cap("round"); x.join("round"); return x
	RenderingServer.canvas_item_set_visibility_layer(x2.item, Ctx.S_SOLO2D)
	var x3 := _item(z, items); RenderingServer.canvas_item_set_visibility_layer(x3.item, Ctx.S_SOLO3D)
	J.append(func() -> void:
		x3.cap("butt"); x3.stroke_style = "#b3ab9c"; x3.line_width = 2 * f.pw
		for l in scala_strisce(f): x3.stroke_path(l, false))
	return x
func draw_steps(x: Ctx, f: F) -> void:
	var w := 2 * f.pw
	x.cap("butt"); x.stroke_style = "rgba(0,0,0,.35)"; x.line_width = w + 4; x.stroke_path(f.pv, false)
	x.stroke_style = "#cfc4ad"; x.line_width = w; x.stroke_path(f.pv, false)
	# 0.31: ogni gradino fa ombra sul gradino sotto (verso la discesa), così si capisce da che parte si sale
	x.stroke_style = "rgba(30,22,14,.45)"; x.line_width = w; x.set_line_dash([4, 5])
	for q in step_dir(f): x.begin_path(); x.move_to(q[0] + q[4], q[1] + q[5]); x.line_to(q[2] + q[4], q[3] + q[5]); x.stroke()
	x.stroke_style = "rgba(70,55,40,.55)"; x.set_line_dash([3, 6]); x.stroke_path(f.pv, false); x.set_line_dash([]); x.cap("round")
## per ogni tratto della scala: da dove a dove e lo spostamento dell'ombra verso il basso (calcolato una volta)
func step_dir(f: F) -> Array:
	if f.sd != null: return f.sd
	var o: Array = []; var p := f.p
	for i in range(2, p.size(), 2):
		var ax := p[i - 2]; var ay := p[i - 1]; var bx := p[i]; var by := p[i + 1]; var L := Vector2(bx - ax, by - ay).length()
		if L == 0: L = 1
		var sg := 2.0 if h_at(bx, by) < h_at(ax, ay) else -2.0
		o.append([ax, ay, bx, by, (bx - ax) / L * sg, (by - ay) / L * sg])
	f.sd = o; return o
## i tratti in salita di una via (calcolati una volta): [da x,y (in basso), a x,y (in alto), quanto scurire]
func road_steep(f: F) -> Array:
	if f.steep != null: return f.steep
	var o: Array = []; var p := f.p
	for i in range(2, p.size(), 2):
		var ax := p[i - 2]; var ay := p[i - 1]; var bx := p[i]; var by := p[i + 1]; var L := Vector2(bx - ax, by - ay).length()
		if L < 60: continue
		var ha := h_at(ax, ay); var hb := h_at(bx, by); var sl := absf(hb - ha) / (L / PXM)
		if sl < .05: continue
		var al := minf(.22, (sl - .04) * 1.4) * PENDENZA.vie
		o.append([ax, ay, bx, by, al] if ha < hb else [bx, by, ax, ay, al])
	f.steep = o; return o
## le vie in salita: più scure in basso e più chiare in alto, con le frecce leggere verso l'alto
func draw_salita(x: Ctx, f: F) -> void:
	var S := road_steep(f)
	if S.is_empty(): return
	x.cap("butt")
	for q in S:
		x.line_width = f.w
		x.stroke_style = Color(10 / 255.0, 8 / 255.0, 6 / 255.0, q[4]); x.begin_path(); x.move_to(q[0], q[1]); x.line_to((q[0] + q[2]) / 2, (q[1] + q[3]) / 2); x.stroke()
		x.stroke_style = Color(1, 250 / 255.0, 235 / 255.0, q[4] * .5); x.begin_path(); x.move_to((q[0] + q[2]) / 2, (q[1] + q[3]) / 2); x.line_to(q[2], q[3]); x.stroke()
		x.stroke_style = Color(240 / 255.0, 236 / 255.0, 220 / 255.0, minf(.45, q[4] * 2)); x.line_width = 2
		var L := Vector2(q[2] - q[0], q[3] - q[1]).length(); var ux: float = (q[2] - q[0]) / L; var uy: float = (q[3] - q[1]) / L; var a := minf(f.w * .25, 9)
		var t := 70.0
		while t < L - 30:
			var px: float = q[0] + ux * t; var py: float = q[1] + uy * t
			x.begin_path(); x.move_to(px - ux * a - uy * a, py - uy * a + ux * a); x.line_to(px, py); x.line_to(px - ux * a + uy * a, py - uy * a - ux * a); x.stroke()
			t += 140
	x.cap("round")
func draw_rail(x: Ctx, f: F) -> void:
	x.cap("butt"); x.join("round"); x.stroke_style = "#8a8270" if f.t else "#6c6158"; x.line_width = 34; x.stroke_path(f.pv, false)
	if not f.t:
		x.stroke_style = "#5a3d28"; x.line_width = 26; x.set_line_dash([5, 9]); x.stroke_path(f.pv, false); x.set_line_dash([])
		x.stroke_style = "#c3c6cc"; x.line_width = 18; x.stroke_path(f.pv, false); x.stroke_style = "#6c6158"; x.line_width = 13; x.stroke_path(f.pv, false)
		x.stroke_style = "#5a3d28"; x.set_line_dash([5, 9]); x.stroke_path(f.pv, false); x.set_line_dash([])
	else:
		x.stroke_style = "#8f8a80"; x.line_width = 16; x.stroke_path(f.pv, false); x.stroke_style = "#8a8270"; x.line_width = 11; x.stroke_path(f.pv, false)
	x.cap("round")
func draw_roof(x: Ctx, f: F) -> void:
	x.join("round"); x.cap("round")
	var pat: Ctx.Pat = roofpat[f.ri]
	pat.set_transform(Transform2D(f.ang, Vector2(f.cx, f.cy)))
	x.fill_style = pat; x.fill_path(f.pv)
	if f.hw > 12:
		x.save(); x.clip_path(f.pv); x.translate(f.cx, f.cy); x.rotate(f.ang); x.fill_style = "rgba(0,0,0,.17)"; x.fill_rect(-f.hl - 8, 0, 2 * f.hl + 16, f.hw + 8)
		if not f.rect:
			x.restore(); x.line_width = 3; x.stroke_style = "rgba(50,22,12,.6)"; x.stroke_path(f.pv, true); return
		x.restore(); x.save(); x.clip_path(f.pv); x.translate(f.cx, f.cy); x.rotate(f.ang); x.fill_style = "rgba(0,0,0,.17)"; x.fill_rect(-f.hl - 8, 0, 2 * f.hl + 16, f.hw + 8)
		var rl := maxf(0, f.hl - f.hw)
		x.stroke_style = "rgba(70,30,18,.75)"; x.line_width = 3.5; x.begin_path(); x.move_to(-rl, 0); x.line_to(rl, 0)
		x.move_to(-rl, 0); x.line_to(-f.hl, -f.hw); x.move_to(-rl, 0); x.line_to(-f.hl, f.hw); x.move_to(rl, 0); x.line_to(f.hl, -f.hw); x.move_to(rl, 0); x.line_to(f.hl, f.hw); x.stroke(); x.restore()
	x.line_width = 3; x.stroke_style = "rgba(50,22,12,.6)"; x.stroke_path(f.pv, true)
func draw_cut(x: Ctx, f: F) -> void:
	if f.cls == "steps": draw_steps(x, f); return
	x.cap("round"); x.join("round"); x.stroke_style = "rgba(0,0,0,.25)"; x.line_width = 2 * f.pw + 4; x.stroke_path(f.pv, false)
	x.stroke_style = "#cdbf9f"; x.line_width = 2 * f.pw; x.stroke_path(f.pv, false)
func _draw_table(x: Ctx, tx: float, ty: float) -> void:
	x.fill_style = "rgba(0,0,0,.25)"; x.circle(tx + 2, ty + 3, 6)
	x.fill_style = "#d6d1c4"
	for o in [[-8, 0], [8, 0], [0, -8], [0, 8]]: x.circle(tx + o[0], ty + o[1], 2.6)
	x.fill_style = "#f4f1ea"; x.circle(tx, ty, 5.5)

## blocchi intorno alla vista: costruisce quelli che mancano (i più vicini prima) e libera i vecchi
func _blocchi(vx0: float, vy0: float, vx1: float, vy1: float) -> void:
	var need: Array = []
	var cxm := (vx0 + vx1) / 2; var cym := (vy0 + vy1) / 2
	for by in range(floori((vy0 - BLK) / BLK), floori((vy1 + BLK) / BLK) + 1):
		for bx in range(floori((vx0 - BLK) / BLK), floori((vx1 + BLK) / BLK) + 1):
			var k := by * 100000 + bx
			if blk_items.has(k):
				blk_lru.erase(k); blk_lru.append(k)
			else: need.append([Vector2((bx + .5) * BLK - cxm, (by + .5) * BLK - cym).length_squared(), k, bx, by])
	need.sort_custom(func(a, b) -> bool: return a[0] < b[0])
	# quelli già in vista subito (succede solo dopo un salto: partenza, uscita da un interno); gli altri a pezzi
	for n in need:
		var k: int = n[1]
		var r := Rect2(n[2] * BLK, n[3] * BLK, BLK, BLK)
		if r.intersects(Rect2(vx0, vy0, vx1 - vx0, vy1 - vy0)):
			if _cantiere.has(k): _lavora(_cantiere[k], 0); blk_items[k] = _cantiere[k].items; _cantiere.erase(k)
			else: build_block(k)
			blk_lru.append(k)
	_avanza_cantiere(need, BUDGET_BLOCCHI)
	while blk_lru.size() > 40:
		var old: int = blk_lru.pop_front()
		for it in blk_items[old]: Ctx.libera(it)
		blk_items.erase(old)
	_grandi(vx0, vy0, vx1, vy1)
## aree, acque e ferrovie più grandi di un blocco
## fine (µs): col 3D si calcolano in un thread e si posano a pezzi (0.14.3: arrivando in un posto nuovo erano fino a 280 ms); true = ci sono tutte
var _grandi_st := {}
func _grandi(vx0: float, vy0: float, vx1: float, vy1: float, fine := 0) -> bool:
	for id in _grandi_st.keys():
		var st: Dictionary = _grandi_st[id]
		if not WorkerThreadPool.is_task_completed(st.id): continue
		WorkerThreadPool.wait_for_task_completion(st.id); (st.c as Ctx).riproduci(); grandi_items[id] = st.items; _grandi_st.erase(id)
		if fine and Time.get_ticks_usec() > fine: return false
	for f: F in grandi:
		var b := f.bb
		var vis := not (b[2] < vx0 - BLK or b[0] > vx1 + BLK or b[3] < vy0 - BLK or b[1] > vy1 + BLK)
		if vis and not grandi_items.has(f.id):
			if _grandi_st.has(f.id): continue
			var items: Array = []; var att: F = null
			if f.L == 0 and _area_dipinta(f) and f.kind in CAMPI: att = f
			if fine and (f.L != 0 or _area_dipinta(f)):
				var x := _item(Z_AREE if f.L == 0 else (Z_FERR if f.L != 1 else (Z_FILARI if f.t == 2 else Z_ACQUE)), items); _ctx_aperti.erase(x)
				_grandi_st[f.id] = {f = f, x = x, id = -1, items = items, fn = _draw_area_static if f.L == 0 else (draw_water if f.L == 1 else draw_rail)}
				_avvia_area(_grandi_st[f.id])
				if att: var xo := _attrezzi_item(items); _ctx_aperti.erase(xo); draw_attrezzi(xo, f); xo.flush()
				continue
			if f.L == 0: _draw_area_static(_item(Z_AREE, items), f)
			elif f.L == 1: draw_water(_item(Z_FILARI if f.t == 2 else Z_ACQUE, items), f)
			else: draw_rail(_item(Z_FERR, items), f)
			if att: draw_attrezzi(_attrezzi_item(items), f)
			_chiudi_ctx()
			grandi_items[f.id] = items
		elif not vis and grandi_items.has(f.id) and not _vicino(b, vx0, vy0, vx1, vy1):
			for it in grandi_items[f.id]: Ctx.libera(it)
			grandi_items.erase(f.id)
	return _grandi_st.is_empty()
## blocchi in preparazione (fuori vista): uno alla volta, il più vicino, per `budget` µs a fotogramma
const BUDGET_BLOCCHI := 3000
var _cantiere := {}  # chiave -> lavori
func _avanza_cantiere(need: Array, budget: int) -> void:
	var fino := Time.get_ticks_usec() + budget
	for n in need:
		var k: int = n[1]
		if blk_items.has(k): continue
		if not _cantiere.has(k):
			_cantiere[k] = lavori_blocco(k)
			if Time.get_ticks_usec() > fino: return
		if _lavora(_cantiere[k], fino):
			blk_items[k] = _cantiere[k].items; _cantiere.erase(k); blk_lru.append(k)
		if Time.get_ticks_usec() > fino: return
## prima di giocare (menu, intro): prepara i blocchi intorno a un punto, con lo stesso cantiere a pezzi
## 0.13.2: portici e decorazioni fisse (disegnate una volta, al primo sguardo) attorno a (x, y) entro r px, a pezzi da budget µs.
## Col 3D il suolo copre molto più del 2D: al primo fotogramma di gioco costavano 190 ms. true a lavoro finito
func prepara_fissi(x: float, y: float, r: float, budget := 4000) -> bool:
	if slot.is_empty(): return true
	var lim := Time.get_ticks_usec() + budget
	for P: Portico in PORTICI:
		if not P.it_pav.is_valid() and absf(P.cx - x) < r + P.r and absf(P.cy - y) < r + P.r:
			P.it_pav = _fisso(Z_PAV, 0, draw_portico_floor.bind(P))
			if Time.get_ticks_usec() > lim: return false
	for d in DECOR:
		if d.get("fisso") and d.has("lo") and absf(d.x - x) < r + d.r and absf(d.y - y) < r + d.r and _decor_fisso(d, suolo_fermo()):
			if Time.get_ticks_usec() > lim: return false
	return true
func prepara_intorno(x: float, y: float, z: float, budget := 3000) -> bool:
	if not blocchi_pronti or slot.is_empty(): return true
	var hw := W / (2 * z); var hh := H / (2 * z)
	var need: Array = []
	for by in range(floori((y - hh - BLK) / BLK), floori((y + hh + BLK) / BLK) + 1):
		for bx in range(floori((x - hw - BLK) / BLK), floori((x + hw + BLK) / BLK) + 1):
			var k := by * 100000 + bx
			if not blk_items.has(k): need.append([Vector2((bx + .5) * BLK - x, (by + .5) * BLK - y).length_squared(), k])
	if need.is_empty(): return true
	need.sort_custom(func(a, b) -> bool: return a[0] < b[0])
	_avanza_cantiere(need, budget)
	return false
## all'uscita: si aspettano i compiti ancora in corso (alberi, aree, persone), altrimenti restano oggetti vivi
func aspetta_compiti() -> void:
	for ci in tree_jobs: WorkerThreadPool.wait_for_task_completion(tree_jobs[ci])
	tree_jobs.clear()
	for k in _cantiere:
		for st: Dictionary in _cantiere[k].attese:
			if st.id >= 0: WorkerThreadPool.wait_for_task_completion(st.id); st.id = -1
	for st: Dictionary in _grandi_st.values(): WorkerThreadPool.wait_for_task_completion(st.id)
	_grandi_st.clear(); _cantiere.clear()
	aspetta_compiti_moduli()
func aspetta_compiti_moduli() -> void: pass
func _vicino(b: PackedFloat32Array, vx0: float, vy0: float, vx1: float, vy1: float) -> bool:
	return not (b[2] < vx0 - 3 * BLK or b[0] > vx1 + 3 * BLK or b[3] < vy0 - 3 * BLK or b[1] > vy1 + 3 * BLK)

# ------------------------------------------------------------------ aree dipinte
func area_kind(f: F):
	if f.t == 5: return f.sp if f.sp != "" else "campo"
	if f.t == 6: return "parcheggio"
	if f.t == 8: return "piscina"
	if f.t == 7: return "cimitero"
	if f.t == 13: return "piazza"
	if f.t == 1 and f.area > 12000 and f.hw > 70: return "giardino"
	return null
func draw_area(x: Ctx, f: F) -> bool:
	if not f.obb_done: obb_of(f)
	if f.kind == null: f.kind = area_kind(f)
	if f.kind == null: f.kind = false
	if not f.kind: return false
	if f.pv.is_empty(): f.pv = to_v2(f.p)
	var L := 2 * f.hl; var Wd := 2 * f.hw
	var R := Rnd.new(f.id * 13 + 7)
	x.save(); x.clip_path(f.pv); x.translate(f.cx, f.cy); x.rotate(f.ang)
	x.join("miter"); x.cap("butt")
	match f.kind:
		"calcio": soccer(x, L, Wd)
		"stadio": _stadio(x, L, Wd)
		"tennis": _tennis(x, L, Wd, R)
		"basket": court(x, L, Wd, 280, 150, "#6d6f73", "#5d5f63", func(g: Ctx, w: float, h: float, s: float) -> void: g.fill_style = "#b0633e"; g.fill_rect(-w / 2, -h / 2, w, h); hoops(g, w, h, s))
		"volley": court(x, L, Wd, 180, 90, "#c9a26a", "#b8915c", func(g: Ctx, w: float, h: float, s: float) -> void:
			g.fill_style = "#d7b27a"; g.fill_rect(-w / 2, -h / 2, w, h); line_rect(g, -w / 2, -h / 2, w, h, 2)
			g.begin_path(); g.move_to(-30 * s, -h / 2); g.line_to(-30 * s, h / 2); g.move_to(30 * s, -h / 2); g.line_to(30 * s, h / 2); g.stroke())
		"multi": court(x, L, Wd, 280, 150, "#3d6b8a", "#355d78", func(g: Ctx, w: float, h: float, s: float) -> void:
			g.fill_style = "#4a7fa3"; g.fill_rect(-w / 2, -h / 2, w, h); hoops(g, w, h, s))
		"atletica": _atletica(x, L, Wd)
		"bocce": _bocce(x, L, Wd)
		"campo": grass_stripes(x, L, Wd, 8, "#5f9e48", "#67a750"); line_rect(x, -L / 2 + 8, -Wd / 2 + 8, L - 16, Wd - 16, 2)
		"parcheggio": _parcheggio(x, L, Wd, R)
		"piscina": _piscina(x, L, Wd, R)
		"cimitero": _cimitero(x, L, Wd, R)
		"piazza": _piazza(x, L, Wd, R, f)
		"giardino": _giardino(x, L, Wd, R)
		_: x.restore(); return false
	x.restore()
	return true
func line_rect(g: Ctx, x: float, y: float, w: float, h: float, lw := 2.5) -> void:
	g.stroke_style = LW; g.line_width = lw if lw else 2.5; g.stroke_rect(x, y, w, h)
func circ(g: Ctx, x: float, y: float, r: float, fill := false) -> void:
	g.begin_path(); g.arc(x, y, r, 0, PI2)
	if fill: g.fill()
	else: g.stroke()
func net(g: Ctx, x0: float, y0: float, x1: float, y1: float) -> void:
	g.stroke_style = "rgba(0,0,0,.35)"; g.line_width = 5; g.begin_path(); g.move_to(x0 + 3, y0 + 4); g.line_to(x1 + 3, y1 + 4); g.stroke()
	g.stroke_style = "#e9e9e9"; g.line_width = 2.2; g.begin_path(); g.move_to(x0, y0); g.line_to(x1, y1); g.stroke(); g.fill_style = "#555"; circ(g, x0, y0, 2.6, true); circ(g, x1, y1, 2.6, true)
func goal(g: Ctx, x: float, y: float, dir: float, gw: float, depth: float) -> void:
	g.fill_style = "rgba(0,0,0,.25)"; g.fill_rect(x + 3 if dir > 0 else x - depth + 3, y - gw / 2 + 4, depth, gw)
	g.fill_style = "rgba(235,235,235,.35)"; g.fill_rect(x if dir > 0 else x - depth, y - gw / 2, depth, gw)
	g.stroke_style = "rgba(255,255,255,.55)"; g.line_width = .8
	var k := -gw / 2
	while k <= gw / 2: g.begin_path(); g.move_to(x, y + k); g.line_to(x + dir * depth, y + k); g.stroke(); k += 4
	k = 0
	while k <= depth: g.begin_path(); g.move_to(x + dir * k, y - gw / 2); g.line_to(x + dir * k, y + gw / 2); g.stroke(); k += 4
	g.stroke_style = "#fff"; g.line_width = 2.6; g.begin_path(); g.move_to(x, y - gw / 2); g.line_to(x + dir * depth, y - gw / 2); g.line_to(x + dir * depth, y + gw / 2); g.line_to(x, y + gw / 2); g.stroke()
func grass_stripes(g: Ctx, L: float, W_: float, n: int, c1: String, c2: String) -> void:
	g.fill_style = c1; g.fill_rect(-L / 2 - SPR_M, -W_ / 2 - SPR_M, L + 2 * SPR_M, W_ + 2 * SPR_M); g.fill_style = c2
	var st := L / n
	for i in range(0, n, 2): g.fill_rect(-L / 2 + i * st, -W_ / 2 - SPR_M, st, W_ + 2 * SPR_M)
## 0.16.1: porte, canestri e reti di un campo lungo L e largo W, nelle coordinate del campo. Li usano il disegno e i modelli 3D (Campi3D):
## {k = porta|canestro|rete, x, y, d verso (±1), w larghezza, p profondità, s scala}
func attrezzi_di(kind: String, L: float, Wd: float) -> Array:
	match kind:
		"calcio": return porte_soccer(L, Wd)
		"atletica": return porte_soccer(L - 152, Wd - 152)
		"stadio": return porte_soccer(L - 250, Wd - 250)
	var c: Array = {basket = [280, 150], volley = [180, 90], multi = [280, 150], tennis = [237.7, 109.7]}.get(kind, [])
	if c.is_empty(): return []
	var out := []; var G_ := celle_court(L, Wd, c[0], c[1]); var s: float = G_.s
	for q: Vector2 in G_.c:
		if kind in ["basket", "multi"]: for d: int in [-1, 1]: out.append({k = "canestro", x = q.x + d * G_.w / 2, y = q.y, d = d, s = s})
		if kind == "multi": for d: int in [-1, 1]: out.append({k = "porta", x = q.x + d * G_.w / 2, y = q.y, d = d, w = 30 * s, p = 10 * s})
		if kind in ["volley", "tennis"]: out.append({k = "rete", x = q.x, y = q.y, w = G_.h + (20 if kind == "volley" else 18) * s, s = s, volley = kind == "volley"})
	return out
func porte_soccer(L: float, W_: float) -> Array:
	var ins := 15.0 if L > 300 else 6.0; var fl := L - 2 * ins; var fw := W_ - 2 * ins; var sr := minf(fl / 1050, fw / 680)
	return [-1, 1].map(func(s: int) -> Dictionary: return {k = "porta", x = s * fl / 2, y = 0.0, d = s, w = maxf(30, 73.2 * fw / 680), p = maxf(10, 20 * sr)})
func celle_court(L: float, W_: float, cw: float, ch: float) -> Dictionary:
	var s := minf(1, minf(L / (cw * 1.25), W_ / (ch * 1.35))); var nx := clampi(floori(L / (cw * 1.25 * s)), 1, 4); var ny := clampi(floori(W_ / (ch * 1.35 * s)), 1, 4); var c: Array[Vector2] = []
	for i in nx: for j in ny: c.append(Vector2(-L / 2 + L / nx * (i + .5), -W_ / 2 + W_ / ny * (j + .5)))
	return {s = s, w = cw * s, h = ch * s, c = c}
const CAMPI := ["calcio", "atletica", "stadio", "basket", "volley", "multi", "tennis"]
func _attrezzi_item(items: Array) -> Ctx: var x := _item(Z_AREE, items); RenderingServer.canvas_item_set_visibility_layer(x.item, Ctx.S_SOLO2D); return x
## gli attrezzi disegnati a terra: solo nel 2D (col 3D sono veri)
func draw_attrezzi(g: Ctx, f: F) -> void:
	if not f.obb_done: obb_of(f)
	if f.pv.is_empty(): f.pv = to_v2(f.p)
	g.save(); g.clip_path(f.pv); g.translate(f.cx, f.cy); g.rotate(f.ang); g.join("miter"); g.cap("butt")
	for o in attrezzi_di(str(f.kind), 2 * f.hl, 2 * f.hw):
		match o.k:
			"porta": goal(g, o.x, o.y, o.d, o.w, o.p)
			"rete": net(g, o.x, o.y - o.w / 2, o.x, o.y + o.w / 2)
			"canestro": g.fill_style = "#eee"; g.fill_rect(o.x - o.d * 12 * o.s - (2 if o.d > 0 else 0), o.y - 9 * o.s, 2, 18 * o.s); g.stroke_style = "#e8622a"; g.line_width = 2; circ(g, o.x - o.d * 15.75 * o.s, o.y, 4.5 * o.s)
	g.restore()
func soccer(g: Ctx, L: float, W_: float) -> void:
	var ins := 15.0 if L > 300 else 6.0; var fl := L - 2 * ins; var fw := W_ - 2 * ins; var sx := fl / 1050; var sy := fw / 680; var sr := minf(sx, sy); var x0 := -fl / 2
	grass_stripes(g, L, W_, maxi(6, roundi(fl / 90)), "#4e9a3d", "#5aa748")
	line_rect(g, x0, -fw / 2, fl, fw); g.begin_path(); g.move_to(0, -fw / 2); g.line_to(0, fw / 2); g.stroke(); circ(g, 0, 0, 91.5 * sr); g.fill_style = LW; circ(g, 0, 0, 3, true)
	var pd := 165 * sx; var pw := minf(403 * sy, fw * .72); var gd := 55 * sx; var gw2 := minf(183 * sy, pw * .55); var ps := 110 * sx; var ar := 91.5 * sr
	for s: int in [-1, 1]:
		var xe: float = s * fl / 2
		g.stroke_rect(xe - pd if s > 0 else xe, -pw / 2, pd, pw); g.stroke_rect(xe - gd if s > 0 else xe, -gw2 / 2, gd, gw2); circ(g, xe - s * ps, 0, 3, true)
		var k := (pd - ps) / ar
		if k < 1:
			var a := acos(k); g.begin_path()
			if s > 0: g.arc(xe - ps, 0, ar, PI - a, PI + a)
			else: g.arc(xe + ps, 0, ar, -a, a)
			g.stroke()
		for t: int in [-1, 1]:
			g.begin_path()
			var a0: float = (PI if t > 0 else PI / 2) if s > 0 else (-PI / 2 if t > 0 else 0.0)
			var a1: float = (PI * 1.5 if t > 0 else PI) if s > 0 else (0.0 if t > 0 else PI / 2)
			g.arc(xe, t * fw / 2, 10 * sr, a0, a1); g.stroke()
func court(g: Ctx, L: float, W_: float, cw: float, ch: float, surf: String, out: String, draw: Callable) -> void:
	g.fill_style = out; g.fill_rect(-L / 2 - SPR_M, -W_ / 2 - SPR_M, L + 2 * SPR_M, W_ + 2 * SPR_M)
	var K := celle_court(L, W_, cw, ch); var s: float = K.s; var sw: float = K.w; var sh: float = K.h
	for q: Vector2 in K.c:
		g.save(); g.translate(q.x, q.y); g.fill_style = surf; g.fill_rect(-sw / 2 - 12 * s, -sh / 2 - 12 * s, sw + 24 * s, sh + 24 * s); draw.call(g, sw, sh, s); g.restore()
func hoops(g: Ctx, w: float, h: float, s: float) -> void:
	line_rect(g, -w / 2, -h / 2, w, h, 2); g.begin_path(); g.move_to(0, -h / 2); g.line_to(0, h / 2); g.stroke(); circ(g, 0, 0, 18 * s)
	for d: int in [-1, 1]:
		var xe: float = d * w / 2
		g.stroke_rect(xe - 58 * s if d > 0 else xe, -24.5 * s, 58 * s, 49 * s); circ(g, xe - d * 58 * s, 0, 18 * s)
		var a := atan2(66, 14.25); g.begin_path(); g.move_to(xe, -66 * s); g.line_to(xe - d * 30 * s, -66 * s); g.move_to(xe, 66 * s); g.line_to(xe - d * 30 * s, 66 * s); g.stroke()
		g.begin_path(); g.arc(xe - d * 15.75 * s, 0, 67.5 * s, PI - a if d > 0 else -a, PI + a if d > 0 else a); g.stroke()
func _stadio(g: Ctx, L: float, W_: float) -> void:
	g.fill_style = "#8c8a84"; g.fill_rect(-L / 2 - SPR_M, -W_ / 2 - SPR_M, L + 2 * SPR_M, W_ + 2 * SPR_M)
	g.stroke_style = "rgba(0,0,0,.22)"; g.line_width = 2
	var k := 0
	while k < 90: g.stroke_rect(-L / 2 + k, -W_ / 2 + k, L - 2 * k, W_ - 2 * k); k += 9
	g.fill_style = "#b5523b"; g.fill_rect(-L / 2 + 95, -W_ / 2 + 95, L - 190, W_ - 190); g.save(); g.begin_path(); g.rect(-L / 2 + 125, -W_ / 2 + 125, L - 250, W_ - 250); g.clip(); soccer(g, L - 250, W_ - 250); g.restore()
func _tennis(g: Ctx, L: float, W_: float, R: Rnd) -> void:
	var cl := R.n() < .6
	court(g, L, W_, 237.7, 109.7, "#c2643a" if cl else "#3f7f5a", "#b25a34" if cl else "#356c4c", func(g2: Ctx, w: float, h: float, s: float) -> void:
		g2.fill_style = "#c96d42" if cl else "#4a8fc4"; g2.fill_rect(-w / 2, -h / 2, w, h); line_rect(g2, -w / 2, -h / 2, w, h, 2); var si := 13.7 * s
		g2.begin_path(); g2.move_to(-w / 2, -h / 2 + si); g2.line_to(w / 2, -h / 2 + si); g2.move_to(-w / 2, h / 2 - si); g2.line_to(w / 2, h / 2 - si)
		var sv := 64 * s; g2.move_to(-sv, -h / 2 + si); g2.line_to(-sv, h / 2 - si); g2.move_to(sv, -h / 2 + si); g2.line_to(sv, h / 2 - si); g2.move_to(-sv, 0); g2.line_to(sv, 0)
		g2.move_to(-w / 2, 0); g2.line_to(-w / 2 + 4, 0); g2.move_to(w / 2, 0); g2.line_to(w / 2 - 4, 0); g2.stroke())
func _atletica(g: Ctx, L: float, W_: float) -> void:
	g.fill_style = "#4e9a3d"; g.fill_rect(-L / 2 - SPR_M, -W_ / 2 - SPR_M, L + 2 * SPR_M, W_ + 2 * SPR_M); var r := W_ / 2 - 4
	g.fill_style = "#b5523b"; g.begin_path(); g.round_rect(-L / 2 + 4, -W_ / 2 + 4, L - 8, W_ - 8, r); g.fill()
	g.stroke_style = "rgba(255,255,255,.7)"; g.line_width = 1.2
	for k in 6:
		var i := 4 + k * 12
		g.begin_path(); g.round_rect(-L / 2 + i, -W_ / 2 + i, L - 2 * i, W_ - 2 * i, maxf(1, r - i + 4)); g.stroke()
	g.save(); g.begin_path(); g.round_rect(-L / 2 + 76, -W_ / 2 + 76, L - 152, W_ - 152, maxf(1, r - 72)); g.clip(); soccer(g, L - 152, W_ - 152); g.restore()
func _bocce(g: Ctx, L: float, W_: float) -> void:
	g.fill_style = "#8a6a48"; g.fill_rect(-L / 2 - SPR_M, -W_ / 2 - SPR_M, L + 2 * SPR_M, W_ + 2 * SPR_M); var n := maxi(1, roundi(W_ / 45))
	for i in n:
		var y := -W_ / 2 + W_ * i / n
		g.fill_style = "#d8c39a"; g.fill_rect(-L / 2 + 5, y + 4, L - 10, W_ / n - 8); g.fill_style = "rgba(0,0,0,.08)"
		for k in 30: circ(g, -L / 2 + fmod(k * 37, L), y + 8 + fmod(k * 13, W_ / n - 16), 1.5, true)
func _parcheggio(g: Ctx, L: float, W_: float, R: Rnd) -> void:
	g.fill_style = "#55575b"; g.fill_rect(-L / 2 - SPR_M, -W_ / 2 - SPR_M, L + 2 * SPR_M, W_ + 2 * SPR_M)
	g.fill_style = "rgba(0,0,0,.18)"
	var k := 0
	while k < L * W_ / 9000:
		var ex := -L / 2 + R.n() * L; var ey := -W_ / 2 + R.n() * W_; var rx := 4 + R.n() * 6; var ry := 3 + R.n() * 4; var ro := R.n() * 3
		g.begin_path(); g.ellipse(ex, ey, rx, ry, ro, 0, PI2); g.fill(); k += 1
	var rows: Array = []
	var v := -W_ / 2 + 4
	while v + 50 <= W_ / 2 - 2:
		rows.append(v); v += 50
		if v + 110 > W_ / 2 - 2: break
		v += 60; rows.append(v); v += 50
	g.stroke_style = "rgba(240,240,230,.8)"; g.line_width = 1.6; g.begin_path()
	for r in rows:
		g.move_to(-L / 2 + 8, r); g.line_to(L / 2 - 8, r); g.move_to(-L / 2 + 8, r + 50); g.line_to(L / 2 - 8, r + 50)
		var u := -L / 2 + 8
		while u <= L / 2 - 8: g.move_to(u, r); g.line_to(u, r + 50); u += 25
	g.stroke()
func _piscina(g: Ctx, L: float, W_: float, R: Rnd) -> void:
	g.fill_style = "#e5e9e8"; g.fill_rect(-L / 2 - SPR_M, -W_ / 2 - SPR_M, L + 2 * SPR_M, W_ + 2 * SPR_M); g.stroke_style = "rgba(0,0,0,.08)"; g.line_width = 1
	var u := -L / 2
	while u < L / 2: g.begin_path(); g.move_to(u, -W_ / 2 - SPR_M); g.line_to(u, W_ / 2 + SPR_M); g.stroke(); u += 10
	var v := -W_ / 2
	while v < W_ / 2: g.begin_path(); g.move_to(-L / 2 - SPR_M, v); g.line_to(L / 2 + SPR_M, v); g.stroke(); v += 10
	var b := minf(12, W_ * .12); var gr := Ctx.linear(0, -W_ / 2, 0, W_ / 2); gr.add_color_stop(0, "#5fcbe8"); gr.add_color_stop(1, "#2b93c4"); g.fill_style = gr; g.fill_rect(-L / 2 + b, -W_ / 2 + b, L - 2 * b, W_ - 2 * b)
	g.stroke_style = "rgba(255,255,255,.28)"; g.line_width = 1.2
	var k := 0
	while k < L * W_ / 1500:
		var x := -L / 2 + b + R.n() * (L - 2 * b); var y := -W_ / 2 + b + R.n() * (W_ - 2 * b)
		g.begin_path(); g.move_to(x, y); g.quadratic_curve_to(x + 6, y - 4, x + 12, y); g.stroke(); k += 1
	if L > 200 and W_ > 60:
		var n := floori((W_ - 2 * b) / 25)
		for i in range(1, n):
			var y := -W_ / 2 + b + i * (W_ - 2 * b) / n
			g.set_line_dash([6, 6]); g.stroke_style = "#e8473b"; g.line_width = 1.5; g.begin_path(); g.move_to(-L / 2 + b, y); g.line_to(L / 2 - b, y); g.stroke()
			g.dash_offset = 6; g.stroke_style = "#fff"; g.stroke(); g.set_line_dash([]); g.dash_offset = 0
	g.stroke_style = "#c9cdd2"; g.line_width = 1.5
	for d in [0, 5]: g.begin_path(); g.move_to(L / 2 - b - 14 + d, -W_ / 2 + b - 3); g.line_to(L / 2 - b - 14 + d, -W_ / 2 + b + 8); g.stroke()
func _cimitero(g: Ctx, L: float, W_: float, R: Rnd) -> void:
	g.fill_style = "#bfb7a2"; g.fill_rect(-L / 2 - SPR_M, -W_ / 2 - SPR_M, L + 2 * SPR_M, W_ + 2 * SPR_M)
	g.fill_style = "rgba(0,0,0,.05)"
	var k := 0
	while k < L * W_ / 600: circ(g, -L / 2 + R.n() * L, -W_ / 2 + R.n() * W_, 1.2, true); k += 1
	var av := 36.0; var cr := 26.0
	var inside := func(u: float, v: float) -> bool: return absf(v) > av / 2 + 6 and absf(u) > cr / 2 + 6
	g.fill_style = "#d9d1bd"; g.fill_rect(-L / 2, -av / 2, L, av); g.fill_rect(-cr / 2, -W_ / 2, cr, W_)
	var u := -L / 2 + 12
	while u < L / 2 - 6:
		var v := -W_ / 2 + 10
		while v < W_ / 2 - 24:
			if inside.call(u, v) and inside.call(u, v + 22) and inside.call(u + 10, v):
				var m := R.n()
				g.fill_style = "rgba(0,0,0,.25)"; g.fill_rect(u + 2, v + 3, 10, 22); g.fill_style = "#e9e5db" if m < .5 else ("#d3cfc5" if m < .8 else "#a9a59c"); g.fill_rect(u, v, 10, 22)
				g.fill_style = "#6d6a63"; g.fill_rect(u + 4, v + 3, 2, 7); g.fill_rect(u + 2, v + 5, 6, 2)
				if m < .35: g.fill_style = ["#e8473b", "#f2b632", "#e9e2f0"][int(m * 9) % 3]; circ(g, u + 5, v + 17, 2.5, true)
			v += 34
		u += 18
	g.fill_style = "#22402a"
	u = -L / 2 + 20
	while u < L / 2 - 10: circ(g, u, -av / 2 - 7, 7, true); circ(g, u, av / 2 + 7, 7, true); u += 48
## pavimenti delle piazze (si sceglie nell'editor, 0.30): colore e lato della lastra
const PAVIMENTI := {lastre = ["#c4b9a4", 15], cotto = ["#b8714e", 8], porfido = ["#7d766d", 5], asfalto = ["#4a4c51", 40], ghiaia = ["#b3ad9a", 4], granito = ["#a9a8a3", 22], erba = ["#86aa55", 30]}
func _piazza(g: Ctx, L: float, W_: float, R: Rnd, f: F = null) -> void:
	var pv: Array = PAVIMENTI.get(f.pav if f else "", PAVIMENTI.lastre)
	g.fill_style = pv[0]; g.fill_rect(-L / 2 - SPR_M, -W_ / 2 - SPR_M, L + 2 * SPR_M, W_ + 2 * SPR_M); var T: float = pv[1]
	var a := Ctx.col("rgba(255,255,255,.07)"); var b := Ctx.col("rgba(70,50,30,.07)")
	var u := -L / 2 - SPR_M
	while u < L / 2 + SPR_M:
		var v := -W_ / 2 - SPR_M
		while v < W_ / 2 + SPR_M:
			var m := R.n(); g.fill_style = a if m < .5 else b; g.fill_rect(u, v, T, T); v += T
		u += T
	g.stroke_style = "rgba(90,75,55,.28)"; g.line_width = 1; g.begin_path()
	u = -L / 2 - SPR_M
	while u < L / 2 + SPR_M: g.move_to(u, -W_ / 2 - SPR_M); g.line_to(u, W_ / 2 + SPR_M); u += T
	var v2 := -W_ / 2 - SPR_M
	while v2 < W_ / 2 + SPR_M: g.move_to(-L / 2 - SPR_M, v2); g.line_to(L / 2 + SPR_M, v2); v2 += T
	g.stroke()
func _giardino(g: Ctx, L: float, W_: float, R: Rnd) -> void:
	g.fill_style = "#86aa55"; g.fill_rect(-L / 2 - SPR_M, -W_ / 2 - SPR_M, L + 2 * SPR_M, W_ + 2 * SPR_M)
	g.fill_style = "rgba(60,90,30,.12)"
	var k := 0
	while k < L * W_ / 500:
		var x := -L / 2 + R.n() * L; var y := -W_ / 2 + R.n() * W_; circ(g, x, y, 2 + R.n() * 3, true); k += 1
	var pw := 22.0; g.fill_style = "#d6c7a1"; g.fill_rect(-L / 2, -pw / 2, L, pw)
	if W_ > 260: g.fill_rect(-pw / 2, -W_ / 2, pw, W_)
	g.fill_style = "rgba(0,0,0,.08)"; g.fill_rect(-L / 2, pw / 2 - 2, L, 2)
	for sv in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
		var cu: float = sv[0] * L / 4; var cv: float = sv[1] * W_ / 4; var rr := minf(minf(L / 8, W_ / 8), 60)
		if rr < 16: continue
		g.fill_style = "#6b4a2f"; g.begin_path(); g.ellipse(cu, cv, rr, rr * .7, 0, 0, PI2); g.fill(); g.fill_style = "#4f7d2f"; g.begin_path(); g.ellipse(cu, cv, rr - 3, rr * .7 - 3, 0, 0, PI2); g.fill()
		var kk := 0
		while kk < rr * 1.5:
			var a := R.n() * 6.283; var d := R.n() * (rr - 6)
			g.fill_style = ["#e8473b", "#f2b632", "#f4f1ea", "#c084fc", "#ff7ab8"][kk % 5]; circ(g, cu + cos(a) * d, cv + sin(a) * d * .7, 2, true); kk += 1
	var u := -L / 2 + 40
	while u < L / 2 - 30:
		for s: int in [-1, 1]:
			g.fill_style = "rgba(0,0,0,.25)"; g.fill_rect(u + 2, s * (pw / 2 + 5) - 3 + 3, 18, 6); g.fill_style = "#7a5434"; g.fill_rect(u, s * (pw / 2 + 5) - 3, 18, 6)
			g.fill_style = "#3a3a3a"; g.fill_rect(u + 1, s * (pw / 2 + 5) + (3 if s > 0 else -4), 16, 1.5)
		u += 110

# ------------------------------------------------------------------ tettoie, distributori, portici, ponti
func draw_fuel_floor(x: Ctx, t: F) -> void:
	x.save(); x.translate(t.cx, t.cy); x.rotate(t.ang); x.fill_style = "#b4b2ab"; x.fill_rect(-t.hl - 40, -t.hw - 40, 2 * t.hl + 80, 2 * t.hw + 80)
	x.stroke_style = "rgba(0,0,0,.12)"; x.line_width = 1; x.stroke_rect(-t.hl - 40, -t.hw - 40, 2 * t.hl + 80, 2 * t.hw + 80)
	var n := maxi(1, roundi(t.hl / 45))
	for i in n:
		var u := -t.hl + (2 * t.hl) * (i + .5) / n; x.fill_style = "#d9d6cc"; x.fill_rect(u - 8, -t.hw * .6, 16, t.hw * 1.2)
		for v in [-t.hw * .35, t.hw * .35]:
			x.fill_style = "#e9e6df"; x.fill_rect(u - 5, v - 7, 10, 14); x.fill_style = "#c0392b"; x.fill_rect(u - 5, v - 7, 10, 4); x.fill_style = "#2a2a2e"; x.fill_rect(u - 3, v - 1, 6, 4)
	x.restore()
func draw_tettoia(x: Ctx, t: F) -> void:
	var o: E = player.in_car if player.in_car else player
	var under: bool = not INT and absf(o.x - t.cx) < t.hl + t.hw + 30 and absf(o.y - t.cy) < t.hl + t.hw + 30 and pip(t.p, o.x, o.y)
	x.global_alpha = .22 if under else .94; x.fill_style = "rgba(0,0,0,.22)"; x.save(); x.translate(8, 11); x.fill_path(t.pv); x.restore()
	x.fill_style = t.col if t.col != "" else "#ecebe6"; x.fill_path(t.pv); x.line_width = 3; x.stroke_style = "#c0392b" if t.fuel else "rgba(80,80,80,.6)"; x.join("round"); x.stroke_path(t.pv, true)
	if t.fuel or t.col != "":
		x.save(); x.clip_path(t.pv); x.translate(t.cx, t.cy); x.rotate(t.ang); x.fill_style = "rgba(192,57,43,.85)" if t.fuel else "rgba(255,255,255,.35)"
		if t.fuel: x.fill_rect(-t.hl, -t.hw, 2 * t.hl, 8)
		else:
			var u := -t.hl
			while u < t.hl: x.fill_rect(u, -t.hw, 7, 2 * t.hw); u += 14
		x.restore()
	x.global_alpha = 1
## PORTICO(x1,y1,x2,y2,dentro,fuori,passo) in metri (core.js)
func PORTICO(x1: float, y1: float, x2: float, y2: float, din: float, dout: float, step := 4.0) -> Portico:
	x1 *= PXM; y1 *= PXM; x2 *= PXM; y2 *= PXM; din *= PXM; dout *= PXM
	var L := Vector2(x2 - x1, y2 - y1).length(); var c := (x2 - x1) / L; var s := (y2 - y1) / L; var mx := (x1 + x2) / 2; var my := (y1 + y2) / 2
	var ox := s; var oy := -c
	if solid_at(mx + ox * din / 2, my + oy * din / 2): ox = -ox; oy = -oy
	var P := Portico.new()
	P.cx = mx + ox * (dout - din) / 2; P.cy = my + oy * (dout - din) / 2; P.x = mx; P.y = my; P.c = c; P.s = s; P.ox = ox; P.oy = oy; P.hl = L / 2; P.hw = (din + dout) / 2
	P.dout = dout; P.r = L / 2 + din + dout; P.sp = step * PXM; P.open = 0; P.ang = atan2(s, c); P.k = 1 if ox * -s + oy * c > 0 else -1
	for k in 9:
		var t := -P.hl + 2 * P.hl * k / 8; var x := mx - ox * din / 2 + t * c; var y := my - oy * din / 2 + t * s
		for f: F in bcell(x, y):
			if f.L == 4 and not P.blds.has(f) and pip(f.p, x, y): P.blds.append(f); f.por = P
	P.slab = PackedFloat32Array([x1, y1, x2, y2, x2 + ox * dout, y2 + oy * dout, x1 + ox * dout, y1 + oy * dout])
	PORTICI.append(P)
	return P
func draw_portico_slab(x: Ctx, P: Portico) -> void:
	if P.blds.is_empty(): return
	var f: F = P.blds[0]; var a := 1.0; var sp := to_v2(P.slab)  # la trasparenza (1 - .86·open) è nel modulate
	x.global_alpha = a * .9; x.fill_style = "rgba(0,0,0,.28)"; x.save(); x.translate(12, 16); x.fill_path(sp); x.restore()
	x.global_alpha = a; var pat: Ctx.Pat = roofpat[f.ri]; pat.set_transform(Transform2D(f.ang, Vector2(f.cx, f.cy))); x.fill_style = pat; x.fill_path(sp)
	x.fill_style = "rgba(0,0,0,.12)"; x.fill_path(sp); x.line_width = 3; x.stroke_style = "rgba(50,22,12,.6)"; x.stroke_path(sp, true); x.global_alpha = 1
func draw_portico_floor(x: Ctx, P: Portico) -> void:
	var hl := P.hl; var hw := P.hw; var k := P.k
	x.save(); x.translate(P.cx, P.cy); x.rotate(P.ang)
	x.fill_style = "#d8ccb0"; x.fill_rect(-hl, -hw, 2 * hl, 2 * hw); x.stroke_style = "rgba(90,70,45,.18)"; x.line_width = 1; x.begin_path()
	var u := -hl
	while u < hl: x.move_to(u, -hw); x.line_to(u, hw); u += 9
	var v := -hw
	while v < hw: x.move_to(-hl, v); x.line_to(hl, v); v += 9
	x.stroke()
	x.fill_style = "rgba(40,25,10,.22)"; x.fill_rect(-hl, -hw if k > 0 else hw - hw * .7, 2 * hl, hw * .7)
	x.fill_style = "#4a3424"
	u = -hl + P.sp
	while u < hl - P.sp / 2: x.fill_rect(u - 6, -hw if k > 0 else hw - 3, 12, 3); u += P.sp * 2
	x.restore()
func draw_portico_top(x: Ctx, P: Portico) -> void:
	var hl := P.hl; var hw := P.hw; var k := P.k; var vo := k * (hw - 3.5); var vb := k * hw
	x.save(); x.translate(P.cx, P.cy); x.rotate(P.ang)  # P.open è nel modulate
	x.stroke_style = "rgba(120,100,75,.55)"; x.line_width = 2; x.begin_path()
	var u := -hl + P.sp / 2
	while u + P.sp <= hl + 1: x.move_to(u, vo); x.quadratic_curve_to(u + P.sp / 2, vo - k * hw * 1.1, u + P.sp, vo); u += P.sp
	x.stroke()
	x.stroke_style = "rgba(120,100,75,.25)"; x.line_width = 1; x.begin_path()
	u = -hl + P.sp / 2
	while u <= hl: x.move_to(u, vo); x.line_to(u, -vb); u += P.sp
	x.stroke()
	x.fill_style = "#efe5cf"; x.fill_rect(-hl, vb - (2.5 if k > 0 else 0.0), 2 * hl, 2.5)
	u = -hl + P.sp / 2
	while u <= hl:
		x.fill_style = "rgba(0,0,0,.3)"; x.fill_rect(u - 2.5, vo - 1.5, 7, 7); x.fill_style = "#ece1c8"; x.fill_rect(u - 3.5, vo - 3.5, 7, 7)
		x.stroke_style = "rgba(70,50,30,.7)"; x.line_width = .8; x.stroke_rect(u - 3.5, vo - 3.5, 7, 7); u += P.sp
	x.restore(); x.global_alpha = 1
func draw_bridge(x: Ctx, B: Bridge) -> void:
	var o: E = player.in_car if player.in_car else player
	var under: bool = o.br == B and o.lv == 0
	x.save(); x.translate(B.cx, B.cy); x.rotate(B.ang); x.global_alpha = .5 if under else 1.0
	x.fill_style = "rgba(0,0,0,.3)"; x.fill_rect(-B.lh, -B.wh + 9, 2 * B.lh, 2 * B.wh + 6)
	x.fill_style = "#aaa69c"; x.fill_rect(-B.lh, -B.wh, 2 * B.lh, 2 * B.wh); x.fill_style = "#8d897f"; x.fill_rect(-B.lh, -B.w / 2 - 3, 2 * B.lh, B.w + 6)
	x.fill_style = ROADCOL.get(B.pr, "#3f4146"); x.fill_rect(-B.lh, -B.w / 2, 2 * B.lh, B.w)
	for s: int in [-1, 1]:
		x.fill_style = "#2e3034"; x.fill_rect(-B.lh, s * B.wh - (3 if s > 0 else 0), 2 * B.lh, 3); x.fill_style = "#6d7077"
		var u := -B.lh
		while u <= B.lh: x.fill_rect(u - 1, s * B.wh - (4 if s > 0 else -1) - 1, 2, 3); u += 7
	x.restore(); x.global_alpha = 1

# ------------------------------------------------------------------ arredi (DECOR): {x, y, r, lo: Callable(ctx), hi: Callable(ctx)}
var DECOR: Array = []

# ------------------------------------------------------------------ render()
var nascosti_3d := {}  # città 3D (G0.9): persone disegnate in 3D, il 2D le salta
var persone_3d: Array = []  # città 3D (G0.10): le persone fuori dai pedoni (personaggi fissi, nemici…) [pos, angolo, look, stato]; Citta3D le fa in 3D
## strati che con la città 3D non vanno nel suolo (sono in 3D o non servono): ombre e tetti degli edifici, tettoie, alberi, rilievo, etichette
const Z_SOLO_2D := [Z_FILARI, Z_OMBRE, Z_TETTI, Z_TETTI_DIN, Z_TETTOIE, Z_CHIOMA, Z_TRONCHI, Z_RILIEVO, Z_ETICHETTE]
var vx0 := 0.0
var vy0 := 0.0
var vx1 := 0.0
var vy1 := 0.0
func vis(o) -> bool: return o.x > vx0 - 60 and o.x < vx1 + 60 and o.y > vy0 - 60 and o.y < vy1 + 60
func vis_r(o, r: float) -> bool: return o.x > vx0 - r and o.x < vx1 + r and o.y > vy0 - r and o.y < vy1 + r
var _pt0 := 0
## misura a sezioni di render() (finiscono in pp come r_*, le stampa DebugShot)
func _pt(k: String) -> void:
	var t := Time.get_ticks_usec(); pp[k] = pp.get(k, 0) + t - _pt0; _pt0 = t
func render() -> void:
	_pt0 = Time.get_ticks_usec()
	for z in dyn: RenderingServer.canvas_item_clear((dyn[z] as Ctx).item); (dyn[z] as Ctx).reset()
	if INT:
		render_interior(); mondo_visibile(false)
		for z in dyn: (dyn[z] as Ctx).flush()
		return
	mondo_visibile(true)
	if vista3d.has_area(): _render_3d(); return
	var z := cam_z
	var tk: float = CAMT.k if CAMT.k > .003 else 0.0
	var hw := W / (2 * z) / (1 - tk); var hh := H / (2 * z) / (1 - tk)
	if absf(camera_rot()) > .02: var R := sqrt(hw * hw + hh * hh); hw = R; hh = R  # camera girata (editor, G0.12): gli angoli restano coperti
	vx0 = cam_x - hw; vy0 = cam_y - hh; vx1 = cam_x + hw; vy1 = cam_y + hh
	vista = Rect2(vx0, vy0, vx1 - vx0, vy1 - vy0)
	draw_ground(dyn[Z_TERRENO], vx0, vy0, vx1, vy1)
	_pt("r_terreno")
	_blocchi(vx0, vy0, vx1, vy1)
	_pt("r_blocchi")
	stamp += 1
	var cells: Array = []
	for cy in range(floori(vy0 / CS), floori(vy1 / CS) + 1):
		for cx in range(floori(vx0 / CS), floori(vx1 / CS) + 1): cells.append([gi(cx, cy), cx, cy])
	person_budget()
	persone_3d.clear()
	var o: E = player.in_car if player.in_car else player
	var xs: Ctx = dyn[Z_SOTTO]
	for P: Portico in PORTICI:
		var dx := o.x - P.cx; var dy := o.y - P.cy; var u := dx * P.c + dy * P.s; var v := dx * P.ox + dy * P.oy
		P.open += ((1.0 if o.lv != 1 and absf(u) < P.hl + 40 and v > -P.hw and v < P.hw + 70 else 0.0) - P.open) * .12
		if vis_r(P, P.r) and not P.it_pav.is_valid(): P.it_pav = _fisso(Z_PAV, 0, draw_portico_floor.bind(P))
	for d in DECOR:
		if d.has("lo") and vis_r(d, d.r):
			if not d.get("fisso"): d.lo.call(xs)
			else: _decor_fisso(d, false)
	for p in peds:
		if p.lv == 0 and vis(p): draw_ped(xs, p)
	for c in cars:
		if c.lv == 0 and vis(c): draw_car(xs, c)
	var p_under: bool = not player.in_car and player.lv == 0
	if p_under: draw_ped(xs, player, true)
	_pt("r_sotto")
	for c in cells:
		for B: Bridge in bridge_grid.get(c[0], EMPTY):
			if B.st != stamp: B.st = stamp; draw_bridge(dyn[Z_PONTI], B)
	var xm: Ctx = dyn[Z_MEZZO]
	for p in peds:
		if (p.state == "dead" or p.state == "ko") and p.lv != 0 and vis(p): draw_ped(xm, p)
	# i pedoni in piedi si disegnano come il giocatore (0.27): sopra tetti, scale e passaggi che tagliano le case;
	# restano sotto solo dentro un portico chiuso (il giocatore lontano) e sotto le tettoie
	var xps: Ctx = dyn[Z_PEDSOPRA]
	for p in peds:
		if p.state == "dead" or p.state == "ko" or p.lv == 0 or not vis(p): p.top = false; continue
		var Pp = portico_at(p.x, p.y) if PORTICI.size() else null
		p.top = Pp.open > .5 if Pp else ped_on_top(p)
		draw_ped(xps if p.top else xm, p)
	story_draw(xm)
	draw_doors(xm)
	if not player.in_car:
		var c = nearest_car()
		if c:
			xm.stroke_style = Color(242 / 255.0, 182 / 255.0, 50 / 255.0, 0.5 + 0.4 * sin(time * 6)); xm.line_width = 2; xm.begin_path(); xm.arc(c.x, c.y, 30, 0, PI2); xm.stroke()
	for c in cars:
		if c.lv != 0 and vis(c): draw_car(xm, c)
	for d in DECOR:
		if d.has("hi") and vis_r(d, d.r): d.hi.call(xm)
	_pt("r_mezzo")
	# palazzi dei portici (trasparenti quando ci passi sotto) e soletta
	# palazzi, soletta e archi dei portici: disegnati una volta, la trasparenza è il modulate dell'elemento
	# (moltiplica ogni forma come global_alpha: stesso risultato)
	for P: Portico in PORTICI:
		if not vis_r(P, P.r + 400): continue
		if not P.it_bld.is_valid():
			P.it_bld = _fisso(Z_TETTI_DIN, 0, func(xt: Ctx) -> void:
				for f: F in P.blds:
					xt.save(); xt.fill_style = "rgba(0,0,0,.28)"; xt.translate(12, 16); xt.fill_path(f.pv); xt.restore()
					draw_roof(xt, f))
			P.it_slab = _fisso(Z_TETTI_DIN, 1, func(xt: Ctx) -> void: draw_portico_slab(xt, P))
			P.it_top = _fisso(Z_TETTI_DIN, 2, func(xt: Ctx) -> void: draw_portico_top(xt, P))
			P.mod = -1.0
		if P.mod != P.open:
			P.mod = P.open
			var a := 1 - .86 * P.open
			RenderingServer.canvas_item_set_modulate(P.it_bld, Color(1, 1, 1, a)); RenderingServer.canvas_item_set_modulate(P.it_slab, Color(1, 1, 1, a))
			RenderingServer.canvas_item_set_modulate(P.it_top, Color(1, 1, 1, P.open)); RenderingServer.canvas_item_set_visible(P.it_top, P.open > .02)
	for t: F in TETTOIE:
		if t.bb[2] > vx0 and t.bb[0] < vx1 and t.bb[3] > vy0 and t.bb[1] < vy1: draw_tettoia(dyn[Z_TETTOIE], t)
	_pt("r_portici")
	draw_animals(dyn[Z_ANIMALI])
	draw_canopy(cells)
	_pt("r_alberi")
	var xg: Ctx = dyn[Z_GIOCATORE]
	if not player.in_car and not p_under: draw_ped(xg, player, true)
	_pt("r_giocatore")
	story_draw_top(xg)
	_pt("r_storia")
	draw_labels(dyn[Z_ETICHETTE])
	_pt("r_sopra")
	for zz in dyn: (dyn[zz] as Ctx).flush()
	_pt("r_flush")

# ------------------------------------------------------------------ città 3D (0.13.3): il suolo fermo sta nelle piastrelle di Suolo3D
var suolo3d: Node  # Suolo3D (senza tipo: usa G, sarebbe un giro)
var _celle_alb := Rect2i(); var _ponti3 := {}; var _ponte_sotto: Bridge
## a ogni fotogramma si disegna solo quello che si muove (nel velo): passanti piatti, bersagli, animali, scritte e segni della storia
func _render_3d() -> void:
	vx0 = vista3d.position.x; vy0 = vista3d.position.y; vx1 = vista3d.end.x; vy1 = vista3d.end.y
	vista = vista3d
	person_budget()
	persone_3d.clear()
	var o: E = player.in_car if player.in_car else player
	for P: Portico in PORTICI:
		var dx := o.x - P.cx; var dy := o.y - P.cy; var u := dx * P.c + dy * P.s; var v := dx * P.ox + dy * P.oy
		P.open += ((1.0 if o.lv != 1 and absf(u) < P.hl + 40 and v > -P.hw and v < P.hw + 70 else 0.0) - P.open) * .12
	Ctx.lim = Rect2(); Ctx.campo = vista; Ctx.misura = true
	var xm: Ctx = dyn[Z_MEZZO]; var xg: Ctx = dyn[Z_GIOCATORE]
	for d in _decor_vivi:
		if not vis_r(d, d.r): continue
		if d.has("chiave"): _decor_hi(d)
		else:
			if d.has("lo"): d.lo.call(xm)
			if d.has("hi"): d.hi.call(xm)
	for p in peds:
		if vis(p) and not nascosti_3d.has(p): draw_ped(xm, p)
	if not player.in_car: draw_ped(xg, player, true)
	_pt("r_sotto")
	var ps: Bridge = o.br if o.br and o.lv == 0 else null
	if ps != _ponte_sotto:
		var prima := _ponte_sotto; _ponte_sotto = ps
		for B in [prima, ps]: if B: _ponte3(B)
	story_draw(xm)
	draw_doors(xm)
	if not player.in_car:
		var c = nearest_car()
		if c:
			xm.stroke_style = Color(242 / 255.0, 182 / 255.0, 50 / 255.0, 0.5 + 0.4 * sin(time * 6)); xm.line_width = 2; xm.begin_path(); xm.arc(c.x, c.y, 30, 0, PI2); xm.stroke()
	_pt("r_mezzo")
	draw_animals(dyn[Z_ANIMALI])
	# gli alberi servono ai tronchi (urti): le celle si guardano solo quando cambiano o c'è un calcolo in corso
	var ca := Rect2i(floori(vx0 / CS), floori(vy0 / CS), floori(vx1 / CS) - floori(vx0 / CS) + 1, floori(vy1 / CS) - floori(vy0 / CS) + 1)
	if ca != _celle_alb or tree_jobs.size():
		_celle_alb = ca
		var cells: Array = []
		for cy in range(ca.position.y, ca.end.y):
			for cx in range(ca.position.x, ca.end.x): cells.append([gi(cx, cy), cx, cy])
		_trees_pump(cells)
	_pt("r_alberi")
	story_draw_top(xg)
	_pt("r_storia")
	for zz in dyn: (dyn[zz] as Ctx).flush()
	Ctx.misura = false
	if suolo3d: suolo3d.velo(vista if get("ed_on") else Ctx.lim, vista)  # 0.13.6: lo strato dell'editor copre tutto quello che si vede
	_pt("r_flush")

## una cosa ferma per terra: in 2D si disegna a ogni fotogramma come prima; col 3D una volta sola nelle piastrelle, e si rifà
## quando cambia `chiave`. Lo stato sta in d (il dizionario della cosa); r = riquadro in px che copre
var _statici: Array = []  # Ctx degli elementi, da nascondere tornando al 2D
func statico(x: Ctx, d: Dictionary, z: int, r: Rect2, fn: Callable, chiave: Variant = 0) -> void:
	if x and not vista3d.has_area(): fn.call(x); return
	if d.get("solo2d"): return
	if d.has("_sk") and d._sk == chiave: return
	var c: Ctx = d.get("_sx")
	if c == null:
		var l: Array = []
		c = _item(z, l); _ctx_aperti.erase(c); c.oversample = 2.0; d._sx = c; _statici.append(c)
	else: RenderingServer.canvas_item_clear(c.item); c.reset()
	var m := Ctx.misura; Ctx.misura = false
	d._sk = chiave; senza_ogg = true; fn.call(c); senza_ogg = false; c.flush(); Ctx.misura = m
	if suolo3d: suolo3d.sporca(r)
func statici_visibili(v: bool) -> void:
	for c: Ctx in _statici: RenderingServer.canvas_item_set_visible(c.item, v)
## col 3D acceso quello che non si muove finisce nelle piastrelle (vale anche durante il caricamento)
func suolo_fermo() -> bool: return citta3d > 0 and suolo3d != null
func _quadro(x: float, y: float, r: float) -> Rect2: return Rect2(x - r, y - r, 2 * r, 2 * r)
func _decor_hi(d: Dictionary) -> void:
	statico(null, d, Z_MEZZO, _quadro(d.x, d.y, d.get("r_hi", d.r)), d.hi, d.chiave.call() if d.has("chiave") else 0)
func _ponte3(B: Bridge) -> void:
	if not _ponti3.has(B): _ponti3[B] = {}
	statico(null, _ponti3[B], Z_PONTI, _quadro(B.cx, B.cy, B.lh + B.wh + 20), func(x: Ctx) -> void: draw_bridge(x, B), B == _ponte_sotto)

## prepara quello che le piastrelle del riquadro r (px) devono contenere: blocchi 2D, terreno, portici, decorazioni, ponti;
## a pezzi fino a `fine` (µs). true quando c'è tutto
var _decor_vivi: Array = []  # decorazioni che si muovono (`mobile`) o cambiano (`chiave`)
var _terr3 := {}
func prepara_suolo(r: Rect2, fine: int) -> bool:
	var cen := r.get_center(); var g := r.grow(BLK * 0.5); var need: Array = []
	for by in range(floori(g.position.y / BLK), floori(g.end.y / BLK) + 1):
		for bx in range(floori(g.position.x / BLK), floori(g.end.x / BLK) + 1):
			var k := by * 100000 + bx
			if blk_items.has(k): blk_lru.erase(k); blk_lru.append(k)
			else: need.append([Vector2((bx + .5) * BLK, (by + .5) * BLK).distance_squared_to(cen), k])
	if need.size():
		need.sort_custom(func(a, b) -> bool: return a[0] < b[0])
		_avanza_cantiere(need, maxi(200, fine - Time.get_ticks_usec()))
		return false
	while blk_lru.size() > 48:
		var old: int = blk_lru.pop_front()
		for it in blk_items[old]: Ctx.libera(it)
		blk_items.erase(old)
	if not _grandi(r.position.x, r.position.y, r.end.x, r.end.y, fine): return false
	# terreno: i pezzi da 500 m che bastano al livello largo, attorno al centro
	var q := Rect2(cen, Vector2.ZERO).grow(2900.0); var made := [0]; var pezzi: Array = []; var tutti := true; var kt: Array = []
	for cy in range(floori(q.position.y / GCH), floori(q.end.y / GCH) + 1):
		for cx in range(floori(q.position.x / GCH), floori(q.end.x / GCH) + 1):
			var tx := ground_chunk(cx, cy, made)
			if tx == null or int(ground_cache["%d,%d" % [cx, cy]].get_meta("nata")) + 1 >= Engine.get_frames_drawn(): tutti = false; continue
			pezzi.append([tx, cx, cy]); kt.append(Vector2i(cx, cy))
	if not tutti: return false
	statico(null, _terr3, Z_TERRENO, Rect2(), func(x: Ctx) -> void:
		x.fill_style = "#a39f5e"; x.fill_rect(q.position.x, q.position.y, q.size.x, q.size.y)
		for p in pezzi: x.draw_image(p[0], p[1] * GCH - 1, p[2] * GCH - 1, GCH + 2, GCH + 2), kt)
	for P: Portico in PORTICI:
		if not P.it_pav.is_valid() and r.grow(P.r).has_point(Vector2(P.cx, P.cy)):
			P.it_pav = _fisso(Z_PAV, 0, draw_portico_floor.bind(P)); suolo3d.sporca(_quadro(P.cx, P.cy, P.r))
			if Time.get_ticks_usec() > fine: return false
	if _decor_vivi.is_empty():
		for d in DECOR: if (d.has("chiave") or d.get("mobile")) and not d.get("solo2d"): _decor_vivi.append(d)
	for d in DECOR:
		if d.get("mobile") or d.get("solo2d") or not r.grow(d.r).has_point(Vector2(d.x, d.y)): continue
		if d.has("lo") and not d.has("it3" if d.get("misto") else "it"):
			if d.get("fisso"): _decor_fisso(d, true)
			else: d.it = true; statico(null, d.get_or_add("_lo3", {}), Z_SOTTO, r, d.lo)
			suolo3d.sporca(_quadro(d.x, d.y, d.r))
			if Time.get_ticks_usec() > fine: return false
		if d.has("hi") and not d.has("_sk"):
			_decor_hi(d)
			if Time.get_ticks_usec() > fine: return false
	for cy in range(floori(r.position.y / CS), floori(r.end.y / CS) + 1):
		for cx in range(floori(r.position.x / CS), floori(r.end.x / CS) + 1):
			for B: Bridge in bridge_grid.get(gi(cx, cy), EMPTY): if not _ponti3.has(B): _ponte3(B)
	return true

## elemento fisso nello strato z (disegnato una volta); ordine: indice di disegno tra i fissi dello stesso strato
func _fisso(z: int, ordine: int, fn: Callable, strato := Ctx.S_FERMO) -> RID:
	var it := Ctx.nuovo_item()
	RenderingServer.canvas_item_set_parent(it, (slot[z] as Node2D).get_canvas_item())
	RenderingServer.canvas_item_set_visibility_layer(it, strato)
	RenderingServer.canvas_item_set_draw_index(it, ordine + 1)  # l'elemento dinamico dello strato resta sotto (indice 0)
	var x := Ctx.new(it); fn.call(x); x.flush()
	_fissi.append(x)  # tiene vive le texture usate (motivi, sfumature)
	return it
var _fissi: Array = []
## 0.14.1: una DECOR fissa può essere `solo2d` (l'oggetto è vero nel 3D: il disegno lo vede solo il 2D), `solo3d`, oppure `misto`: si
## disegna due volte, intera per il 2D e senza gli oggetti per il suolo 3D (chi la disegna guarda `senza_ogg`). true se ha disegnato
var senza_ogg := false  # si sta dipingendo il suolo della città 3D: niente oggetti che lì sono veri
func _decor_fisso(d: Dictionary, tre: bool) -> bool:
	var k := "it3" if tre and d.get("misto") else "it"
	if d.has(k) or d.get("solo2d" if tre else "solo3d"): return false
	senza_ogg = tre and d.get("misto", false)
	d[k] = _fisso(Z_PAV, 2 if d.get("solo3d") else 1, d.lo,  # 0.14.4: a pari indice l'ordine era a caso: quelle del 3D stanno sopra
		 Ctx.S_SOLO3D if d.get("solo3d") or senza_ogg else (Ctx.S_SOLO2D if d.get("solo2d") or d.get("misto") else Ctx.S_FERMO))
	senza_ogg = false; return true

var _mondo_vis := true
func mondo_visibile(v: bool) -> void:
	if v == _mondo_vis: return
	_mondo_vis = v
	for z in slot: (slot[z] as Node2D).visible = v

func draw_canopy(cells: Array) -> void:
	_trees_pump(cells)
	var foot: bool = not player.in_car and not INT
	chioma_mat.set_shader_parameter("centro", Vector2(player.x, player.y))
	chioma_mat.set_shader_parameter("attivo", 1.0 if foot else 0.0)
	if not foot: return
	var R := 230.0; var x: Ctx = dyn[Z_TRONCHI]
	trunks_near(player.x, player.y, R, func(kx: float, ky: float, kr: float) -> void:
		var d := Vector2(kx - player.x, ky - player.y).length()
		if d > R: return
		x.global_alpha = 1 - d / R * 0.7
		x.fill_style = "rgba(0,0,0,.3)"; x.circle(kx + 2, ky + 3, kr + 1); x.fill_style = "#4a3524"; x.circle(kx, ky, kr)
		x.fill_style = "#6b4e36"; x.circle(kx - kr * .3, ky - kr * .3, kr * .45))
	x.global_alpha = 1

func draw_labels(x: Ctx) -> void:
	x.text_align = 1; x.text_baseline = 1; x.join("round")
	x.font("600 26px Rubik, sans-serif")
	for l in LBL:
		if l.x < vx0 - 300 or l.x > vx1 + 300 or l.y < vy0 - 40 or l.y > vy1 + 40: continue
		x.line_width = 6; x.stroke_style = "rgba(0,0,0,.7)"; x.stroke_text(l.t, l.x, l.y); x.fill_style = "#fff6dc"; x.fill_text(l.t, l.x, l.y)
	x.font("160px Bungee, Impact, sans-serif")
	for d in DIST:
		if d.x < vx0 - 1500 or d.x > vx1 + 1500 or d.y < vy0 - 200 or d.y > vy1 + 200: continue
		x.global_alpha = .7; x.line_width = 16; x.stroke_style = "rgba(0,0,0,.6)"; x.stroke_text(d.t, d.x, d.y); x.fill_style = "rgba(242,182,50,.85)"; x.fill_text(d.t, d.x, d.y); x.global_alpha = 1

# ------------------------------------------------------------------ auto
const MODELS := {panda = [38, 19], berlina = [46, 21], pickup = [48, 22], furgone = [52, 23], ape = [30, 16], carabinieri = [46, 21]}
var car_atlas: Tela
func car_sprite(model: String, color: String) -> Array:
	if not car_atlas:
		car_atlas = Tela.nuova(tele, 2048, 1024); car_atlas.come_atlante(192, 96)
	var key := model + color
	var i := car_atlas.trova(key)
	if i < 0: i = car_atlas.aggiungi(key, func(g: Ctx) -> void: _paint_car(g, model, color))
	var r := car_atlas.rect_di(i)
	return [r, MODELS[model][0], MODELS[model][1]]
func _paint_car(g: Ctx, model: String, color: String) -> void:
	var L: float = MODELS[model][0]; var Wd: float = MODELS[model][1]; var S := 3.0
	g.scale(S, S); g.translate(L / 2 + 4, Wd / 2 + 4)
	var Rr := func(x: float, y: float, w: float, h: float, r: float, f) -> void: g.begin_path(); g.round_rect(x, y, w, h, r); g.fill_style = f; g.fill()
	var body := func():
		var gr := Ctx.linear(0, -Wd / 2, 0, Wd / 2)
		gr.add_color_stop(0, Ctx.shade(color, -0.35)); gr.add_color_stop(.18, color); gr.add_color_stop(.5, Ctx.shade(color, 0.12)); gr.add_color_stop(.82, color); gr.add_color_stop(1, Ctx.shade(color, -0.35))
		return gr
	g.fill_style = "#111"; var wx := L * 0.3; var wy := Wd / 2 - 1.5
	if model == "ape": g.fill_rect(L / 2 - 9, -1.8, 6, 3.6); g.fill_rect(-L / 2 + 3, -wy - 1, 7, 3); g.fill_rect(-L / 2 + 3, wy - 2, 7, 3)
	else:
		for sx: int in [-1, 1]:
			for sy: int in [-1, 1]: g.fill_rect(sx * wx - 3.5, sy * wy - 1.5, 7, 3)
	if model == "ape":
		Rr.call(L / 2 - 14, -Wd / 2 + 2, 14, Wd - 4, 4, body.call()); Rr.call(L / 2 - 7, -Wd / 2 + 3.5, 5, Wd - 7, 1.5, "#1b2430")
		Rr.call(-L / 2, -Wd / 2, L - 14, Wd, 1.5, "#5b4a38"); g.stroke_style = "#3d3125"; g.line_width = .8
		var i := -L / 2 + 3
		while i < L / 2 - 15: g.begin_path(); g.move_to(i, -Wd / 2 + 1); g.line_to(i, Wd / 2 - 1); g.stroke(); i += 3.5
	elif model == "pickup":
		Rr.call(-L / 2, -Wd / 2, L, Wd, 4, body.call()); Rr.call(-L / 2 + 2, -Wd / 2 + 2.5, L * 0.45, Wd - 5, 1.5, Ctx.shade(color, -0.45)); g.stroke_style = Ctx.shade(color, -0.25); g.line_width = .8
		var i := -L / 2 + 5
		while i < -L / 2 + L * .45: g.begin_path(); g.move_to(i, -Wd / 2 + 3); g.line_to(i, Wd / 2 - 3); g.stroke(); i += 4
		Rr.call(L * 0.08, -Wd / 2 + 2, L * 0.24, Wd - 4, 3, Ctx.shade(color, 0.05)); Rr.call(L * 0.25, -Wd / 2 + 2.5, 6, Wd - 5, 1.5, "#1b2430"); Rr.call(L * 0.04, -Wd / 2 + 3, 3.5, Wd - 6, 1, "#1b2430")
	elif model == "furgone":
		Rr.call(-L / 2, -Wd / 2, L, Wd, 3, body.call()); Rr.call(L / 2 - 9, -Wd / 2 + 2, 6, Wd - 4, 1.5, "#1b2430"); g.stroke_style = "rgba(0,0,0,.18)"; g.line_width = .8
		var i := -L / 2 + 5
		while i < L / 2 - 12: g.begin_path(); g.move_to(i, -Wd / 2 + 2); g.line_to(i, Wd / 2 - 2); g.stroke(); i += 5
	else:
		var r := 3.0 if model == "panda" else 6.0; Rr.call(-L / 2, -Wd / 2, L, Wd, r, body.call())
		var fw := L * 0.2 if model == "panda" else L * 0.24; var cab := L * 0.42 if model == "panda" else L * 0.38
		Rr.call(L / 2 - fw - 7, -Wd / 2 + 2.2, 6.5, Wd - 4.4, 2, "#1b2430"); Rr.call(L / 2 - fw - 5.5, -Wd / 2 + 3.5, 2, Wd / 2 - 4, 1, "rgba(255,255,255,.25)")
		Rr.call(L / 2 - fw - 7 - cab, -Wd / 2 + 2.8, cab, Wd - 5.6, 2, Ctx.shade(color, 0.08))
		Rr.call(L / 2 - fw - 12 - cab, -Wd / 2 + 2.8, 5, Wd - 5.6, 1.5, "#1b2430")
		if model == "carabinieri":
			g.fill_style = "#c0262d"; g.fill_rect(-L / 2 + 2, -Wd / 2, L - 6, 1.4); g.fill_rect(-L / 2 + 2, Wd / 2 - 1.4, L - 6, 1.4); Rr.call(L / 2 - fw - 7 - cab * 0.65, -Wd / 2 + 3, 4, Wd - 6, 1, "#cfd6e6")
	if model != "ape": g.fill_style = Ctx.shade(color, -0.3); g.fill_rect(L * 0.12, -Wd / 2 - 1.6, 2.4, 1.8); g.fill_rect(L * 0.12, Wd / 2 - 0.2, 2.4, 1.8)
	g.fill_style = "#fff6c0"; g.fill_rect(L / 2 - 1.6, -Wd / 2 + 1.5, 1.6, 3); g.fill_rect(L / 2 - 1.6, Wd / 2 - 4.5, 1.6, 3)
	g.fill_style = "#d42a22"; g.fill_rect(-L / 2, -Wd / 2 + 1.5, 1.4, 3); g.fill_rect(-L / 2, Wd / 2 - 4.5, 1.4, 3)
func draw_car(x: Ctx, c: E) -> void:
	var sp := car_sprite(c.model if c.model != "" else "panda", c.color)
	var r: Rect2 = sp[0]; var L: float = sp[1]; var Wd: float = sp[2]
	x.save(); x.translate(c.x, c.y); x.rotate(c.a)
	x.fill_style = "rgba(0,0,0,.35)"; x.begin_path(); x.round_rect(-L / 2 + 2, -Wd / 2 + 3, L, Wd, 5); x.fill()
	x.draw_image_region(car_atlas.get_texture(), r.position.x, r.position.y, (L + 8) * 3, (Wd + 8) * 3, -L / 2 - 4, -Wd / 2 - 4, L + 8, Wd + 8)
	if c == player.in_car or c.ai == "traffic":
		var fs := c.vx * cos(c.a) + c.vy * sin(c.a)
		if c.last_fs != null and fs < c.last_fs - 1.5:
			x.fill_style = "rgba(255,40,30,.85)"; x.fill_rect(-L / 2 - 1, -Wd / 2 + 1, 2, 4); x.fill_rect(-L / 2 - 1, Wd / 2 - 5, 2, 4)
		c.last_fs = fs
	if c.police:
		var on := int(time * 6) % 2 == 0
		x.fill_style = "#2d7bff" if on else "#cfe2ff"; x.fill_rect(-3, -7, 5, 6); x.fill_style = "#cfe2ff" if on else "#2d7bff"; x.fill_rect(-3, 1, 5, 6)
		if c.ai == "police" and wanted > 0:
			x.fill_style = "rgba(45,123,255,.22)" if on else "rgba(200,220,255,.12)"; x.begin_path(); x.arc(-1, 0, 36, 0, PI2); x.fill()
	x.restore()

# ------------------------------------------------------------------ pedoni e animali
func draw_ped(x: Ctx, p: E, is_player := false) -> void:
	if nascosti_3d.has(p): return  # città 3D (G0.9): questa persona è in 3D
	x.save(); x.translate(p.x, p.y); x.rotate(p.a)
	if is_player:
		var ln := player.lean
		if ln > .05 and not player.in_car: x.translate(ln * 2.5, 0); x.scale(1 + ln * .06, 1 - ln * .04)
		draw_person(x, player.look, {walk = player.walk, atk = player.atk, weapon = player.weapon, a = player.a, ped = true})
		if player.fiato > 4:  # il fiatone: nuvolette di fiato davanti alla faccia (0.31)
			var ph := fmod(time * 1.6, 1.0); x.fill_style = Color(1, 1, 1, .55 * (1 - ph))
			for k in 2: x.begin_path(); x.arc(9 + ph * 9 + k * 3, (-2 if k else 2) * (1 + ph), 1.6 + ph * 2.2, 0, PI2); x.fill()
		x.restore(); return
	if p.state == "ko":
		x.fill_style = p.shirt; x.fill_rect(-8, -5, 14, 10); x.fill_style = p.hair; x.begin_path(); x.arc(9, 0, 4, 0, PI2); x.fill()
		x.restore(); x.save(); x.translate(p.x, p.y - 14); x.rotate(time * 3); x.fill_style = "#ffe27a"
		for k in 3:
			var a := k * 2.09; x.begin_path(); x.arc(cos(a) * 6, sin(a) * 3, 1.6, 0, PI2); x.fill()
		x.restore(); return
	if p.state == "dead":
		x.fill_style = "rgba(120,10,10,.75)"
		for k in 5:
			var s := h2(int(p.seed), k); x.begin_path(); x.arc((s - .5) * 16, (h2(k, int(p.seed)) - .5) * 16, 4 + s * 6, 0, PI2); x.fill()
		x.fill_style = p.shirt; x.fill_rect(-8, -5, 14, 10); x.fill_style = p.hair; x.begin_path(); x.arc(9, 0, 4, 0, PI2); x.fill(); x.restore(); return
	if p.look:
		if p.hurt > 0: x.global_alpha = .6
		draw_person(x, p.look, {walk = 0.0 if p.state == "hang" else p.walk, atk = .15 if p.wind > 0 else p.atk, a = p.a, ped = true}); x.global_alpha = 1; x.restore(); return
	var sw := sin(p.walk) * 3.5; x.fill_style = "rgba(0,0,0,.3)"; x.begin_path(); x.ellipse(2, 3, 6, 9, 0, 0, PI2); x.fill()
	x.fill_style = "#222"; x.fill_rect(-2 + sw, -5, 5, 3); x.fill_rect(-2 - sw, 2, 5, 3)
	x.fill_style = "#f2b632" if is_player else p.shirt; x.begin_path(); x.ellipse(0, 0, 5, 8.5, 0, 0, PI2); x.fill()
	x.fill_style = "#3b2414" if is_player else p.hair; x.begin_path(); x.arc(0, 0, 4.3, 0, PI2); x.fill(); x.restore()
func draw_animals(x: Ctx) -> void:
	for a in animals:
		if not vis(a): continue
		x.save(); x.translate(a.x, a.y); x.rotate(a.a)
		if a.hurt > 0: x.global_alpha = .6
		var lg := sin(a.walk) * 2.5
		if a.state == "dead":
			x.fill_style = "rgba(120,10,10,.6)"; x.begin_path(); x.arc(2, 3, 16 if a.type == "cow" else 9, 0, PI2); x.fill(); x.rotate(1.3)
		x.fill_style = "rgba(0,0,0,.3)"
		if a.type == "boar":
			x.begin_path(); x.ellipse(2, 3, 13, 7, 0, 0, PI2); x.fill(); x.fill_style = "#2a1f18"; x.fill_rect(-6 + lg, -8, 3, 3); x.fill_rect(-6 - lg, 5, 3, 3); x.fill_rect(5 - lg, -8, 3, 3); x.fill_rect(5 + lg, 5, 3, 3)
			x.fill_style = "#4a3626"; x.begin_path(); x.ellipse(0, 0, 12, 6.5, 0, 0, PI2); x.fill(); x.fill_style = "#3a2a1e"; x.fill_rect(-10, -1, 20, 2)
			x.fill_style = "#3e2c20"; x.begin_path(); x.ellipse(12, 0, 5, 4, 0, 0, PI2); x.fill(); x.fill_style = "#8a6a58"; x.fill_rect(16, -1.5, 2.5, 3)
			x.fill_style = "#efe6d2"; x.fill_rect(14, -3.5, 3, 1); x.fill_rect(14, 2.5, 3, 1)
		elif a.type == "sheep":
			x.begin_path(); x.ellipse(1.5, 2, 8, 6, 0, 0, PI2); x.fill(); x.fill_style = "#e9e4d6"
			for o in [[-4, -2], [-4, 2], [0, -3], [0, 3], [4, 0], [0, 0]]: x.begin_path(); x.arc(o[0], o[1], 3.6, 0, PI2); x.fill()
			x.fill_style = "#2a2522"; x.begin_path(); x.ellipse(8, 0, 3, 2.4, 0, 0, PI2); x.fill()
		else:
			x.begin_path(); x.ellipse(2, 3, 19, 9, 0, 0, PI2); x.fill(); x.fill_style = "#2a2422"; x.fill_rect(-12 + lg, -10, 3, 3); x.fill_rect(-12 - lg, 7, 3, 3); x.fill_rect(10 - lg, -10, 3, 3); x.fill_rect(10 + lg, 7, 3, 3)
			x.fill_style = a.color; x.begin_path(); x.ellipse(0, 0, 17, 8.5, 0, 0, PI2); x.fill()
			if a.color == "#f1ede4":
				x.fill_style = "#2a2422"; x.begin_path(); x.ellipse(-5, -2, 5, 3.5, .5, 0, PI2); x.fill(); x.begin_path(); x.ellipse(6, 3, 4, 3, -.4, 0, PI2); x.fill()
			x.fill_style = "#d8cfc0" if a.color == "#f1ede4" else Ctx.shade(a.color, -0.15); x.begin_path(); x.ellipse(19, 0, 5, 4.5, 0, 0, PI2); x.fill(); x.fill_style = "#d9c7a0"; x.fill_rect(18, -6, 2, 2.5); x.fill_rect(18, 3.5, 2, 2.5)
		x.restore(); x.global_alpha = 1
		if a.type == "boar" and a.state != "dead" and a.hp < a.max_hp:
			x.fill_style = "rgba(0,0,0,.6)"; x.fill_rect(a.x - 12, a.y - 15, 24, 4); x.fill_style = "#ff4a3d"; x.fill_rect(a.x - 11, a.y - 14, 22 * a.hp / a.max_hp, 2)

## a fine fotogramma: gli atlanti hanno già le celle nuove
func fine_render() -> void:
	if car_atlas: car_atlas.fine_fotogramma()
	fine_render_moduli()

# agganci dei moduli successivi
func fine_render_moduli() -> void: pass
func render_interior() -> void: pass
func story_draw(_x: Ctx) -> void: pass
func story_draw_top(_x: Ctx) -> void: pass
func draw_doors(_x: Ctx) -> void: pass
func person_budget() -> void: pass
func draw_person(x: Ctx, _L, o: Dictionary) -> void:
	x.fill_style = "#f2b632"; x.begin_path(); x.ellipse(0, 0, 5, 8.5, 0, 0, PI2); x.fill()
