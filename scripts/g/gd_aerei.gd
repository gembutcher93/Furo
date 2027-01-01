extends "res://scripts/g/gc_oschiri.gd"
## aerei.js (0.26–0.27): l'aviosuperficie di Chilivani (eliporto vecchio poco a ovest dell'ippodromo; in OSM non c'è):
## pista corta, hangarino, un elicottero con le chiavi appese nell'hangarino e due aerei leggeri con l'elica davanti, che si pilotano.
## L'aereo decolla prendendo velocità sulla pista, non sta fermo in aria, atterra solo su piste o strade dritte e lunghe.
## Ai bordi della mappa: "Il resto della Sardegna arriverà nei prossimi capitoli" e l'aereo vira indietro da solo.

const PLV := {rot = 260.0, min = 230.0, max = 720.0, taxi = 120.0}  # px/s: rotazione (decollo), minima in volo, massima, rullaggio
var AVIO := {}
var HGRA := {}
var PLANES: Array[E] = []
var HELI2: E
var HELI2_P := {}
var AVIO_KEY := {}
var PLA: E = null  # l'aereo in uso

func dopo_core() -> void:
	super()
	var V: Array = P("avio.pista"); var cx: float = V[0] * PXM; var cy: float = V[1] * PXM; var L: float = V[2] * PXM; var Wd: float = V[3] * PXM
	# la pista: tra qualche orientamento, quello che non tocca case, strade, acqua e bosco
	var best := {}
	for k in 12:
		var a := -.15 + k * PI / 12; var ux := cos(a); var uy := sin(a); var bad := 0
		var u := -L / 2 - 60
		while u <= L / 2 + 60:
			for v: float in [-Wd, 0.0, Wd]:
				var x := cx + ux * u - uy * v; var y := cy + uy * u + ux * v
				if solid_at(x, y, true) or on_road_at(x, y) or area_at(x, y) == 0 or forest_at(x, y): bad += 1
			u += 40
		if best.is_empty() or bad < best.bad: best = {a = a, bad = bad}
	var a: float = best.a; var ux := cos(a); var uy := sin(a); var nx := -uy; var ny := ux
	AVIO = {cx = cx, cy = cy, a = a, ux = ux, uy = uy, nx = nx, ny = ny, L = L, Wd = Wd, hx = cx + nx * (Wd + 160) + ux * (L / 2 - 260), hy = cy + ny * (Wd + 160) + uy * (L / 2 - 260)}
	HGRA = {x = AVIO.hx, y = AVIO.hy, a = a, hl = 140.0, hw = 95.0}; add_solid(box_poly(HGRA.x, HGRA.y, HGRA.a, HGRA.hl, HGRA.hw))
	LBL.append({t = "Aviosuperficie di Chilivani", x = cx, y = cy - Wd - 90})
	var i := 0
	for cc in [["#e8e4da", "#c4161c"], ["#f2c230", "#1d4fa8"]]:
		var p := p_park(L / 2 - 700 + i * 190, -(Wd + 110)); var Pl := E.new(); Pl.plane = true; Pl.x = p.x; Pl.y = p.y; Pl.a = a + PI; Pl.lv = -1
		Pl.x_ = {i = i, fly = 0, land = 0, thr = 0, run = 0, rot = 0.0, c1 = cc[0], c2 = cc[1], hx = p.x, hy = p.y, ha = a + PI, edgeT = 0.0}; PLANES.append(Pl); i += 1
	# l'elicottero di Chilivani (0.27): si pilota come il moscone del dottore
	HELI2_P = p_park(L / 2 - 1000, -(Wd + 150))
	HELI2 = E.new(); HELI2.heli = true; HELI2.x = HELI2_P.x; HELI2.y = HELI2_P.y; HELI2.a = a; HELI2.lv = -1
	HELI2.x_ = {tAlt = 0.0, rpm = 0.0, rot = 0.0, where = "world", fly = 0, land = 0, hp = 100.0, cps = null, park = func() -> Dictionary: return {x = HELI2_P.x, y = HELI2_P.y, a = AVIO.a}}
	HELIS.append(HELI2)
	AVIO_KEY = {x = HGRA.x - nx * (HGRA.hw + 16) + ux * 60, y = HGRA.y - ny * (HGRA.hw + 16) + uy * 60}  # il gancio verso la pista
	ITEMS.chiavi_avio = {n = "Chiavi dell'elicottero di Chilivani", ic = "🗝️", d = "Erano appese nell'hangarino dell'aviosuperficie. Vai all'elicottero e PILOTA."}
func p_park(u: float, v: float) -> Dictionary: return {x = AVIO.cx + AVIO.ux * u + AVIO.nx * v, y = AVIO.cy + AVIO.uy * u + AVIO.ny * v} if AVIO.has("ux") else {}
func on_runway(x: float, y: float, m := 0.0) -> bool:
	var dx: float = x - AVIO.cx; var dy: float = y - AVIO.cy; var u: float = dx * AVIO.ux + dy * AVIO.uy; var v: float = -dx * AVIO.uy + dy * AVIO.ux
	return absf(u) < AVIO.L / 2 + m and absf(v) < AVIO.Wd / 2 + m

# ------------------------------------------------------------------ pilotare
func plane_board(Pl: E) -> void:
	PLA = Pl; player.in_car = Pl; Pl.x_.fly = 0; Pl.x_.land = 0; Pl.x_.thr = 0; player.x = Pl.x; player.y = Pl.y; sfx("door")
	banner("Aereo giallo" if Pl.x_.i else "Aereo bianco", "DECOLLA per prendere velocità sulla pista", 2400)
func plane_takeoff() -> void:
	var Pl := PLA
	if not Pl or Pl.x_.fly: return
	Pl.x_.thr = 1; Pl.x_.run = 1; sfx("drum"); banner("Motore al massimo", "Tieni dritto sulla pista", 1600)
## atterra solo su pista o su strada dritta e lunga (almeno 250 m davanti, allineata con il muso)
func land_ok(Pl: E) -> String:
	var ca := cos(Pl.a); var sa := sin(Pl.a); var da := absf(ang_diff(Pl.a, AVIO.a))
	if on_runway(Pl.x, Pl.y, 60) and (da < .35 or da > PI - .35): return "pista"
	var d := 0.0
	while d <= 2500:
		if not on_drive_road_at(Pl.x + ca * d, Pl.y + sa * d): return ""
		d += 125
	return "strada"
func plane_land() -> void:
	var Pl := PLA
	if not Pl or not Pl.x_.fly: return
	var k := land_ok(Pl)
	if k == "": banner("Qui non puoi atterrare", "Serve una pista o una strada dritta e lunga, allineata col muso", 2200); sfx("hurt"); return
	Pl.x_.land = 1; banner("Atterraggio" if k == "pista" else "Atterraggio su strada", "Scendi piano, motore al minimo", 1600)
func plane_exit() -> void:
	var Pl := PLA
	if not Pl: return
	if Pl.x_.fly or Pl.sp > 40: banner("Prima fermati", "Atterra e frena", 1400); return
	player.in_car = null; PLA = null; var s := free_spot_near(Pl.x + cos(Pl.a + 1.57) * 60, Pl.y + sin(Pl.a + 1.57) * 60); player.x = s.x; player.y = s.y; sfx("door")
func plane_crash(Pl: E) -> void:
	noise(1.2, .6, 300); sfx("big"); Pl.x_.fly = 0; Pl.x_.land = 0; Pl.alt = 0; Pl.sp = 0; Pl.vx = 0; Pl.vy = 0; Pl.x_.thr = 0
	Pl.x = Pl.x_.hx; Pl.y = Pl.x_.hy; Pl.a = Pl.x_.ha; player.in_car = null; PLA = null; game_over("FATTO FUORI")
func plane_step(dt: float) -> void:
	var Pl := PLA
	if not Pl: return
	var X: Dictionary = Pl.x_
	var jx := (1.0 if kd([KEY_D, KEY_RIGHT]) else 0.0) - (1.0 if kd([KEY_A, KEY_LEFT]) else 0.0); var jy := (1.0 if kd([KEY_S, KEY_DOWN]) else 0.0) - (1.0 if kd([KEY_W, KEY_UP]) else 0.0); var m := Vector2(jx, jy).length()
	if m > 0: jx /= m; jy /= m; m = 1
	if joy_mag > .15: jx = joy_x / joy_mag; jy = joy_y / joy_mag; m = joy_mag
	if giro_cam != 0.0: var gj := giro_comandi(jx, jy); jx = gj.x; jy = gj.y
	var brake := kd([KEY_SPACE]) or hand_btn; X.rot += dt * (8 + Pl.sp * .12)
	if not X.fly:  # a terra: rullaggio come una macchina lenta, oppure la corsa di decollo
		if X.run:
			Pl.sp = minf(PLV.max, Pl.sp + 150 * dt)
			if m > 0: Pl.a += clamp_(ang_diff(atan2(jy, jx), Pl.a), -1, 1) * dt * .6
			if Pl.sp >= PLV.rot:
				if on_runway(Pl.x, Pl.y, 40) or on_drive_road_at(Pl.x, Pl.y): X.fly = 1; X.run = 0; X.land = 0; sfx("pick"); banner("In volo!", "Il joystick dà la direzione, più lo spingi più vai veloce", 2200)
				else: X.run = 0; X.thr = 0; banner("Niente pista", "Il decollo si fa sulla pista", 1600)
		else:
			var tgt: float = PLV.taxi * m if m > 0 else 0.0; Pl.sp += ((0.0 if brake else tgt) - Pl.sp) * minf(1, dt * (3.0 if brake else 1.2))
			if m > 0 and Pl.sp > 8: Pl.a += clamp_(ang_diff(atan2(jy, jx), Pl.a), -1, 1) * dt * 1.6
		var nx := Pl.x + cos(Pl.a) * Pl.sp * dt; var ny := Pl.y + sin(Pl.a) * Pl.sp * dt
		if solid_at(nx + cos(Pl.a) * 30, ny + sin(Pl.a) * 30, true) or water_at(nx, ny):
			if Pl.sp > 150: Pl.sp = 0; plane_crash(Pl); return
			Pl.sp = 0; X.run = 0
		else: Pl.x = nx; Pl.y = ny
		Pl.alt = maxf(0, Pl.alt - dt * .5)
	else:  # in volo: mai sotto la velocità minima; il joystick dà la direzione e la manetta
		var tgt: float = PLV.min if X.land else PLV.min + (PLV.max - PLV.min) * (m if m > 0 else .5); Pl.sp += (tgt - Pl.sp) * minf(1, dt * .7)
		if m > 0 and not X.land: Pl.a += clamp_(ang_diff(atan2(jy, jx), Pl.a), -1, 1) * dt * 1.3
		var mg := 1500.0
		if Pl.x < mg or Pl.y < mg or Pl.x > WX - mg or Pl.y > WY - mg:
			X.edgeT -= dt
			if X.edgeT <= 0: X.edgeT = 6.0; banner("FINE DELLA MAPPA", "Il resto della Sardegna arriverà nei prossimi capitoli", 3000)
			Pl.a += clamp_(ang_diff(atan2(WY / 2 - Pl.y, WX / 2 - Pl.x), Pl.a), -1, 1) * dt * 1.6
		Pl.x = clamp_(Pl.x + cos(Pl.a) * Pl.sp * dt, 200, WX - 200); Pl.y = clamp_(Pl.y + sin(Pl.a) * Pl.sp * dt, 200, WY - 200)
		if X.land:
			Pl.alt -= dt * .16
			if Pl.alt <= 0:
				Pl.alt = 0; X.fly = 0; X.land = 0; X.thr = 0; Pl.sp = minf(Pl.sp, PLV.rot)
				if land_ok(Pl) == "" and not on_runway(Pl.x, Pl.y, 80): plane_crash(Pl); return
				sfx("door"); banner("Atterrato", "Frena e scendi", 1600)
		else: Pl.alt = minf(1, Pl.alt + dt * .3)
	if not X.fly and not X.run and Pl.sp > 0: Pl.sp = maxf(0, Pl.sp - (260.0 if brake else 40.0) * dt)
	Pl.vx = cos(Pl.a) * Pl.sp; Pl.vy = sin(Pl.a) * Pl.sp; player.x = Pl.x; player.y = Pl.y; player.a = Pl.a
func toggle_car() -> void:
	if paused or dlg_open: return
	if player.in_car and player.in_car.plane: plane_exit(); return
	super()
func osp_act() -> bool:
	if player.in_car and player.in_car.plane:
		var Pl: E = player.in_car
		if dlg_open: return true
		if not Pl.x_.fly and not Pl.x_.run: set_act("DECOLLA", plane_takeoff); return true
		if Pl.x_.fly and not Pl.x_.land: set_act("ATTERRA", plane_land); return true
		set_act(""); return true
	if super(): return true
	if INT or player.in_car or dlg_open: return false
	for Pl in PLANES:
		if Vector2(Pl.x - player.x, Pl.y - player.y).length() < 60: set_act("PILOTA", func() -> void: plane_board(Pl)); return true
	# a piedi: PRENDI le chiavi al gancio dell'hangarino, PILOTA vicino all'elicottero
	if not has_item("chiavi_avio") and Vector2(player.x - AVIO_KEY.x, player.y - AVIO_KEY.y).length() < 40:
		set_act("PRENDI", func() -> void: add_item("chiavi_avio"); sfx("pick"); banner("Chiavi dell'elicottero", "Ora vai all'elicottero sulla H e PILOTA", 2200)); return true
	var h := HELI2
	if h.x_.where == "world" and Vector2(player.x - h.x, player.y - h.y).length() < 70:
		set_act("PILOTA", func() -> void:
			if has_item("chiavi_avio"): heli_board_world(h)
			else: sfx("hurt"); banner("Senza chiavi non parte", "Sono appese nell'hangarino lì accanto", 2200)); return true
	return false
## dopo un KO o un arresto l'aereo torna al suo posto
func after_respawn(t: String) -> void:
	for Pl in PLANES:
		if Pl != PLA and (Pl.x_.fly or Pl.x_.run): Pl.x_.fly = 0; Pl.x_.run = 0; Pl.alt = 0; Pl.sp = 0; Pl.x = Pl.x_.hx; Pl.y = Pl.x_.hy; Pl.a = Pl.x_.ha
	super(t)

# ------------------------------------------------------------------ disegno: aereo leggero dall'alto (ala alta, elica davanti, coda a T)
func draw_plane(g: Ctx, x: float, y: float, a: float, s: float, Pl: E, shadow := false) -> void:
	g.save(); g.translate(x, y); g.rotate(a); g.scale(s, s)
	if shadow: g.fill_style = "rgba(0,0,0,.28)"; g.fill_rect(-24, -3.5, 44, 7); g.fill_rect(-4, -30, 12, 60); g.fill_rect(-24, -11, 6, 22); g.restore(); return
	var X: Dictionary = Pl.x_
	g.fill_style = X.c1; g.stroke_style = "#2a2a2a"; g.line_width = .8
	g.begin_path(); g.move_to(22, 0); g.quadratic_curve_to(18, -4.5, 6, -4.5); g.line_to(-20, -1.6); g.line_to(-24, -1.2); g.line_to(-24, 1.2); g.line_to(-20, 1.6); g.line_to(6, 4.5); g.quadratic_curve_to(18, 4.5, 22, 0); g.close_path(); g.fill(); g.stroke()
	g.fill_rect(-25, -11, 6, 22); g.stroke_rect(-25, -11, 6, 22)
	g.fill_style = X.c2; g.fill_rect(-25, -11, 6, 3); g.fill_rect(-25, 8, 6, 3)
	g.fill_style = X.c1; g.begin_path(); g.move_to(9, -31); g.line_to(-3, -31); g.line_to(-4, 31); g.line_to(9, 31); g.close_path(); g.fill(); g.stroke()
	g.fill_style = X.c2; g.fill_rect(-4, -31, 13, 4); g.fill_rect(-4, 27, 13, 4); g.fill_rect(-18, -.8, 30, 1.6)
	g.fill_style = "rgba(150,200,230,.85)"; g.begin_path(); g.ellipse(12, 0, 4, 3.4, 0, 0, 6.283); g.fill()
	g.fill_style = "#333"; g.circle(23, 0, 1.8)
	g.fill_style = Color(30 / 255.0, 30 / 255.0, 30 / 255.0, .22 if Pl.sp > 20 or X.fly or X.run else 0.0); g.begin_path(); g.ellipse(24, 0, 1.2, 10, 0, 0, 6.283); g.fill()
	g.stroke_style = "#1d1d1d"; g.line_width = 1.6; g.line_cap = 1; var e := sin(X.rot) * 9; g.begin_path(); g.move_to(24, -e); g.line_to(24, e); g.stroke()
	g.restore()
var _avio3 := {}
func _hangarino2(x: Ctx) -> void:
	x.save(); x.translate(HGRA.x, HGRA.y); x.rotate(HGRA.a); x.fill_style = "rgba(0,0,0,.3)"; x.fill_rect(-HGRA.hl + 14, -HGRA.hw + 14, HGRA.hl * 2, HGRA.hw * 2)
	x.fill_style = "#9aa1a6"; x.fill_rect(-HGRA.hl, -HGRA.hw, HGRA.hl * 2, HGRA.hw * 2); x.stroke_style = "rgba(0,0,0,.18)"; x.line_width = 2
	var u: float = -HGRA.hl + 12
	while u < HGRA.hl: x.begin_path(); x.move_to(u, -HGRA.hw); x.line_to(u, HGRA.hw); x.stroke(); u += 14
	x.fill_style = "#c4cacf"; x.fill_rect(-HGRA.hl, -4, HGRA.hl * 2, 8); x.fill_style = "#2b2b2b"; x.font("800 22px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_text("AVIO CHILIVANI", 0, -HGRA.hw / 2); x.restore()
func _avio_fermo(x: Ctx) -> void:
	# pista: asfalto, bordi bianchi, mezzeria tratteggiata, numeri di testata
	x.save(); x.translate(AVIO.cx, AVIO.cy); x.rotate(AVIO.a); var L: float = AVIO.L; var Wd: float = AVIO.Wd
	x.fill_style = "#6b6a66"; x.fill_rect(-L / 2, -Wd / 2, L, Wd); x.fill_style = "rgba(0,0,0,.08)"
	var u := -L / 2
	while u < L / 2: x.fill_rect(u, -Wd / 2, 40, Wd); u += 90
	x.fill_style = "#efeee8"; x.fill_rect(-L / 2, -Wd / 2, L, 3); x.fill_rect(-L / 2, Wd / 2 - 3, L, 3)
	u = -L / 2 + 200
	while u < L / 2 - 200: x.fill_rect(u, -1.5, 60, 3); u += 120
	for s: int in [-1, 1]:
		for k in range(-3, 4):
			if k: x.fill_rect(s * (L / 2 - 40) - 6, k * 20 - 4, 12, 8)
		x.save(); x.translate(s * (L / 2 - 110), 0); x.rotate(-PI / 2 if s > 0 else PI / 2)
		x.font("900 46px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_text("27" if s > 0 else "09", 0, 0); x.restore()
	x.restore()
	# hangarino in lamiera
	if not senza_ogg: _hangarino2(x)
	# la H dell'elicottero
	var hp: Dictionary = HELI2_P; x.fill_style = "#7b7d7a"; x.circle(hp.x, hp.y, 70); x.stroke_style = "#f2f2ee"; x.line_width = 4; x.begin_path(); x.arc(hp.x, hp.y, 62, 0, 6.283); x.stroke()
func osp_draw(x: Ctx) -> void:
	super(x)
	if INT or absf(AVIO.cx - cam_x) > 3500 or absf(AVIO.cy - cam_y) > 3500: return
	statico(x, _avio3, Z_MEZZO, _quadro(AVIO.cx, AVIO.cy, AVIO.L / 2 + 200), _avio_fermo)
	# le chiavi appese al gancio, finché non le prendi
	var k: Dictionary = AVIO_KEY; x.fill_style = "#8a8f96"; x.fill_rect(k.x - 6, k.y - 2, 12, 3)
	if not has_item("chiavi_avio"):
		x.fill_style = "#f2c230"; x.circle(k.x, k.y + 5, 3.2); x.stroke_style = Color(242 / 255.0, 194 / 255.0, 48 / 255.0, .4 + .4 * sin(time * 3)); x.line_width = 1.5; x.begin_path(); x.arc(k.x, k.y + 5, 9, 0, 6.283); x.stroke()
	for Pl in PLANES if not vista3d.has_area() else []:  # aerei fermi a terra (quello in volo si disegna sopra a tutto)
		if not (Pl.alt > 0): draw_plane(x, Pl.x + 4, Pl.y + 6, Pl.a, 1.55, Pl, true); draw_plane(x, Pl.x, Pl.y, Pl.a, 1.55, Pl)
func osp_draw_top(x: Ctx) -> void:
	super(x)
	if INT: return
	for Pl in PLANES if not vista3d.has_area() else []:
		if Pl.alt > 0:
			var al := Pl.alt; draw_plane(x, Pl.x + al * 160, Pl.y + al * 220, Pl.a, 1.55 - al * .45, Pl, true); draw_plane(x, Pl.x, Pl.y, Pl.a, 1.55 + al * .7, Pl)
