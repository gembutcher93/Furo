extends "res://scripts/g/gh_cantareddu.gd"
## carlo.js (0.30): Carlo al bar Taras, sotto i portici. Persona vera, amico di Gem e d'accordo: in chiave affettuosa.
## Sempre un bicchiere di troppo e ci prova con tutti: battute simpatiche, mai volgari (battute.json → carlo).
## La barra dell'alcol sale piano da sola e di colpo quando gli parli; piena = crolla sul tavolo, poi si risveglia.

## capelli corti castano chiaro, tuta da allenatore rossa e blu (niente marchi né stemmi)
var CARLO_LOOK := {sex = "m", skin = 1, hairHex = "#9a7550", hs = "corti", top = "giubbotto", shirtHex = "#d42a2a", trim = "#1f2a7a", pantsHex = "#1f2a7a", width = 1.05}
var CARLO := {alc = 35.0, sleep = 0.0, bub = "", bubT = 0.0, next = 2.0}

## nel bar Taras: in mezzo alla sala, dove c'è posto per ballare
func make_shop_interior(p: Dictionary) -> Dictionary:
	var I := super(p)
	if p.get("n") != "Taras" or I.is_empty() or I.has("carlo"): return I
	SPEAKERS.carlo = {n = "Carlo", c = "#e8473b"}
	var F: Dictionary = I.get("front", {x0 = 20.0, x1 = I.w - 20.0, y0 = 20.0, y1 = I.h - 40.0})
	var cx: float = (F.x0 + F.x1) / 2; var cy: float = (F.y0 + F.y1) / 2; var bx := cx; var by := cy + 10; var d := 0
	while d < 80 and not int_free_on(I, bx, by, 12): var a := d * .7; bx = cx + cos(a) * d; by = cy + sin(a) * d; d += 4
	var n := {x = bx, y = by, bx = bx, by = by, a = PI / 2, look = CARLO_LOOK, name = "Carlo", carlo = 1, walk = 0.0, path = [0], ph = 0.0}
	I.npcs.append(n); I.carlo = n; I.act = 1; return I
func carlo_line() -> String:
	var a: float = CARLO.alc; var BC: Dictionary = BT.carlo
	return fill(pick(BC.sobrio if a < 35 else (BC.brillo if a < 75 else BC.ubriaco)))
func talk_carlo() -> void:
	var BC: Dictionary = BT.carlo; var L := [["carlo", carlo_line()]]
	if randf() < .6: L.append(["carlo", fill(pick(BC.ci_prova))])
	L.append(["narr", pick(BC.bicchiere)])
	say(L, func() -> void:
		CARLO.alc = minf(100, CARLO.alc + 14)
		if CARLO.alc >= 100: carlo_sleep())
func carlo_sleep() -> void:
	CARLO.sleep = 240.0; CARLO.bub = ""; banner("Carlo è crollato", "La barra è piena: ora dorme sul tavolo", 2200)
## vita: beve da solo, balla, parla con chi gli sta vicino; dorme quando la barra è piena
func osp_tick(dt: float) -> void:
	super(dt)
	if CARLO.sleep > 0:
		CARLO.sleep -= dt
		if CARLO.sleep <= 0: CARLO.alc = 30.0; CARLO.bub = BT.carlo.risveglio; CARLO.bubT = 3.0
	else:
		CARLO.alc = minf(100, CARLO.alc + dt * .05)
		if CARLO.alc >= 100: carlo_sleep()
	var n = INT.get("carlo") if INT else null
	if not n or dlg_open: return
	if CARLO.sleep > 0: n.lying = true; n.path = []; return
	n.lying = false
	# balla: piccoli giri attorno al suo posto, più larghi quanto più è brillo
	n.ph += dt * (2 + CARLO.alc / 40); var r: float = 4 + CARLO.alc / 12; var x: float = n.bx + cos(n.ph * .6) * r; var y: float = n.by + sin(n.ph * 1.2) * r * .5
	if int_free(x, y, 9): n.x = x; n.y = y
	n.walk += dt * 8; n.path = [0]
	CARLO.bubT -= dt; CARLO.next -= dt
	if CARLO.next <= 0:
		CARLO.next = 3.5 + randf() * 3; CARLO.bub = pick(BT.carlo.bolle); CARLO.bubT = 2.6
		var t = null; var bd := 1e9
		for o in [{x = player.x, y = player.y}] + INT.npcs:
			if o == n: continue
			var dd := Vector2(o.x - n.x, o.y - n.y).length()
			if dd < bd: bd = dd; t = o
		n.tgt = t
	n.a = atan2(n.tgt.y - n.y, n.tgt.x - n.x) + sin(n.ph * 2) * .6 if n.get("tgt") else n.a + dt * 2
## parlarci: solo se è sveglio
func osp_act() -> bool:
	if super(): return true
	if dlg_open: return false
	var n = INT.get("carlo") if INT else null
	if n and CARLO.sleep <= 0 and Vector2(player.x - n.x, player.y - n.y).length() < 30: set_act("PARLA", talk_carlo); return true
	return false
## sopra la testa: la barra dell'alcol, le nuvolette, gli zZz
func osp_draw_int_top(c: Ctx, I: Dictionary) -> void:
	super(c, I)
	var n = I.get("carlo")
	if not n: return
	var a: float = CARLO.alc / 100; var w := 26.0; var x: float = n.x - w / 2; var y: float = n.y - 24
	c.fill_style = "rgba(0,0,0,.65)"; c.fill_rect(x - 1, y - 1, w + 2, 5); c.fill_style = "#7be38f" if a < .5 else ("#f2b632" if a < .8 else "#e8473b"); c.fill_rect(x, y, w * a, 3)
	c.font("700 5px Rubik, sans-serif"); c.text_align = 0; c.text_baseline = 0; c.fill_style = "#fff"; c.fill_text("🍷", x - 8, y + 2.5)
	if CARLO.sleep > 0:
		var t := fmod(time, 2.0); c.font("800 7px Rubik, sans-serif"); c.fill_style = Color(1, 1, 1, 1 - t / 2); c.fill_text("z", n.x + 6 + t * 3, n.y - 10 - t * 5); c.fill_text("Z", n.x + 10 + t * 3, n.y - 16 - t * 5); return
	if CARLO.bub != "" and CARLO.bubT > 0:
		c.font("700 6px Rubik, sans-serif"); var tw := c.measure_text(CARLO.bub); var bx: float = n.x - tw / 2 - 4; var by: float = n.y - 40; c.fill_style = "rgba(255,255,255,.95)"
		rrc(c, bx, by, tw + 8, 11, 4); c.begin_path(); c.move_to(n.x - 2, by + 11); c.line_to(n.x + 2, by + 11); c.line_to(n.x, by + 14); c.fill()
		c.fill_style = "#1b1206"; c.text_align = 1; c.fill_text(CARLO.bub, n.x, by + 7.8)

## carlo.js 0.32: altezze vere dei personaggi fissi (metri, data/ritratti.json → "altezza"; Gem = 1,80).
## In 2D sprite e ombra si scalano di altezza / 1,72 (un pedone qualunque, h = 1). La città 3D usa gli stessi metri (Citta3D).
const ALT_BASE := 1.72
func altezze_fissi() -> void:
	var L := {gem = STAFF_LOOK.gem, luca = STAFF_LOOK.luca, vicky = STAFF_LOOK.vicky, aldo = STAFF_LOOK.aldo, rai = RAI_LOOK, manunta = MAN_LOOK, alessia = ALE_LOOK,
		luciennn = LUC_LOOK, carlo = CARLO_LOOK, bachisia = BACHISIA_LOOK, gavinu = GAVINU_LOOK}
	for k in L:
		var a = RIT.personaggi.get(k, {}).get("altezza")
		if a and L[k] is Dictionary: L[k].h = roundf(a / ALT_BASE * 1000) / 1000
func dopo_core() -> void:
	super(); altezze_fissi()
