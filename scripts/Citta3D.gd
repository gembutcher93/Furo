extends Node3D
## Prova della città in 3D (G0.8), accanto al gioco 2D che non cambia: Impostazioni → Grafica → "Città 3D (prova)".
## Il gioco gira identico; cambia solo come si vede il mondo:
## - il suolo è il 2D del gioco (strade, piazze, aiuole, fontane, persone, animali) disegnato in un SubViewport che
##   condivide il mondo 2D (`vista`) e appoggiato sulle quote vere (data/quote.bin) come texture;
## - sopra, in 3D vero: edifici estrusi con facciate e tetti a coppi generati, portici con le colonne, tettoie, alberi,
##   lampioni, panchine, tavolini, cassonetti, la statua di Garibaldi, le auto (con la fisica di sempre) e un manichino di prova;
## - camera prospettica dall'alto, inclinata, che si allontana con lo zoom del 2D (cam_z): i palazzi si piegano verso i bordi.
## Blocchi da 250 m come il 2D: calcolati in un thread quando la camera si avvicina, liberati quando si allontana.
## Lo schermo principale non disegna il mondo 2D (canvas_cull_mask), solo il 3D e l'HUD.

const O := Vector2(30320.0, 25230.0)  # origine del 3D in metri del gioco (piazza Garibaldi): i float restano precisi
const PIANO := 3.1
const BLK := 2500.0  # px del gioco, come g1_disegno
const STORICO := 450.0  # m dalla piazza: centro storico (2–4 piani, tetti a coppi)
const MAX_BLOCCHI := 16  # con la qualità alta (G0.11: max_blocchi segue la qualità)
## G0.11: Impostazioni → Grafica → Qualità 3D (furo_qualita3d: 0 bassa, 1 media = predefinita, 2 alta)
## scala = risoluzione del 3D; ombre e loro distanza (in multipli della distanza della camera) e atlante; aa; blocchi tenuti;
## suolo = risoluzione del disegno 2D sotto il 3D; ogg = metri oltre i quali le cose piccole non si disegnano; lontano = nebbia e fondo
const QUALITA := [
	{scala = .65, ombre = false, ombra_d = 0.0, atlante = 1024, aa = 0, blocchi = 9, suolo = .6, ogg = 150.0, lontano = 3.6, ombre_alberi = false},
	{scala = .78, ombre = true, ombra_d = 1.7, atlante = 2048, aa = 0, blocchi = 12, suolo = .75, ogg = 200.0, lontano = 4.2, ombre_alberi = false},
	{scala = 1.0, ombre = true, ombra_d = 2.6, atlante = 4096, aa = 2, blocchi = 16, suolo = .85, ogg = 260.0, lontano = 5.0, ombre_alberi = true}]
## G0.12: media al 78% (prima 85%) e senza le ombre degli alberi (sono quasi tutti i triangoli, e le ombre li disegnano due volte)
var qualita := -1
var Q: Dictionary = QUALITA[1]
func _qualita() -> void:
	var q := clampi(int(G.ls_get("furo_qualita3d", 1)), 0, 2)
	if q == qualita: return
	qualita = q; Q = QUALITA[q]
	if suolo and suolo.tile != (192 if q == 0 else 256): _nuovo_suolo()
	var vp := get_viewport()
	_scala(Q.scala)
	vp.msaa_3d = Viewport.MSAA_2X if Q.aa == 2 else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if Q.aa == 1 else Viewport.SCREEN_SPACE_AA_DISABLED
	sole.shadow_enabled = Q.ombre and not G.ed_on
	RenderingServer.directional_shadow_atlas_set_size(Q.atlante, true)
	for k in blocchi.keys():  # 0.13.2: tra bassa e le altre cambiano gli alberi: i blocchi si rifanno
		if (blocchi[k].get("q", q) == 0) != (q == 0): (blocchi[k].n as Node).queue_free(); blocchi.erase(k)
	for b in blocchi.values():
		for mi in (b.n as Node).get_children():
			if not mi is MultiMeshInstance3D: continue
			if mi.get_meta("m") == M.albero_l or mi.multimesh.mesh == mesh_ogg.albero:
				if mi.visibility_range_begin == 0.0: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if Q.ombre_alberi else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif mi.has_meta("piccolo"): mi.visibility_range_end = minf(Q.ogg, ARREDI_FINE) if mi.get_meta("piccolo") else Q.ogg
## 0.13.3: risoluzione 3D automatica (Impostazioni, `furo_ris3d`): se per mezzo secondo i fotogrammi arrivano in ritardo e la GPU
## supera l'85% del tempo a disposizione, il 3D scende di un gradino (fino al 60%). 0.13.3.1: se dopo due gradini gli fps non migliorano si
## ferma; risale quando per 4 s c'è margine sulla GPU, anche se il fotogramma è lungo per altri motivi (CPU, blocco di Android).
## Se dopo la risalita torna in ritardo, la prova successiva aspetta il doppio. L'HUD è 2D e resta sempre a piena risoluzione
const SCALA_MIN_3D := 0.6
var scala3d := 1.0
var _ad := {t = 0.0, n = 0, gpu = 0.0, passi = 0, ms0 = 0.0, fermo = false, buoni = 0.0, attesa = 4.0, salita = 99.0}
var _ad_on := false
func _risoluzione(dt: float) -> void:
	var rv := get_viewport().get_viewport_rid()
	var on: bool = bool(G.ls_get("furo_ris3d", true)) and not G.prove.has("scala") and not G.prove.has("prova")  # durante la prova resta quella della qualità
	if on != _ad_on:
		_ad_on = on
		if on or not G.prove.has("prova"): RenderingServer.viewport_set_measure_render_time(rv, on)
	if not on:
		if not G.prove.has("scala"): _scala(Q.scala)
		return
	_ad.t += dt; _ad.n += 1; _ad.salita += dt; _ad.gpu += RenderingServer.viewport_get_measured_render_time_gpu(rv)
	if _ad.t < 0.5: return
	var ms: float = _ad.t * 1000.0 / _ad.n; var gpu: float = _ad.gpu / _ad.n
	_ad.t = 0.0; _ad.n = 0; _ad.gpu = 0.0; RenderingServer.viewport_set_measure_render_time(rv, true)  # il pannello di debug e la prova la spengono
	var meta := 1000.0 / minf(Engine.max_fps if Engine.max_fps > 0 else 240, maxf(30.0, DisplayServer.screen_get_refresh_rate()))
	_scala(adatta(_ad, scala3d, ms, gpu, meta, Q.scala))
## la decisione ogni mezzo secondo, senza toccare niente (così si prova da sola: --bench)
static func adatta(s: Dictionary, scala: float, ms: float, gpu: float, meta: float, mas: float) -> float:
	if ms > meta * 1.06 and gpu > meta * 0.85:
		s.buoni = 0.0
		if s.fermo: return scala
		if s.passi == 0: s.ms0 = ms
		elif s.passi == 2:
			if ms > s.ms0 * 0.95: s.fermo = true; return scala
			s.ms0 = ms; s.passi = 0
		s.passi += 1
		if s.salita < 6.0: s.attesa = minf(60.0, s.attesa * 2.0)
		return maxf(minf(SCALA_MIN_3D, mas), scala - 0.06)
	s.passi = 0; s.fermo = false
	s.buoni = s.buoni + 0.5 if gpu * ((scala + 0.06) / scala) ** 2 < meta * 0.75 else 0.0
	if s.buoni >= s.attesa and scala < mas: s.buoni = 0.0; s.salita = 0.0; return minf(mas, scala + 0.06)
	return minf(scala, mas)
func _scala(v: float) -> void:
	scala3d = v
	if not is_equal_approx(get_viewport().scaling_3d_scale, v): get_viewport().scaling_3d_scale = v
## 0.13.3: quello che la camera disegna davvero adesso: tipo -> [triangoli, mesh], ombre escluse (AABB contro il tronco di vista e distanza massima)
func disegnati() -> Dictionary:
	var t := {}; var piani := cam.get_frustum(); var cp := cam.global_position
	for mi: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi == vignetta: continue
		var m: Mesh = null; var n := 1
		if mi is MultiMeshInstance3D and mi.multimesh:
			m = mi.multimesh.mesh; n = mi.multimesh.visible_instance_count if mi.multimesh.visible_instance_count >= 0 else mi.multimesh.instance_count
		elif mi is MeshInstance3D: m = mi.mesh
		if m == null or n == 0: continue
		var bb := mi.global_transform * mi.get_aabb()
		if mi.visibility_range_end > 0.0 and bb.get_center().distance_to(cp) > mi.visibility_range_end: continue
		var fuori := false
		for p in piani:
			if p.distance_to(bb.get_support(-p.normal)) > 0.0: fuori = true; break
		if fuori: continue
		var k := _tipo_mesh(mi, m)
		if not t.has(k): t[k] = [0, 0]
		t[k][0] += _tri(m) * n; t[k][1] += 1
	return t
func _tipo_mesh(mi: GeometryInstance3D, m: Mesh) -> String:
	if mi.has_meta("albero"): return "alberi"
	if mi is MultiMeshInstance3D: return "arredi"
	for a in auto3d.values(): if is_same(a, mi): return "auto"
	var g := mi.get_parent()
	while g and g != self:
		if g.has_meta("blocco"):
			var ma = mi.get_meta("m") if mi.has_meta("m") else (m.surface_get_material(0) if m.get_surface_count() else null)
			return {M.suolo: "suolo", M.suolo_b: "suolo", M.muro: "muraglioni", M.ferro: "ringhiere", M.scale: "scalinate", M.sotto: "muraglioni", M.facciata: "palazzi", M.tetto: "tetti", M.colore: "muri e piazze", M.lucido: "vetri"}.get(ma, "portici e pezzi")
		if g.get_script() == P3D: return "personaggi"
		if g == interno3d: return "interno"
		g = g.get_parent()
	return "altro"
## triangoli per tipo (pannello di debug, DebugShot): quelli della geometria in scena, senza contare le ombre
func triangoli() -> Dictionary:
	var t := {palazzi = 0, tetti = 0, suolo = 0, oggetti = 0, personaggi = 0, auto = 0}
	for b in blocchi.values():
		for k in b.tri: t[k] += b.tri[k]
	t.oggetti += tri_alberi_vicini()
	for p in _tutti_pers():
		if p.visible and p.unito and p.unito.mesh: t.personaggi += _tri(p.unito.mesh)
	for mi in auto3d.values(): if mi.mesh: t.auto += _tri(mi.mesh)
	if interno3d:
		for mi in interno3d.find_children("*", "MeshInstance3D", true, false): if mi.mesh: t.palazzi += _tri(mi.mesh)
	return t
func _tutti_pers() -> Array:
	var a: Array = passanti.values() + fissi.map(func(f): return f.p)
	if gem: a.append(gem)
	return a
var _tri_cache := {}
func _tri(m: Mesh) -> int:
	var k := m.get_instance_id()
	if not _tri_cache.has(k):
		var n := 0
		for i in m.get_surface_count():
			var a := m.surface_get_arrays(i)
			n += ((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if a[Mesh.ARRAY_INDEX] != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		_tri_cache[k] = n
	return _tri_cache[k]
const STRATO_MONDO := 2  # visibility_layer del mondo 2D mentre il 3D è acceso (lo schermo principale lo salta)
const INTONACI_MODERNI := ["#ddd6c8", "#cfc6b5", "#e2dccf", "#d6c9ae"]

var occhio := PackedFloat64Array()
var incl := 18.0  # gradi dalla verticale (Furo.C3D_INCL; --incl= per le prove)
## G0.13: tre viste (Impostazioni → Grafica, pulsante nell'HUD, tasto V); il passaggio dura circa mezzo secondo
const VISTE := [["Dall'alto", 14.0], ["Media", 30.0], ["Inclinata", 45.0]]
var vista_i := 0
var incl_fisso := false
var _ty := NAN       # quota del bersaglio ammorbidita
var _corto := NAN    # metri del lato corto ammorbiditi (zoom)
var _ult := Vector2.INF
var _ult_int := false
var rect_blocchi := Rect2()
func cambia_vista(i := -1) -> void:
	vista_i = (vista_i + 1) % VISTE.size() if i < 0 else clampi(i, 0, VISTE.size() - 1)
	G.ls_set("furo_vista3d", vista_i)
func incl_voluta() -> float:
	if G.ed_on: return incl  # 0.13.7: nell'editor l'inclinazione la decide solo chi lo usa
	var v: float = VISTE[vista_i][1]
	return minf(v, 30.0) if in_int else v  # negli interni i muri coprirebbero il personaggio
func azzera_camera() -> void: _ty = NAN
## 0.13.1: camera alle spalle nelle viste Media e Inclinata (Impostazioni → "Camera alle spalle", furo_spalle). Non negli interni
## né nell'editor; con la mappa grande aperta resta ferma. giro = rotazione attorno al bersaglio (0 = nord in alto)
var giro := 0.0
var _avanti := 0.0      # 0..1: il personaggio scende al 63% dello schermo (più strada davanti)
var _insegue := false   # zona morta: parte oltre 12°, si ferma sotto i 2°
var _g_ult := Vector2.INF
func spalle() -> bool: return bool(G.ls_get("furo_spalle", true)) and vista_i >= 1 and not in_int and not G.ed_on
## direzione da seguire (rad, 0 = est), NAN se non si muove: a piedi dove guarda, in auto dove va (in retromarcia il muso)
func _rotta(dt: float) -> float:
	var o = G.player.in_car if G.player.in_car else G.player
	var pos := Vector2(o.x, o.y)
	var v := pos.distance_to(_g_ult) / maxf(dt, 0.001); _g_ult = pos
	if G.player.in_car:
		var c = G.player.in_car; var vv := Vector2(c.vx, c.vy)
		if vv.length() < 15.0: return NAN
		var h := vv.angle()
		return c.a if cos(h - c.a) < 0.0 else h
	return G.player.a if v > 5.0 and v < 2000.0 else NAN
func _gira(dt: float, salto: bool) -> void:
	if G.big_open: return
	if G.mira:  # 0.15.1: alle spalle in un quarto di secondo, poi sempre la linea verso l'alto (Dall'alto e nei locali resta ferma)
		if not G.mira.get("rel", false): return
		if _mira_t == 0.0: _mira_g0 = giro
		_mira_t += dt; giro = lerp_angle(_mira_g0, _dietro(G.mira.a), smoothstep(0.0, .25, _mira_t)); _rigira = NAN; return
	_mira_t = 0.0
	if G.time < G.mira_dopo.t and not salto: return
	if not is_nan(_rigira):  # doppio tocco: torna alle spalle anche se cammini verso la camera
		giro += wrapf(_rigira - giro, -PI, PI) * (1.0 - exp(-9.0 * dt)); _insegue = false
		if absf(wrapf(_rigira - giro, -PI, PI)) < .02 or not spalle(): _rigira = NAN
		return
	if G.ed_on: giro = -G.ed_giro; _insegue = false; return  # 0.13.7: attorno alla verticale del punto guardato
	var on := spalle()
	var h := _rotta(dt)
	if not on:  # torna al nord in alto, senza zona morta (negli interni di colpo)
		_insegue = false
		if salto or in_int: giro = 0.0
		else: giro += clampf(wrapf(-giro, -PI, PI) * (1.0 - exp(-3.0 * dt)), -deg_to_rad(110) * dt, deg_to_rad(110) * dt)
		if absf(giro) < 0.0005: giro = 0.0
		return
	if salto:  # porte, risvegli, viaggi, caricamenti: subito alle spalle, senza giro
		var a0: float = h if not is_nan(h) else (G.player.in_car.a if G.player.in_car else G.player.a)
		giro = atan2(-cos(a0), -sin(a0)); _insegue = false; return
	if is_nan(h): _insegue = false; return  # da fermo non gira
	var df := wrapf(atan2(-cos(h), -sin(h)) - giro, -PI, PI); var ad := absf(df)
	var vk: float = VEL_CAM[clampi(int(G.ls_get("furo_velcam", 1)), 0, 2)]  # 0.13.2: Impostazioni → Velocità della camera
	var vmax := deg_to_rad(150.0) * vk
	if not G.player.in_car:
		if ad > deg_to_rad(135.0): _insegue = false; return  # cammina verso la camera: non gira
		vmax = deg_to_rad(110.0) * vk
	# joystick di lato: la direzione voluta gira con la camera, quindi oltre 40° la camera rallenta (curva larga, niente trottola)
	var f := lerpf(1.0, 0.2, clampf((ad - deg_to_rad(40)) / deg_to_rad(40), 0.0, 1.0))
	if ad > deg_to_rad(12.0): _insegue = true
	elif ad < deg_to_rad(2.0): _insegue = false
	if not _insegue: return
	giro = wrapf(giro + clampf(df * (1.0 - exp(-3.0 * vk * dt)), -vmax * f * dt, vmax * f * dt), -PI, PI)
var _mira_t := 0.0; var _mira_g0 := 0.0; var _mira_k := 0.0; var _mira_s := Vector2.ZERO; var _rigira := NAN
static func _dietro(a: float) -> float: return atan2(-cos(a), -sin(a))
## 0.15.1: doppio tocco su una zona libera a destra
func rigira() -> void: if spalle(): _rigira = _dietro(G.player.in_car.a if G.player.in_car else G.player.a)
## 0.15.1, la camera mentre si mira. → {d = distanza, av = m in avanti lungo il terreno, s = spostamento in m (Dall'alto)}
## Alle spalle: personaggio al 75% dell'altezza e fine della portata al 7% dall'alto, anche in salita. Dall'alto: a metà strada col punto mirato
func _mira_camera(dt: float, d: float, i: float, vs: Vector2) -> Dictionary:
	var on: bool = G.mira != null or (G.time < G.mira_dopo.t and G.mira_dopo.mirato)
	if on and G.fuoco(G.player):
		var a: float = G.mira.a if G.mira else G.mira_dopo.a; var L: float = G.WEAPONS[G.player.weapon].range; var v := Vector2.from_angle(a) * L
		if in_int and G.mira: var M: Dictionary = G.mira_punto(); v = Vector2(M.x - G.player.x, M.y - G.player.y)
		if _mira_k == 0.0: _mira_s = v
		_mira_s = v if G.mira_rel() else _mira_s.lerp(v, 1.0 - exp(-12.0 * dt))
	_mira_k = move_toward(_mira_k, 1.0 if on else 0.0, dt / (.25 if on else .5))
	if _mira_k == 0.0: return {}
	var ty := tan(deg_to_rad(fov) / 2.0); var vert := vs.y > vs.x; var tx := ty if vert else ty * vs.x / vs.y; ty *= vs.y / vs.x if vert else 1.0
	var s := _mira_s / G.PXM; var h := 0.0 if in_int else _alt(G.player.x + _mira_s.x, G.player.y + _mira_s.y) - _alt(G.player.x, G.player.y)
	_mira_h = h if _mira_k < .3 else _mira_h + (h - _mira_h) * (1.0 - exp(-6.0 * dt)); h = clampf(_mira_h, -6.0, 16.0)
	if spalle_mira():
		var A := .5 * ty / (cos(i) + .5 * ty * sin(i)); var den := maxf(cos(i) - .86 * ty * sin(i), .15); var B := .86 * ty / den
		var dd := maxf(d, (s.length() + maxf(h, 0.0) * (.86 * ty * cos(i) + sin(i)) / den) / (A + B))
		return {d = dd, av = A * dd, s = Vector2.ZERO}
	return {d = maxf(d, maxf(absf(s.x) / tx, absf(s.y) / ty) * .5 / .72 + maxf(h, 0.0)), av = 0.0, s = s * .5}
var _mira_h := 0.0
func spalle_mira() -> bool: return vista_i >= 1 and not in_int
const VEL_CAM := [0.6, 1.0, 1.5]  # lenta, normale, veloce

## 0.13.2: nei vicoli e nei cortili, se un palazzo copre il personaggio, la camera si alza (incl più bassa) solo di quanto basta,
## al massimo 18°: sale in circa 0,6 s, aspetta 0,5 s e scende in 1,2 s. La trasparenza resta come ultima difesa.
## Impostazioni → "Camera automatica nei vicoli" (furo_vicoli). Prova ogni 3 fotogrammi da 0 a 18° a passi di 3°.
const ALZA_MAX := 18.0
var alza := 0.0        # gradi tolti all'inclinazione (ammorbiditi)
var _alza_v := 0.0     # gradi che bastano a liberare il personaggio
var _alza_att := 0.0   # da quanto il valore voluto è più basso di quello attuale
func _alzata(dt: float, T: Vector3, fw: Vector3, d: float, gb: Basis, salto: bool) -> void:
	var on := vista_i >= 1 and not in_int and not G.ed_on and not incl_fisso and bool(G.ls_get("furo_vicoli", true))
	if not on: _alza_v = 0.0
	elif salto or Engine.get_process_frames() % 3 == 0:
		var o = G.player.in_car if G.player.in_car else G.player
		var testa := _pp(o.x, o.y, 1.2 + G.alza(o))
		_alza_v = ALZA_MAX
		for k in 7:
			var i := deg_to_rad(maxf(incl - k * 3.0, 0.0))
			var cp := T + fw / maxf(cos(i), 0.3) + gb * (Vector3(0, cos(i), sin(i)) * d)
			if not coperto(testa, cp) and not coperto(testa - Vector3(0, 0.7, 0), cp): _alza_v = k * 3.0; break
	if salto: alza = _alza_v; _alza_att = 0.0; return
	if _alza_v >= alza: _alza_att = 0.0; alza = move_toward(alza, _alza_v, ALZA_MAX / 0.6 * dt)
	else:
		_alza_att += dt
		if _alza_att > 0.5: alza = move_toward(alza, _alza_v, ALZA_MAX / 1.2 * dt)
var fov := 38.0   # gradi sul lato corto dello schermo (Furo.C3D_FOV; --fov=)
var cam: Camera3D
var sole: DirectionalLight3D
var env: Environment
var vista: SubViewport
var vignetta: MeshInstance3D
var sotto: MeshInstance3D
var M := {}  # materiali: suolo, facciata, tetto, colore
## quota di base del 3D (piazza Garibaldi). 0.13.3: calcolata al primo uso, da chiunque (porte, blocchi nei thread, camera);
## prima si impostava solo in _camera() e i blocchi preparati nel caricamento nascevano 360 m più in alto
var _q0 := NAN
var q0: float:
	get:
		if is_nan(_q0) and G.QW > 0: _q0 = G.quota(O.x * G.PXM, O.y * G.PXM)
		return 0.0 if is_nan(_q0) else _q0
var attiva := false
var sera := false
var blocchi := {}   # chiave -> {n: Node3D, t: ultimo fotogramma in cui serviva, buco: coi puntini}
var PIENI := {}  # materiale coi puntini -> lo stesso senza (G0.12)
## G0.12: i puntini servono solo nei blocchi vicini al giocatore (tra lui e la camera); gli altri usano i materiali pieni
const NTERRA := 5            # 0.13.7: piastre di terreno per lato di un blocco (50 m)
const TERRA_PIENA := 60.0   # m dal giocatore: più lontano la maglia larga
const TERRA_TOL := 35       # cm: quanto può sbagliare la maglia larga, mai accanto ai muri
func _terra(bx: int, by: int, i: int, tol := 0) -> Array: return _terreno((bx + float(i % NTERRA) / NTERRA) * BLK, (by + float(i / NTERRA) / NTERRA) * BLK, tol)
func _r_terra(bx: int, by: int, i: int) -> Rect2: return Rect2((bx + float(i % NTERRA) / NTERRA) * BLK, (by + float(i / NTERRA) / NTERRA) * BLK, BLK / NTERRA, BLK / NTERRA)
func _pieni() -> void:
	var o = G.player.in_car if G.player.in_car else G.player
	var P := Vector2(o.x, o.y)
	for b in blocchi.values():
		for t: Array in b.terra:  # 0.13.7: [piastra, nodo, maglia piena, maglia larga]
			var me: Mesh = t[3] if t[3] and not G.ed_on and not (t[0] as Rect2).grow(TERRA_PIENA * G.PXM).has_point(P) else t[2]
			if t[1].mesh != me: t[1].mesh = me
		for c in b.celle:  # 0.13.3: per cella (entro 60 m dal giocatore), prima per blocco intero
			var buco: bool = (ed_pal > 0.0 and ed_pal < 1.0) if G.ed_on else (c[0] as Rect2).grow(60 * G.PXM).has_point(P)
			if c[1] == buco: continue
			c[1] = buco
			for mi: GeometryInstance3D in c[2]:
				var m: Material = mi.get_meta("m"); mi.material_override = m if buco else PIENI[m]
var compiti := {}   # chiave -> id del compito
var fatti: Array = []
var mutex := Mutex.new()
var mesh_alb: Array = []   # 0.13.2: per forma [piena, leggera]
var mesh_cesp3d: Mesh
var mesh_ogg := {}  # albero, cespuglio, lampione, panchina, tavolino, cassonetto -> Mesh
var auto3d := {}    # E -> MeshInstance3D
var mesh_auto := {} # modello+colore -> Mesh
var manichino: Node3D
var _man := {}
var portici: Array = []  # [P, MeshInstance3D, materiali]
var rect_vista := Rect2()  # px del gioco
var modelli := {}   # tabella data/modelli3d.json (modelli veri che sostituiscono quelli generati)
var veri := {}      # nome -> scala, per gli oggetti che usano un modello vero (con i suoi materiali)
var tetto_osp := -1.0  # quota del tetto dell'ospedale (eliporto), dal blocco che lo costruisce
var veliv := {}        # E -> Node3D (elicotteri e aerei)
var dbg_manichino := false  # G0.9: il manichino della G0.8 solo dal pannello di debug
## personaggi 3D (G0.9): GemButcher al posto del giocatore e i passanti più vicini; gli altri restano disegnati in 2D sul suolo
const P3D := preload("res://scripts/Personaggio3D.gd")
var armi: Node3D  # 0.15.0: Armi3D
var animali: Node3D  # Animali3D
var macchia: Node3D  # Macchia3D, 0.15.1
var torneo3d: Node3D  # Torneo3D, 0.16.0
const PERS_MAX := 12        # passanti 3D visibili al massimo
const PERS_SCALA := 1.8     # più grandi del vero come le persone del 2D (larghe 1,5 m): leggibili dalla camera alta della G0.8
const PERS_LONTANO := 28.0  # m dal giocatore: oltre, niente contorno e animazione a 10 Hz
const PERS_VICINO := 16.0   # 0.13.3: oltre, niente contorno né ombra
var gem: Node3D
var gem_ricetta := {}
var passanti := {}  # E -> Personaggio3D
var _pool: Array = []
var _stato := {}    # E -> {x, y, atk, hurt, auto}
var n_pers := 0     # quanti personaggi 3D si vedono (pannello di debug)
var fissi: Array = []  # G0.10: personaggi fissi, nemici, clienti… da G.persone_3d: [{p, L, pos, atk, v, nome}]
## aspetto 2D -> ricetta col nome (data/personaggi.json): [variabile di G, chiave dentro (o ""), ricetta]
const FISSI := [["RAI_LOOK", "", "rai"], ["MAN_LOOK", "", "manunta"], ["ALE_LOOK", "", "alessia"], ["STAFF_LOOK", "luca", "luca"],
	["STAFF_LOOK", "vicky", "vicky"], ["STAFF_LOOK", "aldo", "aldo"], ["STAFF_LOOK", "gem", "gembutcher"], ["BACHISIA_LOOK", "", "bachisia"],
	["GAVINU_LOOK", "", "gavinu"], ["LUC_LOOK", "", "luciennn"], ["CARLO_LOOK", "", "carlo"],
	["CC_LOOKS", "m", "carabiniere"], ["CC_LOOKS", "f", "carabiniera"]]  # 0.14.0

func _ready() -> void:
	process_priority = 10  # dopo Main: la camera segue la posizione di questo fotogramma
	visible = false
	incl = Furo.C3D_INCL; fov = Furo.C3D_FOV
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--occhio="): occhio = a.split("=")[1].split_floats(",")
		if a.begins_with("--incl="): incl = float(a.split("=")[1]); incl_fisso = true
		if a.begins_with("--fov="): fov = float(a.split("=")[1])
		if a.begins_with("--celle="): N_CELLE = int(a.split("=")[1])
	_leggi_modelli()
	# G0.11: corpi e animazioni dei personaggi pronti in un thread mentre si vede il menu (prima: picco al primo personaggio)
	_prep = P3D.avvia()
	cam = Camera3D.new(); cam.current = false; add_child(cam)
	sole = DirectionalLight3D.new(); sole.shadow_enabled = true; sole.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sole.shadow_bias = 0.04; sole.shadow_normal_bias = 1.2; sole.shadow_blur = 1.5
	add_child(sole)
	env = Environment.new(); env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = 6.0
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_sky_affect = 0.0
	env.glow_enabled = true; env.glow_intensity = 0.35; env.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	# il pavimento degli interni: il 2D del gioco in un SubViewport che condivide il mondo 2D. Fuori il suolo è a piastrelle (Suolo3D)
	vista = SubViewport.new(); vista.size = Vector2i(1024, 1024); vista.world_2d = get_tree().root.world_2d; vista.canvas_cull_mask = 0xFFFFFFFF & ~Ctx.S_SOLO2D
	vista.render_target_update_mode = SubViewport.UPDATE_DISABLED; vista.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	vista.msaa_2d = Viewport.MSAA_2X
	add_child(vista)
	M.suolo = ShaderMaterial.new(); M.suolo.shader = load("res://shaders/c3d_suolo.gdshader")
	M.suolo.set_shader_parameter("vista", vista.get_texture())
	var sb := Shader.new(); sb.code = (M.suolo.shader as Shader).code.replace("shader_type spatial;", "shader_type spatial;\n#define BUCO")
	M.suolo_b = ShaderMaterial.new(); M.suolo_b.shader = sb; PIENI[M.suolo_b] = M.suolo  # 0.13.5: quello che si dirada, solo vicino al giocatore
	_nuovo_suolo()
	for t in ["erba", "terra", "asfalto", "pietra"]:  # G0.13
		for m in [M.suolo, M.suolo_b]: m.set_shader_parameter("t_" + t, load("res://assets/terreno/%s.png" % t))
	M.facciata = ShaderMaterial.new(); M.facciata.shader = load("res://shaders/c3d_facciata.gdshader")
	for t in ["intonaco", "sassi"]: M.facciata.set_shader_parameter("t_" + t, load("res://assets/facciate/%s.png" % t))
	M.muro = ShaderMaterial.new(); M.muro.shader = load("res://shaders/c3d_muro.gdshader")
	for t in ["intonaco", "sassi"]: M.muro.set_shader_parameter("t_" + t, load("res://assets/facciate/%s.png" % t))
	M.muro.set_shader_parameter("t_murale", load("res://assets/murali/san-sebastiano.png")); M.muro.set_shader_parameter("t_murale2", load("res://assets/murali/scuola-deledda.png"))  # 0.14.3, 0.16.1
	M.ferro = ShaderMaterial.new(); M.ferro.shader = load("res://shaders/c3d_ringhiera.gdshader")
	M.alone = ShaderMaterial.new(); M.alone.shader = load("res://shaders/c3d_alone.gdshader")
	M.tetto = ShaderMaterial.new(); M.tetto.shader = load("res://shaders/c3d_tetto.gdshader")
	M.colore = ShaderMaterial.new(); M.colore.shader = load("res://shaders/c3d_colore.gdshader")
	M.sotto = ShaderMaterial.new(); M.sotto.shader = M.colore.shader  # 0.14.3: il buio sotto la piazza di San Sebastiano, da solo per lo stesso motivo
	M.scale = ShaderMaterial.new(); M.scale.shader = M.colore.shader  # 0.13.6: le scale da sole, così l'editor le rifà senza il resto
	var ve := StandardMaterial3D.new(); ve.vertex_color_use_as_albedo = true; ve.vertex_color_is_srgb = true; ve.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; ve.cull_mode = BaseMaterial3D.CULL_DISABLED; ve.roughness = .2; M.vetro = ve  # 0.14.1
	M.lucido = ShaderMaterial.new(); M.lucido.shader = M.colore.shader; M.lucido.set_shader_parameter("lucido", 1.0)
	var pv := StandardMaterial3D.new(); pv.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pv.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pv.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; pv.vertex_color_use_as_albedo = true; pv.disable_receive_shadows = true; M.polvere = pv
	var pg := Gradient.new(); pg.colors = PackedColorArray([Color(1, 1, 1, .8), Color(1, 1, 1, 0)]); var pt := GradientTexture2D.new(); pt.gradient = pg; pt.width = 32; pt.height = 32
	pt.fill = GradientTexture2D.FILL_RADIAL; pt.fill_from = Vector2(.5, .5); pt.fill_to = Vector2(1, .5); pv.albedo_texture = pt
	M.sud = ShaderMaterial.new(); M.sud.shader = M.colore.shader; M.sud.set_shader_parameter("opaco", 0.3)  # muro verso la camera negli interni
	# G0.12: le stesse senza i puntini (niente discard): sulle GPU dei telefoni (Adreno) un discard nello shader spegne il test
	# di profondità anticipato per tutto quello che lo usa. I blocchi lontani dal giocatore usano queste (_pieni)
	var sa: Shader = load("res://shaders/c3d_albero.gdshader"); var fo = load("res://assets/pezzi/natura/tex/Leaves_NormalTree_C.png")
	var sp := Shader.new(); sp.code = sa.code.replace("shader_type spatial;", "shader_type spatial;\n#define PIENA").replace("cull_disabled", "cull_back")
	for k in ["albero", "albero_l", "cesp"]:
		M[k] = ShaderMaterial.new(); M[k].shader = sp if k == "albero_l" else sa; M[k].set_shader_parameter("foglie", fo)
		M[k].set_shader_parameter("lontano", {albero = 0.0, albero_l = 1.0, cesp = -1.0}[k])
	for k in ["facciata", "muro", "tetto", "colore", "scale", "sotto", "albero", "albero_l", "cesp"]:
		var sh := Shader.new(); sh.code = (M[k].shader as Shader).code.replace("shader_type spatial;", "shader_type spatial;\n#define PIENO")
		var m := ShaderMaterial.new(); m.shader = sh; PIENI[M[k]] = m
		if k.begins_with("albero") or k == "cesp":
			for pn in ["foglie", "lontano"]: m.set_shader_parameter(pn, M[k].get_shader_parameter(pn))
		if k == "facciata" or k == "muro":
			for pn in ["t_intonaco", "t_sassi"] + (["t_murale", "t_murale2"] if k == "muro" else []): m.set_shader_parameter(pn, M[k].get_shader_parameter(pn))
	vignetta = MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(1, 1); vignetta.mesh = qm
	var mv := ShaderMaterial.new(); mv.shader = load("res://shaders/c3d_vignetta.gdshader"); vignetta.material_override = mv
	vignetta.extra_cull_margin = 16384.0; vignetta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(vignetta); vignetta.position = Vector3(0, 0, -1)
	sotto = MeshInstance3D.new(); var qs := QuadMesh.new(); qs.size = Vector2(2, 2); sotto.mesh = qs  # 0.13.6: terra scura sotto il terreno che si dirada
	var ms := ShaderMaterial.new(); ms.shader = load("res://shaders/c3d_sotto.gdshader"); sotto.material_override = ms
	sotto.extra_cull_margin = 16384.0; sotto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; cam.add_child(sotto); sotto.position = Vector3(0, 0, -1)
	_crea_oggetti()
	_crea_manichino()

func _exit_tree() -> void:
	P3D.aspetta_lavori()
	for k in compiti: WorkerThreadPool.wait_for_task_completion(compiti[k])
	if _terra_id >= 0: WorkerThreadPool.wait_for_group_task_completion(_terra_id); _terra_id = -1
	compiti.clear()
	for d in fatti: if is_instance_valid(d.get("n")): (d.n as Node).free()  # blocchi mai messi in scena: liberati dopo il motore grafico lo facevano cadere in uscita
	fatti.clear()
	if _prep >= 0: WorkerThreadPool.wait_for_task_completion(_prep); _prep = -1

# ------------------------------------------------------------------ 0.13.2: caricamento (prima di "Tocca per iniziare")
func personaggi_pronti() -> bool: return _prep < 0 or WorkerThreadPool.is_task_completed(_prep)
## un uomo e una donna fatti e messi da parte durante il caricamento (uno per fotogramma): il primo personaggio costava 180 ms;
## poi il giocatore della partita salvata (con Continua non si rifà: stessa chiave dell'aspetto), altri 90 ms
var _scaldati := 0
const SCORTA := 14  # personaggi (metà uomini, metà donne) e combinazioni di pezzi fatti durante il caricamento
func scalda_personaggi() -> bool:
	if _scaldati > SCORTA: return P3D.lavori() == 0
	if not personaggi_pronti(): return false
	pronti_personaggi()
	if _scaldati == 0:  # 0.13.4: le combinazioni dei passanti, tutte unite nei thread prima di cominciare
		P3D.veloce = true
		for i in SCORTA:
			var R := P3D.casuale(7 + i, i % 2 == 1); P3D.prepara_unione(R.corpo, P3D.visibili(R), false, R.pezzi)
		for f in FISSI: var R := P3D.ricetta(f[2]); P3D.prepara_unione(R.corpo, P3D.visibili(R)); P3D.scalda_texture(R)
		P3D.veloce = false
	if _scaldati < SCORTA:
		var p := P3D.new(); add_child(p); p.imposta(P3D.casuale(7 + _scaldati, _scaldati % 2 == 1)); p.visible = false; _pool.append(p)
	else:
		var sv = G.load_save()
		if sv and sv.get("look") is Dictionary and not gem:
			gem = P3D.new(); add_child(gem); gem.scale = Vector3.ONE * PERS_SCALA; gem.scala = PERS_SCALA; gem.con_contorno = contorno_on()
			gem.visible = false; _gem_k = P3D.chiave_look(sv.look)
			gem.imposta(P3D.da_creatore(sv.look, G.SKINS, G.HAIRCOLS, G.CLOTHES, G.PANTS))
	_scaldati += 1
	return false
var _partenza: Array = []  # chiavi dei blocchi attorno ai punti di partenza
## blocchi 3D attorno ai punti di partenza (px), da fare dopo le porte (i muri si dividono dove c'è una porta)
func prepara_partenza3d(punti: Array) -> void:
	_qualita()
	for p: Vector2 in punti:
		var r := Rect2(p - Vector2(1500, 1500), Vector2(3000, 3000)).grow(400.0)
		for by in range(floori(r.position.y / BLK), floori(r.end.y / BLK) + 1):
			for bx in range(floori(r.position.x / BLK), floori(r.end.x / BLK) + 1):
				if not _partenza.has(by * 100000 + bx): _partenza.append(by * 100000 + bx)
## frazione dei blocchi della partenza già in scena; intanto ne calcola 3 alla volta (_raccogli li mette in scena anche spenta)
func partenza_avanza() -> float:
	if _partenza.is_empty(): return 0.0
	var n := 0
	for k in _partenza:
		if blocchi.has(k): n += 1; blocchi[k].t = Engine.get_process_frames()
		elif not compiti.has(k) and compiti.size() < (6 if G.fretta() else 3): compiti[k] = WorkerThreadPool.add_task(_calcola_blocco.bind(k), G.fretta(), "città 3D")
	return float(n) / _partenza.size()
## compila prima del tocco gli shader della città e dei personaggi: ogni materiale su una mesh e su una MultiMesh, con ombre,
## in un SubViewport piccolo per 3 fotogrammi (prima il primo fotogramma in 3D si fermava a compilare)
var scaldato := false
var _sv: SubViewport
var _sv_n := 0
func scalda() -> bool:
	if scaldato: return true
	if _sv == null:
		_sv = SubViewport.new(); _sv.size = Vector2i(64, 64); _sv.own_world_3d = true; _sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(_sv)
		var c := Camera3D.new(); c.position = Vector3(0, 2, 6); _sv.add_child(c); c.current = true
		var l := DirectionalLight3D.new(); l.shadow_enabled = true; l.rotation = Vector3(-0.8, 0.6, 0); _sv.add_child(l)
		var mats: Array = []
		for k in M: if M[k] is Material: mats.append(M[k])
		for m in PIENI.values(): mats.append(m)
		for sp in ["personaggio", "personaggio_contorno"]:
			var pm := ShaderMaterial.new(); pm.shader = load("res://shaders/%s.gdshader" % sp); mats.append(pm)
		var q := QuadMesh.new(); q.size = Vector2(0.2, 0.2)
		for i in mats.size():
			var mi := MeshInstance3D.new(); mi.mesh = q; mi.material_override = mats[i]; mi.position = Vector3(i % 8 * 0.3 - 1.2, i / 8 * 0.3, 0); _sv.add_child(mi)
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = 1
			mm.set_instance_transform(0, Transform3D(Basis(), mi.position + Vector3(0, 0, 0.5)))
			var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = mats[i]; _sv.add_child(mmi)
		var mb: RefCounted = Mobili3D.new(); mb.C = self; mb.a = Arr.new(); mb.v = Arr.new(); mb.it = {x = -5.0, y = 0.0, w = 10.0, h = 10.0}  # 0.14.2: merce e vetri dei negozi
		mb.verso(Vector2.DOWN); mb.o0 = Vector3.ZERO; mb.box(0, .2, 0, .2, 0, .2, Color.WHITE); mb.box(0, .2, 0, .2, .2, .4, Color(1, 1, 1, .1), null, mb.v); mb.m("scatola", 0, 0, 0, Color.WHITE); var mn := Node3D.new(); _sv.add_child(mn); mb.metti(mn)
	_sv_n += 1
	if _sv_n < 4: return false
	_sv.queue_free(); _sv = null; scaldato = true
	return true

# ------------------------------------------------------------------ accensione
var _prep := -1
func pronti_personaggi() -> void:
	if _prep >= 0: WorkerThreadPool.wait_for_task_completion(_prep); _prep = -1
func _accendi(on: bool) -> void:
	if on and not porte_fatte: _prepara_porte()
	if on: pronti_personaggi(); vista_i = clampi(int(G.ls_get("furo_vista3d", 0)), 0, VISTE.size() - 1); _ty = NAN
	attiva = on; visible = on; cam.current = on
	giro = 0.0; G.giro_cam = 0.0; _avanti = 0.0
	var root := get_tree().root
	_mondo3d(on)
	root.msaa_3d = Viewport.MSAA_2X if on and Q.aa == 2 else Viewport.MSAA_DISABLED  # 0.13.3: decide la qualità (prima sempre 2x)
	if not on: vista.render_target_update_mode = SubViewport.UPDATE_DISABLED; suolo.velo(Rect2(), Rect2())
	G.vista3d = Rect2()
	if not on:
		G.nascosti_3d.clear(); _piatti.clear(); _dir.clear()
		for o in passanti.keys(): _libera(o)
		for f in fissi: f.p.visible = false; _pool.append(f.p)
		fissi.clear()
		if gem: gem.visible = false
		_int_di = null
		if in_int: _esci_stanza()
	if not on: G.ombre_cambiate()
	if on: _luce()

## 0.13.3: il suolo a piastrelle. Con mondo3d il mondo 2D lo vedono solo i suoi quadretti (vale anche dietro il menu, per prepararlo)
var suolo: Suolo3D
var mondo3d := false
func _nuovo_suolo() -> void:
	if suolo: suolo.queue_free()
	suolo = Suolo3D.new(); suolo.name = "Suolo3D"; add_child(suolo)
	armi = preload("res://scripts/Armi3D.gd").new(self); armi.name = "Armi3D"; add_child(armi)
	animali = preload("res://scripts/Animali3D.gd").new(self); animali.name = "Animali3D"; add_child(animali)
	torneo3d = preload("res://scripts/Torneo3D.gd").new(self); torneo3d.name = "Torneo3D"; add_child(torneo3d)
	macchia = preload("res://scripts/Macchia3D.gd").new(self); macchia.name = "Macchia3D"; add_child(macchia)
	suolo.prepara(M.suolo, O, 192 if qualita == 0 else 256); suolo.aggiungi_mat(M.suolo_b)
	if _mat_ciuffi: suolo.aggiungi_mat(_mat_ciuffi)
	G.suolo3d = suolo
func _mondo3d(on: bool) -> void:
	mondo3d = on
	get_tree().root.set_canvas_cull_mask_bit(STRATO_MONDO - 1, not on)
	if G.mondo: G.mondo.visibility_layer = (1 << (STRATO_MONDO - 1)) if on else 1
	for z in G.Z_SOLO_2D: (G.slot[z] as Node2D).visible = not on
	G.statici_visibili(on)
## dietro il caricamento e il menu: le piastrelle del punto di partenza (nuova partita mentre si crea il personaggio, se no quella
## salvata) e i blocchi 2D dell'altro. true a lavoro finito
var _partenze: Array = []; var _altro := false
func misura_suolo(on: bool) -> void:
	for vp in suolo.get_children() + [vista]: RenderingServer.viewport_set_measure_render_time((vp as SubViewport).get_viewport_rid(), on)
func rid_suolo() -> Array: return [vista.get_viewport_rid()] if in_int else suolo.attivi()
func suolo_partenza() -> bool:
	if not porte_fatte: return false
	if not mondo3d: _mondo3d(true)
	if _partenze.is_empty(): _partenze = G.punti_partenza()
	if not suolo.aggiorna(_partenze[0 if G.creator_open else 1]): return false
	if not _altro: _altro = G.prepara_suolo(Rect2(_partenze[0], Vector2.ZERO).grow(2000), Time.get_ticks_usec() + (14000 if G.fretta() else 4000))
	return _altro and G.prepara_fissi(0, 0, INF, 14000 if G.fretta() else 4000)  # 0.14.2: Cantaro e Cantareddu dipinti arrivandoci erano scatti da 73 e 195 ms
func _process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_lavora(dt)
	if attiva: G.pp["c3d"] = G.pp.get("c3d", 0) + Time.get_ticks_usec() - t0  # nel profilo di DebugShot e nel pannello di debug
func _lavora(dt: float) -> void:
	_raccogli(); _raccogli_terra()
	if G.fretta(): for i in 3: _raccogli()
	var coperto: bool = G.intro_on() or (G.menu_aperto and not G.started)
	var on: bool = G.citta3d > 0 and G.loaded and not G.dyn.is_empty() and not coperto and not (G.INT and G.INT.get("garage", false))
	# 0.13.3: aspettare qui il thread dei personaggi bloccherebbe tutto (per caricare le risorse gli serve il thread principale)
	if on and not attiva and not personaggi_pronti(): return
	if on != attiva: _accendi(on)
	if not attiva:
		if G.loaded and not porte_fatte: _prepara_porte(14.0 if G.fretta() else 3.0)  # 0.13.2: dietro il menu
		if mondo3d and G.citta3d == 0: _mondo3d(false)
		return
	_qualita(); _risoluzione(dt)
	_stanza()
	if sera != (G.citta3d == 2 and not G.ed_on) and not in_int: _luce()
	for z in G.Z_SOLO_2D: (G.slot[z] as Node2D).visible = false  # mondo_visibile() li riaccende uscendo dagli interni
	_camera()
	if not in_int and not G.prove.has("suolo"): suolo.aggiorna(_centro_suolo)
	elif in_int and G.int_return: suolo.aggiorna(Vector2(G.int_return.x, G.int_return.y), true)  # 0.13.5: attorno alla porta è già pronto quando si esce, una piastrella per volta
	_effetti()
	if not in_int:
		_blocchi()
		if Engine.get_process_frames() % 10 == 0: _pieni()
		_auto()
		_sbarre()
		_velivoli()
		_muovi_manichino(dt)
	if G.prove.has("pers"):
		for p in _tutti_pers(): p.visible = false
	else: _personaggi(dt)
	if not in_int: _portici(); _fontane()
	var o = G.player.in_car if G.player.in_car else G.player
	_ciuffi_agg(o.x, o.y)
	var testa := _pp(o.x, o.y, 1.2 + G.alza(o))
	if G.ed_on: _dir.clear()  # 0.13.7: nell'editor niente si dirada attorno al personaggio
	elif not in_int: _dirada(dt, testa)
	var buco := 0.0 if G.ed_on else 1.0
	var ids := Vector4(-1, -1, -1, -1); var al := Vector4.ONE
	var j := 0
	for id in _dir:
		if j < 4: ids[j] = id; al[j] = _dir[id].a; j += 1
	for m: ShaderMaterial in [M.albero, M.albero_l, PIENI[M.albero], PIENI[M.albero_l]]: m.set_shader_parameter("centro", _pp(G.cam_x, G.cam_y))
	if Engine.get_process_frames() % 10 == 5: _alberi_vicini()
	for k in ["facciata", "muro", "ferro", "suolo_b", "tetto", "colore", "scale", "lucido", "sud", "albero", "albero_l", "cesp"]:
		var m: ShaderMaterial = M[k]
		m.set_shader_parameter("occhio", cam.global_position); m.set_shader_parameter("bersaglio", testa); m.set_shader_parameter("buco_on", buco)
		m.set_shader_parameter("dir_id", ids); m.set_shader_parameter("dir_a", al)
	for p in portici:
		for m: ShaderMaterial in p[2]:
			m.set_shader_parameter("occhio", cam.global_position); m.set_shader_parameter("bersaglio", testa); m.set_shader_parameter("buco_on", buco)
			m.set_shader_parameter("dir_id", ids); m.set_shader_parameter("dir_a", al)

## G0.13: il palazzo che sta tra la camera e il personaggio diventa trasparente (circa 25%; 0.13.1: solo a 8-11 m dalla linea camera-
## personaggio, nello shader), con una dissolvenza
## di 0,25 s; entra dopo 0,08 s che copre ed esce 0,3 s dopo che non copre più (niente lampeggi lungo i bordi)
var _dir := {}  # numero dell'edificio -> {a, visto, perso}
const ID_SOLETTA := 2100001.0
const ID_GAZEBO := 2100002.0
const DIR_A := 0.25
func _dirada(dt: float, testa: Vector3) -> void:
	var occ := {}
	var cp := cam.global_position
	var piedi := testa - Vector3(0, 0.7, 0)  # 0.13.1: busto (coi piedi contavano anche i palazzi appena sfiorati)
	var cand: Array = []
	var box := Rect2(Vector2(cp.x, cp.z), Vector2.ZERO).expand(Vector2(testa.x, testa.z)).grow(1.0)
	for k in blocchi:
		var bx: int = k % 100000; var by: int = k / 100000
		var rb := Rect2(bx * BLK / G.PXM - O.x, by * BLK / G.PXM - O.y, BLK / G.PXM, BLK / G.PXM)
		if not rb.grow(150.0).intersects(box): continue  # un edificio sta nel blocco del suo centro ma può uscirne
		for e in blocchi[k].get("edif", []):
			if (e[3] as Rect2).grow(0.5).intersects(box): cand.append(e)
	if cand.size():
		for bersaglio in [testa, piedi]:
			var L := cp.distance_to(bersaglio); var n := maxi(2, ceili(L / 0.8))
			for s in range(1, n):  # dal personaggio verso la camera
				var q: Vector3 = bersaglio.lerp(cp, float(s) / n)
				for e in cand:
					if q.y < e[2] + 0.3 and (e[3] as Rect2).has_point(Vector2(q.x, q.z)) and Geometry2D.is_point_in_polygon(Vector2(q.x, q.z), e[1]):
						occ[e[0]] = true
	# 0.14.1: il tetto sotto cui stai: la cabina, la soletta e il gazebo di piazza Cantareddu
	var pl = G.player.in_car if G.player.in_car else G.player; var cb = G.cabina_di(pl.x, pl.y)
	if cb != null: occ[cb.id] = true
	if not G.CT.is_empty() and G.ct_in(pl.x, pl.y): 
		var st: Array = G._ct_stato()
		if st[0]: occ[ID_SOLETTA] = true
		if st[1]: occ[ID_GAZEBO] = true
	for id in occ:
		if not _dir.has(id): _dir[id] = {a = 1.0, visto = 0.0, perso = 0.0}
	for id in _dir.keys():
		var st: Dictionary = _dir[id]
		if occ.has(id): st.visto += dt; st.perso = 0.0
		else: st.perso += dt; st.visto = 0.0 if st.perso > 0.3 else st.visto
		var voluto := DIR_A if (occ.has(id) and st.visto > 0.08) or (not occ.has(id) and st.perso <= 0.3 and st.a < 1.0) else 1.0
		st.a = move_toward(st.a, voluto, dt * (1.0 - DIR_A) / 0.25)
		if st.a >= 1.0 and not occ.has(id): _dir.erase(id)
	if _dir.size() > 4:  # i più trasparenti restano
		var ks := _dir.keys(); ks.sort_custom(func(x, y) -> bool: return _dir[x].a < _dir[y].a)
		for id in ks.slice(4): _dir.erase(id)

## 0.13.1: un palazzo sta tra la camera e il punto p (m del 3D)? Per le scritte dei locali
func coperto(p: Vector3, cp := Vector3.INF, solo_terra := false) -> bool:
	if cp == Vector3.INF: cp = cam.global_position
	var box := Rect2(Vector2(cp.x, cp.z), Vector2.ZERO).expand(Vector2(p.x, p.z)).grow(1.0)
	var L := cp.distance_to(p); var n := maxi(2, ceili(L / 1.0))
	if not in_int:  # 0.13.5: anche una terrazza (entro 12 m: più in là la linea è già alta)
		for s in range(2, mini(n, 13)):
			var q := p.lerp(cp, float(s) / n)
			if _alt((q.x + O.x) * G.PXM, (q.z + O.y) * G.PXM) > q.y: return true
	if solo_terra: return false
	for k in blocchi:
		var bx: int = k % 100000; var by: int = k / 100000
		if not Rect2(bx * BLK / G.PXM - O.x, by * BLK / G.PXM - O.y, BLK / G.PXM, BLK / G.PXM).grow(150.0).intersects(box): continue
		for e in blocchi[k].get("edif", []):
			if not (e[3] as Rect2).intersects(box): continue
			for s in range(1, n):
				var q: Vector3 = p.lerp(cp, float(s) / n)
				if q.y < e[2] and (e[3] as Rect2).has_point(Vector2(q.x, q.z)) and Geometry2D.is_point_in_polygon(Vector2(q.x, q.z), e[1]): return true
	return false

## luce del giorno (calda, da nord-ovest, ombre lunghe) o del tramonto (bassa e arancione, come la foto di Gem)
func _luce() -> void:
	sera = G.citta3d == 2 and not G.ed_on  # 0.13.7: nell'editor è sempre mezzogiorno
	var elev := deg_to_rad(19.0 if sera else (62.0 if G.ed_on else 38.0))
	var az := deg_to_rad(-135.0 if not sera else -112.0)  # da nord-ovest (in alto a sinistra); al tramonto più da ovest
	var dir := Vector3(-cos(az), 0, -sin(az)) * cos(elev) + Vector3(0, -sin(elev), 0)  # verso dove va la luce
	sole.basis = Basis.looking_at(dir, Vector3.UP if absf(dir.y) < .99 else Vector3.FORWARD)
	sole.light_color = Color("#ffb877") if sera else Color("#fff8ec" if G.ed_on else "#fff1d6")
	sole.light_energy = 2.3 if sera else 1.45
	env.ambient_light_color = Color("#a39ab8") if sera else Color("#c9c3b8")
	env.ambient_light_energy = 0.8 if sera else 0.78
	env.background_color = Color("#e0a07a") if sera else Color("#c8d2d6")  # 0.13.3: come la foschia
	env.fog_light_color = Color("#e0a07a") if sera else Color("#c8d2d6")
	for k in ["facciata", "tetto", "colore", "lucido", "alone"]: (M[k] as ShaderMaterial).set_shader_parameter("sera", 1.0 if sera else 0.0)
	vignetta.visible = not G.ed_on
	(vignetta.material_override as ShaderMaterial).set_shader_parameter("forza", 0.6 if sera else 0.42)

# ------------------------------------------------------------------ coordinate
func _alt(xpx: float, ypx: float) -> float: return G.quota(xpx, ypx) - q0
func _p3(xpx: float, ypx: float, su := 0.0) -> Vector3: return Vector3(xpx / G.PXM - O.x, _alt(xpx, ypx) + su, ypx / G.PXM - O.y)

# ------------------------------------------------------------------ ciuffi d'erba (G0.13)
## celle da 8 m attorno al giocatore (5×5), una nuova per fotogramma; solo qualità media e alta, non negli interni.
## Se il punto è erba lo decide lo shader col colore del 2D (c3d_ciuffi), come la grana del suolo.
const CIUFFI_CELLA := 8.0
const CIUFFI_R := 2
const CIUFFI_N := 160  # per cella; lo shader li tiene tutti entro 6 m dal giocatore, la metà oltre 18 m (0.13.1, prima 90 ovunque)
var _ciuffi := {}
var _ciuffo: ArrayMesh
var _mat_ciuffi: ShaderMaterial
## 0.13.3: le due fontane (l'acqua la muove lo shader c3d_acqua, circa 900 triangoli in tutto): una mesh ciascuna, fino a 160 m
var _acque: Array = []
func _fontane() -> void:
	if _acque.is_empty():
		var getti: Array = []
		for j in 6: getti.append([Vector2.ZERO, Vector2.from_angle(j / 6.0 * TAU + .3) * .8, .9, j * 1.3])
		_acque.append(_acqua(Vector2(G.CT_FONT.x, G.CT_FONT.y) * G.PXM, getti, 1.1, 1.0, 3))
		# 0.14.3: Fontana Grixoni, sei zampilli dai mascheroni alla vasca: [da, a, arco, fase, quota di partenza, quota d'arrivo]
		getti = []; var gx := Vector2(G.GRIX.x, G.GRIX.y); var y0: float = Piazze3D.grix_base(self).y - _p3(gx.x, gx.y).y
		for l: float in Piazze3D.MASCHERE: var f := 3.15 if absf(l) < 2 else 3.0; getti.append([(G.grix_mondo(f, l) - gx) / G.PXM, (G.grix_mondo(3.55, l) - gx) / G.PXM, .12, l, y0 + 1.0, y0 + .33])
		_acque.append(_acqua(gx, getti, .01, 1.0, 2)); _acque[-1].custom_aabb = AABB(Vector3(-6, -4, -6), Vector3(12, 9, 12))
	for m: MeshInstance3D in _acque: if m.visible: (m.material_override as ShaderMaterial).set_shader_parameter("tempo", fmod(G.time, 1000.0))
func _acqua(c: Vector2, getti: Array, fondo: float, fisso: float, gocce: int) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v := func(p: Vector3, uv: Vector2, k: float, fase: float, col := Color.BLACK, n := Vector3.UP) -> void:
		st.set_uv(uv); st.set_uv2(Vector2(k, fase)); st.set_color(col); st.set_normal(n); st.add_vertex(p)
	var q_c := _alt(c.x, c.y)
	var terra := func(x: float, z: float) -> float: return _alt(c.x + x * G.PXM, c.y + z * G.PXM) - q_c
	var piano := func(p: Vector3, r: float, k: float, fase: float) -> void:
		var n := 7 if k == 3.0 else 1  # il fondo segue la pendenza della piazza
		for iy in n:
			for ix in n:
				for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
					var uv := Vector2(ix + q[0], iy + q[1]) / n; var o := (uv * 2 - Vector2.ONE) * r
					v.call(p + Vector3(o.x, terra.call(p.x + o.x, p.z + o.y), o.y), uv, k, fase)
	piano.call(Vector3(0, .05, 0), fondo, 3.0, 0.0)
	for g in getti:
		var a := Vector3(g[0].x, terra.call(g[0].x, g[0].y), g[0].y); var b := Vector3(g[1].x, terra.call(g[1].x, g[1].y), g[1].y); var col := Color(g[2] / 4.0, 0, 0)
		if g.size() > 4: a.y = g[4]; b.y = g[5]
		var lato := (b - a).normalized().cross(Vector3.UP)
		for w: Vector3 in [lato * .08, Vector3(0, .08, 0)]:  # due nastri incrociati
			for i in 10:
				var t0 := i / 10.0; var t1 := (i + 1) / 10.0
				var p0 := a.lerp(b, t0); var p1 := a.lerp(b, t1); var s0 := w * (.6 + .9 * t0); var s1 := w * (.6 + .9 * t1)
				for q in [[p0 - s0, t0, 0], [p1 - s1, t1, 0], [p1 + s1, t1, 1], [p0 - s0, t0, 0], [p1 + s1, t1, 1], [p0 + s0, t0, 1]]: v.call(q[0], Vector2(q[1], q[2]), 0.0, g[3], col)
		piano.call(Vector3(b.x, .07 if g.size() < 5 else b.y - terra.call(b.x, b.z) + .05, b.z), .55 if fisso == 0.0 else .28, 1.0, g[3])
		for i in gocce:
			var cg := Color(g[2] / 4.0, (i + .5) / gocce, a.distance_to(b) / 10.0); var d := (b - a).normalized()
			for q in [[-1, -1], [1, -1], [0, 1]]: v.call(a + Vector3(q[0] * .035, q[1] * .035, q[0] * .035), Vector2(.5, .5), 2.0, g[3], cg, d)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = _p3(c.x, c.y); mi.visibility_range_end = 160.0; mi.custom_aabb = AABB(Vector3(-fondo, 0, -fondo), Vector3(2 * fondo, 3, 2 * fondo))
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/c3d_acqua.gdshader"); m.set_shader_parameter("fisso", fisso)
	mi.material_override = m; add_child(mi); return mi
func _ciuffi_agg(xpx: float, ypx: float) -> void:
	if qualita < 1 or in_int:
		for k in _ciuffi: _ciuffi[k].queue_free()
		_ciuffi.clear(); return
	if not _ciuffo:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 6:  # sei fili, larghi 5 cm alla base, piegati in fuori; il colore rosso = altezza (0 base, 1 punta)
			var a := i * TAU / 6 + .4; var d := Vector3(cos(a), 0, sin(a)); var lato := Vector3(-d.z, 0, d.x) * .04
			var b := d * .05; var punta := d * (.12 + .05 * (i % 2)) + Vector3(0, .22 + .04 * (i % 3), 0)
			for v in [[b - lato, 0.0], [b + lato, 0.0], [punta, 1.0]]: st.set_color(Color(v[1], 0, 0)); st.set_normal(Vector3.UP); st.add_vertex(v[0])
		_ciuffo = st.commit()
		_mat_ciuffi = ShaderMaterial.new(); _mat_ciuffi.shader = load("res://shaders/c3d_ciuffi.gdshader")
		suolo.aggiungi_mat(_mat_ciuffi)
	_mat_ciuffi.set_shader_parameter("tempo", G.time)
	var pc := _p3(xpx, ypx); _mat_ciuffi.set_shader_parameter("centro", Vector2(pc.x, pc.z))
	var c := Vector2i(floori(xpx / G.PXM / CIUFFI_CELLA), floori(ypx / G.PXM / CIUFFI_CELLA))
	for k in _ciuffi.keys():
		if absi(k.x - c.x) > CIUFFI_R + 1 or absi(k.y - c.y) > CIUFFI_R + 1: _ciuffi[k].queue_free(); _ciuffi.erase(k)
	for r in CIUFFI_R + 1:  # dalla cella del giocatore in fuori
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var k := c + Vector2i(dx, dy)
				if _ciuffi.has(k): continue
				var rng := RandomNumberGenerator.new(); rng.seed = hash(k)
				var tr: Array[Transform3D] = []
				for i in CIUFFI_N:
					var px := (k.x + rng.randf()) * CIUFFI_CELLA * G.PXM; var py := (k.y + rng.randf()) * CIUFFI_CELLA * G.PXM
					var s := rng.randf_range(.7, 1.35); var ang := rng.randf() * TAU
					var dentro := false  # niente ciuffi dentro gli edifici (si vedrebbero quando il palazzo si dirada)
					for f in G.bcell(px, py):
						var bb: Array = f.bb
						if px > bb[0] and px < bb[2] and py > bb[1] and py < bb[3] and G.pip_f(f, px, py): dentro = true; break
					if not dentro and not G.senza_ciuffi(px, py): tr.append(Transform3D(Basis(Vector3.UP, ang).scaled(Vector3(s, s, s)), _p3(px, py)))
				var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _ciuffo; mm.instance_count = tr.size()
				for i in tr.size(): mm.set_instance_transform(i, tr[i])
				var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = _mat_ciuffi
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = 40.0
				add_child(mi); _ciuffi[k] = mi; mi.visible = ed_arr or not G.ed_on
				return
# ------------------------------------------------------------------ camera e riquadro del suolo
## sbronza e fumo in 3D (G0.11): niente lettura dello schermo (hint_screen_texture sopra il 3D, su vari telefoni dava lo schermo
## nero per tutta la durata). I colori passano dall'ambiente 3D: saturazione, luminosità, contrasto e la tinta che gira con una
## tabella di colori 4×4×4 (la rotazione della tinta è lineare, bastano pochi punti); la sfocatura della sbronza è la profondità
## di campo oltre il personaggio. L'ondeggiamento resta quello della camera (camera_rot/camera_scala), le allucinazioni sono nell'HUD.
var _fx_tinta := 999.0; var _fx_lut: ImageTexture3D; var _fx_att: CameraAttributesPractical
func _effetti() -> void:
	var fx: Dictionary = G.fx
	if not fx.on or G.ed_on:
		if env.adjustment_enabled: env.adjustment_enabled = false; cam.attributes = null; _fx_tinta = 999.0
		return
	var k: float = fx.forza
	env.adjustment_enabled = true
	env.adjustment_saturation = lerpf(1.0, fx.sat, k); env.adjustment_brightness = lerpf(1.0, fx.bright, k); env.adjustment_contrast = 1.0 + 0.08 * k
	var tinta: float = fx.hue * k
	if absf(tinta - _fx_tinta) > 1.5:
		_fx_tinta = tinta
		var a := deg_to_rad(tinta); var cs := cos(a); var sn := sin(a)
		var m := Basis(Vector3(0.213 + cs * 0.787 - sn * 0.213, 0.715 - cs * 0.715 - sn * 0.715, 0.072 - cs * 0.072 + sn * 0.928),
			Vector3(0.213 - cs * 0.213 + sn * 0.143, 0.715 + cs * 0.285 + sn * 0.140, 0.072 - cs * 0.072 - sn * 0.283),
			Vector3(0.213 - cs * 0.213 - sn * 0.787, 0.715 - cs * 0.715 + sn * 0.715, 0.072 + cs * 0.928 + sn * 0.072))
		var imgs: Array[Image] = []
		for b in 4:
			var im := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
			for g in 4:
				for r in 4:
					var c := Vector3(r, g, b) / 3.0; var o := Vector3(m.x.dot(c), m.y.dot(c), m.z.dot(c)).clamp(Vector3.ZERO, Vector3.ONE)
					im.set_pixel(r, g, Color(o.x, o.y, o.z))
			imgs.append(im)
		if _fx_lut == null: _fx_lut = ImageTexture3D.new(); _fx_lut.create(Image.FORMAT_RGBA8, 4, 4, 4, false, imgs)
		else: _fx_lut.update(imgs)
		env.adjustment_color_correction = _fx_lut
	if fx.blur > 0.05:
		if _fx_att == null: _fx_att = CameraAttributesPractical.new(); _fx_att.dof_blur_far_enabled = true
		var d := cam.position.distance_to(_pp(G.cam_x, G.cam_y))
		_fx_att.dof_blur_far_distance = d * 1.05; _fx_att.dof_blur_far_transition = d * 0.6; _fx_att.dof_blur_amount = clampf(fx.blur * 0.06, 0.0, 0.1)
		cam.attributes = _fx_att
	elif cam.attributes: cam.attributes = null

## 0.13.7: camera dell'editor. Il perno T è il centro dello schermo, mai il personaggio. Se con quell'inclinazione la camera finirebbe dentro
## una collina si alza quanto basta, senza toccare `incl` (che resta quella scelta)
var _cam_gioco := {}   # la camera di gioco com'era all'apertura dell'editor
var _era_ed := false
var _ed_i := 0.0
func _editor_entra_esce() -> void:
	_era_ed = G.ed_on
	if G.ed_on: _cam_gioco = {giro = giro, incl = incl, avanti = _avanti, alza = alza, ty = _ty, corto = _corto, pos = Vector2(G.player.x, G.player.y)}; _ed_i = deg_to_rad(incl)
	elif _cam_gioco and not is_nan(_ty) and _cam_gioco.pos.distance_to(Vector2(G.cam_x, G.cam_y)) < 5.0:  # chiuso senza spostarsi: torna com'era
		giro = _cam_gioco.giro; incl = _cam_gioco.incl; _avanti = _cam_gioco.avanti; alza = _cam_gioco.alza; _ty = _cam_gioco.ty; _corto = _cam_gioco.corto; _ult = Vector2(G.cam_x, G.cam_y)
	else: _ty = NAN
	_luce(); sole.shadow_enabled = Q.ombre and not G.ed_on; ed_mostra(ed_pal, ed_arr)
## 0.13.7: cosa si vede nell'editor. pal: palazzi pieni (1), a puntini (0,3), spariti (0); arr: alberi e arredi
var ed_pal := 1.0
var ed_arr := true
func ed_mostra(pal: float, arr: bool) -> void:
	ed_pal = pal; ed_arr = arr
	RenderingServer.global_shader_parameter_set("ed_case", pal if G.ed_on else 1.0)
	for b in blocchi.values(): _arredi_di(b.n)
	for k in _ciuffi: _ciuffi[k].visible = arr or not G.ed_on
	_pieni()
func _arredi_di(n: Node3D) -> void:
	for mi in n.get_children(): if mi is MultiMeshInstance3D or mi.has_meta("arredo"): mi.visible = ed_arr or not G.ed_on
func _terra_a(p: Vector3) -> float: return _alt((p.x + O.x) * G.PXM, (p.z + O.y) * G.PXM)
func _incl_libera(T: Vector3, gb: Basis, d: float, i: float) -> float:
	while i > 0.0:
		var p := T + gb * (Vector3(0, cos(i), sin(i)) * d)
		if p.y > _terra_a(p) + 2.0: return i
		i -= deg_to_rad(2.0)
	return 0.0

const R_BLOCCHI := 280.0  # m attorno al bersaglio coperti dai blocchi 3D
func _camera() -> void:
	var vs := get_viewport().get_visible_rect().size
	var vert := vs.y > vs.x
	cam.keep_aspect = Camera3D.KEEP_WIDTH if vert else Camera3D.KEEP_HEIGHT
	cam.fov = fov
	if G.ed_on != _era_ed: _editor_entra_esce()
	# stessa scala del 2D sul bersaglio: il lato corto dello schermo copre gli stessi metri
	var corto_v := minf(G.W, G.H) / (G.cam_z * (1.0 if G.ed_on else G.camera_scala())) / G.PXM
	var Tv := _pp(G.cam_x, G.cam_y, 0.0 if G.ed_on else G.alza(G.player))
	# G0.13: quota e zoom morbidi (zona morta di 0,4 m, poi 1 - exp(-k dt): uguale a 30 e a 60 fps); di colpo dopo un salto
	var dt := get_process_delta_time()
	var pos := Vector2(G.cam_x, G.cam_y)
	var salto: bool = is_nan(_ty) or pos.distance_to(_ult) > 30.0 * G.PXM or in_int != _ult_int
	_gira(dt, salto)
	G.giro_cam = giro
	var av := 1.0 if spalle() else 0.0
	_avanti = av if salto else _avanti + (av - _avanti) * (1.0 - exp(-4.0 * dt))
	if salto:
		_ty = Tv.y; _corto = corto_v
		if not incl_fisso: incl = incl_voluta()
	else:
		var e := Tv.y - _ty
		if G.ed_on: _ty += e * (1.0 - exp(-4.0 * dt))  # 0.13.7: sopra un muraglione la vista sale piano, senza scatti
		elif absf(e) > 0.4: _ty += (e - signf(e) * 0.4) * (1.0 - exp(-3.0 * dt))
		_corto += (corto_v - _corto) * (1.0 - exp(-(16.0 if G.ed_on else 5.0) * dt))
		if not incl_fisso: incl += (incl_voluta() - incl) * (1.0 - exp(-9.0 * dt))
	_ult = pos; _ult_int = in_int
	var corto := _corto
	var T := Vector3(Tv.x, _ty, Tv.z)
	var d := corto / 2.0 / tan(deg_to_rad(fov) / 2.0)
	var mc := _mira_camera(dt, d, deg_to_rad(maxf(incl - alza, 0.0)), vs); var mk := smoothstep(0.0, 1.0, _mira_k)
	if mc.size(): d = lerpf(d, mc.d, mk); corto = d * 2.0 * tan(deg_to_rad(fov) / 2.0); T += Vector3(mc.s.x, 0, mc.s.y) * mk
	var gb := Basis(Vector3.UP, giro)
	# il bersaglio va avanti lungo lo schermo: il personaggio scende al 63% dell'altezza
	var fw := gb * Vector3(0, 0, -1) * (_avanti * 0.13 * corto * (vs.y / vs.x if vert else 1.0))
	if mc.size(): fw = fw.lerp(gb * Vector3(0, 0, -1) * mc.av * cos(deg_to_rad(maxf(incl - alza, 0.0))), mk)
	_alzata(dt, T, fw, d, gb, salto)
	var i := deg_to_rad(maxf(incl - alza, 0.0))
	if G.ed_on:
		fw = Vector3.ZERO; _avanti = 0.0; alza = 0.0; i = deg_to_rad(incl)
		_ed_i = i if salto else _ed_i + (_incl_libera(T, gb, d, i) - _ed_i) * (1.0 - exp(-14.0 * dt)); i = _ed_i
	cam.near = maxf(0.5, d * 0.08)
	T += fw / maxf(cos(i), 0.3)
	cam.position = T + gb * (Vector3(0, cos(i), sin(i)) * d)
	if G.ed_on: cam.position.y = maxf(cam.position.y, _terra_a(cam.position) + 1.0)
	cam.look_at(T, gb * Vector3(0, 0, -1))
	if G.pv != null and in_int: Palazzetto3D.camera(self, G, cam, vs, dt)  # 0.17.0
	if occhio.size() == 6:  # 0.14.3, solo per le foto: camera in un punto qualunque (--occhio=x,y,quota,x,y,quota in metri e quote vere)
		cam.position = Vector3(occhio[0] - O.x, occhio[2] - q0, occhio[1] - O.y); cam.look_at(Vector3(occhio[3] - O.x, occhio[5] - q0, occhio[4] - O.y)); cam.near = .2; cam.fov = 62
	var r: float = 0.0 if G.ed_on else G.camera_rot()
	if r != 0.0: cam.rotate_object_local(Vector3(0, 0, 1), -r)
	var sc: Vector2 = G.scossa_ora(); cam.h_offset = sc.x * d * .012; cam.v_offset = sc.y * d * .012  # 0.14.0: colpi delle risse
	env.fog_depth_begin = d * 1.15; env.fog_depth_end = d * 3.2
	sole.directional_shadow_max_distance = d * maxf(Q.ombra_d, .5)
	cam.far = d * maxf(Q.lontano, 1.5 + 4.0 * sin(i))
	if i > deg_to_rad(20.0):  # vista inclinata: la nebbia parte più lontano (il fondo è più distante)
		# 0.13.3: la foschia si chiude dove finiscono i blocchi (R_BLOCCHI oltre il bersaglio), del colore dello sfondo: niente bordo netto;
		# quello che sta oltre non si disegna
		var fine := minf(d * (3.2 + 1.4 * sin(i)), Vector2(d * cos(i), d * sin(i) + R_BLOCCHI).length())
		env.fog_depth_begin = maxf(d * 1.1, fine * 0.45); env.fog_depth_end = fine
		cam.far = fine * 1.03
	env.fog_depth_curve = 1.8 if i > deg_to_rad(20.0) else 1.0
	env.fog_density = 1.0 if i > deg_to_rad(20.0) else (0.55 if sera else 0.35)
	env.fog_enabled = not G.ed_on
	if G.ed_on: cam.far = maxf(d * 4.0, d + 900.0)  # 0.13.7: niente foschia, si vede fino ai bordi
	# riquadro del suolo: dove i raggi degli angoli dello schermo toccano il piano del bersaglio, più un margine.
	# G0.13: col disegno 2D si copre al massimo R metri intorno al bersaglio (vicino resta nitido); oltre, la mappa piccola sotto
	# la nebbia. I blocchi 3D invece arrivano fin dove si vede (rect_blocchi)
	var a := Vector2(INF, INF); var b := Vector2(-INF, -INF)
	var ab := Vector2(INF, INF); var bb := Vector2(-INF, -INF)
	var R := corto * 1.7
	var quadro := spalle() or giro != 0.0  # 0.13.1: mentre gira il riquadro del suolo è un quadrato fisso attorno al bersaglio
	var rq := 0.0
	for c in [Vector2.ZERO, Vector2(vs.x, 0), vs, Vector2(0, vs.y), Vector2(vs.x / 2, 0)]:
		var o := cam.project_ray_origin(c); var n := cam.project_ray_normal(c)
		var t := (T.y - o.y) / minf(n.y, -0.05)
		var p := o + n * t
		var pb := Vector2(clampf(p.x, T.x - R_BLOCCHI, T.x + R_BLOCCHI), clampf(p.z, T.z - R_BLOCCHI, T.z + R_BLOCCHI))
		ab = ab.min(pb); bb = bb.max(pb)
		var pc := Vector2(clampf(p.x, T.x - R, T.x + R), clampf(p.z, T.z - R, T.z + R))
		a = a.min(pc); b = b.max(pc)
		rq = maxf(rq, minf(Vector2(p.x - T.x, p.z - T.z).length(), R))
	if occhio.size() == 6: var oc := Vector2(cam.position.x, cam.position.z) - Vector2(gb_occhio()) * 90; ab = oc - Vector2(150, 150); bb = oc + Vector2(150, 150)
	# le piastrelle si centrano un po' avanti nel verso della camera (nelle viste inclinate si vede più lontano davanti che dietro)
	var ce := T + gb * Vector3(0, 0, -1) * ((60.0 if G.ed_on else 28.0) * sin(i))
	_centro_suolo = (Vector2(ce.x, ce.z) + O) * G.PXM
	if quadro: a = Vector2(T.x, T.z) - Vector2(rq, rq); b = Vector2(T.x, T.z) + Vector2(rq, rq)
	rect_blocchi = Rect2((ab + (Vector2.ZERO if in_int else O)) * G.PXM, (bb - ab) * G.PXM)
	var m := (b - a) * 0.04 + Vector2(3, 3)
	a -= m; b += m
	if not in_int:
		rect_vista = Rect2((a + O) * G.PXM, (b - a) * G.PXM)
		G.vista3d = rect_vista.grow(rect_vista.size.x * 0.03)
	else: _vista_interno(a, b, vs, corto)
	M.suolo.set_shader_parameter("vista_on", 1.0 if in_int else 0.0); sotto.visible = not in_int
	if not M.has("mappa") and G.m3d and G.m3d.tex_mappa:
		M.mappa = true
		for mz in [M.suolo, M.suolo_b]: mz.set_shader_parameter("mappa", G.m3d.tex_mappa); mz.set_shader_parameter("mappa_rect", Vector4(-O.x, -O.y, G.WX / G.PXM, G.WY / G.PXM))
func gb_occhio() -> Vector2: return Vector2(cam.basis.z.x, cam.basis.z.z).normalized() if absf(cam.basis.z.y) < .9 else Vector2.ZERO
var _centro_suolo := Vector2.ZERO
func _vista_interno(a: Vector2, b: Vector2, vs: Vector2, corto: float) -> void:
	# il SubViewport ha una misura fissa (cambia solo con lo schermo o l'inclinazione): il riquadro prende le sue proporzioni
	var fis := get_tree().root.get_final_transform().get_scale().x * minf(vs.x, vs.y) / corto  # pixel per metro sullo schermo
	var voluto := Vector2i(clampi(int((b.x - a.x) * fis * Q.suolo), 256, 2048), clampi(int((b.y - a.y) * fis * Q.suolo), 256, 2048))
	if absf(voluto.x - vista.size.x) > vista.size.x * 0.2 or absf(voluto.y - vista.size.y) > vista.size.y * 0.2: vista.size = voluto
	var asp := float(vista.size.x) / vista.size.y
	var cen := (a + b) / 2; var sz := b - a
	if sz.x / sz.y < asp: sz.x = sz.y * asp
	else: sz.y = sz.x / asp
	a = cen - sz / 2
	var rp := Rect2(a * G.PXM, sz * G.PXM)  # px dell'interno (il 3D lì non ha l'origine della città)
	rect_vista = rp
	var s := vista.size.x / rp.size.x
	vista.canvas_transform = Transform2D(Vector2(s, 0), Vector2(0, s), -rp.position * s)
	G.vista3d = rp.grow(rp.size.x * 0.03)  # il 2D disegna un po' di più: il riquadro del prossimo fotogramma si sposta di poco
	M.suolo.set_shader_parameter("vista_rect", Vector4(a.x, a.y, sz.x, sz.y))

# ------------------------------------------------------------------ blocchi da 250 m
func _blocchi() -> void:
	if G.ed_terra: return  # 0.13.6: l'editor sta per cambiare il terreno, nessun thread deve leggerlo
	if _terra_id >= 0: return
	var f := Engine.get_process_frames()
	for k: int in da_rifare.keys():  # 0.13.6: blocchi toccati dall'editor: si rifanno interi, quello vecchio resta finché il nuovo è pronto
		if not blocchi.has(k): da_rifare.erase(k)
		elif not compiti.has(k) and compiti.size() < 2: da_rifare.erase(k); compiti[k] = WorkerThreadPool.add_task(_calcola_blocco.bind(k), false, "città 3D")
	var r := (rect_blocchi if rect_blocchi.has_area() else rect_vista).grow(400.0)
	for by in range(floori(r.position.y / BLK), floori(r.end.y / BLK) + 1):
		for bx in range(floori(r.position.x / BLK), floori(r.end.x / BLK) + 1):
			var k := by * 100000 + bx
			if blocchi.has(k): blocchi[k].t = f
			elif not compiti.has(k) and compiti.size() < 3:
				compiti[k] = WorkerThreadPool.add_task(_calcola_blocco.bind(k), false, "città 3D")
	# 0.13.3: precarico nella direzione di marcia (3 s avanti, al massimo un blocco), quando non c'è altro da calcolare
	var v := Vector2(G.player.in_car.vx, G.player.in_car.vy) * 3.0 if G.player.in_car else Vector2.ZERO
	if v.length() > 300.0 and compiti.is_empty():
		var r2 := Rect2(r.position + v.limit_length(BLK), r.size)
		for by in range(floori(r2.position.y / BLK), floori(r2.end.y / BLK) + 1):
			for bx in range(floori(r2.position.x / BLK), floori(r2.end.x / BLK) + 1):
				var k := by * 100000 + bx
				if blocchi.has(k): blocchi[k].t = f
				elif not compiti.has(k) and compiti.size() < 2: compiti[k] = WorkerThreadPool.add_task(_calcola_blocco.bind(k), false, "città 3D")
	if blocchi.size() > Q.blocchi + 4:  # +4: quelli dietro restano un po' (se ci si gira non si rifanno); via uno per fotogramma
		var ks := blocchi.keys(); ks.sort_custom(func(x, y) -> bool: return blocchi[x].t < blocchi[y].t)
		for k in ks.slice(0, 1):
			if blocchi[k].t < f - 2: G.ev("blocco tolto"); (blocchi[k].n as Node).queue_free(); blocchi.erase(k)

## 0.13.3 (DebugShot): distanza in m tra il terreno 3D del blocco del giocatore e la sua quota (NAN se il blocco non c'è)
func scarto_suolo() -> float:
	var o = G.player.in_car if G.player.in_car else G.player
	var k: int = floori(o.y / BLK) * 100000 + floori(o.x / BLK)
	if not blocchi.has(k): return NAN
	var v := PackedVector3Array()
	for mi in (blocchi[k].n as Node).get_children(): if mi.has_meta("terra"): v.append_array(mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	var q := Vector2(o.x / G.PXM - O.x, o.y / G.PXM - O.y); var best := INF; var y := 0.0
	for p in v:
		var dd := Vector2(p.x, p.z).distance_squared_to(q)
		if dd < best: best = dd; y = p.y
	return absf(y - _alt(o.x, o.y))
## 0.13.3: il blocco arriva dal thread già fatto (_costruisci: mesh, MultiMesh e nodi); qui si aggancia soltanto alla scena
func blocchi_pronti() -> bool: return in_int or (compiti.is_empty() and fatti.is_empty())
func _raccogli() -> void:
	mutex.lock()
	var d = fatti.pop_front() if fatti.size() else null
	mutex.unlock()
	if d == null: return
	var t0 := Time.get_ticks_usec()
	var k: int = d.k
	if compiti.has(k): WorkerThreadPool.wait_for_task_completion(compiti[k]); compiti.erase(k)
	var n: Node3D = d.n
	if (d.q == 0) != (qualita == 0): n.free(); return  # qualità cambiata mentre si calcolava: si rifà
	add_child(n)
	if in_int: n.visible = false; _nascosti_int.append(n)  # dentro un edificio la città non si vede
	for pz in d.pezzi:  # G0.12: pezzi del catalogo posati con l'editor
		var sc = _pezzo_scena(pz[0])
		if sc == null: continue
		var ist: Node3D = sc.instantiate(); ist.transform = pz[1]; ist.set_meta("arredo", true); n.add_child(ist)
	if G.ed_on and not ed_arr: _arredi_di(n)
	portici.append_array(d.nodi_portici)
	if blocchi.has(k): (blocchi[k].n as Node).queue_free()
	blocchi[k] = {n = n, t = Engine.get_process_frames(), tri = d.tri, edif = d.edif, tess = d.tess, q = d.q, celle = d.celle, terra = d.nodi_terra}
	_pieni(); _carte_n = -1  # 0.14.1: un blocco rifatto ha alberi nuovi (stesso numero di blocchi: le carte restavano quelle vecchie)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	G.ev("blocco messo in scena %.1f ms" % ms)
	if G._prova: print("Città3D: blocco %d calcolato in %.0f ms (terreno %.0f), %d triangoli di suolo" % [k, d.ms, d.ms_t, d.tri.suolo])
	if ms > 2.0: print("Città3D: blocco %d messo in scena in %.1f ms" % [k, ms])

## 0.13.6: l'editor cambia il terreno. Prima (terra_subito) solo i quarti di blocco, i muri, le ringhiere e le scale nel riquadro toccato,
## in un thread; poi (rifai_blocchi, quando chi modifica si ferma) i blocchi interi: case, porte, alberi e arredi alla quota nuova
var da_rifare := {}
var _terra_id := -1
var _terra_f: Array = []
var terra_ms := 0.0
func libera_terreno() -> bool: return compiti.is_empty() and _terra_id < 0
func terra_subito(r: Rect2) -> void:
	var L: Array = []
	for k: int in blocchi:
		var bx := k % 100000; var by := k / 100000; var q: Array = []
		for i in NTERRA * NTERRA: if _r_terra(bx, by, i).grow(50).intersects(r): q.append(i)
		if q.size() or Rect2(bx * BLK, by * BLK, BLK, BLK).grow(600).intersects(r): L.append([k, q])
	# un compito per piastra di terreno e uno per i muri di ogni blocco: si dividono tra i processori
	var J: Array = []; _terra_f.clear()
	for e in L: for i: int in e[1] + [-1]: J.append([e[0], i]); _terra_f.append(null)
	if J.size(): _terra_t0 = Time.get_ticks_usec(); _terra_id = WorkerThreadPool.add_group_task(_calcola_terra.bind(J), J.size(), -1, true, "terreno dell'editor")
var _terra_t0 := 0
func _calcola_terra(n: int, J: Array) -> void:
	var k: int = J[n][0]; var i: int = J[n][1]; var bx := k % 100000; var by := k / 100000; var d := {k = k, terra = {}, parti = []}
	if i >= 0: d.terra[i] = _terra(bx, by, i)
	else:
		var terr := Arr.new(); terr.uv = true; var ferro := Arr.new(); ferro.uv = true; var sca := Arr.new()
		_scale3d(bx, by, sca, ferro); var orli := Arr.new(); orli.uv = true; Terrazze3D.muri(G, Vector3(O.x, q0, O.y), k, terr, ferro, orli); var pia := Arr.new(); Piazze3D.bordo(G, self, k, terr, pia, ferro)
		d.parti = [[terr.arrays(), M.muro, true], [orli.arrays(), M.muro, false, ORLI_FINE], [pia.arrays(), M.sotto, true], [ferro.arrays(), M.ferro, false], [sca.arrays(), M.scale, true]]
	_terra_f[n] = d
func _raccogli_terra() -> void:
	if _terra_id < 0 or not WorkerThreadPool.is_group_task_completed(_terra_id): return
	WorkerThreadPool.wait_for_group_task_completion(_terra_id); _terra_id = -1; terra_ms = (Time.get_ticks_usec() - _terra_t0) / 1000.0
	for d in _terra_f:
		if not blocchi.has(d.k): continue
		var B: Dictionary = blocchi[d.k]; var n: Node3D = B.n; var bx: int = d.k % 100000; var by: int = d.k / 100000
		for mi in n.get_children():
			if mi.has_meta("terra") and d.terra.has(mi.get_meta("quarto")):
				var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d.terra[mi.get_meta("quarto")]); mi.mesh = am
				for t: Array in B.terra: if t[1] == mi: t[2] = am; t[3] = null  # terreno cambiato: resta la maglia piena
			elif d.parti and mi.has_meta("m") and mi.get_meta("m") in [M.muro, M.ferro, M.scale, M.sotto]:
				for c in B.celle: c[2].erase(mi)
				mi.queue_free()
		for L in d.parti: _metti_celle(n, L, bx * BLK / G.PXM - O.x, by * BLK / G.PXM - O.y, B.celle)
	_terra_f.clear()
func rifai_blocchi(r: Rect2) -> void:
	for k: int in blocchi: if Rect2(k % 100000 * BLK, k / 100000 * BLK, BLK, BLK).grow(50).intersects(r): da_rifare[k] = true
## i triangoli di un materiale, divisi per cella, dentro il nodo del blocco
const ORLI_FINE := 95.0  # m: gli orli dei muraglioni più in là sono meno di un pixel
func _metti_celle(n: Node3D, L: Array, ox: float, oz: float, celle: Array) -> void:
	var P := _dividi(L[0], ox, oz, N_CELLE)
	for c in P:
		var mi := _mesh(n, P[c], L[1], L[2])
		if mi and L.size() > 3: mi.visibility_range_end = L[3]
		if mi: mi.set_meta("m", L[1]); mi.material_override = PIENI.get(L[1]) if not celle[c][1] else L[1]; if PIENI.has(L[1]): celle[c][2].append(mi)

## 0.13.3: celle dentro il blocco (la metà per suolo e arredi), così quello che sta di lato o dietro la camera non si disegna.
## Misure in docs/prestazioni-0.13.3.md; --celle=N per provarne altre
var N_CELLE := 4
func _cella(x: float, z: float, ox: float, oz: float, n: int) -> int:
	var l := BLK / G.PXM / n
	return clampi(int((z - oz) / l), 0, n - 1) * n + clampi(int((x - ox) / l), 0, n - 1)
## divide i triangoli (senza indici) per cella, a tratti: i triangoli di una casa stanno di fila
func _dividi(a: Array, ox: float, oz: float, n: int) -> Dictionary:
	var out := {}
	if a.is_empty(): return out
	var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var campi: Array = []
	for f in a.size(): if a[f] != null: campi.append(f)
	var da := 0; var cc := -1; var t := 0
	while t <= V.size():
		var c := -2
		if t < V.size(): var m := (V[t] + V[t + 1] + V[t + 2]) / 3.0; c = _cella(m.x, m.z, ox, oz, n)
		if c != cc:
			if t > da:
				if not out.has(cc):
					var b := []; b.resize(a.size())
					for f in campi: b[f] = a[f].slice(0, 0)
					out[cc] = b
				for f in campi: out[cc][f].append_array(a[f].slice(da, t))
			da = t; cc = c
		t += 3
	return out
## una MultiMesh dai suoi [Transform3D, Color]: tutto in un buffer solo (custom: il colore va in INSTANCE_CUSTOM)
func _multi(mesh: Mesh, lista: Array, custom: bool, s := 1.0) -> MultiMeshInstance3D:
	var b := PackedFloat32Array(); b.resize(lista.size() * 16); var o := 0
	for e in lista:
		var t: Transform3D = e[0]; var c: Color = e[1]; var B := t.basis
		b[o] = B.x.x * s; b[o + 1] = B.y.x * s; b[o + 2] = B.z.x * s; b[o + 3] = t.origin.x
		b[o + 4] = B.x.y * s; b[o + 5] = B.y.y * s; b[o + 6] = B.z.y * s; b[o + 7] = t.origin.y
		b[o + 8] = B.x.z * s; b[o + 9] = B.y.z * s; b[o + 10] = B.z.z * s; b[o + 11] = t.origin.z
		b[o + 12] = c.r; b[o + 13] = c.g; b[o + 14] = c.b; b[o + 15] = c.a
		o += 16
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = not custom; mm.use_custom_data = custom
	mm.mesh = mesh; mm.instance_count = lista.size(); mm.buffer = b
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm
	return mi
const TESSERA := 500.0
const ALB_R1 := 26.0
const ALB_LONTANO := 170.0  # m dalla camera: oltre, alberi a due palle (ALB_FINE = dove spariscono nella foschia)
const ALB_FINE := 420.0
const ARREDI_PICCOLI := ["porta_r", "canestro_r", "rete_r", "panchina", "tavolino", "cassonetto", "cespuglio"]  # a media distanza non si disegnano
const ARREDI_FINE := 150.0
const RETI := ["porta_r", "canestro_r", "rete_r"]  # 0.16.1: maglie (c3d_ringhiera)
## nel thread: il nodo del blocco con dentro tutto. Non legge niente dal RenderingServer (aspetterebbe il thread principale).
## d.celle = [rettangolo in px, coi puntini?, nodi]: _pieni sceglie il materiale coi puntini solo per le celle attorno al giocatore
func _costruisci(d: Dictionary, q: int) -> void:
	var k: int = d.k; var bx: int = k % 100000; var by: int = k / 100000
	var ox := bx * BLK / G.PXM - O.x; var oz := by * BLK / G.PXM - O.y
	var QQ: Dictionary = QUALITA[q]
	var n := Node3D.new(); n.name = "B%d" % k; n.set_meta("blocco", k)
	var celle: Array = []
	for c in N_CELLE * N_CELLE:
		var l := BLK / N_CELLE
		celle.append([Rect2(bx * BLK + (c % N_CELLE) * l, by * BLK + (c / N_CELLE) * l, l, l), false, []])
	var meta := maxi(1, N_CELLE / 2)  # arredi e cespugli: celle doppie (sono pochi)
	for c in meta * meta:
		var l := BLK / meta
		celle.append([Rect2(bx * BLK + (c % meta) * l, by * BLK + (c / meta) * l, l, l), false, []])
	var metti := func(mi: GeometryInstance3D, m: Material, c: int) -> void:
		n.add_child(mi); mi.set_meta("m", m); mi.material_override = PIENI.get(m, m)
		if PIENI.has(m): celle[c][2].append(mi)
	d.nodi_terra = []
	for i in d.terra.size():
		var mt := _mesh(n, d.terra[i], M.suolo, false); mt.set_meta("terra", true); mt.set_meta("quarto", i); mt.set_meta("m", M.suolo_b); mt.material_override = M.suolo
		var la: Array = d.terra_l[i]; var ml: ArrayMesh = null
		if la.size(): ml = ArrayMesh.new(); ml.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, la)
		celle.append([_r_terra(bx, by, i), false, [mt]]); d.nodi_terra.append([_r_terra(bx, by, i), mt, mt.mesh, ml])
	for L in [[d.muri, M.facciata, true], [d.tetti, M.tetto, true], [d.piatti, M.colore, true], [d.terr, M.muro, true], [d.orli, M.muro, false, ORLI_FINE], [d.det, M.colore, false, ORLI_FINE], [d.ferro, M.ferro, false], [d.scale, M.scale, true], [d.pia, M.sotto, true], [d.vetri, M.lucido, false], [d.traspa, M.vetro, false]]: _metti_celle(n, L, ox, oz, celle)
	var nt := func(a: Array) -> int: return 0 if a.is_empty() else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	var tri := {suolo = 0, palazzi = nt.call(d.muri) + nt.call(d.piatti), tetti = nt.call(d.tetti), oggetti = 0}
	for t in d.terra: tri.suolo += (t[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	var tess := {}
	for nome in d.ogg:
		var tr: Array = d.ogg[nome]
		if tr.is_empty(): continue
		var nuovi: bool = q >= 1 and (nome == "albero" or nome == "cespuglio")  # 0.13.2: alberi a carte (in qualità bassa i vecchi)
		var nn := N_CELLE if nome == "albero" else meta
		var G2 := {}  # [cella, forma] -> istanze
		for e in tr:
			var T: Transform3D = e[0]; var c := _cella(T.origin.x, T.origin.z, ox, oz, nn)
			var kk := c * 4 + (int(e[3]) if nuovi and nome == "albero" else 0)
			if not G2.has(kk): G2[kk] = []
			if nuovi and nome == "albero":
				G2[kk].append([e[4], e[2]])
				var tk := Vector2i(floori(e[5] / TESSERA), floori(e[6] / TESSERA))
				if not tess.has(tk): tess[tk] = []
				tess[tk].append([e[4], e[2], e[3], Vector2(e[5], e[6])])
			else: G2[kk].append([T, e[2] if nuovi else e[1]])
		for kk in G2:
			var c: int = kk / 4
			if nome != "albero": c += N_CELLE * N_CELLE
			if nuovi and nome == "albero":
				for v in [[mesh_alb[kk % 4][1], 0.0, ALB_LONTANO], [mesh_alb[kk % 4][2], ALB_LONTANO, ALB_FINE]]:
					var mi := _multi(v[0], G2[kk], true); mi.set_meta("albero", true)
					mi.visibility_range_begin = v[1]; mi.visibility_range_end = v[2]
					mi.visibility_range_begin_margin = 8.0 if v[1] > 0.0 else 0.0; mi.visibility_range_end_margin = 8.0
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if QQ.ombre_alberi and v[1] == 0.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					metti.call(mi, M.albero_l, c)
				tri.oggetti += _tri(mesh_alb[kk % 4][1]) * G2[kk].size()
				continue
			var me: Mesh = mesh_cesp3d if nuovi else mesh_ogg[nome]
			var mi := _multi(me, G2[kk], nuovi, veri.get(nome, 1.0))
			mi.set_meta("tipo", nome)
			if nuovi: mi.set_meta("albero", true)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # G0.11: niente ombre dagli oggetti piccoli
			if nome == "albero":
				if QQ.ombre_alberi: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				mi.visibility_range_end = ALB_FINE; mi.visibility_range_end_margin = 40.0  # G0.13: vista inclinata, lontano c'è la nebbia
			else: mi.set_meta("piccolo", nome in ARREDI_PICCOLI); mi.visibility_range_end = minf(QQ.ogg, ARREDI_FINE) if nome in ARREDI_PICCOLI else QQ.ogg; mi.visibility_range_end_margin = 10.0
			if veri.has(nome): n.add_child(mi); mi.set_meta("m", null)
			else: metti.call(mi, M.cesp if nuovi else (M.alone if nome == "alone" else (M.ferro if nome in RETI else M.colore)), c)
			tri.oggetti += _tri(me) * G2[kk].size()
	d.nodi_portici = []
	for p in d.portici:
		d.nodi_portici.append(_portico_mesh(n, p)); tri.palazzi += nt.call(p.muri) + nt.call(p.piatti); tri.tetti += nt.call(p.tetti)
	d.n = n; d.tri = tri; d.q = q; d.celle = celle
	d.tess = tess.keys().map(func(tk) -> Array: return [Rect2(tk.x * TESSERA, tk.y * TESSERA, TESSERA, TESSERA), tess[tk]])
## accende la mesh piena degli alberi solo nei quadrati vicini al bersaglio della camera (ogni 10 fotogrammi)
var alb_prova := ""  # DebugShot --alb-prova=lontani|vicini|nessuno|cespugli: misura delle parti degli alberi
var _carte: Array = []          # per forma: MultiMeshInstance3D con le carte degli alberi vicini
var _carte_c := Vector2.INF     # dove stava il bersaglio all'ultimo aggiornamento
var _carte_n := -1              # numero di blocchi all'ultimo aggiornamento
## le carte di foglie solo per gli alberi entro r1 (+3 m) dal bersaglio: una MultiMesh per forma, rifatta ogni 10 fotogrammi
## se il bersaglio si è spostato di 2 m o sono cambiati i blocchi
func alberi_visibili() -> void:
	for b in blocchi.values():
		for mi in (b.n as Node).get_children():
			if mi is MultiMeshInstance3D and mi.has_meta("albero"):
				var cesp: bool = mi.get_meta("m") == M.cesp
				mi.visible = alb_prova == "" or (alb_prova == "lontani" and not cesp) or (alb_prova == "cespugli" and cesp)
func _alberi_vicini() -> void:
	if _carte.is_empty():
		for f in 3:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = mesh_alb[f][0]
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = M.albero; mi.set_meta("albero", true)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); _carte.append(mi)
	if alb_prova != "": alberi_visibili()
	for mi in _carte: mi.visible = (alb_prova == "" or alb_prova == "vicini") and not in_int and (ed_arr or not G.ed_on)
	var c := Vector2(G.cam_x, G.cam_y)
	if c.distance_to(_carte_c) < 20.0 and blocchi.size() == _carte_n: return
	_carte_c = c; _carte_n = blocchi.size()
	var g := (ALB_R1 + 3.0) * G.PXM
	var L := [[], [], []]
	for b in blocchi.values():
		for t in b.get("tess", []):
			if not (t[0] as Rect2).grow(g).has_point(c): continue
			for e in t[1]:
				if (e[3] as Vector2).distance_squared_to(c) < g * g: L[e[2]].append(e)
	for f in 3:
		var mm: MultiMesh = _carte[f].multimesh
		mm.instance_count = L[f].size()
		for i in L[f].size(): mm.set_instance_transform(i, L[f][i][0]); mm.set_instance_custom_data(i, L[f][i][1])
## triangoli delle carte degli alberi vicini (pannello di debug, DebugShot)
func tri_alberi_vicini() -> int:
	var n := 0
	for mi in _carte: if mi.visible: n += _tri(mi.multimesh.mesh) * mi.multimesh.instance_count
	return n

func _mesh(n: Node3D, a: Array, m: Material, ombra := true) -> MeshInstance3D:
	if a.is_empty() or (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty(): return null
	var fl := 0
	if a.size() > Mesh.ARRAY_CUSTOM0 and a[Mesh.ARRAY_CUSTOM0] != null: fl = Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fl); am.surface_set_material(0, m)
	var mi := MeshInstance3D.new(); mi.mesh = am
	if not ombra: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	return mi

# ------------------------------------------------------------------ nel thread: un blocco
const Mobili3D := preload("res://scripts/Mobili3D.gd")
const Piazze3D := preload("res://scripts/Piazze3D.gd")
const Arredi3D := preload("res://scripts/Arredi3D.gd")
const Posti3D := preload("res://scripts/Posti3D.gd")
const Case3D := preload("res://scripts/Case3D.gd")
const Partenza3D := preload("res://scripts/Partenza3D.gd")
const Luoghi3D := preload("res://scripts/Luoghi3D.gd")  # 0.16.1
const Palazzetto3D := preload("res://scripts/Palazzetto3D.gd")  # 0.17.0
const Distributori3D := preload("res://scripts/Distributori3D.gd")  # 0.16.2
class Arr:
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var UV := PackedVector2Array()
	var UV2 := PackedVector2Array()
	var C := PackedColorArray()
	var uv := false
	var uv2 := false
	var ID := PackedFloat32Array()  # G0.13: numero dell'edificio (f.bi + 1, 0 = niente) per diradare il palazzo che copre
	var cur := 0.0
	## triangolo con la faccia davanti verso n (Godot: davanti in senso orario)
	func tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO, u2 := Vector2.ZERO) -> void:
		if (b - a).cross(c - a).dot(n) > 0: var t := b; b = c; c = t; var tu := ub; ub = uc; uc = tu
		V.append(a); V.append(b); V.append(c); ID.append(cur); ID.append(cur); ID.append(cur)
		for i in 3: N.append(n); C.append(col)
		if uv: UV.append(ua); UV.append(ub); UV.append(uc)
		if uv2: UV2.append(u2); UV2.append(u2); UV2.append(u2)
	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO, ud := Vector2.ZERO, u2 := Vector2.ZERO) -> void:
		tri(a, b, c, n, col, ua, ub, uc, u2); tri(a, c, d, n, col, ua, uc, ud, u2)
	## scatola orientata: centro della base, mezze misure, angolo
	func scatola(c: Vector3, hx: float, hz: float, h: float, ang: float, col: Color, scuro := 0.08) -> void:
		var u := Vector3(cos(ang), 0, sin(ang)); var w := Vector3(-sin(ang), 0, cos(ang))
		var P := func(sx: float, sz: float, y: float) -> Vector3: return c + u * sx * hx + w * sz * hz + Vector3(0, y, 0)
		var top := [P.call(-1, -1, h), P.call(1, -1, h), P.call(1, 1, h), P.call(-1, 1, h)]
		var bot := [P.call(-1, -1, 0), P.call(1, -1, 0), P.call(1, 1, 0), P.call(-1, 1, 0)]
		quad(top[0], top[1], top[2], top[3], Vector3.UP, col)
		for i in 4:
			var j := (i + 1) % 4
			var n: Vector3 = ((bot[i] + bot[j]) / 2 - c); n.y = 0; n = n.normalized()
			quad(bot[i], bot[j], top[j], top[i], n, col.darkened(scuro))
	## 0.14.1: aggiunge un modello fatto attorno all'origine, girato e inclinato (il numero dell'edificio è quello di qui)
	func metti(b: Arr, t: Transform3D) -> void:
		V.append_array(t * b.V); C.append_array(b.C)
		for n in b.N: N.append(t.basis * n)
		var k := ID.size(); ID.resize(V.size()); for i in range(k, V.size()): ID[i] = cur
	func arrays() -> Array:
		var a := []; a.resize(Mesh.ARRAY_MAX)
		if V.is_empty(): return []
		a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_COLOR] = C
		if uv: a[Mesh.ARRAY_TEX_UV] = UV
		if uv2: a[Mesh.ARRAY_TEX_UV2] = UV2
		a[Mesh.ARRAY_CUSTOM0] = ID
		return a

func _calcola_blocco(k: int) -> void:
	var t_b := Time.get_ticks_usec()
	var bx := k % 100000; var by := k / 100000
	var d := {k = k, ogg = {albero = [], cespuglio = [], lampione = [], panchina = [], tavolino = [], cassonetto = [], ombrellone = [], porta = [], porta_r = [], canestro = [], canestro_r = [], rete_t = [], rete_v = [], rete_r = [], alone = []}, portici = []}
	d.terra = []; d.terra_l = []  # 0.13.7: a piastre, ognuna con la maglia piena e (se conviene) quella larga
	for i in NTERRA * NTERRA:
		d.terra.append(_terra(bx, by, i)); var la := _terra(bx, by, i, TERRA_TOL) if _terrazze(bx * BLK, by * BLK) else []
		d.terra_l.append(la)
	d.ms_t = (Time.get_ticks_usec() - t_b) / 1000.0
	var muri := Arr.new(); muri.uv = true; muri.uv2 = true
	var tetti := Arr.new(); tetti.uv = true
	var piatti := Arr.new()
	var B: Dictionary = G.blk_feats.get(k, {})
	d.edif = []; var veri := []
	for f in B.get("edifici", []):
		if f.por: continue
		if is_same(f, G.TUN.get("f")): d.portici.append(_palazzo_tunnel(f)); d.edif.append_array(d.portici[-1].edif); continue  # 0.14.4
		if f.bi == G.SSEB_BI: continue  # 0.16.2: è un distributore (Distributori3D)
		if is_same(f, G.DUOMO.get("f")): continue  # ha il suo modello (Posti3D)
		if Partenza3D.VERI.has(int(f.bi)) and G.D.get("BH", {}).get(str(f.bi), {}).is_empty(): veri.append(f); continue  # 0.15.2: anche questi
		var id := float(f.bi + 1); muri.cur = id; tetti.cur = id; piatti.cur = id
		var top := _edificio(f, muri, tetti, piatti)
		if top > 0.0: d.edif.append(_ingombro(f, id, top))
	muri.cur = 0.0; tetti.cur = 0.0; piatti.cur = 0.0
	for t in B.get("te", []): if G.distr_di(t.cx, t.cy).is_empty(): _tettoia(t, piatti, d.ogg)
	for P in G.PORTICI:
		if floori(P.cx / BLK) == bx and floori(P.cy / BLK) == by: d.portici.append(_portico(P)); d.edif.append_array(d.portici[-1].edif)
	_alberi(bx, by, d.ogg, piatti)
	_strade(B.get("strade", []), d.ogg)
	_piazza(bx, by, piatti, d.ogg)
	_cantaro(bx, by, piatti, d.ogg)
	var traspa := Arr.new()
	for w in G.MURETTI3D:
		if floori((w[0] + w[2]) / 2 / BLK) == bx and floori((w[1] + w[3]) / 2 / BLK) == by: _muretto(piatti, w[0], w[1], w[2], w[3], w[4], w[5], Color(w[6]))
	d.pezzi = _editor3d(bx, by, piatti, d.ogg)
	var terr := Arr.new(); terr.uv = true; var ferro := Arr.new(); ferro.uv = true
	var sca := Arr.new(); _scale3d(bx, by, sca, ferro)
	_arredi_terrazze(bx, by, d.ogg)
	var vetri := Arr.new()
	_porte3d(bx, by, piatti, vetri)
	Arredi3D.blocco(self, bx, by, piatti, traspa, ferro, d.ogg)
	d.traspa = traspa.arrays()
	var orli := Arr.new(); orli.uv = true; Terrazze3D.muri(G, Vector3(O.x, q0, O.y), k, terr, ferro, orli); d.orli = orli.arrays()
	var pia := Arr.new(); Piazze3D.blocco(self, k, terr, piatti, pia, ferro, d.ogg, func(x: float, y: float) -> bool: return floori(x / BLK) == bx and floori(y / BLK) == by)
	var det := Arr.new(); Posti3D.blocco(self, d, terr, piatti, det, tetti, ferro, d.ogg, func(x: float, y: float) -> bool: return floori(x / BLK) == bx and floori(y / BLK) == by); Partenza3D.blocco(self, d, terr, piatti, det, tetti, ferro, d.ogg, func(x: float, y: float) -> bool: return floori(x / BLK) == bx and floori(y / BLK) == by); Luoghi3D.blocco(self, d, terr, piatti, det, tetti, ferro, d.ogg, func(x: float, y: float) -> bool: return floori(x / BLK) == bx and floori(y / BLK) == by); Partenza3D.palazzi(self, d, veri, muri, piatti, det, terr, tetti, ferro, d.ogg); d.det = det.arrays()
	Distributori3D.blocco(self, d, piatti, det, d.ogg, func(x: float, y: float) -> bool: return floori(x / BLK) == bx and floori(y / BLK) == by)
	d.terr = terr.arrays(); d.ferro = ferro.arrays(); d.pia = pia.arrays(); d.scale = sca.arrays()
	d.muri = muri.arrays(); d.tetti = tetti.arrays(); d.piatti = piatti.arrays(); d.vetri = vetri.arrays()
	_costruisci(d, maxi(qualita, 0))
	d.ms = (Time.get_ticks_usec() - t_b) / 1000.0
	mutex.lock(); fatti.append(d); mutex.unlock()

## terreno del blocco: griglia a 5 m sulle quote vere (il colore lo dà il suolo 2D)
func _terrazze(x0: float, y0: float) -> bool: return G.TN and x0 >= G.TX0 and y0 >= G.TY0 and x0 < G.TX0 + (G.TN - 1) * G.TP and y0 < G.TY0 + (G.TN - 1) * G.TP
func _terreno(x0: float, y0: float, tol := 0) -> Array:
	if _terrazze(x0, y0): return Terrazze3D.terreno(G, Vector3(O.x, q0, O.y), x0, y0, tol)
	var n := 11; var st := BLK / NTERRA / (n - 1)
	var V := PackedVector3Array(); var N := PackedVector3Array(); var I := PackedInt32Array()
	V.resize(n * n); N.resize(n * n)
	for j in n:
		for i in n:
			var x := x0 + i * st; var y := y0 + j * st
			V[j * n + i] = _p3(x, y)
			var e := 40.0
			N[j * n + i] = Vector3(_alt(x - e, y) - _alt(x + e, y), 2 * e / G.PXM, _alt(x, y - e) - _alt(x, y + e)).normalized()
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			I.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	# senso: la faccia davanti guarda in su (stessa regola di Arr.tri)
	if (V[1] - V[0]).cross(V[n] - V[0]).y > 0:
		for t in range(0, I.size(), 3): var s := I[t + 1]; I[t + 1] = I[t + 2]; I[t + 2] = s
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_INDEX] = I
	return a

## piani e tetto: OpenStreetMap a Ozieri non ha altezze né piani, quindi si stimano (sempre uguali per ogni casa)
func _forma(f) -> Dictionary:
	var dist := (Vector2(f.cx, f.cy) / G.PXM - O).length()
	var area: float = f.area / (G.PXM * G.PXM)
	var h := G.h2(f.asp, 3)
	var r := {piani = 2, tetto = "coppi", moderno = false}
	if f.k == 1: r.piani = 5 + int(h * 2); r.tetto = "falde" if f.rect else "coppi"; return r
	if f == G.ROOF_B: r.piani = 4; r.tetto = "eliporto"; r.moderno = true; return r  # padiglione dell'ospedale col tetto piatto (0.25)
	if dist < STORICO:
		r.piani = 2 + int(h * 3) + (1 if area > 500 else 0)
	elif area > 260 and G.h2(f.asp, 9) < 0.65:
		r.piani = 4 + int(h * 3); r.moderno = true; r.tetto = "terrazza"
	elif area < 90: r.piani = 1 + int(h * 2)
	else: r.piani = 2 + int(h * 2)
	if not r.moderno and f.rect and f.hw / G.PXM < 9.0: r.tetto = "falde" if G.h2(f.asp, 4) < 0.55 else "padiglione"
	var c: Dictionary = G.D.get("BH", {}).get(str(f.bi), {})  # G0.12: piani e tetto scelti con l'editor
	if c.get("piani") != null: r.piani = clampi(int(c.piani), 1, 12)
	if c.get("tetto") in ["coppi", "falde", "padiglione", "terrazza"]:
		r.tetto = c.tetto; r.moderno = c.tetto == "terrazza"
	return r

## 0.14.4: il palazzo di piazza Satta col passaggio sotto: come un portico, con in più la pietra
func _palazzo_tunnel(f) -> Dictionary:
	var muri := Arr.new(); muri.uv = true; muri.uv2 = true; var tetti := Arr.new(); tetti.uv = true; var piatti := Arr.new(); var te := Arr.new(); te.uv = true; var id := float(f.bi + 1)
	for q in [muri, tetti, piatti, te]: q.cur = id
	var top := _edificio(f, muri, tetti, piatti); Posti3D.palazzo(self, muri, tetti, piatti, te)
	return {P = G.TUN.P, muri = muri.arrays(), tetti = tetti.arrays(), piatti = piatti.arrays(), te = te.arrays(), edif = [_ingombro(f, id, top)]}
func _edificio(f, muri: Arr, tetti: Arr, piatti: Arr, P = null) -> float:
	var pts := PackedVector2Array()
	for v: Vector2 in f.pv: pts.append(v / G.PXM - O)
	if pts.size() < 3 or f.area < 600: return 0.0
	var ar := 0.0
	for i in pts.size(): var j := (i + 1) % pts.size(); ar += pts[i].x * pts[j].y - pts[j].x * pts[i].y
	if ar < 0: pts.reverse()
	# pezzi a terra senza il corridoio delle strade (G0.10)
	var pezzi: Array = [pts]; var tagliato := false
	var tagli: Array = G.senza_corridoio(f)
	if tagli.size():
		tagliato = true; pezzi = []
		for q in tagli:
			var m := PackedVector2Array()
			for v: Vector2 in q: m.append(v / G.PXM - O)
			var a2 := 0.0
			for i in m.size(): var j := (i + 1) % m.size(); a2 += m[i].x * m[j].y - m[j].x * m[i].y
			if absf(a2) < 4.0: continue  # meno di 2 m²
			if a2 < 0: m.reverse()
			pezzi.append(m)
		if pezzi.is_empty(): return 0.0
	var fo := _forma(f)
	if tagliato and fo.tetto in ["falde", "padiglione"]:  # tetto sul contorno tagliato; 0.15.2: se il passaggio è piccolo il tetto resta intero e lo copre
		var resta := 0.0
		for p: PackedVector2Array in pezzi: resta += absf(Case3D.area(p))
		if resta < f.area / 100.0 * .8: fo.tetto = "coppi"
	var gmin := INF; var gmax := -INF
	for q in pts:
		var g := G.quota((q.x + O.x) * G.PXM, (q.y + O.y) * G.PXM) - q0
		gmin = minf(gmin, g); gmax = maxf(gmax, g)
	for pz: PackedVector2Array in pezzi:  # 0.13.5: anche lungo i lati, dal lato di fuori (sotto può passare una terrazza)
		for i in pz.size(): gmin = minf(gmin, _terra_lato(pz[i], pz[(i + 1) % pz.size()])[0])
	var base := gmin - 0.6
	var piani: int = fo.piani
	var top := gmax + piani * PIANO + 0.05
	var seme := G.h2(f.asp, 11)
	var lista: Array = INTONACI_MODERNI
	var col := Color(lista[int(G.h2(f.asp, 7) * lista.size()) % lista.size()])
	if f.k == 1: col = Color("#efe6d2")
	elif not fo.moderno: col = Case3D.tinta(Case3D.MURI, G.h2(f.asp, 44), G.h2(f.asp, 45))
	col.a = 0.5
	var ce: Dictionary = G.D.get("BH", {}).get(str(f.bi), {})  # G0.12: intonaco e persiane scelti con l'editor
	if ce.get("intonaco"): col = Color(ce.intonaco); col.a = 0.5
	if ce.get("persiane"): seme += 10.0 * clampi(int(ce.persiane), 0, 5)
	# 0.15.2: case strette (Case3D), ognuna con la quota della sua strada, piani, colore e tetto. `tutte` = [contorno, asse, casa]
	var divisa := _divisa(f, fo, ce)
	var tutte: Array = []
	if divisa:
		var po: Array = PORTE_ID.get(muri.cur, []).map(func(w): return [w.P0 / G.PXM - O, w.hw])
		for pz: PackedVector2Array in pezzi: Case3D.taglia(pz, 15.0 if f.por else 6.0 + seme * 2.0, po, f.asp, tutte)
		var ng := gmax; top = -INF
		for k in tutte.size():
			var ca: Array = tutte[k]; var pz: PackedVector2Array = ca[0]; var g1 := -INF; var fuori := []
			for i in pz.size():
				var m := (pz[i] + pz[(i + 1) % pz.size()]) / 2; var est := false
				for o: PackedVector2Array in pezzi:
					for z in o.size(): est = est or m.distance_squared_to(Geometry2D.get_closest_point_to_segment(m, o[z], o[(z + 1) % o.size()])) < .0025
				fuori.append(est)
				if est: g1 = maxf(g1, _terra_lato(pz[i], pz[(i + 1) % pz.size()])[1])
			if g1 == -INF: g1 = ng
			var h := func(n: int) -> float: return G.h2(f.asp + k * 13, 40 + n)
			var pn: float = clampi(piani + (1 if h.call(0) > .78 else 0) - (1 if h.call(1) > .72 and piani > 1 else 0), 1, 6) + h.call(2) * .33
			var c := {pz = pz, g = g1, piani = pn, top = g1 + pn * PIANO + .05, seme = fposmod(h.call(3) * .98 + .01, 1.0), fuori = fuori, col = Case3D.tinta(Case3D.MURI, h.call(4), h.call(5)), tcol = Case3D.tinta(Case3D.TETTI, h.call(6), h.call(7)), para = .7 if h.call(8) < .1 else 0.0}
			if f.por: c.piani = 2.0 + int(h.call(0) < .5); c.top = g1 + c.piani * PIANO + .05 + h.call(2) * .6; c.col = Case3D.tinta(Case3D.PORTICI, h.call(4), h.call(5)); c.col.a = .62; c.para = 0.0  # 0.15.2: chiari, l'ultimo piano a finestrelle fitte
			if c.para == 0.0: c.t = Case3D.Tetto.new(pz, ca[1], h.call(9), .36 + h.call(10) * .12)
			ca.append(c); top = maxf(top, c.top)
	else:
		for pz in pezzi: tutte.append([pz, Vector2.RIGHT, {}])
	var basso := INF
	for ca in tutte: if divisa: basso = minf(basso, ca[2].top)
	var para := 1.0 if fo.tetto == "terrazza" or fo.tetto == "eliporto" else 0.0
	var tot := top
	var u0 := 0.0
	for ca in tutte:
		var pz: PackedVector2Array = ca[0]; var c: Dictionary = ca[2]; var pianf := float(piani)
		if divisa: gmax = c.g; pianf = c.piani; top = c.top; seme = c.seme; col = c.col; para = c.para
		for i in pz.size():
			var a := pz[i]; var b := pz[(i + 1) % pz.size()]
			var e := b - a; var L := e.length()
			if L < 0.05: continue
			var n := Vector3(e.y, 0, -e.x) / L
			if divisa:
				var vic := basso
				if not c.fuori[i]:  # la gronda del vicino più basso lungo il confine: sotto quella il fianco non si vede
					vic = INF
					for k in [.1, .37, .63, .9]:
						var m := a.lerp(b, k) + Vector2(n.x, n.z) * .12
						for al in tutte: if al[0] != pz and Geometry2D.is_point_in_polygon(m, al[0]): vic = minf(vic, al[2].top); break
					if vic == INF: vic = basso
				_timpano(muri, a, b, n, c, col, vic)
				if not c.fuori[i]: continue
			# campate intere per lato: le finestre stanno al centro e non tagliano gli spigoli
			var nb := roundi(L / (2.9 + 0.6 * seme)) if L > 1.8 else 0
			var u1 := u0 + nb
			# 0.13.2: dove c'è una porta 3D il muro si divide e quel pezzo resta liscio (piani + 100: niente finestre né portoni)
			var pezzi_m: Array = [[0.0, L, 0.0]]
			for w in PORTE_ID.get(muri.cur, []):
				if w.has("su"): continue  # sta sulla terrazza
				var pm: Vector2 = w.P0 / G.PXM - O
				var t := (pm - a).dot(e / L)
				if absf((pm - a).cross(e / L)) > 0.3 or t < 0.0 or t > L: continue
				var s0 := maxf(0.0, t - w.hw - 0.6); var s1 := minf(L, t + w.hw + 0.6)
				var nt: Array = []
				for tg in pezzi_m:
					if s1 <= tg[0] or s0 >= tg[1] or tg[2] > 0.0: nt.append(tg); continue
					if s0 > tg[0]: nt.append([tg[0], s0, 0.0])
					nt.append([maxf(s0, tg[0]), minf(s1, tg[1]), 100.0])
					if s1 < tg[1]: nt.append([s1, tg[1], 0.0])
				pezzi_m = nt
			var bocca := 0.0  # 0.14.4: dove esce il passaggio di piazza Satta il muro parte da sopra l'arco
			if is_same(f, G.TUN.get("f")):
				for w in [[G.TUN.a, 398.5], [G.TUN.b, 401.3]]:
					var pm: Vector2 = w[0] / G.PXM - O; var t := (pm - a).dot(e / L)
					if absf((pm - a).cross(e / L)) > .4 or t < 0 or t > L: continue
					var s0 := maxf(0.0, t - G.TUN_HW); var s1 := minf(L, t + G.TUN_HW); bocca = w[1] + G.TUN_ALTO - .06 - q0; pezzi_m = [[0.0, s0, 100.0 if L < 8 else 0.0], [s0, s1, 200.0]]
					if s1 < L - .05: pezzi_m.append([s1, L, 0.0])
			var q_l := _terra_lato(a, b)
			for tg in pezzi_m:
				# 0.13.5: dove la strada è più bassa la facciata ha più piani (le finestre restano allineate a quelle di sopra)
				var gt: float = q_l[1] if tg[2] == 0.0 else _terra_lato(a + e * (tg[0] / L), a + e * (tg[1] / L))[1]
				var pu := clampi(floori((gmax - gt) / PIANO + .15), 0, 6)
				if bocca > 0.0 and L > 20: pu = roundi((gmax + q0 - 400.0) / PIANO)  # il piano terra di pietra di piazza Satta
				var gu := gmax - pu * PIANO
				var pa: Vector2 = a + e * (tg[0] / L); var pb: Vector2 = a + e * (tg[1] / L)
				var ua := lerpf(u0, u1, tg[0] / L); var ub := lerpf(u0, u1, tg[1] / L)
				var ba := base
				if tg[2] == 200.0: ba = bocca; tg[2] = 0.0
				var A := Vector3(pa.x, ba, pa.y); var Bv := Vector3(pb.x, ba, pb.y)
				var A2 := Vector3(pa.x, top + para, pa.y); var B2 := Vector3(pb.x, top + para, pb.y)
				muri.quad(A, Bv, B2, A2, n, col, Vector2(ua, ba - gu), Vector2(ub, ba - gu), Vector2(ub, top + para - gu), Vector2(ua, top + para - gu), Vector2(seme + 100.0 * pu, pianf + (300.0 if f.k == 1 else tg[2])))  # 0.15.2: chiese, niente griglia di finestre da palazzo
			if para > 0: piatti.quad(Vector3(a.x, top, a.y), Vector3(b.x, top, b.y), Vector3(b.x, top + para, b.y), Vector3(a.x, top + para, a.y), -n, Color("#c9c2b4"))
			u0 = u1 + 0.5
		if divisa:
			if para > 0: _piano(pz, top, Color("#aaa59b"), piatti)
			else:
				Case3D.falde(self, tetti, pz, c.t, top, c.tcol, .22)
				if c.seme < .4:  # comignolo
					var m := pz[0].lerp(pz[pz.size() / 2], .35 + c.seme * .5); piatti.scatola(Vector3(m.x, top, m.y), .28, .35, c.t.alto(m) + .9, 0.0, Color("#c9b8a4"))
	if divisa: return tot
	var tcol := Case3D.tinta(Case3D.TETTI, G.h2(f.asp, 46), G.h2(f.asp, 47)) if f.ri < G.ROOFS.size() else Color("#c79a72")
	match fo.tetto:
		"falde": _falde(f, top, tcol, tetti, muri, col, gmax, seme, piani)
		"padiglione": _padiglione(f, top, tcol, tetti)
		"terrazza":
			for pz in pezzi: _piano(pz, top, Color("#bdb6a8"), piatti)
			# serbatoi e cassoni sul tetto
			for q in 1 + int(G.h2(f.asp, 13) * 2):
				var c := Vector2(f.cx, f.cy) / G.PXM - O + Vector2(G.h2(f.asp, 20 + q) - .5, G.h2(f.asp, 30 + q) - .5) * minf(f.hw / G.PXM, 6.0)
				piatti.scatola(Vector3(c.x, top, c.y), 0.7, 0.6, 1.1, f.ang, Color("#9a978f"))
		"eliporto":
			for pz in pezzi: _piano(pz, top, Color("#9c9d99"), piatti)
			tetto_osp = top
			var c := Vector2(G.PAD.x, G.PAD.y) / G.PXM - O
			_disco(piatti, Vector3(c.x, top + .03, c.y), 7.0, Color("#7b7d7a")); _disco(piatti, Vector3(c.x, top + .04, c.y), 6.2, Color("#f2f2ee")); _disco(piatti, Vector3(c.x, top + .05, c.y), 5.8, Color("#7b7d7a"))
			for q in [[0.0, -1.6, .35, 2.4], [0.0, 1.6, .35, 2.4], [0.0, 0.0, 1.3, .3]]:  # la H
				piatti.scatola(Vector3(c.x + q[1], top + .05, c.y + q[0]), q[3] if q[2] < 1 else q[2], q[2] if q[2] < 1 else q[3], .03, PI / 2, Color("#f2f2ee"))
		_:
			for pz: PackedVector2Array in pezzi:
				var rq := Case3D.riquadro(pz)  # 0.15.2: edifici lunghi e stretti in un pezzo solo: due falde vere
				if f.k != 1 and rq.size() and rq[2] - rq[1] > rq[3] * 1.8 and rq[3] < 20.0 and absf(Case3D.area(pz)) > (rq[2] - rq[1]) * rq[3] * .6:
					var t := Case3D.Tetto.new(pz, rq[0], .5, .42); var c := {pz = pz, g = gmax, piani = float(piani), top = top, seme = seme, t = t, fuori = []}
					for i in pz.size(): c.fuori.append(true)
					for i in pz.size(): var b: Vector2 = pz[(i + 1) % pz.size()]; var e := b - pz[i]; _timpano(muri, pz[i], b, Vector3(e.y, 0, -e.x).normalized(), c, col, top)
					Case3D.falde(self, tetti, pz, t, top, tcol, .3)
				else: _tetto_contorno(pz, top, tcol, tetti)
	return top
## 0.15.2: si divide solo quello che nella realtà è una fila di case: niente chiese, palazzi moderni, edifici coi loro modelli o scelti con l'editor
const INTERI := []  # numeri (f.bi) degli edifici veri in un pezzo solo
func _divisa(f, fo: Dictionary, ce: Dictionary) -> bool:
	return not fo.moderno and f.k != 1 and fo.tetto != "eliporto" and ce.is_empty() and not (f.por and not f.por.terr) and not is_same(f, G.TUN.get("f")) and not INTERI.has(int(f.bi)) and f.area > 2500
## muro cieco: il pezzo sopra la gronda (timpano) e, dove confina, quello che spunta dal vicino. UV2.y + 300 = niente finestre né cornicione
func _timpano(muri: Arr, a: Vector2, b: Vector2, n: Vector3, c: Dictionary, col: Color, basso: float) -> void:
	var i := -1; var est := true
	for k in c.pz.size(): if c.pz[k] == a: i = k; break
	est = c.fuori[i]
	var giu: float = c.top if est else basso - .05
	var P := [a, b]
	if c.has("t"):
		var t: Case3D.Tetto = c.t; var da := a.dot(t.v) - t.c; var db := b.dot(t.v) - t.c
		if da * db < -.0025: P = [a, a.lerp(b, da / (da - db)), b]
	var L := a.distance_to(b)
	for k in P.size() - 1:
		var p: Vector2 = P[k]; var q: Vector2 = P[k + 1]
		var hp: float = c.top + (c.t.alto(p) if c.has("t") else c.para); var hq: float = c.top + (c.t.alto(q) if c.has("t") else c.para)
		if maxf(hp, hq) - giu < .03: continue
		var up := p.distance_to(a) / 3.0; var uq := q.distance_to(a) / 3.0; var u2 := Vector2(c.seme, c.piani + 300.0)
		muri.quad(Vector3(p.x, giu, p.y), Vector3(q.x, giu, q.y), Vector3(q.x, hq, q.y), Vector3(p.x, hp, p.y), n, col, Vector2(up, giu - c.g), Vector2(uq, giu - c.g), Vector2(uq, hq - c.g), Vector2(up, hp - c.g), u2)
## quota (minima, massima) del terreno mezzo metro fuori da un lato, ogni 2 m; un lato attaccato a un'altra casa vale lo stesso
func _terra_lato(a: Vector2, b: Vector2) -> Vector2:
	var L := a.distance_to(b)
	if L < .05: return Vector2(INF, -INF)
	var f := Vector2(b.y - a.y, a.x - b.x) / L * .5; var n := clampi(ceili(L / 2.0), 1, 30); var r := Vector2(INF, -INF)
	for i in n + 1: var p := a.lerp(b, clampf(float(i) / n, .05, .95)) + f + O; var g: float = G.quota(p.x * G.PXM, p.y * G.PXM) - q0; r.x = minf(r.x, g); r.y = maxf(r.y, g)
	return r
func _disco(a: Arr, c: Vector3, r: float, col: Color) -> void:
	for i in 24:
		var a0 := TAU * i / 24; var a1 := TAU * (i + 1) / 24
		a.tri(c, c + Vector3(cos(a0), 0, sin(a0)) * r, c + Vector3(cos(a1), 0, sin(a1)) * r, Vector3.UP, col)

## tetto per qualsiasi contorno (le case a schiera di OpenStreetMap sono poligoni unici e irregolari): falde tutto intorno
## dal contorno verso un contorno rientrato e più alto, piano in mezzo. Triangoli di Delaunay tenuti se stanno dentro la casa.
func _tetto_contorno(pts: PackedVector2Array, top: float, col: Color, tetti: Arr) -> void:
	var dentro: Array = []; var ins := 0.0
	for d in [4.5, 3.2, 2.2, 1.4]:
		var r := Geometry2D.offset_polygon(pts, -d)
		var ok := r.size() > 0
		for q in r: ok = ok and q.size() >= 3
		if ok: dentro = r; ins = d; break
	var tutti := PackedVector2Array(pts)
	var no := pts.size()
	for q in dentro: tutti.append_array(q)
	var rise := ins * 0.5
	var tri := Geometry2D.triangulate_delaunay(tutti) if dentro.size() else Geometry2D.triangulate_polygon(pts)
	for t in range(0, tri.size(), 3):
		var ii := [tri[t], tri[t + 1], tri[t + 2]]
		var w := []; var piatto := PackedVector2Array()
		for i in ii:
			w.append(Vector3(tutti[i].x, top + (rise if i >= no else 0.0), tutti[i].y)); piatto.append(tutti[i])
		var n: Vector3 = (w[1] - w[0]).cross(w[2] - w[0])
		if n.length() < 1e-5: continue
		n = n.normalized()
		if n.y < 0: n = -n
		if n.y < 1e-4: continue
		var su := Vector2(-n.x, -n.z)  # verso il colmo
		if su.length() < 0.05: su = Vector2(0, 1)
		su = su.normalized(); var lungo := Vector2(-su.y, su.x); var k := 1.0 / maxf(n.y, 0.3)
		var uv := func(p: Vector3) -> Vector2: return Vector2(Vector2(p.x, p.z).dot(lungo), Vector2(p.x, p.z).dot(su) * k)
		# il triangolo si ritaglia sul contorno: nei palazzi a U o a L una falda non scavalca piu' la via
		for pezzo in Geometry2D.intersect_polygons(piatto, pts):
			if Geometry2D.is_polygon_clockwise(pezzo): continue
			var tt := Geometry2D.triangulate_polygon(pezzo)
			for j in range(0, tt.size(), 3):
				var v := []
				for h in 3:
					var q: Vector2 = pezzo[tt[j + h]]
					v.append(Vector3(q.x, w[0].y - (n.x * (q.x - w[0].x) + n.z * (q.y - w[0].z)) / n.y, q.y))
				tetti.tri(v[0], v[1], v[2], n, col, uv.call(v[0]), uv.call(v[1]), uv.call(v[2]))

func _piano(pts: PackedVector2Array, y: float, col: Color, arr: Arr) -> void:
	var tri := Geometry2D.triangulate_polygon(pts)
	for t in range(0, tri.size(), 3):
		arr.tri(Vector3(pts[tri[t]].x, y, pts[tri[t]].y), Vector3(pts[tri[t + 1]].x, y, pts[tri[t + 1]].y), Vector3(pts[tri[t + 2]].x, y, pts[tri[t + 2]].y), Vector3.UP, col)

## falda: quattro punti (gronda a, gronda b, colmo b, colmo a); UV in metri lungo la gronda e su per la falda
func _falda(arr: Arr, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	var e := (b - a).normalized(); var s := (d - a) - e * (d - a).dot(e); s = s.normalized()
	var n := e.cross(s).normalized()
	if n.y < 0: n = -n
	var uv := func(p: Vector3) -> Vector2: return Vector2((p - a).dot(e), (p - a).dot(s))
	if (c - d).length() < 0.01: arr.tri(a, b, c, n, col, uv.call(a), uv.call(b), uv.call(c))
	else: arr.quad(a, b, c, d, n, col, uv.call(a), uv.call(b), uv.call(c), uv.call(d))

## due falde, colmo lungo il lato lungo, timpani in muratura
func _falde(f, top: float, col: Color, tetti: Arr, muri: Arr, mcol: Color, gmax: float, seme: float, piani: int) -> void:
	var hl: float = f.hl / G.PXM; var hw: float = f.hw / G.PXM; var ov := 0.4
	var ux := Vector2(cos(f.ang), sin(f.ang)); var uy := Vector2(-ux.y, ux.x)
	var c0 := Vector2(f.cx, f.cy) / G.PXM - O
	var hr := hw * 0.48
	var P := func(a: float, b: float, h: float) -> Vector3: var q: Vector2 = c0 + ux * a + uy * b; return Vector3(q.x, h, q.y)
	var tg := top - ov * 0.48
	for s in [-1.0, 1.0]:
		_falda(tetti, P.call(-hl - ov, s * (hw + ov), tg), P.call(hl + ov, s * (hw + ov), tg), P.call(hl + ov, 0, top + hr), P.call(-hl - ov, 0, top + hr), col)
		# timpano
		var n3: Vector3 = Vector3(ux.x, 0, ux.y) * s
		muri.tri(P.call(s * hl, -hw, top), P.call(s * hl, hw, top), P.call(s * hl, 0, top + hr), n3, mcol, Vector2(0, top - gmax), Vector2(0, top - gmax), Vector2(0, top + hr - gmax), Vector2(seme, piani))

## padiglione (quattro falde) sul rettangolo orientato, come draw_roof del 2D
func _padiglione(f, top: float, col: Color, tetti: Arr) -> void:
	var hl: float = f.hl / G.PXM + 0.4; var hw: float = f.hw / G.PXM + 0.4
	var ux := Vector2(cos(f.ang), sin(f.ang)); var uy := Vector2(-ux.y, ux.x)
	var c0 := Vector2(f.cx, f.cy) / G.PXM - O
	var rl := maxf(0, hl - hw); var hr := hw * 0.45; var tg := top - 0.2
	var P := func(a: float, b: float, h: float) -> Vector3: var q: Vector2 = c0 + ux * a + uy * b; return Vector3(q.x, h, q.y)
	var k1: Vector3 = P.call(-hl, -hw, tg); var k2: Vector3 = P.call(hl, -hw, tg); var k3: Vector3 = P.call(hl, hw, tg); var k4: Vector3 = P.call(-hl, hw, tg)
	var r1: Vector3 = P.call(-rl, 0, top + hr); var r2: Vector3 = P.call(rl, 0, top + hr)
	_falda(tetti, k1, k2, r2, r1, col); _falda(tetti, k3, k4, r1, r2, col)
	_falda(tetti, k2, k3, r2, r2, col); _falda(tetti, k4, k1, r1, r1, col)

## portico: case sopra (diradate quando ci passi sotto), la soletta sopra il passaggio e i pilastri sul bordo
## contorno in metri, quota del tetto e rettangolo: per trovare il palazzo che copre il personaggio (_dirada)
func _ingombro(f, id: float, top: float) -> Array:
	var pts := PackedVector2Array()
	for v: Vector2 in f.pv: pts.append(v / G.PXM - O)
	var bb := Rect2(pts[0], Vector2.ZERO)
	for q in pts: bb = bb.expand(q)
	return [id, pts, top, bb]
func _portico(P) -> Dictionary:
	var muri := Arr.new(); muri.uv = true; muri.uv2 = true
	var tetti := Arr.new(); tetti.uv = true
	var piatti := Arr.new()
	var top := 0.0
	var ed: Array = []
	for f in P.blds:
		var id := float(f.bi + 1); muri.cur = id; tetti.cur = id; piatti.cur = id
		var tf := _edificio(f, muri, tetti, piatti); top = maxf(top, tf)
		ed.append(_ingombro(f, id, tf))
	muri.cur = 0.0; tetti.cur = 0.0; piatti.cur = 0.0
	var sl: PackedFloat32Array = P.slab
	var q := [Vector2(sl[0], sl[1]), Vector2(sl[2], sl[3]), Vector2(sl[4], sl[5]), Vector2(sl[6], sl[7])]
	var gt := -INF
	for p in q: gt = maxf(gt, _alt(p.x, p.y))
	if top == 0.0: top = gt + 3 * PIANO
	if P.terr:
		for T in G.TERRAZZE:
			if T.P == P: Partenza3D.soletta(self, T, piatti); break
		return {P = P, muri = muri.arrays(), tetti = tetti.arrays(), piatti = piatti.arrays(), edif = ed}
	var y0 := gt + 3.6
	var pts := PackedVector2Array()
	for p in q: pts.append(p / G.PXM - O)
	var ar := 0.0
	for i in 4: var j := (i + 1) % 4; ar += pts[i].x * pts[j].y - pts[j].x * pts[i].y
	if ar < 0: pts.reverse()
	var seme := G.h2(int(P.cx), 5); var col := Color("#ecd9b0")
	for i in 4:
		var a := pts[i]; var b := pts[(i + 1) % 4]; var e := b - a; var L := e.length()
		if L < 0.05: continue
		var n := Vector3(e.y, 0, -e.x) / L
		var nb := roundi(L / 4.0) if L > 3 else 0
		muri.quad(Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, top, b.y), Vector3(a.x, top, a.y), n, col,
			Vector2(0, y0 - gt), Vector2(nb, y0 - gt), Vector2(nb, top - gt), Vector2(0, top - gt), Vector2(seme, floor((top - gt) / PIANO)))
	var rc := Color(G.ROOFS[P.blds[0].ri]) if P.blds.size() else Color("#b5583a")
	var tri := Geometry2D.triangulate_polygon(pts)
	for t in range(0, tri.size(), 3):
		var p := [pts[tri[t]], pts[tri[t + 1]], pts[tri[t + 2]]]
		tetti.tri(Vector3(p[0].x, top, p[0].y), Vector3(p[1].x, top, p[1].y), Vector3(p[2].x, top, p[2].y), Vector3.UP, rc, p[0], p[1], p[2])
		piatti.tri(Vector3(p[0].x, y0, p[0].y), Vector3(p[1].x, y0, p[1].y), Vector3(p[2].x, y0, p[2].y), Vector3.DOWN, Color("#d8cbb0"))
	# pilastri sul bordo esterno, dove li mette pillar_hit()
	var u: float = -P.hl + P.sp / 2
	while u <= P.hl:
		var x: float = P.cx + u * P.c + (P.hw - 3.5) * P.ox; var y: float = P.cy + u * P.s + (P.hw - 3.5) * P.oy
		var g := _alt(x, y)
		piatti.scatola(Vector3(x / G.PXM - O.x, g - 0.3, y / G.PXM - O.y), 0.35, 0.35, y0 - g + 0.3, P.ang, Color("#e6dac0"))
		u += P.sp
	return {P = P, muri = muri.arrays(), tetti = tetti.arrays(), piatti = piatti.arrays(), edif = ed}

func _portico_mesh(n: Node3D, p: Dictionary) -> Array:
	var mats := [M.facciata.duplicate(), M.tetto.duplicate(), M.colore.duplicate()]
	var nn := Node3D.new(); n.add_child(nn)
	_mesh(nn, p.muri, mats[0]); _mesh(nn, p.tetti, mats[1]); _mesh(nn, p.piatti, mats[2])
	if p.has("te"): mats.append(M.muro.duplicate()); _mesh(nn, p.te, mats[3])
	for m: ShaderMaterial in mats: m.set_shader_parameter("sera", 1.0 if sera else 0.0)
	return [p.P, nn, mats]

func _portici() -> void:
	for i in range(portici.size() - 1, -1, -1):
		if not is_instance_valid(portici[i][1]): portici.remove_at(i); continue
		var a: float = 1.0 if G.ed_on else 1.0 - 0.86 * portici[i][0].open
		for m: ShaderMaterial in portici[i][2]: m.set_shader_parameter("opaco", a)

## tettoie (distributori, veranda e gazebo del Caffè Torino, gazebo del Cardinale): pali e copertura; tavolini sotto
func _tettoia(t, piatti: Arr, ogg: Dictionary) -> void:
	var pts := PackedVector2Array()
	for v: Vector2 in t.pv: pts.append(v / G.PXM - O)
	if pts.size() < 3: return
	var g := _alt(t.cx, t.cy)
	var h := 5.2 if t.fuel else 2.9
	var col := Color(t.col) if t.col != "" else Color("#8a8f96")
	_piano(pts, g + h, col, piatti)
	var giu := Arr.new()
	_piano(pts, g + h - 0.15, col.darkened(0.3), giu)  # sotto (si vede di sbieco)
	for i in range(0, giu.V.size(), 3): piatti.tri(giu.V[i], giu.V[i + 1], giu.V[i + 2], Vector3.DOWN, col.darkened(0.3))
	for p in pts: piatti.scatola(Vector3(p.x, g - 0.2, p.y), 0.08, 0.08, h + 0.2, 0, Color("#4a4a4e"))
	for tb in t.tables: ogg.tavolino.append([_tr(tb[0], tb[1], G.h2(int(tb[0]), int(tb[1])) * TAU, 1.0), Color.WHITE])

## trasformazione di un oggetto appoggiato a terra (px del gioco)
func _tr(x: float, y: float, ang: float, s: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -ang).scaled(Vector3(s, s, s)), _p3(x, y))

## 0.13.2: specie e forma per zona, sempre uguali per lo stesso albero: boschi leccio e sughera, campagna olivo, paese verde acido
## e leccio, qualche giallo secco sparso. Torna (specie, forma)
func _specie(x: float, y: float, tipo: int) -> Vector2i:
	var h := G.h2(int(x) + 3, int(y) + 9); var h4 := G.h2(int(x) + 21, int(y))
	var sp := 0
	if tipo == 0: sp = 0 if h < 0.6 else 3
	elif (Vector2(x, y) / G.PXM - O).length() < 900.0: sp = 1 if h < 0.5 else 0
	else: sp = 2 if h < 0.8 else 0
	if tipo != 0 and G.h2(int(y) + 7, int(x)) < 0.06: sp = 4
	var forma := 0
	if sp == 2 or sp == 3: forma = 1
	elif sp == 1: forma = 2 if h4 < 0.5 else 0
	elif sp == 0: forma = 2 if h4 < 0.3 else 0
	return Vector2i(sp, forma)
## 0.13.3: un albero nato nella pietra sta in un quadrato di terra di 1 m con la cornice (10 cm, alta 10 cm)
func _in_pietra(x: float, y: float) -> bool:
	var t := 9; var o := -1.0
	for f in G.cell_l(0, G.gi(floori(x / G.CS), floori(y / G.CS))):
		if f.o >= o and G.pip_f(f, x, y): o = f.o; t = f.t
	return t in [4, 11, 13]
func _cornice(x: float, y: float, a: float, piatti: Arr) -> void:
	if a == INF or not _in_pietra(x, y): return
	var c := _p3(x, y) - Vector3(0, 0.3, 0); var u := Vector3(cos(a), 0, sin(a)) * 0.55; var w := Vector3(-sin(a), 0, cos(a)) * 0.55
	var pietra := Color("#938c7e")
	piatti.scatola(c, 0.5, 0.5, 0.35, a, Color("#5b4330"))
	for s in [-1, 1]: piatti.scatola(c + u * s, 0.05, 0.6, 0.4, a, pietra); piatti.scatola(c + w * s, 0.5, 0.05, 0.4, a, pietra)
func _un_albero(ogg: Dictionary, x: float, y: float, r: float, tipo: int) -> void:
	var hh := G.h2(int(x), int(y)); var h3 := G.h2(int(y), int(x) + 11)
	var c := Color(0.75 + hh * 0.3, 0.85 + hh * 0.2, 0.7 + hh * 0.2) if tipo == 2 else Color(0.62, 0.72 + hh * 0.15, 0.62)
	var sf := _specie(x, y, tipo); var sc := clampf(r, 1.4, 6.5)
	var t := Transform3D(Basis(Vector3.UP, -hh * TAU).scaled(Vector3(sc, sc * (0.85 + 0.35 * h3), sc)), _p3(x, y))
	ogg.albero.append([_tr(x, y, hh * TAU, sc), c, Color(sf.x / 8.0, G.h2(int(x) + 5, int(y)), 0, 0), sf.y, t, x, y])
## 0.13.3: i filari della mappa (nel 2D cerchi verdi ogni 7 m) in 3D sono alberi piccoli
func _filari(cx: int, cy: int, dentro: Callable, ogg: Dictionary, piatti: Arr) -> void:
	for f in G.cell_l(1, G.gi(cx, cy)):
		if f.t != 2: continue
		var p: PackedFloat32Array = f.p
		for i in range(2, p.size(), 2):
			var a := Vector2(p[i - 2], p[i - 1]); var b := Vector2(p[i], p[i + 1]); var L := a.distance_to(b); var d := 0.0
			while d < L:
				var q := a.lerp(b, d / L); d += 70.0
				if floori(q.x / G.CS) != cx or floori(q.y / G.CS) != cy or not dentro.call(q.x, q.y) or G.niente_alberi(q) or G.solid_at(q.x, q.y) or G.on_road_at(q.x, q.y): continue
				var libero := true
				for j in 9:
					for t in G.REALT.get(G.gi(cx + j % 3 - 1, cy + j / 3 - 1), []): libero = libero and Vector2(t[0], t[1]).distance_to(q) > 45.0
				if not libero: continue
				_un_albero(ogg, q.x, q.y, 2.2, 2); _cornice(q.x, q.y, (b - a).angle(), piatti)
func _alberi(bx: int, by: int, ogg: Dictionary, piatti: Arr) -> void:
	var cs: float = G.CS
	var x0 := bx * BLK; var y0 := by * BLK
	var dentro := func(x: float, y: float) -> bool: return x >= x0 and x < x0 + BLK and y >= y0 and y < y0 + BLK
	for cy in range(floori(y0 / cs), floori((y0 + BLK - 1) / cs) + 1):
		for cx in range(floori(x0 / cs), floori((x0 + BLK - 1) / cs) + 1):
			if cx < 0 or cy < 0: continue
			_filari(cx, cy, dentro, ogg, piatti)
			for q in G.REALT.get(G.gi(cx, cy), []):
				if dentro.call(q[0], q[1]): _cornice(q[0], q[1], q[3] if q.size() > 3 else 0.0, piatti)
			var l: PackedFloat32Array = G.alberi_cella(G.gi(cx, cy), cx, cy)
			for i in range(0, l.size(), 4):
				var x := l[i]; var y := l[i + 1]
				if x < x0 or x >= x0 + BLK or y < y0 or y >= y0 + BLK or G.niente_alberi(Vector2(x, y)): continue  # anche se il blocco nasce prima che il 3D sia acceso
				var r := l[i + 2] / G.PXM; var tipo := int(l[i + 3]); var hh := G.h2(int(x), int(y))
				if tipo == 1:
					var hk := G.h2(int(y), int(x) + 3); var tc := _tr(x, y, hh * TAU, clampf(r * 0.7, 0.8, 2.5)); tc.basis = tc.basis * Basis.from_scale(Vector3(1, .7 + hk * .9, 1))  # 0.15.1: altezze e verdi diversi, come nella macchia
					ogg.cespuglio.append([tc, Color(0.8 + hk * 0.55, 0.9 + hh * .25, 0.7 + hk * .35), Color(5 / 8.0, hh, 0, 0)])
				else:
					var h3 := G.h2(int(y), int(x) + 11)
					_un_albero(ogg, x, y, r, tipo)
					# più macchia bassa ai bordi dei boschi
					if tipo == 0 and G.forest_v(x, y) < 0.6 and h3 < 0.25:
						var bx2 := x + (hh - 0.5) * 60; var by2 := y + (h3 - 0.5) * 60
						if not G.solid_at(bx2, by2) and not G.on_road_at(bx2, by2):
							ogg.cespuglio.append([_tr(bx2, by2, h3 * TAU, 0.9 + hh * 1.2), Color(0.85, 0.95, 0.8), Color(5 / 8.0, h3, 0, 0)])
	# cespugli nelle aiuole e nei giardini
	var st := 70.0
	var y := y0 + st / 2
	while y < y0 + BLK:
		var x := x0 + st / 2
		while x < x0 + BLK:
			var xx := x + (G.h2(int(x), int(y) + 3) - .5) * st; var yy := y + (G.h2(int(y), int(x) + 7) - .5) * st
			if G.h2(int(xx), int(yy)) < 0.22:
				var a: int = G.area_at(xx, yy)
				if (a == 1 or a == 5 or a == 12) and not G.on_road_at(xx, yy) and not G.solid_at(xx, yy) and not G.niente_alberi(Vector2(xx, yy)) and not G.senza_ciuffi(xx, yy):
					ogg.cespuglio.append([_tr(xx, yy, G.h2(int(yy), 1) * TAU, 0.6 + G.h2(int(xx), 2) * 0.7), Color(0.9, 1, 0.85), Color((5 if G.h2(int(xx), 4) < 0.6 else 1) / 8.0, G.h2(int(yy), 3), 0, 0)])
			x += st
		y += st

## lampioni sui marciapiedi delle strade di paese, cassonetti ogni tanto
func _strade(strade: Array, ogg: Dictionary) -> void:
	for f in strade:
		if f.cls in ["footway", "path", "steps", "track", "cycleway", "motorway", "trunk"]: continue
		var p: PackedFloat32Array = f.p
		var off: float = f.w / 2 + 14
		var acc := 0.0; var lato := 1.0
		for i in range(2, p.size(), 2):
			var ax := p[i - 2]; var ay := p[i - 1]; var bx := p[i]; var by := p[i + 1]
			var L := Vector2(bx - ax, by - ay).length()
			if L < 1: continue
			var dx := (bx - ax) / L; var dy := (by - ay) / L
			var t := fmod(300.0 - acc, 300.0)
			while t < L:
				var x := ax + dx * t - dy * off * lato; var y := ay + dy * t + dx * off * lato
				if not G.solid_at(x, y) and not G.on_road_at(x, y):
					var a := atan2(dy, dx)
					if not G.in_piazzale(x, y): ogg.lampione.append([_tr(x, y, a + (PI / 2 if lato > 0 else -PI / 2), 1.0), Color.WHITE])
					if G.h2(int(x), int(y)) < 0.18:
						var x2 := x + dx * 40; var y2 := y + dy * 40
						if not G.solid_at(x2, y2) and not G.on_road_at(x2, y2): ogg.cassonetto.append([_tr(x2, y2, a, 1.0), Color.WHITE if G.h2(int(y), 3) < .5 else Color(0.7, 0.75, 0.7)])
				lato = -lato; t += 300.0
			acc = fmod(acc + L, 300.0)

## piazza Garibaldi: statua sulla seduta quadrata e panchine (dagli stessi dati del 2D)
func _piazza(bx: int, by: int, piatti: Arr, ogg: Dictionary) -> void:
	var dentro := func(x: float, y: float) -> bool: return floori(x / BLK) == bx and floori(y / BLK) == by
	var sx := 30343.7 * G.PXM; var sy := 25275.7 * G.PXM
	if not dentro.call(sx, sy): return
	var sa := 1.022; var g := _alt(sx, sy); var c := _p3(sx, sy) - Vector3(0, 0.3, 0)
	var u := Vector3(cos(sa), 0, sin(sa)); var w := Vector3(-sin(sa), 0, cos(sa))
	var pietra := Color("#cbc5b8")
	for q in [[0, -3.15, 3.6, .45], [0, 3.15, 3.6, .45], [-3.15, 0, .45, 2.7], [3.15, 0, .45, 2.7]]:
		piatti.scatola(c + u * q[0] + w * q[1], q[2], q[3], 0.75, sa, pietra)
	piatti.scatola(c, 1.0, 1.0, 0.9, sa, Color("#8f897c"))
	piatti.scatola(c + Vector3(0, 0.9, 0), 0.75, 0.75, 1.9, sa, Color("#b4ada0"))
	piatti.scatola(c + Vector3(0, 2.8, 0), 0.85, 0.85, 0.25, sa, Color("#a39d90"))
	var br := Color("#4f5f44"); var y1 := 3.05
	piatti.scatola(c + Vector3(0, y1, 0), 0.22, 0.16, 0.95, sa, br.darkened(0.2))  # gambe
	piatti.scatola(c + Vector3(0, y1 + 0.95, 0), 0.26, 0.2, 0.75, sa, br)          # busto
	piatti.scatola(c + Vector3(0, y1 + 0.95, 0) + u * 0.3, 0.07, 0.07, 0.65, sa, br) # braccio
	piatti.scatola(c + Vector3(0, y1 + 1.7, 0), 0.13, 0.13, 0.28, sa, Color("#6b7d5c"))  # testa

# ------------------------------------------------------------------ G0.12: quello che si mette con l'editor (correzioni)
const STILI_MURO := {siepe = [1.0, 1.1, "#3f6b2a"], muro = [0.35, 1.8, "#8d8578"], muretto = [0.3, 0.8, "#9a9282"], ringhiera = [0.06, 1.0, "#3a3d42"], recinzione = [0.05, 1.6, "#6f757c"]}
const OGG_3D := ["albero", "cespuglio", "lampione", "panchina", "tavolino", "cassonetto", "ombrellone"]
var _scene_pezzi := {}
func _pezzo_scena(f: String):
	if not _scene_pezzi.has(f): _scene_pezzi[f] = load(f) if ResourceLoader.exists(f) else null
	return _scene_pezzi[f]
## muri, siepi e ringhiere; oggetti (quelli generati nelle MultiMesh, i pezzi del catalogo come scene); scale con i gradini veri
func _editor3d(bx: int, by: int, piatti: Arr, ogg: Dictionary) -> Array:
	var dentro := func(x: float, y: float) -> bool: return floori(x / BLK) == bx and floori(y / BLK) == by
	var M := G.PXM
	for c in G.CORR_WALLS:
		var st: Array = STILI_MURO.get(c.get("stile", "muretto"), STILI_MURO.muretto).duplicate(); st[1] = c.get("altezza", st[1]); var P: Array = c.punti
		for i in range(1, P.size()):
			var x0: float = P[i - 1][0] * M; var y0: float = P[i - 1][1] * M; var x1: float = P[i][0] * M; var y1: float = P[i][1] * M
			if dentro.call((x0 + x1) / 2, (y0 + y1) / 2): _muretto(piatti, x0, y0, x1, y1, st[0], st[1], Color(st[2]))
	var pezzi: Array = []
	for c in G.CORR_OBJ:
		var cosa = c.get("cosa"); var x: float = c.pos[0] * M; var y: float = c.pos[1] * M
		if not dentro.call(x, y): continue
		var t := _tr(x, y, float(c.get("angolo", 0.0)), float(c.get("scala", 1.0)))
		if cosa == "albero": t = _tr(x, y, float(c.get("angolo", 0.0)), (3.2 if c.get("grande") else 2.4) * float(c.get("scala", 1.0)))
		if cosa in OGG_3D: ogg[cosa].append([t, Color(c.colore) if cosa == "ombrellone" and c.get("colore") else (Color(0.8, 0.95, 0.7) if cosa == "albero" else Color.WHITE)])
		elif cosa == "fontana":
			for k in 2: piatti.scatola(_p3(x, y) - Vector3(0, 0.1, 0), 1.1, 1.1, 0.55, k * PI / 4, Color("#b9ad94"))
			piatti.scatola(_p3(x, y), 0.8, 0.8, 0.5, PI / 8, Color("#3f7fa6"))
		elif cosa == "pezzo" and G.PEZZI.has(c.get("pezzo", "")):
			# i kit sono in metri con l'asse lungo su X e Y in alto (come i modelli veri): l'angolo del 2D gira intorno a Y
			pezzi.append([G.PEZZI[c.pezzo].file, t])
	return pezzi

## G0.13: scale vere (profili in go_scale.gd): un blocco per gradino, dal terreno (o dal gradino sotto) fino alla pedata, e un
## muretto ai lati dove la scala sta più di 60 cm sopra il terreno di fianco
const PIETRA := Color("#b9b2a4")
## 0.13.2: porte 3D dei locali (dal prototipo di Gem). Calcolate una volta sola sul thread principale dopo il caricamento
## (_prepara_porte): la porta va sul muro più vicino al punto 2D (door_of), entro 6 m; sotto i portici sul muro in fondo.
## Il punto davanti alla porta diventa l'ingresso con la città 3D accesa (p.door3d); la facciata lì resta libera (niente finestre).
## Tipi: legno (bar e ristoranti), vetrina (negozi, farmacie), arco (uffici, banca, Comune, caserme), ospedale, studio.
var PORTE := {}      # chiave del blocco -> [porta]
var PORTE_ID := {}   # numero dell'edificio -> [porta] (per lasciare libera la facciata)
var porte_dubbie: Array = []
var porte_fatte := false
const PORTA_LARGA := {legno = 0.8, vetrina = 1.35, arco = 0.85, ospedale = 1.5, studio = 0.7}  # mezza larghezza (m)
func _tipo_porta(p) -> String:
	if p == null: return "studio"
	if p.get("custom", "") == "ps" or p.get("t", "") in ["hospital", "clinic"]: return "ospedale"
	if p.c == 0 or p.c == 1: return "legno"
	if p.c == 2 or p.c == 4: return "vetrina"
	return "arco"
## a pezzi (budget in ms, 0 = tutto): durante il menu 3 ms a fotogramma, prima di accendere il 3D quello che manca
var _porte_i := -1
var _porte_ms := 0.0
func _prepara_porte(budget := 0.0) -> void:
	if porte_fatte: return
	var t0 := Time.get_ticks_usec()
	if _porte_i < 0: PORTE.clear(); PORTE_ID.clear(); porte_dubbie.clear(); _porte_i = 0
	while _porte_i <= G.POIS.size():
		var o = null
		if _porte_i == G.POIS.size(): o = {p = null, q = Vector2(G.STUDIO.x, G.STUDIO.y), nome = "Podere 173", col = Color("#d11f7a"), tipo = "studio"}
		else:
			var p: Dictionary = G.POIS[_porte_i]
			if G.enterable(p):
				var d = p.get("su3d", G.door_of(p)) if p.get("custom") != "palazzetto" else null  # 0.17.0: l'ingresso è già nel modello
				if d: o = {p = p, q = Vector2(d.x, d.y), nome = p.n, col = Color(G.DCOL[p.c] if p.c < G.DCOL.size() else "#555555"), tipo = _tipo_porta(p)}
		_porte_i += 1
		if o: _porta_di(o)
		if budget > 0.0 and Time.get_ticks_usec() - t0 > budget * 1000.0: break
	_porte_ms += (Time.get_ticks_usec() - t0) / 1000.0
	if _porte_i > G.POIS.size():
		porte_fatte = true
		print("Città3D: %d porte 3D in %.1f ms (%d dubbie)" % [PORTE.values().reduce(func(a, l) -> int: return a + l.size(), 0), _porte_ms, porte_dubbie.size()])
func _porta_di(o: Dictionary) -> void:
	var q: Vector2 = o.q
	var bx := floori(q.x / BLK); var by := floori(q.y / BLK)
	var hw: float = PORTA_LARGA[o.tipo] + 0.25
	var bd := INF; var P0 := Vector2.ZERO; var u := Vector2.RIGHT; var id := 0.0; var portico := false; var info := ""
	# prima i contorni interi (veloce), poi per i palazzi con un muro entro 9 m i pezzi davvero disegnati (senza il corridoio
	# delle strade, come _edificio): un lato tagliato via non ha muro
	var cand: Array = []
	for ox in range(-1, 2):
		for oy in range(-1, 2):
			for f in G.blk_feats.get((by + oy) * 100000 + bx + ox, {}).get("edifici", []):
				# i palazzi dei portici valgono: il loro muro è il fondo del portico (la soletta sta fuori dalla facciata)
				if absf(f.cx - q.x) > 1000.0 or absf(f.cy - q.y) > 1000.0 or f.pv.size() < 3 or f.area < 600: continue
				for i in f.pv.size():
					if Geometry2D.get_closest_point_to_segment(q, f.pv[i], f.pv[(i + 1) % f.pv.size()]).distance_to(q) < 120.0: cand.append(f); break
	for f in cand:
		var pezzi: Array = G.senza_corridoio(f)
		if pezzi.is_empty(): pezzi = [f.pv]
		for pv in pezzi:
			for i in pv.size():
				var A: Vector2 = pv[i]; var B2: Vector2 = pv[(i + 1) % pv.size()]
				var Lm := A.distance_to(B2)
				if Lm < (hw * 2 + 0.4) * G.PXM: continue
				var c := Geometry2D.get_closest_point_to_segment(q, A, B2); var dd := c.distance_to(q)
				if dd < bd:
					bd = dd; u = (B2 - A) / Lm; id = float(f.bi + 1); portico = f.por != null; info = "%.0f,%.0f %.0f m² k%d" % [f.cx / G.PXM, f.cy / G.PXM, f.area / 100.0, f.k]
					var m := minf((hw + 0.3) * G.PXM, Lm / 2); P0 = A + u * clampf((c - A).dot(u), m, Lm - m)
	var dm := bd / G.PXM
	if dm > 3.0: porte_dubbie.append([o.nome, q / G.PXM, dm, portico])
	if bd > 90.0: return  # oltre 9 m resta solo la porta 2D
	var n := Vector2(-u.y, u.x)
	if n.dot(q - P0) < 0: n = -n
	var w := {P0 = P0, u = u, n = n, id = id, tipo = o.tipo, col = o.col, nome = o.nome, hw = PORTA_LARGA[o.tipo], portico = portico, info = info}
	if o.p and o.p.has("su3d"): w.su = o.p.su3d.q - q0
	var ing := P0 + n * 9.0  # 0,9 m davanti alla porta
	if o.p: o.p.door3d = {x = ing.x, y = ing.y, a = atan2(n.y, n.x)}
	else: G.STUDIO_3D = {x = ing.x, y = ing.y, a = atan2(n.y, n.x)}
	var k := floori(P0.y / BLK) * 100000 + floori(P0.x / BLK)
	if not PORTE.has(k): PORTE[k] = []
	PORTE[k].append(w)
	if not PORTE_ID.has(id): PORTE_ID[id] = []
	PORTE_ID[id].append(w)

func _porte3d(bx: int, by: int, a: Arr, vetri: Arr) -> void:
	for w in PORTE.get(by * 100000 + bx, []):
		var P0: Vector2 = w.P0; var u: Vector2 = w.u; var n: Vector2 = w.n
		var an := atan2(u.y, u.x); a.cur = w.id; vetri.cur = w.id
		var g: float = w.get("su", _p3(P0.x + n.x * 4, P0.y + n.y * 4).y)
		if w.has("su"): a.scatola(Vector3(P0.x / G.PXM - O.x, g, P0.y / G.PXM - O.y) + Vector3(n.x, 0, n.y) * .03, w.hw + .9, .05, 3.0, an, Color("#e9e2d0"))  # muro liscio dietro la porta
		var pp := func(lu: float, ln: float, y: float) -> Vector3:
			var q: Vector2 = P0 + (u * lu + n * ln) * G.PXM
			var h := _p3(q.x, q.y); return Vector3(h.x, g + y, h.z)
		var col: Color = w.col
		var pie := Color("#cfc3a8"); var hw: float = w.hw
		a.scatola(pp.call(0, .22, -.25), hw + .15, .28, .33, an, Color("#a89f8d"))  # gradino
		match w.tipo:
			"legno":
				var leg := Color("#6b4527")
				for k in [-1, 1]: a.scatola(pp.call(k * hw, .06, 0), .11, .13, 2.45, an, pie)
				a.scatola(pp.call(0, .06, 2.35), hw + .15, .16, .22, an, pie)
				a.scatola(pp.call(0, .02, 0), hw - .11, .04, 2.35, an, Color("#20160e"))
				for k in [-1, 1]:
					a.scatola(pp.call(k * (hw - .11) / 2, .07, .08), (hw - .11) / 2 - .02, .035, 2.24, an, leg)
					a.scatola(pp.call(k * (hw - .11) / 2, .11, .3), .22, .02, .7, an, leg.lightened(.12))
					vetri.scatola(pp.call(k * (hw - .11) / 2, .11, 1.2), .22, .02, .9, an, Color("#7fa3b5"))
				a.scatola(pp.call(.07, .14, 1.08), .025, .03, .12, an, Color("#d8b25a"))
				_tendina(a, pp, an, hw + .35, col)
			"vetrina":
				var tel := Color("#3a3d40")
				a.scatola(pp.call(0, .05, 0), hw + .08, .12, .45, an, tel)            # zoccolo
				a.scatola(pp.call(0, .05, 2.55), hw + .08, .12, .2, an, tel)          # architrave
				for k in [-1, 0, 1]: a.scatola(pp.call(k * hw, .05, .45), .05, .1, 2.1, an, tel)
				vetri.scatola(pp.call(-hw / 2, .04, .45), hw / 2 - .05, .03, 2.1, an, Color(0.45, 0.6, 0.68, 0.97))
				vetri.scatola(pp.call(hw / 2, .04, 0), hw / 2 - .05, .03, 2.55, an, Color(0.45, 0.6, 0.68, 0.97))  # la porta a vetri
				a.scatola(pp.call(hw / 2 - .1, .1, 1.05), .02, .04, .5, an, Color("#c9c9c9"))  # maniglione
				_tendina(a, pp, an, hw + .3, col)
			"arco":
				var leg := Color("#4a2f1b")
				for k in [-1, 1]: a.scatola(pp.call(k * (hw + .05), .08, 0), .16, .16, 2.6, an, pie)
				var nv := Vector3(n.x, 0, n.y); var r0 := hw - .1; var r1 := hw + .22
				for j in 8:  # arco: anello di conci (faccia davanti e intradosso), centro a 2,6 m
					var t0 := PI * j / 8.0; var t1 := PI * (j + 1) / 8.0
					var i0: Vector3 = pp.call(-cos(t0) * r0, .24, 2.6 + sin(t0) * r0); var i1: Vector3 = pp.call(-cos(t1) * r0, .24, 2.6 + sin(t1) * r0)
					var o0: Vector3 = pp.call(-cos(t0) * r1, .24, 2.6 + sin(t0) * r1); var o1: Vector3 = pp.call(-cos(t1) * r1, .24, 2.6 + sin(t1) * r1)
					var cj := pie.darkened(.06 if j % 2 else 0.0)
					a.quad(i0, i1, o1, o0, nv, cj)
					var tm := (t0 + t1) / 2
					a.quad(i0, i1, i1 - nv * .24, i0 - nv * .24, Vector3(cos(tm), -sin(tm), 0).rotated(Vector3.UP, -an).normalized(), cj.darkened(.15))
				a.scatola(pp.call(0, .02, 0), r0, .04, 2.6 + r0, an, Color("#1a120c"))
				for k in [-1, 1]:
					a.scatola(pp.call(k * (hw - .1) / 2, .07, .05), (hw - .1) / 2 - .02, .04, 2.5, an, leg)
					for j in 3: a.scatola(pp.call(k * (hw - .1) / 2, .11, .35 + j * .75), (hw - .1) / 2 - .12, .015, .55, an, leg.darkened(.15))
				a.scatola(pp.call(0, .13, 1.15), .05, .03, .05, an, Color("#c8a24a"))
			"ospedale":
				var al := Color("#b9bec2")
				a.scatola(pp.call(0, .05, 2.4), hw + .15, .12, .25, an, al)
				for k in [-1, 0, 1]: a.scatola(pp.call(k * hw, .05, 0), .06, .1, 2.4, an, al)
				for k in [-1, 1]: vetri.scatola(pp.call(k * hw / 2, .04, 0), hw / 2 - .06, .03, 2.4, an, Color(0.55, 0.7, 0.74, 0.97))
				a.scatola(pp.call(0, 1.2, 2.75), hw + .9, 1.2, .12, an, Color("#e9ecee"))   # pensilina
				for k in [-1, 1]: a.scatola(pp.call(k * (hw + .8), 2.2, 0), .06, .06, 2.75, an, al)
				a.scatola(pp.call(0, .14, 2.9), .5, .05, .5, an, Color("#d32f2f"))           # croce
				a.scatola(pp.call(0, .17, 2.9), .17, .04, .5, an, Color("#ffffff"))
				a.scatola(pp.call(0, .17, 3.06), .5, .04, .17, an, Color("#ffffff"))
			"studio":  # Podere 173: porta nera, tendina del suo colore
				var ner := Color("#151515")
				for k in [-1, 1]: a.scatola(pp.call(k * hw, .06, 0), .09, .12, 2.4, an, Color("#2a2a2a"))
				a.scatola(pp.call(0, .06, 2.32), hw + .12, .14, .18, an, Color("#2a2a2a"))
				a.scatola(pp.call(0, .05, 0), hw - .09, .05, 2.32, an, ner)
				vetri.scatola(pp.call(0, .1, 1.35), (hw - .09) * .55, .02, .7, an, Color(0.2, 0.22, 0.25, 0.97))
				a.scatola(pp.call(hw - .25, .12, 1.05), .025, .03, .14, an, Color("#c0c0c0"))
				_tendina(a, pp, an, hw + .35, col)
	a.cur = 0.0; vetri.cur = 0.0
func _tendina(a: Arr, pp: Callable, an: float, hw: float, col: Color) -> void:
	a.scatola(pp.call(0, .5, 2.66), hw, .5, .07, an, col)
	a.scatola(pp.call(0, .98, 2.45), hw, .03, .25, an, col.lightened(.15))

## 0.13.5: alberi e arbusti dell'aiuola del Gobbo, lampioni di piazza San Francesco
func _arredi_terrazze(bx: int, by: int, ogg: Dictionary) -> void:
	if G.TN == 0: return
	var qui := func(q: Array) -> bool: return floori(q[0] * G.PXM / BLK) == bx and floori(q[1] * G.PXM / BLK) == by
	for q in G.GOBBO_ALBERI: if qui.call(q): _un_albero(ogg, q[0] * G.PXM, q[1] * G.PXM, q[2], 0)
	for q in G.GOBBO_ARBUSTI:
		if qui.call(q): var h := G.h2(int(q[0] * 10), int(q[1] * 10)); ogg.cespuglio.append([_tr(q[0] * G.PXM, q[1] * G.PXM, h * TAU, .8 + h * .7), Color(.9, 1, .8), Color(5 / 8.0, h, 0, 0)])
	for q in G.SF_LAMPIONI: if qui.call(q): ogg.lampione.append([_tr(q[0] * G.PXM, q[1] * G.PXM, q[2], 1.0), Color.WHITE])
func _scale3d(bx: int, by: int, a: Arr, ferro: Arr) -> void:
	for S in G.SCALE:
		if floori(S.cx / BLK) != bx or floori(S.cy / BLK) != by: continue
		var P: Array = S.P; var w: float = maxf(1.2, S.w); var cima: String = S.cima; var fe = ferro if cima == "ringhiera" else null  # 0.13.6: ringhiera, muretto o niente; "" = muretto dove serve
		for i in range(1, P.size()):
			var A: Vector2 = P[i - 1]; var B: Vector2 = P[i]; var Lm: float = S.cum[i] - S.cum[i - 1]
			if Lm < 0.05: continue
			var d := (B - A) / (Lm * G.PXM); var ang := atan2(d.y, d.x); var nrm := Vector2(-d.y, d.x)
			var s0: float = S.cum[i - 1]; var t := 0.0
			var lati := [[], []]
			while t < Lm - 0.001:
				var ped: Array = G.scala_pedata(S, s0 + t + 0.001)
				var t2 := clampf(float(ped[1]) - s0, t + 0.02, Lm)
				# G0.13: solo i tratti fuori dalle strade (S.pezzi); i muretti si interrompono dove la scala è tagliata
				var pz = null
				for q in S.pezzi:
					if q[1] > s0 + t + 0.001 and q[0] < s0 + t2 - 0.001: pz = q; break
				if pz == null:
					for L in lati: _parapetto(a, L, fe)
					lati = [[], []]; t = t2; continue
				var ta: float = maxf(t, float(pz[0]) - s0); var tb: float = minf(t2, float(pz[1]) - s0)
				if tb < t2 - 0.001: t2 = tb  # il pezzo finisce dentro questa pedata: si riprende da lì
				var t_ := t; t = ta
				var hs: float = G.scala_h(S, s0 + (t + t2) / 2)
				var mid := A + d * ((t + t2) / 2) * G.PXM
				var h: float = hs - q0
				var lo := minf(_alt(mid.x, mid.y), h) - 0.5
				var col := PIETRA.lerp(Color("#a49c8c"), G.h2(roundi(hs * 10), 7) * 0.5)  # pedate chiare, alzate scure
				a.scatola(Vector3(mid.x / G.PXM - O.x, lo, mid.y / G.PXM - O.y), (t2 - t) / 2 + 0.005, w / 2, h - lo, ang, col, 0.38)
				# 0.14.1: il bordo scuro della pedata, verso la discesa: senza il disegno sotto i gradini si leggono lo stesso
				var gi := 1.0 if G.scala_h(S, s0 + minf(t2 + .05, Lm)) < G.scala_h(S, s0 + maxf(t - .05, 0.0)) else -1.0; var bo := mid + d * ((t2 - t) / 2 - .04) * gi * G.PXM
				a.scatola(Vector3(bo.x / G.PXM - O.x, h - .05, bo.y / G.PXM - O.y), .045, w / 2, .056, ang, Color("#857b69"))
				for k in 2:  # muretti: punti lungo i lati, poi un muro continuo con la cima in pendenza
					var lato := -1.0 if k == 0 else 1.0
					var q: Vector2 = mid + nrm * lato * (w / 2 + 0.6) * G.PXM
					var c: Vector2 = mid + nrm * lato * (w / 2 + 0.12) * G.PXM
					lati[k].append([c, h + 0.85, lo, cima != "niente" and (S.sempre or h - _alt(q.x, q.y) > 0.6), nrm * lato])
				t = t2 if t2 > t_ + 0.001 else t_ + 0.02
			for L in lati: _parapetto(a, L, fe)

## muro continuo da una lista di punti [centro px, cima, fondo, serve, normale]: solo dove serve, cima che segue i gradini
func _parapetto(a: Arr, L: Array, ferro = null) -> void:
	var col := Color("#a59d8c")
	for j in range(1, L.size()):
		var p0: Array = L[j - 1]; var p1: Array = L[j]
		if not (p0[3] or p1[3]): continue
		var n: Vector2 = p1[4]; var off := Vector3(n.x, 0, n.y) * 0.12
		var b0 := Vector3(p0[0].x / G.PXM - O.x, 0, p0[0].y / G.PXM - O.y); var b1 := Vector3(p1[0].x / G.PXM - O.x, 0, p1[0].y / G.PXM - O.y)
		if ferro: Terrazze3D.ringhiera(ferro, b0 + Vector3(0, p0[1] - .85, 0), b1 + Vector3(0, p1[1] - .85, 0), j * .3, j * .3 + b0.distance_to(b1), .5); continue
		var lo := minf(p0[2], p1[2])
		var t0 := b0 + Vector3(0, p0[1], 0); var t1 := b1 + Vector3(0, p1[1], 0)
		var f0 := b0 + Vector3(0, lo, 0); var f1 := b1 + Vector3(0, lo, 0)
		var on := Vector3(n.x, 0, n.y)
		a.quad(f0 + off, f1 + off, t1 + off, t0 + off, on, col.darkened(0.1))       # fuori
		a.quad(f1 - off, f0 - off, t0 - off, t1 - off, -on, col.darkened(0.05))     # dentro
		a.quad(t0 + off, t1 + off, t1 - off, t0 - off, Vector3.UP, col.lightened(0.08))  # cima

# ------------------------------------------------------------------ G0.11: parco del Cantaro e piazza San Sebastiano (dati di ge_cantaro e gm_sansebastiano)
## segue il terreno: a pezzi da un metro, ognuno inclinato tra le sue due quote (0.14.4: prima era una scatola sola e in discesa finiva sotto terra)
func _muretto(a: Arr, x0: float, y0: float, x1: float, y1: float, larg: float, alt: float, col: Color) -> void:
	Posti3D.muretto(self, a, Vector2(x0, y0), Vector2(x1, y1), larg / 2, alt, col)
func _cantaro(bx: int, by: int, piatti: Arr, ogg: Dictionary) -> void:
	if G.CNT_PRATI == null or G.CNT_PRATI.is_empty(): return
	var M := G.PXM
	var dentro := func(x: float, y: float) -> bool: return floori(x / BLK) == bx and floori(y / BLK) == by
	var siepe := Color("#2f5222")
	for w in G.CNT_HEDGE:  # siepi dei prati
		if dentro.call((w[0] + w[2]) / 2, (w[1] + w[3]) / 2): _muretto(piatti, w[0], w[1], w[2], w[3], 0.8, 0.9, siepe)
	for w in G.CNT_WALLS:  # siepe del bordo (0.33), più alta e larga
		if dentro.call((w[0] + w[2]) / 2, (w[1] + w[3]) / 2): _muretto(piatti, w[0], w[1], w[2], w[3], 1.1, 1.2, siepe.darkened(0.05))
	for a: Array in G.CNT_AIU:  # aiuole: bordo di siepe
		for i in a.size():
			var p: Array = a[i]; var q: Array = a[(i + 1) % a.size()]
			if dentro.call((p[0] + q[0]) / 2 * M, (p[1] + q[1]) / 2 * M): _muretto(piatti, p[0] * M, p[1] * M, q[0] * M, q[1] * M, 0.9, 0.6, siepe.lightened(0.05))
	# anfiteatro: gradoni veri a semicerchio, 42 cm l'uno, che salgono verso fuori
	var A: Array = G.CNT_ANF; var c: Array = A[0]
	if dentro.call(c[0] * M, c[1] * M):
		var r0: float = A[2]; var r1: float = A[3]; var n: int = A[4]; var a0 := deg_to_rad(A[1]) + PI / 2
		var base := _p3(c[0] * M, c[1] * M) - Vector3(0, 0.05, 0); var SEG := 16
		for k in n:
			var ra := r0 + (r1 - r0) * k / n; var rb := r0 + (r1 - r0) * (k + 1) / n; var h := 0.42 * (k + 1) + 0.05
			var col := Color8(170 + k * 18, 160 + k * 18, 135 + k * 18)
			for j in SEG:
				var t0 := a0 + PI * j / SEG; var t1 := a0 + PI * (j + 1) / SEG
				var d0 := Vector3(cos(t0), 0, sin(t0)); var d1 := Vector3(cos(t1), 0, sin(t1))
				var up := Vector3(0, h, 0)
				piatti.quad(base + d0 * ra + up, base + d1 * ra + up, base + d1 * rb + up, base + d0 * rb + up, Vector3.UP, col)  # seduta
				piatti.quad(base + d0 * ra, base + d1 * ra, base + d1 * ra + up, base + d0 * ra + up, -(d0 + d1).normalized(), col.darkened(0.18))  # alzata
				if k == n - 1: piatti.quad(base + d0 * rb, base + d1 * rb, base + d1 * rb + up, base + d0 * rb + up, (d0 + d1).normalized(), col.darkened(0.25))
	# palco a D, legno: una pedana che segue il terreno (0.14.1: piatta alla quota del centro, da un lato finiva sotto terra)
	var PP: Array = G.CNT_PALCO_P
	if PP.size() > 2:
		var cc := Vector2.ZERO
		for q in PP: cc += Vector2(q[0], q[1])
		cc /= PP.size()
		if dentro.call(cc.x * M, cc.y * M):
			var P3 := func(q: Vector2, su: float) -> Vector3: return _p3(q.x * M, q.y * M, su)
			for i in PP.size():
				var p0 := Vector2(PP[i][0], PP[i][1]); var p1 := Vector2(PP[(i + 1) % PP.size()][0], PP[(i + 1) % PP.size()][1]); var n := maxi(1, ceili(p0.distance_to(p1) / 1.5))
				for t in n:
					var a0 := p0.lerp(p1, float(t) / n); var a1 := p0.lerp(p1, float(t + 1) / n)
					for k in 6:
						var r0 := k / 6.0; var r1 := (k + 1) / 6.0
						piatti.quad(P3.call(cc.lerp(a0, r0), .26), P3.call(cc.lerp(a1, r0), .26), P3.call(cc.lerp(a1, r1), .26), P3.call(cc.lerp(a0, r1), .26), Vector3.UP, Color("#a88458"))
					var v := (a1 - a0).orthogonal().normalized(); if v.dot(a0 - cc) < 0: v = -v
					piatti.quad(P3.call(a0, -.3), P3.call(a1, -.3), P3.call(a1, .26), P3.call(a0, .26), Vector3(v.x, 0, v.y), Color("#6d5134"))
			# assi: righe scure ogni 70 cm
			var D := PackedVector2Array(PP.map(func(q) -> Vector2: return Vector2(q[0], q[1]))); var u := -14.0
			while u < 14:
				for L in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([cc + Vector2(-20, u), cc + Vector2(20, u)]), D): Arredi3D.tratto(self, piatti, L[0] * M, L[-1] * M, .05, .18, .275, Color("#7d6040"))
				u += .7
	# parco giochi
	for gg in G.CNT_GIOCHI:
		var X: float = gg[1] * M; var Y: float = gg[2] * M
		if not dentro.call(X, Y): continue
		_gioco(String(gg[0]), X, Y, gg[3], piatti, ogg)
	# tavolini di Supio e Marilena con gli ombrelloni
	for t in G.CNT_TAVOLI:
		if dentro.call(t.x, t.y): ogg.tavolino.append([_tr(t.x, t.y, t.a, 1.0), Color(.75, .75, .75) if t.lo.chi == "Marilena" else Color.WHITE])
	for o in G.CNT_OMBR:
		if dentro.call(o.x, o.y): ogg.ombrellone.append([_tr(o.x, o.y, 0.0, 1.0), Color(o.c)])
## giochi dei parchi (Cantaro, giardini di San Gavino)
func _gioco(k: String, X: float, Y: float, gradi: float, piatti: Arr, ogg: Dictionary) -> void:
	var ang := deg_to_rad(gradi); var u := Vector3(cos(ang), 0, sin(ang)); var w := Vector3(-sin(ang), 0, cos(ang)); var b := _p3(X, Y)
	match k:
		"scivolo":
			piatti.scatola(b - u * 0.85, 0.45, 0.5, 1.5, ang, Color("#d24b3c"))  # torretta con la scaletta
			var t0 := b - u * 0.4 + Vector3(0, 1.5, 0); var t1 := b + u * 1.4 + Vector3(0, 0.15, 0)
			piatti.quad(t0 - w * 0.4, t0 + w * 0.4, t1 + w * 0.4, t1 - w * 0.4, (t1 - t0).cross(w).normalized() * -1, Color("#e0b02e"))
		"altalena":
			for sg in [-1.0, 1.0]: piatti.scatola(b + u * sg * 1.6, 0.06, 0.5, 2.2, ang, Color("#3b5f8a"))
			piatti.scatola(b + Vector3(0, 2.1, 0), 1.65, 0.06, 0.12, ang, Color("#3b5f8a"))
			for sg in [-1.0, 1.0]:
				piatti.scatola(b + u * sg * 0.7 + Vector3(0, 0.45, 0), 0.25, 0.15, 0.06, ang, Color("#e0b02e"))
				piatti.scatola(b + u * sg * 0.7 + Vector3(0, 0.5, 0), 0.015, 0.015, 1.6, ang, Color("#555555"))
		"giostrina":
			_cilindro(piatti, b + Vector3(0, 0.15, 0), 1.1, 0.12, Color("#3f8fd0"), 14)
			_cilindro(piatti, b, 0.12, 0.9, Color("#d24b3c"), 6)
		"molla":
			piatti.scatola(b, 0.06, 0.06, 0.5, ang, Color("#888888")); piatti.scatola(b + Vector3(0, 0.5, 0), 0.4, 0.15, 0.25, ang, Color("#4caf50"))
		"casetta":  # rossa, col tetto a punta
			piatti.scatola(b, .9, .8, 1.3, ang, Color("#c8402f")); piatti.scatola(b + w * .78 + Vector3(0, .1, 0), .3, .06, .9, ang, Color("#3a2a22"))
			for sg in [-1.0, 1.0]:
				piatti.quad(b - u * 1.05 + w * sg * .95 + Vector3(0, 1.2, 0), b + u * 1.05 + w * sg * .95 + Vector3(0, 1.2, 0), b + u * 1.05 + Vector3(0, 2.0, 0), b - u * 1.05 + Vector3(0, 2.0, 0), (w * sg + Vector3.UP).normalized(), Color("#e0b02e"))
				piatti.tri(b + u * sg * .9 - w * .8 + Vector3(0, 1.3, 0), b + u * sg * .9 + w * .8 + Vector3(0, 1.3, 0), b + u * sg * .9 + Vector3(0, 1.95, 0), u * sg, Color("#c8402f"))
		_: ogg.panchina.append([_tr(X, Y, ang, 1.0), Color.WHITE])
# ------------------------------------------------------------------ oggetti generati (o modelli veri da data/modelli3d.json)
func _leggi_modelli() -> void:
	var t := FileAccess.get_file_as_string("res://data/modelli3d.json")
	var j = JSON.parse_string(t) if t != "" else null
	if j is Dictionary: modelli = j

## mesh di un modello vero (glTF importato) se c'è nella tabella e nel progetto, altrimenti null
func _modello(nome: String) -> Mesh:
	var p: String = modelli.get(nome, {}).get("file", "") if modelli.get(nome) is Dictionary else ""
	if p == "" or not ResourceLoader.exists(p): return null
	var sc = load(p)
	if not sc is PackedScene: return null
	var n: Node = sc.instantiate()
	var mi := n.find_children("*", "MeshInstance3D", true, false)
	var m: Mesh = (mi[0] as MeshInstance3D).mesh if mi.size() else null
	n.free()
	return m

func _crea_oggetti() -> void:
	Arredi3D.prepara()
	for f in 3: mesh_alb.append([_m_albero3d(f), _m_albero3d(f, true), _m_albero3d(f, true, true)])  # 0.13.3: carte, piena, lontana
	mesh_cesp3d = _m_cespuglio3d()
	var gen := {albero = _m_albero(), cespuglio = _m_cespuglio(), lampione = _m_lampione(), panchina = _m_panchina(), tavolino = _m_tavolino(), cassonetto = _m_cassonetto(), ombrellone = _m_ombrellone()}
	gen.merge(Luoghi3D.modelli(self, func() -> Arr: return Arr.new()))  # 0.16.1: porte, canestri, reti
	for k in gen:
		var vero := _modello(k)
		mesh_ogg[k] = vero if vero else gen[k]
		if vero: print("Città3D: modello vero per %s" % k); veri[k] = float(modelli[k].get("scala", 1.0))
	for m in mesh_ogg.values() + [mesh_cesp3d] + mesh_alb.map(func(x) -> Mesh: return x[1]): _tri(m)  # nella cache: i thread la leggono soltanto

func _am(a: Arr) -> ArrayMesh:
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a.arrays(), [], {}, Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); return m

## sfera bassa (ciuffo di chioma), facce piatte
func _palla(a: Arr, c: Vector3, r: Vector3, col: Color, seg := 7, anelli := 4) -> void:
	var P := func(i: int, j: int) -> Vector3:
		var th := PI * j / anelli; var ph := TAU * i / seg
		return c + Vector3(sin(th) * cos(ph) * r.x, cos(th) * r.y, sin(th) * sin(ph) * r.z)
	for j in anelli:
		for i in seg:
			var p1: Vector3 = P.call(i, j); var p2: Vector3 = P.call(i + 1, j); var p3: Vector3 = P.call(i + 1, j + 1); var p4: Vector3 = P.call(i, j + 1)
			var n := ((p1 + p2 + p3 + p4) / 4 - c).normalized()
			var k := col.darkened(0.25 * (1.0 - (n.y * 0.5 + 0.5)))
			if j == 0: a.tri(p1, p3, p4, n, k)
			elif j == anelli - 1: a.tri(p1, p2, p3, n, k)
			else: a.quad(p1, p2, p3, p4, n, k)
func _cilindro(a: Arr, c: Vector3, r: float, h: float, col: Color, seg := 6) -> void:
	for i in seg:
		var a0 := TAU * i / seg; var a1 := TAU * (i + 1) / seg
		var p0 := c + Vector3(cos(a0) * r, 0, sin(a0) * r); var p1 := c + Vector3(cos(a1) * r, 0, sin(a1) * r)
		var n := Vector3(cos((a0 + a1) / 2), 0, sin((a0 + a1) / 2))
		a.quad(p0, p1, p1 + Vector3(0, h, 0), p0 + Vector3(0, h, 0), n, col)
		a.tri(c + Vector3(0, h, 0), p0 + Vector3(0, h, 0), p1 + Vector3(0, h, 0), Vector3.UP, col)

func _m_albero() -> ArrayMesh:
	var a := Arr.new()
	_cilindro(a, Vector3(0, -0.2, 0), 0.1, 1.3, Color("#5a4230"))
	var v := Color("#4f7a34")
	for q in [[0, 1.2, 0, .66], [.45, 1.0, .2, .52], [-.4, 1.0, .25, .52], [.05, 0.98, -.45, .52]]:  # 4 ciuffi da 30 triangoli: ~130 a albero
		_palla(a, Vector3(q[0], q[1], q[2]), Vector3(q[3], q[3] * 0.85, q[3]), v.lightened(q[1] * 0.08), 6, 3)
	return _am(a)
## 0.13.2: albero a carte di foglie (prova di Gem, 170 triangoli). Tre forme: 0 tonda (leccio, verde acido, giallo), 1 larga e
## bassa col tronco storto (olivo, sughera), 2 ovale alta. leggero = versione lontana (meno carte, più grandi, tronco a 3 lati).
## Misure ridotte di 0,32 per stare sulla scala dei vecchi alberi (r di alberi_cella).
const FORME_ALBERO := [  # [raggi della chioma, centro della chioma, tronco: altezza, piega]
	[Vector3(1.45, 1.15, 1.45), 3.9, 2.6, 0.0],
	[Vector3(1.75, 0.85, 1.75), 3.2, 2.1, 0.55],
	[Vector3(1.15, 1.55, 1.15), 4.4, 2.9, 0.1]]
func _m_albero3d(forma: int, leggero := false, lontano := false) -> ArrayMesh:
	var a := Arr.new(); a.uv = true
	var F: Array = FORME_ALBERO[forma]; var R: Vector3 = F[0]; var cy: float = F[1]; var th: float = F[2]; var pg: float = F[3]
	var r := RandomNumberGenerator.new(); r.seed = 4 + forma * 17
	var s := 0.32
	var tr := Color(1, 0, 0, 0.5)
	# tronco: due tratti (storto per olivi e sughere)
	var seg := 3 if leggero else 5
	var p0 := Vector3.ZERO; var p1 := Vector3(pg * 0.5, th * 0.55, pg * 0.2); var p2 := Vector3(pg * 0.15, th, -pg * 0.25)
	for t in [[p0, p1, 0.3, 0.22], [p1, p2, 0.22, 0.16]]:
		if leggero and t[0] != p0: break
		var A: Vector3 = t[0]; var B: Vector3 = t[1] if not leggero else p2
		for i in seg:
			var a0 := TAU * i / seg; var a1 := TAU * (i + 1) / seg
			var q := [A + Vector3(cos(a0), 0, sin(a0)) * t[2], A + Vector3(cos(a1), 0, sin(a1)) * t[2], B + Vector3(cos(a1), 0, sin(a1)) * t[3], B + Vector3(cos(a0), 0, sin(a0)) * t[3]]
			var nn := Vector3(cos((a0 + a1) / 2), 0, sin((a0 + a1) / 2))
			a.quad(q[0] * s, q[1] * s, q[2] * s, q[3] * s, nn, tr)
	var c := Vector3(p2.x, cy, p2.z)
	var lobi := [[Vector3(0, .5, 0), 1.0], [Vector3(1.15, -.35, .5), .74], [Vector3(-1.1, -.3, .55), .76], [Vector3(.1, -.35, -1.2), .74]]
	if lontano: lobi = [[Vector3(0, .15, 0), 1.45]]  # una palla larga come tutta la chioma (26 triangoli col tronco)
	if leggero:  # chioma piena: quattro ciuffi a sfera (5 spicchi, 3 anelli: 80 triangoli) dentro le carte, UV per la grana delle foglie
		for li in lobi.size():
			var lb: Array = lobi[li]
			var Rl: Vector3 = R * float(lb[1]) * 1.0
			var cc: Vector3 = c + lb[0] * Vector3(R.x / 1.45, R.y / 1.15, R.z / 1.45)
			var zona: float = [.75, .3, .55, .2][li]
			var P := func(i: int, j: int) -> Vector3:
				var t := PI * j / 3.0; var ph := TAU * i / 5.0 + li
				return Vector3(sin(t) * cos(ph), cos(t), sin(t) * sin(ph))
			for j in 3:
				for i in 5:
					var d := [P.call(i, j), P.call(i + 1, j), P.call(i + 1, j + 1), P.call(i, j + 1)]
					var q: Array = d.map(func(x: Vector3) -> Vector3: return (cc + x * Rl) * s)
					var uvs: Array = [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)].map(func(x: Vector2) -> Vector2: return x * Vector2(0.9, 0.7))
					var cols: Array = d.map(func(x: Vector3) -> Color: return Color(0, 0, zona, clampf(((cc + x * Rl).y - cy + 1.6) / 3.4, 0, 1)))
					var nm: Array = d.map(func(x: Vector3) -> Vector3: return (x + Vector3(0, .3, 0)).normalized())  # normali morbide
					if j > 0: _tri_c(a, q[0], q[1], q[2], [nm[0], nm[1], nm[2]], cols[0], cols[1], cols[2], uvs[0], uvs[1], uvs[2])
					if j < 2: _tri_c(a, q[0], q[2], q[3], [nm[0], nm[2], nm[3]], cols[0], cols[2], cols[3], uvs[0], uvs[2], uvs[3])
		return _am(a)
	for i in 40:  # carte di foglie (senza nucleo: il nucleo è la chioma piena, sempre disegnata)
		var lb: Array = lobi[i % 4]
		var y := 1 - 2 * (i / 4 + .5) / 10.0; var ph := (i / 4) * 2.39996 + (i % 4) * 1.3; var rr := sqrt(maxf(0.0, 1 - y * y))
		var n := Vector3(cos(ph) * rr, y, sin(ph) * rr); var bz := 1 + .16 * sin(ph * 1.7 + y * 4)
		var lo: Vector3 = lb[0] * Vector3(R.x / 1.45, R.y / 1.15, R.z / 1.45)
		var o: Vector3 = c + lo + n * R * float(lb[1]) * bz * .85
		var u := n.cross(Vector3(.2, 1, .1)).normalized(); var v := n.cross(u); var ro := r.randf() * TAU
		var uu := (u * cos(ro) + v * sin(ro)) * 1.05; var vv := (v * cos(ro) - u * sin(ro)) * 1.05
		var k := 2.4  # foglie piccole: la texture si ripete
		var q := [[o - uu - vv, Vector2(0, 0)], [o + uu - vv, Vector2(k, 0)], [o + uu + vv, Vector2(k, k)], [o - uu + vv, Vector2(0, k)]]
		var col := Color(0, 0, clampf([.75, .3, .55, .2][i % 4] + sin(i * 2.1) * .2, 0, 1), clampf((o.y - cy + 1.6) / 3.4, 0, 1))
		var nr := (n + Vector3(0, .35, 0)).normalized()
		a.tri(q[0][0] * s, q[1][0] * s, q[2][0] * s, nr, col, q[0][1], q[1][1], q[2][1])
		a.tri(q[0][0] * s, q[2][0] * s, q[3][0] * s, nr, col, q[0][1], q[2][1], q[3][1])
	return _am(a)
## triangolo con colore, UV e normale per vertice (Arr.tri ne ha uno solo)
func _tri_c(a: Arr, p0: Vector3, p1: Vector3, p2: Vector3, n: Array, c0: Color, c1: Color, c2: Color, u0: Vector2, u1: Vector2, u2: Vector2) -> void:
	var n0: Vector3 = n[0]; var n1: Vector3 = n[1]; var n2: Vector3 = n[2]
	if (p1 - p0).cross(p2 - p0).dot(n0 + n1 + n2) > 0: var t := p1; p1 = p2; p2 = t; var tc := c1; c1 = c2; c2 = tc; var tu := u1; u1 = u2; u2 = tu; var tn := n1; n1 = n2; n2 = tn
	a.V.append_array([p0, p1, p2]); a.N.append_array([n0, n1, n2]); a.C.append_array([c0, c1, c2]); a.ID.append_array([a.cur, a.cur, a.cur])
	if a.uv: a.UV.append_array([u0, u1, u2])
	if a.uv2: a.UV2.append_array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
## cespuglio (macchia) con la stessa tecnica: due ciuffi di carte e il nucleo, circa 60 triangoli
func _m_cespuglio3d() -> ArrayMesh:
	var a := Arr.new(); a.uv = true
	var r := RandomNumberGenerator.new(); r.seed = 11
	for b in [[Vector3(0, .32, 0), Vector3(.62, .42, .62)], [Vector3(.38, .24, .22), Vector3(.42, .32, .42)]]:
		var c: Vector3 = b[0]; var R: Vector3 = b[1]
		var nb := 7 if R.x > .5 else 5
		for i in nb:
			var y := 1 - 2 * (i + .5) / float(nb); var ph := i * 2.39996; var rr := sqrt(maxf(0.0, 1 - y * y))
			var n := Vector3(cos(ph) * rr, maxf(y, -0.3), sin(ph) * rr).normalized()
			var o: Vector3 = c + n * R * .8
			var u := n.cross(Vector3(.2, 1, .1)).normalized(); var v := n.cross(u); var ro := r.randf() * TAU
			var uu := (u * cos(ro) + v * sin(ro)) * .34; var vv := (v * cos(ro) - u * sin(ro)) * .34
			var col := Color(0, 0, clampf(.5 + sin(i * 2.1) * .3, 0, 1), clampf(o.y / .8, 0, 1))
			var nr := (n + Vector3(0, .35, 0)).normalized()
			a.tri(o - uu - vv, o + uu - vv, o + uu + vv, nr, col, Vector2(0, 0), Vector2(1.6, 0), Vector2(1.6, 1.6))
			a.tri(o - uu - vv, o + uu + vv, o - uu + vv, nr, col, Vector2(0, 0), Vector2(1.6, 1.6), Vector2(0, 1.6))
		for kk in 5:
			var a0 := TAU * kk / 5; var a1 := TAU * (kk + 1) / 5
			var w := [c + Vector3(cos(a0), 0, sin(a0)) * R * .8, c + Vector3(0, R.y * .8, 0), c + Vector3(cos(a1), 0, sin(a1)) * R * .8]
			a.tri(w[0], w[1], w[2], Vector3.UP, Color(0, 1, .3, .3), Vector2(.5, .5), Vector2(.5, .5), Vector2(.5, .5))
	return _am(a)
func _m_cespuglio() -> ArrayMesh:
	var a := Arr.new()
	_palla(a, Vector3(0, 0.25, 0), Vector3(0.6, 0.45, 0.6), Color("#557d38"), 6, 3)
	_palla(a, Vector3(0.35, 0.2, 0.2), Vector3(0.4, 0.35, 0.4), Color("#4a7232"), 5, 3)
	return _am(a)
func _m_lampione() -> ArrayMesh:
	var a := Arr.new(); var g := Color("#3a3d42")
	a.scatola(Vector3(0, -0.2, 0), 0.07, 0.07, 4.9, 0, g)
	a.scatola(Vector3(0, 4.6, 0.45), 0.05, 0.45, 0.08, 0, g)
	a.scatola(Vector3(0, 4.4, 0.9), 0.16, 0.22, 0.25, 0, g)
	a.scatola(Vector3(0, 4.38, 0.9), 0.13, 0.18, 0.03, 0, Color(1.0, 0.86, 0.6, 0.9))  # lampada: si accende al tramonto
	return _am(a)
func _m_panchina() -> ArrayMesh:
	var a := Arr.new(); var l := Color("#8a6a48"); var f := Color("#3a3a3e")
	for x in [-0.8, 0.8]: a.scatola(Vector3(x, 0, 0), 0.05, 0.25, 0.45, 0, f)
	a.scatola(Vector3(0, 0.42, 0), 0.9, 0.22, 0.06, 0, l)
	a.scatola(Vector3(0, 0.5, -0.24), 0.9, 0.03, 0.4, 0, l)
	return _am(a)
func _m_tavolino() -> ArrayMesh:
	var a := Arr.new()
	_cilindro(a, Vector3(0, 0.72, 0), 0.38, 0.04, Color("#f4f1ea"), 10)
	a.scatola(Vector3.ZERO, 0.03, 0.03, 0.72, 0, Color("#5d5a55"))
	for s in [-1.0, 1.0]:
		a.scatola(Vector3(s * 0.7, 0, 0), 0.2, 0.2, 0.45, 0, Color("#d6d1c4"))
		a.scatola(Vector3(s * 0.88, 0.45, 0), 0.03, 0.2, 0.42, 0, Color("#d6d1c4"))
	return _am(a)
## ombrellone dei tavolini del Cantaro: palo e tela a otto spicchi (bianca: il colore lo dà l'istanza)
func _m_ombrellone() -> ArrayMesh:
	var a := Arr.new()
	a.scatola(Vector3.ZERO, 0.03, 0.03, 2.35, 0, Color("#d8d8d8"))
	var top := Vector3(0, 2.55, 0); var r := 2.7; var y := 2.05
	for i in 8:
		var a0 := i * TAU / 8; var a1 := (i + 1) * TAU / 8
		var p0 := Vector3(cos(a0) * r, y, sin(a0) * r); var p1 := Vector3(cos(a1) * r, y, sin(a1) * r)
		var n := (p1 - top).cross(p0 - top).normalized()
		if n.y < 0: n = -n
		a.tri(top, p0, p1, n, Color.WHITE if i % 2 == 0 else Color(.93, .93, .93))
		a.tri(top, p1, p0, -n, Color(.8, .8, .8))  # sotto
	return _am(a)
func _m_cassonetto() -> ArrayMesh:
	var a := Arr.new()
	a.scatola(Vector3(0, 0, 0), 0.75, 0.45, 1.15, 0, Color("#3f6b45"))
	a.scatola(Vector3(0, 1.15, 0), 0.78, 0.48, 0.08, 0, Color("#2f5034"))
	return _am(a)

# ------------------------------------------------------------------ auto: la Panda e le altre in 3D, mosse dalla fisica di sempre
const AUTO := {  # lunghezza e larghezza da MODELS (px = dm), altezza, cabina (inizio, fine in frazioni della lunghezza da dietro), tetto
	panda = [3.8, 1.9, 0.75, .12, .7, .62], berlina = [4.6, 2.1, 0.7, .22, .7, .55], pickup = [4.8, 2.2, 0.8, .5, .78, .65],
	furgone = [5.2, 2.3, 1.0, .0, .86, 1.0], ape = [3.0, 1.6, 0.7, .62, .95, .75], carabinieri = [4.6, 2.1, 0.7, .22, .7, .55]}
func _m_auto(modello: String, colore: String) -> Mesh:
	var key := modello + colore
	if mesh_auto.has(key): return mesh_auto[key]
	var vero := _modello(modello)
	if vero: mesh_auto[key] = vero; veri[modello] = float(modelli[modello].get("scala", 1.0)); return vero
	var d: Array = AUTO.get(modello, AUTO.panda)
	var L: float = d[0]; var Wd: float = d[1] * 0.92; var hb: float = d[2]; var c0: float = d[3]; var c1: float = d[4]; var hc: float = d[5]
	var col := Color(colore) if colore != "" else Color("#c8c8c8")
	var a := Arr.new(); var vetro := Color("#1b2430")
	# scocca
	a.scatola(Vector3(0, 0.28, 0), L / 2, Wd / 2, hb, 0, col)
	if modello == "ape":
		a.scatola(Vector3(-L * 0.18, 0.28 + hb, 0), L * 0.3, Wd / 2 * 0.95, 0.45, 0, Color("#5b4a38"))
	if modello == "pickup":
		for s in [-1.0, 1.0]: a.scatola(Vector3(-L * 0.25, 0.28 + hb, s * (Wd / 2 - 0.06)), L * 0.25, 0.05, 0.3, 0, col.darkened(0.2))
	# cabina rastremata: vetri sui lati, tetto del colore della scocca
	var xa := -L / 2 + L * c0; var xb := -L / 2 + L * c1; var y0 := 0.28 + hb; var y1 := y0 + hc
	var rs := 0.12 if modello != "furgone" else 0.03
	var w0 := Wd / 2 * 0.96; var w1 := Wd / 2 * (0.78 if modello != "furgone" else 0.95)
	var b := [Vector3(xa, y0, -w0), Vector3(xb, y0, -w0), Vector3(xb, y0, w0), Vector3(xa, y0, w0)]
	var t := [Vector3(xa + rs, y1, -w1), Vector3(xb - rs * 2.5, y1, -w1), Vector3(xb - rs * 2.5, y1, w1), Vector3(xa + rs, y1, w1)]
	a.quad(t[0], t[1], t[2], t[3], Vector3.UP, col.lightened(0.05))
	for i in 4:
		var j := (i + 1) % 4
		var n: Vector3 = (b[i] + b[j] + t[i] + t[j]) / 4; n.y = 0; n = n.normalized()
		a.quad(b[i], b[j], t[j], t[i], n, vetro)
	# ruote
	var r := 0.3; var wx := L * 0.32
	var ruote := [[wx, 1], [-wx, 1], [wx, -1], [-wx, -1]] if modello != "ape" else [[L * 0.38, 0], [-wx, 1], [-wx, -1]]
	for q in ruote:
		var c := Vector3(q[0], r, q[1] * (Wd / 2 - 0.05))
		for i in 8:
			var a0 := TAU * i / 8; var a1 := TAU * (i + 1) / 8
			var p0 := c + Vector3(cos(a0) * r, sin(a0) * r, 0); var p1 := c + Vector3(cos(a1) * r, sin(a1) * r, 0)
			var dz := Vector3(0, 0, 0.11)
			a.quad(p0 - dz, p1 - dz, p1 + dz, p0 + dz, Vector3(cos((a0 + a1) / 2), sin((a0 + a1) / 2), 0), Color("#151515"))
			a.tri(c + dz * signf(q[1] + 0.01), p0 + dz * signf(q[1] + 0.01), p1 + dz * signf(q[1] + 0.01), Vector3(0, 0, signf(q[1] + 0.01)), Color("#2a2a2a"))
	# fari e luci di dietro
	for s in [-1.0, 1.0]:
		a.scatola(Vector3(L / 2 - 0.02, 0.6, s * (Wd / 2 - 0.3)), 0.04, 0.18, 0.12, 0, Color(1, 0.97, 0.8, 0.95))
		a.scatola(Vector3(-L / 2 + 0.02, 0.62, s * (Wd / 2 - 0.25)), 0.04, 0.16, 0.12, 0, Color(0.85, 0.12, 0.1, 0.95))
	if modello == "carabinieri": a.scatola(Vector3((xa + xb) / 2, y1, 0), 0.15, 0.5, 0.12, 0, Color("#2d7bff"))
	var m := _am(a); mesh_auto[key] = m
	return m

func _auto() -> void:
	var vis := rect_vista.grow(300.0)
	var visti := {}
	for c in G.cars:
		if not vis.has_point(Vector2(c.x, c.y)): continue
		visti[c] = true
		var mi: MeshInstance3D = auto3d.get(c)
		if mi == null:
			mi = MeshInstance3D.new(); mi.material_override = M.lucido; add_child(mi); auto3d[c] = mi
			mi.set_meta("k", "")
		var k: String = (c.model if c.model != "" else "panda") + c.color
		if mi.get_meta("k") != k:
			mi.mesh = _m_auto(c.model if c.model != "" else "panda", c.color); mi.set_meta("k", k)
			mi.material_override = null if veri.has(c.model if c.model != "" else "panda") else M.lucido
		var L: float = AUTO.get(c.model if c.model != "" else "panda", AUTO.panda)[0] * G.PXM / 2
		var fx := cos(c.a); var fy := sin(c.a)
		var hf := _alt(c.x + fx * L, c.y + fy * L); var hb := _alt(c.x - fx * L, c.y - fy * L)
		var x := Vector3(fx, (hf - hb) / (2 * L / G.PXM), fy).normalized()
		var z := x.cross(Vector3.UP).normalized(); var y := z.cross(x)
		mi.transform = Transform3D(Basis(x, y, z), _p3(c.x + c.vx * c.res, c.y + c.vy * c.res) + Vector3(0, -0.05, 0))
	for c in auto3d.keys():
		if not visti.has(c): (auto3d[c] as Node).queue_free(); auto3d.erase(c)

## 0.13.4: le sbarre dell'ospedale e del parcheggio, a 1 m da terra (prima si vedevano solo dipinte a terra): il braccio si alza davvero
var _sbar: Array = []
var _pal: Array = []
func _sbarre() -> void:
	if _sbar.is_empty():
		for s in [G.SB, G.PB]:
			var n := Node3D.new(); n.position = _p3(s.x, s.y); n.rotation.y = -float(s.a); add_child(n)
			var a := Arr.new(); a.scatola(Vector3.ZERO, .22, .22, 1.15, 0, Color("#f2c230"))
			var pal := MeshInstance3D.new(); pal.mesh = _am(a); pal.material_override = M.colore; n.add_child(pal)
			var b := Arr.new(); var L: float = s.len / G.PXM; var k := 0; var u := 0.0
			while u < L: var l := minf(.6, L - u); b.scatola(Vector3(u + l / 2, -.05, 0), l / 2, .05, .1, 0, Color("#d23c2c") if k % 2 else Color("#f6f4ee")); u += .6; k += 1
			var br := MeshInstance3D.new(); br.mesh = _am(b); br.material_override = M.colore; br.position.y = .95; n.add_child(br); _sbar.append([s, n, br])
		for g in G.OW_GATES:  # 0.14.1: paletti a scomparsa dell'uscita
			for k in [-1, 0, 1]:
				var a := Arr.new(); _cilindro(a, Vector3.ZERO, .13, .75, Color("#e9e6df"), 8); _cilindro(a, Vector3(0, .5, 0), .135, .12, Color("#c0392b"), 8)
				var n := MeshInstance3D.new(); n.mesh = _am(a); n.material_override = M.colore; add_child(n); _pal.append([g, n, g.x + g.px * k * g.hw * .8, g.y + g.py * k * g.hw * .8])
	for q in _pal:
		q[1].visible = rect_vista.grow(100).has_point(Vector2(q[2], q[3]))
		if q[1].visible: q[1].position = _p3(q[2], q[3], -.72 * float(q[0].open))
	for q in _sbar:
		q[1].visible = rect_vista.grow(100).has_point(Vector2(q[0].x, q[0].y)); q[1].position = _p3(q[0].x, q[0].y)  # segue il terreno cambiato con l'editor
		q[2].rotation.z = float(q[0].open) * 1.35

# ------------------------------------------------------------------ elicotteri (ospedale e Chilivani) e aerei leggeri (aerei.js)
## generati in codice; in data/modelli3d.json "elicottero" e "aereo" per i modelli veri (muso verso +X, rotore a parte)
## ponytail: quota stilizzata (elicottero fino a ~25 m, aereo ~30 m): più in alto uscirebbero dalla camera che guarda il suolo
func _m_elicottero() -> Mesh:
	var vero := _modello("elicottero")
	if vero: return vero
	var a := Arr.new(); var verde := Color("#6d8a3a"); var aranc := Color("#e8762c"); var nero := Color("#2c2c2c")
	_palla(a, Vector3(0.3, 1.5, 0), Vector3(2.4, 1.1, 1.25), verde, 10, 6)
	_palla(a, Vector3(1.6, 1.55, 0), Vector3(1.2, 0.85, 1.0), Color(0.63, 0.82, 0.92, 0.9), 8, 5)  # vetri davanti
	a.scatola(Vector3(-0.9, 0.9, 0), 0.25, 1.28, 1.2, 0, aranc)
	a.scatola(Vector3(-4.2, 1.55, 0), 2.4, 0.18, 0.4, 0, Color("#3d4a3a"))  # trave di coda
	a.scatola(Vector3(-6.3, 1.4, 0), 0.25, 0.08, 1.3, 0, aranc)
	for s in [-1.0, 1.0]:
		a.scatola(Vector3(0.2, 0.05, s * 1.15), 1.9, 0.07, 0.1, 0, nero)  # pattini
		for x in [-0.8, 1.1]: a.scatola(Vector3(x, 0.1, s * 1.0), 0.05, 0.05, 0.6, 0, nero)
	_cilindro(a, Vector3(0.3, 2.55, 0), 0.18, 0.4, nero)
	return _am(a)
func _m_rotore(r: float, largo: float) -> Mesh:
	var a := Arr.new()
	a.scatola(Vector3.ZERO, r, largo, 0.05, 0, Color("#262626")); a.scatola(Vector3.ZERO, largo, r, 0.05, 0, Color("#262626"))
	return _am(a)
func _m_aereo(c1: String, c2: String) -> Mesh:
	var vero := _modello("aereo")
	if vero: return vero
	var a := Arr.new(); var k1 := Color(c1); var k2 := Color(c2)
	_palla(a, Vector3(0.2, 1.3, 0), Vector3(3.6, 0.75, 0.7), k1, 10, 6)  # fusoliera
	_palla(a, Vector3(1.2, 1.75, 0), Vector3(0.9, 0.45, 0.6), Color(0.6, 0.78, 0.9, 0.9), 8, 4)
	a.scatola(Vector3(0.5, 2.0, 0), 0.95, 4.8, 0.12, 0, k1)  # ala alta
	for s in [-1.0, 1.0]: a.scatola(Vector3(0.5, 2.03, s * 4.55), 0.97, 0.3, 0.12, 0, k2)
	a.scatola(Vector3(-3.4, 1.35, 0), 0.45, 1.7, 0.1, 0, k1)  # piano di coda
	a.scatola(Vector3(-3.4, 1.4, 0), 0.5, 0.06, 1.3, 0, k2)
	for s in [-1.0, 1.0]: a.scatola(Vector3(0.6, 0, s * 1.0), 0.1, 0.06, 0.9, 0, Color("#333"))  # carrello
	return _am(a)
func _velivoli() -> void:
	var vis := rect_vista.grow(800.0); var visti := {}
	var lista: Array = []
	for h in G.HELIS: lista.append([h, true])
	for p in G.PLANES: lista.append([p, false])
	for e in lista:
		var o = e[0]; var heli: bool = e[1]
		var x: float = o.x; var y: float = o.y; var a: float = o.a
		if heli and o.x_.get("where", "world") == "tetto":
			if o != G.HELI: continue
			x = G.PAD.x; y = G.PAD.y; a = -PI / 2
		if not vis.has_point(Vector2(x, y)): continue
		visti[o] = true
		var n: Node3D = veliv.get(o)
		if n == null:
			n = Node3D.new(); add_child(n); veliv[o] = n
			var mi := MeshInstance3D.new(); n.add_child(mi)
			mi.mesh = _m_elicottero() if heli else _m_aereo(o.x_.c1, o.x_.c2)
			if not (veri.has("elicottero") if heli else veri.has("aereo")): mi.material_override = M.lucido
			var r := MeshInstance3D.new(); r.name = "rotore"; n.add_child(r); r.material_override = M.colore
			if heli: r.mesh = _m_rotore(5.0, 0.12); r.position = Vector3(0.3, 2.95, 0)
			else: r.mesh = _m_rotore(0.9, 0.06); r.position = Vector3(3.85, 1.3, 0); r.rotation.z = PI / 2
		var al: float = o.alt if o.alt else 0.0
		var suolo := _alt(x, y)
		var h := suolo + al * (30.0 if not heli else 60.0) * (1.0 if not heli else .42)
		if heli and tetto_osp >= 0 and (o.x_.get("where") == "tetto" or G.on_pad(x, y)): h = tetto_osp + maxf(0, al - .3) * 25
		n.transform = Transform3D(Basis(Vector3.UP, -a), Vector3(x / G.PXM - O.x, h, y / G.PXM - O.y))
		var rot: float = o.x_.get("rot", 0.0)
		var r3: Node3D = n.get_node("rotore")
		if heli: r3.rotation.y = rot * 1.0
		else: r3.rotation = Vector3(rot, 0, PI / 2)
	for o in veliv.keys():
		if not visti.has(o): (veliv[o] as Node).queue_free(); veliv.erase(o)

# ------------------------------------------------------------------ personaggi 3D
func contorno_on() -> bool: return bool(G.ls_get("furo_contorno", true)) and not "--senza-contorno" in OS.get_cmdline_user_args()
func contorno(on: bool) -> void:
	if gem: gem.contorno(on)
	for p in passanti.values(): p.contorno(on)
	for p in _pool: p.contorno(on)
	for f in fissi: f.p.contorno(on)
func gem_casuale() -> void:  # tasto di debug: un aspetto a caso per GemButcher (non si salva)
	gem_ricetta = P3D.casuale(randi(), false)
	if gem: gem.imposta(gem_ricetta)
func gem_vero() -> void:
	gem_ricetta = P3D.gembutcher()
	if gem: gem.imposta(gem_ricetta)
## 0.13.4: un personaggio nuovo a fotogramma, di quelli già fatti durante il caricamento (_scorta) con una combinazione di pezzi già unita
var _nascite_f := -1
func _puo_nascere() -> bool:
	var f := Engine.get_process_frames()
	if f == _nascite_f: return false
	_nascite_f = f; return true
func _nuovo(R: Dictionary) -> Node3D:
	var t0 := Time.get_ticks_usec(); var p: Node3D = null
	for i in _pool.size():
		if _pool[i].corpo == R.corpo: p = _pool.pop_at(i); break
	var fatto := p == null
	if fatto: p = P3D.new()
	if not p.get_parent(): add_child(p)
	p.visible = true; p.dentro(false); p.scale = Vector3.ONE * PERS_SCALA; p.scala = PERS_SCALA; p.con_contorno = contorno_on(); p.salta(null)
	var u := P3D.pronta(R); p.imposta(R)
	G.ev("personaggio nuovo %.1f ms%s%s" % [(Time.get_ticks_usec() - t0) / 1000.0, ", scheletro da fare" if fatto else "", "" if u else ", pezzi da unire"])
	return p
func _libera(o) -> void:
	var p: Node3D = passanti[o]; p.visible = false; _pool.append(p); passanti.erase(o); _stato.erase(o); G.nascosti_3d.erase(o)
## stato del personaggio dal 2D: velocità dal movimento, pugno quando parte l'attacco, colpito quando parte il dolore, a terra se KO
func _anima(p: Node3D, o, dt: float, lont: bool) -> void:
	var st: Dictionary = _stato.get(o, {x = o.x, y = o.y, atk = 0.0, hurt = 0.0, v = 0.0})
	_velocita(st, Vector2(o.x, o.y), dt)
	var S = o.salto; if lont: S = null
	if armi: armi.tieni(p, o, dt, st)
	if o.atk > st.atk + .01: armi.colpo(p, o)
	if o.hurt > st.hurt + .01: st.dopo = true
	if st.get("dopo", false) and S == null: st.dopo = false; p.colpito()  # 0.13.4: prima finisce il salto, poi reagisce
	_salto(p, o, S)
	var fuori_t: bool = G.torneo != null and o == G.player and G.player.x_.g.out  # 0.16.0: preso al torneo = in piedi con le mani alzate
	p.mani_su(fuori_t); p.a_terra(not fuori_t and (o.state == "ko" or o.state == "dead" or o.lying or o.hp <= 0))
	p.muovi(st.v, dt)
	st.atk = o.atk; st.hurt = o.hurt; _stato[o] = st
	p.position = _pp(o.x, o.y, o.z + G.alza(o)); p.rotation.y = PI / 2 - o.a
	if is_same(o, G.player): p.posa("seduto" if o.x_.has("sedia") else "")  # 0.14.1: SIEDITI
	p.lontano(lont)
	if lont: p.avanza_lontano(dt)
## 0.13.4: velocità vera (anche in salita) di chi si aggiorna a passi alterni o dieci volte al secondo: strada diviso il tempo tra due
## spostamenti, non per fotogramma (prima andava a scatti tra 0 e il doppio, e i piedi pattinavano)
func _velocita(st: Dictionary, q: Vector2, dt: float) -> void:
	st.tt = st.get("tt", 0.0) + dt
	var d := Vector2(q.x - st.x, q.y - st.y).length() / G.PXM
	if d < .001 and st.tt < .22: return
	if d > .001 and not in_int: d = Vector2(d, G.quota(q.x, q.y) - G.quota(st.x, st.y)).length()
	var v := minf(d / maxf(st.tt, .001), 14.0)
	st.v = v if d < .001 and v < .1 else lerpf(st.v, v, 1 - exp(-22 * st.tt))
	st.x = q.x; st.y = q.y; st.tt = 0.0
func _salto(p: Node3D, o, S) -> void:
	if S == null: p.salta(null); return
	var d := Vector2(S.x1 - S.x0, S.y1 - S.y0).normalized(); var b := Vector2(S.x0, S.y0) + d * (float(S.b) + 1.5)
	p.salta(S, _pp(b.x, b.y, S.h + .06), Vector3(-d.y, 0, d.x))
## sbuffo di polvere (o fili d'erba) all'atterraggio
var _polv: CPUParticles3D
func polvere(xpx: float, ypx: float, suolo_: String) -> void:
	if not _polv:
		_polv = CPUParticles3D.new(); _polv.one_shot = true; _polv.emitting = false; _polv.amount = 10; _polv.lifetime = .45; _polv.explosiveness = 1.0
		_polv.direction = Vector3.UP; _polv.spread = 85.0; _polv.initial_velocity_min = .8; _polv.initial_velocity_max = 2.0; _polv.gravity = Vector3(0, -2.5, 0)
		_polv.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; _polv.emission_sphere_radius = .3; _polv.local_coords = false
		var c := Curve.new(); c.add_point(Vector2(0, .4)); c.add_point(Vector2(.3, 1)); c.add_point(Vector2(1, 0)); _polv.scale_amount_curve = c
		var q := QuadMesh.new(); q.size = Vector2(.35, .35); q.material = M.polvere; _polv.mesh = q; add_child(_polv)
	_polv.position = _pp(xpx, ypx, .1); _polv.color = Color("#7d9a55", .8) if suolo_ == "erba" else Color("#cfc4ae", .7); _polv.visible = true; _polv.restart()
var _gem_k := 0
var _piatti := {}  # passanti nascosti senza 3D (vista inclinata)
func _personaggi(dt: float) -> void:
	var pl = G.player
	if not gem:
		gem = P3D.new(); add_child(gem); gem.scale = Vector3.ONE * PERS_SCALA; gem.scala = PERS_SCALA
		gem.con_contorno = contorno_on()
	var gk: int = gem_ricetta.hash() if not gem_ricetta.is_empty() else P3D.chiave_look(G.player.look)
	gem.principale = true
	if gk != _gem_k:
		_gem_k = gk
		gem.imposta(gem_ricetta if not gem_ricetta.is_empty() else P3D.da_creatore(G.player.look, G.SKINS, G.HAIRCOLS, G.CLOTHES, G.PANTS))
	# GemButcher: sale e scende dall'auto con l'animazione, poi sparisce dentro
	var st: Dictionary = _stato.get(pl, {x = pl.x, y = pl.y, atk = 0.0, hurt = 0.0, v = 0.0, auto = null, t_auto = 0.0})
	if pl.in_car != st.get("auto"):
		if pl.in_car: gem.auto(true); st.t_auto = .45
		else: gem.auto(false); st.x = pl.x; st.y = pl.y
		st.auto = pl.in_car; _stato[pl] = st
	st.t_auto = maxf(0, st.get("t_auto", 0.0) - dt)
	if pl.in_car and st.t_auto <= 0: gem.visible = false; G.nascosti_3d.erase(pl)
	else:
		gem.visible = true; G.nascosti_3d[pl] = true
		if not pl.in_car: _anima(gem, pl, dt, false)
		_scala_pers(gem)
		if G.pv != null: gem.visible = false  # in campo c'è già, con la maglia
	n_pers = 1 if gem.visible else 0
	# passanti: i più vicini dentro la vista, al massimo PERS_MAX
	var vis := rect_vista.grow(60.0); var c: Array = []
	for o in ([] if in_int else G.peds):
		if vis.has_point(Vector2(o.x, o.y)): c.append([Vector2(o.x - pl.x, o.y - pl.y).length_squared(), o])
	c.sort_custom(func(a, b): return a[0] < b[0])
	var tenuti := {}
	var pmax: int = [PERS_MAX, PERS_MAX + 4, PERS_MAX + 8][vista_i]  # G0.13: più passanti 3D quando la vista è inclinata
	for o in _piatti: G.nascosti_3d.erase(o)
	_piatti.clear()
	if incl > 20.0:  # oltre i 3D, nella vista inclinata i passanti non si disegnano piatti a terra
		for i in range(pmax, c.size()): _piatti[c[i][1]] = true; G.nascosti_3d[c[i][1]] = true
	for i in mini(pmax, c.size()):
		var o = c[i][1]; tenuti[o] = true
		if not passanti.has(o):
			if not _puo_nascere(): continue  # 0.13.2: resta piatto (2D) finché non tocca a lui
			var sm := int(o.seed * 1000)
			passanti[o] = _nuovo(P3D.simile(P3D.da_look(o.look, sm + i, G.SKINS) if o.look is Dictionary else P3D.casuale(sm)))
		G.nascosti_3d[o] = true
		var dm := sqrt(c[i][0]) / G.PXM
		passanti[o].vicino(dm < PERS_VICINO)
		_anima(passanti[o], o, dt, dm > PERS_LONTANO)
	for o in passanti.keys():
		if not tenuti.has(o): _libera(o)
	n_pers += passanti.size()
	_fissi(dt)

## 0.17.0: nel palazzetto sono grandi 1,25 volte il vero e non 1,8 (se no il campo sembra da bambini)
func _scala_pers(p: Node3D) -> void:
	var s: float = G.pers_scala()
	if p.scala != s: p.scala = s; p.scale = Vector3.ONE * s
func _nome_fisso(L) -> String:
	for f in FISSI:
		var v = G.get(f[0])
		if v is Dictionary and f[1] != "": v = v.get(f[1])
		if is_same(v, L): return f[2]
	return ""
## le persone che il 2D non disegna più (draw_person le mette in G.persone_3d): si riconoscono dall'aspetto e dalla posizione
func _fissi(dt: float) -> void:
	var pl = G.player
	var usati := {}
	for e in G.persone_3d:
		var pos: Vector2 = e[0]; var L = e[2]; var o: Dictionary = e[3]
		var bi := -1; var bd := 40.0 * 40.0  # px: lo stesso personaggio si sposta di poco tra due fotogrammi
		for i in fissi.size():
			if usati.has(i) or not is_same(fissi[i].L, L): continue
			var d: float = (fissi[i].pos as Vector2).distance_squared_to(pos)
			if d < bd: bd = d; bi = i
		if bi < 0:
			if not _puo_nascere(): continue  # 0.13.2: compare al prossimo fotogramma
			var nome := _nome_fisso(L)
			var p := _nuovo(P3D.ricetta(nome) if nome != "" else L._ricetta if L is Dictionary and L.has("_ricetta") else P3D.simile(P3D.da_look(L if L is Dictionary else {}, hash(L), G.SKINS)))
			fissi.append({p = p, L = L, pos = pos, x = pos.x, y = pos.y, atk = 0.0, v = 0.0, nome = nome}); bi = fissi.size() - 1
		usati[bi] = true
		var f: Dictionary = fissi[bi]; var p: Node3D = f.p
		_velocita(f, pos, dt); f.pos = pos
		var chi = o.get("chi"); _salto(p, chi, chi.salto if chi else null)
		var atk: float = o.get("atk", 0.0)
		if o.has("arma"): armi.tieni(p, chi, dt, f)  # 0.15.0: i cacciatori
		if atk > f.atk + .01:
			if o.has("arma"): armi.colpo(p, chi)
			else: p.pugno()
		f.atk = atk
		if o.has("ko"):  # 0.14.0: chi fa a botte (risse nei locali, carabinieri)
			var hu: float = o.get("hurt", 0.0)
			if hu > f.get("hurt", 0.0) + .01: p.colpito()
			f.hurt = hu; p.a_terra(o.ko)
		p.mani_su(o.get("resa", false))  # 0.16.0: fuori dal torneo
		var steso: bool = o.get("lying", false)
		p.sdraiato(steso)  # G0.13: sul lettino a pancia in su (prima la posa della caduta, con le braccia sopra la testa)
		if f.nome != "" and G.dlg_open and G.dlg_who == f.nome: p.posa("parla")  # parla e guarda il giocatore (il 2D lo gira già)
		elif o.get("siede", false): p.posa("seduto")  # 0.14.1: Rai nella cabina
		elif f.nome != "" and f.v < .15: p.posa(P3D.dati().personaggi[f.nome].get("posa", ""))
		elif o.get("sit", false): p.posa("seduto")
		p.muovi(f.v, dt); p.dentro(in_int)
		if steso:  # G0.13: la testa dalla parte dell'angolo come nel 2D, il corpo un po' verso i piedi (la testa resta sul cuscino),
			# la schiena sul piano del lettino (0,6 m): prima testa e braccia entravano nel muro e le gambe nel lettino
			var d := Vector2(cos(e[1]), sin(e[1])) * 0.5 * G.PXM
			p.position = _pp(pos.x - d.x, pos.y - d.y, .64); p.rotation.y = PI / 2 - e[1] + PI
		else: p.position = _pp(pos.x, pos.y, chi.z + G.alza(chi) if chi else 0.0); p.rotation.y = PI / 2 - e[1]
		if o.has("pv"): p.position.y += o.pv.z * Palazzetto3D.ZK; Palazzetto3D.posa(p, o.pv, G.pv_tempo())  # 0.17.0
		_scala_pers(p)
		var dm := Vector2(pos.x - pl.x, pos.y - pl.y).length() / G.PXM; var lont := dm > PERS_LONTANO
		p.vicino(dm < PERS_VICINO)
		p.lontano(lont)
		if lont: p.avanza_lontano(dt)
	for i in range(fissi.size() - 1, -1, -1):
		if not usati.has(i):
			var p: Node3D = fissi[i].p; p.visible = false; p.posa(""); p.a_terra(false); p.mani_su(false); p.pallavolo("", 0, 0); p.arma("", null, null); _pool.append(p); fissi.remove_at(i)
	n_pers += fissi.size()

# ------------------------------------------------------------------ manichino 3D di prova: segue il giocatore e cammina con lui
func _crea_manichino() -> void:
	manichino = Node3D.new(); add_child(manichino)
	var pelle := StandardMaterial3D.new(); pelle.albedo_color = Color("#d9b48f"); pelle.roughness = 0.8
	var maglia := StandardMaterial3D.new(); maglia.albedo_color = Color("#f2b632"); maglia.roughness = 0.9
	var jeans := StandardMaterial3D.new(); jeans.albedo_color = Color("#34405a"); jeans.roughness = 0.9
	var pezzo := func(m: Mesh, mat: Material, par: Node3D, pos: Vector3) -> MeshInstance3D:
		var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mat; mi.position = pos; par.add_child(mi); return mi
	var busto := CapsuleMesh.new(); busto.radius = 0.2; busto.height = 0.7
	pezzo.call(busto, maglia, manichino, Vector3(0, 1.2, 0))
	var testa := SphereMesh.new(); testa.radius = 0.13; testa.height = 0.28
	pezzo.call(testa, pelle, manichino, Vector3(0, 1.68, 0))
	var arto := CapsuleMesh.new(); arto.radius = 0.065; arto.height = 0.62
	var gamba := CapsuleMesh.new(); gamba.radius = 0.085; gamba.height = 0.85
	for s in [-1.0, 1.0]:
		var spalla := Node3D.new(); spalla.position = Vector3(0, 1.45, s * 0.25); manichino.add_child(spalla)
		pezzo.call(arto, maglia, spalla, Vector3(0, -0.28, 0))
		var anca := Node3D.new(); anca.position = Vector3(0, 0.88, s * 0.11); manichino.add_child(anca)
		pezzo.call(gamba, jeans, anca, Vector3(0, -0.42, 0))
		_man["spalla%d" % s] = spalla; _man["anca%d" % s] = anca
	_man.pos = Vector3.ZERO; _man.passo = 0.0; _man.ang = 0.0

func _muovi_manichino(dt: float) -> void:
	var p = G.player
	if p.in_car or not dbg_manichino: manichino.visible = false; _man.pos = Vector3.ZERO; return
	manichino.visible = true
	# un passo dietro e a destra del giocatore
	var dx := cos(p.a); var dy := sin(p.a)
	var vx: float = p.x - dx * 14 - dy * 12; var vy: float = p.y - dy * 14 + dx * 12
	var voluto := _p3(vx, vy)
	if _man.pos == Vector3.ZERO or (_man.pos - voluto).length() > 15: _man.pos = voluto
	var prima: Vector3 = _man.pos
	_man.pos = prima.lerp(voluto, minf(1.0, dt * 6.0))
	var mosso: Vector3 = _man.pos - prima; mosso.y = 0
	var v := mosso.length() / maxf(dt, 0.001)
	if v > 0.3: _man.ang = lerp_angle(_man.ang, atan2(mosso.z, mosso.x), minf(1.0, dt * 10))
	_man.passo += mosso.length() * 2.6
	var sw := sin(_man.passo) * clampf(v / 3.0, 0, 1) * 0.7
	for s in [-1.0, 1.0]:
		(_man["spalla%d" % s] as Node3D).rotation = Vector3(0, 0, sw * s)
		(_man["anca%d" % s] as Node3D).rotation = Vector3(0, 0, -sw * s)
	manichino.position = _man.pos
	manichino.rotation = Vector3(0, -_man.ang, 0)

# ------------------------------------------------------------------ interni 3D (G0.10 parte 5)
## Dentro un edificio il 3D resta acceso (non nel garage): il pavimento è il disegno 2D dell'interno (stesso `vista`), sopra muri
## alti 2,9 m con battiscopa e intonaco della stanza, mobili alzati (i fianchi a colori, il piano col disegno 2D), sedie; niente soffitto.
## Il muro verso la camera (in basso, con la porta) è a puntini. Si costruisce solo l'interno dove sei, sotto la città (Y_INT).
## Luce calda nelle case e nei locali, bianca all'ospedale; il tetto dell'ospedale ha la luce di fuori e l'elicottero.
const Y_INT := -3000.0
const H_MURO := 2.9
const INTONACI_INT := ["#efe3c4", "#e9dcc4", "#e6d3a3", "#f0d9b5", "#e3cbb4", "#dfe3d6", "#e8e2d6"]
const MOBILI := {  # altezza in m, colore dei fianchi
	lettino = [.6, "#2e2e35"], carrello = [.9, "#9aa0a8"], cucina = [.9, "#8f949b"], divano = [.45, "#3a3a42"], poltrona = [.45, "#3a3a42"],
	teca = [1.0, "#7fb0c2"], libri = [1.9, "#5a4636"], banco = [1.0, "#4a3020"], bottiglie = [1.8, "#5a4636"], scaffale = [1.8, "#5a4636"],
	tavolo = [.75, "#8a7a64"], lavandino = [.85, "#c9d0d6"], lavello = [.86, "#dfe3e6"], stender = [1.2, "#8a8f96"], letto = [.55, "#d8d4cc"]}
## altezza del piano di un mobile (m), per scriverci sopra il nome (G0.13)
func altezza_mobile(k: String, I := {}) -> float:
	if Mobili3D.tipo(I, k) != "": return Mobili3D.TIPI[Mobili3D.tipo(I, k)]
	if k == "reception": return 1.05
	if k == "wc": return .8
	return float(MOBILI.get(k, [.8])[0])
var in_int := false
var interno3d: Node3D
var _int_di = null
var _nascosti_int: Array = []

## G0.11: punto del gioco (px) a quell'altezza (m) sullo schermo, nelle unità di chi disegna (dim = sua larghezza e altezza)
const TESTA := 3.45  # m sopra i piedi: testa dei personaggi 3D (scala 1,8) più un margine
func a_schermo(xpx: float, ypx: float, su: float, dim: Vector2) -> Vector2:
	var vs := get_viewport().get_visible_rect().size
	var p := _pp(xpx, ypx, su)
	if cam.is_position_behind(p): return Vector2(-9999, -9999)
	return cam.unproject_position(p) * dim / vs
## G0.12 (editor): il punto del suolo (px del gioco) sotto un punto dello schermo (unità di chi disegna, dim = sua misura)
func da_schermo(s: Vector2, dim: Vector2) -> Vector2:
	var vs := get_viewport().get_visible_rect().size; var q := s * vs / dim
	var o := cam.project_ray_origin(q); var n := cam.project_ray_normal(q)
	var alt := func(v: Vector3) -> float: var a := (v.x + O.x) * G.PXM; var b := (v.z + O.y) * G.PXM; var h := _alt(a, b); return h + G.scala_su(a, b) if v.y < h + 8.0 else h
	var y: float = _alt(G.cam_x, G.cam_y) + 25; var p := o; var fine := o.distance_to(_pp(G.cam_x, G.cam_y)) + 300.0
	if n.y < -0.02 and o.y > y: p = o + n * ((y - o.y) / n.y)
	var prima := p; var passo := minf(.5 / maxf(-n.y, .001), 1.0 / maxf(Vector2(n.x, n.z).length(), .001)); var giu := false
	for i in 500:  # 0.13.6: si scende lungo il raggio finché tocca terra: con i muri il punto è quello che si vede
		if p.y <= alt.call(p): giu = true; break
		prima = p; p += n * passo * (1.0 if i < 200 else 4.0)  # 0.13.7: anche con la vista bassa, a passi di un metro (oltre 200 m, di quattro)
		if p.distance_to(o) > fine: break
	if giu:
		for i in 10:
			var m := (prima + p) / 2
			if m.y <= alt.call(m): p = m
			else: prima = m
	return Vector2((p.x + O.x) * G.PXM, (p.z + O.y) * G.PXM)
## 0.13.7 (editor): il palazzo sotto un punto dello schermo (muri e tetto, non la terra dietro): un punto dentro la sua pianta (px), INF = nessuno
func palazzo_sotto(s: Vector2, dim: Vector2) -> Vector2:
	var q := s * get_viewport().get_visible_rect().size / dim; var o := cam.project_ray_origin(q); var n := cam.project_ray_normal(q); var g := da_schermo(s, dim) / G.PXM - O
	var A := Vector2(o.x, o.z); var L := maxf(A.distance_to(g), .01); var u := (g - A) / L; var hor := maxf(Vector2(n.x, n.z).length(), .0001); var best := L; var out := Vector2.INF
	for b in blocchi.values():
		for e in b.get("edif", []):
			if not (e[3] as Rect2).has_point(g) and not (e[3] as Rect2).intersects(Rect2(A, Vector2.ZERO).expand(g)): continue
			for seg: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([A, g]), e[1]):
				var a := A.distance_to(seg[0]); var z := A.distance_to(seg[-1]); if a > z: var t := a; a = z; z = t
				if o.y + n.y / hor * z > e[2]: continue  # il raggio ci passa sopra
				if n.y < 0: a = maxf(a, (e[2] - o.y) / n.y * hor)  # entra dal tetto
				if a < best: best = a; out = A + u * minf(a + .2, (a + z) / 2)
	return out if out == Vector2.INF else (out + O) * G.PXM
## 0.13.6: come a_schermo, ma con la quota vera (m sul mare) invece del terreno in quel punto; (-9999, ·) = dietro la camera
func a_schermo_q(x: float, y: float, q: float, dim: Vector2) -> Vector2:
	var p := Vector3(x - O.x, q - q0, y - O.y); return Vector2(-9999, -9999) if cam.is_position_behind(p) else cam.unproject_position(p) * dim / get_viewport().get_visible_rect().size
func _pp(xpx: float, ypx: float, su := 0.0) -> Vector3:
	return Vector3(xpx / G.PXM, Y_INT + su, ypx / G.PXM) if in_int else _p3(xpx, ypx, su + G.scala_su(xpx, ypx))  # G0.13: sui gradini

func _stanza() -> void:
	var I = G.INT
	var chiave = null if I == null else [I, I.solids.size(), I.walls.size(), I.chairs.size(), G.HELI.x_.get("where") if I == G.get("ROOF") and G.HELI else 0]
	if chiave == _int_di: _mobili_agg(I); return
	_int_di = chiave
	if interno3d: interno3d.queue_free(); interno3d = null
	for f in fissi: f.p.visible = false; _pool.append(f.p)
	fissi.clear()
	if I == null:
		if in_int: _esci_stanza()
		return
	if not in_int:
		vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		in_int = true; _nascosti_int.clear(); M.suolo.set_shader_parameter("grana", 0.0)
		for c in get_children():
			if c is Node3D and c != cam and c != sole and not (c is P3D) and (c as Node3D).visible: c.visible = false; _nascosti_int.append(c)
	var t0 := Time.get_ticks_usec()
	interno3d = _interno(I); add_child(interno3d)
	G.ev("interno creato %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	_luce_int(I); _mobili_agg(I)
## 0.14.2: i mobili si calcolano in un thread mentre lo schermo è nero (Hud._dissolvi aspetta mobili_pronti) e si montano qui
var mob_ultimo: RefCounted = null  # per la prova automatica
var _mob := {}  # {id, n = nodo della stanza, m = Mobili3D quando è pronto}
func mobili_pronti() -> bool: return G.INT == null or _mob.is_empty() and _int_di != null and _int_di[0] == G.INT
func _mobili_agg(I) -> void:
	if _mob.is_empty():
		if interno3d == null or interno3d.has_meta("mobili") or I == null: return
		interno3d.set_meta("mobili", true)
		if Mobili3D.elenco(I).is_empty(): return
		var d := {n = interno3d, m = null}; d.id = WorkerThreadPool.add_task(func() -> void: d.m = Mobili3D.prepara(self, G, I), true, "mobili"); _mob = d; return
	if not WorkerThreadPool.is_task_completed(_mob.id): return
	WorkerThreadPool.wait_for_task_completion(_mob.id); var t0 := Time.get_ticks_usec(); var d := _mob; _mob = {}
	if is_instance_valid(d.n) and d.n == interno3d and d.m: d.m.metti(interno3d); G.ev_t("mobili montati", t0); mob_ultimo = d.m; d.m.monta = (Time.get_ticks_usec() - t0) / 1000.0
	else: _mobili_agg(I)
func _esci_stanza() -> void:
	vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	in_int = false; M.suolo.set_shader_parameter("grana", 1.0)
	for c in _nascosti_int: if is_instance_valid(c): c.visible = true
	_nascosti_int.clear()
	if interno3d: interno3d.queue_free(); interno3d = null
	env.fog_enabled = true; _luce()
func _luce_int(I: Dictionary) -> void:
	if I == G.get("ROOF"): _luce(); env.fog_enabled = false; return
	var osp: bool = I.get("osp", false)
	sole.basis = Basis.looking_at(Vector3(-.3, -1, -.45).normalized(), Vector3.FORWARD)
	sole.light_color = Color("#f2f6ff") if osp else Color("#ffd6a0"); sole.light_energy = 1.0 if osp else 1.15
	env.ambient_light_color = Color("#e4ebf2") if osp else Color("#f0d2ae"); env.ambient_light_energy = 1.05 if osp else 0.95
	env.background_color = Color("#0d0e10"); env.fog_enabled = false

## scatola su un rettangolo di px dell'interno: fianchi in `f` (battiscopa se zoc.a > 0), piano in `t` (disegno 2D)
func _blocco(f: Arr, t: Arr, x0: float, y0: float, x1: float, y1: float, h: float, c: Color, zoc := Color(0, 0, 0, 0)) -> void:
	var a := [_pp(x0, y0), _pp(x1, y0), _pp(x1, y1), _pp(x0, y1)]
	var n := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]
	var su := Vector3(0, h, 0); var z := Vector3(0, minf(.12, h), 0)
	for i in 4:
		var j := (i + 1) % 4
		if zoc.a > 0:
			f.quad(a[i], a[j], a[j] + z, a[i] + z, n[i], zoc); f.quad(a[i] + z, a[j] + z, a[j] + su, a[i] + su, n[i], c)
		else: f.quad(a[i], a[j], a[j] + su, a[i] + su, n[i], c.darkened(.06 * (i % 2)))
	if t: t.quad(a[0] + su, a[1] + su, a[2] + su, a[3] + su, Vector3.UP, Color.WHITE)

## muro lungo un lato del contorno, spesso `sp` px verso dentro (il segno dice da che parte)
func _muro(f: Arr, t: Arr, pa: Vector2, pb: Vector2, sp: float, h: float, c: Color, zoc: Color) -> void:
	var dv := (pb - pa).normalized(); var n := Vector2(-dv.y, dv.x) * sp
	var q := [pa, pb, pb + n, pa + n]
	var a: Array = q.map(func(v: Vector2) -> Vector3: return _pp(v.x, v.y))
	var su := Vector3(0, h, 0); var z := Vector3(0, .12, 0); var cen: Vector3 = (a[0] + a[1] + a[2] + a[3]) / 4
	for i in 4:
		var j := (i + 1) % 4; var nn: Vector3 = ((a[i] + a[j]) / 2 - cen); nn.y = 0; nn = nn.normalized()
		f.quad(a[i], a[j], a[j] + z, a[i] + z, nn, zoc); f.quad(a[i] + z, a[j] + z, a[j] + su, a[i] + su, nn, c)
	t.quad(a[0] + su, a[1] + su, a[2] + su, a[3] + su, Vector3.UP, Color.WHITE)

func _interno(I: Dictionary) -> Node3D:
	var n := Node3D.new(); n.name = "Interno3D"
	var w: float = I.w; var h: float = I.h; var d: Dictionary = I.door
	var pav := Arr.new()
	pav.quad(_pp(-600, -600), _pp(w + 600, -600), _pp(w + 600, h + 600), _pp(-600, h + 600), Vector3.UP, Color.WHITE)
	_mesh(n, pav.arrays(), M.suolo, false)
	if I.get("kind") == "palazzetto":  # 0.17.0: ha muri, tribune e attrezzi suoi
		var pa := Palazzetto3D.new(self, G); n.add_child(pa); pa.costruisci(); return n
	var fianchi := Arr.new(); var piani := Arr.new(); var sud := Arr.new()
	var tetto: bool = I == G.get("ROOF")
	var col := Color(INTONACI_INT[absi(hash(I.get("name", ""))) % INTONACI_INT.size()])
	var zoc := Color("#6b5a4a") if not I.get("osp") else Color("#7d8a8c")
	var hm := 1.1 if tetto else H_MURO  # sul tetto il parapetto
	# muri del 2D e contorno (linea di 5 px centrata sul bordo); quello in basso, con la porta, verso la camera
	for r in I.walls: _blocco(fianchi, piani, r[0], r[1], r[0] + r[2], r[1] + r[3], hm, col, zoc)
	if I.get("pareti") is String: col = Color(I.pareti)
	var poly: Array = I.get("poly", [])
	if poly.size() >= 3:  # interni dal contorno vero (gf_interni): un muro per lato, spesso 7 px verso dentro
		var area := 0.0
		for i in poly.size(): area += (poly[i] as Vector2).cross(poly[(i + 1) % poly.size()])
		for i in poly.size():
			var pa: Vector2 = poly[i]; var pb: Vector2 = poly[(i + 1) % poly.size()]
			var giu := absf(pa.y - h) < 1 and absf(pb.y - h) < 1
			var segs := [[pa, pb]]
			if giu and d.w > 0:
				var lo := minf(pa.x, pb.x); var hi := maxf(pa.x, pb.x); var d0: float = d.x - d.w / 2; var d1: float = d.x + d.w / 2
				segs = []
				if d0 > lo: segs.append([Vector2(lo, h), Vector2(minf(d0, hi), h)])
				if d1 < hi: segs.append([Vector2(maxf(d1, lo), h), Vector2(hi, h)])
			for sg in segs: _muro(sud if giu else fianchi, piani, sg[0], sg[1], 7.0 * signf(area), hm, col, zoc)
	else:
		_blocco(fianchi, piani, -2.5, -2.5, w + 2.5, 2.5, hm, col, zoc)
		_blocco(fianchi, piani, -2.5, -2.5, 2.5, h + 2.5, hm, col, zoc)
		_blocco(fianchi, piani, w - 2.5, -2.5, w + 2.5, h + 2.5, hm, col, zoc)
		if d.w > 0:
			_blocco(sud, piani, -2.5, h - 2.5, d.x - d.w / 2, h + 2.5, hm, col, zoc)
			_blocco(sud, piani, d.x + d.w / 2, h - 2.5, w + 2.5, h + 2.5, hm, col, zoc)
		else: _blocco(sud, piani, -2.5, h - 2.5, w + 2.5, h + 2.5, hm, col, zoc)
	# mobili (0.14.2: quelli col modello li fa Mobili3D)
	var con := {}
	for o in Mobili3D.elenco(I): con[Vector2(o.x, o.y)] = true
	for o in I.solids:
		var k: String = o.get("k", ""); var r: Array = o.r
		if k == "reception":  # banco curvo a quarto di cerchio, come il disegno
			var cx: float = r[0] + 4; var cy: float = r[1] + 4; var R1: float = minf(r[2], r[3]) * .95; var R0 := R1 - 15
			for i in 10:
				var a0 := lerpf(-.25, PI / 2 + .25, i / 10.0); var a1 := lerpf(-.25, PI / 2 + .25, (i + 1) / 10.0)
				var q := [Vector2(cos(a0), sin(a0)) * R0, Vector2(cos(a1), sin(a1)) * R0, Vector2(cos(a1), sin(a1)) * R1, Vector2(cos(a0), sin(a0)) * R1]
				var pts: Array = q.map(func(v: Vector2) -> Vector3: return _pp(cx + v.x, cy + v.y))
				var su := Vector3(0, 1.05, 0)
				for j in 4: fianchi.quad(pts[j], pts[(j + 1) % 4], pts[(j + 1) % 4] + su, pts[j] + su, ((pts[j] + pts[(j + 1) % 4]) / 2 - _pp(cx, cy)).normalized(), Color("#2a2522"))
				piani.quad(pts[0] + su, pts[1] + su, pts[2] + su, pts[3] + su, Vector3.UP, Color.WHITE)
			continue
		if k == "wc":  # G0.13: water (cassetta in alto e vaso, come il disegno 2D) o, se è più largo che alto, lavandino a mobiletto
			var bianco := Color("#eef0f2")
			if r[3] >= r[2]:
				_blocco(fianchi, piani, r[0] + 1, r[1], r[0] + r[2] - 1, r[1] + r[3] * .32, .8, bianco)
				_cilindro(fianchi, _pp(r[0] + r[2] / 2.0, r[1] + r[3] * .62), r[2] * .4 / G.PXM, .42, bianco, 10)
			else: _blocco(fianchi, piani, r[0], r[1], r[0] + r[2], r[1] + r[3], .86, bianco)
			continue
		if k == "vuoto" or k == "scale" or Mobili3D.tipo(I, k) != "" or con.has(Vector2(r[0], r[1])): continue
		var m: Array = MOBILI.get(k, [.8, "#7a6a58"])
		var c := Color(o.c) if o.get("c") is String and not MOBILI.has(k) else Color(m[1])
		if k == "tavolo" and not o.get("sq"):  # tavolo tondo
			_cilindro(fianchi, _pp(r[0] + r[2] / 2, r[1] + r[3] / 2), .07, .72, Color("#5a4a3c"))
			_cilindro(fianchi, _pp(r[0] + r[2] / 2, r[1] + r[3] / 2, .72), r[2] / 2 / G.PXM, .04, Color("#d9d2c4"), 12)
			continue
		_blocco(fianchi, piani, r[0], r[1], r[0] + r[2], r[1] + r[3], m[0], c)
	for ch in ([] if Mobili3D.speciale(I) else I.chairs): _cilindro(fianchi, _pp(ch[0], ch[1]), .45, .45, Color("#d6d1c4"), 8)
	_mesh(n, fianchi.arrays(), M.colore)
	_mesh(n, sud.arrays(), M.sud, false)
	_mesh(n, piani.arrays(), M.suolo)
	# tetto dell'ospedale: l'elicottero
	if tetto and G.HELI and G.HELI.x_.get("where") == "tetto":
		var mi := MeshInstance3D.new(); mi.mesh = _m_elicottero(); mi.material_override = M.lucido if not veri.has("elicottero") else null
		mi.position = _pp(130, 96); mi.rotation.y = PI / 2; n.add_child(mi)
		var ro := MeshInstance3D.new(); ro.mesh = _m_rotore(5.0, 0.12); ro.material_override = M.colore; ro.position = Vector3(0.3, 2.95, 0); mi.add_child(ro)
	return n
