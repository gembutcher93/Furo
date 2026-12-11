extends "res://scripts/g/gk_codici.gd"
## audio.js (web 0.26–0.31): tre canali (musica, effetti, voci), musica del menu, dei locali e della radio,
## ambiente in città e in campagna, passi, voci dei dialoghi, radio in macchina (stazioni, DJ e pubblicità da data/radio.json).
## La musica è resa in file da scripts/Musica.gd (stessi stili del web), qui si decide solo cosa suona e quanto forte.

const LS_AUD := "furo_audio"
var AUD := {m = .7, s = .8, v = .8, mOn = true, sOn = true, vOn = true}
const CANALI := [["m", "Musica"], ["s", "Effetti"], ["v", "Voci e dialoghi"]]
func aud_apply() -> void:
	ls_set(LS_AUD, AUD)
	if suono:
		for k in ["m", "s", "v"]: suono.canali[k] = float(AUD[k]) if AUD[k + "On"] else 0.0
func aud_cambia(k: String, dv: float) -> void:
	if dv == 0: AUD[k + "On"] = not AUD[k + "On"]
	else: AUD[k] = clampf(snappedf(float(AUD[k]) + dv, .1), 0, 1); AUD[k + "On"] = true
	aud_apply(); sfx("tick")
	if k == "s" and dv != 0: sfx("pick")
	if k == "v" and dv != 0: voice("rai", 20)

var RD := {}
var RADIO := {on = true, st = "", duck = 0, talkT = 25.0, n = 0}
var radio_show_t := 0; var radio_dj = null  # {t, fino}
var _aud_timer: Timer
func prima_della_mappa(m: Node2D) -> void:
	super(m)
	AUD.merge(ls_get(LS_AUD, {}), true)
	RD = JSON.parse_string(FileAccess.get_file_as_string("res://data/radio.json"))
	RADIO.st = RD.stazioni[0].id; RADIO.merge(ls_get("furo_radio", {}), true); RADIO.duck = 0
	aud_apply()
	_aud_timer = Timer.new(); _aud_timer.wait_time = .1; _aud_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	_aud_timer.timeout.connect(_aud_tick); m.add_child(_aud_timer); _aud_timer.start()

# ------------------------------------------------------------------ chi suona adesso
var menu_t := false
func drone_start() -> void: menu_t = true  # il bordone del menu è diventato il tema sardo (stile "menu")
func drone_stop() -> void: menu_t = false
const VENUE_STY := {bar = "locale", cardinale = "locale", gelateria = "locale", pizzeria = "locale", soppalco = "locale", centrale = "hangar", hangar = "hangar"}
var VENUES = null
func venue_list() -> Array:
	if VENUES == null:
		VENUES = []
		for p in POIS:
			var k: String = "hangar" if p.get("custom") == "hangar" else shop_kind(p)
			var st = VENUE_STY.get(k)
			if not st or not p.get("door"): continue
			VENUES.append({x = p.door.x, y = p.door.y, st = st, r = 900.0 if k == "hangar" else (500.0 if k == "centrale" else 300.0)})
	return VENUES
func stazione(id: String) -> Dictionary:
	for s in RD.stazioni:
		if s.id == id: return s
	return {}
func mus_decide() -> Array:
	var want := ""; var vol := 0.0; var lp := 18000.0
	if menu_t and menu_on(): want = "menu"; vol = .75
	elif started and not intro_on():
		var v = player.in_car
		if v and RADIO.on and not INT: want = stazione(RADIO.st).get("stile", "nuraghe"); vol = .35 if RADIO.duck else .8
		elif INT:
			var st = VENUE_STY.get(INT.get("kind", ""))
			if st and not DN.on: want = st; vol = .7
		else:
			for V in venue_list():
				var d := Vector2(player.x - V.x, player.y - V.y).length()
				if d < V.r:
					var f: float = 1 - d / V.r
					if f * .45 > vol: want = V.st; vol = f * .45; lp = 380 + f * 500
	return [want, vol, lp]

# ------------------------------------------------------------------ ambiente (canale effetti)
var AMB := {ev = 2.0, bell = 40.0}
func is_night() -> bool: return NIGHT.v > .5 or (INT != null and INT.get("kind") == "hangar")
func town_f() -> float:
	if cur_district == "Campagna": return 0.0
	var n := 0
	for c in cars:
		if c.ai != "" and Vector2(c.x - player.x, c.y - player.y).length() < 900: n += 1
	return minf(1, .35 + n * .15)
func _aud_tick() -> void:
	if not suono: return
	var m := mus_decide(); suono.musica(m[0], m[1], m[2])
	var out: bool = started and not paused and INT == null and not menu_on()
	var tf := town_f() if out else 0.0
	var v = player.in_car if loaded else null
	var now := Time.get_ticks_msec() / 1000.0
	var A: Dictionary = suono.amb
	A.wind_t = (.012 if tf else .05 + .02 * sin(now * .23)) if out and not muted else 0.0; A.wind_f = 300 + 120 * sin(now * .17)
	A.hum_t = tf * .03 if not muted else 0.0
	var sp := Vector2(v.vx, v.vy).length() if v else 0.0
	var air: bool = v != null and (v.heli or v.plane)
	A.eng_t = ((.05 if air else .035 + .035 * minf(1, sp / 300)) if out and v and not muted else 0.0)
	if v:
		var rpm: float = v.x_.get("rpm", 0.0) if v.heli and v.x_ is Dictionary else 0.0
		A.f1 = (70 + sp * .06 if v.plane else 24 + rpm * 8) if air else 38 + sp * .2
		A.f2 = (140 + sp * .12 if v.plane else 12.0) if air else 19 + sp * .1
		A.efl = (900.0 if v.plane else 260.0) if air else 260 + sp * 1.3
	if not out or muted: return
	var dt := .1; AMB.ev -= dt; AMB.bell -= dt
	if AMB.bell <= 0:
		AMB.bell = 70 + randf() * 90
		if tf:
			for i in 3 + randi() % 3:
				for rv in [[1, .05], [2.4, .025], [3, .02], [4.2, .012]]: suono.tone(392 * rv[0], 3.2, "sine", rv[1] * .8, 0, i * 1.6)
	if AMB.ev > 0: return
	AMB.ev = 2 + randf() * 5; var r := randf()
	if is_night():
		for i in 6: suono.tone(4600 + randf() * 200, .03, "sine", .012, 0, i * .07)  # grilli
		if r < .2: AMB.ev = .5
	elif r < (.45 if tf else .75):  # uccelli
		var f := 2600 + randf() * 1800
		for i in 2 + randi() % 4: suono.tone(f * (1 + randf() * .2), .08, "sine", .02, f * (1.4 if randf() < .5 else .7), i * .12)
	elif tf:
		if r < .8:  # voci lontane
			for i in 3 + randi() % 5: suono.noise(.09, .035, 300 + randf() * 600, i * .13 + randf() * .05, 4)
		else: suono.noise(1.6, .04, 500, 0, .5); suono.tone(55 + randf() * 20, 1.4, "sawtooth", .012, 40, 0, "s", 240)  # una macchina che passa
	elif r < .85:
		for i in 2: suono.noise(.12, .03, 900, i * .22, 3)  # un cane lontano

## passi: un tocco leggero ogni passo, più cupo nell'erba
var step_ph := 0
func step_foot(dt: float) -> void:
	super(dt)
	if not suono or muted: return
	var ph := floori(player.walk / 3.2)
	if ph != step_ph:
		step_ph = ph; var g: bool = INT == null and not on_road_at(player.x, player.y)
		suono.noise(.05, .05 if g else .07, 500 if g else 1500, 0, 1.2)

# ------------------------------------------------------------------ voci dei dialoghi (canale voci)
const VPITCH := {rai = 120, manunta = 105, gem = 110, luca = 115, aldo = 125, vicky = 220, alessia = 230, luciennn = 118, testarossa = 100, narr = 0}
func voice(who: String, n_car: int) -> void:
	if not suono or muted or who == "" or VPITCH.get(who, -1) == 0: return
	var h := 0
	for c in who: h = (h * 31 + c.unicode_at(0)) & 0xffffffff
	if h >= 0x80000000: h -= 0x100000000
	var f0: float = VPITCH.get(who, 140 + absi(h) % 120)
	for i in mini(10, 3 + n_car / 12):
		suono.tone(f0 * (1 + (hrr_(h, i, 4) - .5) * .25), .07, "sawtooth", .05, 0, i * .085, "v", 700 + hrr_(h, i, 5) * 900)
func hrr_(b: int, s: int, k: int) -> float:
	var x := sin(b * 12.9898 + s * 78.233 + k * 37.719) * 43758.5453
	return x - floorf(x)
func next_line() -> void:
	var l = dlg_queue[0] if dlg_queue.size() else null
	var typing := dlg_full != "" and dlg_typing < dlg_full.length()
	super()
	if not typing and l and dlg_open: voice(str(l[0]), str(l[1]).length())

# ------------------------------------------------------------------ radio in macchina
func radio_unlocked(s: Dictionary) -> bool: return not s.get("sblocca") or bool(ls_get(s.sblocca, 0))
func radio_save() -> void: ls_set("furo_radio", {on = RADIO.on, st = RADIO.st})
func radio_mostra() -> void: radio_show_t = Time.get_ticks_msec()
func radio_next() -> void:
	if not player.in_car: return
	var L: Array = RD.stazioni.filter(radio_unlocked)
	if not RADIO.on: RADIO.on = true
	else:
		var i := L.find(stazione(RADIO.st)); RADIO.st = L[(i + 1) % L.size()].id
	RADIO.talkT = 4 + randf() * 4; radio_save(); radio_mostra(); sfx("tick")
func radio_off() -> void:
	if not player.in_car: return
	RADIO.on = not RADIO.on; radio_save(); radio_mostra(); sfx("tick")
func radio_set(id: String) -> void:
	if not stazione(id).is_empty(): RADIO.st = id; RADIO.on = true; radio_save()
func radio_talk() -> void:
	var s := stazione(RADIO.st)
	if s.is_empty(): return
	RADIO.n += 1; var ad: bool = RADIO.n % 3 == 0
	var t: String = pick(RD.pubblicita) if ad else pick(s.frasi)
	radio_dj = {k = "PUBBLICITÀ" if ad else s.dj, t = t, fino = Time.get_ticks_msec() + mini(7000, 2500 + t.length() * 45)}; RADIO.duck = 1
	if ad:
		for i in 3:
			if suono: suono.tone([880, 1175, 1568][i], .18, "triangle", .05, 0, i * .12, "m")
	else: voice(s.id, t.length())
var _radio_acc := 0.0; var _radio_was = null
func osp_tick(dt: float) -> void:
	super(dt)
	var v = player.in_car
	if v and v != _radio_was and started: RADIO.talkT = 8 + randf() * 6; radio_mostra()
	_radio_was = v
	if radio_dj and Time.get_ticks_msec() > radio_dj.fino: radio_dj = null; RADIO.duck = 0
	if not v: radio_dj = null; RADIO.duck = 0; return
	if not RADIO.on or INT or paused: return
	_radio_acc += dt
	if _radio_acc >= .5:
		_radio_acc -= .5; RADIO.talkT -= .5
		if RADIO.talkT <= 0: RADIO.talkT = 35 + randf() * 30; radio_talk()
func tasto(e: InputEvent) -> void:
	super(e)
	if e is InputEventKey and e.pressed and not e.echo and started and e.physical_keycode == KEY_N: radio_next()
func btn_visibile(n: String) -> bool:
	if n == "radio" or n == "radiooff": return player.in_car != null and INT == null
	return super(n)
func btn_testo(n: String) -> Array:
	if n == "radio": return ["📻", "", ""]
	if n == "radiooff": return ["🔇", "", ""]
	return super(n)
func premi(n: String) -> void:
	if n == "radio": radio_next(); return
	if n == "radiooff": radio_off(); return
	super(n)
## nome della stazione in alto (2,2 s) e il DJ in basso
func osp_overlay(hud) -> void:
	super(hud)
	var x: Ctx = hud.x; var W_: float = hud.W; var H_: float = hud.H
	var dt_ := Time.get_ticks_msec() - radio_show_t
	if dt_ < 2500 and player.in_car:
		var a := clampf(dt_ / 300.0, 0, 1) * clampf((2500 - dt_) / 300.0, 0, 1)
		var s := stazione(RADIO.st); var on: bool = RADIO.on and not s.is_empty()
		var b: String = "📻 " + (s.nome if on else "Radio spenta"); var r: String = (" " + s.freq + " FM") if on else ""
		var w: float = hud.tw(b, "700 13px Rubik") + hud.tw(r, "500 13px Rubik") + 28
		var y: float = hud.ins.y + 14 - 20 * (1 - a)
		x.global_alpha = a
		hud.rr(Rect2(W_ / 2 - w / 2, y, w, 28), 14, "rgba(12,10,18,.88)", "#f2b632")
		hud.t(b, W_ / 2 - w / 2 + 14, y + 14, "700 13px Rubik", "#f2b632", 0, 1)
		hud.t(r, W_ / 2 - w / 2 + 14 + hud.tw(b, "700 13px Rubik"), y + 14, "500 13px Rubik", "#f6ead0", 0, 1)
		x.global_alpha = 1
	if radio_dj and not dlg_open:
		var w := minf(W_ * .78, 380.0); var txt: String = radio_dj.k + "  " + radio_dj.t
		var L: Array = hud.a_capo(txt, "500 12px Rubik", w - 20); var h := L.size() * 16.0 + 12
		var y: float = H_ - hud.ins.w - 186 - h
		hud.rr(Rect2(W_ / 2 - w / 2, y, w, h), 10, "rgba(12,10,18,.8)")
		for i in L.size(): hud.t(L[i], W_ / 2, y + 6 + 8 + i * 16, "500 12px Rubik", "#efe6d2", 1, 1)
