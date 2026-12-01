extends Control
## Comandi sul telefono: joystick a sinistra (nasce dove appoggi il dito), quattro pulsanti a destra.
## Multitocco gestito a mano: i Button di Godot ricevono solo il primo dito.

const PULSANTI := [  # [azione, testo, posizione dall'angolo in basso a destra, in unità del raggio]
	["colpisci", "Colpisci", Vector2(-1.3, -1.3)],
	["corri", "Corri", Vector2(-3.6, -1.0)],
	["auto", "Auto", Vector2(-1.0, -3.6)],
	["azione", "Azione", Vector2(-3.3, -3.4)],
]
const R_JOY := 140.0

var raggio := 70.0
var _joy_dito := -1
var _joy_centro := Vector2.ZERO
var _joy_punta := Vector2.ZERO
var _dita := {}  # indice dito -> azione premuta

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()
	resized.connect(queue_redraw)

func _centro(p: Array) -> Vector2:
	return size + p[2] * raggio * 1.15

func _input(e: InputEvent) -> void:
	if not visible or get_tree().paused:
		return
	if e is InputEventScreenTouch:
		var pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		if e.pressed:
			for p in PULSANTI:
				if pos.distance_to(_centro(p)) < raggio:
					_dita[e.index] = p[0]
					Input.action_press(p[0])
					queue_redraw()
					return
			if pos.x < size.x * 0.5 and _joy_dito < 0:
				_joy_dito = e.index
				_joy_centro = pos
				_joy_punta = pos
				queue_redraw()
		else:
			if _dita.has(e.index):
				Input.action_release(_dita[e.index])
				_dita.erase(e.index)
			if e.index == _joy_dito:
				_joy_dito = -1
				Furo.joy = Vector2.ZERO
			queue_redraw()
	elif e is InputEventScreenDrag and e.index == _joy_dito:
		var pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		_joy_punta = _joy_centro + (pos - _joy_centro).limit_length(R_JOY)
		Furo.joy = (_joy_punta - _joy_centro) / R_JOY
		queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	for p in PULSANTI:
		var c := _centro(p)
		var premuto: bool = p[0] in _dita.values()
		draw_circle(c, raggio, Color(0.1, 0.08, 0.06, 0.55 if premuto else 0.35))
		draw_arc(c, raggio, 0, TAU, 48, Color(0.95, 0.71, 0.2, 0.8), 3, true)
		draw_string(font, c + Vector2(-raggio, 8), p[1], HORIZONTAL_ALIGNMENT_CENTER, raggio * 2, 24, Color.WHITE)
	if _joy_dito >= 0:
		draw_circle(_joy_centro, R_JOY, Color(0, 0, 0, 0.25))
		draw_arc(_joy_centro, R_JOY, 0, TAU, 64, Color(1, 1, 1, 0.4), 3, true)
		draw_circle(_joy_punta, 55, Color(0.95, 0.71, 0.2, 0.7))
	else:
		var c := Vector2(R_JOY + 40, size.y - R_JOY - 40)  # dove appoggiare il pollice
		draw_arc(c, R_JOY, 0, TAU, 64, Color(1, 1, 1, 0.25), 3, true)
