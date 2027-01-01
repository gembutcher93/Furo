extends Node2D
## Ciclo del gioco come frame() della web app: update(dt) se non in pausa, poi render(), minimappa e HUD.

@onready var camera: Camera2D = $Camera
@onready var mondo: Node2D = $Mondo

const Prestazioni := preload("res://scripts/Prestazioni.gd")
var fx_rect: ColorRect
func _ready() -> void:
	RenderingServer.frame_pre_draw.connect(Prestazioni.prima_del_disegno)
	get_viewport().size_changed.connect(_resize)
	# effetti di sbronza e fumo sopra il mondo, sotto l'HUD
	$HUD.layer = 2
	var cl := CanvasLayer.new(); cl.layer = 1; add_child(cl)
	var bb := BackBufferCopy.new(); bb.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT; cl.add_child(bb)  # copia esplicita dello schermo (G0.10)
	fx_rect = ColorRect.new(); fx_rect.set_anchors_preset(Control.PRESET_FULL_RECT); fx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE; fx_rect.visible = false
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/fx_schermo.gdshader"); fx_rect.material = sm; cl.add_child(fx_rect)
	# la mappa si legge in un thread mentre si vede la schermata iniziale (sul telefono ci vogliono secondi)
	G.attach_base(mondo)
	G.prima_della_mappa(mondo)  # salvataggi, audio e intro: la schermata iniziale è subito toccabile
	_t0 = Time.get_ticks_msec(); print("Main: _ready a %d ms dall'apertura" % _t0)
	_carico = WorkerThreadPool.add_task(func() -> void: G.carica(), true, "mappa")
	if G.citta3d > 0: load("res://scripts/Personaggio3D.gd").avvia()
var _carico := -1
var _t0 := 0

func _finisci_carico() -> void:
	WorkerThreadPool.wait_for_task_completion(_carico); _carico = -1
	var t1 := Time.get_ticks_msec()
	G.attach(mondo)
	_resize()
	G.avvio()
	if Furo.ripresa: G.riprendi(Furo.ripresa); Furo.ripresa = {}  # G0.12: dopo ricarica() si torna in partita, nel punto scelto
	G.prepara_mappa()  # la mappa piccola si dipinge a pezzi mentre si vedono schermata iniziale, intro e menu
	print("Main: mappa %d ms (in un thread) · attach e avvio %d ms · pronto a %d ms dall'apertura" % [t1 - _t0, Time.get_ticks_msec() - t1, Time.get_ticks_msec()])

func _resize() -> void:
	var s := get_viewport_rect().size
	G.resize(s.x, s.y)

## 0.13.4: per dire cosa c'era in un fotogramma lungo
const SHADER_NUOVI := [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]
var _c3p := 0.0
var _pp0 := {}
var _shp := 0
var _ogp := 0
func _process(delta: float) -> void:
	if Pronti.prepara and Pronti.fatti >= 5: print("Pronti: scritti"); get_tree().quit(); return
	if _carico >= 0:
		if WorkerThreadPool.is_task_completed(_carico): _finisci_carico()
		return
	var dt := minf(0.05, delta)
	if Prestazioni.sessione: Prestazioni.fotogramma(Engine.max_fps, RenderingServer.get_frame_setup_time_cpu() + RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()))
	G.eventi_prima = G.eventi; G.eventi = PackedStringArray()
	var c3 := float(G.pp.get("c3d", 0))
	G.tempi_prima = [G.ultimo_us.x / 1000.0, G.ultimo_us.y / 1000.0, $HUD/Hud.hud_us / 1000.0, (c3 - _c3p) / 1000.0]; _c3p = c3
	var sz := {}  # 0.14.2: ms di ogni sezione nel fotogramma prima, per dire chi ha causato uno scatto
	for k in G.pp: var v: float = (G.pp[k] - _pp0.get(k, 0)) / 1000.0; if v >= .3: sz[k] = v
	_pp0 = G.pp.duplicate(); G.sezioni_prima = sz
	var sh := 0; for m in SHADER_NUOVI: sh += int(Performance.get_monitor(m))
	if sh > _shp and _shp: G.eventi_prima.append("%d shader compilati" % (sh - _shp))
	_shp = sh
	var og := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	if _ogp - og > 300: G.eventi_prima.append("pulizia della memoria: %d oggetti" % (_ogp - og))
	_ogp = og
	var t0 := Time.get_ticks_usec()
	if G.puo_aggiornare() and not G.prove.has("logica"): G.update(dt)
	var t1 := Time.get_ticks_usec()
	var coperto: bool = G.intro_on() or (G.menu_aperto and not G.started)  # intro e menu coprono tutto lo schermo
	mondo.visible = not coperto or (G.c3d != null and G.c3d.mondo3d)  # 0.13.3: dietro il menu si dipingono già le piastrelle del suolo 3D
	if not coperto and not G.prove.has("suolo"): G.render()
	elif coperto and G.loaded: G.partenza_2d = G.prepara_partenza()
	var t2 := Time.get_ticks_usec()
	G.prof[0] += t1 - t0; G.prof[1] += t2 - t1; G.prof[2] += 1
	G.ultimo_us = Vector2i(t1 - t0, t2 - t1)
	camera.position = Vector2(G.cam_x, G.cam_y)
	camera.zoom = Vector2(G.cam_z, G.cam_z) * G.camera_scala()
	camera.ignore_rotation = false
	camera.rotation = G.camera_rot()
	camera.offset = -G.camera_off() / (G.cam_z * G.camera_scala())
	var fx: Dictionary = G.fx
	fx_rect.visible = fx.on and not G.menu_aperto and not G.vista3d.has_area()  # in 3D l'effetto è nell'ambiente (Citta3D._effetti)
	if fx_rect.visible:
		var m: ShaderMaterial = fx_rect.material
		m.set_shader_parameter("sfoca", fx.blur * get_tree().root.get_final_transform().get_scale().x); m.set_shader_parameter("sat", fx.sat); m.set_shader_parameter("tinta", fx.hue); m.set_shader_parameter("luce", fx.bright); m.set_shader_parameter("forza", fx.forza)
	# la camera inclinata in salita (0.31): il mondo si accorcia appena nel verso della pendenza (non negli interni né con la città 3D)
	var tk: float = G.CAMT.k if G.CAMT.k > .003 and not G.INT and not G.vista3d.has_area() else 0.0
	if tk:
		var c := Vector2(G.cam_x, G.cam_y)
		mondo.transform = Transform2D(0, c) * Transform2D(G.CAMT.a, Vector2.ZERO) * Transform2D.IDENTITY.scaled(Vector2(1 - tk, 1)) * Transform2D(-G.CAMT.a, Vector2.ZERO) * Transform2D(0, -c)
	elif mondo.transform != Transform2D.IDENTITY: mondo.transform = Transform2D.IDENTITY
	var stretch := get_tree().root.get_final_transform().get_scale().x
	for z in G.dyn: (G.dyn[z] as Ctx).oversample = stretch * G.cam_z
	if G.xi:
		for c: Ctx in [G.xi, G.xi2, G.xi3]: c.oversample = stretch * G.cam_z
	$HUD/Hud.x.oversample = stretch; $HUD/Hud.xm.oversample = stretch
	G.dopo_render(dt)
	G.fine_render()

func _unhandled_input(e: InputEvent) -> void:
	if G.loaded and not $HUD/Hud.scrive(): G.tasto(e)

## tasto Indietro di Android (quit_on_go_back è spento): chiude la tastiera, poi la mappa grande, poi apre la pausa; non esce mai
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN] and G.loaded: G.limite_fps()  # lo schermo può aver cambiato frequenza
	if what != NOTIFICATION_WM_GO_BACK_REQUEST or not G.loaded or G.prove.has("prova"): return
	var hud = $HUD/Hud
	if hud.scrive(): hud.nome_edit.release_focus()
	elif hud.impost_open: hud.impost_open = false
	elif G.big_open: G.toggle_big()
	elif G.bag_open: G.bag_close()
	elif G.tel_open: G.tel_indietro()
	elif G.started and not G.menu_on(): G.set_pause(not G.pause_open)

## G0.12 (editor): rifà la mappa con le correzioni nuove senza chiudere il gioco (anche sul telefono). G torna come all'avvio
## (stesso nodo, script rimesso: le variabili ripartono dai valori iniziali), la scena si ricarica e la mappa si rilegge nel thread;
## poi G.riprendi() rimette la partita: salvataggio, punto (x, y in px), città 3D e, se serve, l'editor riaperto lì.
func ricarica(ripresa: Dictionary) -> void:
	ripresa.ls = G.LS.duplicate(true); ripresa.citta3d = G.citta3d
	Furo.ripresa = ripresa
	_pulisci()
	for c in G.get_children(): G.remove_child(c); c.free()  # Citta3D, Menu3D
	var s: Script = G.get_script(); G.set_script(null); G.set_script(s)
	get_tree().reload_current_scene()

## all'uscita: niente deve tenere vive le texture delle tele (motivi dei tetti) dopo che le tele sono state liberate
func _exit_tree() -> void: _pulisci()
func _pulisci() -> void:
	if _carico >= 0: WorkerThreadPool.wait_for_task_completion(_carico); _carico = -1
	if G.loaded: G.aspetta_compiti()
	G.chiudi_intro()
	G.roofpat.clear(); G._fissi.clear()
	for z in G.dyn: (G.dyn[z] as Ctx).reset()
	Ctx.svuota_cache()
