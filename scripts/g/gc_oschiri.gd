extends "res://scripts/g/gb_notte.gd"
## oschiri.js (0.23–0.24): Oschiri, il paese di Vicky. Dopo la missione 1 la trovi al bar pizzeria Rosso 27 col "!".
## Bachisia (inventata) porta lì il furgone e le panadas; contro gli scagnozzi del Commendatore (inventati):
## Su furgone furadu (indizi, casa di campagna, furgone col carico), Sas consegnas (4 consegne, timer per tratta sulla strada
## più breve, inseguitori da seminare), Su magasinu (magazzino in campagna, casse, il foglio). Battute in battute.json → oschiri.

var BO: Dictionary
var OSC := {}
const OSC_IDS := ["furgone", "consegnas", "magasinu"]
var BACHISIA_LOOK := {sex = "f", skin = 1, hairHex = "#3b2414", hs = "raccolti", shirtHex = "#f1ede4", top = "maglietta", bottom = "gonna", pants = 0, width = 1.05, h = .95}
var GAVINU_LOOK := {}
var MAGI := {}
const MAG_PICK := [{x = 80.0, y = 110.0}, {x = 150.0, y = 150.0}, {x = 60.0, y = 160.0}]
const MAG_FOGLIO := {x = 180.0, y = 35.0}
const CONS_VMED := 19.0  # m/s di media: il furgone fa 33 m/s in rettilineo
const CONS_EXTRA := 8.0  # secondi per partire e frenare

func _omp(id: String) -> Dictionary:
	var v: Array = P(id); return {x = v[0] * PXM, y = v[1] * PXM}
func dopo_core() -> void:
	super()
	BO = BT.oschiri
	OSC = {vicky = _omp("npc.vicky"), lab = _omp("osc.lab"), gavinu = _omp("npc.gavinu"), gomme = _omp("osc.gomme"), panada = _omp("osc.panada"), casa = _omp("osc.casa"), mag = _omp("osc.magazzino"), cons = []}
	var nomi := ["Tziu Gavinu, vicino a San Demetrio", "la festa di Santo Stefano", "Tzia Maddalena", "un viaggiatore alla stazione"]
	for i in 4: var c := _omp("osc.consegna" + str(i + 1)); c.n = nomi[i]; OSC.cons.append(c)
	var e := _omp("etichetta.stazione_oschiri"); LBL.append({t = "Stazione di Oschiri", x = e.x, y = e.y})
	SPEAKERS.bachisia = {n = "Bachisia", c = "#f2d08a"}; SPEAKERS.gavinu = {n = "Tziu Gavinu", c = "#9fd38a"}; SPEAKERS.cliente = {n = "Cliente", c = "#e8b86a"}
	ITEMS.panadas = {n = "Panadas di Bachisia", ic = "🥟", d = "Una panada e torni come nuovo: +40 salute."}
	ITEMS.casse = {n = "Casse di panadas", ic = "📦", d = "Le ultime casse di Bachisia, rubate dai Corvos."}
	GAVINU_LOOK = vecchio({sex = "m", skin = 2, hairHex = "#9a9a9a", hs = "pelato", shirtHex = "#4a4a3a", top = "giubbotto", pants = 2, beard = "corta"})
	# il magazzino: interno con le casse e il foglio
	MAGI = {id = "magasinu", osp = 1, act = 1, name = "Magazzino in campagna", w = 230.0, h = 200.0, floors = [{r = [0, 0, 230, 200], c = "#7d776c", tile = 20}, {r = [150, 10, 70, 60], c = "#6c665c", tile = 10}],
		walls = [[146, 10, 4, 60]], solids = [], chairs = [], npcs = [], svc = [], stairs = [], signs = [], steps = [], door = {x = 115, w = 44}, spawn = [115, 186]}
	for s in [[[8, 8, 30, 60], "scaffaleM"], [[8, 120, 26, 60], "scaffaleM"], [[60, 20, 34, 24], "cassaM"], [[196, 120, 28, 40], "cassaM"], [[160, 24, 40, 22], "tavoloM"]]: MAGI.solids.append({r = s[0], k = s[1]})
	MAGI.steps.append({r = [93, 190, 44, 10], t = "↓ esci", door = 1}); MAGI.signs.append({x = 180, y = 84, t = "Ufficio", sm = 1})

func o_lines(k: String) -> Array:
	var out: Array = []
	for l in BO[k]: out.append([l[0], fill(l[1])])
	return out
func o_spot(k: String) -> Dictionary:
	var o: Dictionary = OSC[k]
	if not o.has("s"): o.s = free_spot_near(o.x, o.y)
	return o.s
func o_road(k: String) -> Dictionary:
	var o: Dictionary = OSC[k]
	if not o.has("s"):
		var r = nearest_road_point(o.x, o.y); o.s = {x = r[0], y = r[1]} if r else free_spot_near(o.x, o.y)
	return o.s
func o_next() -> String:
	for id in OSC_IDS:
		if not sq_fatte.has(id): return id
	return ""
func o_mine() -> bool: return QST != null and OSC_IDS.has(QST.id)
func o_near(p, r: float) -> bool: return p != null and Vector2(p.x - player.x, p.y - player.y).length() < r
static func car_sp(c: E) -> float: return Vector2(c.vx, c.vy).length()

## il furgone di Bachisia: un'auto vera, che non sparisce quando ti allontani
func o_van(p: Dictionary, a := 0.0) -> E:
	var c := make_car(p.x, p.y, a, "", "#f1ede4"); c.model = "furgone"; c.keep = true; c.x_["bach"] = 1; c.max = 330; cars.append(c); return c
func o_van_at_lab() -> E:
	var r = nearest_road_point(OSC.lab.x, OSC.lab.y); return o_van({x = r[0], y = r[1]} if r else free_spot_near(OSC.lab.x + 40, OSC.lab.y), 0)
## carico: cala quando sbatti (frenata brusca) o corri fuori strada
func o_carico(q: Dictionary, dt: float) -> void:
	var c = player.in_car
	if c != q.van: q.lastSp = 0.0; return
	var s := car_sp(c); var hit := 0.0
	if q.lastSp - s > 110: hit = (q.lastSp - s) / 6
	q.lastSp = s
	if s > 260 and not on_road_at(c.x, c.y): hit += dt * 5
	if hit > 0:
		q.carico = maxf(0, q.carico - hit)
		if hit > 2 and time - q.get("warn", -99.0) > 1.2: q.warn = time; banner("Attento alle panadas!", "Carico " + str(roundi(q.carico)) + "%", 1200); sfx("hit")

## inseguitori: auto scure che ti vengono addosso (stessa guida delle volanti, senza stelle)
func ai_goon(c: E, dt: float) -> Dictionary:
	var w := wanted; wanted = maxi(1, w); var r := ai_police(c, dt); wanted = w; return r
func o_goons(n: int) -> void:
	var q: Dictionary = QST; if not q.has("goons"): q.goons = []
	q.lost = 0.0
	for i in n:
		var pts := edge_points_near(player.x, player.y, 650, 1200, func(E_: Edge) -> bool: return E_.drive != 0)
		if pts.is_empty(): break
		var pk: Array = pick(pts); var E_ := EDGES[pk[0]]; var kk := clampi(int(pk[1]), 1, E_.n - 1)
		var c := make_car(E_.p[2 * kk], E_.p[2 * kk + 1], atan2(player.y - E_.p[2 * kk + 1], player.x - E_.p[2 * kk]), "goon", "#1b1b1f"); c.model = "berlina"; c.acc = 470; c.max = 360; cars.append(c); q.goons.append(c)
	if q.goons.size(): banner("Ti stanno seguendo!", "Seminali senza rovinare il carico", 2400)
	sfx("grunt")
func o_goons_tick(q: Dictionary, dt: float) -> void:
	if not q.has("goons") or q.goons.is_empty(): return
	q.goons = q.goons.filter(func(c) -> bool: return cars.has(c))
	var far := true
	for c in q.goons:
		if Vector2(c.x - player.x, c.y - player.y).length() <= 1700: far = false
	q.lost = q.lost + dt if far else 0.0
	if q.goons.is_empty() or q.lost > 4:
		for c in q.goons: cars.erase(c)
		q.goons = []; banner("SEMINATI!", "Avanti con le consegne", 1800); sfx("pick")
## scagnozzi a piedi
func o_foes(c: Dictionary, n: int, capo := false) -> void:
	foes.clear()
	for i in n:
		var p := free_spot_near(c.x + cos(i * 2.4) * 50, c.y + sin(i * 2.4) * 50); var f := make_foe(p.x, p.y)
		f.look = CORVO_LOOK.duplicate(); f.look.skin = (i * 3) % 4; f.x_["bandana"] = "#1b1b1f"
		if capo and i == 0: f.hp = 130; f.max_hp = 130; f.look.width = 1.25; f.look.shirtHex = "#5a1e1e"
		foes.append(f)
func o_foes_down() -> bool:
	for f in foes:
		if f.state != "dead": return false
	return true

func draw_furniture(x: Ctx, o: Dictionary) -> bool:
	var r: Array = o.r; var ox: float = r[0]; var oy: float = r[1]; var w: float = r[2]; var h: float = r[3]
	match o.k:
		"cassaM":
			var i := 0.0
			while i < w:
				var j := 0.0
				while j < h:
					x.fill_style = "rgba(0,0,0,.3)"; x.fill_rect(ox + i + 2, oy + j + 2, 12, 10); x.fill_style = "#b98a52"; x.fill_rect(ox + i, oy + j, 12, 10)
					x.stroke_style = "#6d4b25"; x.line_width = .8; x.stroke_rect(ox + i, oy + j, 12, 10); x.begin_path(); x.move_to(ox + i, oy + j); x.line_to(ox + i + 12, oy + j + 10); x.stroke(); j += 12
				i += 14
			return true
		"scaffaleM":
			x.fill_style = "#4a4a4e"; x.fill_rect(ox, oy, w, h); x.fill_style = "#6a6a70"
			var j := 4.0
			while j < h: x.fill_rect(ox + 2, oy + j, w - 4, 3); j += 12
			x.fill_style = "#8d6a3e"; j = 8.0
			while j < h: x.fill_rect(ox + 4, oy + j, w - 10, 4); j += 12
			return true
		"tavoloM":
			x.fill_style = "rgba(0,0,0,.3)"; x.fill_rect(ox + 3, oy + 3, w, h); x.fill_style = "#6b4a33"; x.fill_rect(ox, oy, w, h); x.fill_style = "#4a3424"; x.fill_rect(ox, oy + h - 3, w, 3); return true
	return super(x, o)
func o_crate(x: Ctx, px: float, py: float, glow: bool) -> void:
	x.fill_style = "rgba(0,0,0,.3)"; x.fill_rect(px - 6, py - 4, 14, 12); x.fill_style = "#d9b27a"; x.fill_rect(px - 7, py - 6, 14, 12); x.stroke_style = "#7a5530"; x.line_width = .8; x.stroke_rect(px - 7, py - 6, 14, 12)
	x.fill_style = "#c0392b"; x.font("800 4px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_text("PANADAS", px, py)
	if glow: x.stroke_style = Color(242 / 255.0, 182 / 255.0, 50 / 255.0, .5 + .4 * sin(time * 5)); x.line_width = 1.2; x.stroke_rect(px - 9, py - 8, 18, 16)
func o_draw_foes(x: Ctx) -> void:
	for f in foes:
		x.save(); x.translate(f.x, f.y); x.rotate(f.a)
		if f.state == "dead": x.fill_style = f.look.shirtHex; x.fill_rect(-8, -5, 14, 10); x.fill_style = "#1b1b1f"; x.circle(9, 0, 4); x.restore(); continue
		if f.hurt > 0: x.global_alpha = .6
		draw_person(x, f.look, {walk = f.walk, atk = .15 if f.wind > 0 else f.atk, weapon = 2, bandana = f.x_.get("bandana", ""), a = f.a, chi = f}); x.global_alpha = 1; x.restore()
		var w := 22.0; x.fill_style = "rgba(0,0,0,.6)"; x.fill_rect(f.x - w / 2 - 1, f.y - 19, w + 2, 5); x.fill_style = "#ff4a3d"; x.fill_rect(f.x - w / 2, f.y - 18, w * maxf(0, f.hp / f.max_hp), 3)
func osp_draw_int(x: Ctx, I: Dictionary) -> void:
	super(x, I)
	if I != MAGI: return
	var q = QST if o_mine() and QST.id == "magasinu" else null
	if q:
		for i in 3:
			if not q.got[i]: o_crate(x, MAG_PICK[i].x, MAG_PICK[i].y, q.st >= 2)
		if not q.foglio:
			x.fill_style = "#f4f1e8"; x.save(); x.translate(MAG_FOGLIO.x, MAG_FOGLIO.y); x.rotate(.2); x.fill_rect(-4, -5, 8, 10); x.fill_style = "#c0392b"; x.circle(1.5, 2.5, 1.4); x.restore()
	o_draw_foes(x)

# ------------------------------------------------------------------ Vicky e le missioni
func talk_vicky() -> void:
	var n := o_next()
	if QST:
		if o_mine(): say([["vicky", fill("Allora? Il furgone di Bachisia non si ritrova da solo, {nome}!" if QST.id == "furgone" else ("Le panadas si freddano! Corri!" if QST.id == "consegnas" else "Il magazzino è verso ovest. Stai attento."))]])
		else: banner("Hai già un lavoretto", "Finisci prima quello", 1800)
		return
	if n == "": say([["vicky", fill(pick(BO.vicky_dopo))]]); return
	if not sq_fatte.has("vicky_visto"): sq_fatte.vicky_visto = 1; ls_set(DEMO_SEC, sq_fatte); say(o_lines("vicky_saluto"), talk_vicky); return
	if n == "furgone":
		say(o_lines("furto"), func() -> void: QST = {id = "furgone", st = 0, carico = 100.0, lastSp = 0.0}; SIDE = {demo = 1, t = "Su furgone furadu", text = "Parla con Tziu Gavinu, vicino alla chiesa", target = o_spot("gavinu")}; sfx("pick"))
	elif n == "consegnas":
		say(o_lines("consegne_inizio").filter(func(l) -> bool: return l[0] == "vicky"), func() -> void:
			QST = {id = "consegnas", st = 0, k = 0, carico = 100.0, lastSp = 0.0, soldi = 0, late = "Le panadas si sono freddate: riprova"}
			SIDE = {demo = 1, t = "Sas consegnas", text = "Bachisia ti aspetta al Rosso 27 con il furgone", target = o_spot("lab")}; sfx("pick"))
	elif n == "magasinu":
		say(o_lines("magasinu_inizio"), func() -> void: QST = {id = "magasinu", st = 0, got = [0, 0, 0], foglio = 0}; SIDE = {demo = 1, t = "Su magasinu", text = "Vai al magazzino in campagna, verso ovest", target = o_spot("mag")}; sfx("pick"))
func cons_text() -> void:
	var q: Dictionary = QST; var c: Dictionary = OSC.cons[q.k]
	SIDE.text = "Consegna " + str(q.k + 1) + "/4: " + c.n + " · carico " + str(roundi(q.carico)) + "%" + (" · seminali!" if q.has("goons") and q.goons.size() else "")
## lunghezza in metri della strada più breve (A* sul grafo delle strade); linea d'aria × 1,4 se A* non trova la via
func road_len(a: Dictionary, b: Dictionary) -> float:
	var s := nearest_drive_node(a.x, a.y); var t := nearest_drive_node(b.x, b.y); var w = astar(s, t)
	if not w: return Vector2(b.x - a.x, b.y - a.y).length() * 1.4 / PXM
	var l := 0.0; var px := NODES[2 * s]; var py := NODES[2 * s + 1]
	for i in range(0, w.size(), 2): l += Vector2(w[i] - px, w[i + 1] - py).length(); px = w[i]; py = w[i + 1]
	return l / PXM
## timer di ogni tratta: riparte a ogni consegna
func cons_leg() -> void:
	var q: Dictionary = QST; var c: Dictionary = OSC.cons[q.k]
	if not c.has("s"): var r = nearest_road_point(c.x, c.y); c.s = {x = r[0], y = r[1]} if r else free_spot_near(c.x, c.y)
	var T := roundf(road_len({x = player.x, y = player.y}, c.s) / CONS_VMED + CONS_EXTRA)
	SIDE.target = c.s; SIDE.timer = T; SIDE.max = T; cons_text()

func osc_tick(dt: float) -> void:
	if not o_mine(): return
	var q: Dictionary = QST
	if q.id == "furgone":
		if q.st == 3:
			if not q.get("van") and o_near(OSC.casa, 2400):
				var r = nearest_road_point(OSC.casa.x, OSC.casa.y); q.van = o_van({x = r[0], y = r[1]} if r else free_spot_near(OSC.casa.x, OSC.casa.y), 1.2); o_foes(o_spot("casa"), 4)
			if q.get("van") and not q.get("met") and o_near(OSC.casa, 260) and not INT: q.met = 1; say(o_lines("casa"))
			if q.get("van") and q.get("met") and o_foes_down(): q.st = 4; SIDE.text = "Prendi il furgone di Bachisia"; SIDE.target = q.van; sfx("pick")
		elif q.st == 4:
			SIDE.target = q.van
			if player.in_car == q.van: q.st = 5; say(o_lines("furgone_preso")); SIDE.target = o_spot("lab")
		elif q.st == 5:
			o_carico(q, dt); SIDE.text = "Riporta il furgone da Bachisia, al Rosso 27 · carico " + str(roundi(q.carico)) + "%"
			if q.carico <= 0: sq_fail("Le panadas sono distrutte", "Il furgone è arrivato vuoto: riprova"); return
			if player.in_car == q.van and o_near(SIDE.target, 80) and car_sp(q.van) < 60:
				var m := 60 + roundi(q.carico * .9); q.van.keep = false; say(o_lines("furto_fine"), func() -> void: sq_done("furgone", m, "Su furgone furadu")); q.st = 6
	elif q.id == "consegnas":
		if q.st == 0 and o_near(SIDE.target, 50):
			q.st = 1; say(o_lines("consegne_inizio").filter(func(l) -> bool: return l[0] != "vicky"), func() -> void: q.van = o_van_at_lab(); SIDE.text = "Sali sul furgone"; SIDE.target = q.van)
		elif q.st == 1 and q.get("van"):
			SIDE.target = q.van
			if player.in_car == q.van: q.st = 2; cons_leg()
		elif q.st == 2:
			o_carico(q, dt); o_goons_tick(q, dt); cons_text()
			if q.carico <= 0: sq_fail("Le panadas sono distrutte", "Troppe botte: riprova"); return
			if player.in_car == q.van and o_near(SIDE.target, 70) and car_sp(q.van) < 70:
				var m := 25 + roundi(q.carico * .35); q.soldi += m; give_money(m, "Consegna"); sfx("pick")
				say([["cliente", fill(BO.consegna_ok[q.k % BO.consegna_ok.size()])]]); q.k += 1
				if q.k >= 4:
					for c in q.get("goons", []): cars.erase(c)
					q.van.keep = false; q.st = 3; SIDE.text = "Torna da Bachisia al Rosso 27"; SIDE.target = o_spot("lab"); SIDE.erase("timer")
				else:
					cons_leg()
					if q.k == 1 or q.k == 3: o_goons(2)
		elif q.st == 3 and o_near(SIDE.target, 60) and (not player.in_car or car_sp(player.in_car) < 60):
			q.st = 4; say(o_lines("consegne_fine"), func() -> void: sq_done("consegnas", 40, "Sas consegnas"))
	elif q.id == "magasinu":
		if INT == MAGI:
			if q.st == 0: q.st = 1; o_foes({x = 115, y = 90}, 5, true); say(o_lines("magasinu_dentro")); SIDE.text = "Sconfiggi gli scagnozzi"
			if q.st == 1 and o_foes_down(): q.st = 2; SIDE.text = "Prendi le casse di Bachisia e guarda sul tavolo"; sfx("pick")
		if q.st == 3 and not INT:
			SIDE.text = "Riporta le casse a Bachisia, al Rosso 27"; SIDE.target = o_spot("lab")
			if o_near(SIDE.target, 60) and (not player.in_car or car_sp(player.in_car) < 60):
				q.st = 4; remove_item("casse", 3)
				say(o_lines("magasinu_fine"), func() -> void:
					add_item("panadas", 5); sq_done("magasinu", 120, "Su magasinu")
					dopo_timer(3.8, func() -> void: banner("CONTINUA NEL GIOCO COMPLETO", "Il Commendatore ha messo gli occhi su Oschiri", 5200)))
func osc_act() -> bool:
	var foot: bool = not player.in_car; var q = QST if o_mine() else null
	if INT == MAGI and q and q.st == 2:
		for i in 3:
			if not q.got[i] and Vector2(MAG_PICK[i].x - player.x, MAG_PICK[i].y - player.y).length() < 22:
				set_act("PRENDI", func() -> void: q.got[i] = 1; add_item("casse"); sfx("pick"); o_mag_check(q)); return true
		if not q.foglio and Vector2(MAG_FOGLIO.x - player.x, MAG_FOGLIO.y - player.y).length() < 30:
			set_act("LEGGI", func() -> void: q.foglio = 1; say(o_lines("foglio"), func() -> void: o_mag_check(q))); return true
	if INT or not foot: return false
	if sq_open() and o_near(o_spot("vicky"), 34): set_act("PARLA", talk_vicky); return true
	if q and q.id == "furgone":
		if q.st == 0 and o_near(o_spot("gavinu"), 34):
			set_act("PARLA", func() -> void: say(o_lines("gavinu"), func() -> void: q.st = 1; SIDE.text = "Cerca i segni delle gomme sulla strada"; SIDE.target = o_road("gomme"))); return true
		if q.st == 1 and o_near(o_road("gomme"), 40):
			set_act("ESAMINA", func() -> void: say(o_lines("gomme"), func() -> void: q.st = 2; SIDE.text = "Segui la strada: cerca altre tracce"; SIDE.target = o_road("panada"))); return true
		if q.st == 2 and o_near(o_road("panada"), 40):
			set_act("ESAMINA", func() -> void: say(o_lines("panada"), func() -> void: q.st = 3; SIDE.text = "Trova il furgone nella casa di campagna"; SIDE.target = o_spot("casa"))); return true
	if q and q.id == "magasinu" and q.st < 3 and o_near(o_spot("mag"), 40):
		set_act("ENTRA", func() -> void: enter_interior(MAGI, {x = o_spot("mag").x, y = o_spot("mag").y})); return true
	return false
func o_mag_check(q: Dictionary) -> void:
	if q.got.all(func(v) -> bool: return bool(v)) and q.foglio:
		q.st = 3; SIDE.text = "Esci e riporta le casse a Bachisia"; banner("Casse recuperate", "Riportale a Bachisia, al Rosso 27", 2200)

# ------------------------------------------------------------------ agganci ai sistemi della demo
func osp_tick(dt: float) -> void:
	super(dt); osc_tick(dt); luc_tick(dt)
func osp_act() -> bool: return super() or osc_act() or luc_act()
func osp_marks() -> Array:
	var m := super()
	if sq_open() and not QST and o_next() != "": m.append(OSC.vicky)
	if sq_open() and not QST and not luc_done(): m.append(HANG.door)
	return m
func osp_draw_int_top(x: Ctx, I: Dictionary) -> void:
	super(x, I)
	if I.get("kind") == "hangar" and sq_open() and not QST and not luc_done(): x.text_align = 1; x.text_baseline = 1; excl(x, LUC.x + 26, LUC.y + 2)
func sq_abort() -> void:
	var q = QST
	if q and OSC_IDS.has(q.id):
		foes.clear()
		for c in q.get("goons", []): cars.erase(c)
		if q.get("van"):
			q.van.keep = false
			if player.in_car != q.van: cars.erase(q.van)
		remove_item("casse", 3)
	luc_abort()
	super()
func use_item(k: String) -> void:
	if k != "panadas": super(k); return
	if player.hp >= 100: banner("Sei già in forma", "Tienile per dopo", 1200); return
	remove_item("panadas"); player.hp = minf(100, player.hp + 40); sfx("pick"); banner("Che panada!", "+40 salute", 1200); write_save()
func osp_draw(x: Ctx) -> void:
	super(x)
	if not sq_open() or INT: return
	var v := o_spot("vicky")
	if vis(v): var a := atan2(player.y - v.y, player.x - v.x); x.save(); x.translate(v.x, v.y); x.rotate(a); draw_person(x, STAFF_LOOK.vicky, {walk = 0.0, a = a}); x.restore()
	if o_near(OSC.lab, 1500):
		var b := o_spot("lab")
		if vis(b): x.save(); x.translate(b.x, b.y); x.rotate(PI / 2); draw_person(x, BACHISIA_LOOK, {walk = 0.0, a = PI / 2}); x.restore()
	var q = QST if o_mine() else null
	if not q or q.id != "furgone": return
	if q.st <= 1 and o_near(OSC.gavinu, 1500):
		var g := o_spot("gavinu")
		if vis(g): var a := atan2(player.y - g.y, player.x - g.x); x.save(); x.translate(g.x, g.y); x.rotate(a); draw_person(x, GAVINU_LOOK, {walk = 0.0, a = a}); x.restore()
	if q.st >= 1 and o_near(OSC.gomme, 1500):
		var s := o_road("gomme"); x.stroke_style = "rgba(20,16,12,.55)"; x.line_width = 3
		for o in [-6, 6]: x.begin_path(); x.move_to(s.x - 30, s.y + o); x.quadratic_curve_to(s.x, s.y + o + 8, s.x + 34, s.y + o + 18); x.stroke()
	if q.st >= 2 and q.st < 4 and o_near(OSC.panada, 1500):
		var s := o_road("panada"); x.fill_style = "rgba(0,0,0,.3)"; x.circle(s.x + 8, s.y + 5, 5); x.fill_style = "#d9a55a"; x.begin_path(); x.arc(s.x + 7, s.y + 3, 5, PI, TAU); x.close_path(); x.fill()
		x.stroke_style = "#a5722f"; x.line_width = .8; x.stroke()
func osp_draw_top(x: Ctx) -> void:
	super(x); luc_draw_top(x)
	if not sq_open() or INT or SIDE or o_next() == "": return
	var v := o_spot("vicky"); var b := sin(time * 4) * 2; var px: float = v.x; var py: float = v.y - 24 + b
	x.text_align = 1; x.text_baseline = 1; x.fill_style = "rgba(0,0,0,.35)"; x.circle(px + 1, py + 1, 7); x.fill_style = "#f2b632"; x.circle(px, py, 7)
	x.stroke_style = "#111"; x.line_width = 1.2; x.begin_path(); x.arc(px, py, 7, 0, TAU); x.stroke(); x.fill_style = "#111"; x.font("900 10px Rubik, sans-serif"); x.fill_text("!", px, py + .5)

# ------------------------------------------------------------------ luciennn.js (0.26): Luciennn all'Hangar 07014
## Luciennn è un artista vero di Ozieri, amico di Gem: solo in positivo, è la star del paese. È il DJ dell'Hangar e dà "Sa consolle":
## la sua attrezzatura è in un furgone in panne dall'altra parte del paese; furgoncino, carico, timer, scagnozzi inventati.
## Alla fine l'Hangar si riempie, entri gratis per sempre e si sblocca Radio Hangar. Battute in battute.json → luciennn.
const LS_HVIP := "furo_hangar_vip"
const HANG_PREZZO := 5
## ricci scuri, occhiali scuri sottili, giacca racing rossa e nera (righe e numero inventati), canottiera nera, jeans scuri, borsello
var LUC_LOOK := {sex = "m", skin = 1, hairHex = "#120c08", hs = "ricci", glasses = 1, top = "giubbotto", shirtHex = "#c4161c", jersey = "07", trim = "#121212", pantsHex = "#1f2738", bag = "#2a221c", width = 1}
const LUC := {x = 150.0, y = 10.0, tx = 150.0, ty = 52.0}  # in consolle (tx, ty: dove ti metti per parlargli)
var LUCV := {van = null}  # il furgone in panne
func luc_done() -> bool: return sq_fatte.has("consolle")
func hang_vip() -> bool: return bool(ls_get(LS_HVIP, 0)) or luc_done()
func luc_lines(k: String) -> Array:
	var out: Array = []
	for l in BT.luciennn[k]: out.append([l[0], fill(l[1])])
	return out
func luc_radio(k: String) -> void:
	for l in BT.luciennn[k]: radio("Luciennn", str(l[1]).trim_prefix("[radio]").strip_edges())
func luc_road(x: float, y: float) -> Dictionary:
	var r = nearest_road_point(x, y); return {x = r[0], y = r[1]} if r else free_spot_near(x, y)
func radio_set(_k: String) -> void: pass  # la radio in macchina (audio)
## il DJ dell'Hangar è Luciennn; dopo la missione la pista è piena
func make_hangar(p: Dictionary) -> Dictionary:
	var I := super(p)
	SPEAKERS.luciennn = {n = "Luciennn", c = "#ff5fd2"}
	for n in I.npcs:
		if n.get("name") == "DJ": n.look = LUC_LOOK; n.name = "Luciennn"; n.luc = 1
	if luc_done():
		for i in 10:
			var x: float = DF[0] + 10 + randf() * (DF[2] - 20); var y: float = DF[1] + 10 + randf() * (DF[3] - 20)
			if absf(x - 150) < 18 and y > DF[1] + DF[3] - 30: continue
			I.npcs.append({x = x, y = y, bx = x, by = y, a = randf() * 6.28, ph = randf() * 6.28, dance = 1, walk = 0.0, path = [0], look = random_look(pick(HAIR), pick(["#ff5fd2", "#7be3ff", "#f2b632", "#e9e6df", "#c4161c"]))})
	return I
## ingresso: 5 € al buttafuori, gratis per sempre dopo "Sa consolle"
func enter_door(d) -> void:
	if d and d.get("kind") == "poi" and d.get("p") and d.p.get("custom") == "hangar":
		if hang_vip(): banner("Hangar 07014", pick(BT.luciennn.ingresso_vip), 1400)
		else:
			if player.money < HANG_PREZZO: banner("Ingresso " + str(HANG_PREZZO) + " €", "Non hai abbastanza soldi", 1800); sfx("hurt"); return
			give_money(-HANG_PREZZO, "Ingresso Hangar"); banner("Hangar 07014", pick(BT.luciennn.ingresso), 1400)
	super(d)
func talk_luciennn() -> void:
	if luc_done(): say([["luciennn", fill(pick(BT.luciennn.dopo))]]); return
	if QST:
		if QST.id == "consolle": say([["luciennn", fill("La gente è già in fila, {nome}. Vai!")]])
		else: banner("Hai già un lavoretto", "Finisci prima quello", 1800)
		return
	if not sq_open(): say(luc_lines("saluto")); return
	say(luc_lines("consolle_inizio"), func() -> void:
		var d: Dictionary = HANG.door; var p := free_spot_near(d.x + HANG.nx * 70 + HANG.ux * 40, d.y + HANG.ny * 70 + HANG.uy * 40); var c := make_car(p.x, p.y, HANG.ang, "", "#2b2b33")
		c.model = "furgone"; c.keep = true; c.x_["luc"] = 1; c.max = 320; cars.append(c)
		QST = {id = "consolle", st = 0, carico = 100.0, lastSp = 0.0, van = c, late = "Le porte dell'Hangar si aprono senza musica: riprova"}
		SIDE = {demo = 1, t = "Sa consolle", text = "Esci e sali sul furgoncino dell'amico di Luciennn", target = c}; sfx("pick"))
## la tratta: tempo sulla strada più breve, come le consegne delle panadas
func luc_leg(to: Dictionary, txt: String) -> void:
	var T := roundf(road_len({x = player.x, y = player.y}, to) / CONS_VMED + CONS_EXTRA + 6); SIDE.target = to; SIDE.timer = T; SIDE.max = T; SIDE.text = txt
func luc_broken() -> E:
	if not LUCV.van or not cars.has(LUCV.van):
		var m: Array = P("mis.consolle_furgone"); var p := luc_road(m[0] * PXM, m[1] * PXM); var c := make_car(p.x, p.y, 0, "", "#e9e6df"); c.model = "furgone"; c.keep = true; c.x_["broken"] = 1; cars.append(c); LUCV.van = c
	return LUCV.van
func luc_tick(dt: float) -> void:
	var q = QST
	if not q or q.id != "consolle": return
	var v: E = q.van
	if not cars.has(v) and player.in_car != v: sq_fail("Il furgoncino è sparito", "Riprova da Luciennn"); return
	if q.st == 0:
		if player.in_car == v: q.st = 1; var b := luc_broken(); luc_leg({x = b.x, y = b.y}, "Vai al furgone in panne, dall'altra parte del paese"); say(luc_lines("mezzo"))
	elif q.st == 1:
		var b := luc_broken(); SIDE.target = b
		if player.in_car == v and Vector2(v.x - b.x, v.y - b.y).length() < 110 and car_sp(v) < 50 and not q.get("met"):
			q.met = 1; SIDE.erase("timer"); SIDE.text = "Fermati accanto al furgone e carica la roba"; say(luc_lines("furgone_trovato"))
	elif q.st == 3:
		o_carico(q, dt); o_goons_tick(q, dt); SIDE.text = "Riporta tutto all'Hangar 07014 · carico " + str(roundi(q.carico)) + "%" + (" · seminali!" if q.has("goons") and q.goons.size() else "")
		if not q.get("ambush") and SIDE.max - SIDE.get("timer", SIDE.max) > 9: q.ambush = 1; o_goons(2); luc_radio("scagnozzi")
		if q.carico <= 0: sq_fail("L'attrezzatura è distrutta", "Troppe botte: riprova"); return
		if player.in_car == v and Vector2(v.x - HANG.door.x, v.y - HANG.door.y).length() < 160 and car_sp(v) < 60: q.st = 4; SIDE.erase("timer"); luc_end(q)
func luc_load() -> void:
	var q: Dictionary = QST; q.st = 2; SIDE.text = "Carichi le casse…"; sfx("door")
	for k in range(1, 4):
		dopo_timer(.7 * k, func() -> void:
			sfx("pick"); banner("Carico…", ["Consolle", "Casse", "Borsa dei vinili"][k - 1] + " ✓", 700)
			if k == 3 and QST and QST.id == "consolle": q.st = 3; q.carico = 100.0; luc_leg(HANG.door, "Riporta tutto all'Hangar 07014"); luc_radio("carico_ok"))
func luc_end(q: Dictionary) -> void:
	for c in q.get("goons", []): cars.erase(c)
	q.goons = []; var m := 60 + roundi(q.carico * .6)
	say(luc_lines("fine"), func() -> void:
		q.van.keep = false; ls_set(LS_HVIP, 1); ls_set("furo_radio_hangar", 1); sq_done("consolle", m, "Sa consolle"); radio_set("hangar")
		dopo_timer(3.8, func() -> void: banner("RADIO HANGAR", "Ora la trovi in tutte le macchine · 107.0 FM", 3200))
		for k in 6: QUEUE.append({x = HANG.door.x + HANG.nx * 18 + HANG.ux * (130 + k * 13), y = HANG.door.y + HANG.ny * 18 + HANG.uy * (130 + k * 13), a = atan2(-HANG.uy, -HANG.ux), look = random_look(pick(HAIR), pick(SHIRTS)), bub = null, bt = 0.0}))
func luc_act() -> bool:
	if dlg_open: return false
	if INT and INT.get("kind") == "hangar" and Vector2(player.x - LUC.tx, player.y - LUC.ty).length() < 30: set_act("PARLA", talk_luciennn); return true
	var q = QST
	if not INT and q and q.id == "consolle" and q.st == 1 and q.get("met") and player.in_car == q.van and car_sp(q.van) < 30 and Vector2(q.van.x - LUCV.van.x, q.van.y - LUCV.van.y).length() < 110:
		set_act("CARICA", luc_load); return true
	return false
func luc_abort() -> void:
	var q = QST
	if q and q.id == "consolle":
		for c in q.get("goons", []): cars.erase(c)
		if q.get("van"):
			q.van.keep = false
			if player.in_car != q.van: cars.erase(q.van)
func luc_draw_top(x: Ctx) -> void:
	var b = LUCV.van
	if INT or not b or not cars.has(b) or absf(b.x - cam_x) > 1400 or absf(b.y - cam_y) > 1400: return
	if sin(time * 7) > 0:  # quattro frecce
		x.fill_style = "rgba(255,170,30,.9)"; var ca := cos(b.a); var sa := sin(b.a)
		for uv in [[22, 9], [22, -9], [-22, 9], [-22, -9]]: x.circle(b.x + ca * uv[0] - sa * uv[1], b.y + sa * uv[0] + ca * uv[1], 2.6)
	var q = QST
	if q and q.id == "consolle" and q.st < 3:
		x.font("800 8px Rubik, sans-serif"); x.text_align = 1; x.line_width = 3; x.stroke_style = "rgba(0,0,0,.8)"; x.stroke_text("Attrezzatura di Luciennn", b.x, b.y - 26); x.fill_style = "#ff8fe0"; x.fill_text("Attrezzatura di Luciennn", b.x, b.y - 26)
