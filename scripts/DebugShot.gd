extends Node
## Occhi per Claude Code: screenshot automatici e prove.
##   Godot --path . --resolution 2400x1080 -- --shot=C:/percorso/foto.png [--at=30342,25262] [--wait=90] [--joy=1,0] [--fai=...] [--touch] [--zoom=1]
## --at è in metri nelle coordinate della web app (data.json, documenti di Resolza); in Godot x_px = metri × 10 come nella web app.
## --fai: auto (sale sulla macchina più vicina), guida (sale e accelera), studio, ospedale, notte...
## --log=0.5 stampa posizione e angolo del giocatore (o dell'auto) ogni mezzo secondo: serve alla prova di guida.
## Alla fine stampa fps medi, fotogramma peggiore, draw call e avvio, poi chiude.

var _args := {}
var _frame := 0
var _attesa := 90
var _fps: Array[float] = []
var _avvio := 0
var _t := 0.0
var _log_t := 0.0
var _picchi := 0
var _gpu := 0.0
var _cpur := 0.0
var _proc := 0.0
var _ng := 0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else ""
	if not _args.has("shot") and not _args.has("log"):
		set_process(false)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	var ws := DisplayServer.window_get_size()
	var r := float(maxi(ws.x, ws.y)) / mini(ws.x, ws.y)
	if absf(r - 915.0 / 412.0) > 0.03: push_warning("DebugShot: finestra %s, non in proporzione 915×412 o 412×915 (lo schermo è più piccolo di --resolution?)" % ws)
	_attesa = int(_args.get("wait", "90"))
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)

var _toccato := false
func _process(dt: float) -> void:
	# --tocca: tocca "Tocca per iniziare" appena compare, prima che la mappa sia pronta (prova dell'avvio anticipato)
	if _args.has("tocca") and not _toccato and G.boot_open and G._intro_pronta:
		_toccato = true; G.boot_tocca(); print("DebugShot: toccato prima della mappa (caricata: %s)" % G.loaded)
	if not G.loaded or G.tele == null or G.dyn.is_empty(): return
	if not G._map_pronta and not _args.has("boot"): return  # come sul telefono: la mappa piccola si dipinge dietro intro e menu
	_frame += 1
	if _args.has("missione") and G.dlg_open and _frame % 3 == 0: G.next_line()  # salta i dialoghi
	if _args.has("missione") and _frame % 60 == 0: print("MISSIONE f%d QST=%s SIDE=%s" % [_frame, G.QST.id if G.QST else "-", (G.SIDE.t + " · " + G.SIDE.text) if G.SIDE else "-"])
	if _frame == 2:
		_avvio = Time.get_ticks_msec()
		_prepara()
	# regime: misure azzerate dopo il primo terzo (lì ci sono le costruzioni iniziali); i picchi si contano a parte
	if _frame == 2 + _attesa / 3:
		G.pp.clear(); G.prof = [0, 0, 0]; _fps.clear()
	if _frame > 10: _fps.append(dt)
	if _frame > 2 + _attesa / 3:
		var vp := get_viewport().get_viewport_rid()
		_gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp); _cpur += RenderingServer.viewport_get_measured_render_time_cpu(vp)
		_proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0; _ng += 1
	_picco()
	if _frame > 2 + _attesa / 3 and dt > 0.025: _picchi += 1
	if _args.has("scrivi"): _prova_scrittura()
	# --seq=N: un fotogramma ogni N salvato accanto a --shot (nome_000.png…): per vedere il parallasse della città 3D
	if _args.has("seq") and _frame > (0 if _args.has("seq0") else 2 + _attesa / 3) and _frame % int(_args.seq) == 0:
		get_viewport().get_texture().get_image().save_png(_args.shot.get_basename() + "_%03d.png" % (_frame / int(_args.seq)))
	# --ruota=N: al fotogramma N la finestra si gira come il telefono (larghezza e altezza scambiate)
	if _args.has("ruota") and _frame == int(_args.ruota):
		var ws := DisplayServer.window_get_size(); DisplayServer.window_set_size(Vector2i(ws.y, ws.x))
		print("RUOTA: %s -> %s · pausa=%s scrive=%s testo='%s'" % [ws, Vector2i(ws.y, ws.x), G.pause_open, get_tree().root.get_node("Main/HUD/Hud").scrive(), get_tree().root.get_node("Main/HUD/Hud").nome_edit.text])
	# --inizia: nella creazione del personaggio preme Inizia al fotogramma 20 (partita col personaggio creato, G0.11)
	if _args.has("inizia") and _frame == 20 and G.creator_open:
		G.creator_start("Prova"); G.write_save()
		var sv = G.load_save(); print("DebugShot: partita iniziata, ricetta nel salvataggio: %s" % (str(sv.ricetta.pezzi) if sv and sv.has("ricetta") else "NO"))
	# --vicino=GEM|LUCA|VICKY|ALDO: al fotogramma 10 il giocatore va accanto a quel personaggio fisso (G0.11, foto)
	if _args.has("vicino") and _frame == 10:
		var o = G.get(_args.vicino)
		if o is Dictionary: G.player.x = o.x; G.player.y = o.y + 30; G.player.a = -PI / 2
	if _frame > 2:
		_t += dt
		if _args.has("joy"):
			var j: PackedStringArray = _args.joy.split(",")
			G.joy_x = float(j[0]); G.joy_y = float(j[1]); G.joy_mag = minf(1, Vector2(G.joy_x, G.joy_y).length())
		if _args.has("log"):
			_log_t -= dt
			if _log_t <= 0:
				_log_t = float(_args.log)
				var o = G.player.in_car if G.player.in_car else G.player
				print("CAM %.1f,%.1f z=%.3f W=%.0f H=%.0f" % [G.cam_x / G.PXM, G.cam_y / G.PXM, G.cam_z, G.W, G.H])
				print("LOG t=%.2f x=%.1f y=%.1f a=%.3f v=%.1f" % [_t, o.x / G.PXM, o.y / G.PXM, o.a, Vector2(o.vx, o.vy).length() / G.PXM])
	if _frame == _attesa + 2:
		await RenderingServer.frame_post_draw
		if _args.has("shot"):
			var img := get_viewport().get_texture().get_image()
			img.save_png(_args.shot)
		var somma := 0.0
		for f in _fps: somma += f
		print("DebugShot: %s · %.0f fps medi · fotogramma peggiore %.1f ms · %d draw call · avvio %d ms" % [_args.get("shot", "-"),
			_fps.size() / maxf(somma, 0.0001), _fps.max() * 1000.0 if _fps.size() else 0.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), _avvio])
		var n: int = maxi(1, G.prof[2])
		if _args.has("atlante"): G.rit_atlas.get_texture().get_image().save_png(_args.atlante)
		print("DebugShot: update %.1f ms · render %.1f ms per fotogramma · %d fotogrammi oltre 25 ms" % [G.prof[0] / 1000.0 / n, G.prof[1] / 1000.0 / n, _picchi])
		print("DebugShot: stato boot=%s intro=%s (t=%.1f s, scena %d) menu=%s partita=%s" % [G.boot_open, G.intro_attiva, G.intro_t, G.IV.k, G.menu_aperto, G.started])
		print("DebugShot: GPU %.1f ms · CPU del disegno (motore) %.1f ms · %d triangoli" % [_gpu / maxi(1, _ng), _cpur / maxi(1, _ng), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		if G.c3d and G.c3d.attiva:
			print("DebugShot: unione dei pezzi dei personaggi: ultima %.1f ms · %d combinazioni in memoria" % [preload("res://scripts/Personaggio3D.gd").t_unione, preload("res://scripts/Personaggio3D.gd")._unite.size()])
			if G.c3d.attiva: print("DebugShot: triangoli 3D per tipo %s · qualità %d" % [str(G.c3d.triangoli()), G.c3d.qualita])
			var P3 = preload("res://scripts/Personaggio3D.gd")
			for k in P3._unite.keys().slice(0, 3):
				var su: Dictionary = RenderingServer.mesh_get_surface(P3._unite[k][0].get_rid(), 0); var lv: Array = su.get("lods", [])
				print("DebugShot: mesh unita %d triangoli, livelli %s" % [su.get("index_count", 0) / 3, str(lv.map(func(l): return l.index_data.size() / (2 if su.get("vertex_count", 0) < 65536 else 4) / 3))])
			if G.c3d.gem and G.c3d.gem.visible:
				var vp := G.c3d.get_viewport(); var sp: Vector2 = vp.get_camera_3d().unproject_position(G.c3d.gem.global_position); var vs := vp.get_visible_rect().size
				print("DebugShot: giocatore 3D sullo schermo a %.0f%% · %.0f%% (centro 50 · 50)" % [sp.x / vs.x * 100, sp.y / vs.y * 100])
			print("DebugShot: auto %d (fuori vista %d, traffico %d) · pedoni %d (fuori vista %d)" % [G.cars.size(), G.cars.filter(func(c): return G.lontano(c)).size(), G.cars.filter(func(c): return c.ai == "traffic").size(), G.peds.size(), G.peds.filter(func(c): return G.lontano(c)).size()])
			print("DebugShot: personaggi 3D %d · passanti %d (pedoni nel gioco %d) · altri: %s" % [G.c3d.n_pers, G.c3d.passanti.size(), G.peds.size(), ", ".join(G.c3d.fissi.map(func(f): return f.nome if f.nome != "" else "senza nome"))])
		for k in G.pp: print("  %s %.2f ms" % [k, G.pp[k] / 1000.0 / n])
		get_tree().quit()

func _prepara() -> void:
	G.debug_prepara(_args)
	if _args.has("citta3d"): G.citta3d = int(_args.citta3d)  # 1 giorno, 2 tramonto (non si salva)
	if _args.has("qualita"): G.LS["furo_qualita3d"] = int(_args.qualita)  # 0 bassa, 1 media, 2 alta (G0.11)
	if _args.has("prova"):  # G0.12: Prova prestazioni (con --wait=4000 o più: dura 60 s) e pannello di debug acceso
		var hud = get_tree().root.get_node("Main/HUD/Hud"); hud.dbg_on = true; hud.prova_prestazioni().avvia()
	if _args.has("impost"): get_tree().root.get_node("Main/HUD/Hud").impost_open = true
	if _args.has("missione"): _missione(_args.missione)
	if _args.has("scorri"): get_tree().root.get_node("Main/HUD/Hud").scroll["creatore"] = float(_args.scorri)  # scheda della creazione scorsa in fondo
	if _args.has("fumo"):  # effetto del fumo subito (prova della G0.10); --fumo=S dura S secondi (per vederlo tutto, G0.11)
		G.fumo_start()
		if _args.fumo != "": G.NT.fumo = float(_args.fumo); G.NT.fumoMax = float(_args.fumo)
	if _args.has("alcol"): G.NT.alc = float(_args.alcol) if _args.alcol != "" else .95
	if _args.get("fai", "") == "crediti": var h = get_tree().root.get_node("Main/HUD/Hud"); h.cr_open = true; h.cr_auto = true; h.cr_t0 = Time.get_ticks_msec()
	if _args.has("pannello"):  # come 5 tocchi sulla versione
		var hud = get_tree().root.get_node("Main/HUD/Hud")
		hud.dbg_on = true; RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)

## --fai=creatore --scrivi=Nome: tocca il campo del nome come un dito, scrive con la tastiera e controlla che il fuoco resti
func _prova_scrittura() -> void:
	var hud = get_tree().root.get_node("Main/HUD/Hud")
	var k: Transform2D = get_viewport().get_final_transform() * hud.get_global_transform_with_canvas()
	var p: Vector2 = k * hud._nome_rect.get_center()
	if _frame == 20:
		var tt := InputEventScreenTouch.new(); tt.position = p; tt.pressed = true; Input.parse_input_event(tt)
		var m := InputEventMouseButton.new(); m.position = p; m.global_position = p; m.button_index = MOUSE_BUTTON_LEFT; m.pressed = true; Input.parse_input_event(m)
	if _frame == 22:
		var tt := InputEventScreenTouch.new(); tt.position = p; tt.pressed = false; Input.parse_input_event(tt)
		var m := InputEventMouseButton.new(); m.position = p; m.global_position = p; m.button_index = MOUSE_BUTTON_LEFT; m.pressed = false; Input.parse_input_event(m)
	if _frame >= 30 and _frame < 30 + _args.scrivi.length():
		var e := InputEventKey.new(); e.pressed = true; e.unicode = _args.scrivi.unicode_at(_frame - 30); e.keycode = KEY_A
		Input.parse_input_event(e)
	if _frame == 60:
		print("SCRIVI: testo='%s' fuoco=%s scrive=%s" % [hud.nome_edit.text, hud.nome_edit.has_focus(), hud.scrive()])
		var e := InputEventKey.new(); e.pressed = true; e.keycode = KEY_ENTER; e.physical_keycode = KEY_ENTER; Input.parse_input_event(e)
	if _frame == 70: print("SCRIVI: dopo Invio creatore=%s nome=%s" % [G.creator_open, G.player.name])

## fotogrammi con più di 15 ms di lavoro: stampa le sezioni che hanno pesato di più
var _pp_prima := {}
func _picco() -> void:
	var d := {}; var tot := 0
	for k in G.pp:
		var v: int = G.pp[k] - _pp_prima.get(k, 0)
		if v > 0: d[k] = v
	_pp_prima = G.pp.duplicate()
	var u: int = G.ultimo_us.x + G.ultimo_us.y
	if u < 15000 or _frame < 4: return
	var ks := d.keys(); ks.sort_custom(func(a, b): return d[a] > d[b])
	var out := []
	for k in ks.slice(0, 4): out.append("%s %.1f" % [k, d[k] / 1000.0])
	print("PICCO fotogramma %d: update+render %.1f ms · %s" % [_frame, u / 1000.0, ", ".join(out)])

## --missione=furgone|consegnas|magasinu|imbriagos|consolle: prova veloce delle secondarie della G0.9 (missione 1 data per fatta)
func _missione(id: String) -> void:
	G.M1_step = maxi(G.M1_step, 6)
	match id:
		"furgone", "consegnas", "magasinu":
			G.sq_fatte.vicky_visto = 1
			for k in G.OSC_IDS:
				if k == id: break
				G.sq_fatte[k] = 1
			G.talk_vicky()
		"imbriagos": G.sq_fatte.origas = 1; G.start_imbriagos()
		"consolle": G.talk_luciennn()
