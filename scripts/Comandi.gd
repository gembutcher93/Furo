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
var _dito_atk := -1  # 0.15.0: il dito che mira, da dove è partito e dov'è
var _da := Vector2.ZERO
var _verso := Vector2.ZERO
var ins := Vector4.ZERO  # area sicura: sinistra, alto, destra, basso

## pulsanti: nome -> [diametro, destra, basso, colore, colore testo, font]
const BTN := {
	"car": [82, 18, 34, "#f2b632", "#111", 13],
	"hand": [64, 112, 22, "#e9e2d0", "#111", 13],
	"atk": [82, 18, 128, "#e8473b", "#fff", 13],
	"act": [74, 112, 132, "#7be38f", "#111", 11],
	"wpn": [54, 32, 222, "rgba(16,19,24,.74)", "#f6f1e4", 24],
	"jump": [64, 112, 22, "#8fc9ea", "#111", 11],
	"ric": [50, 98, 226, "#e9e2d0", "#111", 9],
	"radio": [44, 24, 128, "#2a2433", "#f6ead0", 20],
	"radiooff": [44, 76, 128, "#2a2433", "#f6ead0", 18],
	"t1": [62, 28, 44, "#2c3350", "#fff4dc", 12], "t2": [56, 190, 30, "#2c3350", "#fff4dc", 12], "t3": [56, 192, 98, "#5a2450", "#fff4dc", 12],  # 0.16.0: abilità del torneo (t3 = speciale)
}

## G0.13: disposizione nuova a ventaglio (diametro, destra, basso), stile e grandezza dal tema dell'HUD
const BTN_NUOVA := {
	"car": [66, 26, 112], "hand": [80, 16, 18], "atk": [80, 16, 18], "act": [66, 110, 16],
	"wpn": [50, 106, 98], "jump": [60, 170, 74], "ric": [42, 151, 132], "radio": [44, 108, 100], "radiooff": [44, 158, 96],
	"t1": [56, 28, 110], "t2": [52, 98, 156], "t3": [52, 30, 176],
}
var tema := {}
var SUN := "#f2b632"
func _misure(nome: String) -> Array:
	var b: Array = BTN[nome]
	if int(tema.get("disp", 0)) == 1: b = BTN_NUOVA[nome]
	else:  # 0.13.1: la radio spenta sopra l'altra (toccava AZIONE in elicottero); in orizzontale sopra COLPISCI c'è la minimappa:
		if nome == "radiooff": b = [44, 24, 180]  # l'arma va dov'è la mano (a piedi non c'è)
		elif nome == "wpn" and size.x > size.y: b = [54, 186, 27] if G.c3d and G.c3d.attiva else [54, 117, 27]  # 0.13.4: accanto a SALTA
		elif nome == "ric" and size.x > size.y: b = [50, 190, 92]  # 0.15.0: sopra l'arma
		elif nome == "t2" and size.x > size.y: b = [56, 252, 26]
		elif nome == "t3" and size.x > size.y: b = [56, 250, 94]
	var k: float = Tema.DIM[int(tema.get("dim", 1))][1]
	return [b[0] * k, b[1] * k, b[2] * k]  # 0.13.1: anche le distanze crescono coi pulsanti (prima i grandi si toccavano)
const Tema := preload("res://scripts/Tema.gd")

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
	var b := _misure(nome)
	var d: float = b[0]
	return Vector2(size.x - ins.z - b[1] - d / 2, size.y - ins.w - b[2] - d / 2)

func visibile(nome: String) -> bool:
	if not touch or not G.started or G.dlg_open or G.menu_on() or G.ed_on: return false
	return G.btn_visibile(nome)

func _input(e: InputEvent) -> void:
	if not touch or G.prove.has("prova"): return  # 0.13.7: durante la Prova prestazioni i tocchi non contano
	if get_node("../Hud").scrive():  # mentre si scrive il gioco non reagisce
		if joy_id >= 0: joy_id = -1; G.joy_x = 0; G.joy_y = 0; G.joy_mag = 0; queue_redraw()
		return
	if e is InputEventScreenTouch:
		var pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		if e.pressed:
			for nome in BTN:
				if visibile(nome) and pos.distance_to(_centro(nome)) <= _misure(nome)[0] / 2.0:
					_btn_dito[e.index] = nome
					if nome == "atk" and G.fuoco(G.player): _dito_atk = e.index; _da = pos; G.mira_premi()  # 0.15.0: si spara quando si lascia
					else: G.premi(nome)
					queue_redraw()
					get_viewport().set_input_as_handled()
					return
			# 0.15.1: doppio tocco su una zona libera a destra = camera alle spalle
			if pos.x > size.x * .55 and pos.y > size.y * .3 and not G.paused and not G.big_open:
				var ora := Time.get_ticks_msec()
				if ora - _tocco_t < 320 and pos.distance_to(_tocco_p) < 60 and G.c3d and G.c3d.attiva: G.c3d.rigira(); _tocco_t = 0
				else: _tocco_t = ora; _tocco_p = pos
			# zona del joystick: sinistra 55%, dal 30% dell'altezza in giù
			if G.joy_attivo() and joy_id < 0 and pos.x < size.x * 0.55 and pos.y > size.y * 0.3:
				joy_id = e.index; bx = pos.x; by = pos.y; kx = 0; ky = 0
				G.joy_x = 0; G.joy_y = 0; G.joy_mag = 0
				queue_redraw()
				get_viewport().set_input_as_handled()
		else:
			if _btn_dito.has(e.index):
				if e.index == _dito_atk: _dito_atk = -1; G.mira_lascia()
				G.rilascia(_btn_dito[e.index]); _btn_dito.erase(e.index); queue_redraw()
			if e.index == joy_id:
				joy_id = -1; G.joy_x = 0; G.joy_y = 0; G.joy_mag = 0; queue_redraw()
	elif e is InputEventScreenDrag and e.index == _dito_atk and _dito_atk >= 0:
		var qui: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position; _verso = qui - _da; G.mira_trascina(_verso, qui.distance_to(zona_x()) < 46); queue_redraw(); get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag and e.index == joy_id:
		var pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		var dx := pos.x - bx; var dy := pos.y - by; var l := Vector2(dx, dy).length()
		if l > M: dx *= M / l; dy *= M / l
		G.joy_x = dx / M; G.joy_y = dy / M; G.joy_mag = minf(1, l / M)
		kx = dx; ky = dy
		queue_redraw()
		get_viewport().set_input_as_handled()

var _tocco_t := 0; var _tocco_p := Vector2.ZERO
## la ✕ che annulla la mira: in alto a sinistra di SPARA, fuori dal giro orizzontale del pollice
func zona_x() -> Vector2: return _centro("atk") + (Vector2(-150, -118) if size.x > size.y else Vector2(-6, -214))  # in verticale sopra l'arma: di lato coprirebbe il personaggio
## 0.13.3: si ridisegnano solo quando cambia qualcosa (il tocco chiama queue_redraw da solo); si guarda a fotogrammi alterni
var _firma := 0
func _process(_dt: float) -> void:
	if not touch or Engine.get_process_frames() % 2: return
	var k: Array = [size, ins, tema, SUN, G.mira != null and _dito_atk >= 0]
	for nome in BTN:
		if visibile(nome): k.append(nome); k.append(G.btn_testo(nome))
	var h := hash(k)
	if h != _firma: _firma = h; queue_redraw()

func _draw() -> void:
	if not touch: return
	if G.mira and _dito_atk >= 0:
		var x := zona_x(); var on: bool = G.mira.annulla
		draw_circle(x, 36, Color(.91, .28, .23, .95) if on else Color(.06, .07, .09, .72)); draw_arc(x, 35, 0, TAU, 48, Color(1, 1, 1, .9 if on else .6), 2.5, true)
		for s in [1, -1]: draw_line(x + Vector2(-12, -12 * s), x + Vector2(12, 12 * s), Color.WHITE, 4, true)
	if joy_id >= 0:
		draw_circle(Vector2(bx, by), 60, Color(1, 1, 1, .07))
		draw_arc(Vector2(bx, by), 59, 0, TAU, 64, Color(1, 1, 1, .35), 2, true)
		draw_circle(Vector2(bx + kx, by + ky + 2), 27, Color(0, 0, 0, .25))
		draw_circle(Vector2(bx + kx, by + ky), 25, Color(242 / 255.0, 182 / 255.0, 50 / 255.0, .85))
	var st := int(tema.get("stile", 0))
	for nome in BTN:
		if not visibile(nome): continue
		var b: Array = BTN[nome]
		var r: float = _misure(nome)[0] / 2.0
		var kf: float = r * 2.0 / b[0]
		var c := _centro(nome)
		var premuto: bool = nome in _btn_dito.values()
		var off := 2.0 if premuto else 0.0
		var lab: Array = G.btn_testo(nome)  # [testo, colore sfondo, colore testo]
		var bg: Color = Ctx.col(lab[1]) if lab[1] != "" else Ctx.col(b[3])
		var fg: Color = Ctx.col(lab[2]) if lab[2] != "" else Ctx.col(b[4])
		var co := c + Vector2(0, off)
		match st:
			1:  # Stemma: medaglia con l'anello d'accento
				draw_circle(c + Vector2(0, 5), r + 2, Color(0, 0, 0, .55)); draw_circle(co, r + 2, Color.BLACK)
				draw_circle(co, r, bg.darkened(0.25)); draw_circle(co - Vector2(0, r * 0.12), r * 0.82, bg)
				draw_arc(co, r - 1.5, 0, TAU, 64, Ctx.col(SUN), 3, true)
				fg = Ctx.col("#fff8e6") if bg.get_luminance() < 0.6 else Ctx.col("#1a1408")
			2:  # Cartolina: colore pieno, bordo marrone e ombra piena
				draw_circle(c + Vector2(3, 4), r, Ctx.col("rgba(43,29,18,.8)")); draw_circle(co, r, bg)
				draw_arc(co, r - 1.5, 0, TAU, 64, Ctx.col("#2b1d12"), 3, true)
				draw_arc(co, r - 5, PI * 1.1, PI * 1.6, 16, Color(1, 1, 1, .35), 2.5, true)
			3:  # Vetro scuro: scuro trasparente con l'anello del colore
				draw_circle(co, r, Color(0.08, 0.07, 0.1, 0.55)); draw_arc(co, r - 1, 0, TAU, 64, bg, 2, true)
				fg = Color(1, 1, 1) if nome != "wpn" else fg
			_:
				draw_circle(c + Vector2(0, 4), r, Color(0, 0, 0, .45))
				draw_circle(co, r, bg)
				draw_arc(co, r - 1, 0, TAU, 64, Color(1, 1, 1, .4), 2, true)
		if nome == "wpn": draw_arc(co, r - 1, 0, TAU, 64, Ctx.col(SUN), 2, true)
		var f := Furo.font_rubik(800) if nome != "wpn" else Furo.font_rubik(400)
		var fs: int = roundi(b[5] * kf)
		var t: String = lab[0]; fs = mini(fs, int(fs * r * 1.8 / maxf(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, 1)))  # 0.17.0: una parola lunga (PALLONETTO) sta dentro
		if nome in ["t1", "t2", "t3"]:  # icona, e sopra il velo che si ritira mentre si ricarica
			var la := r * 1.35; var pronto: bool = lab[3] <= 0
			draw_texture_rect(_coltello(t), Rect2(co - Vector2(la, la) / 2, Vector2(la, la)), false, Color.WHITE if pronto else Color(1, 1, 1, .35))
			if pronto: draw_arc(co, r - 2, 0, TAU, 48, Ctx.col("#ff3d7f" if nome == "t3" else SUN), 3, true)
			else:
				draw_arc(co, r - 2.5, -PI / 2, -PI / 2 + TAU * (1 - lab[3]), 48, Color(1, 1, 1, .85), 4, true)
				var fq := roundi(17 * kf); var sq := f.get_string_size(str(lab[4]), HORIZONTAL_ALIGNMENT_LEFT, -1, fq); draw_string(f, Vector2(co.x - sq.x / 2, co.y - sq.y / 2 + f.get_ascent(fq)), str(lab[4]), HORIZONTAL_ALIGNMENT_LEFT, -1, fq, Color.WHITE)
			continue
		if nome == "wpn" and t in G.DISEGNATE:  # G0.13: lo stesso disegno della ruota delle armi
			var tx := _coltello(t)
			var lato := r * 1.25
			draw_texture_rect(tx, Rect2(co - Vector2(lato, lato) / 2, Vector2(lato, lato)), false)
			if lab.size() > 3:  # colpi nell'arma · scorta
				var fm := Furo.font_rubik(800); var fz := roundi(12 * kf); var sm := fm.get_string_size(lab[3], HORIZONTAL_ALIGNMENT_LEFT, -1, fz)
				draw_rect(Rect2(co.x - sm.x / 2 - 6, co.y + r - sm.y * .6, sm.x + 12, sm.y), Color(.06, .07, .09, .92)); draw_string(fm, Vector2(co.x - sm.x / 2, co.y + r - sm.y * .6 + fm.get_ascent(fz)), lab[3], HORIZONTAL_ALIGNMENT_LEFT, -1, fz, Ctx.col(SUN))
			continue
		if bool(tema.get("icone", false)) and _icona(nome, t, co - Vector2(0, r * 0.18), r * 0.36, bg if st == 3 else fg):
			fs = roundi(minf(fs, 10) * kf); f = Furo.font_rubik(800)
			var sw0 := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			if sw0 > r * 1.7: fs = maxi(7, roundi(fs * r * 1.7 / sw0))
			sw0 = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(f, Vector2(co.x - sw0 / 2, co.y + r * 0.42 + f.get_ascent(fs) / 2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, fg)
			continue
		var righe := t.split("\n")
		if st != 0 or nome == "jump":  # G0.13: negli stili nuovi la scritta sta sempre dentro il cerchio
			var lw := 0.0
			for rg in righe: lw = maxf(lw, f.get_string_size(rg, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
			if lw > r * 1.7: fs = maxi(7, floori(fs * r * 1.7 / lw))
		var h := f.get_height(fs)
		for i in righe.size():
			var sw := f.get_string_size(righe[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var y := c.y + off + f.get_ascent(fs) - h * righe.size() / 2.0 + i * h
			draw_string(f, Vector2(c.x - sw / 2, y), righe[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, fg)

## G0.13: leppa e resolza dipinte una volta con G.paint_knife in una tela (come Hud._icona nella ruota)
var _coltelli := {}
func _coltello(k: String) -> Texture2D:
	if not _coltelli.has(k):
		var tl := Tela.nuova(self, 96, 96)
		tl.dipingi(func(x: Ctx) -> void:
			x.translate(48, 48); if not G.ABIL.has(k): x.rotate(-PI / 4)
			x.scale(64 / 22.0 * 1.6, 64 / 22.0 * 1.6); x.translate(-1.6 if k == "leppa" else -.4, 0); G.paint_knife(x, k))  # anche le armi nuove
		_coltelli[k] = tl
	return (_coltelli[k] as Tela).get_texture()
## icone semplici disegnate a linee (pulsanti con icone, G0.13): true se il pulsante ne ha una
func _icona(nome: String, t: String, c: Vector2, s: float, col: Color) -> bool:
	var w := maxf(2.0, s * 0.22)
	var P := func(pts: Array) -> void:
		var v := PackedVector2Array()
		for q in pts: v.append(c + Vector2(q[0], q[1]) * s)
		draw_polyline(v, col, w, true)
	match nome:
		"atk":  # pugno: quattro dita piegate e il pollice davanti
			for i in 4: draw_arc(c + Vector2(-0.6 + i * 0.4, -0.35) * s, s * 0.2, PI, TAU, 8, col, w, true)
			P.call([[-0.8, -0.35], [-0.8, 0.45], [-0.45, 0.85], [0.55, 0.85], [0.8, 0.45], [0.8, -0.35]])
			P.call([[-0.8, 0.15], [0.15, 0.15], [0.35, -0.05]])
		"car":
			if t == "ENTRA":  # porta
				P.call([[-0.55, 0.9], [-0.55, -0.9], [0.55, -0.9], [0.55, 0.9]]); draw_circle(c + Vector2(0.3, 0.05) * s, w * 0.7, col)
			elif t in ["SALI", "SCENDI"]:  # auto
				P.call([[-0.95, 0.35], [-0.95, -0.05], [-0.6, -0.6], [0.6, -0.6], [0.95, -0.05], [0.95, 0.35], [-0.95, 0.35]])
				draw_circle(c + Vector2(-0.55, 0.5) * s, s * 0.2, col); draw_circle(c + Vector2(0.55, 0.5) * s, s * 0.2, col)
			else: return false
		"jump":
			P.call([[-0.95, 0.85], [0.95, 0.85]])  # terra
			if t == "SALTA": P.call([[0, 0.45], [0, -0.85]]); P.call([[-0.5, -0.35], [0, -0.85], [0.5, -0.35]])
			else:  # muretto (alto se ci si arrampica) e la freccia che lo passa
				var hm := 0.15 if t == "SCAVALCA" else -0.35
				P.call([[-0.1, 0.85], [-0.1, hm], [0.35, hm], [0.35, 0.85]]); P.call([[-0.85, 0.5], [-0.6, hm - 0.35], [0.1, hm - 0.55], [0.8, hm - 0.2]]); P.call([[0.45, hm - 0.5], [0.8, hm - 0.2], [0.85, hm - 0.65]])
		"hand":  # freno: cerchio con la barra
			draw_arc(c, s * 0.8, 0, TAU, 32, col, w, true); P.call([[-0.4, 0], [0.4, 0]])
		"act":  # mano aperta
			P.call([[-0.7, 0.0], [-0.7, 0.5], [-0.2, 0.9], [0.5, 0.9], [0.75, 0.2], [0.75, -0.6]])
			for i in 3: P.call([[-0.5 + i * 0.4, 0.1], [-0.5 + i * 0.4, -0.85]])
		_: return false
	return true
