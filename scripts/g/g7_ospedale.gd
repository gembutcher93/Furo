extends "res://scripts/g/g6_mappa.gd"
## ospedale.js della web app: ospedale Antonio Segni (sbarra con Rai, quattro piani con ascensore e scale, tetto con eliporto,
## laboratorio del dottor Manunta), pronto soccorso, commissariato, missioni di Rai, "Su moscone" (elicottero) e
## "Origas longas" con Alessia da Supio (barre, sbronza, minigioco delle parole). Battute da data/battute.json.
## Rai, il dottore e Alessia sono persone vere: solo in positivo.

var BT: Dictionary
const LS_OSP := "furo_ospedale"
var OSP := {}
func fill(t: String) -> String: return t.replace("{nome}", player.name if player.name != "" else "amico")
func Mm(x: float, y: float) -> Dictionary: return {x = x * PXM, y = y * PXM}
func wall_door(x: float, y: float, dx: float, dy: float) -> Dictionary:
	x *= PXM; y *= PXM
	var s := 0.0
	while s < 400:
		if solid_at(x + dx * (s + 3), y + dy * (s + 3), true): return {x = x + dx * s, y = y + dy * s, a = atan2(-dy, -dx)}
		s += 2
	return {x = x, y = y, a = atan2(-dy, -dx)}

var SB := {x = 30481 * PXM, y = 25743.2 * PXM, a = PI / 2, len = 46.0, open = 0.0}
var GABBIOTTO := {x = 30477.6 * PXM, y = 25740.3 * PXM, a = -.08, hl = 13.0, hw = 10.0}
var RAI_POS := {x = 30482.6 * PXM, y = 25741.2 * PXM}
var OSP_DOOR: Dictionary
var PS_DOOR: Dictionary
var POL_DOOR: Dictionary
var PAD: Dictionary
var PS_CANC: Array = []
## le chiavi del moscone: appese al gancio dietro la porta del laboratorio (0.25)
const KEYHOOK := {x = 132.0, y = 170.0}
var RAI_LOOK := {sex = "m", skin = 1, hs = "pelato", hairHex = "#cf6a2a", beard = "corta", glasses = "oro", badge = 1, shirtHex = "#1c2c4a", top = "maglietta", pantsHex = "#141a26", width = 1, h = 1}
var MAN_LOOK := {sex = "m", skin = 1, hs = "pelato", sides = 1, hairHex = "#c9c9c4", beard = "corta", glasses = "fronte", top = "cappotto", shirtHex = "#f1f1ec", scrub = "#3f9a73", pantsHex = "#3f9a73", width = 1.05, h = 1}
var ALE_LOOK := {sex = "f", skin = 1, hs = "ricci", hairHex = "#1b1411", cap = "lana", capHex = "#26262c", glasses = "tondi", top = "felpa", shirtHex = "#121212", pantsHex = "#1e1e22", width = 1, h = .97}
func draw_gabbiotto(x: Ctx, g: Dictionary) -> void:
	x.save(); x.translate(g.x, g.y); x.rotate(g.a); x.fill_style = "rgba(0,0,0,.28)"; x.fill_rect(-g.hl + 4, -g.hw + 5, 2 * g.hl, 2 * g.hw)
	x.fill_style = "#e9e6dc"; x.fill_rect(-g.hl, -g.hw, 2 * g.hl, 2 * g.hw); x.fill_style = "#d2cec2"
	var u: float = -g.hl + 3
	while u < g.hl: x.fill_rect(u, -g.hw, 1, 2 * g.hw); u += 5
	x.stroke_style = "#8a8f96"; x.line_width = 1; x.stroke_rect(-g.hl, -g.hw, 2 * g.hl, 2 * g.hw); x.fill_style = "rgba(150,200,230,.8)"; x.fill_rect(g.hl - 1.5, -6, 2, 12); x.fill_style = "#fff"; x.fill_rect(g.hl - 1.5, -.5, 2, 1)
	x.fill_style = "#1b2a44"; x.font("800 3.4px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_text("VIGILANZA", 0, 0); x.restore()
func nurse() -> Dictionary:
	var L := random_look(pick(HAIR), "#86bfe0"); L.top = "maglietta"; L.pantsHex = "#86bfe0"; L.glasses = 0; return L

const HW := 240.0
const HH := 290.0
const LIFT_F := {x = 212.0, y = 44.0}
const STAIR_SP := [62, 46]
var H0: Dictionary
var H1: Dictionary
var H2: Dictionary
var H3: Dictionary
var HOSP: Array = []
var ROOF: Dictionary
var LAB: Dictionary
var PSI: Dictionary
var POLI: Dictionary
var MANUNTA: Dictionary
var ALESSIA: Dictionary
func Sx(I: Dictionary, r: Array, k: String, l = null, o := {}) -> void:
	var s := {r = r, k = k}
	if l: s.l = l
	s.merge(o); I.solids.append(s)
func look_seat(x: float, y: float, a: float, L = null) -> Dictionary:
	return {x = x, y = y, a = a, look = L if L else random_look(pick(HAIR), pick(SHIRTS)), seated = true, walk = 0.0}
func walker(route: Array, L: Dictionary) -> Dictionary:
	return {x = float(route[0][0]), y = float(route[0][1]), a = 0.0, look = L, route = route, ri = 1, walk = 0.0, wait = 0.0, path = []}
func hosp_floor(k: int, name: String, rooms: Array, col := "#e3e6e4") -> Dictionary:
	var I := {id = "osp" + str(k), osp = 1, act = 1, floorN = k, name = name, w = HW, h = HH, floors = [{r = [0, 0, HW, HH], c = col, tile = 12}, {r = [0, 0, HW, 60], c = "#d3d8d6", tile = 10}, {r = [94, 60, 52, HH - 60], c = "#cfd6d6", tile = 8}],
		walls = [], solids = [], chairs = [], npcs = [], svc = [], stairs = [], signs = [], steps = [], door = {x = 0.0, w = 0.0}, spawn = [120, 70]}
	Sx(I, [190, 4, 46, 28], "ascensore", "Ascensore", {open = 0.0})
	var rows := [[66, 136], [142, 212], [218, HH]]
	for side in [0, 1]:
		var x0 := 152.0 if side else 0.0; var wx := 146.0 if side else 88.0
		I.walls.append([x0, 60, 88, 6])
		var y := 60.0
		for j in 3:
			var a: float = rows[j][0]; var b: float = rows[j][1]; var cy := (a + b) / 2; var R = rooms[side * 3 + j]
			if R and R.k == "studio": continue
			I.walls.append([wx, y, 6, cy - 13 - y]); y = cy + 13
			if b < HH: I.walls.append([x0, b, 88, 6])
		I.walls.append([wx, y, 6, HH - y])
		for j in 3:
			var R = rooms[side * 3 + j]
			if R: room(I, R, x0 + (6.0 if side else 0.0), rows[j][0] + 6, 82, rows[j][1] - rows[j][0] - 8, side)
	return I
func room(I: Dictionary, R: Dictionary, x: float, y: float, w: float, h: float, side: int) -> void:
	var lab: String = R.get("l", ""); var cx := x + w / 2
	match R.k:
		"degenza":
			for yy in [y + 6, y + h - 26]: Sx(I, [x + w - 46 if side else x + 4, yy, 42, 20], "letto")
			if R.get("paz"): I.npcs.append({x = x + w - 30 if side else x + 20, y = y + 16, a = 0.0 if side else PI, lying = true, seated = true, look = random_look(pick(HAIR), "#dfe6ec"), walk = 0.0})
		"ambulatorio": Sx(I, [x + w - 40 if side else x + 4, y + 6, 36, 18], "scrivania"); Sx(I, [x + 4 if side else x + w - 44, y + h - 24, 40, 18], "lettino"); I.chairs.append([x + w - 22 if side else x + 22, y + 32])
		"dialisi":
			for i in 3: Sx(I, [x + 6 + i * 26, y + 6, 20, 14], "dialisi")
			for i in 3: I.chairs.append([x + 16 + i * 26, y + 30])
			if R.get("paz"): I.npcs.append(look_seat(x + 42, y + 30, -PI / 2))
		"infermiere":
			Sx(I, [x + w / 2 - 16, y + h / 2 - 10, 32, 20], "tavolo", null, {sq = true}); I.chairs.append([x + w / 2 - 22, y + h / 2]); I.chairs.append([x + w / 2 + 22, y + h / 2])
			Sx(I, [x + w - 14 if side else x, y, 14, 40], "armadio"); I.npcs.append(look_seat(x + w / 2 - 22, y + h / 2, 0, nurse()))
		"studio": I.studioDoor = {x = 149.0 if side else 91.0, y = y + h / 2 - 3}
		"bilancia": Sx(I, [x + w - 40 if side else x + 4, y + 6, 36, 18], "scrivania"); Sx(I, [x + w / 2 - 8, y + h - 24, 16, 16], "bilancia")
	if lab != "": I.signs.append({x = cx, y = y + h / 2 + (0.0 if R.k == "studio" else 12.0), t = lab, sm = 1})

func dopo_core() -> void:
	super()
	BT = JSON.parse_string(FileAccess.get_file_as_string("res://data/battute.json"))
	var v: Array = P("osp.sbarra_rai"); SB.x = v[0] * PXM; SB.y = v[1] * PXM; SB.a = v[2] if v.size() > 2 else PI / 2
	v = P("osp.gabbiotto"); GABBIOTTO.x = v[0] * PXM; GABBIOTTO.y = v[1] * PXM; GABBIOTTO.a = v[2]
	v = P("npc.rai"); RAI_POS = {x = v[0] * PXM, y = v[1] * PXM}
	v = P("osp.porta_principale"); OSP_DOOR = wall_door(v[0], v[1], 0, 1)
	v = P("osp.porta_ps"); PS_DOOR = wall_door(v[0], v[1], 0, 1)
	v = P("comm.porta"); POL_DOOR = wall_door(v[0], v[1], 0, -1)
	v = P("osp.eliporto"); PAD = Mm(v[0], v[1])
	PS_CANC = P("osp.cancello_ps")
	add_tettoia(box_poly(OSP_DOOR.x, OSP_DOOR.y - 36, 0, 22, 20), false, "#f6f4ee")
	var pOsp := {i = 9000 + POIS.size(), c = 4, n = "Ospedale A. Segni", t = "hospital", custom = "ospedale", x = OSP_DOOR.x, y = OSP_DOOR.y + 40, door = OSP_DOOR}
	var pPS := {i = 9001 + POIS.size(), c = 4, n = "Pronto Soccorso", t = "hospital", custom = "ps", x = PS_DOOR.x, y = PS_DOOR.y + 40, door = PS_DOOR}
	var pPol := {i = 9002 + POIS.size(), c = 2, n = "Commissariato", t = "police", custom = "polizia", x = POL_DOOR.x, y = POL_DOOR.y - 40, door = POL_DOOR}
	POIS.append_array([pOsp, pPS, pPol])
	DECOR.append({x = SB.x, y = SB.y, r = 120, solo2d = true, r_hi = 80, chiave = func() -> float: return snappedf(SB.open, .1), hi = func(x: Ctx) -> void: draw_sbarra(x)})
	DECOR.append({x = PS_CANC[0] * PXM, y = PS_CANC[1] * PXM, r = 80, fisso = true, solo2d = true, lo = func(x: Ctx) -> void:
		x.save(); x.translate(PS_CANC[0] * PXM, PS_CANC[1] * PXM)
		x.fill_style = "#7d8288"; x.fill_rect(-30, -2, 10, 4); x.fill_rect(20, -2, 10, 4); x.stroke_style = "#5c6166"; x.line_width = 1.2
		for k in 5: x.begin_path(); x.move_to(-36 + k * 2, -6); x.line_to(-36 + k * 2, 6); x.stroke()
		x.stroke_style = "#9aa0a6"; x.line_width = 2
		for q in [[-34, 10], [-34, 22], [30, 10], [30, 22]]:
			x.begin_path(); x.move_to(q[0], q[1]); x.line_to(q[0] + 6, q[1]); x.stroke(); x.fill_style = "#d8dadd"; x.fill_rect(q[0] - 1, q[1] - 1, 2, 2); x.fill_rect(q[0] + 5, q[1] - 1, 2, 2)
		x.fill_style = "#fff"; x.fill_rect(22, -16, 20, 10); x.fill_style = "#c0392b"; x.fill_rect(23, -15, 18, 8); x.fill_style = "#fff"; x.font("800 3.2px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1
		x.fill_text("PRONTO", 32, -12.8); x.fill_text("SOCCORSO", 32, -9.6); x.restore()})
	DECOR.append({x = GABBIOTTO.x, y = GABBIOTTO.y, r = 60, solo2d = true, hi = draw_gabbiotto.bind(GABBIOTTO)})
	for k in ["rai", "manunta", "alessia", "furbu", "agente", "infermiera", "radio", "commendatore", "sucorvu", "incognito"]: pass
	SPEAKERS.merge({rai = {n = "Rai", c = "#f0913f"}, manunta = {n = "Dott. Antonio Manunta", c = "#9fe0c0"}, alessia = {n = "Alessia", c = "#ff8fb0"},
		furbu = {n = "Il furbo della sbarra", c = "#c9a7ff"}, agente = {n = "Agente allo sportello", c = "#7bc7e3"}, infermiera = {n = "Infermiera", c = "#9fd3e6"}, radio = {n = "Radio · Dott. Manunta", c = "#9fe0c0"},
		commendatore = {n = "Il Commendatore", c = "#ff4a3d"}, sucorvu = {n = "Su Corvu", c = "#c9a7ff"}, incognito = {n = "???", c = "#f2b632"}})
	ITEMS.vassoio = {n = "Vassoio di copulette", ic = "🍪", d = "Per ordine superiore (di Rai). Niente curve brusche."}
	# interni
	H0 = {id = "osp0", osp = 1, act = 1, floorN = 0, name = "Ospedale A. Segni · ingresso", w = HW, h = 260.0, floors = [{r = [0, 0, HW, 260], c = "#e9e6df", tile = 14}, {r = [0, 0, HW, 60], c = "#d3d8d6", tile = 10}, {r = [96, 200, 48, 60], c = "#c9c3b4", tile = 6}],
		walls = [], solids = [], chairs = [], npcs = [], svc = [], stairs = [], signs = [], steps = [], door = {x = 120.0, w = 46.0}, spawn = [120, 236]}
	Sx(H0, [190, 4, 46, 28], "ascensore", "Ascensore", {open = 0.0})
	Sx(H0, [16, 96, 74, 18], "bancoBianco", "Accettazione"); Sx(H0, [16, 70, 14, 22], "armadio")
	for y in [110, 146, 182]: Sx(H0, [136, y, 84, 10], "sedili")
	Sx(H0, [214, 62, 22, 26], "macchinetta", "Caffè"); Sx(H0, [4, 204, 16, 16], "pianta"); Sx(H0, [220, 204, 16, 16], "pianta"); Sx(H0, [4, 128, 12, 40], "espositore")
	H0.svc.append({x = 206, y = 76, label = "CAFFÈ", items = [{n = "Caffè della macchinetta", p = .8, hp = 10}, {n = "Acqua", p = .5, hp = 5}]})
	H0.npcs.append_array([{x = 52.0, y = 84.0, a = PI / 2, look = nurse(), walk = 0.0}, look_seat(150, 124, -PI / 2), look_seat(190, 124, -PI / 2), look_seat(170, 160, -PI / 2), look_seat(204, 196, -PI / 2),
		walker([[120, 180], [120, 70], [60, 70], [120, 70]], random_look(pick(HAIR), pick(SHIRTS))), walker([[100, 150], [200, 92], [100, 92]], nurse())])
	H0.signs.append_array([{x = 122, y = 52, t = "Medicina 1° · Neurologia · Ortopedia 2° · Nefrologia · Dietologia 3°", sm = 1}, {x = 52, y = 126, t = "ACCETTAZIONE"}, {x = 178, y = 100, t = "Sala d'attesa", sm = 1}])
	H1 = hosp_floor(1, "1° piano · Medicina", [{k = "degenza", l = "Stanza 1", paz = 1}, {k = "degenza", l = "Stanza 2"}, {k = "degenza", l = "Stanza 3", paz = 1}, {k = "infermiere", l = "Infermiere"}, {k = "degenza", l = "Stanza 4", paz = 1}, {k = "degenza", l = "Stanza 5"}])
	H1.signs.append({x = 120, y = 74, t = "MEDICINA"}); H1.npcs.append_array([walker([[120, 80], [120, 270]], nurse()), walker([[110, 250], [110, 90]], random_look(pick(HAIR), pick(SHIRTS)))])
	H2 = hosp_floor(2, "2° piano · Neurologia e Ortopedia", [{k = "ambulatorio", l = "Neurologia"}, {k = "degenza", l = "Neuro 1", paz = 1}, {k = "degenza", l = "Neuro 2"}, {k = "ambulatorio", l = "Gessi"}, {k = "degenza", l = "Orto 1", paz = 1}, {k = "degenza", l = "Orto 2", paz = 1}])
	H2.signs.append({x = 120, y = 74, t = "← NEUROLOGIA · ORTOPEDIA →", sm = 1}); H2.npcs.append(walker([[128, 90], [128, 270]], nurse()))
	H3 = hosp_floor(3, "3° piano · Nefrologia e Dietologia", [{k = "ambulatorio", l = "Nefrologia"}, {k = "dialisi", l = "Sala dialisi", paz = 1}, {k = "dialisi", l = "Sala dialisi"}, {k = "bilancia", l = "Dietologia"}, {k = "ambulatorio", l = "Dietologia 2"}, {k = "studio", l = "Studio privato"}], "#e1e7e3")
	H3.signs.append({x = 120, y = 74, t = "← NEFROLOGIA · DIETOLOGIA →", sm = 1})
	MANUNTA = walker([[120, 100], [120, 250], [132, 250], [132, 120]], MAN_LOOK); MANUNTA.name = "Dott. Manunta"; MANUNTA.doc = 1; MANUNTA.bub = null; MANUNTA.bubT = 0.0; MANUNTA.cd = 8.0
	H3.npcs.append_array([MANUNTA, walker([[110, 262], [110, 96]], nurse())])
	HOSP = [H0, H1, H2, H3]
	for k in 4:
		var I: Dictionary = HOSP[k]
		if k < 3: I.steps.append({r = [6, 6, 20, 40], up = 1, t = "↑ " + str(k + 1) + "°"}); I.stairs.append({trig = [6, 6, 20, 16], to = HOSP[k + 1], spawn = STAIR_SP, msg = HOSP[k + 1].name})
		if k > 0: I.steps.append({r = [28, 6, 20, 40], t = "↓ " + ("terra" if k == 1 else str(k - 1) + "°")}); I.stairs.append({trig = [28, 6, 20, 16], to = HOSP[k - 1], spawn = STAIR_SP, msg = HOSP[k - 1].name})
	ROOF = {id = "tetto", osp = 1, act = 1, name = "Tetto · eliporto", w = 260.0, h = 230.0, floors = [{r = [0, 0, 260, 230], c = "#8e9194", tile = 20}], walls = [], solids = [], chairs = [], npcs = [], svc = [], stairs = [], signs = [], steps = [], door = {x = 0.0, w = 0.0}, spawn = [34, 170]}
	Sx(ROOF, [0, 184, 62, 46], "casotto", "Scala"); Sx(ROOF, [200, 190, 40, 30], "macchine", "Impianti"); Sx(ROOF, [240, 4, 14, 40], "macchine")
	ROOF.stairs.append({trig = [64, 196, 30, 30], to = H3, spawn = STAIR_SP, msg = H3.name}); ROOF.steps.append({r = [64, 196, 30, 30], t = "↓ 3°"})
	H3.steps.append({r = [6, 6, 20, 40], up = 1, t = "↑ tetto"}); H3.stairs.append({trig = [6, 6, 20, 16], to = ROOF, spawn = [80, 180], msg = "Tetto · eliporto"})
	LAB = {id = "lab", osp = 1, act = 1, name = "Laboratorio del dott. Manunta", w = 200.0, h = 190.0, floors = [{r = [0, 0, 200, 190], c = "#3a3530", tile = 16}], walls = [], solids = [], chairs = [], npcs = [], svc = [], stairs = [], signs = [], steps = [], door = {x = 0.0, w = 0.0}, spawn = [100, 160]}
	Sx(LAB, [60, 6, 80, 40], "forgia"); Sx(LAB, [50, 52, 100, 8], "catena"); Sx(LAB, [6, 70, 26, 90], "banco", "Prototipi"); Sx(LAB, [168, 70, 26, 90], "scaffaleLab"); Sx(LAB, [70, 96, 60, 26], "tavoloLab", "Progetti")
	LAB.signs.append({x = 100, y = 70, t = "La forgia del dottor Manunta – disponibile nel gioco completo", gold = 1})
	LAB.stairs.append({trig = [80, 178, 40, 12], to = H3, spawn = [132, 250], msg = H3.name}); LAB.steps.append({r = [80, 176, 40, 14], t = "↓ esci", door = 1})
	PSI = {id = "ps", osp = 1, act = 1, name = "Pronto Soccorso", w = 210.0, h = 220.0, floors = [{r = [0, 0, 210, 220], c = "#e6e9e8", tile = 12}, {r = [120, 0, 90, 110], c = "#d7e3e6", tile = 10}], walls = [[116, 0, 6, 40], [116, 66, 6, 44], [122, 104, 88, 6]], solids = [], chairs = [], npcs = [], svc = [], stairs = [], signs = [], steps = [],
		door = {x = 60.0, w = 44.0}, spawn = [60, 196]}
	Sx(PSI, [14, 30, 70, 18], "bancoBianco", "Triage"); Sx(PSI, [134, 10, 42, 20], "lettino"); Sx(PSI, [134, 46, 42, 20], "lettino"); Sx(PSI, [134, 80, 42, 18], "lettino"); Sx(PSI, [188, 10, 18, 40], "armadio")
	for y in [110, 146]: Sx(PSI, [14, y, 84, 10], "sedili")
	Sx(PSI, [150, 150, 40, 30], "pianta")
	PSI.npcs.append_array([{x = 48.0, y = 22.0, a = PI / 2, look = nurse(), walk = 0.0}, look_seat(30, 124, -PI / 2), look_seat(74, 160, -PI / 2), walker([[160, 30], [160, 94], [140, 94]], nurse())])
	PSI.signs.append_array([{x = 48, y = 58, t = "TRIAGE"}, {x = 165, y = 118, t = "Osservazione", sm = 1}, {x = 56, y = 182, t = "Sala d'attesa", sm = 1}])
	POLI = {id = "polizia", osp = 1, act = 1, name = "Commissariato", w = 200.0, h = 210.0, floors = [{r = [0, 0, 200, 210], c = "#d9d6cf", tile = 14}, {r = [122, 0, 26, 210], c = "#c9c6be", tile = 8}, {r = [154, 0, 46, 210], c = "#cfccc4", tile = 10}],
		walls = [[116, 0, 6, 150], [116, 180, 6, 30], [148, 0, 6, 28], [148, 52, 6, 46], [148, 122, 6, 40], [148, 186, 6, 24], [154, 70, 46, 6], [154, 140, 46, 6]], solids = [], chairs = [], npcs = [], svc = [], stairs = [], signs = [], steps = [], door = {x = 60.0, w = 44.0}, spawn = [60, 186]}
	Sx(POLI, [14, 30, 90, 16], "sportello", "Sportello"); Sx(POLI, [160, 8, 36, 16], "scrivania"); Sx(POLI, [160, 84, 36, 16], "scrivania"); Sx(POLI, [160, 154, 36, 16], "scrivania"); Sx(POLI, [4, 90, 12, 50], "espositore"); Sx(POLI, [30, 118, 70, 10], "sedili")
	var AG := func() -> Dictionary: return {sex = pick(["m", "f"]), skin = randi() % 4, hairHex = pick(HAIR), hs = "corti", shirtHex = "#22324f", top = "maglietta", pantsHex = "#22324f", width = 1}
	POLI.npcs.append_array([{x = 58.0, y = 20.0, a = PI / 2, look = AG.call(), walk = 0.0}, {x = 178.0, y = 34.0, a = -PI / 2, look = AG.call(), seated = true, walk = 0.0}, {x = 178.0, y = 110.0, a = -PI / 2, look = AG.call(), seated = true, walk = 0.0}, look_seat(50, 132, -PI / 2)])
	POLI.signs.append_array([{x = 58, y = 56, t = "SPORTELLO"}, {x = 177, y = 48, t = "Ufficio 1", sm = 1}, {x = 177, y = 122, t = "Ufficio 2", sm = 1}, {x = 177, y = 190, t = "Commissario", sm = 1}])
	pOsp.int = H0; pPS.int = PSI; pPol.int = POLI
	ALESSIA = {x = 30.0, y = 112.0, a = PI, look = ALE_LOOK, seated = true, name = "Alessia", walk = 0.0}
	RAI = {x = RAI_POS.x, y = RAI_POS.y, a = PI, bub = null, bubT = 0.0, cd = 0.0, near = 0, talkN = 0, talkT = -99.0, fromPS = 0, lastSp = 0.0}
	HELI = E.new(); HELI.heli = true; HELI.x = PAD.x; HELI.y = PAD.y; HELI.a = -PI / 2; HELI.lv = -1
	HELI.x_ = {tAlt = 0.0, rpm = 0.0, rot = 0.0, where = "tetto", fly = 0, land = 0, hp = 100.0, cps = null}
	HELIS = [HELI]
	ITEMS.chiavi = {n = "Chiavi del moscone", ic = "🔑", d = "L'elicottero del dottor Manunta, sul tetto dell'ospedale. Scale in fondo a sinistra del 3° piano, poi PILOTA."}
	ITEMS.borsa = {n = "Borsa dell'incasso", ic = "👜", d = "Del fattorino di Supio. Riportala ad Alessia."}
	var iz: Array = P("mis.imbriagos_zona"); IMB_Z = Mm(iz[0], iz[1])
	_tetto_eliporto()

func avvio() -> void:
	super()
	OSP = ls_get(LS_OSP, {})
	if not OSP is Dictionary: OSP = {}
	if OSP.get("heli") or sq_fatte.has("moscone"): HELI.x_.where = "tetto"

# ------------------------------------------------------------------ arredi
func draw_furniture(x: Ctx, o: Dictionary) -> bool:
	if osp_furniture(x, o): return true
	return super(x, o)
func osp_furniture(x: Ctx, o: Dictionary) -> bool:
	var r: Array = o.r; var ox: float = r[0]; var oy: float = r[1]; var w: float = r[2]; var h: float = r[3]
	var box := func(c: String) -> void: x.fill_style = c; rrc(x, ox, oy, w, h, 2)
	match o.k:
		"ascensore":
			box.call("#7c838b"); var op: float = o.get("open", 0.0); var dw := w / 2 - 3
			x.fill_style = "#2a2e33"; x.fill_rect(ox + 3, oy + h - 8, w - 6, 6); x.fill_style = "#b9c0c8"
			x.fill_rect(ox + 3, oy + h - 8, dw * (1 - op), 6); x.fill_rect(ox + w - 3 - dw * (1 - op), oy + h - 8, dw * (1 - op), 6); x.fill_style = "rgba(255,255,255,.35)"; x.fill_rect(ox + w / 2 - .5, oy + h - 8, 1, 6 * (1 - op))
			x.fill_style = "#f2b632"; x.fill_rect(ox + w - 6, oy + 4, 3, 3); x.fill_style = "rgba(255,255,255,.8)"; x.font("700 6px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 0; x.fill_text("▲▼", ox + w / 2, oy + 9)
		"letto": box.call("#eef1f3"); x.fill_style = "#8fb8d8"; x.fill_rect(ox + 12, oy + 2, w - 14, h - 4); x.fill_style = "#fff"; x.fill_rect(ox + 2, oy + 3, 9, h - 6); x.stroke_style = "#9aa3ab"; x.line_width = .8; x.stroke_rect(ox, oy, w, h)
		"sedili":
			var i := 0
			while i * 10 < w: x.fill_style = "#2f6fb0"; rrc(x, ox + i * 10 + .5, oy, 9, h, 2); x.fill_style = "rgba(255,255,255,.18)"; x.fill_rect(ox + i * 10 + 1.5, oy + 1, 7, 2); i += 1
			x.fill_style = "#555"; x.fill_rect(ox, oy + h - 1.5, w, 1.5)
		"macchinetta": box.call("#2a2c30"); x.fill_style = "#c0392b"; x.fill_rect(ox + 2, oy + 2, w - 4, 6); x.fill_style = "rgba(150,200,230,.7)"; x.fill_rect(ox + 3, oy + 10, w - 6, 9); x.fill_style = "#f2b632"; x.fill_rect(ox + w - 6, oy + h - 5, 3, 3)
		"pianta":
			x.fill_style = "#8a5a3a"; x.circle(ox + w / 2, oy + h / 2, w / 2 - 2); x.fill_style = "#3f7d3a"
			for k in 6: x.circle(ox + w / 2 + cos(k) * 4, oy + h / 2 + sin(k) * 4, 4)
		"armadio": box.call("#c9ced3"); x.fill_style = "rgba(0,0,0,.15)"; x.fill_rect(ox + w / 2 - .4, oy + 2, .8, h - 4)
		"scrivania": box.call("#b08a62"); x.fill_style = "#2a2c30"; x.fill_rect(ox + 4, oy + 3, 12, 8); x.fill_style = "#f4f2ec"; x.fill_rect(ox + w - 14, oy + 4, 9, 7)
		"dialisi": box.call("#e8ecef"); x.fill_style = "#4a90c8"; x.fill_rect(ox + 3, oy + 3, w - 6, 4); x.fill_style = "#2a2c30"; x.fill_rect(ox + 4, oy + 8, 8, 4); x.fill_style = "#c0392b"; x.circle(ox + w - 5, oy + 10, 1.6)
		"bilancia": box.call("#d9dde2"); x.fill_style = "#2a2c30"; x.fill_rect(ox + 4, oy + 4, w - 8, 4)
		"sportello": box.call("#5a5f66"); x.fill_style = "rgba(170,215,240,.6)"; x.fill_rect(ox + 2, oy + 2, w - 4, h - 8); x.fill_style = "#e8e4da"; x.fill_rect(ox, oy + h - 5, w, 5)
		"casotto": box.call("#b7b2a6"); x.fill_style = "#6b4a33"; x.fill_rect(ox + w - 4, oy + 12, 4, 22)
		"macchine":
			box.call("#a7aaae"); x.fill_style = "#5a5f66"
			var i := 4.0
			while i < w - 4: x.fill_rect(ox + i, oy + 4, 4, h - 8); i += 8
		"forgia":
			x.fill_style = "#2a2522"; rrc(x, ox, oy, w, h, 4); var p := .75 + .25 * sin(time * 5)
			var g := Ctx.radial(ox + w / 2, oy + h / 2, 2, ox + w / 2, oy + h / 2, w * .55); g.add_color_stop(0, Color(1, 200 / 255.0, 80 / 255.0, p)); g.add_color_stop(.5, Color(230 / 255.0, 90 / 255.0, 20 / 255.0, .7 * p)); g.add_color_stop(1, "rgba(80,20,0,0)")
			x.fill_style = g; x.fill_rect(ox - 10, oy - 6, w + 20, h + 16); x.fill_style = "#4a423c"; x.fill_rect(ox + 6, oy + h - 10, w - 12, 8); x.fill_style = "#8a8f96"; x.fill_rect(ox + w / 2 - 10, oy + h - 14, 20, 5)
		"catena":
			x.stroke_style = "#c9ccd2"; x.line_width = 1.4
			var i := ox
			while i < ox + w: x.begin_path(); x.ellipse(i + 3, oy + h / 2, 3, 1.8, 0, 0, PI2); x.stroke(); i += 6
			x.fill_style = "#e8c13a"; rrc(x, ox + w / 2 - 5, oy - 2, 10, 12, 2); x.fill_style = "#2a2522"; x.fill_rect(ox + w / 2 - 1, oy + 3, 2, 4)
		"tavoloLab":
			box.call("#6b5040"); x.stroke_style = "rgba(160,210,255,.7)"; x.line_width = .6
			for i in 4: x.stroke_rect(ox + 4 + i * 14, oy + 4, 10, 14)
		"scaffaleLab":
			box.call("#4a423c")
			for i in int(ceil(h / 10)): x.fill_style = ["#9fe0c0", "#e8762c", "#c9ccd2", "#4a90c8"][i % 4]; x.fill_rect(ox + 4, oy + 3 + i * 10, w - 8, 5)
		_: return false
	return true
func osp_draw_int(x: Ctx, I: Dictionary) -> void:
	if not I.get("osp"): return
	if I == LAB:
		var k := KEYHOOK; x.fill_style = "#8a8f96"; x.fill_rect(k.x - 5, k.y - 6, 10, 2)
		if not has_item("chiavi"):
			var b := sin(time * 3) * .4; x.stroke_style = "#f2c230"; x.line_width = 1.2
			x.begin_path(); x.arc(k.x, k.y - 1 + b, 2.2, 0, 6.283); x.stroke(); x.fill_style = "#f2c230"; x.fill_rect(k.x - .6, k.y + 1 + b, 1.2, 5); x.fill_rect(k.x, k.y + 4 + b, 2, 1); x.fill_style = "#e8762c"; x.fill_rect(k.x + 2, k.y - 3 + b, 3, 4)
			x.global_alpha = .35 + .25 * sin(time * 4); x.fill_style = "#fff3c0"; x.circle(k.x, k.y + 1, 7); x.global_alpha = 1
	for s in I.steps:
		var r: Array = s.r; x.fill_style = "#6b4a33" if s.get("door") else "#8f8a80"; x.fill_rect(r[0], r[1], r[2], r[3])
		if not s.get("door"):
			var i := 0
			while i < r[3]:
				x.fill_style = Color(0, 0, 0, (.3 - .25 * (float(i) / r[3])) if s.get("up") else (.05 + .25 * (float(i) / r[3]))); x.fill_rect(r[0], r[1] + i, r[2], 2); i += 5
		if not testo3d(s.t, r[0] + r[2] / 2, r[1] + r[3] / 2, "mobile", "", 0.5): x.fill_style = "#fff"; x.font("800 5px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_text(s.t, r[0] + r[2] / 2, r[1] + r[3] / 2)
	if I == ROOF:
		var c := Vector2(130, 96); x.stroke_style = "#f2f2ee"; x.line_width = 4; x.begin_path(); x.arc(c.x, c.y, 62, 0, PI2); x.stroke(); x.fill_style = "rgba(255,255,255,.08)"; x.fill()
		x.fill_style = "#f2f2ee"; x.font("900 60px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_text("H", c.x, c.y + 3)
		x.stroke_style = "#d6d2c6"; x.line_width = 5; x.stroke_rect(2.5, 2.5, 255, 225)
		var i := 8
		while i < 250: x.fill_style = "#f2c230"; x.circle(i, 6, 1.6); x.circle(i, 224, 1.6); i += 24
	if I.get("studioDoor"):
		var d: Dictionary = I.studioDoor; x.fill_style = "#4a3424"; x.fill_rect(d.x - 3, d.y - 13, 6, 26); x.fill_style = "#f2b632"; x.fill_rect(d.x - 2.5, d.y + 2, 2, 2); x.fill_style = "rgba(255,140,40,.35)"; x.fill_rect(d.x + 3, d.y - 13, 2, 26)
func osp_draw_int_top(x: Ctx, I: Dictionary) -> void:
	if not I.get("osp") and I.get("kind") != "pizzeria": return
	x.text_align = 1; x.text_baseline = 1
	for s in I.get("signs", []):
		x.font(("700 5.5px" if s.get("sm") else "900 8px") + " Rubik, sans-serif"); var w := x.measure_text(s.t) + 8
		if s.get("gold"):
			x.font("800 7px Rubik, sans-serif"); var ww := x.measure_text(s.t) + 10
			x.fill_style = "rgba(20,10,5,.85)"; rrc(x, s.x - ww / 2, s.y - 7, ww, 14, 4); x.stroke_style = "#f2b632"; x.line_width = 1; x.stroke_rect(s.x - ww / 2, s.y - 7, ww, 14); x.fill_style = "#f2b632"; x.fill_text(s.t, s.x, s.y + .5); continue
		x.fill_style = "rgba(30,60,90,.75)" if s.get("sm") else "#2c5aa0"; rrc(x, s.x - w / 2, s.y - (5 if s.get("sm") else 7), w, 10 if s.get("sm") else 14, 3); x.fill_style = "#fff"; x.fill_text(s.t, s.x, s.y + .5)
	if I == ROOF and HELI.x_.where == "tetto": draw_heli(x, 130, 96, -PI / 2, .62, HELI.x_.rot)
	for n in I.npcs:
		if not n.get("bub") or testo3d(n.bub, n.x, n.y): continue
		x.font("600 5.5px Rubik, sans-serif"); var L := wrap_t(x, n.bub, 96); var ww := 0.0
		for l in L: ww = maxf(ww, x.measure_text(l))
		ww += 8; var hh := L.size() * 7 + 5.0; var bx := clamp_(n.x, ww / 2 + 2, I.w - ww / 2 - 2); var by: float = n.y - 20 - hh / 2
		x.fill_style = "rgba(250,247,240,.95)"; rrc(x, bx - ww / 2, by - hh / 2, ww, hh, 4); x.fill_style = "#1b1b1e"
		for i in L.size(): x.fill_text(L[i], bx, by - hh / 2 + 6 + i * 7)
	if sq_open() and I == H3 and not sq_fatte.has("moscone") and not QST: excl(x, MANUNTA.x, MANUNTA.y - 22)
	if sq_open() and I.get("kind") == "pizzeria" and (not sq_fatte.has("origas") or not sq_fatte.has("imbriagos")) and not QST: excl(x, ALESSIA.x, ALESSIA.y - 20)
func excl(x: Ctx, px: float, py: float) -> void:
	if testo3d("!", px, py + 22, "excl"): return
	py += sin(time * 4) * 2; x.fill_style = "#f2b632"; x.circle(px, py, 6); x.stroke_style = "#111"; x.line_width = 1; x.begin_path(); x.arc(px, py, 6, 0, PI2); x.stroke()
	x.fill_style = "#111"; x.font("900 9px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_text("!", px, py + .5)
func wrap_t(x: Ctx, t: String, max_w: float) -> Array:
	var out: Array = []; var cur := ""
	for w in t.split(" "):
		var nx := cur + " " + w if cur != "" else w
		if x.measure_text(nx) > max_w and cur != "": out.append(cur); cur = w
		else: cur = nx
	if cur != "": out.append(cur)
	return out
func draw_sbarra(x: Ctx) -> void:
	var s := SB; var ang: float = s.a - s.open * 1.35; x.save(); x.translate(s.x, s.y)
	x.fill_style = "rgba(0,0,0,.3)"; x.fill_rect(-2, 1, 7, 7); x.fill_style = "#f2c230"; x.fill_rect(-3.5, -3.5, 7, 7); x.stroke_style = "#6b5a20"; x.line_width = .8; x.stroke_rect(-3.5, -3.5, 7, 7)
	x.rotate(ang); var L: float = s.len * (1 - .45 * s.open); x.fill_style = "rgba(0,0,0,.25)"; x.fill_rect(4, 3, L, 3)
	var u := 0.0
	while u < L: x.fill_style = "#d23c2c" if int(u / 6) % 2 else "#f6f4ee"; x.fill_rect(u + 2, -1.4, minf(6, L - u), 2.8); u += 6
	x.stroke_style = "rgba(60,20,10,.6)"; x.line_width = .4; x.stroke_rect(2, -1.4, L, 2.8); x.restore()

# ------------------------------------------------------------------ ascensore
var LIFT = null
var lift_open := false
func lift_obj(I: Dictionary):
	for o in I.solids:
		if o.k == "ascensore": return o
	return null
func open_lift() -> void: lift_open = true; paused = true; sfx("tick")
func close_lift() -> void: lift_open = false; paused = false
const LIFT_NOMI := ["Piano terra · Ingresso e accettazione", "1° piano · Medicina", "2° piano · Neurologia e Ortopedia", "3° piano · Nefrologia e Dietologia"]
func lift_go(k: int) -> void:
	lift_open = false; paused = false
	if k == INT.floorN: return
	LIFT = {to = k, t = 0.0, fade = false}; tone(880, .15, "sine", .12); dopo_timer(.16, func() -> void: tone(660, .2, "sine", .12))
func lift_tick(dt: float) -> void:
	if not LIFT: return
	LIFT.t += dt; var o = lift_obj(INT)
	if o: o.open = maxf(0, o.open - dt * 3)
	if LIFT.t > .45 and not LIFT.fade:
		LIFT.fade = true; fade_txt = ("▲ " if LIFT.to > INT.floorN else "▼ ") + HOSP[LIFT.to].name; paused = true; noise(.9, .05, 180)
		dopo_timer(.8, func() -> void:
			INT = HOSP[LIFT.to]; var sp := int_safe_spot(LIFT_F.x, LIFT_F.y); player.x = sp.x; player.y = sp.y; player.a = PI / 2; cam_x = player.x; cam_y = player.y
			var o2 = lift_obj(INT)
			if o2: o2.open = 0.0
			dopo_timer(.35, func() -> void: fade_txt = ""; paused = false; tone(1046, .25, "sine", .1); show_district(INT.name); LIFT = null))

# ------------------------------------------------------------------ Rai alla sbarra
var RAI: Dictionary
func rai_say(k: String) -> void:
	var L = BT.rai.get(k)
	if L == null: return
	RAI.bub = fill(pick(L) if L is Array else L); RAI.bubT = 4.2; RAI.cd = 9.0
func notte() -> bool:
	var h: int = Time.get_datetime_dict_from_system().hour
	return h >= 21 or h < 6
func rai_tick(dt: float) -> void:
	RAI.cd -= dt
	if RAI.bubT > 0:
		RAI.bubT -= dt
		if RAI.bubT <= 0: RAI.bub = null
	if INT: return
	var o: E = player.in_car if player.in_car else player
	var d := Vector2(o.x - RAI.x, o.y - RAI.y).length()
	var c = player.in_car if player.in_car and not player.in_car.heli else null
	var sp := Vector2(c.vx, c.vy).length() if c else 0.0
	RAI.a = atan2(o.y - RAI.y, o.x - RAI.x)
	sb_tick(dt)
	if c and d < 260:
		if RAI.lastSp - sp > 140 and RAI.cd < 6: rai_say("botta"); sfx("hit")
		RAI.lastSp = sp
	else: RAI.lastSp = 0.0
	if d < 150 and not RAI.near:
		RAI.near = 1
		if RAI.cd <= 0:
			if RAI.fromPS: RAI.fromPS = 0; rai_say("sbronza" if RAI.get("fromDrink") else "prontosoccorso"); RAI.fromDrink = 0
			elif c: rai_say("veloce" if sp > 230 else "macchina")
			else: rai_say("notte" if notte() and randf() < .6 else "piedi")
	elif d > 240: RAI.near = 0
func talk_rai() -> void:
	var now := time
	if now - RAI.talkT > 60: RAI.talkN = 0
	RAI.talkN += 1; RAI.talkT = now; RAI.bub = null
	if QST and (QST.id == "copuletas" or QST.id == "furbu"): say([["rai", fill(pick(BT.rai["copuletas_durante" if QST.id == "copuletas" else "furbu_durante"]))]]); return
	if RAI.talkN >= 3: say([["rai", fill(pick(BT.rai.insistente))]]); return
	if sq_open() and not SIDE:
		if not sq_fatte.has("copuletas"): start_copuletas(); return
		if not sq_fatte.has("furbu"): start_furbu(); return
	if RAI.talkN == 1 and not OSP.get("raiVisto"):
		OSP.raiVisto = 1; ls_set(LS_OSP, OSP); var ll: Array = []
		for t in BT.rai.saluto: ll.append(["rai", fill(t)])
		say(ll); return
	say([["rai", fill(pick(BT.rai.dopo_missioni if sq_fatte.has("copuletas") and sq_fatte.has("furbu") else (BT.rai.notte if notte() else BT.rai.piedi)))]])
func _righe(chi: String, arr: Array) -> Array:
	var out: Array = []
	for t in arr: out.append([chi, fill(t)])
	return out
func start_copuletas() -> void:
	if SIDE: banner("Hai già un lavoretto", "Finisci prima quello", 1800); return
	say(_righe("rai", BT.rai.copuletas_inizio), func() -> void:
		var d = random_dest(5000, 11000)
		if not d: d = {x = player.x + 3000, y = player.y, street = "Ozieri"}
		var T := roundi(Vector2(d.x - player.x, d.y - player.y).length() / PXM / 6.5 + 45)
		add_item("vassoio"); QST = {id = "copuletas", pz = 12, lastSp = 0.0, lastHp = player.hp, slip = 0.0, stage = 0}
		SIDE = {demo = 1, t = "Sas copuletas", text = "", target = d, timer = float(T), max = T, street = d.street}; cop_text())
func cop_text() -> void: SIDE.text = "Torna da Rai alla sbarra dell'ospedale" if QST.stage else "Porta le copulette in " + SIDE.street + " · intere: " + str(QST.pz) + "/12"
func start_furbu() -> void:
	if SIDE: banner("Hai già un lavoretto", "Finisci prima quello", 1800); return
	say(_righe("rai", BT.rai.furbu_inizio), func() -> void:
		var pts := edge_points_near(SB.x, SB.y, 60, 700, func(E_: Edge) -> bool: return E_.drive and E_.cls != "living_street")
		var c = null; var t := 0
		while t < 20 and pts.size() and not c:
			t += 1
			var pk: Array = pick(pts); var E_ := EDGES[pk[0]]; var kk := maxi(1, mini(E_.n - 1, pk[1]))
			var r := ep(E_, 1, kk - 1); var q := ep(E_, 1, kk)
			var cc := make_car(r.x, r.y, atan2(q.y - r.y, q.x - r.x), "traffic", "#7a2a8a"); cc.e = pk[0]; cc.dir = 1; cc.k = kk; cc.model = "berlina"
			if not car_hits(cc.x, cc.y, cc.a): c = cc
		if not c: banner("Ops", "Il furbo è sparito: riprova", 1800); return
		c.max = 300; c.acc = 380; c.x_["furbu"] = 1; cars.append(c)
		QST = {id = "furbu", car = c, press = 0.0, far = 0.0, lastSp = 0.0, stage = 0}; SIDE = {demo = 1, t = "Su furbu de sa sbarra", text = "", target = c}; furb_text()
		banner("Inseguilo!", "Tagliagli la strada o speronalo piano", 2400); sfx("drum"))
func furb_text() -> void: SIDE.text = "Torna da Rai e fatti dare il merito (a lui)" if QST.stage else "Ferma la macchina viola: stagli addosso · " + str(roundi(QST.press * 100)) + "%"
func osp_quest_tick(dt: float) -> void:
	var q = QST
	if not q: return
	if q.id == "copuletas":
		if q.stage == 0:
			if SIDE.has("timer"):
				SIDE.timer -= dt
				if SIDE.timer <= 0: sq_fail("Troppo tardi", "Le copulette sono diventate pietre"); return
			if INT: return
			var c = player.in_car; var lost := 0
			if c:
				var s := Vector2(c.vx, c.vy).length(); var lat := absf(-c.vx * sin(c.a) + c.vy * cos(c.a))
				if q.lastSp - s > 110: lost += mini(4, roundi((q.lastSp - s) / 80))
				q.lastSp = s
				if lat > 110 and s > 120:
					q.slip += dt
					if q.slip > .45: q.slip = 0.0; lost += 1
				else: q.slip = maxf(0, q.slip - dt)
			else: q.lastSp = 0.0
			if player.hp < q.lastHp - 1: lost += 2
			q.lastHp = player.hp
			if lost:
				q.pz = maxi(0, q.pz - lost); cop_text(); sfx("hit"); banner("Copulette per terra!" if q.pz else "Vassoio vuoto", "Intere: " + str(q.pz) + "/12", 1300)
				if randf() < .4: radio("Rai", pick(BT.rai.copuletas_durante))
				if q.pz <= 0: sq_fail("Vassoio vuoto", "Rai piange. Riprova"); return
			var d := Vector2(player.x - SIDE.target.x, player.y - SIDE.target.y).length()
			if d < 60 and (not c or Vector2(c.vx, c.vy).length() < 60):
				q.stage = 1; remove_item("vassoio"); SIDE.erase("timer"); SIDE.target = {x = RAI.x, y = RAI.y + 30}; cop_text(); banner("Consegnato!", "Intere: " + str(q.pz) + "/12 · torna da Rai", 2400); sfx("pick")
		elif not INT and Vector2(player.x - RAI.x, player.y - RAI.y).length() < 70:
			var k := "copuletas_tutte" if q.pz >= 12 else ("copuletas_molte" if q.pz >= 7 else "copuletas_poche"); var pz: int = q.pz
			QST = null; say([["rai", fill(BT.rai[k])]], func() -> void: sq_done("copuletas", 10 + pz * 3, "Sas copuletas · " + str(pz) + "/12 intere"))
	elif q.id == "furbu":
		if q.stage == 0:
			var c: E = q.car
			if not cars.has(c): sq_fail("Ti è scappato", "Il furbo è sparito nel traffico"); return
			var pc = player.in_car; var d := Vector2(c.x - player.x, c.y - player.y).length(); var s := Vector2(c.vx, c.vy).length()
			if pc and not pc.heli and d < 80:
				q.press += dt * (.5 if s < 40 else .22)
				if q.lastSp - s > 90: q.press += .18
			else: q.press = maxf(0, q.press - dt * .05)
			q.lastSp = s
			q.far = q.far + dt if d > 1800 else 0.0
			if q.far > 7: sq_fail("Ti è scappato", "Troppo lontano: Rai sospira"); return
			if q.press >= 1:
				q.stage = 1; c.ai = ""; c.vx *= .2; c.vy *= .2; c.x_["furbu"] = 0; SIDE.target = {x = RAI.x, y = RAI.y + 30}; furb_text()
				say([["furbu", "Va bene, va bene! Mi fermo! Avevo fretta, giuro: mi aspetta mia suocera."], ["tu", "Alla sbarra ci si ferma. Ordine di Rai."], ["furbu", "Rai? Quello con gli occhiali dorati? Ditegli che non lo faccio più."]]); sfx("win"); return
			furb_text()
		elif not INT and Vector2(player.x - RAI.x, player.y - RAI.y).length() < 80:
			QST = null; say(_righe("rai", BT.rai.furbu_dopo), func() -> void: sq_done("furbu", 45, "Su furbu de sa sbarra"))
	elif q.id == "moscone": mosc_tick()
	elif q.id == "origas": origas_tick(dt)
	elif q.id == "imbriagos": imb_tick(dt)
func sq_abort() -> void:
	var q = QST
	if q:
		if q.id == "imbriagos": remove_item("borsa")
		if q.id == "copuletas": remove_item("vassoio")
		if q.id == "furbu" and q.get("car"): q.car.x_["furbu"] = 0
		if q.id == "moscone": HELI.x_.cps = null
		if q.id == "origas": origas_end(true); return
	super()
var radio_st = null  # {who, t, fino}
func radio(who: String, t: String) -> void:
	radio_st = {who = who, t = fill(t), fino = Time.get_ticks_msec() + 5200, da = Time.get_ticks_msec()}; tone(1200, .05, "square", .04)

# ------------------------------------------------------------------ il dottor Manunta
func man_tick(dt: float) -> void:
	var n := MANUNTA
	if n.bubT > 0:
		n.bubT -= dt
		if n.bubT <= 0: n.bub = null
	if INT == H3 and has_item("chiavi") and not OSP.get("chiaviDoc") and not dlg_open and Vector2(player.x - n.x, player.y - n.y).length() < 90:
		OSP.chiaviDoc = 1; ls_set(LS_OSP, OSP); n.wait = 4.0; n.a = atan2(player.y - n.y, player.x - n.x); say([["manunta", fill(pick(BT.manunta.chiavi))]]); return
	n.cd -= dt
	if n.cd <= 0 and INT == H3 and not dlg_open:
		n.cd = 10 + randf() * 8
		if Vector2(player.x - n.x, player.y - n.y).length() > 40: n.bub = pick(BT.manunta.da_solo); n.bubT = 4.0; n.wait = 3.5
func talk_manunta() -> void:
	MANUNTA.bub = null; MANUNTA.wait = 4.0
	if not OSP.get("docVisto"):
		OSP.docVisto = 1; ls_set(LS_OSP, OSP)
		var ll := _righe("manunta", BT.manunta.presentazione); ll.append(["manunta", BT.manunta.porta])
		say(ll, func() -> void:
			if sq_open() and not sq_fatte.has("moscone") and not SIDE: start_moscone()); return
	if sq_open() and not sq_fatte.has("moscone") and not SIDE and not QST: start_moscone(); return
	say([["manunta", fill(pick(BT.manunta.battute))]])
func start_moscone() -> void:
	say(_righe("manunta", BT.manunta.moscone_inizio), func() -> void:
		if not has_item("chiavi"): add_item("chiavi"); OSP.chiaviDoc = 1; ls_set(LS_OSP, OSP)
		var MOSC_CP: Array = P("mis.moscone_tappe")
		QST = {id = "moscone", k = 0, stage = 0}; var cps: Array = []
		for c in MOSC_CP: cps.append(Mm(c[0], c[1]))
		HELI.x_.cps = cps
		SIDE = {demo = 1, t = "Su moscone", text = "Sali sul tetto (scala in fondo a sinistra) e prendi l'elicottero", target = PAD})

# ------------------------------------------------------------------ l'elicottero "Su moscone"
var HELI: E
const HELI_MAX := 430.0
var HELIS: Array[E] = []  # tutti gli elicotteri pilotabili (aerei aggiunge quello di Chilivani)
## l'elicottero in uso: il moscone del dottore o quello di Chilivani; stessa guida per tutti e due
func heli_cur() -> E: return player.in_car if player.in_car and player.in_car.heli else HELI
func on_pad(x: float, y: float) -> bool: return Vector2(x - PAD.x, y - PAD.y).length() < 70
func land_floor(x: float, y: float) -> float:
	if on_pad(x, y): return .3
	for k in 9:
		var a := k * .785; var r := 46.0 if k else 0.0; var px := x + cos(a) * r; var py := y + sin(a) * r
		if solid_at(px, py, true) or water_at(px, py): return -1
	return -1.0 if forest_at(x, y) else 0.0
func building_under(x: float, y: float) -> bool:
	for k in 5:
		var a := k * 1.57; var r := 40.0 if k else 0.0
		if solid_at(x + cos(a) * r, y + sin(a) * r, true): return true
	return false
func heli_base() -> float:
	var h := heli_cur()
	return .3 if on_pad(h.x, h.y) else (.32 if building_under(h.x, h.y) and h.alt > .2 else 0.0)
func heli_board_world(h: E = null) -> void:
	if h == null: h = HELI
	player.in_car = h; h.x_.where = "volo"; h.x_.fly = 0; player.x = h.x; player.y = h.y; sfx("door"); banner("Su moscone" if h == HELI else "Elicottero di Chilivani", "DECOLLA per alzarti, SCENDI per lasciarlo", 2200)
func heli_board_roof() -> void:
	INT = null; HELI.x = PAD.x; HELI.y = PAD.y; HELI.alt = .3; HELI.x_.tAlt = .3; HELI.vx = 0; HELI.vy = 0; int_return = {x = OSP_DOOR.x, y = OSP_DOOR.y + 30}
	cam_x = PAD.x; cam_y = PAD.y; cur_district = district_at(PAD.x, PAD.y); heli_board_world()
func heli_takeoff() -> void:
	var h := heli_cur(); h.x_.fly = 1; h.x_.land = 0; h.x_.tAlt = 1.0; sfx("drum")
	if h == HELI and QST and QST.id == "moscone" and QST.stage == 0:
		QST.stage = 1; radio("Dott. Manunta", BT.manunta.moscone_radio[0]); SIDE.target = h.x_.cps[0]; SIDE.text = "Passa nei cerchi sopra Ozieri: 1/" + str(h.x_.cps.size())
func heli_land() -> void:
	var h := heli_cur(); var f := land_floor(h.x, h.y)
	if f < 0: banner("Qui non puoi atterrare", "Cerca l'eliporto, una piazza grande o la campagna", 2000); sfx("hurt"); return
	h.x_.land = 1; h.x_.tAlt = f
func heli_step(dt: float) -> void:
	var h := heli_cur(); var X: Dictionary = h.x_
	var jx := (1.0 if kd([KEY_D, KEY_RIGHT]) else 0.0) - (1.0 if kd([KEY_A, KEY_LEFT]) else 0.0); var jy := (1.0 if kd([KEY_S, KEY_DOWN]) else 0.0) - (1.0 if kd([KEY_W, KEY_UP]) else 0.0); var m := Vector2(jx, jy).length()
	if m > 0: jx /= m; jy /= m; m = 1
	if joy_mag > .15: jx = joy_x / joy_mag; jy = joy_y / joy_mag; m = joy_mag
	if giro_cam != 0.0: var gj := giro_comandi(jx, jy); jx = gj.x; jy = gj.y
	X.rpm += ((1.0 if X.fly or h.alt > heli_base() + .01 else 0.0) - X.rpm) * minf(1, dt * (1.4 if X.fly else .6)); X.rot += dt * X.rpm * 38
	var air: bool = h.alt > heli_base() + .04; var acc := 1.25 if air else 0.0; var brake := 2.6 if kd([KEY_SPACE]) or hand_btn else .55
	h.vx += (jx * m * HELI_MAX * (1.0 if air else 0.0) - h.vx) * minf(1, dt * (acc if m > 0 else brake)); h.vy += (jy * m * HELI_MAX * (1.0 if air else 0.0) - h.vy) * minf(1, dt * (acc if m > 0 else brake))
	h.x = clamp_(h.x + h.vx * dt, 200, WX - 200); h.y = clamp_(h.y + h.vy * dt, 200, WY - 200); var sp := Vector2(h.vx, h.vy).length()
	if sp > 25: h.a += ang_diff(atan2(h.vy, h.vx), h.a) * minf(1, dt * 2.4)
	var fl := heli_base()
	if X.fly and X.rpm > .75: h.alt += clamp_(X.tAlt - h.alt, -.3 * dt, .38 * dt)
	if h.alt < fl: h.alt = minf(fl, h.alt + dt * .8)
	if X.land and h.alt <= X.tAlt + .004:
		h.alt = X.tAlt; X.fly = 0; X.land = 0; var hard := sp > 150; h.vx = 0; h.vy = 0
		if hard:
			X.hp -= 45; flash_hurt(); sfx("big"); banner("Atterraggio duro!", "Il moscone è ammaccato", 2000)
			if X.hp <= 0: heli_crash(); return
		else: sfx("door")
		land_crush(h.x, h.y, 46)
		if h == HELI and on_pad(h.x, h.y): heli_on_roof(); return
	player.x = h.x; player.y = h.y; player.a = h.a
## atterrare sopra qualcuno fa male (in volo invece non si tocca niente a terra)
func land_crush(x: float, y: float, r: float) -> void:
	var hit := false
	for p in peds:
		if p.state == "dead" or Vector2(p.x - x, p.y - y).length() > r: continue
		p.hp -= 60; p.hurt = .3; p.a = randf() * 6.28
		if p.hp <= 0: p.state = "dead"; p.t = 30
		else: p.state = "ko"; p.t = 8
		hit = true
	for a in animals:
		if a.state != "dead" and Vector2(a.x - x, a.y - y).length() < r: kill_animal(a, true)
	for f in foes:
		if f.state != "dead" and Vector2(f.x - x, f.y - y).length() < r: f.state = "dead"; f.t = 999
	if hit: sfx("down"); crime(1); banner("Sei atterrato sopra qualcuno!", "Guarda giù prima di scendere", 1800)
func heli_on_roof() -> void:
	var h := HELI; h.x_.where = "tetto"; h.alt = 0; h.x_.tAlt = 0.0; h.x_.rpm = 0.0; player.in_car = null; INT = ROOF; int_return = {x = OSP_DOOR.x, y = OSP_DOOR.y + 30}
	var sp := int_safe_spot(70, 150); player.x = sp.x; player.y = sp.y; player.a = -PI / 2; cam_x = player.x; cam_y = player.y; show_district(ROOF.name)
	if QST and QST.id == "moscone" and QST.stage == 2:
		QST = null; HELI.x_.cps = null; say([["manunta", BT.manunta.moscone_fine]], func() -> void: sq_done("moscone", 80, "Su moscone"); OSP.heli = 1; ls_set(LS_OSP, OSP))
func heli_exit() -> void:
	var h := heli_cur()
	if h.x_.fly or (h.alt > .02 and not on_pad(h.x, h.y)): banner("Prima atterra", "Tocca ATTERRA", 1500); return
	if h == HELI and on_pad(h.x, h.y): heli_on_roof(); return
	h.x_.where = "world"; player.in_car = null; var p := free_spot_near(h.x + 60, h.y + 20); player.x = p.x; player.y = p.y; sfx("door")
func heli_crash() -> void:
	var h := heli_cur(); noise(1.2, .6, 300); sfx("big"); h.x_.hp = 100.0; h.x_.where = "tetto" if h == HELI else "world"
	if h.x_.has("park"): var pk: Dictionary = h.x_.park.call(); h.x = pk.x; h.y = pk.y; h.a = pk.get("a", h.a)
	h.alt = 0; h.x_.fly = 0; h.x_.rpm = 0.0; h.vx = 0; h.vy = 0; player.in_car = null
	if QST and QST.id == "moscone": radio("Dott. Manunta", BT.manunta.moscone_rotto); QST = null; HELI.x_.cps = null; SIDE = null
	game_over("FATTO FUORI")
func toggle_car() -> void:
	if paused or dlg_open: return
	if player.in_car and player.in_car.heli: heli_exit(); return
	super()
func mosc_tick() -> void:
	var q = QST; var h := HELI
	if not h.x_.cps: return
	if q.stage == 1 and player.in_car == h:
		var c: Dictionary = h.x_.cps[q.k]
		if Vector2(h.x - c.x, h.y - c.y).length() < 110 and h.alt > .35:
			q.k += 1; sfx("pick"); tone(1320, .12, "sine", .12)
			if q.k >= h.x_.cps.size(): q.stage = 2; SIDE.target = PAD; SIDE.text = "Torna all'ospedale e atterra sull'eliporto del tetto"; radio("Dott. Manunta", BT.manunta.moscone_radio[4])
			else:
				SIDE.target = h.x_.cps[q.k]; SIDE.text = ("Vola fino al cerchio fuori città, verso San Nicola" if q.k == h.x_.cps.size() - 1 else "Passa nei cerchi sopra Ozieri: ") + str(q.k + 1) + "/" + str(h.x_.cps.size())
				if q.k < 4: radio("Dott. Manunta", BT.manunta.moscone_radio[q.k])
func draw_heli(g: Ctx, x: float, y: float, a: float, s: float, rot: float) -> void:
	g.save(); g.translate(x, y); g.rotate(a); g.scale(s, s)
	g.fill_style = "#3d4a3a"; g.fill_rect(-58, -2.5, 40, 5); g.fill_style = "#e8762c"; g.fill_rect(-60, -9, 6, 18)
	g.save(); g.translate(-60, 0); g.rotate(rot * 1.7); g.fill_style = "rgba(40,40,40,.8)"; g.fill_rect(-1, -9, 2, 18); g.restore()
	g.fill_style = "#2c2c2c"; g.fill_rect(-14, -17, 30, 3); g.fill_rect(-14, 14, 30, 3)
	g.begin_path(); g.ellipse(2, 0, 24, 14, 0, 0, 6.2832); g.fill_style = "#6d8a3a"; g.fill(); g.stroke_style = "#2a3518"; g.line_width = 1.4; g.stroke()
	g.fill_style = "#e8762c"; g.fill_rect(-12, -14, 6, 28); g.fill_style = "rgba(0,0,0,.2)"
	var i := -18
	while i < 14: g.fill_rect(i, -13, 1, 2); i += 6
	g.begin_path(); g.ellipse(14, 0, 12, 11, 0, -1.5, 1.5); g.fill_style = "rgba(160,210,235,.75)"; g.fill(); g.stroke_style = "#2a3518"; g.stroke()
	g.fill_style = "rgba(255,255,255,.55)"; g.begin_path(); g.ellipse(18, -4, 4, 2.5, -.5, 0, 6.2832); g.fill()
	g.fill_style = "#2a2a2a"; g.circle(0, 0, 4)
	g.fill_style = Color(30 / 255.0, 30 / 255.0, 30 / 255.0, .12 + .1 * minf(1, heli_cur().x_.rpm)); g.circle(0, 0, 62)
	g.stroke_style = "rgba(20,20,20,.85)"; g.line_width = 3.2; g.cap("round")
	for k in 2:
		var b := rot + k * PI / 2; g.begin_path(); g.move_to(cos(b) * -62, sin(b) * -62); g.line_to(cos(b) * 62, sin(b) * 62); g.stroke()
	g.restore()
func draw_heli_world(x: Ctx) -> void:
	for h in HELIS: draw_heli_one(x, h)
func draw_heli_one(x: Ctx, h: E) -> void:
	if vista3d.has_area(): return  # città 3D: elicotteri in 3D
	if h == HELI and h.x_.where == "tetto" and ROOF_B and not INT and Vector2(PAD.x - cam_x, PAD.y - cam_y).length() < 2500:
		x.fill_style = "rgba(0,0,0,.28)"; x.begin_path(); x.ellipse(PAD.x + 6, PAD.y + 8, 34, 18, -PI / 2, 0, PI2); x.fill(); draw_heli(x, PAD.x, PAD.y, -PI / 2, 1.3, h.x_.rot); return
	var where: String = h.x_.where
	if where == "tetto" or (where == "world" and Vector2(h.x - cam_x, h.y - cam_y).length() > 2500): return
	var al := h.alt; var sx := h.x + al * 90; var sy := h.y + al * 130; var ss := 1.55 - al * .5
	x.save(); x.translate(sx, sy); x.rotate(h.a); x.scale(ss, ss); x.fill_style = Color(0, 0, 0, .32 - .14 * al)
	x.begin_path(); x.ellipse(0, 0, 30, 15, 0, 0, PI2); x.fill(); x.fill_rect(-60, -3, 40, 6); x.restore()
	draw_heli(x, h.x, h.y, h.a, 1.55 + al * .6, h.x_.rot)
func heli_cps_draw(x: Ctx) -> void:
	var h := HELI
	if not h.x_.cps or not QST or QST.id != "moscone" or QST.stage != 1: return
	var c: Dictionary = h.x_.cps[QST.k]; var r := 95 + 6 * sin(time * 4)
	x.stroke_style = "rgba(255,210,80,.95)"; x.line_width = 10; x.begin_path(); x.arc(c.x, c.y, r, 0, PI2); x.stroke(); x.stroke_style = "rgba(255,255,255,.6)"; x.line_width = 3; x.stroke()

# ------------------------------------------------------------------ Alessia da Supio: "Origas longas"
func make_pizzeria(p: Dictionary) -> Dictionary:
	var G_ := super(p); G_.name = "Supio · Pizzeria Sanna"; G_.act = 1; G_.npcs.append(ALESSIA)
	for i in G_.npcs.size():
		var n: Dictionary = G_.npcs[i]
		if n.get("seated") and n != ALESSIA and n.x == 30 and n.y == 144: G_.goonSeat = n; G_.npcs.remove_at(i); break
	return G_
func corvo_l() -> Dictionary: return {sex = "m", skin = randi() % 4, hairHex = "#111", hs = pick(["rasato", "sfumati", "corti"]), shirtHex = pick(["#2a2c30", "#3a3d42", "#1d1d1f"]), top = "giubbotto", pants = 0, width = 1.1}
var ORG := {on = 0, fun = 70.0, sus = 0.0, drunk = 0.0, ph = null, phrases = [], ok = 0, tot = 0, wrong = [], nextT = 4.0, cd = {}, last = "", goons = [], aleT = 0.0, ale = ""}
var sera := false
func talk_alessia() -> void:
	if QST and QST.id == "imbriagos" and QST.stage == 3:
		remove_item("borsa"); QST = null; say(_righe("alessia", BT.alessia.imbriagos_fine), func() -> void: sq_done("imbriagos", 45, "Sos imbriagos")); return
	if sq_fatte.has("origas") and sq_open() and not sq_fatte.has("imbriagos"):
		if SIDE or QST: banner("Hai già un lavoretto", "Finisci prima quello", 1800); return
		start_imbriagos(); return
	if sq_fatte.has("origas") or not sq_open(): say([["alessia", fill(pick(BT.alessia.imbriagos_dopo if sq_fatte.has("imbriagos") else BT.alessia.saluto))]]); return
	if SIDE or QST: banner("Hai già un lavoretto", "Finisci prima quello", 1800); return
	say([["alessia", fill(BT.alessia.saluto[0])]], func() -> void:
		fade_txt = "Più tardi, da Supio…"; paused = true
		dopo_timer(1.4, func() -> void: fade_txt = ""; paused = false; origas_start()))
func origas_start() -> void:
	var I: Dictionary = INT
	QST = {id = "origas", stage = 0}; SIDE = {demo = 1, t = "Origas longas", text = "Divertiti e ascolta il tavolo in fondo", target = {x = 0.0, y = 0.0}}
	ORG.goons = []
	for o in [{x = 30.0, y = 144.0, a = PI}, {x = 16.0, y = 162.0, a = -PI / 2}, {x = 16.0, y = 127.0, a = PI / 2}]:
		o.look = corvo_l(); o.seated = true; o.walk = 0.0; ORG.goons.append(o)
	I.npcs.append_array(ORG.goons)
	ORG.merge({on = 1, fun = 70.0, sus = 0.0, drunk = 0.0, ph = null, ok = 0, tot = 0, wrong = [], nextT = 6.0, cd = {}, last = "", aleT = 0.0}, true)
	var P: Array = BT.origas_frasi.duplicate(); P.shuffle(); ORG.phrases = P.slice(0, 6)
	player.x = 44; player.y = 112; player.a = PI; sera = true
	say(_righe("alessia", BT.alessia.origas_inizio))
func org_act(k: String) -> void:
	var d: float = ORG.drunk
	dopo_timer(d * .42 + 0.001, func() -> void:
		if not ORG.on: return
		if ORG.cd.get(k, 0.0) > 0: ale_bub("Calma, un attimo!"); return
		var same := .45 if ORG.last == k else 1.0
		var cfg: Array = {bevi = [22, .16, 3], balla = [18, 0, 2.5], brinda = [16, .07, 4], chiacchiera = [12, 0, 2]}[k]
		var f: float = cfg[0] * same
		if k == "bevi" and d > .85: f *= .3; ale_bub("Acqua! Ti porto un'acqua!")
		else: ale_bub(pick(BT.alessia.azioni[k]))
		ORG.fun = minf(100, ORG.fun + f); ORG.drunk = minf(1, ORG.drunk + cfg[1]); ORG.cd[k] = float(cfg[2]); ORG.last = k
		sfx("drum" if k == "balla" else ("pick" if k == "bevi" or k == "brinda" else "tick"))
		if k == "brinda": tone(2200, .15, "sine", .1))
func ale_bub(t: String) -> void: ORG.ale = "Alessia: " + fill(t); ORG.aleT = 3.0
func origas_tick(dt: float) -> void:
	if not ORG.on: return
	var d: float = ORG.drunk; player.x = 44; player.y = 112; player.a = PI
	for k in ORG.cd: ORG.cd[k] -= dt
	ORG.fun = maxf(0, ORG.fun - dt * (2.2 if ORG.ph else 4.2)); ORG.drunk = maxf(0, d - dt * .012)
	if ORG.fun < 30:
		ORG.sus = minf(100, ORG.sus + dt * 14 * (30 - ORG.fun) / 30)
		if randf() < dt * .25: ale_bub(pick(BT.alessia.noia))
	elif ORG.fun > 60: ORG.sus = maxf(0, ORG.sus - dt * 4)
	if ORG.sus >= 100: origas_end(true); sq_fail("Vi hanno sgamato!", "Gli scagnozzi se ne vanno: riprova un'altra sera"); return
	if ORG.aleT > 0:
		ORG.aleT -= dt
		if ORG.aleT <= 0: ORG.ale = ""
	for g in ORG.goons: g.a = g.a + sin(time * 2 + g.x) * .002
	if not ORG.ph:
		ORG.nextT -= dt
		if ORG.nextT <= 0:
			if ORG.phrases.is_empty(): origas_finish(); return
			new_phrase(ORG.phrases.pop_front())
	else:
		var p: Dictionary = ORG.ph
		if p.res > 0:
			p.res -= dt
			if p.res <= 0: ORG.ph = null; ORG.nextT = 7 + randf() * 4
		else:
			p.t -= dt
			if p.t <= 0: pick_word(-1)
func new_phrase(P: Dictionary) -> void: ORG.ph = {P = P, g = 0, ch = [], t = 0.0, T = 0.0, res = 0.0, opts = [], extra = ""}; sfx("tick"); next_gap()
func next_gap() -> void:
	var p: Dictionary = ORG.ph; var B: Dictionary = p.P.buchi[p.g]; var d: float = ORG.drunk
	var nS := 2 if d > .55 else 1; var nL := 1 if d > .55 else 2
	var opts: Array = [B.giusta]; opts.append_array(B.simili.slice(0, nS)); opts.append_array(B.lontane.slice(0, nL)); opts.shuffle()
	p.opts = opts; p.T = maxf(3.2, 8 - d * 4.8); p.t = p.T
func pick_word(i: int) -> void:
	var p = ORG.ph
	if not p or p.res > 0 or p.g >= p.P.buchi.size(): return
	var B: Dictionary = p.P.buchi[p.g]; var w: String = pick(B.simili) if i < 0 else p.opts[i]; var ok: bool = w == B.giusta
	p.ch.append({w = w, ok = ok}); ORG.tot += 1
	if ok: ORG.ok += 1
	sfx("pick" if ok else "hurt"); p.g += 1
	if p.g < p.P.buchi.size(): next_gap(); return
	p.opts = []
	var all := true
	for c in p.ch:
		if not c.ok: all = false
	var txt: String = p.P.testo
	for k in p.ch.size(): txt = txt.replace("{" + str(k) + "}", p.ch[k].w)
	if not all: ORG.wrong.append(txt); p.extra = "🤪 «" + txt + "»"; ale_bub(pick(["Eh? Ma che hanno detto?!", "Ahahah, no, aspetta…", "Sicuro? Io ho sentito un'altra cosa…"]))
	else: p.extra = "✔ Capito"
	p.res = 2.6
func scegli_parola(i: int) -> void: dopo_timer(ORG.drunk * .38 + 0.001, func() -> void: pick_word(i))
func origas_finish() -> void:
	origas_end(false)
	say(_righe("alessia", BT.alessia.fine), func() -> void:
		QST = {id = "origas", stage = 1, score = float(ORG.ok) / ORG.tot if ORG.tot else 0.0, wrong = ORG.wrong.duplicate()}
		SIDE = {demo = 1, t = "Origas longas", text = "Vai allo studio e racconta tutto a Gem (" + str(ORG.ok) + "/" + str(ORG.tot) + " parole giuste)", target = {x = STUDIO.x, y = STUDIO.y}})
func origas_end(fail: bool) -> void:
	ORG.on = 0; sera = false
	if INT and INT.has("npcs"):
		for g in ORG.goons: INT.npcs.erase(g)
	ORG.goons = []
	if fail and QST and QST.id == "origas":
		QST = null
		if SIDE and SIDE.get("demo"): SIDE = null
func origas_gem_tick() -> void:
	var q = QST
	if not q or q.id != "origas" or q.stage != 1 or INT != STUDIO_INT or dlg_open: return
	if Vector2(player.x - GEM.x, player.y - GEM.y).length() > 42: return
	var k := "bene" if q.score >= .75 else ("medio" if q.score >= .45 else "male"); var fr: String = pick(q.wrong) if q.wrong.size() else "niente di strano"; var sc: float = q.score
	QST = null
	var ll: Array = [["tu", "Gem, ero da Supio con Alessia. Al tavolo in fondo c'erano quelli del Commendatore."]]
	for t in BT.gem_origas[k]: ll.append(["gem", fill(t.replace("{frase}", fr))])
	say(ll, func() -> void: sq_done("origas", 40 + roundi(sc * 60), "Origas longas · " + str(roundi(sc * 100)) + "% delle parole"))

# ------------------------------------------------------------------ "Sos imbriagos" (Alessia, dopo Origas longas, 0.25)
## due ubriachi inventati hanno preso la borsa dell'incasso al fattorino di Supio, dalle parti di via Volta: si stendono a pugni e si riporta la borsa
var IMB_Z := {x = 0.0, y = 0.0}
func start_imbriagos() -> void:
	say(_righe("alessia", BT.alessia.imbriagos_inizio), func() -> void:
		QST = {id = "imbriagos", stage = 0, g = []}; SIDE = {demo = 1, t = "Sos imbriagos", text = "Cerca i due ubriachi nei vicoli di via Volta", target = IMB_Z})
func imb_spawn(q: Dictionary) -> bool:
	var pts := edge_points_near(IMB_Z.x, IMB_Z.y, 0, 260, func(E_: Edge) -> bool: return E_.ped != 0); q.g = []
	var t := 0
	while t < 30 and q.g.size() < 2 and not pts.is_empty():
		t += 1
		var pk: Array = pick(pts); var e: int = pk[0]; var E_ := EDGES[e]; var kk := clampi(int(pk[1]), 1, E_.n - 1)
		var p := make_ped(E_.p[2 * kk], E_.p[2 * kk + 1])
		if solid_at(p.x, p.y): continue
		p.e = e; p.k = kk; p.dir = 1; p.temper = "rissoso"; p.hp = 42; p.max_hp = 42; p.sp = 16; p.x_["imb"] = 1
		p.look.shirtHex = "#7a3b2a" if q.g.size() else "#3b5a2a"; p.look.erase("_k"); peds.append(p); q.g.append(p)
	return q.g.size() == 2
func imb_tick(dt: float) -> void:
	var q = QST
	if INT: return
	if q.stage == 0:
		if Vector2(player.x - IMB_Z.x, player.y - IMB_Z.y).length() < 650 and imb_spawn(q):
			q.stage = 1; SIDE.text = "Stendili tutti e due a pugni e riprenditi la borsa"; banner("Eccoli", "Due ubriachi che cantano: la borsa ce l'hanno loro", 2200)
		return
	if q.stage == 1:
		for p: E in q.g:
			if p.state == "ko" or p.state == "dead": p.x_["down"] = 1
		var perso := false
		for p: E in q.g:
			if not peds.has(p) and not p.x_.get("down"): perso = true
		if perso:
			for p: E in q.g: peds.erase(p)
			q.stage = 0; SIDE.target = IMB_Z; SIDE.text = "Li hai persi: torna nei vicoli di via Volta"; return
		for p: E in q.g:  # barcollano
			if p.state == "walk":
				var s := sin(time * 2.3 + p.seed) * dt * 14; var nx := p.x - sin(p.a) * s; var ny := p.y + cos(p.a) * s
				if free_circle(nx, ny, 6): p.x = nx; p.y = ny
		var up: Array = q.g.filter(func(p: E) -> bool: return not p.x_.get("down"))
		if up.size():
			var b: E = up[0]
			for p: E in up:
				if Vector2(p.x - player.x, p.y - player.y).length() < Vector2(b.x - player.x, b.y - player.y).length(): b = p
			SIDE.target = b; return
		var l: E = q.g[1]; q.drop = {x = l.x, y = l.y}; q.stage = 2; SIDE.target = q.drop; SIDE.text = "Raccogli la borsa"; sfx("pick"); return
	if q.stage == 2 and not player.in_car and Vector2(player.x - q.drop.x, player.y - q.drop.y).length() < 18:
		add_item("borsa"); sfx("pick"); q.stage = 3; SIDE.target = IMB_Z
		for p in POIS:
			if p.get("custom") == "pizzeria": var d = door_of(p); SIDE.target = d if d else p; break
		SIDE.text = "Riporta la borsa ad Alessia, da Supio"; banner("Borsa ripresa", "Riportala ad Alessia", 1800)
func imb_draw(x: Ctx) -> void:
	var q = QST
	if not q or q.id != "imbriagos" or INT: return
	x.text_align = 1; x.text_baseline = 1
	if q.stage == 1:
		for p: E in q.g:
			if p.x_.get("down") or absf(p.x - cam_x) > 1400 or absf(p.y - cam_y) > 1400: continue
			var t := "hic!" if fmod(time + p.seed, 5) < 2.5 else "♪"
			if testo3d(t, p.x, p.y, "testo", "#ffe9a8"): continue
			x.font("800 7px Rubik, sans-serif"); x.line_width = 2.5; x.stroke_style = "rgba(0,0,0,.8)"
			x.stroke_text(t, p.x + 8, p.y - 14); x.fill_style = "#ffe9a8"; x.fill_text(t, p.x + 8, p.y - 14)
	if q.stage == 2: x.font("12px sans-serif"); x.fill_text("👜", q.drop.x, q.drop.y)

# ------------------------------------------------------------------ arresto e pronto soccorso
func after_respawn(text: String) -> void:
	var w: String = HELI.x_.where
	if w == "volo" or w == "world": HELI.x_.where = "tetto"; HELI.alt = 0; HELI.x_.fly = 0; HELI.x_.rpm = 0.0
	for h in HELIS:
		if h.x_.has("park") and h.x_.where == "volo":
			var pk: Dictionary = h.x_.park.call(); h.x = pk.x; h.y = pk.y; h.a = pk.get("a", h.a); h.x_.where = "world"; h.alt = 0; h.x_.fly = 0; h.x_.rpm = 0.0; h.vx = 0; h.vy = 0
	if M1_step >= 3 and M1_step < 5: return
	if text == "ARRESTATO":
		var p := free_spot_near(POL_DOOR.x, POL_DOOR.y + 50); player.x = p.x; player.y = p.y; cam_x = p.x; cam_y = p.y  # 0.14.0: c'è la schermata del verbale (gt_risse)
	else:
		INT = null; enter_interior(PSI, {x = PS_DOOR.x, y = PS_DOOR.y + 30}); var sp := int_safe_spot(104, 192); player.x = sp.x; player.y = sp.y; player.a = PI; cam_x = player.x; cam_y = player.y; RAI.fromPS = 1
		dopo_timer(.3, func() -> void: banner("Pronto Soccorso", "Ti sei risvegliato qui. Niente di rotto, solo l'orgoglio", 2800))

# ------------------------------------------------------------------ aggiornamento, azioni, disegno
func interior_walkers(dt: float) -> void:
	if not INT or not INT.get("osp"): return
	for n in INT.npcs:
		if not n.get("route"): continue
		if n.wait > 0: n.wait -= dt; n.path = []; continue
		if n.get("doc") and Vector2(player.x - n.x, player.y - n.y).length() < 30: n.a = atan2(player.y - n.y, player.x - n.x); n.path = []; continue
		var p: Array = n.route[n.ri]; var dx: float = p[0] - n.x; var dy: float = p[1] - n.y; var L := Vector2(dx, dy).length(); var v := 24 * dt
		n.a = atan2(dy, dx); n.walk += dt * 10; n.path = [1]
		if L <= v:
			n.x = float(p[0]); n.y = float(p[1]); n.ri = (n.ri + 1) % n.route.size()
			if randf() < .35: n.wait = 1.5 + randf() * 3
		else: n.x += dx / L * v; n.y += dy / L * v
func osp_tick(dt: float) -> void:
	rai_tick(dt); man_tick(dt); lift_tick(dt); interior_walkers(dt); osp_quest_tick(dt); origas_gem_tick()
	if INT and INT.get("osp"):
		var o = lift_obj(INT)
		if o and not LIFT: o.open += ((1.0 if Vector2(player.x - LIFT_F.x, player.y - LIFT_F.y).length() < 40 else 0.0) - o.open) * minf(1, dt * 4)
	if HELI.x_.where != "volo" and HELI.x_.rpm > 0: HELI.x_.rpm = maxf(0, HELI.x_.rpm - dt * .5); HELI.x_.rot += dt * HELI.x_.rpm * 38
func osp_act() -> bool:
	if dlg_open: return false
	var near := func(x: float, y: float, r: float) -> bool: return Vector2(player.x - x, player.y - y).length() < r
	if player.in_car and player.in_car.heli:
		var h: E = player.in_car
		if h.x_.fly and not h.x_.land: set_act("ATTERRA", heli_land); return true
		if not h.x_.fly: set_act("DECOLLA", heli_takeoff); return true
		set_act(""); return true
	if INT:
		if INT.get("osp") and INT.has("floorN") and near.call(LIFT_F.x, LIFT_F.y, 24): set_act("ASCENSORE", open_lift); return true
		if INT == H3 and near.call(MANUNTA.x, MANUNTA.y, 30): set_act("PARLA", talk_manunta); return true
		if INT == H3 and H3.has("studioDoor") and near.call(H3.studioDoor.x - 12, H3.studioDoor.y, 22):
			set_act("STUDIO", func() -> void:
				INT = LAB; var sp := int_safe_spot(100, 158); player.x = sp.x; player.y = sp.y; player.a = -PI / 2; cam_x = player.x; cam_y = player.y; sfx("door"); show_district(LAB.name)
				dopo_timer(.4, func() -> void: say([["manunta", BT.manunta.forgia]]))); return true
		if INT == ROOF and HELI.x_.where == "tetto" and near.call(130, 96, 70):
			set_act("PILOTA", func() -> void:
				if not has_item("chiavi") and not sq_fatte.has("moscone") and not (QST and QST.id == "moscone"): say([["narr", "Il prototipo del dottor Manunta, «Su moscone». Il quadro è spento e la chiave non c'è. Sul cruscotto un biglietto: «Le chiavi stanno al sicuro, nel mio studio. Firmato: il genio»."]]); return
				heli_board_roof()); return true
		if INT == LAB and not has_item("chiavi") and near.call(KEYHOOK.x, KEYHOOK.y, 22):
			set_act("PRENDI", func() -> void:
				add_item("chiavi"); OSP.chiavi = 1; ls_set(LS_OSP, OSP); sfx("pick"); tone(1800, .08, "triangle", .08); banner("Chiavi del moscone", "Ora sali sul tetto: scale in fondo a sinistra del 3° piano", 2600)); return true
		if INT == POLI and near.call(58, 52, 26):
			set_act("SPORTELLO", func() -> void: say([["agente", "Buongiorno. Per denunce e documenti prenda il numero e attenda il suo turno."], ["agente", "Se invece è qui per la cauzione... è già tutto a posto. Buona giornata."]])); return true
		if INT.get("kind") == "pizzeria" and not ORG.on and near.call(ALESSIA.x + 14, ALESSIA.y, 26): set_act("PARLA", talk_alessia); return true
		return false
	if not player.in_car:
		if near.call(RAI.x, RAI.y, 40): set_act("PARLA", talk_rai); return true
		if HELI.x_.where == "world" and near.call(HELI.x, HELI.y, 70): set_act("PILOTA", func() -> void: heli_board_world(HELI)); return true
	return false
func osp_draw(x: Ctx) -> void:
	if vis(RAI): x.save(); x.translate(RAI.x, RAI.y); x.rotate(RAI.a); draw_person(x, RAI_LOOK, {walk = 0.0, a = RAI.a, siede = RAI.get("siede", false)}); x.restore()
func osp_draw_top(x: Ctx) -> void:
	draw_heli_world(x); heli_cps_draw(x); imb_draw(x); x.text_align = 1; x.text_baseline = 1
	if sq_open() and not SIDE and not QST and (not sq_fatte.has("copuletas") or not sq_fatte.has("furbu")) and Vector2(RAI.x - cam_x, RAI.y - cam_y).length() < 900: excl(x, RAI.x, RAI.y - 24)
	if Vector2(RAI.x - cam_x, RAI.y - cam_y).length() < 500 and not testo3d("Rai", RAI.x, RAI.y, "nome", "#f0913f"):
		x.font("800 8px Rubik, sans-serif"); x.line_width = 3; x.stroke_style = "rgba(0,0,0,.8)"; x.stroke_text("Rai", RAI.x, RAI.y + 16); x.fill_style = "#f0913f"; x.fill_text("Rai", RAI.x, RAI.y + 16)
## fumetto di Rai in coordinate dello schermo
func osp_draw_screen(x: Ctx, w: float, h: float) -> void:
	if INT or not RAI.bub: return
	var z := cam_z; var px: float = (RAI.x - cam_x) * z + w / 2; var py: float = (RAI.y - cam_y) * z + h / 2
	var c3 = get("c3d")
	if vista3d.has_area() and c3 and c3.attiva:  # G0.11: sopra la testa del Rai 3D
		var s: Vector2 = c3.a_schermo(RAI.x, RAI.y, c3.TESTA, Vector2(w, h)); px = s.x; py = s.y; z = 0.0
	if px < -60 or py < -60 or px > w + 60 or py > h + 60: return
	x.font("600 13px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1
	var L := wrap_t(x, RAI.bub, minf(250, w - 40)); var bw := 0.0
	for l in L: bw = maxf(bw, x.measure_text(l))
	bw += 18; var bh := L.size() * 17 + 12.0
	var bx := clamp_(px, bw / 2 + 8, w - bw / 2 - 8); var by := clamp_(py - 22 * z - bh / 2 - 10, bh / 2 + 70, h - bh / 2 - 8)
	x.global_alpha = minf(1, RAI.bubT * 2); x.fill_style = "rgba(250,247,240,.97)"; rrc(x, bx - bw / 2, by - bh / 2, bw, bh, 10)
	var tx := clamp_(px, bx - bw / 2 + 14, bx + bw / 2 - 14)
	x.begin_path(); x.move_to(tx - 7, by + bh / 2 - 1); x.line_to(tx + 7, by + bh / 2 - 1); x.line_to(tx, by + bh / 2 + 9); x.fill()
	x.fill_style = "#e8762c"; x.font("800 10px Rubik, sans-serif"); x.fill_text("RAI", bx - bw / 2 + 18, by - bh / 2 + 1); x.fill_style = "#1b1b1e"; x.font("600 13px Rubik, sans-serif")
	for i in L.size(): x.fill_text(L[i], bx, by - bh / 2 + 14 + i * 17)
	x.global_alpha = 1
## la sbarra di Rai: si alza quando arriva una macchina (le strade vere dell'ospedale la rifanno come sbTick)
func sb_tick(dt: float) -> void:
	var car_near := false
	for k in cars:
		if absf(k.x - SB.x) < 260 and absf(k.y - SB.y) < 260 and Vector2(k.x - SB.x, k.y - SB.y).length() < 170: car_near = true; break
	SB.open += ((1.0 if car_near else 0.0) - SB.open) * minf(1, dt * (3.0 if car_near else 1.2))
## tetto del padiglione principale (0.25): piatto, grigio cemento, bordo rialzato, impianti e l'eliporto con la H
var ROOF_B: F = null
func _tetto_eliporto() -> void:
	var gi := int(PAD.y / BCS) * BGW + int(PAD.x / BCS)
	for f: F in bgrid.get(gi, []):
		if f.L == 4 and pip(f.p, PAD.x, PAD.y): ROOF_B = f; break
	if not ROOF_B: return
	var f := ROOF_B; var Rn := Srnd.new(17); var units: Array = []; var stains: Array = []
	for i in 14: stains.append([f.cx + (Rn.n() - .5) * f.hl * 1.6, f.cy + (Rn.n() - .5) * f.hw * 1.6, 10 + Rn.n() * 22])
	for k in 40:
		if units.size() >= 7: break
		var u := (Rn.n() - .5) * 2 * (f.hl - 14); var v := (Rn.n() - .5) * 2 * (f.hw - 12); var x := f.cx + cos(f.ang) * u - sin(f.ang) * v; var y := f.cy + sin(f.ang) * u + cos(f.ang) * v
		var big := Rn.n() < .5
		if Vector2(x - PAD.x, y - PAD.y).length() > 100 and pip(f.p, x, y) and pip(f.p, x + 12, y + 12) and pip(f.p, x - 12, y - 12): units.append([x, y, big])
	f.flat = func(c: Ctx, ff: F) -> void:
		c.fill_style = "#9c9d99"; c.fill_path(ff.pv); c.save(); c.clip_path(ff.pv)
		c.stroke_style = "#c4c2ba"; c.line_width = 10; c.stroke_path(ff.pv, true); c.stroke_style = "rgba(0,0,0,.18)"; c.line_width = 2; c.stroke_path(ff.pv, true)
		c.global_alpha = .07; c.fill_style = "#000"
		for s in stains: c.circle(s[0], s[1], s[2])
		c.global_alpha = 1
		for un in units:
			var x: float = un[0]; var y: float = un[1]; var w := 20.0 if un[2] else 14.0; var h := 14.0 if un[2] else 10.0
			c.fill_style = "rgba(0,0,0,.28)"; c.fill_rect(x - 8, y - 5, w, h); c.fill_style = "#d6d8da"; c.fill_rect(x - 10, y - 7, w, h)
			c.stroke_style = "#8a8f96"; c.line_width = .8; c.stroke_rect(x - 10, y - 7, w, h); c.stroke_style = "#6c7177"; c.begin_path(); c.arc(x - 10 + w / 2, y - 7 + h / 2, 5.0 if un[2] else 3.5, 0, 6.283); c.stroke()
		if units.size() > 1:
			c.stroke_style = "#7d8288"; c.line_width = 2; c.begin_path(); c.move_to(units[0][0], units[0][1]); c.line_to(units[0][0], units[1][1]); c.line_to(units[1][0], units[1][1]); c.stroke()
		c.restore()
		c.fill_style = "#7b7d7a"; c.circle(PAD.x, PAD.y, 78); c.stroke_style = "#f2f2ee"; c.line_width = 5; c.begin_path(); c.arc(PAD.x, PAD.y, 70, 0, 6.283); c.stroke()
		c.fill_style = "#f2f2ee"; c.font("900 72px Rubik, sans-serif"); c.text_align = 1; c.text_baseline = 1; c.fill_text("H", PAD.x, PAD.y + 4)
		c.fill_style = "#f2c230"
		for k in 12: var a := k * .5236; c.circle(PAD.x + cos(a) * 78, PAD.y + sin(a) * 78, 2.4)
func osp_marks() -> Array:
	var m: Array = []
	if not sq_open(): return m
	if not sq_fatte.has("copuletas") or not sq_fatte.has("furbu"): m.append(RAI)
	if not sq_fatte.has("moscone"): m.append(OSP_DOOR)
	if not sq_fatte.has("origas") or not sq_fatte.has("imbriagos"):
		for p in POIS:
			if p.get("custom") == "pizzeria":
				var d = door_of(p); m.append(d if d else p); break
	return m
## pannelli: ascensore, radio, serata da Supio (disegnati dall'HUD)
func osp_overlay(hud) -> void:
	var x: Ctx = hud.x; var W_: float = hud.W; var H_: float = hud.H
	if radio_st:
		var now := Time.get_ticks_msec(); var r: Dictionary = radio_st
		var a := clampf((now - r.da) / 350.0, 0, 1)
		if now > r.fino: a = clampf(1 - (now - r.fino) / 350.0, 0, 1)
		if a <= 0 and now > r.fino: radio_st = null
		else:
			var w := minf(W_ * .88, 420.0); var L: Array = hud.a_capo(r.t, "500 13px Rubik", w - 24); var h := 8 + 15 + L.size() * 17.5 + 8
			x.global_alpha = a; var ry: float = 58 + hud.ins.y - 30 * (1 - a)
			hud.rr(Rect2(W_ / 2 - w / 2, ry, w, h), 12, "rgba(10,24,18,.92)", "#9fe0c0")
			hud.t("📻 " + r.who, W_ / 2 - w / 2 + 12, ry + 8 + 7, "700 11px Rubik", "#9fe0c0", 0, 1)
			for i in L.size(): hud.t(L[i], W_ / 2 - w / 2 + 12, ry + 8 + 15 + i * 17.5 + 8, "500 13px Rubik", "#e8fff4", 0, 1)
			x.global_alpha = 1
	if sera:
		x.fill_style = "rgba(20,10,40,.35)"; x.fill_rect(0, 0, W_, H_)
	if ORG.on and not dlg_open: _origas_ui(hud)
	if lift_open:
		hud._velo()
		var w := minf(W_ * .92, 420.0); var righe: Array = []
		for k in 4:
			var cur: bool = INT and INT.get("floorN") == k
			righe.append({h = 50.0, draw = func(px: float, py: float, cw: float) -> void:
				var r := Rect2(px, py, cw, 43); hud.rr(r, 10, "#3a3f46" if cur else "#22252a", hud.LINE); hud.t(LIFT_NOMI[k], px + 12, py + 21, "700 14px Rubik", hud.MUTED if cur else hud.FG, 0, 1)
				hud.hit(r, func(_p) -> void: lift_go(k))})
		righe.append({h = 52.0, draw = func(px: float, py: float, cw: float) -> void: hud.bottone(Rect2(px, py + 6, cw, 43), "Resto qui", func(_p) -> void: close_lift())})
		hud.scheda("ascensore", w, "Ascensore", righe)
func _origas_ui(hud) -> void:
	var x: Ctx = hud.x; var W_: float = hud.W; var H_: float = hud.H
	var p = ORG.ph
	var ph_h := 0.0; var ph_lines: Array = []
	if p:
		var tx: String = p.P.testo
		for k in p.P.buchi.size():
			var rep := "_____"
			if k < p.ch.size(): rep = p.ch[k].w
			tx = tx.replace("{" + str(k) + "}", rep)
		ph_lines = hud.a_capo(tx, "600 16px Rubik", W_ - 48)
		ph_h = 8 + 14 + ph_lines.size() * 22.4 + 10 + (38.0 if p.opts.size() else 0.0) + (22.0 if p.extra != "" else 0.0) + 8
	var bars_h := 3 * 15.0
	var h = 10 + bars_h + 8 + 18 + 8 + (ph_h + 8 if p else 0.0) + 46 + 12 + hud.ins.w
	var y0: float = H_ - h
	var g := Ctx.linear(0, y0, 0, y0 + h * .18); g.add_color_stop(0, "rgba(10,6,12,0)"); g.add_color_stop(1, "rgba(10,6,12,.92)")
	x.fill_style = g; x.fill_rect(0, y0, W_, h); hud.hit(Rect2(0, y0, W_, h), func(_p) -> void: pass)
	var y := y0 + 10
	for b in [["DIVERTIMENTO", ORG.fun / 100.0, "#ff8fb0"], ["SOSPETTO", ORG.sus / 100.0, "#ff4a3d"], ["SBRONZA", ORG.drunk, "#f2b632"]]:
		hud.t(b[0], 12, y + 6, "600 11px Rubik", "#f4ecf2", 0, 1)
		hud.rr(Rect2(110, y + 1.5, W_ - 122, 9), 5, "rgba(255,255,255,.12)")
		if b[1] > 0: hud.rr(Rect2(110, y + 1.5, (W_ - 122) * b[1], 9), 5, b[2])
		y += 15
	y += 8; hud.t(ORG.ale, 12, y + 9, "600 13px Rubik", "#ffc4d6", 0, 1); y += 26
	if p:
		hud.rr(Rect2(12, y, W_ - 24, ph_h), 12, "rgba(255,255,255,.07)", "rgba(255,143,176,.4)")
		hud.t("DAL TAVOLO IN FONDO…", 22, y + 14, "600 10px Rubik", "#c9a7ff", 0, 1)
		var yy := y + 22
		for l in ph_lines: hud.t(l, 22, yy + 11, "600 16px Rubik", "#f4ecf2", 0, 1); yy += 22.4
		if p.res <= 0:
			hud.rr(Rect2(22, yy + 2, W_ - 44, 4), 2, "rgba(255,255,255,.12)"); hud.rr(Rect2(22, yy + 2, (W_ - 44) * p.t / maxf(.01, p.T), 4), 2, "#c9a7ff")
		yy += 10
		var bx := 22.0
		for i in p.opts.size():
			var o: String = p.opts[i]; var bw: float = hud.tw(o, "700 14px Rubik") + 24; var r := Rect2(bx, yy, bw, 34)
			hud.rr(r, 10, "#2a2230", "rgba(255,255,255,.25)"); hud.t(o, r.get_center().x, r.get_center().y, "700 14px Rubik", "#fff", 1, 1)
			hud.hit(r, func(_p) -> void: scegli_parola(i)); bx += bw + 6
		if p.opts.size(): yy += 38
		if p.extra != "": hud.t(p.extra, 22, yy + 10, "600 14px Rubik", "#7be38f" if p.extra.begins_with("✔") else "#f2b632", 0, 1)
		y += ph_h + 8
	var aw := (W_ - 24 - 18) / 4
	var acts := [["🍺 Bevi", "bevi"], ["💃 Balla", "balla"], ["🥂 Brinda", "brinda"], ["💬 Parla", "chiacchiera"]]
	for i in 4:
		var r := Rect2(12 + i * (aw + 6), y, aw, 42)
		hud.rr(Rect2(r.position + Vector2(0, 3), r.size), 12, "#000"); hud.rr(r, 12, "#ff8fb0", "#000", 2); hud.t(acts[i][0], r.get_center().x, r.get_center().y, "800 13px Rubik", "#1b0b12", 1, 1)
		hud.hit(r, func(_p) -> void: org_act(acts[i][1]))
func btn_visibile(n: String) -> bool:
	if sera and n != "act": return false
	return super(n)
func joy_attivo() -> bool: return super() and not sera
## effetto sbronza della serata da Supio: la scena ondeggia (nella web app anche sfocatura e colori)
func camera_rot() -> float:
	var d: float = ORG.drunk if ORG.on else 0.0
	return deg_to_rad(sin(time * 1.3) * d * 2.2) if d > .05 else 0.0
func camera_scala() -> float:
	var d: float = ORG.drunk if ORG.on else 0.0
	return 1 + d * .05 if d > .05 else 1.0
