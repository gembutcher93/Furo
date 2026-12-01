extends Node2D
## Scena principale: mappa, Gem, la Panda, lo studio, camera, HUD e pausa.

const STUDIO_PORTA_WEB := Vector2(30483, 25373)  # portone doppio dello studio (story.js STUDIO_DOOR), metri
const STUDIO_PORTA_A := 0.217                      # normale del muro verso il vicolo
const PANDA_WEB := Vector2(30303.8, 25210.1)       # posto auto lungo i portici di piazza Garibaldi (shops.js)
const PANDA_A := 1.073
const PARTENZA_WEB := Vector2(30312.0, 25216.0)
const STUDIO_ORIGINE := Vector2(0, -1_200_000)     # lo studio sta fuori mappa, 30 km a nord

@onready var mappa: Node2D = $Mappa
@onready var camera: Camera2D = $Camera
@onready var dissolvenza: ColorRect = $HUD/Dissolvenza
@onready var menu: Control = $HUD/MenuPausa
@onready var info: Label = $HUD/Margine/Info
@onready var suggerimento: Label = $HUD/Margine/Suggerimento

var gem: Giocatore
var panda: Auto
var studio: Studio
var porta: Vector2
var in_studio := false
var _passaggio := false
var zoom_fisso := 0.0  # se > 0 la camera non cambia zoom (DebugShot)

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(136 / 255.0, 158 / 255.0, 80 / 255.0))
	$HUD/Margine/Versione.text = "FURO " + Furo.VERSIONE
	porta = Furo.da_web(STUDIO_PORTA_WEB.x, STUDIO_PORTA_WEB.y)
	panda = Auto.new()
	panda.position = Furo.da_web(PANDA_WEB.x, PANDA_WEB.y)
	panda.rotation = PANDA_A
	panda.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(panda)
	gem = Giocatore.new()
	gem.position = Furo.da_web(PARTENZA_WEB.x, PARTENZA_WEB.y)
	gem.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(gem)
	studio = Studio.new()
	studio.position = STUDIO_ORIGINE
	add_child(studio)
	var segno := Node2D.new()  # porta dello studio sulla mappa
	segno.position = porta
	segno.rotation = STUDIO_PORTA_A
	segno.z_index = 6
	segno.draw.connect(func():
		segno.draw_rect(Rect2(-0.25 * Furo.M, -1.1 * Furo.M, 0.35 * Furo.M, 2.2 * Furo.M), Color("#4a3424"))
		segno.draw_line(Vector2(-0.1, -1.1) * Furo.M, Vector2(-0.1, 1.1) * Furo.M, Color("#c9a26a"), 2)
		segno.draw_line(Vector2(-0.25, 0) * Furo.M, Vector2(0.1, 0) * Furo.M, Color("#c9a26a"), 2))
	add_child(segno)
	mappa.segui = gem
	mappa.carica_intorno(gem.position)
	camera.position = gem.position
	camera.reset_smoothing()
	camera.zoom = Vector2(0.62, 0.62)
	$HUD/Margine/Pausa.pressed.connect(pausa.bind(true))
	$HUD/MenuPausa/Box/Riprendi.pressed.connect(pausa.bind(false))
	$HUD/MenuPausa/Box/Esci.pressed.connect(get_tree().quit)
	get_viewport().size_changed.connect(_area_sicura)
	_area_sicura()

## margini della zona sicura del telefono (notch, bordi curvi), convertiti nelle coordinate della viewport
func _area_sicura() -> void:
	var sicura := DisplayServer.get_display_safe_area()
	var schermo := DisplayServer.screen_get_size()
	var k := get_viewport().get_visible_rect().size / Vector2(maxi(schermo.x, 1), maxi(schermo.y, 1))
	if OS.has_feature("pc"):
		sicura = Rect2i(Vector2i.ZERO, schermo)
	var m: MarginContainer = $HUD/Margine
	m.add_theme_constant_override("margin_left", 24 + int(sicura.position.x * k.x))
	m.add_theme_constant_override("margin_top", 16 + int(sicura.position.y * k.y))
	m.add_theme_constant_override("margin_right", 24 + int((schermo.x - sicura.end.x) * k.x))
	m.add_theme_constant_override("margin_bottom", 16 + int((schermo.y - sicura.end.y) * k.y))

func _process(dt: float) -> void:
	if Input.is_action_just_pressed("pausa"):
		pausa(not get_tree().paused)
	if get_tree().paused:
		return
	_camera(dt)
	info.text = "%d fps · %d draw call" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
	if _passaggio:
		return
	suggerimento.text = ""
	if in_studio:
		if studio.fuori(gem.position - studio.position):
			_esci_studio()
		return
	if gem.auto:
		if Input.is_action_just_pressed("auto"):
			gem.scendi()
		return
	var vicino_auto := gem.position.distance_to(panda.position) < 3.0 * Furo.M
	var vicino_porta := gem.position.distance_to(porta) < 2.0 * Furo.M
	if vicino_auto:
		suggerimento.text = "Auto: sali sulla Panda"
		if Input.is_action_just_pressed("auto"):
			gem.sali(panda)
	elif vicino_porta:
		suggerimento.text = "Azione: entra nello studio"
		if Input.is_action_just_pressed("azione"):
			_entra_studio()

## camera: segue con anticipo nella direzione di marcia, si allontana quando vai veloce
func _camera(dt: float) -> void:
	var bersaglio: CharacterBody2D = gem
	if gem.auto:
		bersaglio = gem.auto
	var v: Vector2 = bersaglio.velocity
	var anticipo := v * (0.45 if gem.auto else 0.3)
	camera.position = camera.position.lerp(bersaglio.global_position + anticipo.limit_length(8 * Furo.M), 1.0 - exp(-4.0 * dt))
	var z := 1.0 if in_studio else 0.62
	if gem.auto:
		z = lerpf(0.55, 0.36, clampf(absf(gem.auto.vel) / Auto.VMAX, 0, 1))
	if zoom_fisso > 0:
		z = zoom_fisso
	camera.zoom = camera.zoom.lerp(Vector2(z, z), 1.0 - exp(-1.5 * dt))

func pausa(si: bool) -> void:
	get_tree().paused = si
	menu.visible = si

func _passa(a: Callable) -> void:
	_passaggio = true
	var t := create_tween()
	t.tween_property(dissolvenza, "color:a", 1.0, 0.3)
	t.tween_callback(a)
	t.tween_property(dissolvenza, "color:a", 0.0, 0.3)
	t.tween_callback(func(): _passaggio = false)

func _entra_studio() -> void:
	_passa(func():
		in_studio = true
		teletrasporta(studio.position + studio.ingresso)
		gem.corpo.direzione = -PI / 2)

func _esci_studio() -> void:
	_passa(func():
		in_studio = false
		teletrasporta(porta + Vector2.from_angle(STUDIO_PORTA_A) * 1.5 * Furo.M)
		gem.corpo.direzione = STUDIO_PORTA_A)

func teletrasporta(p: Vector2) -> void:
	gem.position = p
	camera.position = p
	camera.reset_smoothing()
	camera.zoom = Vector2(0.62, 0.62)
	mappa.carica_intorno(p)
