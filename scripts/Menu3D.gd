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
const SCALA := 0.5  # risoluzione del 3D rispetto allo schermo (G0.13: 0,5 e niente MSAA, per gli alberi e il terreno più fitto)
# G0.13
const R_PAESE := 700.0  # griglia a 20 m e alberi del gioco entro questa distanza; più in là alberi radi e semplici
const R_ALBERI := 4500.0
const R_ALB_VICINI := 500.0  # alberi del gioco (G.alberi_cella) entro questa distanza dal paese
const TX := 30400.0  # il paese da inquadrare (tra piazza Garibaldi e la Cattedrale), m del gioco
const TY := 25250.0
const R_TEX := 2400.0  # texture nitida del paese: quadrato di 4,8 km a 2,3 m per pixel (0.13.1: prima 3 km, il primo piano restava fuori)
## tre inquadrature al tramonto (G0.13, foto in docs/prova13/menu/): r distanza dal paese, h quota sopra il paese
## ([verticale, orizzontale]), giro secondi per un giro (0 = arco avanti e indietro di `arco` radianti in `periodo`
## secondi attorno all'angolo `az`). L'altezza vera non scende mai sotto la tabella `_minimo` (colline e alberi).
const INQ := [
	{n = "orbita bassa", r = [1650.0, 1900.0], h = [330.0, 230.0], giro = 260.0},
	{n = "da est", r = [1500.0, 1700.0], h = [300.0, 210.0], giro = 0.0, az = 0.2, arco = 0.5, periodo = 150.0},
	{n = "alta lenta", r = [1800.0, 2100.0], h = [650.0, 480.0], giro = 220.0},
]
static var inq := 1  # quella scelta; --inq=N in DebugShot

var vp: SubViewport
var cam: Camera3D
var sole: DirectionalLight3D
var env: Environment
var cielo: ProceduralSkyMaterial
var mat_terra: ShaderMaterial
var pronto := false
var _id := -1
var _dati := {}
var _t := 0.0
var _tex_mappa := false
var q0 := 0.0  # quota del centro
var tex_mappa: Texture2D  # la mappa piccola con le mipmap (la usa anche Citta3D fuori dal riquadro)
var _hT := 0.0  # altezza del paese inquadrato
var _minimo := {}  # [inquadratura, verticale] -> PackedFloat32Array di 360 altezze minime della camera
var usato := -100  # ultimo fotogramma in cui il menu l'ha disegnato

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--inq="): inq = clampi(int(a.substr(6)), 0, INQ.size() - 1)
		if a.begins_with("--menut="): _t = float(a.substr(8))  # DebugShot: secondi di volo già passati
		if a.begins_with("--menutele="): _tele = float(a.substr(11))
	_id = WorkerThreadPool.add_task(_calcola, G.fretta(), "menu3d")

func _process(dt: float) -> void:
	if _id >= 0:
		if not WorkerThreadPool.is_task_completed(_id): return
		WorkerThreadPool.wait_for_task_completion(_id); _id = -1
		var t0 := Time.get_ticks_usec(); _costruisci(); print("Menu3D: calcolo nel thread %d ms · scena %.1f ms" % [_ms_thread, (Time.get_ticks_usec() - t0) / 1000.0])
	if not pronto: return
	attivo(Engine.get_process_frames() - usato < 3)  # il menu l'ha chiesto in questi fotogrammi
	if not _tex_mappa and G.map_img(): _metti_mappa()
	_mappa_pronta()
	_paese_pronto()
	_t += dt
	_vola()
	if _misura and vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS:  # DebugShot: tempo della GPU per il 3D
		_nf += 1
		if _nf == 30: RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
		if _nf > 40: _gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
		if _nf == 160: print("Menu3D: GPU %.2f ms per fotogramma a %s · inquadratura %d (%s)" % [_gpu / 120.0, vp.size, inq, INQ[inq].n])
var _misura: bool = Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--shot"))
var _nf := 0
var _tele := 1.0  # DebugShot --menutele=N: teleobiettivo (prove)
var _msaa := "--menu-msaa" in OS.get_cmdline_user_args()  # prova: con l'MSAA 2× (+0,8 ms sul PC in orizzontale)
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
		cam.fov = (58.0 if s.y > s.x else 40.0) / _tele

# ------------------------------------------------------------------ nel thread: solo array
func _h(xm: float, ym: float) -> float: return (G.quota(xm * G.PXM, ym * G.PXM) - q0) * EXAG

static func _passi(da: float, a: float, c: float) -> PackedFloat32Array:
	# ascisse della griglia: fitte vicino a c, più rade lontano (LOD delle colline)
	var o := PackedFloat32Array()
	var v := da
	while v < a:
		o.append(v)
		var d := absf(v - c)
		v += 20.0 if d < R_PAESE else (40.0 if d < R_FINE else (160.0 if d < R_MEDIO else 640.0))
	o.append(a)
	return o

var _ms_thread := 0
func _calcola() -> void:
	var t0 := Time.get_ticks_msec()
	var pr = Pronti.leggi("menu")
	if pr: q0 = pr.q0; _hT = pr.hT; _minimo = pr.minimo; _dati = pr.dati; _ms_thread = Time.get_ticks_msec() - t0; return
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
			UV[k] = Vector2(x / WXm, y / WYm)
	for j in ny:  # G0.13: normali dai vicini della griglia (prima quattro quote in più per vertice: metà del tempo)
		for i in nx:
			var i0 := maxi(i - 1, 0); var i1 := mini(i + 1, nx - 1); var j0 := maxi(j - 1, 0); var j1 := mini(j + 1, ny - 1)
			var dx := (V[j * nx + i1].y - V[j * nx + i0].y) / (xs[i1] - xs[i0]); var dz := (V[j1 * nx + i].y - V[j0 * nx + i].y) / (ys[j1] - ys[j0])
			N[j * nx + i] = Vector3(-dx, 1.0, -dz).normalized()
	_dati.terra = []  # 0.13.3: a quadri di 48x48 caselle: quelli fuori vista non si disegnano
	for j0 in range(0, ny - 1, 48):
		for i0 in range(0, nx - 1, 48):
			var li := mini(48, nx - 1 - i0) + 1; var lj := mini(48, ny - 1 - j0) + 1
			var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var I := PackedInt32Array()
			for j in lj:
				var k := (j0 + j) * nx + i0
				v.append_array(V.slice(k, k + li)); n.append_array(N.slice(k, k + li)); uv.append_array(UV.slice(k, k + li))
				if j == lj - 1: continue
				for i in li - 1:
					var a := j * li + i
					I.append_array([a, a + 1, a + li, a + 1, a + li + 1, a + li])
			_dati.terra.append([v, n, uv, I])
	var t1 := Time.get_ticks_msec()
	_dati.edifici = _edifici()
	var t2 := Time.get_ticks_msec()
	var al := _alberi()
	_dati.alberi = [[0, _buffer_alberi(al[0])]]
	var sett := {}  # 0.13.3: i lontani a settori di 900 m; oltre 1,5 km dalla camera (che sta a est) la chioma è una piramide
	for i in range(0, al[1].size(), 5):
		var k := Vector2i(floori(al[1][i] / 900.0), floori(al[1][i + 2] / 900.0))
		if not sett.has(k): sett[k] = PackedFloat32Array()
		sett[k].append_array(al[1].slice(i, i + 5))
	for k: Vector2i in sett:
		var d := (Vector2(k) + Vector2(0.5, 0.5)) * 900.0 - Vector2(TX - CX + 1600.0, TY - CY + 330.0)
		_dati.alberi.append([1 if d.length() < 1500.0 else 2, _buffer_alberi(sett[k])])
	var t3 := Time.get_ticks_msec()
	_hT = _h(TX, TY)
	for v in 2: _minimo[[inq, v == 1]] = _tabella(INQ[inq], v == 1)  # le altre inquadrature solo se servono (_vola)
	print("Menu3D: thread terreno %d ms, edifici %d, alberi %d, tabelle %d" % [t1 - t0, t2 - t1, t3 - t2, Time.get_ticks_msec() - t3])
	_ms_thread = Time.get_ticks_msec() - t0
	Pronti.scrivi("menu", {q0 = q0, hT = _hT, minimo = _minimo, dati = _dati})

## G0.13: altezza minima della camera per ogni grado attorno al paese: 70 m sopra il terreno nel raggio di 150 m
## e la vista libera fino al paese (25 m sopra colline e alberi), con il raggio che oscilla; poi ammorbidita.
func _tabella(q: Dictionary, vert: bool) -> PackedFloat32Array:
	var t := PackedFloat32Array(); t.resize(360)
	var r0: float = q.r[0 if vert else 1]
	for g in 360:
		var a := deg_to_rad(g); var d := Vector2(cos(a), sin(a)); var m := -1e9
		for rr in [r0 - 250.0, r0, r0 + 250.0]:
			var c: Vector2 = Vector2(TX, TY) + d * rr
			for o in [Vector2.ZERO, Vector2(150, 0), Vector2(-150, 0), Vector2(0, 150), Vector2(0, -150)]: m = maxf(m, _h(c.x + o.x, c.y + o.y) + 70.0)
			for k in range(1, 17):  # fino all'80% della strada, con il margine che cala verso il paese (si mira 20 m sopra)
				var sv := k / 20.0; var pz := c.lerp(Vector2(TX, TY), sv)
				m = maxf(m, (_h(pz.x, pz.y) + 25.0 * (1.0 - sv) - (_hT + 20.0) * sv) / (1.0 - sv))
		t[g] = m
	var u := PackedFloat32Array(); u.resize(360)
	for g in 360:  # massimo su ±12° e media su ±6°: niente scatti
		var mm := -1e9
		for k in range(-12, 13): mm = maxf(mm, t[(g + k + 360) % 360])
		u[g] = mm
	for g in 360:
		var sm := 0.0
		for k in range(-6, 7): sm += u[(g + k + 360) % 360]
		t[g] = sm / 13.0
	return t

## buffer della MultiMesh (12 numeri di trasformazione e 4 di colore per albero), fatto nel thread
func _buffer_alberi(l: PackedFloat32Array) -> PackedFloat32Array:
	var b := PackedFloat32Array(); b.resize(l.size() / 5 * 16)
	# 0.13.1: più scuri del prato (da lassù si leggono come macchie), siepi basse
	var col := [Color("#1f3a1b"), Color("#33502a"), Color("#3f6128"), Color("#2a4422")]
	var olivo := Color("#55603f"); var acido := Color("#4c6a1e"); var leccio := Color("#26401c"); var giallo := Color("#6a6424")
	for i in l.size() / 5:
		var k := i * 5; var r := l[k + 3]; var h := r * (1.0 + 0.3 * G.h2(l[k], l[k + 2]))
		if l[k + 4] > 1.2: h = r * 0.75
		var bs := Basis.from_scale(Vector3(r, h, r)).rotated(Vector3.UP, l[k] * 1.7); var o := Vector3(l[k], l[k + 1] - 1.0, l[k + 2])
		var c: Color = col[int(l[k + 4] * 2)]
		# 0.13.2: specie come nel gioco: sparsi in paese verde acido o leccio, in campagna olivo, qualche giallo secco; boschi leccio o sughera
		var hs := G.h2(l[k] + 3.0, l[k + 2] + 9.0)
		if l[k + 4] == 1.0: c = (acido if hs < 0.5 else leccio) if Vector2(l[k] + CX - TX, l[k + 2] + CY - TY).length() < 900.0 else (olivo if hs < 0.8 else leccio)
		elif l[k + 4] == 0.0 and hs > 0.6: c = c.lerp(Color("#33461f"), 0.6)
		if l[k + 4] < 1.2 and G.h2(l[k + 2] + 7.0, l[k]) < 0.05: c = giallo
		c = c.lightened(0.14 * G.h2(l[k + 2], l[k]))
		var j := i * 16
		b[j] = bs.x.x; b[j + 1] = bs.y.x; b[j + 2] = bs.z.x; b[j + 3] = o.x
		b[j + 4] = bs.x.y; b[j + 5] = bs.y.y; b[j + 6] = bs.z.y; b[j + 7] = o.y
		b[j + 8] = bs.x.z; b[j + 9] = bs.y.z; b[j + 10] = bs.z.z; b[j + 11] = o.z
		b[j + 12] = c.r; b[j + 13] = c.g; b[j + 14] = c.b; b[j + 15] = c.a
	return b

## G0.13: alberi come nel gioco (G.alberi_cella) vicino al paese; più in là uno ogni 30 m nei boschi e nella macchia.
## [x, y, z, raggio, tipo] per albero (tipo 0 bosco, 0,5 macchia, 1 sparso); i vicini a parte (mesh più fine)
func _alberi() -> Array:
	var vic := PackedFloat32Array(); var lon := PackedFloat32Array()
	var cs: float = G.CS
	var c0 := Vector2(TX, TY) * G.PXM
	for cy in range(floori((c0.y - R_ALB_VICINI * G.PXM) / cs), floori((c0.y + R_ALB_VICINI * G.PXM) / cs) + 1):
		for cx in range(floori((c0.x - R_ALB_VICINI * G.PXM) / cs), floori((c0.x + R_ALB_VICINI * G.PXM) / cs) + 1):
			if cx < 0 or cy < 0: continue
			var l: PackedFloat32Array = G.alberi_cella(G.gi(cx, cy), cx, cy)
			for i in range(0, l.size(), 4):
				var x := l[i] / G.PXM; var y := l[i + 1] / G.PXM
				if Vector2(x - TX, y - TY).length() > R_ALB_VICINI: continue
				var tipo := l[i + 3]
				if tipo == 0 and G.h2(x, y) < 0.55: continue  # nei boschi uno su due: da lassù basta e la GPU ringrazia
				vic.append_array([x - CX, _h(x, y), y - CY, l[i + 2] / G.PXM, 0.0 if tipo == 0 else (0.5 if tipo == 1 else 1.0)])
	# 0.13.1: boschi fitti (passo 30 m, chiome larghe 7-11 m), macchia, alberi sparsi nei campi; siepi lungo le strade di campagna
	var passo := 30.0
	var y := TY - R_ALBERI
	while y < TY + R_ALBERI:
		var x := TX - R_ALBERI
		while x < TX + R_ALBERI:
			var jx := x + G.h2(x, y + 7) * passo; var jy := y + G.h2(y, x + 3) * passo
			var d := Vector2(jx - TX, jy - TY).length()
			if d > R_ALB_VICINI and d < R_ALBERI:
				var px := jx * G.PXM; var py := jy * G.PXM
				var fv: float = G.forest_v(px, py); var hh := G.h2(jx, jy)
				# da 1,5 km un albero vero è largo 3-5 pixel: qui ogni albero è un gruppo (chiome che si toccano nei boschi)
				if fv > 0.5: lon.append_array([jx - CX, _h(jx, jy), jy - CY, 11.0 + 5.0 * G.h2(jy, jx), 0.0])
				elif G.veg_c(px, py) == 2 and hh < 0.45: lon.append_array([jx - CX, _h(jx, jy), jy - CY, 8.0 + 4.0 * G.h2(jy, jx), 0.5])
				elif hh < 0.35 and d < 3000.0 and not G.paved_at(px, py) and not G.solid_at(px, py): lon.append_array([jx - CX, _h(jx, jy), jy - CY, 8.0 + 4.0 * G.h2(jy, jx), 1.0])
			x += passo
		y += passo
	var visti := {}
	for c in G.grid.values():
		for f in c:
			if f.L != 2 or visti.has(f.id) or f.pr >= 5: continue  # strade minori e sterrate
			visti[f.id] = true
			var pv: PackedVector2Array = f.pv if not f.pv.is_empty() else G.to_v2(f.p)
			for i in pv.size() - 1:
				var a := pv[i] / G.PXM; var b := pv[i + 1] / G.PXM; var L := a.distance_to(b)
				if L < 1.0: continue
				var n: Vector2 = (b - a).orthogonal() / L * (f.w / G.PXM / 2 + 3.0) * (1.0 if G.h2(a.x, a.y) < 0.5 else -1.0)
				var s := 0.0
				while s < L:
					var p: Vector2 = a.lerp(b, s / L) + n; s += 7.0
					var dd := Vector2(p.x - TX, p.y - TY).length()
					if dd < 700.0 or dd > 3500.0 or G.h2(floorf(p.x / 60.0), floorf(p.y / 60.0)) < 0.25: continue  # a tratti di 60 m, fuori dal paese
					if G.solid_at(p.x * G.PXM, p.y * G.PXM) or G.forest_v(p.x * G.PXM, p.y * G.PXM) > 0.5: continue
					lon.append_array([p.x - CX, _h(p.x, p.y), p.y - CY, 4.5 + 1.5 * G.h2(p.y, p.x), 1.5])
	return [vic, lon]


## edifici: pareti chiare e tetti con i colori del gioco. OpenStreetMap a Ozieri non ha le altezze: 2–4 piani,
## sempre gli stessi per ogni edificio (hash dell'indice); le chiese (k = 1) più alte. Tetto a padiglione se rettangolare.
func _edifici() -> Array:
	var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray()
	var muro := Color("#e4d6bb"); var muro_om := Color("#b9a98e")
	var catt = _cattedrale()
	print("Menu3D: Cattedrale %s" % ("trovata, edificio %d" % catt.id if catt else "non trovata"))
	for f in G.BLDS:
		var cxm: float = f.cx / G.PXM; var cym: float = f.cy / G.PXM
		if Vector2(cxm - CX, cym - CY).length() > R_EDIFICI: continue
		var pts := PackedVector2Array()
		for v: Vector2 in f.pv: pts.append(v / G.PXM - Vector2(CX, CY))
		if pts.size() < 3: continue
		var base := _h(cxm, cym) - 1.0
		var piani := 2 + int(G.h2(f.asp, 3) * 3)
		var hh := (14.0 + 6 * G.h2(f.asp, 5)) if f.k == 1 else piani * 3.1
		if f == catt: hh = 24.0; _campanile(f, base, V, N, C)  # G0.13: la Cattedrale si deve notare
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

## G0.13: l'edificio della Cattedrale (dove sta la sua etichetta, o la chiesa più vicina entro 60 m)
func _cattedrale():
	var p := Vector2.ZERO
	for l in G.LBL:
		if String(l.t).begins_with("Cattedrale"): p = Vector2(l.x, l.y); break
	if p == Vector2.ZERO: return null
	var best = null; var bd := 600.0
	for f in G.BLDS:
		if absf(f.cx - p.x) > 1500 or absf(f.cy - p.y) > 1500: continue
		if f.bb[0] < p.x and p.x < f.bb[2] and f.bb[1] < p.y and p.y < f.bb[3] and G.pip_f(f, p.x, p.y): return f
		var d := Vector2(f.cx - p.x, f.cy - p.y).length()
		if f.k == 1 and d < bd: bd = d; best = f
	return best
## campanile quadrato di 8 m, alto 40 (più la cuspide), accanto a un capo del lato lungo, con la cuspide
func _campanile(f, base: float, V: PackedVector3Array, N: PackedVector3Array, C: PackedColorArray) -> void:
	var ux := Vector2(cos(f.ang), sin(f.ang)); var uy := Vector2(-ux.y, ux.x)
	var hl: float = maxf(f.hl / G.PXM, 6.0); var hw: float = maxf(f.hw / G.PXM, 6.0)
	var c := Vector2(f.cx, f.cy) / G.PXM - Vector2(CX, CY) + ux * (hl - 4.0) + uy * (hw + 4.0)
	var top := base + 40.0; var muro := Color("#efe3c8")
	var k := [c + (ux + uy) * 4, c + (ux - uy) * 4, c + (-ux - uy) * 4, c + (-ux + uy) * 4]
	for i in 4:
		var a: Vector2 = k[i]; var b: Vector2 = k[(i + 1) % 4]; var n := Vector3((a + b).x / 2 - c.x, 0, (a + b).y / 2 - c.y).normalized()
		var cm := muro.darkened(.12 * (i % 2))
		for q in [Vector3(a.x, base, a.y), Vector3(b.x, base, b.y), Vector3(b.x, top, b.y), Vector3(a.x, base, a.y), Vector3(b.x, top, b.y), Vector3(a.x, top, a.y)]: V.append(q); N.append(n); C.append(cm)
		var tri := [Vector3(a.x, top, a.y), Vector3(b.x, top, b.y), Vector3(c.x, top + 9.0, c.y)]
		var nn: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
		if nn.y < 0: tri = [tri[0], tri[2], tri[1]]; nn = -nn
		for q in tri: V.append(q); N.append(nn); C.append(Color("#b86a45"))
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
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; vp.msaa_3d = Viewport.MSAA_2X if _msaa else Viewport.MSAA_DISABLED
	add_child(vp)
	mat_terra = ShaderMaterial.new(); mat_terra.shader = load("res://shaders/menu_terra.gdshader")
	mat_terra.set_shader_parameter("paese_rect", Vector4(TX - R_TEX - CX, TY - R_TEX - CY, 2 * R_TEX, 2 * R_TEX))
	mat_terra.set_shader_parameter("grana", preload("res://assets/terreno/erba.png"))  # 0.13.1: grana del prato vicino alla camera
	for q: Array in _dati.terra:
		var a := []; a.resize(Mesh.ARRAY_MAX); var m := ArrayMesh.new(); var mi := MeshInstance3D.new()
		a[Mesh.ARRAY_VERTEX] = q[0]; a[Mesh.ARRAY_NORMAL] = q[1]; a[Mesh.ARRAY_TEX_UV] = q[2]; a[Mesh.ARRAY_INDEX] = q[3]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_material(0, mat_terra); mi.mesh = m; vp.add_child(mi)
	var e: Array = _dati.edifici
	var al: Array = _dati.alberi
	print("Menu3D: %d quadri di terreno · edifici %d triangoli · alberi in %d gruppi" % [_dati.terra.size(), (e[0] as PackedVector3Array).size() / 3, al.size()])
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
	await get_tree().process_frame
	for q: Array in al: _metti_alberi(q[1], q[0])

## 0.13.2: alberi in MultiMesh con chiome tonde a normali morbide (la luce del tramonto le fa leggere come palle) e scure
## sotto (colore del vertice). Vicini: tre ciuffi come gli alberi a carte del gioco (il tronco da qui è meno di un pixel); lontani: una palla per gruppo
func _metti_alberi(buf: PackedFloat32Array, liv: int) -> void:
	var n := buf.size() / 16
	if n == 0: return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if liv == 0:
		_palla(st, Vector3(0, 0.75, 0), Vector3(0.72, 0.62, 0.72), 5, 2)
		_palla(st, Vector3(0.38, 0.55, 0.2), Vector3(0.55, 0.48, 0.55), 5, 2)
		_palla(st, Vector3(-0.32, 0.5, -0.25), Vector3(0.55, 0.48, 0.55), 5, 2)
	else:
		_palla(st, Vector3(0, 0.55, 0), Vector3(1.0, 0.7, 1.0), 5, 2 if liv == 1 else 1)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = st.commit(); mm.instance_count = n
	mm.buffer = buf  # 12 numeri della trasformazione e 4 del colore (dati personalizzati, 0.13.1)
	var mat := ShaderMaterial.new(); mat.shader = preload("res://shaders/menu_albero.gdshader")
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vp.add_child(mi)
## mezza palla schiacciata con il fondo chiuso piatto: seg spicchi, anelli dal basso alla cima; normali della sfera
func _palla(st: SurfaceTool, c: Vector3, r: Vector3, seg: int, anelli: int) -> void:
	var P := func(g: int, i: int) -> Vector3:
		var t := PI * 0.5 * (1.0 - float(g) / anelli) + 0.25 * (1.0 - float(g) / anelli)  # da poco sotto l'equatore alla cima
		var a := TAU * (i + 0.5 * (g % 2)) / seg
		return Vector3(cos(a) * cos(t - 0.25), sin(t - 0.25), sin(a) * cos(t - 0.25))
	var V := func(d: Vector3) -> void:
		st.set_color(Color(0.62 + 0.38 * clampf(d.y * 0.8 + 0.3, 0, 1), 1, 0)); st.set_normal((d / r * r.x).normalized() if false else (d + Vector3(0, 0.2, 0)).normalized()); st.add_vertex(c + d * r)
	for g in anelli:
		for i in seg:
			var a: Vector3 = P.call(g, i); var b: Vector3 = P.call(g, i + 1); var cc: Vector3 = P.call(g + 1, i); var d: Vector3 = P.call(g + 1, i + 1)
			if g == 0: V.call(a); V.call(cc); V.call(d); continue  # la cima (0.13.3: qui metà dei triangoli era nulla)
			if g == anelli - 1: V.call(a); V.call(cc); V.call(b); continue
			V.call(a); V.call(d); V.call(b); V.call(a); V.call(cc); V.call(d)
func _luci() -> void:
	sole = DirectionalLight3D.new()
	# luce da in alto a sinistra dello schermo della mappa (nord-ovest), bassa e calda
	sole.rotation = Vector3(deg_to_rad(-18), deg_to_rad(-45), 0); sole.light_energy = 1.25  # G0.13: sole basso da ovest, tramonto
	vp.add_child(sole)
	env = Environment.new(); cielo = ProceduralSkyMaterial.new()
	var sky := Sky.new(); sky.sky_material = cielo; env.sky = sky; env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 0.95
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_density = 0.00011; env.fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	cam = Camera3D.new(); cam.far = 40000.0; cam.near = 5.0; vp.add_child(cam); cam.current = true
	pronto = true
	_vola()

func _metti_mappa() -> void:
	# la mappa piccola non ha mipmap: se ne fa una copia a metà risoluzione (32 m per pixel, dall'alto basta), nel thread
	_tex_mappa = true
	var img: Image = G.map_img().get_image()
	_mip = WorkerThreadPool.add_task(func() -> void:
		img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_BILINEAR); img.generate_mipmaps(); _img = img, false, "menu3d mipmap")
var _mip := -1
var _img: Image
func _mappa_pronta() -> void:
	if _mip < 0 or not WorkerThreadPool.is_task_completed(_mip): return
	WorkerThreadPool.wait_for_task_completion(_mip); _mip = -1
	var t0 := Time.get_ticks_usec()
	tex_mappa = ImageTexture.create_from_image(_img); _img = null
	mat_terra.set_shader_parameter("mappa", tex_mappa); mat_terra.set_shader_parameter("mappa_on", 1.0)
	print("Menu3D: texture della mappa %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	_metti_paese()

## G0.13: la mappa del paese più fine (3 km a 2,9 m per pixel): sopra la mappa piccola ingrandita aree, fiumi, strade
## e impronte degli edifici, con gli stessi colori; dipinta a pezzi da 4 ms, mipmap nel thread
const PAESE_PX := 2048
var _pa := -1
var _pimg: Image
func _metti_paese() -> void:
	_pa = WorkerThreadPool.add_task(func() -> void: _pimg = Pronti.immagine("paese"), false, "menu3d paese")
func _dipingi_paese() -> void:
	var t0 := Time.get_ticks_msec()
	var tl := Tela.nuova(self, PAESE_PX, PAESE_PX, false); tl.msaa_2d = Viewport.MSAA_4X
	var m := tl.ctx
	RenderingServer.canvas_item_clear(tl._item); m.reset()
	var k := PAESE_PX / (2 * R_TEX * G.PXM)  # pixel della tela per px del gioco
	var x0 := (TX - R_TEX) * G.PXM; var y0 := (TY - R_TEX) * G.PXM
	var src: Texture2D = G.map_img()
	m.draw_image(src, -x0 * k, -y0 * k, src.get_width() * k / G.MS, src.get_height() * k / G.MS)
	m.scale(k, k); m.translate(-x0, -y0); m.cap("round"); m.join("round")
	var x1 := x0 + 2 * R_TEX * G.PXM; var y1 := y0 + 2 * R_TEX * G.PXM
	var fs: Array = []; var seen := {}
	var lim := Time.get_ticks_usec() + 4000
	for c in G.grid.values():
		for f in c:
			if seen.has(f.id): continue
			seen[f.id] = true
			var b: Array = f.bb
			if b.size() == 4 and (b[2] < x0 or b[0] > x1 or b[3] < y0 or b[1] > y1): continue
			fs.append(f)
	var ar: Array = fs.filter(func(f) -> bool: return f.L == 0 and f.t != 2 and f.t != 3 and f.t != 10 and f.t != 12 and f.t != 9)
	ar.sort_custom(func(a, b) -> bool: return a.o < b.o)
	for f in ar:
		m.fill_style = G.AREA_COL[f.t]; m.fill_path(f.pv)
		if Time.get_ticks_usec() > lim: await get_tree().process_frame; lim = Time.get_ticks_usec() + 4000
	for f in fs:
		if f.L == 1 and f.t != 2: m.stroke_style = "#4a86ad"; m.line_width = 60.0 if f.t == 1 else 30.0; m.stroke_path(f.pv, false)
	var ro: Array = fs.filter(func(f) -> bool: return f.L == 2)
	ro.sort_custom(func(a, b) -> bool: return a.pr < b.pr)
	for f in ro:
		if f.pv.is_empty(): f.pv = G.to_v2(f.p)
		# 0.13.2: larghezza vera (almeno un pixel e mezzo) col bordo scuro di mezzo pixel per lato: più nitide da lontano
		var lw := maxf(f.w, 1.5 / k)
		m.stroke_style = "#6e6a5c"; m.line_width = lw + 1.0 / k; m.stroke_path(f.pv, false)
		m.stroke_style = "#f4e2a6" if f.pr >= 5 else ("#c3a574" if f.pr == 1 else ("#cbbf9f" if f.pr == 0 else "#e4e0d4"))
		m.line_width = lw; m.stroke_path(f.pv, false)
		if Time.get_ticks_usec() > lim: await get_tree().process_frame; lim = Time.get_ticks_usec() + 4000
	m.fill_style = "#8e5a45"
	for f in G.BLDS:
		if f.cx < x0 or f.cx > x1 or f.cy < y0 or f.cy > y1: continue
		m.fill_path(f.pv)
		if Time.get_ticks_usec() > lim: await get_tree().process_frame; lim = Time.get_ticks_usec() + 4000
	m.flush(); tl.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img: Image = tl.get_texture().get_image(); tl.queue_free()
	if img == null: return
	print("Menu3D: mappa del paese dipinta in %d ms" % (Time.get_ticks_msec() - t0))
	_pa = WorkerThreadPool.add_task(func() -> void: Pronti.scrivi_immagine("paese", img); img.generate_mipmaps(); _pimg = img, false, "menu3d paese")
func _paese_pronto() -> void:
	if _pa < 0 or not WorkerThreadPool.is_task_completed(_pa): return
	WorkerThreadPool.wait_for_task_completion(_pa); _pa = -1
	if _pimg == null: _dipingi_paese(); return  # non è nel deposito
	mat_terra.set_shader_parameter("paese", ImageTexture.create_from_image(_pimg)); mat_terra.set_shader_parameter("paese_on", 1.0); _pimg = null

## palette del ciclo: tramonto, oro del pomeriggio, sera viola (come i toni dello sfondo dipinto)
const TONI := [
	{su = "#3b2a4a", oriz = "#f0965a", luce = "#ffb070", nebbia = "#d98a62"},
	{su = "#5a3f5e", oriz = "#f6b26b", luce = "#ffc98a", nebbia = "#e0a070"},  # G0.13: oro del tramonto (prima azzurro di giorno)
	{su = "#24203e", oriz = "#b06a7a", luce = "#e8a0a0", nebbia = "#8a5a6e"},
]
## G0.13: inquadratura INQ[inq]; il paese sta in un punto fisso dello schermo: in verticale tra stemma e pulsanti,
## in orizzontale a sinistra del pannello (che sta al centro). L'altezza non scende sotto la tabella _minimo.
func _vola() -> void:
	var vert := vp.size.y > vp.size.x
	var q: Dictionary = INQ[inq]; var vi := 0 if vert else 1
	var a: float = (_t * TAU / q.giro + 2.2) if q.giro > 0 else (q.az + q.arco * sin(_t * TAU / q.periodo))
	var r: float = q.r[vi] + 120.0 * sin(_t * .05)
	var T := Vector3(TX - CX, _hT, TY - CY)
	var gd := fposmod(rad_to_deg(a), 360.0); var g0 := int(gd) % 360
	if not _minimo.has([inq, vert]): _minimo[[inq, vert]] = _tabella(q, vert)  # inquadratura cambiata a mano
	var tab: PackedFloat32Array = _minimo[[inq, vert]]
	var hmin := lerpf(tab[g0], tab[(g0 + 1) % 360], gd - floorf(gd))
	var y := maxf(_hT + q.h[vi] + 25.0 * sin(_t * .07), hmin)
	cam.position = Vector3(T.x + cos(a) * r, y, T.z + sin(a) * r)
	cam.look_at(T, Vector3.UP)
	var w := float(vp.size.x); var hh := float(vp.size.y); var th: float; var tv: float
	if cam.keep_aspect == Camera3D.KEEP_WIDTH: th = tan(deg_to_rad(cam.fov / 2)); tv = th * hh / w
	else: tv = tan(deg_to_rad(cam.fov / 2)); th = tv * w / hh
	var nx := 0.0 if vert else -0.58; var ny := 0.08 if vert else -0.1  # dove va il paese (coordinate dello schermo da -1 a 1)
	cam.rotate_object_local(Vector3.UP, atan(nx * th)); cam.rotate_object_local(Vector3.RIGHT, -atan(ny * tv))
	# ciclo lento dei colori: 3 toni in 90 s
	var c := fmod(_t / 30.0, 3.0); var i := int(c); var f := smoothstep(0.0, 1.0, c - i)
	var A: Dictionary = TONI[i]; var B: Dictionary = TONI[(i + 1) % 3]
	var mix := func(k: String) -> Color: return Color(A[k]).lerp(Color(B[k]), f)
	cielo.sky_top_color = mix.call("su"); cielo.sky_horizon_color = mix.call("oriz"); cielo.ground_horizon_color = mix.call("oriz"); cielo.ground_bottom_color = mix.call("nebbia")
	sole.light_color = mix.call("luce"); env.fog_light_color = mix.call("nebbia")
