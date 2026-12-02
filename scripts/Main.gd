extends Node2D
## Ciclo del gioco come frame() della web app: update(dt) se non in pausa, poi render(), minimappa e HUD.

@onready var camera: Camera2D = $Camera
@onready var mondo: Node2D = $Mondo

func _ready() -> void:
	get_viewport().size_changed.connect(_resize)
	G.carica()
	G.attach(mondo)
	_resize()
	G.avvio()

func _resize() -> void:
	var s := get_viewport_rect().size
	G.resize(s.x, s.y)

func _process(delta: float) -> void:
	var dt := minf(0.05, delta)
	var t0 := Time.get_ticks_usec()
	if G.puo_aggiornare(): G.update(dt)
	var t1 := Time.get_ticks_usec()
	G.render()
	var t2 := Time.get_ticks_usec()
	G.prof[0] += t1 - t0; G.prof[1] += t2 - t1; G.prof[2] += 1
	camera.position = Vector2(G.cam_x, G.cam_y)
	camera.zoom = Vector2(G.cam_z, G.cam_z) * G.camera_scala()
	camera.ignore_rotation = false
	camera.rotation = G.camera_rot()
	var stretch := get_tree().root.get_final_transform().get_scale().x
	for z in G.dyn: (G.dyn[z] as Ctx).oversample = stretch * G.cam_z
	if G.xi: G.xi.oversample = stretch * G.cam_z
	$HUD/Hud.x.oversample = stretch
	G.dopo_render(dt)
	G.fine_render()

func _unhandled_input(e: InputEvent) -> void:
	G.tasto(e)
