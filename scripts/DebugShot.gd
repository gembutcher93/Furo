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
var _t_tocco := 0
var _ft := 0
var _gioca_da := -1
var _peggiore := 0.0
var _in_prova := false
func _process(dt: float) -> void:
	if _args.has("citta3d") and not _toccato and G.boot_open: G.citta3d = int(_args.citta3d)  # 0.13.2: già durante il caricamento
	# --tocca: tocca "Tocca per iniziare" appena compare (0.13.2: compare solo a caricamento finito)
	# --gioca: poi salta l'intro ed entra in partita (Continua, o Nuova partita e Inizia); stampa DOPO-TOCCO col fotogramma peggiore
	if _args.has("tocca") and not _toccato and G.boot_open and G.car_pronto and G.car_vis >= 1.0:
		_toccato = true; _t_tocco = Time.get_ticks_msec(); G.boot_tocca(); print("DebugShot: toccato a %d ms (caricata: %s)" % [_t_tocco, G.loaded])
	if _args.has("gioca") and _toccato:
		_ft += 1
		if _ft > 5 and _ft < 400 and not G.started:
			if G.intro_attiva: G.end_intro(true)
			elif G.scelta_tema: G.tema_scelto()
			elif G.creator_open: G.creator_start("Prova")
			elif G.menu_aperto and _ft % 10 == 0: (G.menu_continua() if G.load_save() and not _args.has("nuova") else G.menu_nuova())
		elif G.started and _ft < 400:
			if _gioca_da < 0: _gioca_da = _ft; print("DebugShot: in partita %d ms dopo il tocco (3D: %s)" % [Time.get_ticks_msec() - _t_tocco, G.citta3d])
			_peggiore = maxf(_peggiore, dt * 1000.0)
			if _ft == _gioca_da + 180: print("DOPO-TOCCO: primi 3 s di partita, fotogramma peggiore %.1f ms" % _peggiore)
			if _ft == _gioca_da + 181 and _args.has("prova"): get_tree().root.get_node("Main/HUD/Hud").prova_prestazioni().avvia(false); _in_prova = true  # 0.14.2: dopo il caricamento vero (con --boot)
			if _ft == _gioca_da + 180 and G.c3d and G.citta3d > 0:  # 0.13.3: il terreno del blocco del giocatore alla sua quota
				var sc: float = G.c3d.scarto_suolo()
				print("SUOLO: scarto %.2f m (%s) · %s · MSAA %d" % [sc, "OK" if sc < 2.0 else "SBAGLIATO", "Continua" if G.load_save() and not _args.has("nuova") else "Nuova partita", get_viewport().msaa_3d])
	if _in_prova and _args.has("prova-ferma"):  # 0.13.7: --prova-ferma=N: al fotogramma N un tocco qualsiasi (non fa niente), poi Ferma
		var hp = get_tree().root.get_node("Main/HUD/Hud"); var pf = hp.prova_prestazioni(); var kf: Transform2D = get_viewport().get_final_transform() * hp.get_global_transform_with_canvas()
		var toc := func(q: Vector2) -> void: var te := InputEventScreenTouch.new(); te.position = kf * q; te.pressed = true; Input.parse_input_event(te)
		var nf := int(_args["prova-ferma"])
		if _frame == nf: toc.call(Vector2(hp.W - 60, 60))
		if _frame == nf + 20: print("FERMA dopo un tocco sulla minimappa: prova attiva ", pf.attiva, ", mappa aperta ", G.big_open); toc.call(pf.r_ferma().get_center())
		if _frame == nf + 40: print("FERMA dopo il pulsante: prova attiva ", pf.attiva, ", rapporto ", pf.rapporto.contains("Prova fermata"), ", vista ", G.c3d.vista_i)
	if _in_prova and (str(_args.prova) in ["breve", "casi"] or _args.has("parte")) and not get_tree().root.get_node("Main/HUD/Hud").prova_prestazioni().attiva: _in_prova = false; get_tree().quit(); return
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
	if _args.has("mappa-dita"): _prova_mappa_dita()
	if _args.has("prova-scorri"): _prova_scorri()
	if _args.has("sovrapposti"): _sovrapposti()
	if _args.has("prova-salti"): _prova_salti()
	if _args.has("prova-mira") and _frame == 2: _prova_mira()
	if _args.has("prova-finestra"): _prova_finestra()
	if _args.has("senza-hud"): get_tree().root.get_node("Main/HUD").visible = false
	# --seq=N: un fotogramma ogni N salvato accanto a --shot (nome_000.png…): per vedere il parallasse della città 3D
	if _args.has("esporta-terreno") and _frame >= 30 and G.c3d and G.c3d.porte_fatte: G.esporta_terreno(_args["esporta-terreno"]); get_tree().quit(); return  # 0.13.5: per tools/terrazze.py
	if _args.has("autoprova"):  # 0.13.4: la Prova automatica intera, poi chiude (0 = tutto a posto); --autoprova=3min: come sul telefono
		var pa = get_tree().root.get_node("Main/HUD/Hud").prova_automatica()
		var ap := str(_args.autoprova).split(":")
		pa.cerca = _args.get("autoporta", "")
		if _frame == 30: pa.fetta = ap[1].split("/") if ap.size() > 1 else PackedStringArray(); pa.avvia(ap[0] != "3min", ap[0] if ap[0] in pa.FASI else "")
		elif _frame > 30 and not pa.attiva: get_tree().quit(0 if pa._male.is_empty() else 1)
		return
	if _args.has("costo-suolo") and _frame > 30 and G.c3d and G.c3d.attiva:  # 0.13.5: ms di ogni piastrella camminando per 45 s dallo studio alla piazza e oltre
		var su: Suolo3D = G.c3d.suolo
		if not su.misura: G.c3d.misura_suolo(true); su.misura = true
		if _frame == 200: su.costi.clear()
		if _frame > 200: G.player.x += 4.0; G.player.y -= 1.0
		if _frame == 1400:
			for liv in 2:
				for i in 2: var v: Array = su.costi.filter(func(e) -> bool: return e[2] == liv).map(func(e) -> float: return e[i]); v.sort(); print("COSTO suolo livello %d %s: %d piastrelle, metà %.2f, 95%% %.2f, max %.2f ms" % [liv, ["CPU", "GPU"][i], v.size(), v[v.size() / 2], v[int(v.size() * .95)], v[-1]] if v.size() else "nessuna")
	if _args.has("salto"):  # 0.13.4: --salto=N: davanti alla sbarra dell'ospedale, salta al fotogramma N (con --seq per vederlo)
		if _frame == 5: G.player.x = G.SB.x + 13; G.player.y = G.SB.y + G.SB.len / 2; G.player.a = PI; G.cam_x = G.player.x; G.cam_y = G.player.y
		if _frame == int(_args.salto): print("SALTO proposta ", G.proposta()); G.salto_premi()
		if _frame == int(_args.salto) + 60: print("SALTO arrivo %.1f,%.1f da %.1f, libero %s, ostacoli %s" % [G.player.x, G.player.y, G.SB.x, G.free_circle(G.player.x, G.player.y, 7), G.player.salto])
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
	# --editor[=strumento] (G0.12): al fotogramma 6 si apre l'editor della mappa; --ed-prova: prova scritta in _ed_prova()
	if _args.has("editor") and not _args.has("ricarica") and _frame == 6:
		var ed = get_tree().root.get_node("Main/HUD/Hud").ed; ed.apri()
		if _args.editor != "": ed.scegli_strumento(_args.editor.get_slice(":", 0)); ed.scegli_modo(_args.editor.get_slice(":", 1)) if ":" in _args.editor else null
	if _args.has("ed-prova") and _frame >= 8: _ed_prova()
	if _args.has("ed-terr") and _frame == 60: _ed_terr()
	if _args.has("editor") and _frame == 9:  # --ed-tap=x,y (metri): un tocco lì; --ed-cat=kit: catalogo aperto
		var ed = get_tree().root.get_node("Main/HUD/Hud").ed
		if _args.has("ed-tap"): var q: PackedStringArray = _args["ed-tap"].split(","); var m := Vector2(float(q[0]), float(q[1])); ed.tap(ed.a_schermo(m)); print("EDTAP ", m, " -> ", ed.da_schermo(ed.a_schermo(m)), " sel=", ed.sel.get("id") if ed.sel else null, " pal=", ed._palazzo_a(m))
		if _args.has("ed-cat"): ed.catalogo = true; ed.cat_kit = _args["ed-cat"]
		if _args.has("ed-coll"): ed.collisioni = true
	# --ed-provaqui=N: al fotogramma N la camera dell'editor va 25 m a est e si preme "Prova qui"
	if _args.has("ed-provaqui") and _frame == int(_args["ed-provaqui"]):
		var ed = get_tree().root.get_node("Main/HUD/Hud").ed; G.cam_x += 250; _t_ric = Time.get_ticks_msec(); ed.applica(true); return
	# --ricarica=N: al fotogramma N la mappa si rifà (Main.ricarica, G0.12) e la partita riprende 30 m più a est (--editor: con l'editor)
	if _args.has("ricarica") and _frame == int(_args.ricarica):
		print("DebugShot: ricarica della mappa (fotogramma %d)" % _frame); _t_ric = Time.get_ticks_msec()
		get_tree().root.get_node("Main").ricarica({x = G.player.x + 300, y = G.player.y, editor = _args.has("editor")}); return
	if _t_ric and G.started: print("DebugShot: partita ripresa %d ms dopo la ricarica, giocatore a %d,%d m" % [Time.get_ticks_msec() - _t_ric, G.player.x / 10, G.player.y / 10]); _t_ric = 0
	# --vicino=GEM|LUCA|VICKY|ALDO: al fotogramma 10 il giocatore va accanto a quel personaggio fisso (G0.11, foto)
	if _args.has("obj") and _frame == 12: G.set_objective(_args.obj)  # G0.13: --obj=testo (riquadro dell'obiettivo)
	if _args.has("mira") and _frame > 20: G.player.a = deg_to_rad(float(_args.mira)); G.mira = {a = G.player.a, annulla = _args.has("via"), rel = G.mira_rel()}; get_tree().root.get_node("Main/HUD/Comandi")._dito_atk = 0  # 0.15.0: --mira=gradi [--spara=fotogramma]
	if _args.has("bestie") and _frame == 20:  # 0.15.0: --bestie=fermo|corsa|morto (tutti gli animali in fila, per le foto)
		G.animals.clear(); var ti := ["cow", "sheep", "boar", "dog", "hare", "partridge"]
		for i in 6:
			var b = G.make_animal(ti[i], G.player.x + (i - 2.5) * 42, G.player.y - 45 + (i % 2) * 26); b.a = .5; b.state = "posa"; b.moving = true; if _args.bestie == "morto": b.state = "dead"; b.t = 99.0
			G.animals.append(b)
	if _args.get("bestie", "") == "corsa" and _frame > 20: for b in G.animals: b.x += 1.2; if b.type == "partridge": b.z = 1.6
	if int(_args.get("spara", -1)) == _frame:
		G.player.atk_cd = 0.0; if G.fuoco(G.player): G.spara(G.player, G.player.a)
		else: G.attack()
	if _args.has("siedi"): G._rai_t = 9.0; if _frame == 200: var c: Dictionary = G.CABINE[0]; var q: Vector2 = G.cab_mondo(c, G.CAB_SEDIA); G.player.x = q.x; G.player.y = q.y; G.player.a = c.a + PI / 2; G.player.x_.sedia = c  # 0.14.1
	if _args.has("vicino") and _frame == 10:
		var o = G.get(_args.vicino)
		if o is Dictionary: G.player.x = o.x; G.player.y = o.y + 30; G.player.a = -PI / 2
		elif _args.vicino == "BAGNO" and G.INT: var q: Array = G.IP(255, 420); G.player.x = q[0]; G.player.y = q[1]; G.player.a = -PI / 2  # G0.13
	if _args.has("sessione") and _frame > 60: _sessione(dt)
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
				print("LOG t=%.2f x=%.1f y=%.1f a=%.3f v=%.1f giro=%.1f° alza=%.1f°" % [_t, o.x / G.PXM, o.y / G.PXM, o.a, Vector2(o.vx, o.vy).length() / G.PXM, rad_to_deg(G.giro_cam), G.c3d.alza if G.c3d else 0.0])
	if _args.has("occhi") and _frame > _attesa:  # 0.14.3: più foto in un avvio solo. File con righe "nome x,y,quota,x,y,quota"; il giocatore sta 6 m dietro la camera
		if _frame == _attesa + 1: _occhi()
		return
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
				var su: Dictionary = RenderingServer.mesh_get_surface(P3._unite[k][3].get_rid(), 0); var lv: Array = su.get("lods", [])
				print("DebugShot: mesh unita %d triangoli, livelli %s" % [su.get("index_count", 0) / 3, str(lv.map(func(l): return l.index_data.size() / (2 if su.get("vertex_count", 0) < 65536 else 4) / 3))])
			if G.c3d.gem and G.c3d.gem.visible:
				var vp := G.c3d.get_viewport(); var sp: Vector2 = vp.get_camera_3d().unproject_position(G.c3d.gem.global_position); var vs := vp.get_visible_rect().size
				print("DebugShot: giocatore 3D sullo schermo a %.0f%% · %.0f%% (centro 50 · 50)" % [sp.x / vs.x * 100, sp.y / vs.y * 100])
			print("DebugShot: auto %d (fuori vista %d, traffico %d) · pedoni %d (fuori vista %d)" % [G.cars.size(), G.cars.filter(func(c): return G.lontano(c)).size(), G.cars.filter(func(c): return c.ai == "traffic").size(), G.peds.size(), G.peds.filter(func(c): return G.lontano(c)).size()])
			print("DebugShot: personaggi 3D %d · passanti %d (pedoni nel gioco %d) · altri: %s" % [G.c3d.n_pers, G.c3d.passanti.size(), G.peds.size(), ", ".join(G.c3d.fissi.map(func(f): return f.nome if f.nome != "" else "senza nome"))])
		for k in G.pp: print("  %s %.2f ms" % [k, G.pp[k] / 1000.0 / n])
		get_tree().quit()

var _t_ric := 0
## --editor --ed-prova (G0.12): le azioni della prova dell'editor, una ogni 10 fotogrammi, con i tocchi veri (ed.tap) dove si può
func _ed_prova() -> void:
	var ed = get_tree().root.get_node("Main/HUD/Hud").ed
	var P := Vector2(G.player.x, G.player.y) / G.PXM
	var tocca := func(m: Vector2) -> void: ed.tap(ed.a_schermo(m))
	match _frame:
		10:
			if FileAccess.file_exists(G.BOZZE): DirAccess.remove_absolute(ProjectSettings.globalize_path(G.BOZZE))
			ed.bozze.clear(); ed.scegli_strumento("oggetti"); ed.posa = "panchina"; tocca.call(P + Vector2(4, 3))
			ed.posa = "pezzo:borgo/" + str(G.PEZZI.values().filter(func(p) -> bool: return p.kit == "borgo")[0].nome); tocca.call(P + Vector2(-4, 3))
			ed.posa = "cespuglio"; tocca.call(P + Vector2(0, 5)); ed.posa = ""
			print("EDPROVA oggetti posati: %d" % ed.bozze.size())
		20:
			var c = ed.bozze[0]; ed.elimina(c); print("EDPROVA panchina tolta: %d bozze (%s)" % [ed.bozze.size(), ", ".join(ed.bozze.map(func(b) -> String: return str(b.get("cosa"))))])
		30:
			ed.scegli_strumento("palazzi")
			var best = null; var bd := INF
			for f in G.BLDS:
				var d := Vector2(f.cx, f.cy).distance_to(P * G.PXM)
				if d < bd and f.bi >= 0: bd = d; best = f
			var pv: PackedVector2Array = best.pv; var tr := Geometry2D.triangulate_polygon(pv)  # un punto di sicuro dentro
			var dentro := (pv[tr[0]] + pv[tr[1]] + pv[tr[2]]) / 3 / G.PXM
			print("EDPROVA palazzo: centro %s, ritorno dallo schermo %s, sotto: %s" % [dentro, ed.da_schermo(ed.a_schermo(dentro)), ed._palazzo_a(dentro)])
			tocca.call(dentro)
			var v0: Array = ed.sel.poligono[0]; ed._maniglia = 0; ed.fai(); ed._trascina_maniglia(Vector2(v0[0], v0[1]) + Vector2(2, 0)); ed.sel.piani = 5; ed.sel.persiane = 5
			print("EDPROVA palazzo %s: vertice 0 da %s a %s" % [ed.sel.id, v0, ed.sel.poligono[0]])
		40:
			ed.sel = {}; ed.scegli_strumento("verde"); ed.scegli_modo("siepe")
			for d in [Vector2(-6, 8), Vector2(0, 9), Vector2(6, 8)]: tocca.call(P + d)
			ed.fine_tratto(); print("EDPROVA siepe: %s" % str(ed.sel.get("punti")))
		50:
			ed.scegli_strumento("scale"); tocca.call(P + Vector2(-8, -2)); tocca.call(P + Vector2(-8, -10)); print("EDPROVA scala: gradini %s" % str(ed.sel.get("gradini")))
		60:
			ed.scegli_strumento("terreno"); ed.scegli_modo("rampa"); tocca.call(P + Vector2(10, -4)); tocca.call(P + Vector2(18, -12))
			var t = ed._corr_unica("ed-terreno", "terreno"); print("EDPROVA rampa: %d celle, %d celle 3D" % [t.celle.size(), t.celle3d.size()])
		70:
			ed.scegli_strumento("oggetti"); ed.sel = ed.bozze[0]; ed.salva(); ed.collisioni = true
			print("EDPROVA salvato in %s: %s" % [G.BOZZE, ", ".join(ed.bozze.map(func(b) -> String: return str(b.tipo))) ])
			ed.esporta(); print("EDPROVA pacchetto: ", ed.messaggio)
func _prepara() -> void:
	G.debug_prepara(_args)
	if _args.has("citta3d"): G.citta3d = int(_args.citta3d)  # 1 giorno, 2 tramonto (non si salva)
	if _args.has("qualita"): G.LS["furo_qualita3d"] = int(_args.qualita)  # 0 bassa, 1 media, 2 alta (G0.11)
	if _args.has("prova"):  # G0.12: Prova prestazioni (con --wait=4000 o più: dura 60 s) e pannello di debug acceso
		var hud = get_tree().root.get_node("Main/HUD/Hud"); var bre: bool = str(_args.prova) in ["breve", "casi"]; hud.dbg_on = not bre; hud.prova_prestazioni().solo_casi = str(_args.prova) == "casi"; hud.prova_prestazioni().parte = str(_args.get("parte", "")); hud.prova_prestazioni().avvia(str(_args.prova) == "breve"); _in_prova = not _args.has("boot")
	if _args.has("elenco-ul"): _elenco_ul()
	if _args.has("vicoli"): _vicoli()
	if _args.has("porte") or _args.has("porta"): _porte()
	if _args.has("alb-prova") and G.c3d: G.c3d.alb_prova = _args["alb-prova"]
	if _args.has("bosco"):  # 0.13.2: un punto in un bosco fitto vicino al paese (prove degli alberi)
		var rng := RandomNumberGenerator.new(); rng.seed = 3
		for i in 20000:
			var p := Vector2(30342, 25262) * G.PXM + Vector2(rng.randf_range(-15000, 15000), rng.randf_range(-15000, 15000))
			var ok := true
			for dx in [-400, 0, 400]:
				for dy in [-400, 0, 400]: ok = ok and G.forest_v(p.x + dx, p.y + dy) > 0.62
			if ok and not G.solid_at(p.x, p.y): print("BOSCO --at=%d,%d" % [p.x / G.PXM, p.y / G.PXM]); break
	if _args.has("look"):  # G0.13: --look=shirt:2,pants:0,style:1,top:maglietta (aspetto del giocatore)
		for kv in String(_args.look).split(","):
			var p := kv.split(":"); G.player.look[p[0]] = int(p[1]) if p[1].is_valid_int() else p[1]
		G.look_changed(G.player.look)
	if _args.has("separati"): preload("res://scripts/Personaggio3D.gd").UNISCI = false  # G0.13: pezzi non uniti (prove)
	if _args.has("lod"): preload("res://scripts/Personaggio3D.gd").LOD_PROVA = float(_args.lod)
	if _args.has("arma"): if int(_args.arma): G.add_item(G.WEAPONS[int(_args.arma)].k); G.player.weapon = int(_args.arma)  # G0.13
	if _args.has("vista"): G.LS["furo_vista3d"] = int(_args.vista)  # G0.13: 0 dall'alto, 1 media, 2 inclinata
	if _args.has("velcam"): G.LS["furo_velcam"] = int(_args.velcam)  # 0.13.2: 0 lenta, 1 normale, 2 veloce
	if _args.has("vicoli-no"): G.LS["furo_vicoli"] = false
	if _args.has("vista") and G.c3d: G.c3d.vista_i = int(_args.vista); G.c3d.azzera_camera()
	if _args.has("tema"):  # G0.13: --tema=0..3 (stile di base) [--tema-var=icone:1,dim:2,mappa:0,...]
		var hud = get_tree().root.get_node("Main/HUD/Hud"); var c: Dictionary = preload("res://scripts/Tema.gd").base(int(_args.tema))
		if _args.has("tema-var"):
			for kv in str(_args["tema-var"]).split(","): var q := kv.split(":"); c[q[0]] = float(q[1]) if "." in q[1] else int(q[1])
		hud.applica_tema(c)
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

## --sessione=S (0.13.3): S secondi di gioco in posti a caso (6 s l'uno, uno su due in auto), ogni 30 s fps, scatti e memoria; poi chiude
var _se := {t = 0.0, giro = 0.0, riga = 0.0, n = 0, peg = 0.0, oltre = 0, da = 0.0}
func _sessione(dt: float) -> void:
	_se.t += dt; _se.giro -= dt; _se.riga += dt; _se.n += 1; _se.peg = maxf(_se.peg, dt * 1000.0); _se.oltre += 1 if dt > 0.0335 else 0
	G.player.hp = 100.0; G.wanted = 0; G.joy_x = cos(_se.t * 0.7); G.joy_y = sin(_se.t * 0.7); G.joy_mag = 1.0
	if _se.giro <= 0.0:
		_se.giro = 6.0; G.player.in_car = null
		var q: Dictionary = G.POIS[randi() % G.POIS.size()]; var p: Vector2 = G.debug_libero(q.x, q.y); G.player.x = p.x; G.player.y = p.y; G.cam_x = p.x; G.cam_y = p.y
		if randi() % 2: var car = G.make_car(p.x, p.y, 0.0, "", "#e8c13a"); G.cars.append(car); G.player.in_car = car
	if _se.riga >= 30.0:
		print("SESSIONE %3.0f s · %.1f fps · peggiore %.0f ms · %d oltre 33 ms · memoria %.0f MB · video %.0f MB · nodi %d · oggetti %d · auto %d" % [_se.t, _se.n / _se.riga, _se.peg, _se.oltre,
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), G.cars.size()])
		_se.riga = 0.0; _se.n = 0; _se.peg = 0.0; _se.oltre = 0
	if _se.t > float(_args.sessione): get_tree().quit()

## --mappa-dita (con --fai=mappa --touch): due dita che si allargano sulla mappa grande, poi un dito che la sposta (G0.13)
func _prova_mappa_dita() -> void:
	var hud = get_tree().root.get_node("Main/HUD/Hud")
	var k: Transform2D = get_viewport().get_final_transform() * hud.get_global_transform_with_canvas()
	var c := Vector2(hud.W / 2, hud.H / 2)
	var tocca := func(i: int, q: Vector2, su: bool) -> void: var t := InputEventScreenTouch.new(); t.index = i; t.position = k * q; t.pressed = su; Input.parse_input_event(t)
	var trascina := func(i: int, q: Vector2) -> void: var t := InputEventScreenDrag.new(); t.index = i; t.position = k * q; Input.parse_input_event(t)
	if _frame == 30: print("MAPPA prima: scala %.4f centro %d,%d" % [G.bv.s, G.bv.cx, G.bv.cy]); tocca.call(0, c - Vector2(30, 0), true); tocca.call(1, c + Vector2(30, 0), true)
	if _frame > 30 and _frame < 40: var d := 30 + (_frame - 30) * 12; trascina.call(0, c - Vector2(d, 0)); trascina.call(1, c + Vector2(d, 0))
	if _frame == 40: tocca.call(0, c, false); tocca.call(1, c, false); print("MAPPA dopo le due dita: scala %.4f" % G.bv.s); tocca.call(0, c, true)
	if _frame > 40 and _frame < 46: trascina.call(0, c + Vector2((_frame - 40) * 20, 0))
	if _frame == 46: tocca.call(0, c + Vector2(100, 0), false); print("MAPPA dopo il dito: centro %d,%d" % [G.bv.cx, G.bv.cy])

## --prova-scorri (0.13.1, con --touch e --fai=pausa|zaino|negozio|creatore o --impost): trascina 96 px partendo da un pulsante
## della scheda (deve scorrere e non premerlo), poi un tocco breve su un pulsante (lo preme una volta), poi il giro dell'anteprima 3D
var _ps := {}
func _prova_scorri() -> void:
	var hud = get_tree().root.get_node("Main/HUD/Hud")
	var k: Transform2D = get_viewport().get_final_transform() * hud.get_global_transform_with_canvas()
	var tocca := func(q: Vector2, su: bool) -> void: var e := InputEventScreenTouch.new(); e.position = k * q; e.pressed = su; Input.parse_input_event(e)
	var trascina := func(q: Vector2) -> void: var e := InputEventScreenDrag.new(); e.position = k * q; Input.parse_input_event(e)
	var f := _frame - 40
	if f == 0:
		var sch = null
		for h in hud.hits: if hud._e_scheda(h) and (sch == null or (h[0] as Rect2).get_area() > (sch[0] as Rect2).get_area()): sch = h
		if sch == null: print("SCORRI: nessuna scheda che scorre"); _ps.fatto = true; return
		var r0: Rect2 = sch[0]; var bt = null
		for h in hud.hits:  # il pulsante più in alto con 100 px di scheda sopra al rilascio... basta che stia nella metà bassa
			var r: Rect2 = h[0]
			if h.size() == 2 and r0.encloses(r) and r.size.x < r0.size.x and r.get_center().y > r0.position.y + r0.size.y * .45 and r.get_center().y < r0.end.y - 30 and hud._clip_ultimo.has_point(r.get_center()):
				if bt == null or r.get_center().y < (bt[0] as Rect2).get_center().y: bt = h
		if bt == null: print("SCORRI: nessun pulsante dentro la scheda %s" % sch[2]); _ps.fatto = true; return
		_ps = {key = sch[2], p = (bt[0] as Rect2).get_center(), s0 = hud.scroll.get(sch[2], 0.0), n0 = hud.tap_n, mx = hud._scroll_max.get(sch[2], 0.0)}
		print("SCORRI scheda %s: max %.0f px, pulsante a %s" % [_ps.key, _ps.mx, _ps.p])
		tocca.call(_ps.p, true)
	if _ps.get("fatto") or _ps.is_empty(): return
	if f == 1: print("SCORRI premuto (illuminato): %s" % hud._premuto_r.has_area())
	if f >= 1 and f <= 6: trascina.call(_ps.p - Vector2(0, 16 * f))
	if f == 6: print("SCORRI durante: illuminato %s" % hud._premuto_r.has_area())
	if f == 7: tocca.call(_ps.p - Vector2(0, 96), false)
	if f == 8:
		var ds: float = hud.scroll.get(_ps.key, 0.0) - _ps.s0
		print("SCORRI trascinamento 96 px dal pulsante: scorrimento %.0f px (atteso %.0f), pulsanti premuti %d" % [ds, minf(96, _ps.mx - _ps.s0), hud.tap_n - _ps.n0])
		_ps.s8 = hud.scroll.get(_ps.key, 0.0)
	if f == 60:
		print("SCORRI inerzia: altri %.0f px (fine corsa %.0f, salvato %.0f)" % [hud.scroll.get(_ps.key, 0.0) - _ps.s8, _ps.mx, hud.scroll.get(_ps.key, 0.0)])
		var v := [0.0, 0.0]  # stessa inerzia a 30 e a 60 fps
		for j in 2:
			hud._iner_key = "_prova"; hud.scroll["_prova"] = 0.0; hud._scroll_max["_prova"] = INF; hud._iner_v = 1000.0
			for n in (30 if j == 0 else 60) * 2: hud._inerzia(1.0 / (30 if j == 0 else 60))
			v[j] = hud.scroll["_prova"]
		print("SCORRI inerzia da 1000 px/s: %.1f px a 30 fps, %.1f px a 60 fps" % v)
		# tocco breve su un pulsante: lo preme una volta
		_ps.n1 = hud.tap_n; var bt = null
		for h in hud.hits:
			if h.size() == 2 and hud._clip_ultimo.has_point((h[0] as Rect2).get_center()) and (h[0] as Rect2).size.x < hud.W - 1: bt = h; break
		if bt: _ps.p2 = (bt[0] as Rect2).get_center(); tocca.call(_ps.p2, true)
	if f == 61 and _ps.has("p2"): tocca.call(_ps.p2, false)
	if f == 63 and _ps.has("p2"): print("SCORRI tocco breve: pulsanti premuti %d (atteso 1)" % (hud.tap_n - _ps.n1))
	if f == 70:  # giro dell'anteprima 3D (solo creazione con la città 3D)
		for h in hud.hits:
			if h.size() > 2 and h[2] == hud.SUBITO:
				_ps.g0 = hud.ant3d.giro; _ps.s9 = hud.scroll.get(_ps.key, 0.0); _ps.p3 = (h[0] as Rect2).get_center(); tocca.call(_ps.p3, true); break
		if not _ps.has("p3"): print("SCORRI giro: nessun cursore in questa scheda")
	if _ps.has("p3") and f > 70 and f <= 75: trascina.call(_ps.p3 + Vector2(12 * (f - 70), 0))
	if _ps.has("p3") and f == 76: tocca.call(_ps.p3 + Vector2(60, 0), false)
	if _ps.has("p3") and f == 78: print("SCORRI giro dell'anteprima: %.2f rad, scheda spostata di %.0f px" % [hud.ant3d.giro - _ps.g0, hud.scroll.get(_ps.key, 0.0) - _ps.s9])

## --prova-salti (0.13.2, con --citta3d=1 --vista=1): viaggio, porta (entra ed esce) e arresto; dopo ognuno la camera deve essere
## subito alle spalle (giro = dietro al personaggio, senza girare piano) e negli interni a 0. Stampa SALTI
func _prova_salti() -> void:
	var dietro := func() -> float:
		var o = G.player.in_car if G.player.in_car else G.player
		return rad_to_deg(atan2(-cos(o.a), -sin(o.a)))
	var ok := func(cosa: String, voluto: float) -> void:
		var e := absf(wrapf(rad_to_deg(G.giro_cam) - voluto, -180, 180))
		print("SALTI %s: giro=%.1f° voluto=%.1f° int=%s %s" % [cosa, rad_to_deg(G.giro_cam), voluto, G.c3d.in_int, "OK" if e < 1.0 else "DIVERSO"])
	match _frame - 200:
		0:
			G.player.a = 1.0; G.player.x = 30342 * G.PXM; G.player.y = 25262 * G.PXM; G.cam_x = G.player.x; G.cam_y = G.player.y
		3: ok.call("viaggio", dietro.call())
		6: G.player.x = G.STUDIO.x; G.player.y = G.STUDIO.y + 20; G.cam_x = G.player.x; G.cam_y = G.player.y
		10:
			var d = G.near_door()
			print("SALTI porta: ", d)
			if d: G.enter_door(d)
		30: ok.call("dentro", 0.0)
		40: if G.INT: G.exit_interior()
		44: ok.call("uscita", dietro.call())
		60: G.after_respawn("ARRESTATO")
		64: ok.call("arresto", dietro.call())

## --prova-finestra (0.13.2, con --touch --impost): apre i Crediti sopra le Impostazioni e trascina da 8 punti della finestra;
## la scheda delle Impostazioni sotto non deve muoversi. Stampa FINESTRA
var _pf := {}
func _prova_finestra() -> void:
	var hud = get_tree().root.get_node("Main/HUD/Hud")
	var k: Transform2D = get_viewport().get_final_transform() * hud.get_global_transform_with_canvas()
	var ev := func(q: Vector2, su: int) -> void:
		var e: InputEvent
		if su == 2: e = InputEventScreenDrag.new()
		else: e = InputEventScreenTouch.new(); e.pressed = su == 1
		e.position = k * q; Input.parse_input_event(e)
	var f := _frame - 40
	if f == 0:
		for kk in hud.scroll: hud.scroll[kk] = 40.0 if kk != "crediti" else 0.0
		hud.cr_open = true; hud.cr_auto = false
	if f < 4 or f >= 4 + 8 * 6: 
		if f == 4 + 8 * 6:
			var mosse := 0
			for kk in hud.scroll: if kk != "crediti" and absf(hud.scroll[kk] - 40.0) > 0.5: mosse += 1; print("FINESTRA mossa la scheda sotto: %s = %.0f" % [kk, hud.scroll[kk]])
			print("FINESTRA fine: %d schede sotto mosse, crediti %.0f" % [mosse, hud.scroll.get("crediti", 0.0)])
		return
	var i := (f - 4) / 6; var j := (f - 4) % 6
	var pts := [Vector2(hud.W * .5, hud.H * .3), Vector2(hud.W * .2, hud.H * .6), Vector2(hud.W * .8, hud.H * .5), Vector2(20, hud.H - 30),
		Vector2(hud.W - 20, hud.H - 30), Vector2(hud.W * .5, hud.H - 40), Vector2(hud.W * .3, hud.H - 70), Vector2(hud.W * .7, hud.H - 20)]
	var p: Vector2 = pts[i]
	if j == 0:
		ev.call(p, 1)
	elif j < 4: ev.call(p - Vector2(0, 20 * j), 2)
	elif j == 4: ev.call(p - Vector2(0, 60), 0)
	elif j == 5:
		hud.cr_open = true; hud.cr_auto = false  # "Chiudi" li chiude: si riaprono per il punto dopo
		print("FINESTRA punto %d %s: impost %.0f crediti %.0f" % [i, p, hud.scroll.get("impost", 0.0), hud.scroll.get("crediti", 0.0)])

## --sovrapposti (0.13.1, con --touch): per ogni stile, disposizione e grandezza controlla che i pulsanti tondi (a piedi e in auto,
## "act" sempre) non tocchino i riquadri dell'HUD (minimappa, zaino, pausa, zoom, vista) né tra loro. Una combinazione ogni 4 fotogrammi
var _sv_i := -1
var _sv_err := 0
func _sovrapposti() -> void:
	if _frame < 30 or _sv_i >= 24: return
	var hud = get_tree().root.get_node("Main/HUD/Hud"); var cm = get_tree().root.get_node("Main/HUD/Comandi")
	if (_frame - 30) % 4 == 0:
		if _sv_i >= 0:  # controlla la combinazione messa 4 fotogrammi fa
			var nomi := "stile %d disp %d dim %d" % [_sv_i / 6, (_sv_i / 3) % 2, _sv_i % 3]
			var rq: Array = []
			for h in hud.hits:
				var r: Rect2 = h[0]
				if h.size() == 2 and r.size.x < 140 and r.size.y < 140: rq.append(r)
			for gruppo in [["car", "atk", "wpn", "act", "jump", "ric"], ["car", "hand", "radio", "radiooff", "act"], ["atk", "act", "jump", "ric", "wpn", "t1", "t2", "t3"]]:
				var cer: Array = []
				for n in gruppo: var m: Array = cm._misure(n); cer.append([n, cm._centro(n), m[0] / 2.0])
				for a in cer.size():
					for r: Rect2 in (rq if not cer[a][0] in ["t1", "t2", "t3"] else []):  # durante il torneo zoom e vista non ci sono
						var q: Vector2 = cer[a][1].clamp(r.position, r.end)
						if q.distance_to(cer[a][1]) < cer[a][2] + 2: _sv_err += 1; print("SOVRAPPOSTI %s: %s tocca il riquadro %s" % [nomi, cer[a][0], r])
					for b in range(a + 1, cer.size()):
						if (cer[a][1] as Vector2).distance_to(cer[b][1]) < cer[a][2] + cer[b][2] + 2: _sv_err += 1; print("SOVRAPPOSTI %s: %s tocca %s" % [nomi, cer[a][0], cer[b][0]])
		_sv_i += 1
		if _sv_i >= 24: print("SOVRAPPOSTI fine: %d contatti (%dx%d, 3D %s)" % [_sv_err, hud.W, hud.H, G.c3d != null and G.c3d.attiva]); return
		var c: Dictionary = preload("res://scripts/Tema.gd").base(_sv_i / 6); c.disp = (_sv_i / 3) % 2; c.dim = _sv_i % 3
		hud.applica_tema(c)

## --vicoli (0.13.1): punti liberi entro 350 m dalla piazza con muri vicini sui due lati (vicoli stretti) e la direzione del vicolo
func _vicoli() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	var L: Array = []
	var libero := func(p: Vector2, d: Vector2) -> float:
		for s in range(1, 60):
			if G.solid_at(p.x + d.x * s * 5, p.y + d.y * s * 5): return s * 0.5
		return 30.0
	for i in 4000:
		var p := Vector2(30342, 25262) * G.PXM + Vector2(rng.randf_range(-3500, 3500), rng.randf_range(-3500, 3500))
		if G.solid_at(p.x, p.y): continue
		for a in [0.0, PI / 4, PI / 2, 3 * PI / 4]:
			var d := Vector2(cos(a), sin(a)); var n := Vector2(-d.y, d.x)
			var w: float = libero.call(p, n) + libero.call(p, -n); var l: float = libero.call(p, d) + libero.call(p, -d)
			if w < 7.0 and l > 25.0: L.append([w, p / G.PXM, a])
	L.sort_custom(func(x, y) -> bool: return x[0] < y[0])
	var scelti: Array = []
	for q in L:
		if scelti.all(func(s) -> bool: return (s[1] as Vector2).distance_to(q[1]) > 80): scelti.append(q)
		if scelti.size() >= 6: break
	for q in scelti: print("VICOLO largo %.1f m --at=%d,%d --ang=%.2f" % [q[0], q[1].x, q[1].y, q[2]])

## --porte (0.13.2): porte 3D dubbie (muro oltre 3 m dal punto 2D) e conteggi; --porta=Nome: giocatore 3 m davanti alla porta 3D
## di quel locale (Nome = "studio" per lo studio), girato verso la porta
func _porte() -> void:
	if not G.c3d: return
	if not G.c3d.porte_fatte: G.c3d._prepara_porte()
	if _args.has("porte"):
		var tot := 0; var con := 0
		for p in G.POIS:
			if G.enterable(p) and G.door_of(p): tot += 1; con += 1 if p.has("door3d") else 0
		print("PORTE ingressi %d, con la porta 3D %d" % [tot, con])
		var tipi := {}
		for k in G.c3d.PORTE:
			for w in G.c3d.PORTE[k]:
				if not tipi.has(w.tipo): tipi[w.tipo] = []
				tipi[w.tipo].append(w.nome)
		for t in tipi: print("PORTE tipo %s: %d (%s)" % [t, tipi[t].size(), ", ".join(tipi[t].slice(0, 5))])
		for d in G.c3d.porte_dubbie: print("PORTE dubbia: %s a %.1f m%s --at=%d,%d" % [d[0], d[2], " (portico)" if d[3] else "", d[1].x, d[1].y])
	if _args.has("porta"):
		var d = null
		if _args.porta == "studio": d = G.STUDIO_3D
		else:
			for p in G.POIS: if p.get("n", "") == _args.porta and p.has("door3d"): d = p.door3d; break
		if d == null or d.is_empty(): print("PORTE: %s senza porta 3D" % _args.porta); return
		var n := Vector2(cos(d.a), sin(d.a))
		G.player.x = d.x; G.player.y = d.y
		var nd = G.near_door()
		print("PORTE entra davanti alla porta 3D: %s" % ("sì (" + str(nd.get("p", {}).get("n", nd.kind)) + ")" if nd else "NO"))
		G.player.x = d.x + n.x * 30; G.player.y = d.y + n.y * 30; G.player.a = d.a + PI; G.cam_x = G.player.x; G.cam_y = G.player.y
		print("PORTE %s: ingresso %.1f,%.1f" % [_args.porta, d.x / G.PXM, d.y / G.PXM])
		for k in G.c3d.PORTE:
			for w in G.c3d.PORTE[k]:
				if (w.P0 as Vector2).distance_to(Vector2(d.x, d.y)) < 12: print("PORTE   muro %s id %d tipo %s portico %s blocco %d edificio %s" % [w.P0 / G.PXM, w.id, w.tipo, w.portico, k, w.get("info", "")])

## --elenco-ul (G0.13): i palazzi a U o a L più grandi entro 600 m dalla piazza (area / inviluppo convesso bassa)
func _elenco_ul() -> void:
	var L: Array = []; var piazza := Vector2(30342, 25262)
	for k in G.blk_feats:
		for f in G.blk_feats[k].get("edifici", []):
			var pv: PackedVector2Array = PackedVector2Array(f.pv)
			if pv.size() < 5 or f.area < 2000: continue
			var c := Vector2(f.cx, f.cy) / G.PXM
			if c.distance_to(piazza) > 600: continue
			var h := Geometry2D.convex_hull(pv); var ah := 0.0
			for i in h.size() - 1: ah += h[i].x * h[i + 1].y - h[i + 1].x * h[i].y
			var r: float = f.area / maxf(1.0, absf(ah) / 2)
			if r < 0.8: L.append([r, c, f.area / 100.0])
	L.sort_custom(func(a, b) -> bool: return a[0] < b[0])
	for q in L.slice(0, 12): print("UL %.2f  --at=%d,%d  %d m²" % [q[0], q[1].x, q[1].y, q[2]])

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

## --ed-terr[=nome,…] (0.13.6, con --editor=terrazze --citta3d=1 --wait=99999): usa gli strumenti di Terrazze come col dito; una foto a passo
## in tools/shots/terr-*.png, ms di calcolo, avvisi; alla fine esporta, ricarica da zero e confronta quote, muri e scale
func _ed_terr() -> void:
	var hud = get_tree().root.get_node("Main/HUD/Hud"); var ed = hud.ed; var te = ed.te; var solo: PackedStringArray = str(_args["ed-terr"]).split(",", false)
	var fermo := func() -> void:
		await get_tree().process_frame
		for i in 900:
			await get_tree().process_frame
			if not te._serve and not te._acc.has_area() and te._coda.is_empty() and G.c3d.libera_terreno() and G.c3d.da_rifare.is_empty(): break
		for i in 20: await get_tree().process_frame
		if te._serve or te._acc.has_area() or te._coda.size() or not G.c3d.da_rifare.is_empty(): print("EDTERR non si ferma: serve %s, da rifare %s, controlli %d, blocchi %s, compiti %d" % [te._serve, te._acc, te._coda.size(), G.c3d.da_rifare.keys(), G.c3d.compiti.size()])
	var foto := func(n: String) -> void:
		await fermo.call(); get_viewport().get_texture().get_image().save_png("C:/Progetti/furo-godot/tools/shots/terr-%s.png" % n)
		print("EDTERR %s: %s %s · terreno %.0f ms + mesh %.0f ms · avvisi %s" % [n, ed.sel.get("tipo", "-"), JSON.stringify(ed.sel).length(), te.ms, G.c3d.terra_ms, te.avvisi.map(func(a) -> String: return a.t)])
	var vai := func(x: float, y: float, z := 1.0, incl := 30.0) -> void: G.cam_x = x * 10; G.cam_y = y * 10; G.cam_z = G.base_z * z; G.c3d.incl = incl; await fermo.call()
	var tocca := func(x: float, y: float) -> void: var s: Vector2 = ed.a_schermo(Vector2(x, y)); ed.tocco(s, true, false, false, 0); ed.tocco(s, false, true, false, 0)
	var va := func(n: String) -> bool: return solo.is_empty() or n in solo
	var base: Vector2 = Vector2(30305, 25262)
	if _args.has("at"): var q: PackedStringArray = str(_args.at).split(","); base = Vector2(float(q[0]), float(q[1]))
	ed.bozze.clear(); ed._ridisegna(); await fermo.call()
	# il muro alto più vicino
	var bm := {}; var bd := INF
	for M in G.TMU:
		var k: int = (M.p.size() / 10) * 5; var d := base.distance_to(Vector2(M.p[k], M.p[k + 1]))
		if M.p[k + 3] - M.p[k + 2] > 1.5 and M.u[-1] > 12 and d < bd: bd = d; bm = {x = M.p[k], y = M.p[k + 1]}
	print("EDTERR muro a %.1f, %.1f" % [bm.x, bm.y])
	if va.call("altezze"): await vai.call(bm.x, bm.y, .7, 0.0); te.altezze = true; for i in 60: await get_tree().process_frame
	if va.call("altezze"): await foto.call("altezze"); te.altezze = false
	await vai.call(bm.x, bm.y)
	var h0: float = G.quota(bm.x * 10, bm.y * 10)
	if va.call("modifica"):
		ed.scegli_modo(""); tocca.call(bm.x, bm.y); await foto.call("modifica1")
		te._metti_campo(ed.sel if not ed.fai() else {}, "sopra", te._livello(ed.sel, 3) + 1); ed.sel.aspetto = 3; ed.sel.cima = "muretto"; ed._ridisegna(); await foto.call("modifica2"); ed.annulla(); await fermo.call()
	if va.call("varco"): ed.scegli_modo("varco"); tocca.call(bm.x, bm.y); await foto.call("varco"); ed.annulla(); await fermo.call()
	if va.call("togli"): ed.scegli_modo("togli"); tocca.call(bm.x, bm.y); await foto.call("togli"); ed.fai(); ed.sel.come = "rampa"; ed._ridisegna(); await foto.call("togli-rampa"); ed.annulla(); ed.annulla(); await fermo.call()
	if va.call("piano"):
		ed.scegli_modo("piano"); ed.sel = {}
		for q in [[-9, -6], [9, -6], [9, 6], [-9, 6]]: tocca.call(base.x + q[0], base.y + q[1])
		await vai.call(base.x, base.y, .8); ed.fine_tratto(); await foto.call("piano")
	if va.call("strada"):
		var f = null; var best := INF
		for r in G.ROADS: if r.pr >= 3 and r.p.size() > 4: var d := base.distance_to(Vector2(r.p[2], r.p[3]) / 10); if d < best and d > 25: best = d; f = r
		var p := Vector2(f.p[2], f.p[3]) / 10; await vai.call(p.x, p.y, .7); ed.scegli_modo("strada"); tocca.call(p.x, p.y); ed.fai(); te._metti_campo(ed.sel, "alza", ed.sel.base + 1.5); ed._ridisegna(); await foto.call("strada")
	if va.call("scala"):
		var S = null; var best := INF
		for q in G.SCALE: var d := base.distance_to(Vector2(q.cx, q.cy) / 10); if d < best and absf(q.hb - q.ha) > 1 and q.f.rdi >= 0: best = d; S = q
		var p: Vector2 = G.scala_punto(S, (S.pezzi[0][0] + S.pezzi[0][1]) / 2) / 10; await vai.call(p.x, p.y, 1.2); ed.scegli_modo("scala"); tocca.call(p.x, p.y); await foto.call("scala1"); ed.fai(); te._metti_campo(ed.sel, "larghezza", 5.0); ed.sel.cima = "ringhiera"; ed._ridisegna(); await foto.call("scala2")
	if va.call("prova"):  # un po' di tutto, poi: terreno rifatto da zero come nel gioco finito, "Prova qui", ritorno all'editor
		ed.scegli_modo("piano"); for q in [[-9, -6], [9, -6], [9, 6], [-9, 6]]: tocca.call(base.x + q[0], base.y + 45 + q[1])
		ed.fine_tratto(); await fermo.call(); await vai.call(bm.x, bm.y); ed.scegli_modo("varco"); ed.sel = {}; tocca.call(bm.x, bm.y); await fermo.call()
		var qui: String = G.impronta_terreno(); var l: Array = JSON.parse_string(JSON.stringify(ed.elementi())); var g2 = G.get_script().new(); g2.CORR = l; g2.carica_quote()
		print("EDTERR gioco finito = editor: ", "OK" if g2.impronta_terreno() == qui else "DIVERSI", " (%d modifiche)" % g2.RITO.size()); g2.free()
		var cam: Dictionary = ed.camera_stato(); ed.applica(true); for i in 90: await get_tree().process_frame
		print("EDTERR prova qui: editor chiuso %s, prova %s, giocatore a %.1f m dal punto, %.2f m da terra" % [not G.ed_on, G.ed_prova, Vector2(G.player.x - cam.x, G.player.y - cam.y).length() / 10, G.player.z if "z" in G.player else 0.0])
		get_viewport().get_texture().get_image().save_png("C:/Progetti/furo-godot/tools/shots/terr-provaqui.png")
		G.ed_prova = false; ed.apri(G.ed_cam); await foto.call("ritorno"); print("EDTERR ritorno: camera spostata di %.2f m, storia %d" % [Vector2(G.cam_x - cam.x, G.cam_y - cam.y).length() / 10, ed.storia.size()])
		while ed.storia.size(): ed.annulla()
		await fermo.call(); g2 = G.get_script().new(); g2.CORR = ed.gioco.duplicate(true); g2.carica_quote(); print("EDTERR annullato tutto = terreno di partenza: ", "OK" if g2.impronta_terreno() == G.impronta_terreno() else "DIVERSI"); g2.free()
	if va.call("scalaprova"):  # una scala della mappa cambiata, poi "Prova qui": qui la mappa si rifà davvero
		var S = null; var best := INF
		for q in G.SCALE: var d := base.distance_to(Vector2(q.cx, q.cy) / 10); if d < best and absf(q.hb - q.ha) > 1 and q.f.rdi >= 0: best = d; S = q
		var p: Vector2 = G.scala_punto(S, (S.pezzi[0][0] + S.pezzi[0][1]) / 2) / 10; await vai.call(p.x, p.y, 1.2); ed.scegli_modo("scala"); tocca.call(p.x, p.y); ed.fai(); te._metti_campo(ed.sel, "qa", te.quote_scala(ed.sel)[0] + .8); te._metti_campo(ed.sel, "larghezza", 4.0); ed._ridisegna(); await foto.call("scalaprova1")
		var fs := func() -> Array: var o: Array = G.SCALE.map(func(q) -> String: return "%.0f,%.0f %.2f %.2f %d %.1f %s" % [q.P[0].x, q.P[0].y, q.ha, q.hb, q.n, q.w, q.cima]); o.sort(); return o
		var qui: String = G.impronta_terreno(); var s0: Array = fs.call(); G.started = true; ed.applica(true)
		for i in 60: await get_tree().process_frame
		for i in 1500: await get_tree().process_frame; if G.loaded and G.started and not G.menu_on() and G.c3d and G.c3d.attiva: break
		for i in 120: await get_tree().process_frame
		var s1: Array = fs.call(); var div: Array = s0.filter(func(q) -> bool: return not q in s1)
		print("EDTERR mappa rifatta: terreno %s, scale %s %s, prova %s" % ["OK" if G.impronta_terreno() == qui else "DIVERSO", "OK" if s0 == s1 else "DIVERSE", [s0.size(), s1.size(), div.slice(0, 3)], G.ed_prova])
		ed = get_tree().root.get_node("Main/HUD/Hud").ed; ed.apri(G.ed_cam); print("EDTERR ritorno: storia %d, bozze %d" % [ed.storia.size(), ed.bozze.size()])
	var trasc := func(da: Vector2, a: Vector2) -> void:
		var s0: Vector2 = ed.a_schermo(da); var s1: Vector2 = ed.a_schermo(a); ed.tocco(s0, true, false, false, 0)
		for i in 8: ed.tocco(s0.lerp(s1, (i + 1) / 8.0), false, false, true, 0); await get_tree().process_frame
		ed.tocco(s1, false, true, false, 0)
	if va.call("guida1"):  # foto di docs/editor.md: Pendenza, tastiera, Muro nuovo
		await vai.call(base.x, base.y, .8); ed.scegli_modo("pendenza"); for q in [[-9, -6], [9, -6], [9, 6], [-9, 6]]: tocca.call(base.x + q[0], base.y + q[1])
		await vai.call(base.x, base.y, .8); ed.fine_tratto(); await foto.call("pendenza")
		te.num = {nome = "Quota A", v = "368.70", metti = func(t: String) -> void: print("EDTERR scritto ", t)}; for i in 6: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("C:/Progetti/furo-godot/tools/shots/terr-tastiera.png"); ed.campo.text = "367,50"; te.num_ok(); ed.annulla(); await fermo.call()
		ed.scegli_modo("muro"); ed.sel = {}; for q in [[-10, 3], [0, 4], [10, 3]]: tocca.call(base.x + q[0], base.y + q[1])
		ed.fine_tratto(); await foto.call("muro")
	if va.call("guida2"):  # esempio 3: l'inizio di una terrazza spostato, poi una scala
		ed.scegli_modo(""); tocca.call(bm.x, bm.y); await fermo.call(); var P0: Array = ed.sel.punti.duplicate(true); var a := Vector2(P0[0][0], P0[0][1]); var b := Vector2(P0[1][0], P0[1][1])
		await vai.call(a.x, a.y, 1.0); await foto.call("esempio3a"); var u: Vector2 = (a - b).normalized(); await trasc.call(a, a + u * 5); await foto.call("esempio3b")
		var n: Array = ed.sel.get("punti", [[0, 0]]); print("EDTERR inizio spostato di %.1f m" % a.distance_to(Vector2(n[0][0], n[0][1])))
		var c := Vector2(bm.x, bm.y); var k := 0; for i in P0.size(): if Vector2(P0[i][0], P0[i][1]).distance_to(c) < Vector2(P0[k][0], P0[k][1]).distance_to(c): k = i
		var d := (Vector2(P0[mini(k + 1, P0.size() - 1)][0], P0[mini(k + 1, P0.size() - 1)][1]) - Vector2(P0[maxi(k - 1, 0)][0], P0[maxi(k - 1, 0)][1])).normalized().orthogonal()
		await vai.call(c.x, c.y, 1.2); ed.scegli_modo("scala"); ed.sel = {}; tocca.call(c.x - d.x * 4, c.y - d.y * 4); tocca.call(c.x + d.x * 4, c.y + d.y * 4); await foto.call("esempio3c")
		var qui: String = G.impronta_terreno(); var g2 = G.get_script().new(); g2.CORR = JSON.parse_string(JSON.stringify(ed.elementi())); g2.carica_quote(); print("EDTERR gioco finito = editor: ", "OK" if g2.impronta_terreno() == qui else "DIVERSI"); g2.free()
	if va.call("guida3"):  # esempio 2: una piazza in piano col muro solo sul lato basso
		await vai.call(base.x, base.y, .7); ed.scegli_modo("piano"); for q in [[-12, -8], [12, -8], [12, 8], [-12, 8]]: tocca.call(base.x + q[0], base.y + q[1])
		await foto.call("esempio2a"); ed.fine_tratto(); await fermo.call(); ed.fai(); ed.sel.bordo = "basso"; ed._ridisegna(); await foto.call("esempio2b")
	if va.call("vista"):  # 0.13.7: palazzi, linee, pulsanti e pannelli, nel verso della finestra (v = verticale, o = orizzontale)
		var sfx := "v" if hud.H > hud.W else "o"
		var sc := func(n: String) -> void:
			for i in 12: await get_tree().process_frame
			await foto.call("%s-%s" % [n, sfx]); var pic: Array = []; for h in hud.hits: if h[0].size.x > 1 and h[0].size.x < 300 and minf(h[0].size.x, h[0].size.y) < 43.5 and h.size() == 2: pic.append([h[0].position.round(), h[0].size.round()])
			if pic.size(): print("EDTERR %s: caselle piccole %s" % [n, pic.slice(0, 6)])
		ed.scegli_modo(""); G.ed_giro = -.5; await vai.call(bm.x, bm.y, .8, 45.0); ed._palazzi(0); await sc.call("pieni"); ed._palazzi(1); await sc.call("trasparenti"); ed._palazzi(2); await sc.call("base"); ed.arredi = false; ed._mostra(); G.c3d.incl = 75.0; await sc.call("bassa"); ed.arredi = true; ed._palazzi(1); G.c3d.incl = 45.0
		tocca.call(bm.x, bm.y); print("EDTERR scelto: ", ed.sel.get("tipo")); await sc.call("muro"); ed.nudo = true; await sc.call("nudo"); ed.nudo = false; ed.menu_ed = true; await sc.call("menu"); ed.menu_ed = false; ed.scegli_st = true; await sc.call("strumenti"); ed.scegli_st = false
		te.num = {nome = "Sopra", v = "368.70", metti = func(_t: String) -> void: pass}; for i in 8: await get_tree().process_frame
		await sc.call("numero"); te.num_via(); ed.sel = {}
		var peg2 := 0; var giusti := 0; var visti := 0  # toccare i muri a ogni giro e inclinazione: il muro preso è quello della linea sotto il dito
		for g in 8:
			for inc in [0.0, 30.0, 60.0, 75.0]:
				G.ed_giro = g * PI / 4; G.c3d.incl = inc; for i in 14: await get_tree().process_frame
				for M in G.TMU:
					if M.get("alto", 0) < 1.0: continue
					var k: int = (M.p.size() / 10) * 5; if Vector2(M.p[k], M.p[k + 1]).distance_to(Vector2(bm.x, bm.y)) > 25: continue
					te.tocco_px = G.c3d.a_schermo_q(M.p[k], M.p[k + 1], M.p[k + 3], Vector2(hud.W, hud.H)); if not Rect2(0, 0, hud.W, hud.H).has_point(te.tocco_px): te.tocco_px = Vector2.INF; continue
					var h: Dictionary = te.muro_a(Vector2.ZERO); visti += 1; giusti += int(not h.is_empty() and (is_same(h.M, M) or h.p.distance_to(Vector2(M.p[k], M.p[k + 1])) < 1.5)); te.tocco_px = Vector2.INF
		print("EDTERR muri toccati: %d giusti su %d" % [giusti, visti])
		ed.scegli_strumento("palazzi"); G.ed_giro = 0.0; G.c3d.incl = 30.0; for i in 14: await get_tree().process_frame
		G.c3d.incl = 60.0; for i in 14: await get_tree().process_frame
		var pg := 0; var pt := 0  # un palazzo pieno si prende toccando il muro o il tetto che si vede
		for b in G.c3d.blocchi.values():
			for e in b.edif:
				var t0 := Geometry2D.triangulate_polygon(e[1]); if t0.is_empty(): continue
				var p3 := Vector3((e[1][t0[0]].x + e[1][t0[1]].x + e[1][t0[2]].x) / 3, e[2] + .05, (e[1][t0[0]].y + e[1][t0[1]].y + e[1][t0[2]].y) / 3); if G.c3d.cam.is_position_behind(p3) or G.c3d.coperto(p3): continue
				var s: Vector2 = G.c3d.cam.unproject_position(p3) * Vector2(hud.W, hud.H) / get_viewport().get_visible_rect().size; if not Rect2(0, 0, hud.W, hud.H).has_point(s): continue
				var pp: Vector2 = G.c3d.palazzo_sotto(s, Vector2(hud.W, hud.H)); pt += 1; pg += int(pp.is_finite() and Geometry2D.is_point_in_polygon(pp / 10 - G.c3d.O, e[1]))
				if pt == 12: ed.tocco(s, true, false, false, 0); ed.tocco(s, false, true, false, 0)
		print("EDTERR palazzi toccati sul tetto: %d giusti su %d" % [pg, pt])
		await sc.call("palazzo"); ed.sel = {}; ed.scegli_strumento("oggetti"); ed.catalogo = true; await sc.call("catalogo"); ed.catalogo = false; ed.scegli_strumento("terrazze")
	if va.call("angolo"):  # 0.13.7: foto dell'esempio "L'angolo dell'ospedale" di docs/editor.md (--at=30430,25722, in verticale)
		var hm := {}; var hd := INF
		for M in G.TMU:  # il muro basso più vicino
			for k in range(5, M.p.size() - 5, 5):
				var hh: float = M.p[k + 3] - M.p[k + 2]; var d := base.distance_to(Vector2(M.p[k], M.p[k + 1]))
				if hh > .4 and hh < 1.8 and M.u[-1] > 10 and d < hd: hd = d; hm = {x = M.p[k], y = M.p[k + 1], h = hh, l = M.u[-1]}
		print("EDTERR muro basso: ", hm)
		await vai.call(hm.x, hm.y, .8, 0.0); ed._palazzi(0); await foto.call("angolo1")
		G.ed_giro = -.8; G.c3d.incl = 45.0; await foto.call("angolo2"); ed._palazzi(1); await foto.call("angolo3")
		ed.scegli_modo(""); await vai.call(hm.x, hm.y, 1.2, 45.0); tocca.call(hm.x, hm.y); for i in 40: await get_tree().process_frame
		await foto.call("angolo4"); var hq: float = te._livello(ed.sel, 3)
		ed.fai()
		te._metti_campo(ed.sel, "sopra", hq + .5); ed._ridisegna(); await fermo.call()
		var pu: Array = ed.sel.punti; te._visto = ""; for i in 40: await get_tree().process_frame
		var ca := Vector2(hm.x, hm.y); var e0 := Vector2(pu[0][0], pu[0][1]); var e1 := Vector2(pu[-1][0], pu[-1][1]); var ver := e1.distance_to(ca) > e0.distance_to(ca)
		var fi := e1 if ver else e0; var pr := Vector2(pu[-2][0], pu[-2][1]) if ver else Vector2(pu[1][0], pu[1][1]); await foto.call("angolo5"); await trasc.call(fi, fi.lerp(pr, minf(.8, 3.0 / fi.distance_to(pr)))); await foto.call("angolo6")
		print("EDTERR muro cambiato: sopra %.2f → %.2f, fine spostata" % [hq, te._livello(ed.sel, 3)])
		ed.applica(true); for i in 120: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("C:/Progetti/furo-godot/tools/shots/terr-angolo7.png"); G.ed_prova = false; ed.apri(G.ed_cam); await fermo.call()
		while ed.storia.size(): ed.annulla(); await fermo.call()
	if va.call("camera"):  # 0.13.7: giro, inclinazione, gesti, precisione, ritorno da Prova qui
		var dim := Vector2(hud.W, hud.H); var scatto := func(n: String) -> void: await get_tree().process_frame; get_viewport().get_texture().get_image().save_png("C:/Progetti/furo-godot/tools/shots/cam-%s.png" % n)
		var attendi := func(n: int) -> void: for i in n: await get_tree().process_frame
		await vai.call(base.x, base.y, .8, 45.0); var g0: Dictionary = {incl = G.c3d.incl, giro = G.ed_giro}
		var peg := 0.0; var fuori := 0; var nas := 0; var n := 0; var storta := 0.0; var incl_e := 0.0
		for i in 5:
			print("EDTERR incl ", i, " ", Time.get_ticks_msec(), " fps ", Engine.get_frames_per_second())
			for g in 12:
				G.ed_giro = g * TAU / 12; G.c3d.incl = i * 18.75; await attendi.call(3 if g else 25)
				storta = maxf(storta, absf(G.c3d.cam.global_basis.x.y)); incl_e = maxf(incl_e, i * 18.75 - rad_to_deg(G.c3d._ed_i))
				for q in [[0, 0], [2, 0], [0, 2], [-2, 0], [0, -2]]:
					var m := Vector2(G.cam_x, G.cam_y) / 10 + Vector2(q[0], q[1]); var e: float = ed.da_schermo(ed.a_schermo(m)).distance_to(m); n += 1
					var p: Vector3 = G.c3d._pp(m.x * 10, m.y * 10, .05); var c: Vector3 = G.c3d.cam.global_position; var cop := false
					for k in range(1, 60): var r: Vector3 = p.lerp(c, k / 60.0 * minf(1, 30 / p.distance_to(c))); cop = cop or r.y < G.c3d._terra_a(r) - .02
					if cop or (e > .1 and ed.da_schermo(ed.a_schermo(m)).distance_to(Vector2(c.x, c.z) + G.c3d.O) < m.distance_to(Vector2(c.x, c.z) + G.c3d.O)): nas += 1  # davanti c'è altro terreno: si tocca quello
					else: peg = maxf(peg, e); fuori += int(e > .1); if e > .1: print("EDTERR fuori: ", [i, g, q, m, ed.da_schermo(ed.a_schermo(m)), p, c, G.scala_su(m.x * 10, m.y * 10)])
				if g in [1, 7] and i in [2, 4]: await scatto.call("%d-%d" % [i, g])
		print("EDTERR precisione: %s, %d punti, %d nascosti dal terreno, peggiore %.3f m, oltre 10 cm %d · orizzonte storto %.4f · inclinazione tolta dalla collina %.1f°" % ["OK" if fuori == 0 and storta < .001 else "NO", n, nas, peg, fuori, storta, incl_e])
		var due := func(a0: Vector2, b0: Vector2, a1: Vector2, b1: Vector2) -> Array:
			var s := [G.cam_z, G.ed_giro, G.c3d.incl]; ed.tocco(a0, true, false, false, 0); ed.tocco(b0, true, false, false, 1)
			for k in 20: ed.tocco(a0.lerp(a1, (k + 1) / 20.0), false, false, true, 0); ed.tocco(b0.lerp(b1, (k + 1) / 20.0), false, false, true, 1)
			ed.tocco(a1, false, true, false, 0); ed.tocco(b1, false, true, false, 1); return [G.cam_z / s[0], rad_to_deg(wrapf(G.ed_giro - s[1], -PI, PI)), G.c3d.incl - s[2]]
		G.ed_giro = 0.0; G.c3d.incl = 30.0; var c := dim / 2; var u := Vector2(60, 0)
		print("EDTERR gesti [zoom, giro, inclina]: apro storto di 5° %s · giro 40° %s · su insieme %s · giù insieme %s" % [due.call(c - u, c + u, c - u.rotated(.087) * 2, c + u.rotated(.087) * 2), due.call(c - u, c + u, c - u.rotated(.7), c + u.rotated(.7)), due.call(c - u, c + u, c - u - Vector2(0, 100), c + u - Vector2(5, 96)), due.call(c - u, c + u, c - u + Vector2(0, 60), c + u + Vector2(2, 64))])
		var pe := 0.0
		for g in 8:  # un dito: quello che sta al centro segue il dito
			G.ed_giro = g * PI / 4; G.c3d.incl = 40.0; await attendi.call(12); var m := Vector2(G.cam_x, G.cam_y) / 10; var y0: float = G.quota(m.x * 10, m.y * 10)
			ed.tocco(Vector2(70, 300), true, false, false, 0); for k in 4: ed.tocco(Vector2(70 + 5 * (k + 1), 300 + 3 * (k + 1)), false, false, true, 0)
			ed.tocco(Vector2(90, 312), false, true, false, 0); G.c3d._camera(); pe = maxf(pe, G.c3d.a_schermo_q(m.x, m.y, y0, dim).distance_to(c + Vector2(20, 12)))
		print("EDTERR un dito: la mappa segue il dito, errore massimo %.1f px" % pe)
		await vai.call(bm.x, bm.y, 1.0, 45.0); var salti := 0.0; var y1: float = G.c3d.cam.position.y  # sopra il muraglione, 20 m in un secondo
		for k in 120: G.cam_x = (bm.x - 10 + k / 6.0) * 10; await get_tree().process_frame; salti = maxf(salti, absf(G.c3d.cam.position.y - y1)); y1 = G.c3d.cam.position.y
		print("EDTERR sopra il muraglione: la camera sale al massimo %.2f m in un fotogramma" % salti)
		ed._p_des(); ed.tocco(c, false, true, false, 0); await attendi.call(60); var g1 := rad_to_deg(G.ed_giro); ed._p_des(); await attendi.call(60); ed.tocco(c, false, true, false, 0); var g2_ := rad_to_deg(G.ed_giro); await attendi.call(30)
		print("EDTERR pulsante giro: %.1f° poi tenuto %.1f°, fermo %s" % [g1, g2_, absf(rad_to_deg(G.ed_giro) - g2_) < .1])
		G.c3d.incl = 60.0; await attendi.call(20); var s0: Dictionary = ed.camera_stato(); var cb: Transform3D = G.c3d.cam.global_transform
		ed.applica(true); await attendi.call(60); ed.apri(G.ed_cam); await attendi.call(60); var s1: Dictionary = ed.camera_stato()
		print("EDTERR Prova qui e ritorno: %s, camera a %.2f m e %.2f° da prima" % ["OK" if s0 == s1 else "DIVERSO", cb.origin.distance_to(G.c3d.cam.global_position), rad_to_deg(cb.basis.get_rotation_quaternion().angle_to(G.c3d.cam.global_basis.get_rotation_quaternion()))])
		ed.chiudi(); await attendi.call(120); cb = G.c3d.cam.global_transform; ed.apri(); G.ed_giro = 1.0; G.c3d.incl = 70.0; G.cam_x += 500; await attendi.call(40); ed.chiudi(); await attendi.call(3)
		print("EDTERR uscita: camera di gioco a %.2f m e %.2f° da prima, sole %.2f, foschia %s" % [cb.origin.distance_to(G.c3d.cam.global_position), rad_to_deg(cb.basis.get_rotation_quaternion().angle_to(G.c3d.cam.global_basis.get_rotation_quaternion())), G.c3d.sole.light_energy, G.c3d.env.fog_enabled])
		ed.apri()
	if va.call("aiuto"):
		for m in te.MODI + [["", ""]]: ed.scegli_modo(m[0]) if m[1] else ed.scegli_strumento("palazzi"); te.aiuto(); for i in 4: await get_tree().process_frame; if i == 3: get_viewport().get_texture().get_image().save_png("C:/Progetti/furo-godot/tools/shots/aiuto-%s.png" % (m[0] if m[1] else "palazzi"))
		ed.dialogo = {}; ed.scegli_strumento("terrazze")
	if va.call("codice"):  # modifica, esporta, importa in un gioco pulito: uguali; i codici rotti si riconoscono
		ed.scegli_modo("togli"); tocca.call(bm.x, bm.y); await fermo.call(); ed.scegli_modo("piano"); ed.sel = {}; for q in [[-9, 39], [9, 39], [9, 51], [-9, 51]]: tocca.call(base.x + q[0], base.y + q[1])
		ed.fine_tratto(); ed.elimina(ed.gioco[2]); await fermo.call(); var qui: String = G.impronta_terreno(); var n: int = ed.elementi().size(); ed.esporta(); for i in 5: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("C:/Progetti/furo-godot/tools/shots/terr-pacchetto.png"); ed.dialogo = {}; var cod: String = ed.codice()
		var rotti := [cod.left(cod.length() - 40), cod.replace(cod.substr(200, 3), "AbC"), cod.substr(60), "ciao", ""].map(func(c: String) -> String: return ed.leggi_codice(c).get("errore", "NON SE NE ACCORGE")); print("EDTERR codici rotti: ", rotti)
		ed.bozze = []; ed.storia.clear(); ed._ridisegna(); await fermo.call(); var pulito: bool = G.impronta_terreno() != qui
		var R: Dictionary = ed.leggi_codice("Ecco il codice:\n" + cod.insert(300, "\n").insert(500, " \r\n") + "\n ciao"); ed.metti_codice(R); await fermo.call()
		print("EDTERR esporta e importa: %s, %d caratteri, bozze %d, codice uguale %s" % ["OK" if pulito and G.impronta_terreno() == qui and ed.elementi().filter(func(c) -> bool: return not c.get("annullata")).size() == n else "DIVERSO", cod.length(), ed.bozze.size(), ed.codice() == cod])
		print("EDTERR impronta ", qui)
	# 0.13.8: AT=30305,25262 togli138 · AT=30502,25015 naturale138 · AT=30398,25030 piazza138
	var canc := InputEventKey.new(); canc.physical_keycode = KEY_DELETE; canc.pressed = true; var imp := func() -> String: await fermo.call(); return G.impronta_terreno()
	var dopo_id := func(id: String) -> bool: return not G.TMU.any(func(M) -> bool: return M.op == id)
	if solo.has("togli138"):
		await vai.call(bm.x, bm.y, 1.0, 45.0); ed.scegli_modo(""); var i0: String = await imp.call(); tocca.call(bm.x, bm.y); var n0: int = G.TMU.size(); await foto.call("138-muro"); var W: Array = ed.sel.togli
		te.togli_muro(ed.sel); await fermo.call(); print("EDTERR togli dal pannello: %s, muri %d -> %d, cambiato %s" % [ed.sel.tipo, n0, G.TMU.size(), G.impronta_terreno() != i0]); await foto.call("138-muro-tolto")
		ed.elimina(ed.sel); print("EDTERR rimetti il muro: ", "OK" if await imp.call() == i0 else "DIVERSO")
		tocca.call(bm.x, bm.y); ed.fai(); te._metti_campo(ed.sel, "sopra", te._livello(ed.sel, 3) + 1); ed._ridisegna(); var i1: String = await imp.call(); var id: String = ed.sel.id; ed.sel_v = -1; ed.tasto(canc); await fermo.call()
		var L: Dictionary = G._linea(W); var resti: int = G.TMU.filter(func(M) -> bool: return M.op == id or (M.op == "" and M.u[-1] > 2 and range(0, M.p.size(), 5).all(func(k: int) -> bool: return G._vicino_l(L, Vector2(M.p[k], M.p[k + 1])).x < .3))).size()
		print("EDTERR Canc su un muro già modificato: %s, resti %d" % [ed.sel.get("tipo"), resti]); ed.elimina(ed.sel); print("EDTERR rimetti quello modificato: ", "OK" if await imp.call() == i1 else "DIVERSO")
		ed.annulla(); await fermo.call(); ed.annulla(); print("EDTERR annulla due volte: ", "OK" if await imp.call() == i1 else "DIVERSO")
		ed.sel = te._nuova({tipo = "t_muro", punti = [[bm.x + 30, bm.y, 380, 382], [bm.x + 40, bm.y, 380, 382]], raccordo = 4.0}); ed.fai(); ed.sel_v = 0; ed.togli_vertice(); print("EDTERR togli il punto su due punti: ", ed.dialogo.get("titolo", "NIENTE AVVISO")); await foto.call("138-due-punti"); id = ed.sel.id; ed.dialogo.bot[1][1].call(); await fermo.call(); print("EDTERR muro fatto qui, tolto: ", dopo_id.call(id) and ed.dialogo.is_empty())
	if solo.has("ogg141"):  # 0.14.1 (AT=30395,25030): pullman scelto e spostato col dito, avviso sulla pensilina, uscita subito, Applica, Rimetti al suo posto
		G.started = true; var i0: String = await imp.call(); await vai.call(base.x, base.y, .7, 20.0); ed.scegli_strumento("terrazze"); ed.scegli_modo("piano"); ed.sel = {}; te.forma_area = false
		var S: Dictionary = G.SSEB_PENS; var c0 := Vector2(S.x, S.y) / 10; for q in [[-14, -14], [0, -14], [0, 14], [-14, 14]]: tocca.call(c0.x + q[0], c0.y + q[1])
		ed.fine_tratto(); ed.fai(); te._metti_campo(ed.sel, "quota", G._qm(c0) + 2.0); ed._ridisegna(); await fermo.call()
		print("EDTERR avviso della pensilina: ", "OK" if te.avvisi.any(func(a) -> bool: return a.t == "La pensilina è a metà tra due quote: spostala") else "MANCA %s" % [te.avvisi.map(func(a) -> String: return a.t)]); await foto.call("141-avviso")
		ed.fai(); te._metti_campo(ed.sel, "quota", G._qm(c0) + 1.0); te.cambia(); ed.chiudi(); var nb: Dictionary = {}; for k in G.c3d.blocchi: nb[k] = G.c3d.blocchi[k].n.get_instance_id()
		for i in 1800: await get_tree().process_frame; if not te._serve and not te._acc.has_area() and G.c3d.da_rifare.is_empty() and G.c3d.libera_terreno(): break
		for i in 30: await get_tree().process_frame
		print("EDTERR uscito subito: terreno %s, blocchi rifatti %d, ed_terra %s" % ["OK" if not te._serve and not te._acc.has_area() and G.impronta_terreno() != i0 else "NON FINITO", nb.keys().filter(func(k) -> bool: return G.c3d.blocchi.has(k) and G.c3d.blocchi[k].n.get_instance_id() != nb[k]).size(), G.ed_terra])
		ed.apri(G.ed_cam); ed.bozze.clear(); ed.sel = {}; te.cambia(); await fermo.call(); print("EDTERR annullato tutto: ", "OK" if G.impronta_terreno() == i0 else "DIVERSO"); ed.scegli_strumento("oggetti"); await vai.call(base.x, base.y, .7, 20.0)
		var B: Dictionary = G.SSEB_BUS[2]; var p0 := Vector2(B.x, B.y) / 10; tocca.call(p0.x, p0.y); print("EDTERR tocco %s -> %s, mappa %s, azione %s" % [p0, ed.da_schermo(ed.a_schermo(p0)), G.ogg_mappa_a(p0).get("ref"), ed._scegli_azione(ed.a_schermo(p0))]); print("EDTERR scelto: %s" % ed.sel.get("ref", "NIENTE")); await foto.call("141-pullman")
		await trasc.call(p0, p0 + Vector2(-6, 6)); var p1 := Vector2(ed.sel.pos[0], ed.sel.pos[1]); ed.sel.angolo = 0.0; print("EDTERR trascinato di %.1f m, bozze %d" % [p1.distance_to(p0), ed.bozze.size()])
		tocca.call(G.CABINE[0].x / 10, G.CABINE[0].y / 10) ; ed.sel = {}; ed.posa = "cabina"; tocca.call(base.x - 8, base.y + 8); ed.posa = ""; await foto.call("141-cabina"); var qui: Vector2 = Vector2(base.x - 8, base.y + 8)
		for giro in 2:
			ed.applica(false)
			for i in 60: await get_tree().process_frame
			for i in 1500: await get_tree().process_frame; if G.loaded and G.started and not G.menu_on() and G.c3d and G.c3d.attiva: break
			for i in 120: await get_tree().process_frame
			ed = get_tree().root.get_node("Main/HUD/Hud").ed; te = ed.te; if not G.ed_on: ed.apri(G.ed_cam)
			var b2: Dictionary = G.SSEB_BUS[2]; var atteso := p1 if giro == 0 else p0; print("EDTERR applica %d: pullman a %.2f m da dove deve stare, angolo %.2f, lo ferma %s, cabine %d" % [giro, Vector2(b2.x, b2.y).distance_to(atteso * 10) / 10, b2.a, G.solid_at(atteso.x * 10, atteso.y * 10), G.CABINE.size()])
			if giro == 0:
				G.cam_x = base.x * 10; G.cam_y = base.y * 10; G.cam_z = G.base_z * .7; G.c3d.incl = 30.0; for i in 200: await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png("C:/Progetti/furo-godot/tools/shots/terr-141-applicato.png"); ed.scegli_strumento("oggetti"); ed.tap(ed.a_schermo(p1)); print("EDTERR riscelto: %s" % ed.sel.get("ref", "NIENTE")); ed.elimina(ed.sel)
		get_tree().quit(); return
	if solo.has("naturale138"):
		var i0: String = await imp.call(); await vai.call(base.x, base.y, .8, 45.0); await get_tree().create_timer(6).timeout; await foto.call("138-terrazza-prima"); G.c3d.incl = 0.0; await fermo.call(); ed.scegli_modo("naturale"); ed.sel = {}
		for q in [[-12, -14], [12, -14], [12, 14], [-12, 14]]: tocca.call(base.x + q[0], base.y + q[1])
		await foto.call("138-terrazza-punti"); ed.fine_tratto(); G.c3d.incl = 45.0; await fermo.call(); ed._mostra(); await foto.call("138-terrazza-pannello"); var s: Dictionary = ed.sel; ed.sel = {}; await vai.call(base.x, base.y, .8, 45.0); await foto.call("138-terrazza-dopo"); ed.sel = s
		var i1: String = G.impronta_terreno(); var g2 = G.get_script().new(); g2.CORR = JSON.parse_string(JSON.stringify(ed.elementi())); g2.carica_quote(); print("EDTERR gioco finito = editor: ", "OK" if g2.impronta_terreno() == i1 else "DIVERSI"); g2.free()
		ed.elimina(ed.sel); print("EDTERR elimina la terrazza tolta: ", "OK" if await imp.call() == i0 and i0 != i1 else "DIVERSO")
	if solo.has("piazza138"):
		var i0: String = await imp.call(); var p := Vector2(303980, 250320); var q0: float = G.quota(p.x, p.y); await vai.call(base.x, base.y, .55, 40.0); await foto.call("138-piazza-velo"); ed.scegli_modo("piano"); ed.sel = {}; te.forma_area = true
		tocca.call(base.x + 8, base.y - 3); await fermo.call(); print("EDTERR forma della piazza: %s con %d punti, quota %.2f" % [ed.sel.get("tipo"), ed.sel.get("poligono", []).size(), ed.sel.get("quota", 0)])
		ed.fai(); te._metti_campo(ed.sel, "quota", 351.0); ed._ridisegna(); await foto.call("138-piazza-piano"); print("EDTERR quota in cima alla gobba: %.2f -> %.2f" % [q0, G.quota(p.x, p.y)])
		ed.fai(); te._par = true; ed._ridisegna(); await fermo.call(); print("EDTERR pareggia: quota %.2f, dentro %.2f, avvisi %s" % [ed.sel.quota, G.quota(p.x, p.y), te.avvisi.map(func(a) -> String: return a.t)])
		ed.scegli_strumento("terreno"); ed.scegli_modo("alza"); ed.pennello.forza = 1.0; ed.fai(); for i in 10: ed._pennello(p / 10, .1)
		ed._ridisegna(); await fermo.call(); print("EDTERR pennello dopo il piano: %.2f, strati %d" % [G.quota(p.x, p.y), G.STRATI.size()]); await foto.call("138-pennello"); ed.scegli_modo("gomma"); ed.fai(); ed._pennello(p / 10, .1); ed._ridisegna(); await fermo.call(); print("EDTERR gomma: %.2f, pennello %.2f" % [G.quota(p.x, p.y), G._ritocco(p.x, p.y)])
		while ed.storia.size(): ed.annulla()
		print("EDTERR annullato tutto: ", "OK" if await imp.call() == i0 and is_equal_approx(G.quota(p.x, p.y), q0) else "DIVERSO")
	print("EDTERR fine: %d bozze, storia %d" % [ed.bozze.size(), ed.storia.size()]); ed.salva(); get_tree().quit()

func _occhi() -> void:
	if G.tri_duomo.size(): print("DUOMO triangoli: pietra %d, colori %d, dettagli %d, tetti %d" % G.tri_duomo)
	for r in FileAccess.get_file_as_string(_args.occhi).split("\n", false):
		var n := r.get_slice(" ", 0); var v := r.get_slice(" ", 1).split_floats(","); var c := Vector2(v[0], v[1]); var d := (Vector2(v[3], v[4]) - c).normalized()
		if absf(v[2] - v[5]) > 40: d = Vector2(0, 0)
		G.c3d.occhio = v
		for i in 400:
			G.player.x = (c.x - d.x * 6) * 10; G.player.y = (c.y - d.y * 6) * 10; G.player.vx = 0; G.cam_x = G.player.x; G.cam_y = G.player.y
			await get_tree().process_frame
			if i > 70 and G.c3d.blocchi_pronti(): break
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(_args.shot).get_base_dir() + "/" + n + ".png"); print("OCCHI ", n)
	get_tree().quit()

## --prova-mira (0.15.1, con --citta3d=1 --wait=99999): nelle tre viste, guardando verso la camera, di lato e di spalle: dopo 0,3 s la linea va
## verso l'alto entro 3° (Media e Inclinata) e finisce dentro lo schermo; col pollice fermo di lato 3 s non gira niente
func _prova_mira() -> void:
	await get_tree().create_timer(4.0).timeout
	var C = G.c3d; var male := 0; var n := 0; var peg := 0.0; var P = G.player; P.inv.doppietta = 1; G.metti_carico(P, "doppietta", 2); P.weapon = G.arma_i("doppietta"); G._prova = true
	var aspetta := func(s: float) -> void:
		var t := 0.0
		while t < s: await get_tree().process_frame; t += get_process_delta_time()
	var posti := [[30310, 25371], [30160, 25295], [30410, 25030], [30318, 25215], [36100, 34300]]
	for posto in [posti[int(_args["prova-mira"]) % 5]]:
		P.x = posto[0] * 10.0; P.y = posto[1] * 10.0; var q: Vector2 = G._largo_da(Vector2(P.x, P.y)); P.x = q.x; P.y = q.y; C.azzera_camera()
		for vi in 3:
			C.cambia_vista(vi); await aspetta.call(.8)
			for k in 4:
				P.a = (-PI / 2 - G.giro_cam) + k * PI / 2; var a0: float = P.a; G.mira_premi()
				if vi: G.mira_trascina(Vector2(12, 0))
				else: G.mira_trascina(Vector2.from_angle(a0) * 60)
				await aspetta.call(.31); await get_tree().process_frame  # la camera si muove dopo
				var vs := get_viewport().get_visible_rect().size; var L: float = G.WEAPONS[P.weapon].range; var v := Vector2.from_angle(G.mira.a) * L; var M: Dictionary = G.mira_punto()
				var p0: Vector2 = C.cam.unproject_position(C._pp(P.x, P.y)); var p1: Vector2 = C.cam.unproject_position(C._pp(P.x + v.x, P.y + v.y)); var pm: Vector2 = C.cam.unproject_position(C.armi.punto(M.x, M.y, M.z))
				var px: Vector2 = C.cam.unproject_position(C._pp(P.x, P.y) + Vector3(v.x, 0, v.y) * .03); var st := absf(rad_to_deg(wrapf((px - p0).angle() + PI / 2, -PI, PI))); var giu: bool = C.coperto(C.cam.position, C._pp(P.x, P.y)) if false else false
				var ok: bool = Rect2(Vector2.ZERO, vs).has_point(p1) and Rect2(Vector2.ZERO, vs).has_point(pm) and not giu and (vi == 0 or (st < 3.0 and p0.y / vs.y > .66 and p0.y / vs.y < .84)); n += 1; peg = maxf(peg, st if vi else 0.0)
				if not ok: male += 1; print("MIRA MALE posto %s vista %d lato %d: storta %.1f°, io a %.0f%%, portata a %.0f%%,%.0f%%, punto a %.0f%%,%.0f%%" % [posto, vi, k, st, p0.y / vs.y * 100, p1.x / vs.x * 100, p1.y / vs.y * 100, pm.x / vs.x * 100, pm.y / vs.y * 100])
				if k == 1 and vi:
					G.mira_trascina(Vector2(60, 0)); await aspetta.call(.1); var g0: float = C.giro; var b0: float = G.mira.a; await aspetta.call(3.0 if posto[0] == 30310 else .5)
					if absf(wrapf(C.giro - g0, -PI, PI)) > .002 or G.mira.a != b0 or absf(wrapf(b0 - a0, -PI, PI)) < .1: male += 1; print("MIRA MALE: pollice fermo, la camera gira")
				if k == 2: G.mira_trascina(Vector2(-90, -90), true)  # annulla
				var c0: int = G.carico(P); G.mira_lascia(); if (k == 2) != (G.carico(P) == c0): male += 1; print("MIRA MALE: annulla o sparo sbagliato, lato ", k)
				G.metti_carico(P, "doppietta", 2); P.atk_cd = 0.0; G.wanted = 0; await aspetta.call(.35); G.mira_dopo.t = -9.0; await aspetta.call(.6)
	print("PROVA-MIRA %s: %d prove, %d problemi, storta al massimo %.1f°" % ["verticale" if get_viewport().get_visible_rect().size.y > get_viewport().get_visible_rect().size.x else "orizzontale", n, male, peg]); get_tree().quit(mini(male, 1))
