extends "res://scripts/g/ga_ospstrade.gd"
## notte.js (0.25–0.26): vita notturna. Soldi per strada da chi va KO; bere in tutti i bar (4 livelli di sbronza);
## il fumo dagli spacciatori inventati con le allucinazioni; l'Hangar 07014 a Pontezzi (solo in positivo);
## il 46 e Pattada sulla mappa grande. Battute in battute.json → notte. Prezzi: birra e mirto 3 €, filu 'e ferru 4 €, fumo 10 €.
## Differenza: la "scia" del fumo (il fotogramma di prima ridisegnato sopra) non c'è: in Godot non si rilegge lo schermo di prima.

const MOSTRA_SPACCIATORI := true  # come CONFIG.MOSTRA_SPACCIATORI di tools/build.mjs
const P_FUMO := 10
var BN: Dictionary
var NT := {alc = 0.0, fumo = 0.0, fumoMax = 150.0, fun = 0, provT = 5.0, talkT = 6.0, altT = 0.0, patT = 20.0, hallT = 2.0, hk = 0, seen = 0, faint = 0}
func alc_lvl() -> int:
	var a: float = NT.alc
	return 0 if a < .15 else (1 if a < .4 else (2 if a < .65 else (3 if a < .9 else 4)))
## intensità del fumo: sale in 5 s, cala negli ultimi 20
func fumo_i() -> float:
	return clampf(minf(NT.fumo / 20.0, (NT.fumoMax - NT.fumo) / 6.0 + .2), 0, 1) if NT.fumo > 0 else 0.0
func now_s() -> float: return Time.get_ticks_msec() / 1000.0
## colore hsla() del CSS
static func hsla(h: float, s: float, l: float, a: float) -> Color:
	var v := l + s * minf(l, 1 - l); var sv := 0.0 if v == 0 else 2 * (1 - l / v)
	return Color.from_hsv(fposmod(h, 360) / 360.0, sv, v, a)

# ------------------------------------------------------------------ fumetti della gente per strada
var PBUB: Array = []
func ped_say(p: E, t: String, d := 3.5) -> void:
	if not p: return
	for b in PBUB:
		if b.p == p: b.t = t; b.d = d; return
	PBUB.append({p = p, t = t, d = d})
func near_ped(r: float, f := Callable()) -> E:
	var best: E = null; var bd := r
	for p in peds:
		if p.state == "dead" or p.state == "ko" or p.x_.get("imb"): continue
		if f.is_valid() and not f.call(p): continue
		var d := Vector2(p.x - player.x, p.y - player.y).length()
		if d < bd: bd = d; best = p
	return best
func bubble(x: Ctx, px: float, py: float, t: String) -> void:
	if testo3d(t, px, py + 20): return  # i chiamanti passano già 20 px sopra i piedi
	x.font("700 7px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; var w := x.measure_text(t) + 8
	x.fill_style = "rgba(250,247,240,.95)"; rrc(x, px - w / 2, py - 6, w, 12, 4); x.fill_style = "#1b1b1e"; x.fill_text(t, px, py + .5)

func dopo_core() -> void:
	super()
	BN = BT.notte
	SPEAKERS.spaccio = {n = "Tipo col cappuccio", c = "#9aa0a6"}; SPEAKERS.gente = {n = "Gente", c = "#d8d2c4"}
	var i := 0
	for d in P("npc.spacciatori"):
		DEALERS.append({x = d[0] * PXM, y = d[1] * PXM, i = i, look = {sex = "m", skin = (i * 2 + 1) % 6, hairHex = "#111", hs = pick(["rasato", "sfumati", "corti"]), shirtHex = ["#2a2c30", "#3a3d42", "#1d1d1f", "#2c3a2a", "#3a2a2a"][i], top = "felpa", cap = 1, capHex = "#151515", pants = 0, width = 1.05}})
		i += 1
	_hangar()
	# il 46 e Pattada
	for k in POIS.size():
		if POIS[k].n == "bar 46": POIS.remove_at(k); break  # in OSM il Bar 46 c'è due volte: ne resta uno
	var m: Array = P("etichetta.pattada"); DIST.append({t = "PATTADA", x = m[0] * PXM, y = m[1] * PXM, r = 900 * PXM})
	for q in P("zona.il46"): IL46.append(Vector2(q[0] * PXM, q[1] * PXM))
	TAB46 = place_poi({n = "Tabacchi 46", c = 2, t = "tobacco", x = 30792.6 + .58 * 8, y = 25613.1 + .81 * 8, dx = 30792.6, dy = 25613.1, a = -2.19})
	BIGLBL.append({t = "Hangar 07014", x = HANG.cx, y = HANG.cy - 180, a = 0.0})

# ------------------------------------------------------------------ [4] soldi per strada: chi va KO lascia qualche euro
var DROPS: Array = []
func hit_ped(p: E, W_: Dictionary) -> void:
	var was := p.state; var l := alc_lvl()
	if l >= 1 and p.temper == "pauroso" and randf() < .15 * l: p.temper = "normale"  # da sbronzo la gente ti risponde
	super(p, W_)
	if fumo_i() > .3 and p.state == "fight": p.state = "walk"; ped_say(p, pick(BN.calmi), 2.5)  # col fumo nessuno ha voglia di litigare
	if not INT and (p.state == "ko" or p.state == "dead") and was != "ko" and was != "dead" and not p.x_.get("cash"):
		p.x_["cash"] = 1
		if not p.x_.get("imb"): DROPS.append({x = p.x + (randf() - .5) * 12, y = p.y + (randf() - .5) * 12, v = 5 + int(randf() * 21), t = 90.0})
		grida_aiuto(p)
func grida_aiuto(v: E) -> void:
	var w := near_ped(320, func(p: E) -> bool: return p != v and p.state != "fight")
	if w: ped_say(w, pick(BN.aiuto), 3); scare(w, v.x, v.y); w.t = 4
	if not police_near() and randf() < .45:
		dopo_timer(4, func() -> void:
			if not started or INT or wanted > 0: return
			crime(1); banner(BN.chiamati, "Arrivano: sparisci", 2000); sfx("drum"))
## da sbronzo picchi un po' più forte, col fumo più piano
func attack() -> void:
	var w: Dictionary = WEAPONS[player.weapon]; var d0 = w.dmg
	w.dmg = d0 * (1 + .18 * alc_lvl()) * (1 - .45 * fumo_i())
	super(); w.dmg = d0

# ------------------------------------------------------------------ [5] bere al bar
const DRINKS := [{n = "Birra", p = 3, alc = .16}, {n = "Mirto", p = 3, alc = .2}, {n = "Filu 'e ferru", p = 4, alc = .28}]
const BEVI_POS := {bar = [72, 121], centrale = [68, 121], cardinale = [84, 62], gelateria = [104, 86]}
func make_shop_interior(p: Dictionary) -> Dictionary:
	if p.get("custom") == "hangar": return make_hangar(p)
	var I := super(p)
	if BEVI_POS.has(I.get("kind", "")): var q: Array = BEVI_POS[I.kind]; I.svc.append({x = q[0], y = q[1], label = "BEVI", drink = 1, items = DRINKS})
	return I
func use_service(s) -> void:
	if s.get("dance"): dance_start(); return
	if not s.get("drink"): super(s); return
	s.k = 0 if not s.has("k") else (s.k + 1) % s.items.size()
	var it: Dictionary = s.items[s.k]
	if player.money < it.p: banner("Non bastano i soldi", it.n + " costa " + str(it.p) + " €", 1600); sfx("hurt"); return
	give_money(-it.p, it.n); drink(it.alc, it.n)
func drink(a: float, label: String) -> void:
	NT.alc = minf(1.25, NT.alc + a); var l := alc_lvl(); sfx("pick"); tone(2200, .12, "sine", .06)
	banner(label, "Stai per crollare…" if l >= 4 else BN.bar_livelli[l], 1500)
	if l >= 4 and not NT.faint:
		NT.faint = 1
		dopo_timer(1.8, func() -> void:
			NT.faint = 0
			if alc_lvl() >= 4 and started: svieni())
## se esageri svieni: ti risvegli al pronto soccorso e Rai alla sbarra ti prende in giro
func svieni() -> void:
	NT.alc = .3; RAI.fromDrink = 1
	if player.in_car: player.in_car.vx *= .2; player.in_car.vy *= .2
	game_over("SVENUTO")

## effetti: sbronza (come "Origas longas") e fumo, sommati. Sfocatura e colori nello shader fx di Main; ondeggiamento con la camera
var fx := {on = false, blur = 0.0, sat = 1.0, hue = 0.0, bright = 1.0, rot = 0.0, sc = 1.0, off = Vector2.ZERO, forza = 0.0}
func fx_apply() -> void:
	var d := maxf(ORG.drunk if ORG.on else 0.0, minf(1, NT.alc) * .9); var f := fumo_i(); var T := now_s()
	if d < .05 and f < .02: fx.on = false; fx.rot = 0.0; fx.sc = 1.0; fx.off = Vector2.ZERO; return
	fx.on = true; fx.forza = clampf(maxf(d, f) * 5.0, 0, 1); fx.blur = d * 1.3; fx.sat = 1 + d * .7 + f * .55; fx.hue = sin(T * .7) * d * 25 + sin(T * .23) * f * 50; fx.bright = 1 + f * .08 * sin(T * .9)
	fx.off = Vector2(f * sin(T * .41) * 9, f * cos(T * .33) * 7); fx.rot = deg_to_rad(sin(T * 1.3) * d * 2.2 + sin(T * .5) * f * 1.3); fx.sc = 1 + d * .05 + f * .04
func camera_rot() -> float: return fx.rot if fx.on else super()
func camera_scala() -> float: return fx.sc if fx.on else super()
func camera_off() -> Vector2: return fx.off if fx.on else Vector2.ZERO

## comandi in ritardo da sbronzo: si usa l'input di qualche decimo di secondo fa
const TASTI_LAG := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SPACE, KEY_SHIFT]
var INQ: Array = []
func lagged(fn: Callable):
	var l := alc_lvl(); var L := .12 + .1 * (l - 2) if l >= 2 else 0.0; var T := now_s()
	var k := {}
	for t in TASTI_LAG:
		if Input.is_physical_key_pressed(t): k[t] = true
	INQ.append({t = T, x = joy_x, y = joy_y, m = joy_mag, k = k, h = hand_btn})
	while INQ.size() > 1 and INQ[1].t <= T - L: INQ.pop_front()
	if INQ.size() > 90: INQ.pop_front()
	if L <= 0: return fn.call()
	var o: Dictionary = INQ[0]; var sv := [joy_x, joy_y, joy_mag, hand_btn]
	joy_x = o.x; joy_y = o.y; joy_mag = o.m; hand_btn = o.h; kd_over = o.k
	var r = fn.call()
	joy_x = sv[0]; joy_y = sv[1]; joy_mag = sv[2]; hand_btn = sv[3]; kd_over = null
	return r
func step_foot(dt: float) -> void:
	var f := fumo_i()
	lagged(_step_foot_base.bind(dt * (1 - .3 * f)))
	var l := alc_lvl()
	if l >= 3 and not INT:  # a livello alto si sbanda
		var s := sin(now_s() * 1.9) * dt * (l - 2) * 26; var nx := player.x - sin(player.a) * s; var ny := player.y + cos(player.a) * s
		if free_circle(nx, ny, 7): player.x = nx; player.y = ny
func _step_foot_base(dt: float) -> void: super.step_foot(dt)
func _car_input_base(c: E) -> Dictionary: return super.player_car_input(c)
func player_car_input(c: E) -> Dictionary:
	var inp: Dictionary = lagged(_car_input_base.bind(c)); var l := alc_lvl()
	if l >= 2: inp.steer = clamp_(inp.steer + sin(now_s() * 1.7) * .22 * (l - 1), -1, 1)
	return inp

## la gente: da sbronzo cercano rissa, col fumo sono tranquilli; i carabinieri fermano chi guida sbronzo
func crowd_tick(dt: float) -> void:
	var l := alc_lvl(); var f := fumo_i()
	if INT: return
	NT.provT -= dt
	if l >= 2 and f < .3 and not player.in_car and NT.provT <= 0:
		NT.provT = 7 + randf() * 5 - l
		var p := near_ped(140, func(q: E) -> bool: return q.temper != "pauroso" and q.state != "flee")
		if p:
			if randf() < .5: ped_say(p, pick(BN.provoca), 3); p.state = "fight"; p.t = 10; p.cd = .7
			else:
				ped_say(p, pick(BN.spinta), 2.5); var d := maxf(1, Vector2(player.x - p.x, player.y - p.y).length())
				var nx := player.x + (player.x - p.x) / d * 14; var ny := player.y + (player.y - p.y) / d * 14
				if free_circle(nx, ny, 7): player.x = nx; player.y = ny
				sfx("hit")
	if f > .3:
		for p in peds:
			if p.state == "fight" and not p.x_.get("imb") and Vector2(p.x - player.x, p.y - player.y).length() < 300: p.state = "walk"; ped_say(p, pick(BN.calmi), 2.5)
	NT.talkT -= dt
	if (l >= 2 or f > .3) and NT.talkT <= 0:
		NT.talkT = 6 + randf() * 5
		var p := near_ped(160, func(q: E) -> bool: return q.state == "walk")
		if p: ped_say(p, pick(BN.vede_tutti if l >= 2 and f > .3 else (BN.vede_fumo if f > .3 else BN.vede_sbronzo)), 3.2)
	var c = player.in_car
	if c and not c.heli and l >= 2:
		NT.patT -= dt
		if NT.patT <= 0:
			NT.patT = 30 + randf() * 20
			if randf() < .6: spawn_car("police", 450, 900)  # pattuglia ferma più avanti
		NT.altT -= dt
		if NT.altT <= 0 and wanted == 0:
			for k in cars:
				if k.ai == "police" and Vector2(k.x - c.x, k.y - c.y).length() < 420:
					NT.altT = 30.0; crime(1); banner("Alt! Carabinieri", pick(BN.alt_guida), 2600); sfx("drum"); break

# ------------------------------------------------------------------ [6] il fumo: 5 spacciatori inventati
var DEALERS: Array = []
func dealer_spot(d: Dictionary) -> Dictionary:
	if not d.has("s"): d.s = wall_spot(d.x, d.y)
	return d.s
func talk_dealer(_d: Dictionary) -> void:
	if player.money < P_FUMO: say([["spaccio", pick(BN.spaccio_saluto)], ["spaccio", pick(BN.spaccio_soldi)]]); return
	say([["spaccio", pick(BN.spaccio_saluto)]], func() -> void:
		give_money(-P_FUMO, "Fumo")
		# se c'è una pattuglia che guarda (a volte passa proprio in quel momento) parte l'inseguimento
		if randf() < .25: spawn_car("police", 300, 550)
		for k in cars:
			if k.ai == "police" and Vector2(k.x - player.x, k.y - player.y).length() < 600:
				crime(2); say([["spaccio", pick(BN.spaccio_sbirri)]]); banner("Ti hanno visto comprare", "Scappa!", 2200); sfx("drum"); fumo_start(); return
		say([["spaccio", pick(BN.spaccio_vendi)]], fumo_start))
func fumo_start() -> void:
	NT.fumoMax = 150.0; NT.fumo = 150.0; NT.hallT = 2.5; banner("Fumo", BN.fumo_inizio, 2200)
	if suono: suono.ovattato(true)
func fumo_tick(dt: float) -> void:
	if NT.fumo <= 0: return
	NT.fumo -= dt
	if NT.fumo <= 0:
		NT.fumo = 0.0; banner("", BN.fumo_fine, 2200)
		if suono: suono.ovattato(false)
## allucinazioni: compaiono a caso, svaniscono quando ti avvicini. Divertenti, mai horror
var HALL: Array = []
const HK := ["pecora", "nuraghe", "lampioni", "pesce", "lune", "medusa", "ape", "seadas", "note", "farfalla"]
func spawn_hall(k: String) -> Dictionary:
	var a := randf() * 6.283; var d := 150 + randf() * 110
	var h := {k = k, x = player.x + cos(a) * d, y = player.y + sin(a) * d, vx = 0.0, vy = 0.0, t = 0.0, life = 11 + randf() * 4, r = 60.0, sd = randf() * 9, fade = 0.0, scr = false}
	if k == "pecora": h.vx = -sin(a) * 32; h.vy = cos(a) * 32; h.x -= h.vx * 3; h.y -= h.vy * 3  # attraversa la strada davanti a te
	if k in ["pesce", "medusa", "ape", "farfalla"]: h.vx = (randf() - .5) * 50; h.vy = (randf() - .5) * 34
	if k == "seadas": h.vx = (-1.0 if randf() < .5 else 1.0) * 45
	if k == "lune": h.scr = true; h.life = 10.0
	HALL.append(h); NT.seen += 1; return h
func hall_tick(dt: float) -> void:
	var f := fumo_i()
	for i in range(HALL.size() - 1, -1, -1):
		var h: Dictionary = HALL[i]; h.t += dt; h.x += h.vx * dt; h.y += h.vy * dt
		if not h.scr and not h.fade and Vector2(h.x - player.x, h.y - player.y).length() < h.r: h.fade = h.t
		if h.t > h.life or (h.fade and h.t - h.fade > .6) or f < .05: HALL.remove_at(i)
	if INT or f < .25: return
	NT.hallT -= dt
	if NT.hallT <= 0 and HALL.size() < 3:
		NT.hallT = 3 + randf() * 4; NT.hk = (NT.hk + 1 + int(randf() * 3)) % HK.size(); spawn_hall(HK[NT.hk])
func hall_alpha(h: Dictionary) -> float:
	return maxf(0, minf(minf(1, h.t / 1.2), minf((h.life - h.t) / 1.5, 1 - (h.t - h.fade) / .6 if h.fade else 1.0)))
func draw_hall(g: Ctx, h: Dictionary) -> void:
	var T := now_s(); g.save(); g.global_alpha = hall_alpha(h) * .92; g.translate(h.x, h.y)
	match h.k:
		"pecora":
			g.rotate(atan2(h.vy, h.vx)); var l := sin(T * 10) * 2; g.fill_style = "#222"
			for q in [[-6, -4], [-6, 4], [6, -4], [6, 4]]: g.fill_rect(q[0] + (l if q[1] > 0 else -l), q[1], 2, 3)
			g.fill_style = "#f4f1ea"
			for i in 7: g.circle(-6 + (i % 4) * 4, -3 + int(i / 4) * 6, 4.2)
			g.fill_style = "#2a2522"; g.begin_path(); g.ellipse(11, 0, 4, 3, 0, 0, 6.283); g.fill()
		"nuraghe":
			var s := minf(1, h.t / 1.5); g.scale(s, s); g.fill_style = "rgba(0,0,0,.25)"; g.circle(8, 10, 44)
			var r := 44.0; var k := 0
			while r > 14:
				g.fill_style = "#a89a82" if k % 2 else "#b9ab92"; g.circle(0, 0, r); g.stroke_style = "rgba(60,45,30,.35)"; g.line_width = 1
				var a := 0.0
				while a < 6.28: g.begin_path(); g.move_to(cos(a + k) * r, sin(a + k) * r); g.line_to(cos(a + k) * (r - 7), sin(a + k) * (r - 7)); g.stroke(); a += .5
				r -= 7; k += 1
			g.fill_style = "#2a221c"; g.circle(0, 0, 12)
		"lampioni":
			for i in [-1, 0, 1]:
				g.save(); g.translate(i * 26, 0); var w := sin(T * 1.6 + i) * 10; g.stroke_style = "#4a6a5a"; g.line_width = 2.5; g.begin_path(); g.move_to(0, 20)
				g.bezier_curve_to(w, 6, -w, -8, w * 1.4, -24); g.stroke(); g.composite("lighter"); g.fill_style = "rgba(255,220,120,.55)"; g.circle(w * 1.4, -26, 7 + sin(T * 3 + i) * 1.5); g.restore()
		"pesce":
			g.rotate(atan2(h.vy, h.vx)); var w := sin(T * 9) * .5; g.fill_style = "#ff8a2a"; g.begin_path(); g.ellipse(0, 0, 13, 7, 0, 0, 6.283); g.fill()
			g.begin_path(); g.move_to(-11, 0); g.line_to(-21, -7 + w * 6); g.line_to(-21, 7 + w * 6); g.close_path(); g.fill()
			g.fill_style = "#fff"; g.fill_rect(-4, -6, 2, 12); g.fill_rect(3, -6.5, 2, 13); g.fill_style = "#111"; g.circle(8, -2, 1.6); g.stroke_style = "rgba(200,235,255,.7)"; g.line_width = .8
			for i in 3: g.begin_path(); g.arc(16 + i * 6, -6 - i * 5 - fmod(T * 8, 6), 1.5 + i * .5, 0, 6.283); g.stroke()
		"medusa":
			g.composite("lighter"); g.fill_style = "rgba(255,120,200,.45)"; g.begin_path(); g.arc(0, 0, 16, PI, TAU); g.fill(); g.stroke_style = "rgba(255,170,230,.6)"; g.line_width = 1.4
			for i in range(-3, 4): g.begin_path(); g.move_to(i * 4, 0); g.quadratic_curve_to(i * 4 + sin(T * 3 + i) * 5, 12, i * 4 + sin(T * 2.4 + i) * 7, 24); g.stroke()
		"ape":
			var b := sin(T * 3) * 4; g.fill_style = "rgba(0,0,0,.2)"; g.begin_path(); g.ellipse(14, 22, 14, 7, 0, 0, 6.283); g.fill(); g.translate(0, b); g.rotate(atan2(h.vy, h.vx))
			var fl := absf(sin(T * 18)); g.fill_style = "rgba(230,245,255,.75)"; g.begin_path(); g.ellipse(-2, -9 - fl * 4, 9, 4 + fl * 3, -.3, 0, 6.283); g.fill(); g.begin_path(); g.ellipse(-2, 9 + fl * 4, 9, 4 + fl * 3, .3, 0, 6.283); g.fill()
			g.fill_style = "#8fb6d6"; g.fill_rect(-14, -7, 28, 14); g.fill_style = "#e9e6df"; g.fill_rect(4, -6, 9, 12); g.fill_style = "rgba(150,200,230,.8)"; g.fill_rect(10, -5, 3, 10)
		"seadas":
			g.rotate(h.t * h.vx / 30); g.fill_style = "#e8b04a"; g.begin_path(); g.arc(0, 0, 22, 0, 6.283); g.fill(); g.stroke_style = "#c98a2a"; g.line_width = 3; g.stroke(); g.stroke_style = "rgba(160,90,20,.8)"; g.line_width = 2.5; g.begin_path()
			var a := 0.0
			while a < 12: g.line_to(cos(a) * a * 1.5, sin(a) * a * 1.5); a += .3
			g.stroke()
			for i in 8: g.fill_style = "#d79b3a"; g.circle(cos(i * .785) * 20, sin(i * .785) * 20, 3)
		"note":
			g.font("900 16px Rubik, sans-serif"); g.text_align = 1; g.text_baseline = 1; var cs := ["#ff5fd2", "#f2b632", "#7be3ff", "#7be38f"]
			for i in 5: var y := -fmod(T * 18 + i * 14, 60); g.fill_style = cs[i % 4]; g.fill_text("♫" if i % 2 else "♪", sin(T * 2 + i) * 14 + (i - 2) * 8, y)
			g.fill_style = "#8a6a3a"; g.fill_rect(-10, 8, 3, 22); g.fill_rect(-4, 8, 3, 18); g.fill_rect(2, 8, 3, 14)
		"farfalla":
			var fl := .35 + .65 * absf(sin(T * 7)); g.rotate(atan2(h.vy, h.vx) + PI / 2)
			for s in [-1, 1]:
				g.save(); g.scale(s * fl, 1); g.fill_style = "#7b5cff"; g.begin_path(); g.ellipse(9, -6, 10, 8, .4, 0, 6.283); g.fill()
				g.fill_style = "#f2b632"; g.begin_path(); g.ellipse(7, 7, 6, 5, -.4, 0, 6.283); g.fill(); g.restore()
			g.fill_style = "#222"; g.fill_rect(-1, -10, 2, 20)
	g.restore()
## troppe lune: in alto sullo schermo
func osp_draw_screen(x: Ctx, w: float, h: float) -> void:
	super(x, w, h)
	if INT: return
	for hh in HALL:
		if hh.k != "lune": continue
		var a := hall_alpha(hh); var T := now_s(); x.save(); x.global_alpha = a * .9
		for i in 7:
			var px := w * (.12 + i * .13) + sin(T * .6 + i) * 10; var py := 96 + sin(T * .8 + i * 1.7) * 18 + (i % 2) * 26; var r := 10.0 + (i % 3) * 5
			x.fill_style = "rgba(255,245,200,.18)"; x.circle(px, py, r * 2); x.fill_style = "#fff4c8"; x.circle(px, py, r); x.fill_style = "rgba(20,10,30,.85)"; x.circle(px + r * .45, py - r * .2, r * .85)
		x.restore()
func dealer_icon(c: Ctx, x: float, y: float, r: float) -> void:
	c.fill_style = "rgba(40,46,38,.9)"; c.stroke_style = "rgba(190,220,170,.9)"; c.line_width = 1.2; c.begin_path(); c.arc(x, y, r, 0, 6.283); c.fill(); c.stroke()
	c.fill_style = "#9fd38a"; c.begin_path(); c.ellipse(x, y, r * .32, r * .62, 0, 0, 6.283); c.fill()
func demo_mini(c: Ctx, ox: float, oy: float, sc: float, w: float) -> void:
	super(c, ox, oy, sc, w)
	if not MOSTRA_SPACCIATORI: return
	for d in DEALERS:
		var x: float = (d.x - ox) * sc; var y: float = (d.y - oy) * sc
		if x > 0 and y > 0 and x < w and y < w: dealer_icon(c, x, y, 4)

# ------------------------------------------------------------------ [7] l'Hangar 07014 (zona artigianale di Pontezzi). Dentro è sempre notte
var HANG_B: F = null
var HANG := {}
var QUEUE: Array = []
const DF := [78, 46, 144, 112]  # pista da ballo
func _hangar() -> void:
	var HM: Array = P("loc.hangar"); var hx: float = HM[0] * PXM; var hy: float = HM[1] * PXM
	for f: F in bgrid.get(int(hy / BCS) * BGW + int(hx / BCS), []):
		if f.L == 4 and pip(f.p, hx, hy): HANG_B = f; break
	var f := HANG_B
	var cx := f.cx if f else hx; var cy := f.cy if f else hy; var ang: float = f.ang if f else float(HM[2]); var ax := cos(ang); var ay := sin(ang)
	var hw := f.hw if f else 100.0; var hl := f.hl if f else 150.0
	# 0.31: la porta va sul lato del capannone più vicino a una strada; u = lungo quel muro, n = fuori dalla porta
	var best := {}
	for q in [[ay, -ax, hw], [-ay, ax, hw], [ax, ay, hl], [-ax, -ay, hl]]:
		var px: float = cx + q[0] * (q[2] + 150); var py: float = cy + q[1] * (q[2] + 150); var r = nearest_road_point(px, py)
		var d := Vector2(r[0] - px, r[1] - py).length() if r else 1e9
		if best.is_empty() or d < best.d: best = {nx = q[0], ny = q[1], off = q[2], d = d}
	var nx: float = best.nx; var ny: float = best.ny; var off: float = best.off
	var door := wall_door((cx + nx * (off + 40)) / PXM, (cy + ny * (off + 40)) / PXM, -nx, -ny)
	HANG = {cx = cx, cy = cy, ang = ang, ux = -ny, uy = nx, nx = nx, ny = ny, door = door}
	POIS.append({i = 9000 + POIS.size(), c = 0, n = "Hangar 07014", t = "nightclub", custom = "hangar", x = cx, y = cy, door = door})
	# fuori: la fila davanti alla porta e le macchine parcheggiate nel piazzale
	for k in 9:
		var s := k * 13 + 18.0
		QUEUE.append({x = door.x + nx * 18 + HANG.ux * s, y = door.y + ny * 18 + HANG.uy * s, a = atan2(-HANG.uy, -HANG.ux) + (randf() - .5) * .6, look = random_look(pick(HAIR), pick(SHIRTS)), bub = null, bt = 0.0})
	for k in 6:
		var p := free_spot_near(door.x + nx * (95 + (k % 2) * 55) + HANG.ux * ((k >> 1) * 55 - 55), door.y + ny * (95 + (k % 2) * 55) + HANG.uy * ((k >> 1) * 55 - 55))
		var c := make_car(p.x, p.y, ang + (PI if k % 2 else 0.0) + PI / 2, "", pick(CARCOLS)); c.model = pick(["panda", "berlina", "berlina", "pickup"]); c.keep = true; cars.append(c)
	# tetto con i pannelli solari (l'insegna al neon si disegna sopra, a parte, perché pulsa)
	if HANG_B:
		HANG_B.flat = func(c: Ctx, ff: F) -> void:
			c.fill_style = "#4f545b"; c.fill_path(ff.pv); c.save(); c.clip_path(ff.pv); c.translate(ff.cx, ff.cy); c.rotate(ff.ang)
			var u := -ff.hl + 8
			while u < ff.hl - 8:
				var v := -ff.hw + 8
				while v < ff.hw - 14:
					c.fill_style = "#2f4058"; c.fill_rect(u, v, 19, 30); c.stroke_style = "rgba(255,255,255,.12)"; c.line_width = 1; c.stroke_rect(u, v, 19, 30); v += 34
				u += 22
			c.restore()
func draw_neon(x: Ctx) -> void:
	var f := HANG_B
	if not f or Vector2(f.cx - cam_x, f.cy - cam_y).length() > 2200: return
	x.save(); x.translate(f.cx, f.cy); x.rotate(f.ang); x.text_align = 1; x.text_baseline = 1; var p := .75 + .25 * sin(time * 3)
	for q in [["HANGAR", f.hw - 48, 46], ["07014", f.hw - 14, 26]]:  # 07014 è il CAP di Ozieri
		x.font("900 " + str(q[2]) + "px Bungee, Impact, sans-serif"); x.line_width = 9; x.stroke_style = Color(1, 60 / 255.0, 210 / 255.0, .35 * p); x.stroke_text(q[0], 0, q[1])
		x.line_width = 3; x.stroke_style = "#ff5fd2"; x.stroke_text(q[0], 0, q[1]); x.fill_style = Color(1, 235 / 255.0, 250 / 255.0, p); x.fill_text(q[0], 0, q[1])
	x.restore()
## dentro: pista con le luci, DJ, bancone (si beve come negli altri bar), divanetti, gente che balla
func make_hangar(_p: Dictionary) -> Dictionary:
	var I := {name = "Hangar 07014", kind = "hangar", w = 300.0, h = 250.0, act = 1, floors = [{r = [0, 0, 300, 250], c = "#141219", tile = 20}], walls = [], solids = [], chairs = [], npcs = [], svc = [], stairs = [], door = {x = 150, w = 44}, spawn = [150, 232]}
	var S := func(r: Array, k: String, l = null, o := {}) -> void:
		var s := {r = r, k = k}
		if l: s.l = l
		s.merge(o); I.solids.append(s)
	S.call([118, 20, 64, 20], "dj", "DJ"); S.call([88, 6, 24, 26], "cassa"); S.call([188, 6, 24, 26], "cassa"); S.call([0, 40, 10, 150], "bottiglie"); S.call([22, 40, 20, 150], "banco", "Bancone")
	for y in [52, 112, 172]: S.call([264, y, 32, 34], "divano", null, {c = "#5a2346"})
	for y in [69, 129, 189]: S.call([244, y - 8, 14, 16], "tavolo")
	var dj := random_look("#111", "#1d1d1f"); dj.merge({glasses = 1, cap = 1, capHex = "#ff5fd2"}, true)
	I.npcs.append({x = 150, y = 10, a = PI / 2, look = dj, name = "DJ", walk = 0.0}); I.npcs.append({x = 16, y = 110, a = 0, look = bartender(), walk = 0.0}); I.npcs.append({x = 16, y = 160, a = 0, look = bartender(), walk = 0.0})
	for i in 14:
		var c := i % 5; var r := int(i / 5); var x: float = DF[0] + 16 + c * 28 + (r % 2) * 12; var y: float = DF[1] + 16 + r * 30
		if absf(x - 150) < 16 and y > DF[1] + 70: continue
		I.npcs.append({x = x, y = y, bx = x, by = y, a = randf() * 6.28, ph = randf() * 6.28, dance = 1, walk = 0.0, path = [0], look = random_look(pick(HAIR), pick(["#ff5fd2", "#7be3ff", "#f2b632", "#e9e6df", "#1d1d1f", "#8e44ad"]))})
	for y in [60, 92, 120, 152, 180, 212]: I.npcs.append({x = 282, y = y, a = PI, seated = true, look = random_look(pick(HAIR), pick(SHIRTS)), walk = 0.0})
	I.svc.append({x = 56, y = 118, label = "BEVI", drink = 1, items = DRINKS}); I.svc.append({x = 150, y = DF[1] + DF[3] + 12, label = "BALLA", dance = 1, items = [{n = "Balla", p = 0, hp = 0}]})
	I.talk = [["narr", BN.hangar_entra]]; return I
func draw_furniture(x: Ctx, o: Dictionary) -> bool:
	if o.k == "dj":
		var r: Array = o.r; var ox: float = r[0]; var oy: float = r[1]; var w: float = r[2]; var h: float = r[3]
		x.fill_style = "#1b1b20"; rrc(x, ox, oy, w, h, 3)
		for cx in [ox + 14, ox + w - 14]:
			x.fill_style = "#333"; x.circle(cx, oy + h / 2, 7); x.save(); x.translate(cx, oy + h / 2); x.rotate(time * 4); x.fill_style = "#ff5fd2"; x.fill_rect(-1, -6, 2, 4); x.restore()
		x.fill_style = "#7be3ff"
		for i in 6: x.fill_rect(ox + 26 + i * 2, oy + 4, 1.2, 4 + ((sin(time * 9 + i) * .5 + .5) * 8))
		return true
	return super(x, o)
func osp_draw_int(x: Ctx, I: Dictionary) -> void:
	super(x, I)
	if I.get("kind") != "hangar": return
	var i := 0
	while i * 16 < DF[2]:
		var j := 0
		while j * 16 < DF[3]:
			var k := (i * 37 + j * 53 + int(time * 6) * 17) % 360
			x.fill_style = hsla(k, .85, .55, .32 + .22 * sin(time * 5 + i + j)); x.fill_rect(DF[0] + i * 16 + 1, DF[1] + j * 16 + 1, 14, 14); j += 1
		i += 1
	x.font("900 12px Bungee, Impact, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_style = "#ff5fd2"; x.fill_text("HANGAR 07014", 150, I.h - 26)
func osp_draw_int_top(x: Ctx, I: Dictionary) -> void:
	super(x, I)
	if I.get("kind") != "hangar": return
	x.save(); x.composite("lighter")
	for k in 4:
		var a := PI / 2 + sin(time * (.7 + k * .23) + k * 1.7) * .9; var c: Color = [Color8(255, 80, 210), Color8(80, 200, 255), Color8(255, 210, 80), Color8(120, 255, 140)][k]; var ox := 110 + k * 27.0
		var g := Ctx.radial(ox, 30, 4, ox, 30, 190); g.add_color_stop(0, Color(c, .35)); g.add_color_stop(1, Color(c, 0))
		x.fill_style = g; x.begin_path(); x.move_to(ox, 30); x.line_to(ox + cos(a - .13) * 200, 30 + sin(a - .13) * 200); x.line_to(ox + cos(a + .13) * 200, 30 + sin(a + .13) * 200); x.close_path(); x.fill()
	x.restore()
	if not DN.on and Vector2(player.x - 150, player.y - (DF[1] + DF[3] + 12)).length() < 60:
		x.font("800 7px Rubik, sans-serif"); x.text_align = 1; x.fill_style = "#f2b632"; x.fill_text("♪ BALLA ♪", 150, DF[1] + DF[3] + 26)

## il ballo: tocca a tempo quando il cerchio si chiude; se balli bene qualcuno ti offre da bere
var DN := {on = 0, t0 = 0.0, B = .6, n = 16, hits = 0, sc = 0, last = -1, done = {}, msg = "", col = ""}
func dance_start() -> void:
	if DN.on: return
	DN.merge({on = 1, t0 = now_s() + 1.2, hits = 0, sc = 0, last = -1, done = {}, msg = "Tocca quando il cerchio giallo si chiude", col = ""}, true); paused = true; sfx("tick")
func dance_frame() -> void:
	if not DN.on: return
	var t: float = now_s() - DN.t0; var b := floori(t / DN.B)
	if t >= 0 and b != DN.last and b < DN.n:
		DN.last = b; tone(70, .12, "sine", .25, 40)
		if b % 2: noise(.05, .08, 6000)
	if t > DN.n * DN.B + .4: dance_end()
## t = secondi dall'inizio (per le prove): conta l'errore dal colpo più vicino
func dance_tap(t := -1.0) -> void:
	if not DN.on: return
	if t < 0: t = now_s() - DN.t0
	var b := roundi(t / DN.B)
	if b < 0 or b >= DN.n or DN.done.has(b): return
	var e := absf(t - b * DN.B); var g := 2 if e < .1 else (1 if e < .2 else 0)
	if g: DN.done[b] = 1
	DN.sc += g; DN.hits += 1; DN.msg = "PERFETTO!" if g == 2 else ("Bene" if g == 1 else "Fuori tempo"); DN.col = "#7be38f" if g == 2 else ("#f2b632" if g else "#ff6a5d")
	if g: tone(1320 if g == 2 else 990, .06, "triangle", .06)
func dance_end() -> void:
	if not DN.on: return
	DN.on = 0; paused = false; NT.fun += DN.sc
	if DN.sc >= DN.n:
		banner("Che serata!", "Divertimento +" + str(DN.sc), 1600); sfx("win")
		dopo_timer(.7, func() -> void: say([["gente", pick(BN.ballo_offre)]], func() -> void: drink(.16, "Offerto da un ballerino")))
	else: banner("Fine del pezzo", pick(BN.ballo_male), 2000)
func dopo_render(dt: float) -> void:
	super(dt); dance_frame()
func osp_overlay(hud) -> void:
	super(hud)
	if not DN.on: return
	var x: Ctx = hud.x; var W_: float = hud.W; var H_: float = hud.H
	x.fill_style = "rgba(8,4,16,.74)"; x.fill_rect(0, 0, W_, H_); hud.hit(Rect2(0, 0, W_, H_), func(_p) -> void: pass)
	var cx := W_ / 2; var y := H_ / 2 - 190
	hud.t("IN PISTA", cx, y + 14, "400 24px Bungee", "#ff5fd2", 1, 1); y += 36
	hud.t(DN.msg, cx, y + 9, "14px Rubik", DN.col if DN.col != "" else "#d8d2e0", 1, 1); y += 32
	var t: float = now_s() - DN.t0; var ph: float = t / DN.B - floorf(t / DN.B)
	var s := 2.6 if t < 0 else 1 + 1.6 * (1 - ph); var cy := y + 85
	x.fill_style = "#ff5fd2"; x.global_alpha = .85; x.circle(cx, cy, 30 * (1 + .15 * maxf(0, 1 - ph * 4))); x.global_alpha = 1
	x.stroke_style = "#f2b632"; x.line_width = 5; x.begin_path(); x.arc(cx, cy, 30 * s - 2.5, 0, TAU); x.stroke(); y += 170 + 18
	var r := Rect2(cx - 105, y, 210, 76); hud.rr(r, 18, "#f2b632"); hud.t("TOCCA", cx, y + 38, "900 22px Rubik", "#1b1206", 1, 1)
	hud.hit(r, func(_p) -> void: dance_tap()); y += 90
	hud.rr(Rect2(cx - 110, y, 220, 10), 5, "#333"); hud.rr(Rect2(cx - 110, y, 220 * minf(1, DN.sc / (DN.n * 2.0)), 10), 5, "#7be38f")
	hud.t("Divertimento: " + str(DN.sc), cx, y + 26, "13px Rubik", "#fff", 1, 1)

# ------------------------------------------------------------------ [8] il 46 e Pattada sulla mappa grande
var IL46: Array = []
var TAB46 := {}
var BIGLBL: Array = []
func near46(x: float, y: float, r: float) -> bool:
	for i in range(1, IL46.size()):
		if seg_d2(x, y, IL46[i - 1].x, IL46[i - 1].y, IL46[i].x, IL46[i].y) < r * r: return true
	return false
func district_at(x: float, y: float) -> String:
	return "Il 46" if near46(x, y, 450) else super(x, y)
func demo_big(c: Ctx, X: Callable, Y: Callable, s: float) -> void:
	super(c, X, Y, s)
	if MOSTRA_SPACCIATORI and s >= bW / 30000:
		for d in DEALERS:
			var x: float = X.call(d.x); var y: float = Y.call(d.y)
			if x > -10 and y > -10 and x < bW + 10 and y < bH + 10: dealer_icon(c, x, y, 6)
	if s < bW / 40000: return
	c.save(); c.font("400 15px Bungee, Impact, sans-serif"); c.text_align = 1; c.text_baseline = 1; c.join("round")
	# il 46: fascia chiara lungo la statale e il nome ripetuto lungo la strada
	c.save(); c.stroke_style = "rgba(255,233,168,.28)"; c.line_width = maxf(8, s * 380); c.cap("round"); c.begin_path()
	for i in IL46.size():
		if i: c.line_to(X.call(IL46[i].x), Y.call(IL46[i].y))
		else: c.move_to(X.call(IL46[i].x), Y.call(IL46[i].y))
	c.stroke(); c.restore()
	for i in [1, 3, 6]:
		if i + 1 >= IL46.size(): continue
		var a: Vector2 = IL46[i]; var b: Vector2 = IL46[i + 1]; var x: float = X.call((a.x + b.x) / 2); var y: float = Y.call((a.y + b.y) / 2)
		var an := atan2(float(Y.call(b.y)) - float(Y.call(a.y)), float(X.call(b.x)) - float(X.call(a.x)))
		if an > PI / 2: an -= PI
		if an < -PI / 2: an += PI
		if x < -80 or y < -30 or x > bW + 80 or y > bH + 30: continue
		c.save(); c.translate(x, y); c.rotate(an); c.line_width = 5; c.stroke_style = "rgba(0,0,0,.75)"; c.stroke_text("Il 46", 0, 0); c.fill_style = "#ffe9a8"; c.fill_text("Il 46", 0, 0); c.restore()
	for l in BIGLBL:
		var x: float = X.call(l.x); var y: float = Y.call(l.y)
		if x < -80 or y < -30 or x > bW + 80 or y > bH + 30: continue
		c.save(); c.translate(x, y); c.rotate(l.a); c.line_width = 5; c.stroke_style = "rgba(0,0,0,.75)"; c.stroke_text(l.t, 0, 0)
		c.fill_style = "#ff8fe0" if l.t.begins_with("Hangar") else "#ffe9a8"; c.fill_text(l.t, 0, 0); c.restore()
	c.restore()

# ------------------------------------------------------------------ aggiornamento, azioni, disegno
func osp_tick(dt: float) -> void:
	super(dt)
	for i in range(PBUB.size() - 1, -1, -1):
		var b: Dictionary = PBUB[i]; b.d -= dt
		if b.d <= 0 or not peds.has(b.p): PBUB.remove_at(i)
	for i in range(DROPS.size() - 1, -1, -1):
		var d: Dictionary = DROPS[i]; d.t -= dt
		if d.t <= 0: DROPS.remove_at(i); continue
		if not INT and Vector2(player.x - d.x, player.y - d.y).length() < (24 if player.in_car else 16):
			give_money(d.v, "Raccolti da terra"); sfx("pick"); tone(1900, .06, "square", .05); DROPS.remove_at(i)
	NT.alc = maxf(0, NT.alc - dt * .0055); crowd_tick(dt); fx_apply()
	fumo_tick(dt); hall_tick(dt)
	if INT and INT.get("kind") == "hangar":
		var T := now_s()
		for n in INT.npcs:
			if n.get("dance"): n.x = n.bx + sin(T * 2 + n.ph) * 3; n.y = n.by + cos(T * 1.7 + n.ph) * 2; n.a = n.ph + sin(T * 1.5 + n.ph) * 1.3; n.walk += dt * 9
	for q in QUEUE:
		if q.bt > 0:
			q.bt -= dt
			if q.bt <= 0: q.bub = null
	if not INT and Vector2(player.x - HANG.door.x, player.y - HANG.door.y).length() < 200 and randf() < dt * .25:
		var q: Dictionary = pick(QUEUE); q.bub = pick(BN.hangar_fila); q.bt = 3.5
func osp_act() -> bool:
	if super(): return true
	if INT or player.in_car: return false
	for d in DEALERS:
		if absf(d.x - player.x) > 250 or absf(d.y - player.y) > 250: continue
		var s := dealer_spot(d)
		if Vector2(s.x - player.x, s.y - player.y).length() < 30: set_act("PARLA", func() -> void: talk_dealer(d)); return true
	return false
func osp_draw(x: Ctx) -> void:
	super(x)
	for d in DROPS:
		if not vis(d): continue
		var b := sin(time * 5 + d.x) * .6; x.fill_style = "rgba(0,0,0,.3)"; x.fill_rect(d.x - 4, d.y - 1, 9, 5); x.fill_style = "#5fae6a"; x.fill_rect(d.x - 5, d.y - 3 + b, 9, 5)
		x.fill_style = "#e8f5e0"; x.font("800 4px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_text("€", d.x - .5, d.y - .5 + b); x.fill_style = "#f2c230"; x.circle(d.x + 5, d.y + 2, 1.8)
	for d in DEALERS:
		if absf(d.x - cam_x) > 1500 or absf(d.y - cam_y) > 1500: continue
		var s := dealer_spot(d)
		if not vis(s): continue
		var a: float = atan2(player.y - s.y, player.x - s.x) if Vector2(player.x - s.x, player.y - s.y).length() < 160 else s.get("wa", 0.0) + PI
		x.save(); x.translate(s.x, s.y); x.rotate(a); draw_person(x, d.look, {walk = 0.0, a = a}); x.restore()
	if not INT:
		for q in QUEUE:
			if not vis(q): continue
			x.save(); x.translate(q.x, q.y); x.rotate(q.a); draw_person(x, q.look, {walk = 0.0, a = q.a}); x.restore()
func osp_draw_top(x: Ctx) -> void:
	super(x)
	if INT: return
	draw_neon(x)
	for b in PBUB: bubble(x, b.p.x, b.p.y - 20, b.t)
	for h in HALL:
		if not h.scr and absf(h.x - cam_x) < 1400 and absf(h.y - cam_y) < 1400: draw_hall(x, h)
	for q in QUEUE:
		if q.bub: bubble(x, q.x, q.y - 20, q.bub)
	if Vector2(HANG.door.x - cam_x, HANG.door.y - cam_y).length() < 900:
		x.text_align = 1; x.text_baseline = 1; x.font("800 9px Rubik, sans-serif"); x.line_width = 3; x.stroke_style = "rgba(0,0,0,.8)"
		x.stroke_text("Hangar 07014", HANG.door.x, HANG.door.y - HANG.ny * 14); x.fill_style = "#ff8fe0"; x.fill_text("Hangar 07014", HANG.door.x, HANG.door.y - HANG.ny * 14)
