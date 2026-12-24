## G0.12: "Prova prestazioni" dal pannello di debug. Un giro fisso di circa 84 s (piazza Garibaldi a piedi, Cantaro a piedi,
## un tratto in auto, piazza e auto con la vista Inclinata (G0.13), dentro il bar Taras, dentro l'ospedale): 12 s per tappa, i primi 3 non si misurano (si assesta).
## Per ogni tappa: fps medio e minimo, ms di CPU (logica, mondo, HUD, motore) e GPU, draw call, triangoli per tipo,
## personaggi 3D, qualità. Il rapporto va in user://prova-prestazioni.txt e "Condividi rapporto" lo copia negli appunti
## (poi si incolla in una chat o in una mail). Dal PC: DebugShot --prova (scrive anche il rapporto sul terminale).
extends Node

const TAPPA_S := 12.0
const ASSESTA_S := 3.0
const TAPPE := [
	{n = "Piazza Garibaldi a piedi", at = [30342, 25262]},
	{n = "Cantaro a piedi", at = [30205, 25300]},
	{n = "In auto (centro)", at = [30330, 25260], auto = true},
	{n = "Piazza Garibaldi, vista Inclinata (3D)", at = [30342, 25262], vista = 2},
	{n = "In auto, vista Inclinata (3D)", at = [30330, 25260], auto = true, vista = 2},
	{n = "Dentro il bar Taras", poi = "Taras"},
	{n = "Dentro l'ospedale", ospedale = true}]
const FILE := "user://prova-prestazioni.txt"

var attiva := false
var rapporto := ""
var i := -1
var t := 0.0
var c: Dictionary = {}  # misure della tappa in corso
var _vista0 := -1

func avvia() -> void:
	if attiva or not G.started: return
	attiva = true; rapporto = ""; i = -1; _vista0 = -1; _prossima()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)

func _prossima() -> void:
	i += 1; t = 0.0
	c = {n = 0, dt = 0.0, peg = 0.0, up = 0.0, re = 0.0, hud = 0.0, gpu = 0.0, cpu = 0.0, dc = 0.0, tri = 0.0, pers = 0.0, tipi = {}}
	if G.INT: G.exit_interior()
	if G.player.in_car: G.player.in_car = null
	if G.c3d and _vista0 >= 0: G.c3d.vista_i = _vista0  # G0.13: ogni tappa con la sua vista, poi quella scelta
	if i >= TAPPE.size(): _fine(); return
	var T: Dictionary = TAPPE[i]
	if G.c3d:
		if _vista0 < 0: _vista0 = G.c3d.vista_i
		G.c3d.vista_i = int(T.get("vista", 0))
	if T.has("at"):
		var p := Vector2(T.at[0] * G.PXM, T.at[1] * G.PXM)
		if not G.free_circle(p.x, p.y, 7): p = G.debug_libero(p.x, p.y)
		G.player.x = p.x; G.player.y = p.y
		if T.get("auto"):
			var car = G.make_car(p.x, p.y, 0.0, "", "#e8c13a"); G.cars.append(car); G.player.in_car = car
	elif T.has("poi"):
		for q in G.POIS:
			if q.get("n", "") == T.poi:
				q.door = G.door_of(q); G.player.x = q.x; G.player.y = q.y; G.enter_door({kind = "poi", p = q}); break
	elif T.get("ospedale"):
		G.enter_interior(G.H0, {x = G.OSP_DOOR.x, y = G.OSP_DOOR.y + 30})
	G.cam_x = G.player.x; G.cam_y = G.player.y

func _process(dt: float) -> void:
	if not attiva: return
	if not G.started or G.pause_open: return
	t += dt
	G.player.hp = 100.0; G.wanted = 0
	# a piedi un giro lento in tondo, in auto avanti e ogni 3 s si gira
	var a := t * (0.9 if TAPPE[i].get("auto") else 0.6)
	G.joy_x = cos(a); G.joy_y = sin(a); G.joy_mag = 0.55 if not TAPPE[i].get("auto") else 1.0
	if t > ASSESTA_S:
		var vp := get_viewport().get_viewport_rid()
		c.n += 1; c.dt += dt * 1000.0; c.peg = maxf(c.peg, dt * 1000.0)
		c.up += G.ultimo_us.x / 1000.0; c.re += G.ultimo_us.y / 1000.0; c.hud += get_parent().hud_us / 1000.0
		c.gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp); c.cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
		c.dc += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME); c.tri += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		if G.c3d and G.c3d.attiva:
			c.pers += G.c3d.n_pers
			if c.n % 30 == 1: c.tipi = G.c3d.triangoli()
	if t >= TAPPA_S: _scrivi_tappa(); _prossima()

func _scrivi_tappa() -> void:
	var n := maxf(1.0, c.n)
	var med: float = c.dt / n
	var s := "%s\n  fps %.0f medio, %.0f minimo (fotogramma medio %.1f ms, peggiore %.1f ms)\n" % [TAPPE[i].n, 1000.0 / maxf(.1, med), 1000.0 / maxf(.1, c.peg), med, c.peg]
	s += "  CPU: logica %.1f + mondo %.1f + HUD %.1f ms, motore %.1f ms · GPU %.1f ms\n" % [c.up / n, c.re / n, c.hud / n, c.cpu / n, c.gpu / n]
	s += "  %.0f draw call · %.0f mila triangoli · %.1f personaggi 3D\n" % [c.dc / n, c.tri / n / 1000.0, c.pers / n]
	if not (c.tipi as Dictionary).is_empty():
		var k: Dictionary = c.tipi
		s += "  triangoli per tipo (mila): palazzi %.1f, tetti %.1f, suolo %.1f, personaggi %.1f, auto %.1f, oggetti %.1f\n" % [k.palazzi / 1000.0, k.tetti / 1000.0, k.suolo / 1000.0, k.personaggi / 1000.0, k.auto / 1000.0, k.oggetti / 1000.0]
	rapporto += s

func _fine() -> void:
	attiva = false
	G.joy_x = 0; G.joy_y = 0; G.joy_mag = 0
	var vs := get_viewport().get_visible_rect().size; var ws := DisplayServer.window_get_size()
	var q := ["bassa", "media", "alta"]
	var testa := "FURO %s · prova prestazioni · %s\n" % [Furo.VERSIONE, Time.get_datetime_string_from_system(false, true)]
	testa += "%s · %s · %s\n" % [OS.get_model_name(), RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name()]
	testa += "schermo %dx%d (vista %dx%d) · città 3D %s · qualità 3D %s\n\n" % [ws.x, ws.y, vs.x, vs.y, ["spenta", "giorno", "tramonto"][clampi(G.citta3d, 0, 2)],
		q[clampi(G.c3d.qualita, 0, 2)] if G.c3d and G.c3d.attiva else "-"]
	rapporto = testa + rapporto
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f: f.store_string(rapporto)
	print(rapporto)
	G.banner("Prova finita", "Rapporto pronto: tocca Condividi rapporto", 2500)

func condividi() -> void:
	DisplayServer.clipboard_set(rapporto)
	G.banner("Rapporto copiato", "Incollalo in una chat o in una mail", 2500)
