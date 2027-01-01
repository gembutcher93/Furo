extends "res://scripts/g/g4_negozi.gd"
## story.js + life.js + demo.js della web app: salvataggio, dialoghi, telefonate, banner, armi e combattimento,
## missione 1 "Il pacco", menu e creazione del personaggio, zaino, ruota delle armi, gente che reagisce,
## 20 codici a barre, schermata di fine prova, bus ARST, quattro missioni secondarie, notte e ronde, pulsante azione.
## La parte visiva dei pannelli (HTML nella web app) è in scripts/Hud.gd, che legge questo stato.

# ------------------------------------------------------------------ salvataggio (localStorage → user://)
const SAVE_KEY := "resolza_save_v1"
var LS := {}
func _ls_load() -> void:
	var f := FileAccess.open("user://furo.json", FileAccess.READ)
	if f: var d = JSON.parse_string(f.get_as_text()); LS = d if d is Dictionary else {}
var _prova: bool = Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--shot="))
func _ls_store() -> void:
	if _prova: return  # G0.11: le prove con DebugShot non toccano i salvataggi veri (restano in memoria)
	var ts := Time.get_ticks_usec()
	var f := FileAccess.open("user://furo.json", FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(LS)); ev_t("salvataggio", ts)
func ls_get(k: String, def = null):
	return LS.get(k, def)
func ls_set(k: String, v) -> void: LS[k] = v; _ls_store()
func load_save():
	var s = LS.get(SAVE_KEY)
	return s if s is Dictionary else null
func write_save() -> bool:
	var pos = int_return if INT else ({x = player.in_car.x, y = player.in_car.y} if player.in_car else {x = player.x, y = player.y})
	var lk: Dictionary = player.look.duplicate(); lk.erase("_k")
	var sv := {look = lk, ricetta = preload("res://scripts/Personaggio3D.gd").da_creatore(lk, SKINS, HAIRCOLS, CLOTHES, PANTS), name = player.name, m1 = M1_step, weapon = player.weapon, money = player.money, inv = player.inv, pos = pos, at = Time.get_unix_time_from_system() * 1000}
	salva_extra(sv); ls_set(SAVE_KEY, sv)
	return true
func salva_extra(_d: Dictionary) -> void: pass  # 0.14.0: i moduli dopo aggiungono i loro campi
func impostazioni_salva() -> void: ls_set("resolza_zoom", user_zoom)

const DEFAULT_LOOK := {sex = "m", skin = 1, hair = 1, style = 1, shirt = 0, pants = 0, top = "maglietta", width = 1}
const HS_NOME := {rasato = "rasato", corti = "corti", lunghiLisci = "lunghi lisci", cresta = "cresta", coda = "coda", pelato = "pelato", undercut = "undercut", tirati = "tirati indietro", sfumati = "sfumati", ricci = "ricci", afro = "afro", chignon = "chignon", raccolti = "raccolti", lunghiMossi = "lunghi mossi", caschetto = "caschetto", dreadlock = "dreadlock"}

# ------------------------------------------------------------------ dialoghi, telefonate, banner, obiettivo
var SPEAKERS := {suppio = {n = "Supio", c = "#ff9d3d"}, marilena = {n = "Marilena", c = "#e07ac0"}, timpanari = {n = "Timpanari", c = "#7bc7e3"}, gem = {n = "Gem Butcher", c = "#f2b632"},
	luca = {n = "Luca", c = "#e8473b"}, vicky = {n = "Vicky", c = "#c9a7ff"}, aldo = {n = "Aldo", c = "#9fd3e6"}, tu = {n = "", c = "#5fb7c9"}, corvo = {n = "Scagnozzo", c = "#ff4a3d"}, narr = {n = "", c = "#b9b2a2"},
	bonaria = {n = "Tzia Bonaria", c = "#e8b86a"}, annetta = {n = "Tzia Annetta", c = "#e8b86a"}, bachis = {n = "Tziu Bachis", c = "#9fd38a"}, larentu = {n = "Tziu Larentu", c = "#7bc7e3"},
	peppina = {n = "Tzia Peppina", c = "#e07ac0"}, antoni = {n = "Antoni", c = "#f2b632"}}
var dlg_queue: Array = []
var dlg_done = null
var dlg_typing := 0
var dlg_full := ""
var dlg_name := ""
var dlg_col := "#fff"
var dlg_who := ""
var dlg_expr := "normale"
var dlg_acc := 0.0
var call_open := false
var call_who := ""
var call_cb = null
var call_ring := 0.0
var banner_st = null   # {t, sub, fino}
var district_st = null  # {n, fino}
var main_obj := ""
var obj_min := false
var obj_timer := 0.0
var hurt_t := 0.0
func speaker_name(k: String) -> String:
	if k == "tu": return player.name
	return SPEAKERS.get(k, {n = ""}).n
func say(lines: Array, done = null) -> void:
	dlg_queue = lines.duplicate(); dlg_done = done; dlg_open = true; dlg_full = ""; dlg_typing = 0
	por_reset()
	next_line()
func line_expr(l: Array) -> Array:
	var tx: String = l[1]; var ex := "normale"
	if l.size() > 2: ex = l[2]
	var m := RegEx.create_from_string("^\\[(\\w+)\\]\\s*").search(tx)
	if m: ex = m.get_string(1); tx = tx.substr(m.get_end())
	return [tx, ex]
func next_line() -> void:
	if dlg_full != "" and dlg_typing < dlg_full.length(): dlg_typing = dlg_full.length(); return
	if dlg_queue.is_empty():
		dlg_open = false; dlg_full = ""; var d = dlg_done; dlg_done = null
		if d: d.call()
		return
	var l: Array = dlg_queue.pop_front()
	var sp: Dictionary = SPEAKERS.get(l[0], SPEAKERS.narr)
	var te := line_expr(l)
	dlg_who = l[0]; dlg_name = speaker_name(l[0]); dlg_col = sp.c; dlg_expr = te[1]
	dlg_full = te[0].replace("{nome}", player.name); dlg_typing = 0; dlg_acc = 0
func dlg_tick(dt: float) -> void:
	if dlg_open and dlg_typing < dlg_full.length():
		dlg_acc += dt
		while dlg_acc >= 0.03 and dlg_typing < dlg_full.length(): dlg_acc -= 0.03; dlg_typing = mini(dlg_full.length(), dlg_typing + 2)
func set_objective(text: String, target = null) -> void:
	main_obj = text; obj_render(true)
	MISS.clear()
	if target: MISS.append({t = target.t, d = text, x = target.x, y = target.y})
func obj_render(expand := false) -> void:
	if expand: obj_min = false; obj_timer = 7.0
func banner(t: String, sub := "", ms := 3200) -> void:
	banner_st = {t = t, sub = sub, fino = Time.get_ticks_msec() + ms, da = Time.get_ticks_msec()}
func show_district(n: String) -> void: district_st = {n = n, fino = Time.get_ticks_msec() + 2400, da = Time.get_ticks_msec()}
func phone_call(who: String, on_answer: Callable) -> void:
	call_open = true; call_who = who; call_cb = on_answer; call_ring = 1.6; sfx("ring")
	Input.vibrate_handheld(300)
func answer_call() -> void:
	if not call_open: return
	call_open = false; var cb = call_cb; call_cb = null
	if cb: cb.call()
func flash_hurt() -> void: hurt_t = 0.25
func dopo_timer(s: float, fn: Callable) -> void: get_tree().create_timer(s, false).timeout.connect(fn)

# ------------------------------------------------------------------ luoghi della missione
var STUDIO_DOOR := {x = 30483 * PXM, y = 25373 * PXM, a = 0.217}
var STATION := {x = 49289 * U, y = 45237 * U}
var STATION_YARD := {}

# ------------------------------------------------------------------ combattimento
var foes: Array = []
## 0.13.4 (gp_salto): il passo di chi insegue e i suoi salti
func insegui(_f: E, _dx: float, _dy: float, _d: float, _v: float, _dt: float) -> void: pass
func salta_lui(_f: E, _dt: float) -> bool: return false
var crate = null
var carrying := false
func make_foe(x: float, y: float) -> E:
	var f := E.new(); f.x = x; f.y = y; f.hp = 60; f.max_hp = 60; f.state = "idle"; f.cd = 1 + randf(); f.seed = randf() * 1000
	f.look = {skin = int(randf() * 4), hair = 0, style = 0 if randf() < .5 else 1, width = 1.1 + randf() * .15, shirtHex = pick(["#2a2a2a", "#3a2f2a", "#20283a"]), pants = 0}
	f.x_["bandana"] = "#9b1c1c"
	return f
## 0.15.0: l'unico elenco delle armi. Il numero (player.weapon) sta nei salvataggi: le nuove vanno in coda.
## k = oggetto dello zaino; unica = non si compra, si riscatta allo sportello; quanti = quante persone prende un colpo (1);
## fuoco = {mun, cap, ric, cono, rosa, pallini}: munizione, colpi carichi, secondi per ricaricare, errore e apertura in radianti (gy_armi)
var WEAPONS := [{n = "Pugni", ic = "✊", k = "", dmg = 12, range = 24, cd = 0.38}, {n = "Leppa", ic = "leppa", k = "leppa", dmg = 30, range = 30, cd = 0.5},
	{n = "Revolver Broccu", ic = "revolver", k = "revolver", dmg = 60, range = 300, cd = 0.55, unica = true, fuoco = {mun = "colpi", cap = 6, ric = 1.8, cono = .02, rosa = 0.0, pallini = 1}},
	{n = "Resolza", ic = "resolza", k = "resolza", dmg = 26, range = 28, cd = 0.42, unica = true},
	{n = "Doppietta Monte Nieddu", ic = "doppietta", k = "doppietta", dmg = 136, range = 320, cd = 0.5, fuoco = {mun = "cartucce", cap = 2, ric = 1.7, cono = .025, rosa = .06, pallini = 8}},
	{n = "Catena", ic = "catena", k = "catena", dmg = 20, range = 42, cd = 0.62, quanti = 2},
	{n = "Spranga", ic = "spranga", k = "spranga", dmg = 42, range = 33, cd = 0.85}, {n = "Mazza", ic = "mazza", k = "mazza", dmg = 50, range = 35, cd = 1.0}]
func arma_i(k: String) -> int:
	for i in WEAPONS.size(): if WEAPONS[i].k == k: return i
	return 0
## chi prende il colpo di un'arma da mano: i più vicini davanti, tanti quanti ne prende l'arma (prima tutti quelli davanti)
var _presi: Array = []
func vicini_mano() -> Array:
	var L: Array = []
	for f in foes: if f.state != "dead": L.append(f)
	for p in peds: if p.state != "dead" and p.state != "ko": L.append(p)
	for a in animals: if a.state != "dead": L.append(a)
	return L
func arriva(_o) -> bool: return true  # gy_armi: niente colpi attraverso i muri
func scegli_presi(W_: Dictionary) -> void:
	var f := Vector2.from_angle(player.a); var C: Array = []
	for o in vicini_mano():
		if o is E and lv_clash(o, player): continue
		var d := Vector2(o.x - player.x, o.y - player.y); var l := d.length()
		if l < W_.range + 8 and d.dot(f) / (l if l else 1.0) > .2: C.append([l, o])
	C.sort_custom(func(a, b) -> bool: return a[0] < b[0]); _presi.clear()
	for c in C:
		if _presi.size() >= int(W_.get("quanti", 1)): break
		if arriva(c[1]): _presi.append(c[1])
func preso(o) -> bool: return _presi.any(func(q) -> bool: return is_same(q, o))
func colpisci_foe(f: E, dmg: float) -> void:
	f.hp -= dmg * (0.85 + randf() * .3); f.hurt = 0.2; f.wind = 0
	var d := Vector2(f.x - player.x, f.y - player.y).length()
	if d == 0: d = 1
	var kx = f.x + (f.x - player.x) / d * 14; var ky = f.y + (f.y - player.y) / d * 14
	if free_circle(kx, ky, 7): f.x = kx; f.y = ky
	if f.hp <= 0: f.state = "dead"; f.t = 999; f.a = randf() * 6.28; sfx("down")
func attack() -> void:
	if paused or dlg_open or call_open or player.in_car or player.atk_cd > 0 or not started: return
	var W_: Dictionary = WEAPONS[player.weapon]; player.atk_cd = W_.cd; player.atk = 0.001; sfx("slash" if player.weapon else "swing")
	scegli_presi(W_); var hit := preso; var any := false
	for f in foes: if f.state != "dead" and hit.call(f): any = true; colpisci_foe(f, W_.dmg)
	for p in peds:
		if p.state == "dead" or p.state == "ko" or not hit.call(p): continue
		any = true; hit_ped(p, W_)
	if hit_animals(hit, W_.dmg): any = true
	if any: sfx("hit")
func update_foes(dt: float) -> void:
	for f in foes:
		if f.state == "dead": continue
		f.hurt = maxf(0, f.hurt - dt); f.atk = f.atk + dt * 4 if f.atk > 0 else 0.0
		if f.atk > 1: f.atk = 0
		var dx = player.x - f.x; var dy = player.y - f.y; var d := Vector2(dx, dy).length()
		if d == 0: d = 0.01
		if salta_lui(f, dt): continue  # 0.13.4
		if player.in_car and not aloft():
			var s := Vector2(player.in_car.vx, player.in_car.vy).length()
			if d < 26 and s > 65: f.state = "dead"; f.t = 999; sfx("down"); continue
			if d < 160:
				var nx = f.x - dx / d * 80 * dt; var ny = f.y - dy / d * 80 * dt
				if free_circle(nx, ny, 7): f.x = nx; f.y = ny
				f.a = atan2(-dy, -dx); f.walk += dt * 14
			continue
		if f.state == "idle" and d < 260: f.state = "chase"
		if f.state != "chase": continue
		f.a = atan2(dy, dx)
		if d > 22 and f.wind <= 0:
			insegui(f, dx, dy, d, 78.0, dt)
			f.walk += dt * 16
		f.cd -= dt
		if d < 28 and f.cd <= 0 and f.wind <= 0: f.wind = 0.32
		if f.wind > 0:
			f.wind -= dt
			if f.wind <= 0:
				f.atk = 0.001; f.cd = 1.0 + randf() * .5; sfx("swing")
				if Vector2(player.x - f.x, player.y - f.y).length() < 32:
					player.hp -= 8 + randf() * 4; player.last_hurt = time; sfx("hurt"); flash_hurt()
					if free_circle(player.x + dx / d * 10, player.y + dy / d * 10, 7): player.x += dx / d * 10; player.y += dy / d * 10
	for i in foes.size():
		for j in range(i + 1, foes.size()):
			var a: E = foes[i]; var b: E = foes[j]
			if a.state == "dead" or b.state == "dead": continue
			var dx := b.x - a.x; var dy := b.y - a.y; var d := Vector2(dx, dy).length()
			if d < 16 and d > 0.1:
				var o := (16 - d) / 2; a.x -= dx / d * o; a.y -= dy / d * o; b.x += dx / d * o; b.y += dy / d * o

# ------------------------------------------------------------------ missione 1: Il pacco
var M1_step := 0
func m1_step() -> int: return M1_step
func _m1(n: int) -> void:
	match n:
		0:
			set_objective("")
			dopo_timer(2.5, func() -> void:
				if M1_step == 0: phone_call("Gem Butcher", func() -> void: say([
					["gem", "Ehi {nome}! Sono Gem. Disturbo?"], ["tu", "Dimmi, che succede?"],
					["gem", "Ho un problema e mi serve una mano. Passa un attimo in studio, piazzetta Mannu. Ti spiego lì."], ["tu", "Arrivo."]], func() -> void: go_step(1))))
		1: set_objective("Entra nello studio di Gem in piazzetta Mannu", {t = "Studio Podere 173", x = STUDIO.x, y = STUDIO.y})
		2: set_objective("Vai alla stazione di Ozieri-Chilivani a prendere il pacco", {t = "Stazione di Chilivani", x = STATION_YARD.x, y = STATION_YARD.y})
		3: set_objective("Fai fuori gli scagnozzi", {t = "Stazione di Chilivani", x = STATION_YARD.x, y = STATION_YARD.y})
		4: set_objective("Prendi il pacco", {t = "Il pacco", x = crate.x, y = crate.y})
		5: set_objective("Riporta il pacco a Gem, dentro lo studio", {t = "Studio Podere 173", x = STUDIO.x, y = STUDIO.y})
		6:
			set_objective("")
			if not ls_get(DEMO_FINE, 0): dopo_timer(1.5, func() -> void:
				if M1_step == 6 and not ls_get(DEMO_FINE, 0): open_end("fine"))
func go_step(n: int) -> void:
	M1_step = n; _m1(n)
	if n != 3 and n != 4: write_save()
## dove scatta lo scontro della missione 1 (0.29: nel deposito bagagli della stazione, vedi gg_stazione)
func m1_arrivato() -> bool: return Vector2(player.x - STATION_YARD.x, player.y - STATION_YARD.y).length() < 420
func spawn_fight() -> void:
	foes.clear(); var c := free_spot_near(STATION_YARD.x + 25, STATION_YARD.y + 10); crate = {x = c.x, y = c.y}
	for i in 3:
		var p := free_spot_near(crate.x + cos(i * 2.1) * 45, crate.y + sin(i * 2.1) * 45); foes.append(make_foe(p.x, p.y))
func story_update(dt: float) -> void:
	player.atk_cd = maxf(0, player.atk_cd - dt)
	if player.atk > 0:
		player.atk += dt * 5
		if player.atk > 1: player.atk = 0
	hurt_t = maxf(0, hurt_t - dt)
	update_foes(dt); side_update(dt); locals_update(dt)
	var near := func(t, r: float) -> bool: return Vector2(player.x - t.x, player.y - t.y).length() < r
	if M1_step == 1 and INT == STUDIO_INT and near.call(GEM, 30):
		say([["gem", "Eccoti, grazie di essere venuto."], ["gem", "Non posso muovermi, ho un cliente sul lettino e stasera ho un lavoro grosso."],
			["gem", "Il corriere ha lasciato il pacco con la mia attrezzatura nuova alla stazione di Chilivani. Mi serve per stasera."],
			["tu", "Tutto qui? Vado e torno."], ["gem", "Aspetta. Prendi questa. Non si sa mai, di questi tempi."],
			["narr", "Hai ricevuto la LEPPA. Tocca COLPISCI per usarla."], ["gem", "Prendi una macchina, a piedi non arrivi più. Esci dalla porta in basso."]],
			func() -> void: player.weapon = 1; add_item("leppa"); go_step(2))
	if M1_step == 2 and m1_arrivato():
		spawn_fight(); go_step(3)
		say([["corvo", "Ehi tu! Quel pacco non è roba tua.", "arrabbiato"], ["tu", "È di un amico. Me lo prendo e me ne vado."],
			["corvo", "Il tuo amico tatuatore ha già fatto abbastanza casino. Su Corvu manda i saluti.", "arrabbiato"]])
	if M1_step == 3 and foes.size():
		var all_dead := true
		for f in foes:
			if f.state != "dead": all_dead = false
		if all_dead: go_step(4); banner("Scagnozzi a terra", "Ora prendi il pacco")
	if M1_step == 4 and crate and not player.in_car and near.call(crate, 24): carrying = true; crate = null; sfx("pick"); go_step(5)
	if M1_step == 5 and INT == STUDIO_INT and near.call(GEM, 30):
		carrying = false
		say([["tu", "Eccolo il tuo pacco. Mi spieghi chi erano quelli alla stazione?"], ["tu", "Cazzo, Gem, perché non mi hai avvisato che hai gente contro?", "arrabbiato"],
			["gem", "Siediti. Non è solo un pacco, e io non faccio solo tatuaggi."],
			["gem", "Guardati intorno. Il paese si sta svuotando, il lavoro non c'è, e chi comanda ci mangia vivi."],
			["gem", "Il Commendatore e i suoi hanno in mano tutto. E quando qualcuno alza la testa, mandano Su Corvu e le sue squadracce."],
			["gem", "Nessuno ha mai avuto il coraggio di dire basta. Noi sì. Stiamo mettendo su una confraternita."],
			["tu", "Una rivolta? Da uno studio di tatuaggi?", "sorpreso"],
			["gem", "Né rossi né neri, {nome}. Solo gente del Logudoro stanca di abbassare la testa. Come Amsicora contro Roma."],
			["gem", "Oggi ti sei guadagnato la mia fiducia. Se vuoi, c'è posto per te."]],
			func() -> void: give_money(150, "Il pacco"); banner("MISSIONE COMPIUTA", "Il pacco · +150 € · +Rispetto", 4200); sfx("win"); go_step(6))
func story_respawn() -> Dictionary:
	if M1_step == 3 or M1_step == 4:
		foes.clear(); crate = null; go_step(2); return free_spot_near(STATION_YARD.x - 500, STATION_YARD.y - 200)
	if M1_step >= 2: return free_spot_near(STUDIO.x + 40, STUDIO.y + 40)
	return {x = SPAWN.x, y = SPAWN.y}
func game_over(text: String) -> void:
	sq_abort(); super(text)

# ------------------------------------------------------------------ disegno nel mondo
func story_draw(x: Ctx) -> void:
	if crate and vis(crate):
		x.save(); x.translate(crate.x, crate.y); x.fill_style = "rgba(0,0,0,.3)"; x.fill_rect(-7, -5, 16, 14); x.fill_style = "#b98a52"; x.fill_rect(-9, -7, 16, 14)
		x.fill_style = "#d8c39a"; x.fill_rect(-9, -1.5, 16, 3); x.stroke_style = "#6d4b25"; x.line_width = 1; x.stroke_rect(-9, -7, 16, 14); x.restore()
	demo_draw(x)
	for f in foes:
		if not vis(f): continue
		x.save(); x.translate(f.x, f.y); x.rotate(f.a)
		if f.state == "dead":
			x.fill_style = "rgba(120,10,10,.7)"
			for k in 4:
				var s := h2(int(f.seed), k); x.circle((s - .5) * 14, (h2(k, int(f.seed)) - .5) * 14, 4 + s * 5)
			x.fill_style = f.look.shirtHex; x.fill_rect(-8, -5, 14, 10); x.fill_style = "#9b1c1c"; x.circle(9, 0, 4); x.restore(); continue
		if f.hurt > 0: x.global_alpha = .6
		draw_person(x, f.look, {walk = f.walk, atk = 0.15 if f.wind > 0 else f.atk, weapon = 2, bandana = f.x_.bandana, a = f.a, chi = f}); x.global_alpha = 1; x.restore()
func story_draw_top(x: Ctx) -> void:
	x.text_align = 1; x.text_baseline = 1; x.font("700 11px Rubik, sans-serif")
	var s3: bool = citta3d > 0 and STUDIO_3D.size() > 0  # 0.13.2: col 3D la porta dello studio è un oggetto vero
	if Vector2(STUDIO.x - player.x, STUDIO.y - player.y).length() < 1400 and not s3:
		var p := 0.6 + 0.4 * sin(time * 3); x.save(); x.translate(STUDIO_DOOR.x, STUDIO_DOOR.y); x.rotate(STUDIO_DOOR.a)
		x.fill_style = Color(242 / 255.0, 182 / 255.0, 50 / 255.0, 0.16 * p); x.begin_path(); x.arc(8, 0, 22, -1.4, 1.4); x.fill()
		x.fill_style = "#d8cdb8"; x.fill_rect(-1, -15, 4, 30); x.fill_style = "#2e1f16"; x.fill_rect(-1, -13, 4, 26)
		for s: int in [-1, 1]:
			x.fill_style = "#5a3a24"; x.fill_rect(0, .5 if s > 0 else -12.5, 3, 12); x.fill_style = "rgba(255,230,190,.18)"; x.fill_rect(0, .5 if s > 0 else -12.5, 1, 12); x.fill_style = "#e8c46a"; x.fill_rect(2.6, s * 2 - .6, 1.4, 1.2)
		x.stroke_style = Color(242 / 255.0, 182 / 255.0, 50 / 255.0, 0.5 + 0.5 * p); x.line_width = 1.2; x.stroke_rect(-1, -13, 4, 26); x.restore()
	if Vector2(STUDIO.x - player.x, STUDIO.y - player.y).length() < 700 and not testo3d("PODERE 173 TATTOO", STUDIO_3D.x if s3 else STUDIO.x, STUDIO_3D.y if s3 else STUDIO.y, "insegna", "#ff5ea8", 3.6 if s3 else 3.0):
		x.font("800 9px Rubik, sans-serif"); x.line_width = 3; x.stroke_style = "rgba(0,0,0,.85)"; x.stroke_text("PODERE 173 TATTOO", STUDIO.x, STUDIO.y - 14)
		x.fill_style = "#ff5ea8"; x.fill_text("PODERE 173 TATTOO", STUDIO.x, STUDIO.y - 14); x.font("700 11px Rubik, sans-serif")
	for f in foes:
		if f.state == "dead" or not vis(f): continue
		var w := 22.0; x.fill_style = "rgba(0,0,0,.6)"; x.fill_rect(f.x - w / 2 - 1, f.y - 19, w + 2, 5); x.fill_style = "#ff4a3d"; x.fill_rect(f.x - w / 2, f.y - 18, w * maxf(0, f.hp / f.max_hp), 3)
	if SIDE and not INT and vis(SIDE.target):  # 0.13.3: i cerchi fuori dalla vista non si disegnano
		var m = SIDE.target; var r := 24 + 4 * sin(time * 4)
		x.stroke_style = "rgba(123,227,143,.9)"; x.line_width = 3; x.begin_path(); x.arc(m.x, m.y, r, 0, PI2); x.stroke(); x.fill_style = "rgba(123,227,143,.15)"; x.fill()
	for m in MISS:
		if not vis(m): continue
		var r := 26 + 4 * sin(time * 4); x.stroke_style = "rgba(255,74,61,.85)"; x.line_width = 3; x.begin_path(); x.arc(m.x, m.y, r, 0, PI2); x.stroke()
		x.fill_style = "rgba(255,74,61,.15)"; x.fill()
	demo_draw_top(x)

# ------------------------------------------------------------------ menu, creazione, avvio, pausa
var menu_aperto := true
var creator_open := false
var help_open := false
var pause_open := false
var muted := false
func menu_on() -> bool: return menu_aperto or creator_open or intro_on()
func intro_on() -> bool: return false
func avvio() -> void:
	_ls_load()
	user_zoom = clamp_(float(ls_get("resolza_zoom", 1.0)), 0.5, 2.4)
	muted = bool(ls_get("furo_muto", false))
	player.look = DEFAULT_LOOK.duplicate(); player.name = "Amsicora"; player.weapon = 0; player.money = 0; player.atk = 0; player.atk_cd = 0; player.inv = {}
	cod_trovati = ls_get(DEMO_COD, []); sq_fatte = ls_get(DEMO_SEC, {})
	if not cod_trovati is Array: cod_trovati = []
	if not sq_fatte is Dictionary: sq_fatte = {}
	_oggetti_demo()
	var sv: Array = P("studio.porta"); STUDIO_DOOR = {x = sv[0] * PXM, y = sv[1] * PXM, a = sv[2]}
	var stv: Array = P("mis.stazione_piazzale"); STATION = {x = stv[0][0] * PXM, y = stv[0][1] * PXM}
	STATION_YARD = free_spot_near(stv[1][0] * PXM, stv[1][1] * PXM)
	STUDIO = free_spot_near(STUDIO_DOOR.x + 14, STUDIO_DOOR.y + 3)
	LBL.append({t = "Stazione di Ozieri-Chilivani", x = STATION.x, y = STATION.y - 40})
	show_menu()
func show_menu() -> void: menu_aperto = true; started = false; paused = true; drone_start()
func hide_menu() -> void: menu_aperto = false
func menu_nuova() -> void: sfx("tick"); hide_menu(); end_intro(false); open_creator()
func menu_continua() -> void:
	sfx("tick"); var s = load_save()
	if not s: return
	player.look = DEFAULT_LOOK.duplicate(); player.look.merge(s.look, true); player.name = s.get("name", "Amsicora"); player.weapon = int(s.get("weapon", 0)); player.money = int(s.get("money", 0))
	player.inv = s.get("inv", {"leppa": 1} if int(s.get("m1", 0)) >= 2 else {})
	look_changed(player.look); hide_menu(); end_intro(false); begin_game(int(s.get("m1", 0)), s.get("pos"))
func open_creator() -> void: creator_open = true
func creator_start(nome: String) -> void:
	player.name = nome.strip_edges() if nome.strip_edges() != "" else "Amsicora"; creator_open = false; drone_stop()
	player.weapon = 0; player.inv = {}; begin_game(0)
func creator_casuale() -> void:
	var L: Dictionary = player.look; var fem := randf() < .5; L.sex = "f" if fem else "m"; L.skin = randi() % SKINS.size(); L.hair = randi() % HAIRCOLS.size(); L.erase("hs")
	L.style = HAIRSTYLES.find(pick(["lunghiLisci", "lunghiMossi", "coda", "chignon", "raccolti", "caschetto", "ricci", "afro", "undercut"] if fem else ["rasato", "corti", "cresta", "pelato", "undercut", "tirati", "sfumati", "ricci", "afro", "dreadlock"]))
	L.beard = pick(["corta", "curata"]) if not fem and randf() < .4 else 0; L.glasses = 1 if randf() < .25 else 0; var pc := randf(); L.nose = 1 if pc < .15 else 0; L.septum = 1 if pc > .85 else 0; L.lip = 0
	L.top = pick(["maglietta", "canotta", "felpa", "giubbotto", "cappotto"]); L.bottom = "gonna" if fem and randf() < .4 else 0; L.shirt = randi() % CLOTHES.size(); L.pants = randi() % PANTS.size()
	# G0.11: altezza, corporatura, cappello, scarpe, tatuaggi (anche nel 2D altezza e corporatura contano)
	L.h = pick([1.6, 1.7, 1.7, 1.8] if fem else [1.7, 1.8, 1.8, 1.9]) / 1.72; L.build = pick(["magra", "normale", "normale", "robusta", "pancia"])
	L.width = {magra = .92, normale = 1.0, robusta = 1.08, pancia = 1.12}[L.build]
	L.cap = pick(["visiera", "lana", "coppola"]) if randf() < .2 else 0; L.shoes = pick(["scarpe_ginnastica", "scarpe_ginnastica", "scarpe_eleganti", "scarponcini"])
	L.sotto3d = pick(["jeans", "pantaloni", "cargo", "tuta"]); L.tat = pick(["manica", "sparsi", "tanti"]) if randf() < .35 else 0
	if L.glasses and randf() < .4: L.glasses = "sole"
	look_changed(L)
func begin_game(step: int, pos = null) -> void:
	started = true; paused = false
	if pos is Dictionary and float(pos.get("x", 0)) > 0 and step != 3 and step != 4:
		var p := free_spot_near(pos.x, pos.y); player.x = p.x; player.y = p.y
	elif step >= 2:
		var p := free_spot_near(STUDIO.x + 40, STUDIO.y + 40); player.x = p.x; player.y = p.y
	else: player.x = SPAWN.x; player.y = SPAWN.y
	cam_x = player.x; cam_y = player.y; cam_z = base_z * 1.3; player.hp = 100
	if step == 3 or step == 4: step = 2
	go_step(step)
	cur_district = district_at(player.x, player.y); show_district(cur_district)
	if step == 0: banner(player.name, "Ozieri, Logudoro", 2600)
## mentre intro e menu coprono lo schermo: prepara i blocchi dove si comincerà (nuova partita e partita salvata)
var partenza_2d := false
## torna true quando sono pronti tutti e due (0.13.2: il caricamento aspetta questo prima di "Tocca per iniziare")
func prepara_partenza() -> bool:
	if citta3d > 0: return suolo3d != null and suolo3d.get_parent().suolo_partenza()  # Citta3D
	var z: float = base_z * 1.3
	var pp := punti_partenza()
	return prepara_intorno(pp[0].x, pp[0].y, z) and prepara_intorno(pp[1].x, pp[1].y, z) and prepara_fissi(0, 0, INF)  # 0.14.2: tutti (mezzo secondo), non solo quelli vicini
## dove si comincia: nuova partita e partita salvata (o accanto allo studio), in px
func punti_partenza() -> Array:
	var s = load_save()
	var q := Vector2(STUDIO.x + 40, STUDIO.y + 40)
	if s and s.get("pos") is Dictionary and float(s.pos.get("x", 0)) > 0: q = Vector2(float(s.pos.x), float(s.pos.y))
	return [Vector2(SPAWN.x, SPAWN.y), q]
func set_pause(v: bool) -> void:
	if not started: return
	pause_open = v; pause_msg = ""
var pause_msg := ""
func puo_aggiornare() -> bool:
	return not paused and not big_open and not dlg_open and not call_open and not pause_open and started
func dopo_render(dt: float) -> void:
	dlg_tick(dt)
	if call_open:
		call_ring -= dt
		if call_ring <= 0: call_ring = 1.6; sfx("ring")
	if obj_timer > 0:
		obj_timer -= dt
		if obj_timer <= 0: obj_min = true
	if money_pop:
		money_pop.t -= dt
		if money_pop.t <= 0: money_pop = null
	wpn_refresh()

# ------------------------------------------------------------------ tasti (come gli addEventListener della web app)
var big_open := false
func tasto(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo): return
	var k: int = e.physical_keycode
	if k == KEY_ESCAPE or k == KEY_P:
		if started: set_pause(not pause_open)
		return
	if (k == KEY_SPACE or k == KEY_ENTER) and dlg_open: next_line(); return
	if k == KEY_E or k == KEY_ENTER: toggle_car()
	if k == KEY_M: toggle_big()
	if k == KEY_F or k == KEY_J: attack()
	if not started or dlg_open: return
	if k == KEY_Q:
		var i: int = player.weapon
		for kk in WEAPONS.size():
			i = (i + 1) % WEAPONS.size()
			if owned(i): break
		set_weapon(i)
	if k == KEY_B:
		if bag_open: bag_close()
		else: bag_apri()
	if k >= KEY_1 and k < KEY_1 + WEAPONS.size(): set_weapon(k - KEY_1)
	if k == KEY_R and ACT and not paused: ACT.fn.call()
func toggle_big() -> void:
	if not started or INT: return
	big_open = not big_open
	big_info = ""
	if not big_open: call("big_libera")
	if big_open: bv = {cx = player.x, cy = player.y, s = 0.0}; bv_reset = true
var bv := {cx = 0.0, cy = 0.0, s = 0.02}
var bv_reset := false
var big_info := ""

# ------------------------------------------------------------------ zaino, armi (life.js)
var ITEMS := {
	leppa = {n = "Leppa", ic = "leppa", d = "Il coltello sardo di Gem, a lama fissa. Equipaggiala dalla ruota delle armi."},
	resolza = {n = "Resolza", ic = "resolza", d = "Pattadese a serramanico, manico in corno. Equipaggiala dalla ruota delle armi."},
	revolver = {n = "Revolver Broccu", ic = "revolver", d = "Vecchio revolver di famiglia. Sei colpi."},
	doppietta = {n = "Doppietta Monte Nieddu", ic = "doppietta", d = "Due canne, due colpi. Da vicino non perdona."},
	catena = {n = "Catena", ic = "catena", d = "Arriva lontano e prende due persone."},
	spranga = {n = "Spranga", ic = "spranga", d = "Ferro pieno: lenta e pesante."},
	mazza = {n = "Mazza", ic = "mazza", d = "Di legno duro: la più lenta e la più pesante."},
	colpi = {n = "Colpi da revolver", ic = "colpi", d = "Per il revolver."},
	cartucce = {n = "Cartucce", ic = "cartucce", d = "Per la doppietta."},
	pacco = {n = "Pacco", ic = "📦", d = "Da consegnare. Non aprirlo."},
	pizze = {n = "Pizze calde", ic = "🍕", d = "Per una consegna. Sbrigati."},
	busta = {n = "Busta chiusa", ic = "✉️", d = "Una commissione da riportare."},
	gratta = {n = "Gratta e vinci", ic = "🎟️", d = "Grattalo: magari è la volta buona.", use = true},
	panino = {n = "Panino", ic = "🥪", d = "+30 salute", use = true},
	acqua = {n = "Acqua", ic = "💧", d = "+5 salute", use = true},
	fiori = {n = "Fiori", ic = "💐", d = "Dall'Isola fiorita. Per qualcuno di speciale."},
	maschera = {n = "Maschera", ic = "🎭", d = "Casco scuro con riflessi al neon. Mettila e nessuno sa chi sei.", use = true},
	cesta = {n = "Cesta di pane e dolci", ic = "🧺", d = "Per Tzia Annetta. Calda: non sbatterla."},
	manifesti = {n = "Manifesti", ic = "📜", d = "Da attaccare sui muri, senza farti vedere."}}
var bag_open := false
var wheel_open := false
func has_item(k: String) -> bool: return int(player.inv.get(k, 0)) > 0
func add_item(k: String, n := 1) -> void: player.inv[k] = int(player.inv.get(k, 0)) + n
func remove_item(k: String, n := 1) -> void:
	if not player.inv.has(k): return
	player.inv[k] = int(player.inv[k]) - n
	if player.inv[k] <= 0: player.inv.erase(k)
func bag_count() -> int:
	var n := 0
	for k in player.inv: n += int(player.inv[k])
	return n
func use_item(k: String) -> void:
	if k == "gratta":
		remove_item("gratta"); var r := randf(); var w := 0 if r < .55 else (2 if r < .85 else (5 if r < .96 else (20 if r < .995 else 100))); sfx("win" if w else "hurt")
		if w: give_money(w, "Gratta e vinci"); banner("HAI VINTO!", "+" + str(w) + " €", 2000)
		else: banner("Niente…", "Ritenta, sarai più fortunato", 1600)
	elif k == "maschera":
		player.look.mask = not player.look.get("mask", false); look_changed(player.look); banner("Maschera su" if player.look.mask else "Maschera giù", "Nessuno sa chi sei" if player.look.mask else "", 1200); sfx("pick")
	elif k == "panino" or k == "acqua":
		if player.hp >= 100: banner("Sei già in forma", "", 1200); return
		remove_item(k); player.hp = minf(100, player.hp + (30 if k == "panino" else 5)); sfx("pick")
	write_save()
func bag_apri() -> void:
	if not started or dlg_open or call_open: return
	bag_open = true; paused = true; sfx("tick")
func bag_close() -> void: bag_open = false; paused = false
func owned(i: int) -> bool: return i == 0 or (i > 0 and i < WEAPONS.size() and has_item(WEAPONS[i].k))
func set_weapon(i: int) -> bool:
	if not owned(i): banner(WEAPONS[i].n, "Non ce l'hai ancora" if i == 2 else "Non ce l'hai", 1300); sfx("hurt"); return false
	player.weapon = i; sfx("tick"); return true
func wpn_refresh() -> void:
	if not owned(player.weapon): player.weapon = 0
func wheel_apri() -> void:
	if not started or dlg_open or player.in_car: return
	wheel_open = true; paused = true
func wheel_close() -> void: wheel_open = false; paused = false
func weapon_label() -> String: return ("📦 Pacco · " if carrying else "") + WEAPONS[player.weapon].n

# ------------------------------------------------------------------ la gente reagisce
func police_near(r := 650.0) -> bool:
	for c in cars:
		if c.ai == "police" and Vector2(c.x - player.x, c.y - player.y).length() < r: return true
	return false
func hit_ped(p: E, W_: Dictionary) -> void:
	var d := Vector2(p.x - player.x, p.y - player.y).length()
	if d == 0: d = 1
	p.hp -= W_.dmg * (0.85 + randf() * .3); p.hurt = .25; p.wind = 0
	var kx := p.x + (p.x - player.x) / d * 12; var ky := p.y + (p.y - player.y) / d * 12
	if free_circle(kx, ky, 6): p.x = kx; p.y = ky
	if p.hp <= 0:
		if player.weapon == 0:
			p.state = "ko"; p.t = 9 + randf() * 5; p.a = randf() * 6.28; sfx("down")
			if police_near(): crime(1)
		else: p.state = "dead"; p.t = 40; p.a = randf() * 6.28; sfx("down"); crime(2 if W_.has("fuoco") else 1)
	else:
		var fight: bool = player.weapon == 0 and (p.temper == "rissoso" or (p.temper == "normale" and randf() < .45)) and p.hp > p.max_hp * .3
		if fight: p.state = "fight"; p.t = 12; p.cd = .4 + randf() * .4
		else: scare(p, player.x, player.y); p.t = 4
		if player.weapon > 0 or police_near(400): crime(1)
	for o in peds:
		if o == p or o.state == "dead" or o.state == "ko" or o.state == "fight": continue
		var dd := Vector2(o.x - player.x, o.y - player.y).length()
		if dd < 220:
			if o.temper == "rissoso" and player.weapon == 0 and dd < 120 and randf() < .3: o.state = "fight"; o.t = 10; o.cd = .8
			else: scare(o, player.x, player.y); o.t = 3 + randf() * 2
func ped_special(p: E, dt: float) -> bool:
	if p.state == "ko":
		p.t -= dt
		if p.t <= 0: p.hp = p.max_hp * .5; scare(p, player.x, player.y); p.t = 5
		return true
	p.atk = p.atk + dt * 4 if p.atk > 0 else 0.0
	if p.atk > 1: p.atk = 0
	if p.state != "fight": return false
	var dx := player.x - p.x; var dy := player.y - p.y; var d := Vector2(dx, dy).length()
	if d == 0: d = 1
	p.t -= dt
	if player.in_car or INT or d > 340 or p.t <= 0 or p.hp < p.max_hp * .25: scare(p, player.x, player.y); p.t = 4; return true
	p.a = atan2(dy, dx)
	if d > 20 and p.wind <= 0:
		var sp := 72.0; var nx := p.x + dx / d * sp * dt; var ny := p.y + dy / d * sp * dt
		if free_circle(nx, p.y, 6): p.x = nx
		if free_circle(p.x, ny, 6): p.y = ny
		p.walk += dt * 15
	p.cd -= dt
	if d < 26 and p.cd <= 0 and p.wind <= 0: p.wind = .3
	if p.wind > 0:
		p.wind -= dt
		if p.wind <= 0:
			p.atk = .001; p.cd = .9 + randf() * .6; sfx("swing")
			if Vector2(player.x - p.x, player.y - p.y).length() < 30:
				player.hp -= 5 + randf() * 3; player.last_hurt = time; sfx("hurt"); flash_hurt()
				if free_circle(player.x + dx / d * 8, player.y + dy / d * 8, 7): player.x += dx / d * 8; player.y += dy / d * 8
	return true

# ------------------------------------------------------------------ demo.js: codici, fine della prova, bus, secondarie
const DEMO_FINE := "furo_demo_fine"
const DEMO_COD := "furo_codici"
const DEMO_SEC := "furo_secondarie"
var CODES := [
	{x = 30418, y = 25385, z = "Centro, in alto", f = "Sotto ogni nuraghe dorme un pugno."},
	{x = 30272, y = 25377, z = "Centro, sotto qualcosa", f = "Sotto Pont'Ezzu l'acqua parla piano. Ascoltala."},
	{x = 30502, y = 25436, z = "Centro, tra le scale", f = "Ogni tatuaggio è una promessa. Alcune si mantengono con i pugni."},
	{x = 30342, y = 25262, z = "Piazza Garibaldi", f = "Il Commendatore stringe tante mani. Dopo, contati le dita."},
	{int = "garage", x = 508, y = 140, z = "Centro, sottoterra", f = "I corvi volano bassi quando sentono odore di paura."},
	{x = 30470, y = 25360, z = "Vicino allo studio", f = "Sa Cumpanzia non ha bandiere. Ha solo nomi."},
	{x = 27508, y = 26099, z = "Campagna verso ovest", f = "La Panda non si ferma a Ozieri. Arriva fino al mare."},
	{x = 30574, y = 7106, z = "Campagna verso Tula", f = "Tula guarda il lago. Il lago guarda chi se lo vuole prendere."},
	{int = "tetto", x = 246, y = 30, z = "In alto, sopra i malati", f = "Chi si arrende torna a casa. Chi non si arrende torna in piazza."},
	{x = 30960, y = 25470, z = "Un parco", f = "Le launeddas suonano anche quando nessuno balla."},
	{x = 29666, y = 22382, z = "San Nicola", f = "Amsicora ha perso una battaglia. Non ha perso il Logudoro."},
	{x = 24662, y = 22628, z = "Chilivani", f = "A Chilivani i treni passano. Uno, un giorno, si fermerà."},
	{x = 23870, y = 22413, z = "Chilivani, fuori", f = "Un'Ape carica vale più di una berlina vuota."},
	{x = 25324, y = 27138, z = "Campagna di Buttule", f = "Dove finisce l'asfalto comincia la parte vera della storia."},
	{x = 32085, y = 28465, z = "Nughedu San Nicolò", f = "Il revolver di Broccu aspetta ancora la mano giusta."},
	{x = 22075, y = 29901, z = "Ittireddu", f = "L'acqua del Coghinas ha un padrone. Per adesso."},
	{x = 30836, y = 25580, z = "Centro, una piazza", f = "Una resolza non si presta. Si eredita."},
	{x = 32908, y = 25499, z = "Campagna verso Pattada", f = "Nel Logudoro le strade si ricordano chi le ha percorse di notte."},
	{x = 30412, y = 25036, z = "Centro, dove partono i bus", f = "Othieri è solo il primo capitolo."},
	{reward = 1, z = "Premio di \"Sos manifestos\"", f = "Ventidue secoli dopo, qualcuno rialza la testa. Ajò."}]
var cod_trovati: Array = []
var SCAN = null
var code_hud = null   # {testo, fino}
var frag = null       # {i, fino}
var end_open = ""     # "" / "fine" / "balente"
var codes_open := false
var bus_open = null   # fermata
var fade_txt := ""
func code_count() -> int: return cod_trovati.size()
func wall_spot(x: float, y: float) -> Dictionary:
	var s := free_spot_near(x, y)
	var r := 0
	while r <= 160:
		for k in (16 if r else 1):
			var a := k * PI / 8; var px: float = s.x + cos(a) * r; var py: float = s.y + sin(a) * r
			for j in 8:  # 0.14.2: prima il muro (le celle libere rispondono subito), poi se ci si sta: stesso risultato, molto meno lavoro
				var b := j * PI / 4
				if not _sol(px + cos(b) * 11, py + sin(b) * 11): continue
				if free_circle(px, py, 7): return {x = px, y = py, wa = b, wall = 1}
				break
		r += 8
	return {x = s.x, y = s.y, wa = 0.0, wall = 0}
func code_spot(c: Dictionary) -> Dictionary:
	if not c.has("s"): c.s = {x = c.x, y = c.y, wa = 0.0, wall = 1} if c.has("int") else wall_spot(c.x * PXM, c.y * PXM)
	return c.s
func scan_code(i: int) -> void:
	if cod_trovati.has(i): return
	SCAN = {c = CODES[i], t = 0.0, i = i}; sfx("tick"); tone(1750, .09, "square", .12); dopo_timer(.11, func() -> void: tone(2350, .12, "square", .1))
func code_found(i: int) -> void:
	if cod_trovati.has(i): return
	cod_trovati.append(i); ls_set(DEMO_COD, cod_trovati); sfx("pick")
	code_hud = {testo = "Codici " + str(code_count()) + "/20", fino = Time.get_ticks_msec() + 3500}
	frag = {i = i, fino = Time.get_ticks_msec() + 5200}
	if code_count() >= 20: dopo_timer(3, func() -> void: open_end("balente"))
func open_end(mode: String) -> void:
	if mode == "fine": ls_set(DEMO_FINE, 1)
	end_open = mode; paused = true; sfx("win")
func close_end() -> void: end_open = ""; paused = false
func open_codes() -> void: codes_open = true; paused = true
func close_codes() -> void: codes_open = false; paused = false
var STOPS: Array = []
func _stops() -> void:
	var fe = JSON.parse_string(FileAccess.get_file_as_string("res://data/fermate.json"))
	var rx := RegEx.create_from_string("(^|[\\s.'(-])(\\p{L})")
	for f in fe:
		var n: String = str(f[0]).to_lower()
		var out := ""; var last := 0
		for m in rx.search_all(n):
			out += n.substr(last, m.get_start(2) - last) + m.get_string(2).to_upper(); last = m.get_end(2)
		out += n.substr(last)
		if out.ends_with(" Fs"): out = out.substr(0, out.length() - 3) + " FS"
		STOPS.append({n = out.replace("`", "'"), x = f[1] * PXM, y = f[2] * PXM, l = f[3]})
func stop_spot(s: Dictionary) -> Dictionary:
	if not s.has("s"): s.s = free_spot_near(s.x, s.y)
	return s.s
func bus_list(s: Dictionary) -> Array:
	var seen := {s.n: true}; var out: Array = []
	for o in STOPS:
		if seen.has(o.n) or Vector2(o.x - s.x, o.y - s.y).length() < 3000: continue
		var share := false
		for l in o.l:
			if s.l.has(l): share = true; break
		if not share: continue
		seen[o.n] = true; out.append(o)
	out.sort_custom(func(a, b) -> bool: return a.n.naturalnocasecmp_to(b.n) < 0)
	return out
func open_bus(s: Dictionary) -> void: bus_open = s; paused = true; sfx("tick")
func close_bus() -> void: bus_open = null; paused = false
## la linea in comune tra la fermata aperta e quella scelta
func bus_linea(o: Dictionary) -> String:
	if bus_open == null or not bus_open.has("l"): return ""
	for l in o.get("l", []):
		if bus_open.l.has(l): return str(l)
	return ""
## treno Chilivani ↔ Oschiri (linea Chilivani – Olbia, 0.24): stesso viaggio rapido del bus
var STAZ: Array = []
func open_train(s: Dictionary) -> void: bus_open = {n = s.n, x = s.x, y = s.y, treno = true}; paused = true; sfx("tick")
func bus_go(o: Dictionary, line := "", treno := false) -> void:
	bus_open = null; fade_txt = ("🚆" if treno else "🚌") + " " + (line + " · " if line != "" else "") + "In viaggio verso " + o.n + "…"; paused = true
	noise(1.4, .12, 260); tone(82, 1.4, "sawtooth", .05, 70)
	dopo_timer(1.3, func() -> void:
		var p := stop_spot(o); player.x = p.x; player.y = p.y; player.lv = -1; player.br = null; cam_x = p.x; cam_y = p.y; cur_district = district_at(p.x, p.y); show_district(cur_district)
		for k in 25: manage_spawns()
		dopo_timer(.5, func() -> void: fade_txt = ""; paused = false; banner(o.n, "Arrivato in treno" if treno else "Arrivato in bus", 2000)))

## 0.31: posizioni dei codici, dei personaggi delle secondarie, dei muri dei manifesti e del giro dell'Ape dagli oggetti della mappa
func _oggetti_demo() -> void:
	for i in CODES.size():
		var c: Dictionary = CODES[i]
		if c.has("int") or c.has("reward"): continue
		var v := PXY("codice.%02d" % (i + 1), c.x, c.y); c.x = v.x; c.y = v.y
	for n in NPCS: var v := PXY("npc." + n.who, n.x, n.y); n.x = v.x; n.y = v.y
	for k in QDEST: var v := PXY("npc." + k, QDEST[k].x, QDEST[k].y); QDEST[k].x = v.x; QDEST[k].y = v.y
	PPOS = P("mis.manifesti_muri"); CPM = P("mis.ape_checkpoint")
	STAZ = []
	for a in [["chilivani", "Stazione di Chilivani", 24660, 22608], ["oschiri", "Stazione di Oschiri", 39468, 11078]]:
		var v := PXY("treno." + a[0], a[2], a[3]); STAZ.append({n = a[1], x = v.x * PXM, y = v.y * PXM})
static func vecchio(o: Dictionary) -> Dictionary:
	var r := {pants = 0, width = 1, h = .95}; r.merge(o, true); return r
var NPCS := [
	{id = "pane", who = "bonaria", x = 30499, y = 25398, look = vecchio({sex = "f", skin = 1, hairHex = "#9a9a9a", hs = "chignon", shirtHex = "#2a2230", top = "cappotto", bottom = "gonna", width = 1.06, h = .93})},
	{id = "ape", who = "bachis", x = 30836, y = 25585, look = vecchio({sex = "m", skin = 2, hairHex = "#a0a0a0", hs = "pelato", shirtHex = "#5a5048", top = "giubbotto", pants = 2, width = 1.1, beard = "corta"})},
	{id = "postale", who = "larentu", x = 30392, y = 25062, look = vecchio({sex = "m", skin = 1, hairHex = "#d0d0d0", hs = "corti", shirtHex = "#2c5aa0", top = "felpa", pants = 1, glasses = 1, h = .97})},
	{id = "manifesti", who = "antoni", x = 30527, y = 25262, look = vecchio({sex = "m", skin = 3, hairHex = "#1a1410", hs = "sfumati", shirtHex = "#1d1d1f", top = "felpa", width = 1.05, beard = "curata", h = 1})}]
var QDEST := {annetta = {x = 30330, y = 24530, look = vecchio({sex = "f", skin = 1, hairHex = "#bdbdbd", hs = "raccolti", shirtHex = "#3a2a40", top = "cappotto", bottom = "gonna", h = .92})},
	peppina = {x = 29134, y = 8905, look = vecchio({sex = "f", skin = 2, hairHex = "#7a5a3a", hs = "caschetto", shirtHex = "#6e4aa8", top = "maglietta", bottom = "gonna"})}}
var sq_fatte := {}
var QST = null
func sq_open() -> bool: return M1_step >= 6
func npc_spot(n: Dictionary) -> Dictionary:
	if not n.has("s"): n.s = free_spot_near(n.x * PXM, n.y * PXM)
	return n.s
func sq_done(id: String, money: int, txt: String) -> void:
	sq_fatte[id] = 1; ls_set(DEMO_SEC, sq_fatte); give_money(money, txt); banner("MISSIONE COMPIUTA", txt + " · +" + str(money) + " €", 3600); sfx("win"); QST = null; SIDE = null
func sq_fail(t: String, sub: String) -> void: banner(t, sub, 3000); sfx("hurt"); sq_abort()
func sq_abort() -> void:
	if not QST: return
	if QST.id == "pane": remove_item("cesta")
	if QST.id == "postale": remove_item("pacco")
	if QST.id == "manifesti": remove_item("manifesti", 99); NIGHT.on = 0; GUARDS.clear()
	QST = null
	if SIDE and SIDE.get("demo"): SIDE = null
func talk(n: Dictionary) -> void:
	if sq_fatte.has(n.id): say([[n.who, pick(["Grazie ancora, {nome}.", "Bona fortuna, fizu meu.", "Se ripassi di qui, il caffè è pronto."])]]); return
	if SIDE: banner("Hai già un lavoretto", "Finisci prima quello", 1800); return
	start_sq(n.id)
func start_sq(id: String) -> void:
	var n: Dictionary = {}
	for q in NPCS:
		if q.id == id: n = q
	var sp := npc_spot(n)
	match id:
		"pane": say([["bonaria", "Oh, {nome}! Mi fai un favore? Mia sorella Annetta sta giù vicino alla chiesa del Loreto."], ["bonaria", "Le ho fatto il pane e i dolci, sono appena usciti dal forno. Portaglieli finché sono caldi."],
			["bonaria", "E piano, eh! Se sbatti la cesta mi rovini tutto."], ["tu", "Corro, tzia. Piano, ma corro."]], func() -> void:
				var d: Dictionary = QDEST.annetta; var t := free_spot_near(d.x * PXM, d.y * PXM); var dist := Vector2(t.x - player.x, t.y - player.y).length() / PXM; var T := roundi(dist / 6.5 + 30)
				add_item("cesta"); QST = {id = id, cesta = 100.0, lastSp = 0.0, lastHp = player.hp}; SIDE = {demo = 1, t = "Su pane de s'ora", text = "", target = t, timer = float(T), max = T}; pane_text())
		"ape": say([["bachis", "Tue ses {nome}? Mi hanno detto che guidi bene. Vediamo."], ["bachis", "Questa è la mia Ape. Fai il giro del paese tra i punti verdi e torna intero."],
			["bachis", "Sotto il tempo d'oro ti offro da bere per un mese. Ajò!"]], func() -> void:
				var c := make_car(0, 0, 0, ""); var p := free_spot_near(sp.x + 40, sp.y + 20); c.x = p.x; c.y = p.y; c.model = "ape"; c.color = "#8fb6d6"; cars.append(c)
				QST = {id = id, ape = c, cp = null, k = 0, t = 0.0, out = 0.0}; SIDE = {demo = 1, t = "S'Ape de tziu Bachis", text = "Sali sull'Ape di tziu Bachis", target = c})
		"postale": say([["larentu", "Ehi, {nome}. Ho un pacco per Tzia Peppina, a Tula, e le gambe non mi portano più."], ["larentu", "Il bus parte da qui, dalla fermata di piazza San Sebastiano. Ti avvicini al palo blu e tocchi BUS."],
			["larentu", "Scegli Tula Municipio e in un attimo sei là. Più comodo della Panda, e non paghi benzina."]], func() -> void:
				var d: Dictionary = QDEST.peppina; var t := free_spot_near(d.x * PXM, d.y * PXM); add_item("pacco")
				QST = {id = id}; SIDE = {demo = 1, t = "Su postale", text = "Porta il pacco a Tzia Peppina, a Tula. Prendi il bus qui in piazza.", target = t})
		"manifesti": say([["antoni", "Ssst. Sei tu {nome}? Gem mi ha parlato di te."], ["antoni", "Stanotte la gente deve svegliarsi e trovare i nostri manifesti sui muri. Cinque, nei punti segnati."],
			["antoni", "Occhio: i Corvos girano di ronda con le torce. Se ti vedono, scappa e riprova. Niente risse, stanotte."]], func() -> void: add_item("manifesti", 5); manifesti_start())
	sfx("pick")
func pane_text() -> void: SIDE.text = "Porta la cesta a Tzia Annetta, vicino alla chiesa del Loreto · cesta " + str(maxi(0, roundi(QST.cesta))) + "%"

var NIGHT := {on = 0.0, v = 0.0}
var GUARDS: Array = []
var POSTERS: Array = []
var PPOS: Array = []
const CORVO_LOOK := {sex = "m", skin = 2, hairHex = "#111", hs = "rasato", shirtHex = "#3a3d42", top = "giubbotto", pants = 0, width = 1.12, h = 1.02}
func muri_manifesti() -> Array: return []  # gv_fluido
func manifesti_start() -> void:
	NIGHT.on = 1; POSTERS = []
	for w in muri_manifesti(): w.ok = 0; POSTERS.append(w)
	GUARDS.clear()
	for i in 4:
		var h: Dictionary = POSTERS[(i + 1) % 5]
		var pts := edge_points_near(h.x, h.y, 0, 420, func(E_: Edge) -> bool: return E_.ped)
		if pts.is_empty(): continue
		pts.sort_custom(func(a, b) -> bool: return Vector2(EDGES[a[0]].p[2 * a[1]] - h.x, EDGES[a[0]].p[2 * a[1] + 1] - h.y).length() < Vector2(EDGES[b[0]].p[2 * b[1]] - h.x, EDGES[b[0]].p[2 * b[1] + 1] - h.y).length())
		var e: int = pts[0][0]; var k: int = pts[0][1]; var E_ := EDGES[e]
		var g := E.new(); g.x = E_.p[2 * k]; g.y = E_.p[2 * k + 1]; g.e = e; g.dir = 1; g.k = maxi(1, k); g.side = 1; g.look = CORVO_LOOK; g.state = "ronda"
		g.x_ = {home = {x = h.x, y = h.y}, lost = 0.0}
		if g.k >= E_.n: g.k = E_.n - 1
		GUARDS.append(g)
	QST = {id = "manifesti", start = {x = player.x, y = player.y}, n = 0, chase = false}
	SIDE = {demo = 1, t = "Sos manifestos", text = "", target = POSTERS[0]}; man_text(); banner("Si fa notte", "Attacca 5 manifesti senza farti vedere", 2600)
func man_text() -> void:
	SIDE.text = "Attacca i manifesti sui muri segnati: " + str(QST.n) + "/5"
	var b = null; var bd := 1e18
	for p in POSTERS:
		if not p.ok:
			var d := Vector2(p.x - player.x, p.y - player.y).length()
			if d < bd: bd = d; b = p
	if b: SIDE.target = b
func seen(g: E) -> bool:
	var dx := player.x - g.x; var dy := player.y - g.y; var d := Vector2(dx, dy).length()
	if d > 150 or INT: return false
	if d > 30 and absf(ang_diff(atan2(dy, dx), g.a)) > .62: return false
	var s := 12.0
	while s < d:
		if solid_at(g.x + dx / d * s, g.y + dy / d * s): return false
		s += 12
	return true
func guards_update(dt: float) -> bool:
	var chase := false
	for g: E in GUARDS:
		var dx := player.x - g.x; var dy := player.y - g.y; var d := Vector2(dx, dy).length()
		if d == 0: d = 0.01
		if g.state != "caccia" and seen(g): g.state = "caccia"; g.x_.lost = 0.0; sfx("grunt"); banner("TI HANNO VISTO!", "Scappa e riprova", 1800)
		if g.state == "caccia":
			chase = true
			if salta_lui(g, dt): continue
			g.a = atan2(dy, dx); insegui(g, dx, dy, d, 88.0, dt)
			g.walk += dt * 16
			if d < 16 and not player.in_car: caught(); return true
			g.x_.lost = g.x_.lost + dt if (d > 300 or not seen(g)) else 0.0
			if g.x_.lost > 3.5:
				g.state = "ronda"
				var pts := edge_points_near(g.x, g.y, 0, 300, func(E_: Edge) -> bool: return E_.ped)
				if pts.size(): var pk: Array = pick(pts); g.e = pk[0]; g.k = maxi(1, mini(EDGES[g.e].n - 1, pk[1]))
			continue
		var tg := ped_target(g)
		if Vector2(tg.x - g.x, tg.y - g.y).length() < 6:
			g.k += 1
			if g.k >= EDGES[g.e].n:
				if Vector2(g.x - g.x_.home.x, g.y - g.x_.home.y).length() > 420: g.dir = -g.dir; g.k = 1
				else: ped_next(g)
			tg = ped_target(g)
		var ex := tg.x - g.x; var ey := tg.y - g.y; var l := Vector2(ex, ey).length()
		if l == 0: l = 1
		var ta := atan2(ey, ex); g.x += ex / l * 30 * dt; g.y += ey / l * 30 * dt; g.a += ang_diff(ta, g.a) * minf(1, dt * 4); g.walk += dt * 9
	return chase
func caught() -> void:
	sfx("hurt"); flash_hurt(); banner("BECCATO", "Ti hanno preso: ricomincia da dove sei partito", 2600)
	var s := free_spot_near(QST.start.x, QST.start.y); player.x = s.x; player.y = s.y; cam_x = s.x; cam_y = s.y
	for g in GUARDS: g.state = "ronda"; g.x_.lost = 0.0
	for g: E in GUARDS:
		var pts := edge_points_near(g.x_.home.x, g.x_.home.y, 0, 260, func(E_: Edge) -> bool: return E_.ped)
		if pts.size():
			var pk: Array = pick(pts); g.e = pk[0]; g.k = maxi(1, mini(EDGES[g.e].n - 1, pk[1])); g.x = EDGES[g.e].p[2 * g.k]; g.y = EDGES[g.e].p[2 * g.k + 1]
func post_poster(p: Dictionary) -> void:
	p.ok = 1; QST.n += 1; remove_item("manifesti"); sfx("pick"); noise(.15, .15, 3000); man_text()
	if QST.n >= 5:
		NIGHT.on = 0; GUARDS.clear(); sq_done("manifesti", 50, "Sos manifestos")
		dopo_timer(1.8, func() -> void:
			if not cod_trovati.has(19): code_found(19))
var CPM: Array = []
func ape_start() -> void:
	var q: Dictionary = QST; var pts: Array = []
	for c in CPM:
		var n := nearest_drive_node(c[0] * PXM, c[1] * PXM); pts.append({n = n, x = NODES[2 * n], y = NODES[2 * n + 1]})
	var L := 0.0; var prev := nearest_drive_node(q.ape.x, q.ape.y)
	for p in pts:
		var w = astar(prev, p.n); var l := 0.0; var px := NODES[2 * prev]; var py := NODES[2 * prev + 1]
		if w:
			for i in range(0, w.size(), 2): l += Vector2(w[i] - px, w[i + 1] - py).length(); px = w[i]; py = w[i + 1]
		else: l = Vector2(p.x - px, p.y - py).length() * 1.4
		L += l; prev = p.n
	q.cp = pts; q.k = 0; q.t = 0.0; q.oro = roundi(L / 150); q.arg = roundi(L / 118); q.bro = roundi(L / 92)
	SIDE.timer = float(q.bro); SIDE.max = q.bro; SIDE.target = pts[0]; ape_text()
	banner("VIA!", "Oro " + str(q.oro) + " s · Argento " + str(q.arg) + " s · Bronzo " + str(q.bro) + " s", 2600); sfx("drum")
func ape_text() -> void: SIDE.text = "Checkpoint " + str(QST.k + 1) + "/" + str(QST.cp.size()) + " · oro sotto " + str(QST.oro) + " s"
func sq_update(dt: float) -> void:
	var q = QST
	if not q: return
	if SIDE and SIDE.has("timer") and (q.id != "ape" or q.cp):
		SIDE.timer -= dt
		if SIDE.timer <= 0:
			if q.id == "pane": sq_fail("Troppo tardi", "Il pane si è freddato")
			else: sq_fail("FUORI TEMPO", QST.get("late", "Tziu Bachis scuote la testa: riprova"))
			return
	if INT: return
	var tg = SIDE.target if SIDE else null
	var d := Vector2(player.x - tg.x, player.y - tg.y).length() if tg else 1e9
	var slow: bool = not player.in_car or Vector2(player.in_car.vx, player.in_car.vy).length() < 60
	if q.id == "pane":
		var c = player.in_car; var hit := 0.0
		if c:
			var s := Vector2(c.vx, c.vy).length()
			if q.lastSp - s > 110: hit = (q.lastSp - s) / 5
			q.lastSp = s
		else: q.lastSp = 0.0
		if player.hp < q.lastHp - 1: hit += 15
		q.lastHp = player.hp
		if hit > 0:
			q.cesta -= hit; pane_text()
			if q.cesta <= 0: sq_fail("La cesta si è rovinata", "Pane e dolci per terra: riprova"); return
			banner("Attento alla cesta!", str(roundi(q.cesta)) + "%", 1300); sfx("hit")
		if d < 45 and slow:
			remove_item("cesta"); say([["annetta", "Ma che bello! E ancora caldo. Bonaria pensa sempre a tutto."], ["annetta", "Tieni, fizu meu, per il disturbo."]])
			sq_done("pane", 30 + roundi(q.cesta / 5), "Su pane de s'ora")
	elif q.id == "ape":
		var in_ape: bool = player.in_car == q.ape
		if not q.cp:
			SIDE.target = q.ape
			if in_ape: q.ape.max = 230; q.ape.acc = 330; ape_start()
			return
		if in_ape: q.ape.max = 230; q.out = 0.0
		else:
			q.out += dt
			if q.out > 10: sq_fail("Hai lasciato l'Ape", "La gara è finita: riprova"); return
			if q.out < dt * 1.5: banner("Torna sull'Ape!", "Hai 10 secondi", 1500)
		if in_ape and d < 55:
			q.k += 1; sfx("pick")
			if q.k >= q.cp.size():
				var t: float = SIDE.max - SIDE.timer
				var m: Array = ["ORO", 60] if t <= q.oro else (["ARGENTO", 40] if t <= q.arg else ["BRONZO", 25])
				sq_done("ape", m[1], "Medaglia d'" + m[0].to_lower() + " · " + ("%.1f" % t) + " s"); return
			SIDE.target = q.cp[q.k]; ape_text()
	elif q.id == "postale":
		if d < 40 and not player.in_car:
			remove_item("pacco"); say([["peppina", "Il pacco di Larentu! Allora il bus funziona ancora."], ["peppina", "Grazie, {nome}. Torna quando vuoi: da qui il bus riparte per Ozieri."]]); sq_done("postale", 35, "Su postale")
	elif q.id == "manifesti":
		var ch := guards_update(dt); q.chase = ch
		if QST: man_text()

# ------------------------------------------------------------------ pulsante azione
var ACT = null  # {label, fn}
func set_act(label: String, fn = null) -> void: ACT = {label = label, fn = fn} if label != "" else null
func demo_tick(dt: float) -> void:
	if SCAN:
		SCAN.t += dt
		if SCAN.t > .8: var i: int = SCAN.i; SCAN = null; code_found(i)
	sq_update(dt); osp_tick(dt); NIGHT.v += (NIGHT.on - NIGHT.v) * minf(1, dt * 1.5)
	if dlg_open or SCAN or (INT and INT != GARAGE and not INT.get("act")): set_act(""); return
	if not INT and ACT == null and _passo % 5: return  # 0.13.3: finché non c'è niente da fare si cerca 12 volte al secondo
	var foot: bool = not player.in_car; var best := -1; var bd := 1e9
	for i in 19:
		var c: Dictionary = CODES[i]
		if cod_trovati.has(i): continue
		if c.has("int"):
			if c.int == "garage":
				if INT != GARAGE: continue
			elif not INT or INT.get("id") != c.int: continue
		elif INT: continue
		if not c.has("int") and (absf(c.x * PXM - player.x) > 900 or absf(c.y * PXM - player.y) > 900): continue
		var s := code_spot(c); var d := Vector2(s.x - player.x, s.y - player.y).length()
		if d < 50 and d < bd: bd = d; best = i
	if best >= 0: var i := best; set_act("SCANSIONA", func() -> void: scan_code(i)); return
	if INT:
		if not osp_act(): set_act("")
		return
	if osp_act(): return
	if QST and QST.id == "manifesti" and foot and not QST.chase:
		for p in POSTERS:
			if not p.ok and Vector2(p.x - player.x, p.y - player.y).length() < 30: set_act("ATTACCA", func() -> void: post_poster(p)); return
	if sq_open() and foot:
		for n in NPCS:
			if absf(n.x * PXM - player.x) > 200 or absf(n.y * PXM - player.y) > 200: continue
			var s := npc_spot(n)
			if Vector2(s.x - player.x, s.y - player.y).length() < 34: set_act("PARLA", func() -> void: talk(n)); return
	if foot:
		for s in STOPS:
			if absf(s.x - player.x) > 300 or absf(s.y - player.y) > 300: continue
			var p := stop_spot(s)
			if Vector2(p.x - player.x, p.y - player.y).length() < 36: set_act("BUS", func() -> void: open_bus(s)); return
		for s in STAZ:
			if absf(s.x - player.x) > 300 or absf(s.y - player.y) > 300: continue
			var p := stop_spot(s)
			if Vector2(p.x - player.x, p.y - player.y).length() < 40: set_act("TRENO", func() -> void: open_train(s)); return
	set_act("")

# ------------------------------------------------------------------ disegno della demo
var stk_tex: Texture2D
func _stk() -> void:
	var t := Tela.nuova(tele, 40, 26)
	t.dipingi(func(g: Ctx) -> void:
		var R := Rnd.new(5)
		g.fill_style = "#f4f2ec"; g.fill_rect(1, 1, 38, 24); g.stroke_style = "rgba(0,0,0,.4)"; g.line_width = 1; g.stroke_rect(1.5, 1.5, 37, 23)
		g.fill_style = "#111"; var x := 4.0
		while x < 26:
			var w := 1.0 if R.n() < .5 else 2.0; g.fill_rect(x, 4, w, 14); x += w + 1 + int(R.n() * 2)
		g.font("bold 5px monospace"); g.fill_text("FURO", 5, 23)
		g.fill_style = "#e8762c"; g.circle(32, 7, 2.3); g.fill_rect(28, 10.5, 8, 1.6); g.begin_path(); g.move_to(32, 11); g.line_to(35.5, 21); g.line_to(28.5, 21); g.close_path(); g.fill())
	stk_tex = t.get_texture()
var suono: AudioStreamPlayer
func attach_moduli() -> void:
	super()
	_stk(); _stops()
	if not suono: suono = load("res://scripts/Suono.gd").new(); suono.name = "Suono"; mondo.add_child(suono); suono.muto = muted
func draw_sticker(x: Ctx, s: Dictionary, i: int) -> void:
	var p := .5 + .5 * sin(time * 4 + i); var d := Vector2(s.x - player.x, s.y - player.y).length()
	if d > 320: return
	x.save(); x.global_alpha = minf(1, (320 - d) / 100)
	var ox: float = cos(s.wa) * 7 if s.wall else 6.0; var oy: float = sin(s.wa) * 7 if s.wall else -4.0; x.translate(s.x + ox, s.y + oy)
	if not s.wall: x.fill_style = "#6a6e74"; x.fill_rect(-7.5, 1, 2, 9); x.fill_style = "rgba(0,0,0,.3)"; x.circle(-6.5, 10, 2)
	if d < 50: x.composite("lighter"); x.fill_style = Color(1, 226 / 255.0, 140 / 255.0, .1 + .14 * p); x.circle(0, 0, 7 + 2 * p); x.composite("source-over")
	x.draw_image(stk_tex, -5, -3.25, 10, 6.5)
	if SCAN and SCAN.c == CODES[i]:
		var u: float = SCAN.t / .8; var lx := -5 + 10 * (u * 2 if u < .5 else 2 - u * 2)
		x.fill_style = "rgba(255,40,30,.35)"; x.fill_rect(-7, -5, 14, 10); x.stroke_style = "#ff2a1e"; x.line_width = .8
		x.begin_path(); x.move_to(lx, -5); x.line_to(lx, 5); x.stroke()
	x.restore()
func demo_draw(x: Ctx) -> void:
	for i in 19:
		var c: Dictionary = CODES[i]
		if c.has("int") or cod_trovati.has(i): continue
		if not c.has("s"):
			if absf(c.x * PXM - player.x) > 900 or absf(c.y * PXM - player.y) > 900: continue
			code_spot(c)
		if vis(c.s): draw_sticker(x, c.s, i)
	for s in STOPS:
		if absf(s.x - player.x) > 1500 or absf(s.y - player.y) > 1500 or not vis(s): continue
		statico(x, s, Z_MEZZO, _quadro(s.x, s.y, 24), func(x: Ctx) -> void:
			x.fill_style = "rgba(0,0,0,.3)"; x.circle(s.x + 1, s.y + 2, 2.5); x.fill_style = "#7a7f86"; x.fill_rect(s.x - 1, s.y - 10, 2, 12)
			x.fill_style = "#1d4fa8"; x.begin_path(); x.round_rect(s.x - 6, s.y - 17, 12, 8, 1.5); x.fill(); x.fill_style = "#fff"; x.font("800 4px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_text("BUS", s.x, s.y - 13))
	for s in STAZ:
		if not vis(s): continue
		statico(x, s, Z_MEZZO, _quadro(s.x, s.y, 24), func(x: Ctx) -> void:
			x.fill_style = "rgba(0,0,0,.3)"; x.circle(s.x + 1, s.y + 2, 2.5); x.fill_style = "#7a7f86"; x.fill_rect(s.x - 1, s.y - 12, 2, 14)
			x.fill_style = "#2a2d33"; x.begin_path(); x.round_rect(s.x - 9, s.y - 20, 18, 9, 1.5); x.fill(); x.fill_style = "#fff"; x.font("800 4px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_text("STAZIONE", s.x, s.y - 15.5))
	if QST and QST.id == "manifesti":
		for p in POSTERS:
			if not vis(p): continue
			x.save(); x.translate(p.x + cos(p.wa) * 7, p.y + sin(p.wa) * 7); x.rotate(p.wa + PI / 2)
			if p.ok: x.fill_style = "#efe6cf"; x.fill_rect(-6, -4, 12, 8); x.fill_style = "#c0392b"; x.fill_rect(-5, -3, 10, 2); x.fill_style = "#e8762c"; x.circle(0, 1.5, 1.6)
			else: x.stroke_style = "rgba(255,255,255,.7)"; x.set_line_dash([2, 2]); x.line_width = .8; x.stroke_rect(-6, -4, 12, 8); x.set_line_dash([])
			x.restore()
	if sq_open():
		for n in NPCS:
			if not n.has("s"):
				if absf(n.x * PXM - player.x) > 1500 or absf(n.y * PXM - player.y) > 1500: continue
				npc_spot(n)
			if not vis(n.s): continue
			var a := atan2(player.y - n.s.y, player.x - n.s.x); x.save(); x.translate(n.s.x, n.s.y); x.rotate(a); draw_person(x, n.look, {walk = 0.0, a = a}); x.restore()
	osp_draw(x)
	var k = null
	if QST: k = "annetta" if QST.id == "pane" else ("peppina" if QST.id == "postale" else null)
	if k and SIDE:
		var t = SIDE.target
		if vis(t): x.save(); x.translate(t.x, t.y); x.rotate(PI / 2); draw_person(x, QDEST[k].look, {walk = 0.0, a = PI / 2}); x.restore()
	for g: E in GUARDS:
		if not vis(g): continue
		x.save(); x.translate(g.x, g.y); x.rotate(g.a); draw_person(x, g.look, {walk = g.walk, a = g.a}); x.fill_style = "#111"; x.fill_rect(3, 4, 2, 3); x.restore()
func demo_draw_top(x: Ctx) -> void:
	osp_draw_top(x)
	if not sq_open() or SIDE: return
	x.text_align = 1; x.text_baseline = 1
	for n in NPCS:
		if sq_fatte.has(n.id) or not n.has("s") or not vis(n.s): continue
		var b := sin(time * 4) * 2; var nx: float = n.s.x; var ny: float = n.s.y - 24 + b
		x.fill_style = "rgba(0,0,0,.35)"; x.circle(nx + 1, ny + 1, 7); x.fill_style = "#f2b632"; x.circle(nx, ny, 7)
		x.stroke_style = "#111"; x.line_width = 1.2; x.begin_path(); x.arc(nx, ny, 7, 0, PI2); x.stroke(); x.fill_style = "#111"; x.font("900 10px Rubik, sans-serif"); x.fill_text("!", nx, ny + .5)
func demo_draw_int(x: Ctx) -> void:
	for i in 19:
		var c: Dictionary = CODES[i]
		if c.has("int") and not cod_trovati.has(i) and ((c.int == "garage" and INT == GARAGE) or (c.int != "garage" and INT and INT.get("id") == c.int)): draw_sticker(x, code_spot(c), i)

# ------------------------------------------------------------------ audio (sfx di story.js)
func tone(f: float, d: float, type := "sine", vol := .3, slide := 0.0) -> void:
	if suono and not muted: suono.tone(f, d, type, vol, slide)
func noise(d: float, vol := .3, freq := 1200.0) -> void:
	if suono and not muted: suono.noise(d, vol, freq)
func sfx(k: String) -> void:
	match k:
		"drum": tone(70, .6, "sine", .9, 38); noise(.25, .25, 300)
		"big": tone(55, 1.4, "sine", 1, 30); noise(.6, .4, 200); tone(110, 1.2, "sawtooth", .12, 55)
		"slashbig": noise(.5, .5, 4200); tone(900, .35, "sawtooth", .08, 120)
		"swing": noise(.12, .18, 2500)
		"slash": noise(.18, .3, 5200)
		"hit": tone(140, .12, "square", .2, 60); noise(.08, .3, 900)
		"down": tone(90, .4, "sine", .5, 40)
		"hurt": tone(220, .15, "square", .12, 110)
		"tick": tone(1400, .03, "square", .03)
		"ring":
			for dl in [0.0, .18]: dopo_timer(dl + 0.001, func() -> void: tone(880, .12, "sine", .18); tone(1320, .12, "sine", .08))
		"grunt": tone(110, .25, "sawtooth", .18, 70); noise(.2, .2, 500)
		"door": noise(.18, .25, 700); tone(180, .15, "triangle", .15, 140)
		"pick": tone(660, .1, "triangle", .2, 990)
		"win":
			var fs := [523, 659, 784, 1046]
			for i in 4: dopo_timer(i * .13 + 0.001, func() -> void: tone(fs[i], .4, "triangle", .25))
func drone_start() -> void: pass  # gl_audio: la musica del menu
func drone_stop() -> void: pass
## Impostazioni (G0.7): schermo e ombre dei rilievi, salvate come l'audio
const SCHERMI := ["Automatico", "Verticale", "Orizzontale"]
var schermo := 0  # indice in SCHERMI
func carica_impostazioni() -> void:
	schermo = clampi(int(ls_get("furo_schermo", 0)), 0, 2); ombre = bool(ls_get("furo_ombre", true))
	citta3d = clampi(int(ls_get("furo_citta3d", 0)), 0, 2)
	_applica_schermo()
func set_schermo(v: int) -> void: schermo = v; ls_set("furo_schermo", v); _applica_schermo()
func set_ombre(v: bool) -> void: ombre = v; ls_set("furo_ombre", v); ombre_cambiate()
## città 3D di prova (G0.8): 0 spenta, 1 di giorno, 2 al tramonto
const CITTA3D := ["no", "di giorno", "al tramonto"]
func set_citta3d(v: int) -> void: citta3d = v; ls_set("furo_citta3d", v)
func _applica_schermo() -> void:
	# sensore: segue la rotazione del telefono; verticale e orizzontale si girano anche di 180°
	if not DisplayServer.has_feature(DisplayServer.FEATURE_ORIENTATION): return  # sul PC non si gira
	DisplayServer.screen_set_orientation([DisplayServer.SCREEN_SENSOR, DisplayServer.SCREEN_SENSOR_PORTRAIT, DisplayServer.SCREEN_SENSOR_LANDSCAPE][schermo])
func set_muto(v: bool) -> void:
	muted = v; ls_set("furo_muto", v)
	if suono: suono.muto = v
	if v: drone_stop()
	elif menu_aperto: drone_start()

# agganci dell'ospedale, dei ritratti, dell'intro
func osp_tick(_dt: float) -> void: pass
func osp_act() -> bool: return false
func osp_draw(_x: Ctx) -> void: pass
func osp_draw_top(_x: Ctx) -> void: pass
func osp_marks() -> Array: return []
func por_reset() -> void: pass
func end_intro(_v: bool) -> void: pass
