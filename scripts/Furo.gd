extends Node
## Costanti e comandi condivisi (autoload "Furo").

const M := 40.0                 # pixel per metro (la web app usava 10)
const VERSIONE := "G0 · 0.1"

# velocità a piedi (m/s): la web app aveva un solo passo da 9,5 m/s; qui diventa la corsa
const CAMMINA := 4.5
const CORRE := 9.5

# vettore del joystick virtuale (lo scrive Comandi.gd)
var joy := Vector2.ZERO

func _ready() -> void:
	_tasti({
		"su": [KEY_W, KEY_UP], "giu": [KEY_S, KEY_DOWN], "sinistra": [KEY_A, KEY_LEFT], "destra": [KEY_D, KEY_RIGHT],
		"corri": [KEY_SHIFT], "azione": [KEY_E], "auto": [KEY_F], "colpisci": [KEY_SPACE], "pausa": [KEY_ESCAPE, KEY_P],
	})

func _tasti(mappa: Dictionary) -> void:
	for azione in mappa:
		if not InputMap.has_action(azione):
			InputMap.add_action(azione)
		for k in mappa[azione]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(azione, ev)

## direzione di marcia da tastiera o joystick (lunghezza 0..1)
func direzione() -> Vector2:
	var v := Input.get_vector("sinistra", "destra", "su", "giu")
	return joy if joy.length() > 0.15 else v

## metri (coordinate della web app) -> pixel nel mondo Godot (origine piazza Garibaldi)
func da_web(x_m: float, y_m: float) -> Vector2:
	return Vector2(x_m - 30342.0, y_m - 25262.0) * M
