extends Node
## Occhi per Claude Code: screenshot automatici.
##   Godot --path . -- --shot=C:/percorso/foto.png [--at=30342,25262] [--wait=60] [--joy=0,-1] [--fai=cammina|corri|pugno|auto|guida|studio|scendi|entra|esci] [--zoom=1] [--touch]
## --at è in metri nelle coordinate della web app (quelle di data.json e dei documenti di Resolza).
## Alla fine stampa gli fps medi e chiude.

var _args := {}
var _main: Node
var _frame := 0
var _attesa := 60
var _fps: Array[float] = []  # durata dei fotogrammi (s)
var _avvio := 0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else ""
	if not _args.has("shot"):
		set_process(false)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_attesa = int(_args.get("wait", "60"))

func _process(dt: float) -> void:
	_frame += 1
	if _frame == 2:
		_avvio = Time.get_ticks_msec()
		_prepara()
	if _frame > 10:
		_fps.append(dt)
	if _frame == _attesa + 2:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(_args.shot)
		var somma := 0.0
		for f in _fps: somma += f
		print("DebugShot: salvato %s · %.0f fps medi · fotogramma peggiore %.1f ms · %d draw call · avvio %d ms" % [_args.shot,
			_fps.size() / maxf(somma, 0.0001), _fps.max() * 1000.0 if _fps.size() else 0.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), _avvio])
		get_tree().quit()

func _prepara() -> void:
	_main = get_tree().current_scene
	if _args.has("at"):
		var xy: PackedStringArray = _args.at.split(",")
		_main.teletrasporta(Furo.da_web(float(xy[0]), float(xy[1])))
	if _args.has("zoom"):
		var z := float(_args.zoom)
		_main.zoom_fisso = z
		_main.camera.zoom = Vector2(z, z)
	if _args.has("joy"):
		var j: PackedStringArray = _args.joy.split(",")
		Furo.joy = Vector2(float(j[0]), float(j[1]))
	match _args.get("fai", ""):
		"cammina":
			if Furo.joy == Vector2.ZERO: Furo.joy = Vector2(0.8, -0.6)
		"corri":
			if Furo.joy == Vector2.ZERO: Furo.joy = Vector2(0.8, -0.6)
			Input.action_press("corri")
		"pugno":
			Input.action_press("colpisci")
		"auto":
			_main.teletrasporta(_main.panda.position + Vector2(0, 2.2 * Furo.M))
			_main.gem.sali(_main.panda)
		"guida":
			_main.gem.sali(_main.panda)
			Furo.joy = Vector2(0.3, -1)
		"studio":
			_main.in_studio = true
			_main.teletrasporta(_main.studio.position + _main.studio.ingresso)
		"scendi":  # sale sulla Panda e scende dopo mezzo secondo
			_main.gem.sali(_main.panda)
			get_tree().create_timer(0.5).timeout.connect(_main.gem.scendi)
		"entra":  # davanti alla porta dello studio, preme Azione
			_main.teletrasporta(_main.porta + Vector2.from_angle(_main.STUDIO_PORTA_A) * 1.2 * Furo.M)
			Input.action_press("azione")
		"esci":  # dentro lo studio, cammina verso la porta
			_main.in_studio = true
			_main.teletrasporta(_main.studio.position + _main.studio.ingresso)
			Furo.joy = Vector2(-0.35, 1)
