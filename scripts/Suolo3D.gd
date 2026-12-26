class_name Suolo3D
extends Node
## Il suolo della città 3D a piastrelle (0.13.3 parte 5). Strade, piazze, aiuole e tutto quello che sta fermo per terra si dipinge
## una volta sola in due texture ad anello, che lo shader c3d_suolo legge in metri del mondo:
##   livello 0: 160 m attorno al giocatore a 16 px/m (piastrelle da 16 m)
##   livello 1: 400 m a 6,4 px/m (piastrelle da 40 m); oltre, la mappa piccola.
## Quando ci si sposta si ridipinge solo la fila nuova, al posto di quella vecchia (stesso posto nell'anello).
## Una piastrella: il mondo 2D si disegna in un quadretto con l'MSAA (`_q`), al fotogramma dopo si copia nell'anello.
## 0.13.5: la copia è texture_copy del solo quadretto; prima per ogni piastrella si ridisegnava l'anello intero (2560 x 2560), che resta
## solo per il renderer Compatibility (senza RenderingDevice).
## Memoria (limite fisso, non cresce mai): 2 texture da (N × TILE)² × 4 byte = 52 MB (qualità media e alta), 29 MB (bassa).
## Quello che si muove (passanti piatti, bersagli delle missioni, animali) sta nel velo `sopra`, disegnato solo se c'è qualcosa.
const N := 10                      # piastrelle per lato
const PASSO := [160.0, 400.0]      # px del gioco per piastrella, per livello
const QUADRETTI := 8               # al massimo per fotogramma (dopo un salto); di norma 1
const BUDGET := 2000               # µs per fotogramma per preparare i blocchi 2D
const BUDGET_SALTO := 14000        # finché vicino non c'è niente (partenza, viaggi)

var tile := 256
var _anello: Array = []            # per livello: {vp, it, c: Vector2i (piastrella in basso a sinistra), slot: Array, valido: Rect2i, pronto}
var _rd := RenderingServer.get_rendering_device()
var _q: Array = []                 # quadretti {vp, liv, t, stato, f}
var _sporche := {}                 # Vector3i(liv, tx, ty) da ridipingere
var sopra: SubViewport
var sopra_on := false
var mats: Array = []             # suolo e ciuffi leggono gli stessi parametri
var _par := {}
func _p(k: String, v: Variant) -> void:
	_par[k] = v
	for m: ShaderMaterial in mats: m.set_shader_parameter(k, v)
func aggiungi_mat(m: ShaderMaterial) -> void:
	mats.append(m)
	for k in _par: m.set_shader_parameter(k, _par[k])
var origine := Vector2.ZERO        # m: origine del 3D nel gioco
var misura := false; var costi: Array = []  # DebugShot --costo-suolo: ms di CPU e GPU di ogni piastrella
var dipinte := 0                   # per il rapporto

func prepara(m: ShaderMaterial, o: Vector2, lato: int) -> void:
	mats = [m]; origine = o; tile = lato
	for liv in 2:
		var slot: Array = []; slot.resize(N * N)
		if _rd:
			_anello.append({tex = _tela(), c = Vector2i(-99999, -99999), slot = slot, valido = Rect2i(), pronto = false}); _dai(liv, _anello[liv].tex[1]); continue
		var vp := SubViewport.new(); vp.size = Vector2i(N * tile, N * tile); vp.disable_3d = true
		vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE; vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(vp)
		var cv := Ctx.nuovo_canvas(); RenderingServer.viewport_attach_canvas(vp.get_viewport_rid(), cv)
		var it := Ctx.nuovo_item(); RenderingServer.canvas_item_set_parent(it, cv)
		RenderingServer.canvas_item_set_default_texture_filter(it, RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_NEAREST)
		_anello.append({vp = vp, it = it, c = Vector2i(-99999, -99999), slot = slot, valido = Rect2i(), pronto = false})
		_dai(liv, vp.get_texture())
	for i in QUADRETTI:
		var vp := _finestra(Vector2i(tile, tile), 1 | 2 | Ctx.S_FERMO | Ctx.S_SOLO3D); vp.msaa_2d = Viewport.MSAA_4X
		_q.append({vp = vp, liv = 0, t = Vector2i.ZERO, stato = 0, f = 0})
	sopra = _finestra(Vector2i(1024, 1024), 1 | 2 | Ctx.S_MOBILE); sopra.transparent_bg = true; sopra.msaa_2d = Viewport.MSAA_2X
	_p("sopra", sopra.get_texture())
	_p("px_m", tile / 16.0)
	_scrivi()
func _dai(liv: int, t: Texture2D) -> void:
	var per: float = N * PASSO[liv] / 10.0
	_p("anello%d" % liv, t); _p("anello%d_off" % liv, Vector3(fposmod(origine.x, per), fposmod(origine.y, per), per))
func _tela() -> Array:
	var f := RDTextureFormat.new(); f.width = N * tile; f.height = N * tile; f.format = RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
	f.add_shareable_format(RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM); f.add_shareable_format(RenderingDevice.DATA_FORMAT_R8G8B8A8_SRGB)
	var r := _rd.texture_create(f, RDTextureView.new()); var t := Texture2DRD.new(); t.texture_rd_rid = r; return [r, t]
func _exit_tree() -> void:
	for A in _anello: if A.has("tex"): A.tex[1].texture_rd_rid = RID(); _rd.free_rid(A.tex[0])
	_anello.clear()
func _finestra(dim: Vector2i, strati: int) -> SubViewport:
	var vp := SubViewport.new(); vp.size = dim; vp.disable_3d = true; vp.world_2d = get_tree().root.world_2d
	vp.canvas_cull_mask = strati; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	add_child(vp); return vp

## px del gioco coperti dalle piastrelle del livello
func finestra_px(liv: int) -> Rect2: return Rect2(Vector2(_anello[liv].c) * PASSO[liv], Vector2(N, N) * PASSO[liv])
## qualcosa di fermo è cambiato in questo riquadro (px): le piastrelle si ridipingono, intanto resta quello di prima
func sporca(r: Rect2) -> void:
	for liv in 2:
		var w: Rect2i = Rect2i(_anello[liv].c, Vector2i(N, N))
		var a := Vector2i((r.position / PASSO[liv]).floor()); var b := Vector2i((r.end / PASSO[liv]).floor())
		var q := w.intersection(Rect2i(a, b - a + Vector2i.ONE))
		for y in range(q.position.y, q.end.y):
			for x in range(q.position.x, q.end.x): _sporche[Vector3i(liv, x, y)] = true
func azzera() -> void:
	for A in _anello: A.slot.fill(null); A.valido = Rect2i(); A.pronto = false; A.c = Vector2i(-99999, -99999)
	_sporche.clear(); _scrivi()
func _slot(t: Vector2i) -> int: return posmod(t.y, N) * N + posmod(t.x, N)

## una volta per fotogramma, con il centro in px del gioco. true quando tutte le piastrelle attorno sono pronte
func aggiorna(centro: Vector2, piano := false) -> bool:
	var ora := Engine.get_frames_drawn()
	# 1. i quadretti disegnati al fotogramma prima si copiano nell'anello
	var cambiato := false; var libero := [false, false]
	for q in _q:
		if q.stato == 2 and ora > q.f + (5 if misura else 0):
			q.stato = 0
			if misura: q.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; var r: RID = q.vp.get_viewport_rid(); costi.append([RenderingServer.viewport_get_measured_render_time_cpu(r), RenderingServer.viewport_get_measured_render_time_gpu(r), q.liv])
		if q.stato == 1 and ora > q.f:
			var A: Dictionary = _anello[q.liv]
			if not Rect2i(A.c, Vector2i(N, N)).has_point(q.t): q.stato = 0; continue
			var a := Vector2(posmod(q.t.x, N), posmod(q.t.y, N)) * tile
			if _rd: _rd.texture_copy(RenderingServer.texture_get_rd_texture(q.vp.get_texture().get_rid()), A.tex[0], Vector3.ZERO, Vector3(a.x, a.y, 0), Vector3(tile, tile, 1), 0, 0, 0, 0)
			elif not libero[q.liv]: RenderingServer.canvas_item_clear(A.it); libero[q.liv] = true
			if not _rd: RenderingServer.canvas_item_add_texture_rect(A.it, Rect2(a, Vector2(tile, tile)), q.vp.get_texture().get_rid()); A.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			A.slot[_slot(q.t)] = q.t; q.stato = 2; q.f = ora; dipinte += 1; cambiato = true
	# 2. la finestra segue il centro (si sposta quando è fuori di 3/4 di piastrella: niente avanti e indietro sul confine)
	for liv in 2:
		var A: Dictionary = _anello[liv]
		var c: Vector2 = centro / PASSO[liv] - Vector2(N, N) / 2.0; var d := c - Vector2(A.c)
		if absf(d.x) > 0.75 or absf(d.y) > 0.75:
			var nc: Vector2i = A.c
			if absf(d.x) > 0.75: nc.x = roundi(c.x)
			if absf(d.y) > 0.75: nc.y = roundi(c.y)
			A.c = nc; A.pronto = false; cambiato = true
	if cambiato:
		for k in _sporche.keys():
			if not Rect2i(_anello[k.x].c, Vector2i(N, N)).has_point(Vector2i(k.y, k.z)): _sporche.erase(k)
		for A in _anello: A.valido = _valido(A)
		_scrivi()
	# 3. quello che va dipinto sotto (blocchi 2D, decorazioni, porte): a pezzi, prima il vicino
	var fine := Time.get_ticks_usec() + (BUDGET if _anello[0].valido.has_area() and not G.fretta() or piano else BUDGET_SALTO)
	for liv in 2:
		var A: Dictionary = _anello[liv]
		if not A.pronto and Time.get_ticks_usec() < fine:
			var tp := Time.get_ticks_usec(); A.pronto = G.prepara_suolo(finestra_px(liv), fine); G.ev_t("suolo preparato", tp)
	# 4. piastrelle nuove: 1 per fotogramma; tutte e 8 se attorno al centro manca qualcosa (partenza, viaggi)
	var manca := [_mancanti(0, centro), _mancanti(1, centro)]
	var t0 := Vector2i((centro / PASSO[0]).floor()); var t1 := Vector2i((centro / PASSO[1]).floor())
	var dentro := func(r: Rect2i, t: Vector2i) -> bool: return r.size.x > 2 and r.size.y > 2 and r.grow(-1).has_point(t)
	var salto: bool = not dentro.call(_anello[0].valido, t0) or not dentro.call(_anello[1].valido, t1)
	var n := 1 if piano else QUADRETTI if salto or G.fretta() else 1
	var giri: Array = [1, 0] if not (_anello[1].valido as Rect2i).has_point(t1) else [0, 1]
	for q in _q:
		if n <= 0: break
		if q.stato != 0: continue
		var scelta = null
		for liv: int in giri:
			if _anello[liv].pronto and manca[liv].size(): scelta = Vector3i(liv, manca[liv][0].x, manca[liv][0].y); manca[liv].pop_front(); break
		if scelta == null:
			for k in _sporche:
				if _anello[k.x].pronto: scelta = k; break
		if scelta == null: break
		_sporche.erase(scelta)
		q.liv = scelta.x; q.t = Vector2i(scelta.y, scelta.z); q.stato = 1; q.f = ora; n -= 1; G.ev("piastrella del suolo")
		var s: float = tile / PASSO[q.liv]
		q.vp.canvas_transform = Transform2D(Vector2(s, 0), Vector2(0, s), -Vector2(q.t) * float(tile))
		q.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if misura else SubViewport.UPDATE_ONCE  # Godot misura solo chi disegna di seguito
	return not salto and manca[0].is_empty() and manca[1].is_empty()
## piastrelle della finestra non ancora dipinte né in lavorazione, la più vicina al centro per prima
func _mancanti(liv: int, centro: Vector2) -> Array:
	var A: Dictionary = _anello[liv]
	if A.valido.size == Vector2i(N, N): return []
	var in_corso := {}
	for q in _q:
		if q.stato == 1 and q.liv == liv: in_corso[q.t] = true
	var out: Array = []
	for y in N:
		for x in N:
			var t: Vector2i = A.c + Vector2i(x, y)
			if A.slot[_slot(t)] != t and not in_corso.has(t): out.append(t)
	var m: Vector2 = centro / PASSO[liv] - Vector2(.5, .5)
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return m.distance_squared_to(a) < m.distance_squared_to(b))
	return out
## il rettangolo più grande attorno al centro della finestra fatto solo di piastrelle dipinte (lo shader usa solo quello)
func _valido(A: Dictionary) -> Rect2i:
	var ok := func(r: Rect2i) -> bool:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if A.slot[_slot(Vector2i(x, y))] != Vector2i(x, y): return false
		return true
	var w := Rect2i(A.c, Vector2i(N, N)); var r := Rect2i(A.c + Vector2i(N / 2 - 1, N / 2 - 1), Vector2i(2, 2))
	if not ok.call(r): return Rect2i()
	var cresce := true
	while cresce:
		cresce = false
		for lato in 4:
			var g := r.grow_side(lato, 1)
			if w.encloses(g) and ok.call(g): r = g; cresce = true
	return r
func _scrivi() -> void:
	for liv in 2:
		var v: Rect2i = _anello[liv].valido; var m: float = PASSO[liv] / 10.0
		var a := Vector2(v.position) * m - origine; var b := Vector2(v.end) * m - origine
		_p("anello%d_rett" % liv, Vector4(a.x, a.y, b.x, b.y) if v.has_area() else Vector4(1e6, 1e6, 1e6, 1e6))

## il velo con quello che si muove: `lim` = riquadro disegnato in questo fotogramma (px, vuoto = niente), `vis` = quello che si vede
func velo(lim: Rect2, vis: Rect2) -> void:
	var r := lim.grow(6.0).intersection(vis) if lim.has_area() else Rect2()
	var on := r.has_area()
	if on != sopra_on:
		sopra_on = on; sopra.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
		_p("sopra_on", 1.0 if on else 0.0)
	if not on: return
	var lato := 80.0  # scatti di 1,25: la risoluzione non cambia di continuo mentre qualcuno cammina
	while lato < maxf(r.size.x, r.size.y): lato *= 1.25
	var s := 1024.0 / lato
	var p := ((r.get_center() - Vector2(lato, lato) / 2) * s).round() / s
	sopra.canvas_transform = Transform2D(Vector2(s, 0), Vector2(0, s), -p * s)
	var a := p / 10.0 - origine
	_p("sopra_rett", Vector4(a.x, a.y, lato / 10.0, lato / 10.0))
## viewport disegnati nell'ultimo fotogramma (per la prova prestazioni)
func attivi() -> Array:
	var ora := Engine.get_frames_drawn(); var out: Array = []
	if sopra_on: out.append(sopra.get_viewport_rid())
	for q in _q: if q.stato == 1 and q.f >= ora - 1: out.append(q.vp.get_viewport_rid())
	return out
