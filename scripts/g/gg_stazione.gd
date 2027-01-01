extends "res://scripts/g/gf_interni.gd"
## stazione.js (0.29): la stazione di Ozieri-Chilivani si visita.
## Porta sul lato del piazzale con l'insegna "STAZIONE"; dentro (pianta scritta a mano) biglietteria con due bigliettai, sala d'attesa,
## tabellone, macchinette dei biglietti, bagni, deposito bagagli e l'uscita verso i binari (porta in alto).
## Missione 1: il pacco è nel deposito bagagli; lì si combatte e si prende.
## Recinzione tra piazzale e binari: le macchine passano solo dove una strada carrabile li attraversa; a piedi si scavalca.

const STAZ_PL := {nome = "Stazione di Ozieri-Chilivani", tipo = "stazione", w = 330, h = 210, porta = 165, pavimento = "graniglia", pareti = "#efe6d2", legno = "#5a3d2a",
	contorno = [[0, 0], [185, 0], [185, -13], [215, -13], [215, 0], [330, 0], [330, 210], [0, 210]],  # la tacca in alto (x 185–215) è la porta verso i binari
	muri = [[100, 0, 6, 58], [228, 0, 6, 22], [228, 48, 6, 100], [228, 176, 6, 34], [234, 86, 96, 6], [280, 0, 4, 56]],
	stanze = [["Biglietteria", 8, 0, 100, 52], ["Uomini", 234, 0, 280, 80], ["Donne", 284, 0, 330, 80], ["Deposito bagagli", 234, 92, 330, 204]],
	mobili = [["sportello", 8, 56, 92, 12], ["scrivania", 14, 12, 30, 12, {pc = true}], ["scrivania", 60, 12, 30, 12, {pc = true}],
		["tabellone", 114, 8, 60, 12, {nob = true}], ["orologio", 226, 26, 12, 12, {nob = true}], ["emettitrice", 112, 166, 14, 14], ["emettitrice", 204, 166, 14, 14],
		["panca", 12, 96, 66, 11], ["panca", 12, 128, 66, 11], ["panca", 12, 160, 66, 11], ["panca", 122, 92, 52, 11],
		["pianta", 84, 188, 13, 13], ["pianta", 212, 8, 13, 13], ["cestino", 110, 120, 8, 8],
		["wc", 244, 6, 12, 16], ["lavello", 248, 62, 14, 9], ["wc", 300, 6, 12, 16], ["lavello", 300, 62, 14, 9],
		["scaffale", 312, 98, 12, 102, {merce = "scatole"}], ["valigie", 240, 98, 52, 18], ["scatole", 240, 184, 40, 16]],
	persone = [[30, 44, PI / 2], [74, 44, PI / 2], [24, 108, -PI / 2, 1], [60, 140, -PI / 2, 1], [140, 104, -PI / 2, 1]],
	servizi = [[54, 84], [119, 192]],
	luci = [[54, 28, 44], [165, 40, 60], [165, 130, 70], [50, 140, 60], [257, 40, 40], [307, 40, 40], [282, 150, 56], [200, 190, 40]]}
## il bigliettaio e la macchinetta aprono il viaggio in treno (come il TRENO sul binario)
const STAZ_SVC := [{label = "BIGLIETTERIA", treno = 1, items = [{n = "Biglietto del treno", p = 0, hp = 0}]}, {label = "MACCHINETTA", treno = 1, items = [{n = "Biglietto del treno", p = 0, hp = 0}]}]
const STAZ_CRATE := {x = 268.0, y = 150.0}
var STAZ_N := {}; var STAZ_DOOR := {}; var STAZ_BIN := {}
var pStaz := {}
var STAZ_INT = null
var STAZ_FENCE: Array = []

func dopo_core() -> void:
	super()
	GEN_REQ.stazione = ["sportello", "panca", "tabellone", "emettitrice", "wc"]; GEN_BANCO.append("emettitrice")
	var V: Array = P("staz.porta"); STAZ_N = {x = V[2], y = V[3]}
	STAZ_DOOR = {x = V[0] * PXM, y = V[1] * PXM, a = atan2(V[3], V[2])}; STAZ_BIN = {x = (V[0] - V[2] * 15) * PXM, y = (V[1] - V[3] * 15) * PXM}
	pStaz = {i = 9200 + POIS.size(), c = 4, n = "Stazione", t = "station", custom = "stazione", x = STAZ_DOOR.x - STAZ_N.x * 40, y = STAZ_DOOR.y - STAZ_N.y * 40, door = STAZ_DOOR}; POIS.append(pStaz)
	# insegna "STAZIONE" sopra la porta, sul muro
	DECOR.append({x = STAZ_DOOR.x, y = STAZ_DOOR.y, r = 200, solo2d = true, hi = func(x: Ctx) -> void:
		x.save(); x.translate(STAZ_DOOR.x + STAZ_N.x * 13, STAZ_DOOR.y + STAZ_N.y * 13); x.rotate(STAZ_DOOR.a - PI / 2)
		x.fill_style = "rgba(0,0,0,.35)"; x.fill_rect(-29, -4, 62, 15); x.fill_style = "#1e4f9c"; x.fill_rect(-31, -7, 62, 14); x.stroke_style = "#fff"; x.line_width = 1; x.stroke_rect(-29.5, -5.5, 59, 11)
		x.fill_style = "#fff"; x.font("800 8.5px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_text("STAZIONE", 0, .6); x.restore()})
	# la recinzione dei binari: lungo il binario più vicino al piazzale, 4,5 m verso il piazzale; a pezzi da 8 m,
	# saltando edifici e strade carrabili che attraversano
	var RAIL: Array = P("staz.binario_recinzione")
	for i in range(1, RAIL.size()):
		var ax: float = RAIL[i - 1][0]; var ay: float = RAIL[i - 1][1]; var bx: float = RAIL[i][0]; var by: float = RAIL[i][1]; var L := Vector2(bx - ax, by - ay).length(); var ux := (bx - ax) / L; var uy := (by - ay) / L; var nx := -uy; var ny := ux
		var s := 0.0
		while s < L - .5:
			var e := minf(L, s + 8); var p1 := [ax + ux * s + nx * 4.5, ay + uy * s + ny * 4.5]; var p2 := [ax + ux * e + nx * 4.5, ay + uy * e + ny * 4.5]
			var mx: float = (p1[0] + p2[0]) / 2 * PXM; var my: float = (p1[1] + p2[1]) / 2 * PXM; var road := false
			for k in range(-1, 2):
				if on_drive_road_at(mx + ux * k * 90, my + uy * k * 90): road = true
			if not (road or solid_at(mx, my) or solid_at(p1[0] * PXM, p1[1] * PXM) or solid_at(p2[0] * PXM, p2[1] * PXM)): STAZ_FENCE.append([p1, p2]); car_blk(p1, p2, 14)
			s += 8
	DECOR.append({x = RAIL[2][0] * PXM, y = RAIL[2][1] * PXM, r = 4200, fisso = true, solo2d = true, lo = func(x: Ctx) -> void:
		x.line_cap = 0
		for f in STAZ_FENCE:
			var x1: float = f[0][0] * PXM; var y1: float = f[0][1] * PXM; var x2: float = f[1][0] * PXM; var y2: float = f[1][1] * PXM
			x.stroke_style = "rgba(0,0,0,.28)"; x.line_width = 2.4; x.begin_path(); x.move_to(x1 + 1.5, y1 + 2.5); x.line_to(x2 + 1.5, y2 + 2.5); x.stroke()
			x.stroke_style = "#8a8f96"; x.line_width = 1.6; x.begin_path(); x.move_to(x1, y1); x.line_to(x2, y2); x.stroke(); x.stroke_style = "rgba(255,255,255,.35)"; x.line_width = .5; x.begin_path(); x.move_to(x1, y1 - .6); x.line_to(x2, y2 - .6); x.stroke()
			x.fill_style = "#5a5f66"; var t := 0.0
			while t <= 1.001: x.fill_rect(x1 + (x2 - x1) * t - 1.2, y1 + (y2 - y1) * t - 1.2, 2.4, 2.4); t += .25})

func staz_interior() -> Dictionary:
	if STAZ_INT: return STAZ_INT
	var old := {name = "Stazione", svc = STAZ_SVC, talk = [["narr", "La stazione di Chilivani: il tabellone, le panche di legno e l'odore dei binari. Il deposito bagagli è in fondo a destra."]]}
	gen_start(pStaz, func() -> Dictionary:
		var I := planned_interior(pStaz, old, STAZ_PL); I.name = STAZ_PL.nome; I.staz = 1; _luce_diffusa(I); return I)
	if _solo_avvio: return {}
	STAZ_INT = gen_wait(pStaz); return STAZ_INT
func make_shop_interior(p: Dictionary) -> Dictionary: return staz_interior() if p == pStaz else super(p)
## la porta verso i binari: vetrata nella tacca in alto, con la scritta
func paint_extra(g: Ctx, I: Dictionary) -> void:
	super(g, I)
	if not I.get("staz"): return
	g.fill_style = "rgba(255,244,210,.22)"; g.fill_rect(186, -13, 28, 16); g.stroke_style = "rgba(170,215,235,.95)"; g.line_width = 1.2; g.stroke_rect(187, -12, 26, 4)
	g.fill_style = "rgba(0,0,0,.45)"; g.font("700 6px Rubik, sans-serif"); g.text_align = 1; g.text_baseline = 1; g.fill_text("↑ BINARI", 200, 8)
func use_service(s) -> void:
	if s.get("treno"): open_train(STAZ[0]); return
	super(s)
## missione 1: il pacco è nel deposito bagagli
func m1_arrivato() -> bool: return INT != null and INT == STAZ_INT and player.x > 150
func spawn_fight() -> void:
	foes.clear(); crate = {x = STAZ_CRATE.x, y = STAZ_CRATE.y}
	for q in [[262, 124], [292, 172], [196, 150]]: var p := free_spot_near(q[0], q[1]); foes.append(make_foe(p.x, p.y))
func _m1(n: int) -> void:
	if n == 2: set_objective("Vai alla stazione di Ozieri-Chilivani: il pacco è nel deposito bagagli", {t = "Stazione di Chilivani", x = STAZ_DOOR.x, y = STAZ_DOOR.y}); return
	if n == 3: set_objective("Fai fuori gli scagnozzi nel deposito bagagli", {t = "Deposito bagagli", x = STAZ_CRATE.x, y = STAZ_CRATE.y}); return
	super(n)
func story_respawn() -> Dictionary:
	if (M1_step == 3 or M1_step == 4) and INT: INT = null
	return super()
## uscita sui binari dalla tacca in alto; uscendo a metà combattimento il pacco resta lì
func osp_tick(dt: float) -> void:
	super(dt)
	if (M1_step == 3 or M1_step == 4) and (not INT or INT != STAZ_INT) and foes.size() and not dlg_open: foes.clear(); crate = null; go_step(2)
	if INT == null or INT != STAZ_INT or not STAZ_INT or dlg_open: return
	if player.y < 11 and absf(player.x - 200) < 12: int_return = {x = STAZ_BIN.x, y = STAZ_BIN.y, a = -PI / 2}; exit_interior()
func exit_interior() -> void:
	var was: bool = INT != null and INT == STAZ_INT; super()
	if was and (M1_step == 3 or M1_step == 4): foes.clear(); crate = null; go_step(2)
## dentro: il pacco e gli scagnozzi
func osp_draw_int(x: Ctx, I: Dictionary) -> void:
	super(x, I)
	if I != STAZ_INT: return
	if crate:
		x.save(); x.translate(crate.x, crate.y); x.fill_style = "rgba(0,0,0,.3)"; x.fill_rect(-7, -5, 16, 14); x.fill_style = "#b98a52"; x.fill_rect(-9, -7, 16, 14)
		x.fill_style = "#d8c39a"; x.fill_rect(-9, -1.5, 16, 3); x.stroke_style = "#6d4b25"; x.line_width = 1; x.stroke_rect(-9, -7, 16, 14)
		var r := 13 + 2 * sin(time * 4); x.stroke_style = "rgba(255,74,61,.8)"; x.line_width = 1.2; x.begin_path(); x.arc(-1, 0, r, 0, 6.283); x.stroke(); x.restore()
	o_draw_foes(x)
## mobili nuovi della stazione
func mob_extra(g: Ctx, k: String, w: float, h: float, o: Dictionary) -> bool:
	match k:
		"panca":
			m_box(g, 0, 0, w, h, "#7a5236", 1.5); g.fill_style = "rgba(0,0,0,.22)"; var x := 3.0
			while x < w - 2: g.fill_rect(x, 1.2, .6, h - 2.4); x += 4
			g.fill_style = "#3a3d42"; g.fill_rect(2, h - 1.6, 2, 1.6); g.fill_rect(w - 4, h - 1.6, 2, 1.6)
		"tabellone":
			m_box(g, 0, 0, w, h, "#1d1f24", 1); g.fill_style = "#0c0d10"; g.fill_rect(1.5, 1.5, w - 3, h - 3); g.font("700 2.6px monospace"); g.text_baseline = 2; g.text_align = 0
			var R := [["10:12", "OLBIA", "1"], ["10:40", "SASSARI", "2"], ["11:05", "CAGLIARI", "1"], ["11:30", "OSCHIRI", "3"]]
			for i in R.size(): g.fill_style = "#f2b632"; g.fill_text(R[i][0], 3, 2.2 + i * 2.3); g.fill_style = "#e8e4da"; g.fill_text(R[i][1], 13, 2.2 + i * 2.3); g.fill_style = "#7be38f"; g.fill_text(R[i][2], w - 5, 2.2 + i * 2.3)
		"emettitrice":
			m_box(g, 0, 0, w, h, "#c0392b", 2); g.fill_style = "#e8ecef"; rrc_g(g, 2, 2, w - 4, h * .45, 1); g.fill_style = "rgba(120,200,255,.9)"; g.fill_rect(3, 3, w - 6, h * .3); g.fill_style = "#2b2b2e"; g.fill_rect(w / 2 - 2, h - 4, 4, 1.6)
		"orologio":
			m_disc(g, w / 2, h / 2, w / 2, "#f4f1ea"); g.stroke_style = "#1d1d1f"; g.line_width = .6; g.begin_path(); g.arc(w / 2, h / 2, w / 2 - .6, 0, 6.283); g.stroke()
			g.line_width = .8; g.begin_path(); g.move_to(w / 2, h / 2); g.line_to(w / 2, h / 2 - w * .36); g.move_to(w / 2, h / 2); g.line_to(w / 2 + w * .25, h / 2 + w * .08); g.stroke()
		"valigie":
			var R := Rnd.new(o.get("seed", 31)); var x := 1.0
			while x < w - 6:
				var ww := 6 + R.n() * 3; var c: String = ["#2c5aa0", "#7a1f1f", "#3a3d42", "#7a8a4a", "#c9a574"][int(R.n() * 5)]; m_box(g, x, 1 + R.n() * 3, ww, h - 5, c, 1.2)
				g.fill_style = "rgba(255,255,255,.35)"; g.fill_rect(x + ww / 2 - 1, 1 + R.n(), 2, 1); x += 9
		"cestino": m_disc(g, w / 2, h / 2, w / 2, "#5a5d63"); m_disc(g, w / 2, h / 2, w / 2 - 1.4, "#2b2b2e")
		_: return super(g, k, w, h, o)
	return true
