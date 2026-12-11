extends Control
## Comandi sul telefono come nella web app (head.html + core.js): joystick che nasce dove appoggi il pollice
## nella zona a sinistra (55% della larghezza, dal 30% dell'altezza in giù), raggio 55, e i pulsanti rotondi a destra.
## Le misure sono in pixel CSS: il progetto usa una finestra base alta 412 come il telefono, quindi 1 unità = 1 px CSS.

const M := 55.0  # raggio del joystick (core.js)
var joy_id := -1
var bx := 0.0
var by := 0.0
var kx := 0.0
var ky := 0.0
var touch := false
var _btn_dito := {}  # dito -> nome pulsante
var ins := Vector4.ZERO  # area sicura: sinistra, alto, destra, basso

## pulsanti: nome -> [diametro, destra, basso, colore, colore testo, font]
const BTN := {
	"car": [82, 18, 34, "#f2b632", "#111", 13],
	"hand": [64, 112, 22, "#e9e2d0", "#111", 13],
	"atk": [82, 18, 128, "#e8473b", "#fff", 13],
	"act": [74, 112, 132, "#7be38f", "#111", 11],
	"wpn": [54, 32, 222, "rgba(16,19,24,.74)", "#f6f1e4", 24],
	"radio": [44, 24, 128, "#2a2433", "#f6ead0", 20],
	"radiooff": [44, 76, 128, "#2a2433", "#f6ead0", 18],
}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch = DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	resized.connect(_area_sicura)
	_area_sicura()

func _area_sicura() -> void:
	var sa := DisplayServer.get_display_safe_area()
	var ws := DisplayServer.window_get_size()
	if ws.x <= 0 or sa.size.x <= 0: ins = Vector4.ZERO; return
	var k := size.x / ws.x
	ins = Vector4(maxf(0, sa.position.x) * k, maxf(0, sa.position.y) * k, maxf(0, ws.x - sa.end.x) * k, maxf(0, ws.y - sa.end.y) * k)
	if not DisplayServer.is_touchscreen_available(): ins = Vector4.ZERO

func _centro(nome: String) -> Vector2:
	var b: Array = BTN[nome]
	var d: float = b[0]
	return Vector2(size.x - ins.z - b[1] - d / 2, size.y - ins.w - b[2] - d / 2)

func visibile(nome: String) -> bool:
	if not touch or not G.started or G.dlg_open or G.menu_on(): return false
	return G.btn_visibile(nome)

func _input(e: InputEvent) -> void:
	if not touch: return
	if get_node("../Hud").scrive():  # mentre si scrive il gioco non reagisce
		if joy_id >= 0: joy_id = -1; G.joy_x = 0; G.joy_y = 0; G.joy_mag = 0; queue_redraw()
		return
	if e is InputEventScreenTouch:
		var pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		if e.pressed:
			for nome in BTN:
				if visibile(nome) and pos.distance_to(_centro(nome)) <= BTN[nome][0] / 2.0:
					_btn_dito[e.index] = nome
					G.premi(nome)
					queue_redraw()
					get_viewport().set_input_as_handled()
					return
			# zona del joystick: sinistra 55%, dal 30% dell'altezza in giù
			if G.joy_attivo() and joy_id < 0 and pos.x < size.x * 0.55 and pos.y > size.y * 0.3:
				joy_id = e.index; bx = pos.x; by = pos.y; kx = 0; ky = 0
				G.joy_x = 0; G.joy_y = 0; G.joy_mag = 0
				queue_redraw()
				get_viewport().set_input_as_handled()
		else:
			if _btn_dito.has(e.index):
				G.rilascia(_btn_dito[e.index]); _btn_dito.erase(e.index); queue_redraw()
			if e.index == joy_id:
				joy_id = -1; G.joy_x = 0; G.joy_y = 0; G.joy_mag = 0; queue_redraw()
	elif e is InputEventScreenDrag and e.index == joy_id:
		var pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		var dx := pos.x - bx; var dy := pos.y - by; var l := Vector2(dx, dy).length()
		if l > M: dx *= M / l; dy *= M / l
		G.joy_x = dx / M; G.joy_y = dy / M; G.joy_mag = minf(1, l / M)
		kx = dx; ky = dy
		queue_redraw()
		get_viewport().set_input_as_handled()

func _process(_dt: float) -> void:
	if touch: queue_redraw()

func _draw() -> void:
	if not touch: return
	if joy_id >= 0:
		draw_circle(Vector2(bx, by), 60, Color(1, 1, 1, .07))
		draw_arc(Vector2(bx, by), 59, 0, TAU, 64, Color(1, 1, 1, .35), 2, true)
		draw_circle(Vector2(bx + kx, by + ky + 2), 27, Color(0, 0, 0, .25))
		draw_circle(Vector2(bx + kx, by + ky), 25, Color(242 / 255.0, 182 / 255.0, 50 / 255.0, .85))
	for nome in BTN:
		if not visibile(nome): continue
		var b: Array = BTN[nome]
		var r: float = b[0] / 2.0
		var c := _centro(nome)
		var premuto: bool = nome in _btn_dito.values()
		var off := 2.0 if premuto else 0.0
		var lab: Array = G.btn_testo(nome)  # [testo, colore sfondo, colore testo]
		var bg: Color = Ctx.col(lab[1]) if lab[1] != "" else Ctx.col(b[3])
		var fg: Color = Ctx.col(lab[2]) if lab[2] != "" else Ctx.col(b[4])
		draw_circle(c + Vector2(0, 4), r, Color(0, 0, 0, .45))
		draw_circle(c + Vector2(0, off), r, bg)
		draw_arc(c + Vector2(0, off), r - 1, 0, TAU, 64, Color(1, 1, 1, .4), 2, true)
		if nome == "wpn": draw_arc(c + Vector2(0, off), r - 1, 0, TAU, 64, Ctx.col("#f2b632"), 2, true)
		var f := Furo.font_rubik(800) if nome != "wpn" else Furo.font_rubik(400)
		var fs: int = b[5]
		var t: String = lab[0]
		var righe := t.split("\n")
		var h := f.get_height(fs)
		for i in righe.size():
			var sw := f.get_string_size(righe[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var y := c.y + off + f.get_ascent(fs) - h * righe.size() / 2.0 + i * h
			draw_string(f, Vector2(c.x - sw / 2, y), righe[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, fg)
