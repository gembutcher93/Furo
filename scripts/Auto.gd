class_name Auto
extends CharacterBody2D
## Auto vista dall'alto, fisica della web app (core.js stepCar2) portata in m/s:
## accelerazione, freno, sterzo che cala con la velocità, derapata leggera, freno a mano su "corri".
## rotation = direzione di marcia (0 = destra); lo sprite del pacchetto guarda in alto.

@export var modello := "panda-4x4"
@export var lunghezza := 3.38
@export var larghezza := 1.49

const ACC := 44.0        # m/s²   (web 440 px/s² a 10 px/m)
const VMAX := 37.0       # m/s    (web 370 px/s, ~133 km/h)
const FRENO := 90.0
const RETRO := 26.0
const LIMITE_RETRO := 13.0

var guidata := false
var _ombra: Polygon2D
var vel := 0.0  # velocità in avanti, m/s (per camera e HUD)

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var c := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(lunghezza, larghezza) * Furo.M
	c.shape = sh
	add_child(c)
	var ombra := Polygon2D.new()
	_ombra = ombra  # ombra in basso a destra, luce da in alto a sinistra
	var hl := lunghezza / 2 * Furo.M
	var hw := larghezza / 2 * Furo.M
	ombra.polygon = PackedVector2Array([Vector2(-hl, -hw), Vector2(hl, -hw), Vector2(hl, hw), Vector2(-hl, hw)])
	ombra.color = Color(0, 0, 0, 0.3)
	ombra.z_index = -1
	add_child(ombra)
	var sp := Sprite2D.new()
	sp.texture = load("res://assets/oggetti/%s.png" % modello)
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/oggetti/oggetti.json"))
	var s: float = Furo.M / float(info.px_per_metro)
	sp.scale = Vector2(s, s)
	sp.rotation = PI / 2
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(sp)
	z_index = 2
	set_process(false)

func _physics_process(dt: float) -> void:
	# l'ombra resta in basso a destra qualunque sia la rotazione
	_ombra.position = (Vector2(0.12, 0.16) * Furo.M).rotated(-rotation)
	var th := 0.0
	var sterzo := 0.0
	var mano := false
	if guidata:
		var d := Furo.direzione()
		th = -d.y
		sterzo = d.x
		mano = Input.is_action_pressed("corri")
	var f := Vector2.from_angle(rotation)
	var v := velocity / Furo.M
	var fs := v.dot(f)
	var lat := v - f * fs
	if th > 0:
		fs += (FRENO if fs < -0.5 else ACC) * th * dt
	elif th < 0:
		fs += (-FRENO if fs > 0.5 else -RETRO) * -th * dt
	else:
		fs -= fs * 1.2 * dt
	fs -= fs * 0.25 * dt
	if mano:
		fs -= fs * 1.5 * dt
	if not guidata:  # parcheggiata: freno a mano tirato
		fs *= exp(-8 * dt)
		lat *= exp(-8 * dt)
	fs = clampf(fs, -LIMITE_RETRO, VMAX)
	# sterzo: serve un po' di velocità, e più vai forte meno stringi
	var sf := minf(1.0, absf(fs) / 11.0) * signf(fs) * (1.0 - 0.45 * clampf(absf(fs) / VMAX, 0, 1))
	rotation += sterzo * (3.6 if mano else 2.7) * sf * dt
	f = Vector2.from_angle(rotation)
	lat *= exp(-(1.6 if mano else 6.0) * dt)  # derapata: la velocità laterale si spegne piano
	velocity = (f * fs + lat) * Furo.M
	var prima := velocity
	move_and_slide()
	if get_slide_collision_count() > 0:  # botta contro un muro: perde velocità
		velocity = velocity.lerp(Vector2.ZERO, 0.35) if velocity.length() < prima.length() * 0.9 else velocity
	vel = velocity.dot(f) / Furo.M
