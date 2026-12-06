extends Node
## Sfondo del menu in 3D (G0.7): la conca di Ozieri dalle quote vere (data/quote.bin), con sopra la mappa del gioco
## (la stessa tela della minimappa) e gli edifici estrusi. Un volo lento intorno al paese, foschia, luce calda da in alto
## a sinistra e un ciclo lento di colori. Si disegna in un SubViewport che l'HUD mette a tutto schermo.
## Le mesh si calcolano in un thread appena la mappa è letta (mentre girano schermata iniziale e intro).

const CX := 30250.0  # centro del volo, in metri del gioco (tra piazza Garibaldi e la Cattedrale)
const CY := 25200.0
const EXAG := 1.25  # quote un po' esagerate: la V si legge meglio dall'alto
const R_FINE := 3000.0  # griglia del terreno a 40 m entro questa distanza, poi 160 m fino a R_MEDIO, poi 640 m
const R_MEDIO := 8000.0
const R_EDIFICI := 2300.0
const SCALA := 0.6  # risoluzione del 3D rispetto allo schermo
const GIRO := 160.0  # secondi per un giro

var vp: SubViewport
var cam: Camera3D
var sole: DirectionalLight3D
var env: Environment
var cielo: ProceduralSkyMaterial
var mat_terra: StandardMaterial3D
var pronto := false
var _id := -1
var _dati := {}
var _t := 0.0
var _tex_mappa := false
var q0 := 0.0  # quota del centro
var usato := -100  # ultimo fotogramma in cui il menu l'ha disegnato

func _ready() -> void:
	_id = WorkerThreadPool.add_task(_calcola, false, "menu3d")

func _process(dt: float) -> void:
	if _id >= 0:
		if not WorkerThreadPool.is_task_completed(_id): return
		WorkerThreadPool.wait_for_task_completion(_id); _id = -1
		var t0 := Time.get_ticks_usec(); _costruisci(); print("Menu3D: calcolo nel thread %d ms · scena %.1f ms" % [_ms_thread, (Time.get_ticks_usec() - t0) / 1000.0])
	if not pronto: return
	attivo(Engine.get_process_frames() - usato < 3)  # il menu l'ha chiesto in questi fotogrammi
	if not _tex_mappa and G.map_img(): _metti_mappa()
	_mappa_pronta()
	_t += dt
	_vola()
	if _misura and vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS:  # DebugShot: tempo della GPU per il 3D
		_nf += 1
		if _nf == 30: RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
		if _nf > 40: _gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
		if _nf == 160: print("Menu3D: GPU %.2f ms per fotogramma a %s" % [_gpu / 120.0, vp.size])
var _misura: bool = Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--shot"))
var _nf := 0
var _gpu := 0.0

## true se il menu lo sta mostrando (altrimenti il viewport non si aggiorna: niente lavoro per la GPU durante la partita)
func attivo(on: bool) -> void:
	if vp: vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED

func texture() -> Texture2D: return vp.get_texture() if pronto else null

func misura(px: Vector2) -> void:
	if not vp: return
	var s := Vector2i(maxi(64, int(px.x * SCALA)), maxi(64, int(px.y * SCALA)))
	if vp.size != s:
		vp.size = s
		# in verticale si tiene la larghezza: il paese resta tutto dentro
		cam.keep_aspect = Camera3D.KEEP_WIDTH if s.y > s.x else Camera3D.KEEP_HEIGHT
		cam.fov = 62.0 if s.y > s.x else 42.0

# ------------------------------------------------------------------ nel thread: solo array
func _h(xm: float, ym: float) -> float: return (G.quota(xm * G.PXM, ym * G.PXM) - q0) * EXAG

static func _passi(da: float, a: float, c: float) -> PackedFloat32Array:
	# ascisse della griglia: fitte vicino a c, più rade lontano (LOD delle colline)
	var o := PackedFloat32Array()
	var v := da
	while v < a:
		o.append(v)
		var d := absf(v - c)
		v += 40.0 if d < R_FINE else (160.0 if d < R_MEDIO else 640.0)
	o.append(a)
	return o

var _ms_thread := 0
func _calcola() -> void:
	var t0 := Time.get_ticks_msec()
	q0 = G.quota(CX * G.PXM, CY * G.PXM)
	var WXm: float = G.WX / G.PXM; var WYm: float = G.WY / G.PXM
	var xs := _passi(0.0, WXm, CX); var ys := _passi(0.0, WYm, CY)
	var nx := xs.size(); var ny := ys.size()
	var V := PackedVector3Array(); V.resize(nx * ny)
	var N := PackedVector3Array(); N.resize(nx * ny)
	var UV := PackedVector2Array(); UV.resize(nx * ny)
	for j in ny:
		for i in nx:
			var x := xs[i]; var y := ys[j]; var k := j * nx + i
			V[k] = Vector3(x - CX, _h(x, y), y - CY)
			var e := 20.0 if absf(x - CX) < R_FINE and absf(y - CY) < R_FINE else 80.0
			N[k] = Vector3(_h(x - e, y) - _h(x + e, y), 2 * e, _h(x, y - e) - _h(x, y + e)).normalized()
			UV[k] = Vector2(x / WXm, y / WYm)
	var I := PackedInt32Array(); I.resize((nx - 1) * (ny - 1) * 6)
	var p := 0
	for j in ny - 1:
		for i in nx - 1:
			var a := j * nx + i
			I[p] = a; I[p + 1] = a + 1; I[p + 2] = a + nx; I[p + 3] = a + 1; I[p + 4] = a + nx + 1; I[p + 5] = a + nx; p += 6
	_dati.terra = [V, N, UV, I]
	_dati.edifici = _edifici()
	_ms_thread = Time.get_ticks_msec() - t0

## edifici: pareti chiare e tetti con i colori del gioco. OpenStreetMap a Ozieri non ha le altezze: 2–4 piani,
## sempre gli stessi per ogni edificio (hash dell'indice); le chiese (k = 1) più alte. Tetto a padiglione se rettangolare.
func _edifici() -> Array:
	var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray()
	var muro := Color("#e4d6bb"); var muro_om := Color("#b9a98e")
	for f in G.BLDS:
		var cxm: float = f.cx / G.PXM; var cym: float = f.cy / G.PXM
		if Vector2(cxm - CX, cym - CY).length() > R_EDIFICI: continue
		var pts := PackedVector2Array()
		for v: Vector2 in f.pv: pts.append(v / G.PXM - Vector2(CX, CY))
		if pts.size() < 3: continue
		var base := _h(cxm, cym) - 1.0
		var piani := 2 + int(G.h2(f.id, 3) * 3)
		var hh := (14.0 + 6 * G.h2(f.id, 5)) if f.k == 1 else piani * 3.1
		var top := base + 1.0 + hh
		var tetto := Color(G.ROOFS[f.ri]) if f.ri < G.ROOFS.size() else Color("#c79a72")
		var cen := Vector2.ZERO
		for q in pts: cen += q
		cen /= pts.size()
		for i in pts.size():
			var a := pts[i]; var b := pts[(i + 1) % pts.size()]
			var d := (b - a); if d.length() < 0.05: continue
			var n := Vector3(d.y, 0, -d.x).normalized()  # verso fuori: si gira se punta al centro
			var mid := (a + b) / 2 - cen
			if n.x * mid.x + n.z * mid.y < 0: n = -n
			var c := muro.lerp(muro_om, clampf(.5 + .5 * n.dot(Vector3(.6, 0, .6)), 0, 1) * .6)
			var A := Vector3(a.x, base, a.y); var B := Vector3(b.x, base, b.y); var A2 := Vector3(a.x, top, a.y); var B2 := Vector3(b.x, top, b.y)
			for q in [A, B, B2, A, B2, A2]: V.append(q); N.append(n); C.append(c)
		if f.rect and f.hw > 0:
			_padiglione(f, top, tetto, V, N, C)
		else:
			var tri := Geometry2D.triangulate_polygon(pts)
			for k in tri.size() / 3:
				var t3 := [pts[tri[k * 3]], pts[tri[k * 3 + 1]], pts[tri[k * 3 + 2]]]
				var vv := [Vector3(t3[0].x, top, t3[0].y), Vector3(t3[1].x, top, t3[1].y), Vector3(t3[2].x, top, t3[2].y)]
				if (vv[1] - vv[0]).cross(vv[2] - vv[0]).y < 0: vv = [vv[0], vv[2], vv[1]]
				for q in vv: V.append(q); N.append(Vector3.UP); C.append(tetto)
	return [V, N, C]

## tetto a padiglione sul rettangolo orientato dell'edificio (come draw_roof: colmo lungo il lato lungo)
func _padiglione(f, top: float, col: Color, V: PackedVector3Array, N: PackedVector3Array, C: PackedColorArray) -> void:
	var hl: float = f.hl / G.PXM; var hw: float = f.hw / G.PXM
	var ux := Vector2(cos(f.ang), sin(f.ang)); var uy := Vector2(-ux.y, ux.x)
	var c0 := Vector2(f.cx, f.cy) / G.PXM - Vector2(CX, CY)
	var rl := maxf(0, hl - hw); var hr := minf(hw * 0.55, 4.5)
	var P := func(a: float, b: float, h: float) -> Vector3: var q: Vector2 = c0 + ux * a + uy * b; return Vector3(q.x, h, q.y)
	var k1: Vector3 = P.call(-hl, -hw, top); var k2: Vector3 = P.call(hl, -hw, top); var k3: Vector3 = P.call(hl, hw, top); var k4: Vector3 = P.call(-hl, hw, top)
	var r1: Vector3 = P.call(-rl, 0, top + hr); var r2: Vector3 = P.call(rl, 0, top + hr)
	for tri in [[k1, k2, r2], [k1, r2, r1], [k3, k4, r1], [k3, r1, r2], [k2, k3, r2], [k4, k1, r1]]:
		var n: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0])
		if n.length() < 1e-6: continue
		if n.y < 0: tri = [tri[0], tri[2], tri[1]]; n = -n
		n = n.normalized()
		var c := col.darkened(clampf(n.dot(Vector3(.5, 0, .5)), 0, 1) * .25)
		for q in tri: V.append(q); N.append(n); C.append(c)

# ------------------------------------------------------------------ nel thread principale: la scena
func _costruisci() -> void:
	vp = SubViewport.new(); vp.own_world_3d = true; vp.size = Vector2i(640, 360)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)
	var mi := MeshInstance3D.new(); var m := ArrayMesh.new()
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _dati.terra[0]; a[Mesh.ARRAY_NORMAL] = _dati.terra[1]; a[Mesh.ARRAY_TEX_UV] = _dati.terra[2]; a[Mesh.ARRAY_INDEX] = _dati.terra[3]
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mat_terra = StandardMaterial3D.new(); mat_terra.albedo_color = Color("#8f8c55"); mat_terra.roughness = 1.0; mat_terra.metallic_specular = 0.0; mat_terra.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.surface_set_material(0, mat_terra); mi.mesh = m; vp.add_child(mi)
	var e: Array = _dati.edifici
	print("Menu3D: terreno %d vertici, %d triangoli · edifici %d triangoli" % [(_dati.terra[0] as PackedVector3Array).size(), (_dati.terra[3] as PackedInt32Array).size() / 3, (e[0] as PackedVector3Array).size() / 3])
	_dati = {}
	_luci()
	await get_tree().process_frame  # gli edifici al fotogramma dopo: due salti piccoli invece di uno grande
	if (e[0] as PackedVector3Array).size():
		var mb := ArrayMesh.new(); var b := []; b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = e[0]; b[Mesh.ARRAY_NORMAL] = e[1]; b[Mesh.ARRAY_COLOR] = e[2]
		mb.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
		var mm := StandardMaterial3D.new(); mm.vertex_color_use_as_albedo = true; mm.cull_mode = BaseMaterial3D.CULL_DISABLED; mm.roughness = 1.0; mm.metallic_specular = 0.1
		mb.surface_set_material(0, mm)
		var mbi := MeshInstance3D.new(); mbi.mesh = mb; vp.add_child(mbi)
func _luci() -> void:
	sole = DirectionalLight3D.new()
	# luce da in alto a sinistra dello schermo della mappa (nord-ovest), bassa e calda
	sole.rotation = Vector3(deg_to_rad(-38), deg_to_rad(-135), 0); sole.light_energy = 1.15
	vp.add_child(sole)
	env = Environment.new(); cielo = ProceduralSkyMaterial.new()
	var sky := Sky.new(); sky.sky_material = cielo; env.sky = sky; env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 0.7
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_density = 0.00005; env.fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	cam = Camera3D.new(); cam.far = 40000.0; cam.near = 5.0; vp.add_child(cam); cam.current = true
	pronto = true
	_vola()

func _metti_mappa() -> void:
	# la tela della mappa piccola non ha mipmap: se ne fa una copia a metà risoluzione (32 m per pixel, dall'alto basta)
	_tex_mappa = true
	var src: Texture2D = G.map_img()
	_mezza = Tela.nuova(self, src.get_width() / 2, src.get_height() / 2, false); _mezza.msaa_2d = Viewport.MSAA_DISABLED
	_mezza.dipingi(func(x: Ctx) -> void: x.draw_image(src, 0, 0, _mezza.size.x, _mezza.size.y))
	await RenderingServer.frame_post_draw
	var t0 := Time.get_ticks_usec()
	var img: Image = _mezza.get_texture().get_image()
	_mezza.queue_free(); _mezza = null
	if img == null: return
	print("Menu3D: copia della mappa %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	_mip = WorkerThreadPool.add_task(func() -> void: img.generate_mipmaps(); _img = img, false, "menu3d mipmap")  # mipmap nel thread
var _mezza: Tela
var _mip := -1
var _img: Image
func _mappa_pronta() -> void:
	if _mip < 0 or not WorkerThreadPool.is_task_completed(_mip): return
	WorkerThreadPool.wait_for_task_completion(_mip); _mip = -1
	var t0 := Time.get_ticks_usec()
	mat_terra.albedo_color = Color.WHITE; mat_terra.albedo_texture = ImageTexture.create_from_image(_img); _img = null
	mat_terra.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	print("Menu3D: texture della mappa %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))

## palette del ciclo: tramonto, oro del pomeriggio, sera viola (come i toni dello sfondo dipinto)
const TONI := [
	{su = "#3b2a4a", oriz = "#f0965a", luce = "#ffb070", nebbia = "#d98a62"},
	{su = "#4a6a9a", oriz = "#f2c98a", luce = "#fff0c8", nebbia = "#e6c59a"},
	{su = "#24203e", oriz = "#b06a7a", luce = "#e8a0a0", nebbia = "#8a5a6e"},
]
func _vola() -> void:
	var a := _t * TAU / GIRO + 2.2
	var vert := vp.size.y > vp.size.x
	# in verticale più in alto e più vicino: si guarda giù nella conca e il paese sta tra lo stemma e i pulsanti
	var r := (1900.0 if vert else 2300.0) + 250.0 * sin(_t * .05)
	var p := Vector3(cos(a) * r, (1250.0 if vert else 560.0) + 70.0 * sin(_t * .07), sin(a) * r)
	cam.position = p
	# il paese non va dietro ai pulsanti: in orizzontale sta a sinistra del pannello, in verticale tra stemma e pannello
	var verso := Vector3(-p.x, 0, -p.z).normalized(); var lato := verso.cross(Vector3.UP)
	var bersaglio := Vector3(0, -30, 0)
	if not vert: bersaglio += lato * 1000.0
	cam.look_at(bersaglio, Vector3.UP)
	# ciclo lento dei colori: 3 toni in 90 s
	var c := fmod(_t / 30.0, 3.0); var i := int(c); var f := smoothstep(0.0, 1.0, c - i)
	var A: Dictionary = TONI[i]; var B: Dictionary = TONI[(i + 1) % 3]
	var mix := func(k: String) -> Color: return Color(A[k]).lerp(Color(B[k]), f)
	cielo.sky_top_color = mix.call("su"); cielo.sky_horizon_color = mix.call("oriz"); cielo.ground_horizon_color = mix.call("oriz"); cielo.ground_bottom_color = mix.call("nebbia")
	sole.light_color = mix.call("luce"); env.fog_light_color = mix.call("nebbia")
