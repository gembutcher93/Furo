extends "res://scripts/g/gs_cellulare.gd"
## 0.14.0: arresto col verbale, carabinieri a piedi, risse nella calca. Le frasi stanno in data/risse.json.
## Le risse vanno allo stesso modo in strada (peds, classe E) e nei locali (INT.npcs, dizionari): `w.o` è la persona, uno o l'altro.

var RT: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/risse.json"))

# ------------------------------------------------------------------ arresto: verbale, armi sequestrate, sportello
const RISCATTO := 150
var sequestro: Array = []  # nel salvataggio
var verbale := {}          # {soldi, armi, uniche}: la schermata aperta
var _soldi_prima := 0

func salva_extra(d: Dictionary) -> void: super(d); d.sequestro = sequestro.duplicate()
func tel_carica(s: Dictionary) -> void:
	super(s); cc.clear(); rissa_fine(); verbale = {}; sequestro = []; _ris_t = 480.0 + randf() * 120
	var v = s.get("sequestro")
	if v is Array:
		for k in v: if ITEMS.has(k) and not sequestro.has(k): sequestro.append(k)
func attach_moduli() -> void:
	super(); SPEAKERS.commissariato = {n = "Commissariato", c = "#8fb4e8"}
func game_over(t: String) -> void: _soldi_prima = player.money; super(t)
func after_respawn(t: String) -> void:
	cc.clear(); rissa_fine(); _presa = 0.0; super(t)
	if t != "ARRESTATO": return
	var armi: Array = []; var un: Array = []
	for i in range(2, WEAPONS.size()):  # 1 = la leppa di Gem Butcher, che resta
		var k: String = WEAPONS[i].k
		if not has_item(k): continue
		player.inv.erase(k); armi.append(WEAPONS[i].n)
		if WEAPONS[i].get("unica", false):  # non si comprano da nessuna parte: si riprendono allo sportello
			un.append(WEAPONS[i].n)
			if not sequestro.has(k): sequestro.append(k)
	if not owned(player.weapon): player.weapon = 1 if has_item("leppa") else 0
	verbale = {soldi = _soldi_prima - player.money, armi = armi, uniche = un}
	write_save()
func verbale_chiudi() -> void:
	if verbale.is_empty(): return
	var V := verbale; verbale = {}; sfx("tick")
	var s := "Copia del verbale: trattenuti %d €." % V.soldi
	if V.armi.size(): s += " Armi sequestrate: %s." % ", ".join(V.armi)
	if V.uniche.size(): s += " Per riavere %s passi allo sportello: %d € l'una." % [" e ".join(V.uniche), RISCATTO]
	messaggio("commissariato", s + " Buona giornata.")
func puo_aggiornare() -> bool: return verbale.is_empty() and super()
func set_pause(v: bool) -> void:  # Indietro di Android
	if verbale.size(): verbale_chiudi()
	else: super(v)
func tasto(e: InputEvent) -> void:
	if verbale.is_empty(): super(e)
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_ENTER, KEY_SPACE, KEY_E, KEY_ESCAPE]: verbale_chiudi()
func ritira() -> void:
	if sequestro.is_empty(): return
	if player.money < RISCATTO: say([["agente", RT.sportello[1]]]); sfx("hurt"); return
	var k: String = sequestro[0]
	say([["agente", str(RT.sportello[0]).replace("{prezzo}", str(RISCATTO))], ["agente", RT.reso[0]]], func() -> void:
		if not sequestro.has(k) or player.money < RISCATTO: return
		sequestro.erase(k); add_item(k); give_money(-RISCATTO, "Verbale: " + str(ITEMS[k].n)); sfx("pick"); write_save())
func osp_act() -> bool:
	if _presa > .15 and not _divincolato and not INT: set_act("DIVINCOLATI", divincolati); return true
	if INT and INT == POLI and sequestro.size() and not dlg_open and Vector2(player.x - 58, player.y - 52).length() < 26: set_act("RITIRA", ritira); return true
	return super()

# ------------------------------------------------------------------ carabinieri a piedi
const CC_MAX := 4
const CC_V := 84.0      # il giocatore fa 95
const CC_PRESA := 1.2   # s addosso prima dell'arresto
var CC_LOOKS := {m = {sex = "m", skin = 1, hairHex = "#2a1c13", hs = "corti", shirtHex = "#1b2540", top = "camicia", pantsHex = "#151c30", width = 1.05},
	f = {sex = "f", skin = 1, hairHex = "#3b2414", hs = "chignon", shirtHex = "#1b2540", top = "camicia", pantsHex = "#151c30", width = 1.0}}
var cc: Array[E] = []
var _presa := 0.0
var _divincolato := false
var _cc_colpo := -9.0

func arresto_auto() -> bool: return false  # a piedi ti prendono loro, non la macchina
func ai_police(c: E, dt: float) -> Dictionary:
	if c.x_.get("fuori", 0) > 0: return {throttle = 0.0, steer = 0.0, hand = true}
	return super(c, dt)
func _in_volo() -> bool: return player.in_car != null and (player.in_car.heli or player.in_car.plane)
func cc_scendi(c: E) -> void:
	c.x_.fuori = 0; c.x_.fermo = 0.0
	for s in ["m", "f"]:
		var l := 1.0 if s == "m" else -1.0; var p := Vector2(c.x - sin(c.a) * 16 * l, c.y + cos(c.a) * 16 * l)
		if not free_circle(p.x, p.y, 7): var q := free_spot_near(p.x, p.y); p = Vector2(q.x, q.y)
		if p.distance_to(Vector2(c.x, c.y)) > 60: continue
		var f := E.new(); f.x = p.x; f.y = p.y; f.a = atan2(player.y - p.y, player.x - p.x); f.hp = 60; f.max_hp = 60; f.state = "alt"; f.t = 1.0; f.seed = randf() * 1000
		f.x_ = {auto = c, sx = s, visto = 0.0, px = p.x, py = p.y, pt = 0.0}; cc.append(f); c.x_.fuori += 1
	if c.x_.fuori > 0: ris_dice(cc[-1], pick(RT.alt), 2.4); sfx("drum")
func _cc_via(f: E) -> void:
	var c: E = f.x_.auto; c.x_.fuori = maxi(0, int(c.x_.get("fuori", 0)) - 1); c.x_.riposo = 8.0; cc.erase(f)
func _cc_torna(f: E, parla := false) -> void:
	if f.state == "torna": return
	f.state = "torna"; f.t = 0.0
	if parla and vis(f): ris_dice(f, RT.torna[0], 2.5)
## lo vede? niente muri in mezzo (una prova ogni 1,2 m, quattro volte al secondo)
func _cc_vede(f: E) -> bool:
	var d := Vector2(player.x - f.x, player.y - f.y); var L := d.length()
	if L > 300: return false
	var s := 12.0
	while s < L:
		if solid_at(f.x + d.x / L * s, f.y + d.y / L * s) and SOLID_H > 1.6: return false
		s += 12
	return true
func cc_tick(dt: float) -> void:
	if INT: return
	if wanted == 0: _divincolato = false
	var pie: bool = not player.in_car; var lenta: bool = pie or (not _in_volo() and Vector2(player.in_car.vx, player.in_car.vy).length() < 30)
	if wanted > 0 and pie:
		for c in cars:
			if c.ai != "police" or c.x_.get("fuori", 0) > 0 or cc.size() + 2 > CC_MAX or lv_clash(c, player): continue
			c.x_.riposo = maxf(0, c.x_.get("riposo", 0.0) - dt)
			var d := Vector2(c.x - player.x, c.y - player.y).length()
			if d > 400 or c.x_.riposo > 0: continue
			c.x_.fermo = c.x_.get("fermo", 0.0) + dt if Vector2(c.vx, c.vy).length() < 15 else 0.0  # non riesce ad avvicinarsi: si va a piedi
			if d < 130 and Vector2(c.vx, c.vy).length() < 70 or c.x_.fermo > 1.5: cc_scendi(c)
	var preso := false
	for f: E in cc.duplicate():
		var X := f.x_; f.hurt = maxf(0, f.hurt - dt); X.moto = false; upd_lv(f)
		if salta_lui(f, dt): X.moto = true; continue
		var c: E = X.auto; var dx := player.x - f.x; var dy := player.y - f.y; var d := maxf(.01, Vector2(dx, dy).length()); f.t += dt
		if f.state == "ko":
			if f.t > 6: f.hp = f.max_hp; f.state = "insegue"; f.t = 0.0
			continue
		if f.state == "torna":
			var a := Vector2(c.x - f.x, c.y - f.y); var L := maxf(.01, a.length())
			if L < 26 or not cars.has(c) or c == player.in_car or f.t > 12:  # il posto in macchina, o sparisce quando non si vede
				if L < 26 or not vis(f) or f.t > 30: _cc_via(f); continue
			f.a = a.angle(); X.moto = true; f.walk += dt * 13; insegui(f, a.x, a.y, L, 70.0, dt); continue
		if wanted == 0 or _in_volo() or d > 420 or (player.in_car and not lenta and d > 120): _cc_torna(f); continue
		f.a = atan2(dy, dx)
		if f.state == "alt":
			if f.t >= 1.0: f.state = "insegue"; f.t = 0.0
			continue
		X.visto -= dt
		if X.visto <= 0:
			X.visto = .25; X.perso = 0.0 if _cc_vede(f) else X.get("perso", 0.0) + .25
			if X.perso > 6: _cc_torna(f, true); continue
		X.pt += dt
		if X.pt > 5:  # cinque secondi quasi fermo e lontano: non ci arriva (muro, dislivello)
			if d > 30 and Vector2(f.x - X.px, f.y - X.py).length() < 40: _cc_torna(f, true); continue
			X.pt = 0.0; X.px = f.x; X.py = f.y
		if d > 13: X.moto = true; f.walk += dt * 15; insegui(f, dx, dy, d, CC_V, dt)
		if d < (20.0 if pie else 34.0) and lenta and not lv_clash(f, player) and not player.salto: preso = true
	if not preso: _presa = maxf(0, _presa - dt * 1.5); return
	_presa += dt
	if _presa >= CC_PRESA: _presa = 0.0; game_over("ARRESTATO")
## una volta per inseguimento: Azione o Colpisci mentre ti tengono
func divincolati() -> void:
	_divincolato = true; _presa = 0.0; sfx("swing"); scossa(.6)
	for f in cc:
		var d := Vector2(f.x - player.x, f.y - player.y); if d.length() > 40: continue
		_ris_sposta(f, d.normalized() * 20); f.pausa = 1.3; f.hurt = .25
	set_act("")
func _cc_colpito(f: E, W_: Dictionary) -> void:
	f.hp -= W_.dmg * (.85 + randf() * .3); f.hurt = .25; var d := Vector2(f.x - player.x, f.y - player.y)
	_ris_sposta(f, d.normalized() * 12); _botto(f.x, f.y, .5)
	if f.hp <= 0: f.state = "ko"; f.t = 0.0; f.a = randf() * 6.28; sfx("down")
	if time - _cc_colpo > .8: _cc_colpo = time; crime(1)

func vicini_mano() -> Array:
	var L := super()
	for c in cc: if c.state != "ko": L.append(c)
	if INT:
		if rissa: for w in rissa.P: if w.r != "ko" and not w.o.get("fuori"): L.append(w.o)
		if not rissa and player.weapon == 0 and _luogo_ok(): for n in INT.npcs: if _cliente(n): L.append(n)
	return L
func attack() -> void:
	if _presa > .15 and not _divincolato and not INT: divincolati(); return
	var cd := player.atk_cd; super()
	if player.atk_cd <= cd: return
	var W_: Dictionary = WEAPONS[player.weapon]
	if INT: _attacca_dentro(preso, W_); return
	for c: E in cc.duplicate(): if c.state != "ko" and preso(c): _cc_colpito(c, W_)

# ------------------------------------------------------------------ risse
const RIS_R := 120.0     # px: 12 m
const RIS_CALCA := 5
const RIS_MENA := 10
const RIS_SIRENA := 25.0
const RIS_SOLDI := 40
var rissa = null  # {x, y, t, sir, tu, primo, arma, P = [w], soldi, via, INT}
var ris_bub: Array = []
var _ris_t := 540.0  # s alla prossima rissa che parte da sola
var _cocci: Array = []; var _soldi_int: Array = []

func in_missione() -> bool: return M1_step < 6 or QST != null or SIDE != null or foes.size() > 0 or ORG.on
func _luogo_ok() -> bool:  # ospedale, commissariato, studio, garage e piani senza porta: no
	return INT == null or not (INT.get("osp") or INT.get("garage") or INT.get("kind") == "ufficio" or INT == STUDIO_INT or INT == STAZ_INT or INT == MAGI or INT.get("door", {}).get("w", 0) <= 0)
## i clienti combattono, il personale (chi sta in piedi dietro il banco o gira) e chi ha un nome no
func _cliente(n: Dictionary) -> bool:
	return (n.get("seated") or n.get("dance") or n.get("rissa")) and not n.get("name") and not n.get("lying") and not n.get("carlo") and n.get("act", "") != "lavoro" and not n.get("fuori")
func _persone(x: float, y: float, r := RIS_R) -> Array:
	var out: Array = []; var r2 := r * r
	if INT:
		for n in INT.npcs: if not n.get("fuori") and not n.get("lying") and (n.x - x) ** 2 + (n.y - y) ** 2 < r2: out.append(n)
	else:
		for p in peds: if p.state != "dead" and p.state != "ko" and not p.x_.get("imb") and (p.x - x) ** 2 + (p.y - y) ** 2 < r2: out.append(p)
	return out
func calca(x: float, y: float) -> bool: return _persone(x, y).size() >= RIS_CALCA

func rissa_avvia(x: float, y: float, tu := false, primo = null) -> bool:
	if rissa or not _luogo_ok(): return false
	var L := _persone(x, y)
	if INT: L = L.filter(_cliente)
	L.shuffle()
	if primo != null: L = L.filter(func(q) -> bool: return not is_same(q, primo)); L.push_front(primo)
	if L.size() < (1 if tu else 2): return false
	rissa = {x = x, y = y, t = 0.0, sir = RIS_SIRENA + randf() * 3, tu = tu, primo = tu, arma = player.weapon, P = [], soldi = RIS_SOLDI, via = {}, dentro = INT, urla = 1.0, giro = 0, picco = 1.0, addosso = 0}
	if INT: _mappa_uscita()
	var ordine := {rissoso = 0, normale = 1, pauroso = 2}; var n := 0
	var T := func(o) -> String: return o.temper if o is E else o.get_or_add("temper", "rissoso" if randf() < .3 else ("pauroso" if randf() < .4 else "normale"))
	L.sort_custom(func(a, b) -> bool: return a is Object and is_same(a, primo) or (not is_same(b, primo) and ordine[T.call(a)] < ordine[T.call(b)]))
	for o in L:
		var tm: String = T.call(o); var r := "guarda"
		if is_same(o, primo) or n < 2 or (n < RIS_MENA and (tm == "rissoso" or (tm == "normale" and randf() < .45))): r = "mena"
		elif tm == "pauroso" and randf() < .5: r = "via"
		elif tm == "normale" and randf() < .35: r = "divide"
		var w := {o = o, r = r, hp = 32.0 + randf() * 14, av = null, dec = randf() * .25, cd = .3 + randf() * .8, wind = 0.0, cambia = 2.0 + randf() * 3, bl = 0.0, an = randf() * TAU, k = randf(), via_t = 0.0}
		if INT and not _alzati(w): continue
		if r == "mena": n += 1
		if o is E: o.state = "rissa"; o.salto = null
		rissa.P.append(w)
		if r == "via": _ris_scappa(w)
	if n == 0: rissa_fine(); return false
	ris_dice(rissa.P[0].o, pick(BN.provoca), 2.5)
	return true
## dentro: posto libero e raggiungibile più vicino (chi è seduto sta su una sedia, a volte dentro il tavolo). Tiene da parte com'era
func _alzati(w: Dictionary) -> bool:
	var n: Dictionary = w.o; var best := Vector2.INF; var bd := 40.0 * 40.0
	for k in rissa.via:
		var c := Vector2((k % 1000) * 6 + 3, (k / 1000) * 6 + 3); var d := c.distance_squared_to(Vector2(n.x, n.y))
		if d < bd: bd = d; best = c
	if best == Vector2.INF: return false
	w.com_era = n.duplicate()
	for k in ["seated", "dance", "act"]: n.erase(k)
	n.x = best.x; n.y = best.y; n.merge({rissa = 1, walk = 0.0, atk = 0.0, hurt = 0.0, ko = false}, true); return true
## dentro: da ogni casella libera (6 px) la prossima verso la porta
func _mappa_uscita() -> void:
	var t0 := Time.get_ticks_usec(); senza_npc = true
	var V: Dictionary = rissa.via; var q: Array[int] = []; var ny := ceili(INT.h / 6.0) - 1
	while q.is_empty() and ny > INT.h / 6.0 - 8:
		for i in ceili(INT.w / 6.0):
			if absf(i * 6 + 3 - INT.door.x) < INT.door.w / 2 and int_free(i * 6 + 3, ny * 6 + 3, 6): q.append(ny * 1000 + i); V[ny * 1000 + i] = -1
		ny -= 1
	var h := 0
	while h < q.size():
		var c := q[h]; h += 1
		for d in [1, -1, 1000, -1000]:
			var k: int = c + d
			if k < 0 or k % 1000 > 990 or (k / 1000) * 6 + 3 > INT.h or V.has(k) or not int_free((k % 1000) * 6 + 3, (k / 1000) * 6 + 3, 6): continue
			V[k] = c; q.append(k)
	senza_npc = false; ev_t("rissa: uscita", t0)
func _libero(x: float, y: float) -> bool: return free_circle(x, y, 6)
## spinta o passo, un asse per volta: mai dentro muri e mobili
func _ris_sposta(o, v: Vector2) -> bool:
	var npc := senza_npc; senza_npc = true; if not INT and o is E: cur_o = o
	var ok := false
	if _libero(o.x + v.x, o.y): o.x += v.x; ok = absf(v.x) > .01
	if _libero(o.x, o.y + v.y): o.y += v.y; ok = ok or absf(v.y) > .01
	senza_npc = npc; cur_o = null
	return ok
func ris_dice(o, t: String, d := 2.4) -> void:
	for b in ris_bub: if is_same(b.o, o): b.t = t; b.d = d; return
	if ris_bub.size() < 4: ris_bub.append({o = o, t = t, d = d})
func _ris_scappa(w: Dictionary) -> void:
	w.r = "via"; w.via_t = 0.0; w.wind = 0.0
	if w.o is E: w.o.atk = 0.0; scare(w.o, rissa.x, rissa.y); w.o.t = 4 + randf() * 3
func _colpo(w: Dictionary, danno: float, da: Vector2) -> void:
	var o = w.o; w.hp -= danno; o.hurt = .25; w.wind = 0.0
	var d := (Vector2(o.x, o.y) - da).normalized(); _ris_sposta(o, d * (9 + randf() * 5))
	_botto(o.x, o.y, .35)
	if INT and randf() < .3 and _cocci.size() < 24: _cocci.append([o.x + randf() * 16 - 8, o.y + randf() * 16 - 8, randf() * 6.28]); if _sente(o.x, o.y) > .2: noise(.12, .16, 5200); tone(2300 + randf() * 900, .07, "triangle", .05)
	if w.hp > 0:
		if w.hp < 12 and randf() < .35 and w.r == "mena": _ris_scappa(w)
		elif w.r != "mena": w.r = "mena" if o.get("temper") != "pauroso" and _quanti("mena") < RIS_MENA else "via"; if w.r == "via": _ris_scappa(w)
		return
	w.r = "ko"; w.via_t = 0.0; o.atk = 0.0; o.a = randf() * 6.28; if _sente(o.x, o.y) > .1: sfx("down")
	if o is E: o.state = "ko"; o.t = 8 + randf() * 5; o.hp = maxf(1, o.hp)
	else: o.ko = true
	var v := mini(rissa.soldi, 3 + randi() % 8)
	if v > 0 and randf() < .6:
		rissa.soldi -= v
		if INT: _soldi_int.append({x = o.x + randf() * 10 - 5, y = o.y + randf() * 10 - 5, v = v})
		else: o.x_["cash"] = 1; DROPS.append({x = o.x + randf() * 12 - 6, y = o.y + randf() * 12 - 6, v = v, t = 90.0})
func _quanti(r: String) -> int: return rissa.P.reduce(func(a, w): return a + (1 if w.r == r else 0), 0)
func _sente(x: float, y: float) -> float: return clampf(1.0 - Vector2(x - player.x, y - player.y).length() / 350, 0, 1)
## polvere, suono pieno e scossa di un colpo andato a segno
var _polv_t := -1.0
func _botto(x: float, y: float, forza: float) -> void:
	var s := _sente(x, y); if s <= 0: return
	tone(120, .13, "sine", .5 * s, 55); noise(.07, .3 * s, 900)
	if s > .75: scossa(forza)
	if c3d and c3d.attiva and time - _polv_t > .12: _polv_t = time; c3d.polvere(x, y, "strada")
var _scos := 0.0; var _sc_ora := 0.0
func scossa(f: float) -> void: _scos = maxf(_scos, f); _sc_ora = now_s()
## spostamento della camera, circa −1…1: si spegne in un quarto di secondo (Impostazioni → Scossa della camera)
func scossa_ora() -> Vector2:
	var k := 1.0 - (now_s() - _sc_ora) / .25
	if _scos <= 0 or k <= 0 or k > 1 or not ls_get("furo_scossa", true): _scos = 0.0; return Vector2.ZERO
	var t := now_s() * 60; return Vector2(sin(t * 1.9), cos(t * 2.7)) * _scos * k * k

func rissa_tick(dt: float) -> void:
	for i in range(ris_bub.size() - 1, -1, -1):
		ris_bub[i].d -= dt; if ris_bub[i].d <= 0: ris_bub.remove_at(i)
	for i in range(_soldi_int.size() - 1, -1, -1):
		var s: Dictionary = _soldi_int[i]
		if INT and Vector2(player.x - s.x, player.y - s.y).length() < 16: give_money(s.v, "Raccolti da terra"); sfx("pick"); _soldi_int.remove_at(i)
	if rissa == null: _rissa_da_sola(dt); return
	var R: Dictionary = rissa; R.t += dt; var qui := Vector2(player.x, player.y); var lont := qui.distance_to(Vector2(R.x, R.y))
	if not is_same(R.dentro, INT) or lont > 900: rissa_fine(); return
	if player.weapon > 0 and player.weapon != R.arma and lont < 200: _rissa_arma(); return
	if player.weapon == 0: R.arma = 0
	senza_npc = true; R.addosso = 0
	for w in R.P: if w.r == "mena" and w.av is String: R.addosso += 1
	for w in R.P: _ris_passo(w, dt)
	senza_npc = false; cur_o = null
	R.urla -= dt
	if R.urla <= 0:
		R.urla = .9 + randf() * 1.3; var w: Dictionary = pick(R.P)
		if w.r == "guarda" or w.r == "divide": ris_dice(w.o, pick(RT.dividi if w.r == "divide" else RT.urla), 1.8)
	if player.hp <= 0 and INT: rissa_fine(); game_over("FATTO FUORI"); return  # fuori ci pensa update()
	if R.t > R.sir and not R.has("fine"):
		R.fine = R.t; _sirena(); ris_dice(pick(R.P).o, pick(RT.scappa), 2)
		for w in R.P: if w.r == "guarda" or w.r == "divide": _ris_scappa(w)
		banner("Arrivano i carabinieri", "Allontanati", 2200)
	if not R.has("fine"): return
	for w in R.P: if w.r == "mena" and R.t - R.fine > 5.0 + w.k * 12.0: _ris_scappa(w)
	if R.t - R.fine > 10 and not R.has("conto"):
		R.conto = 1; if R.primo or INT or lont < 170: crime(1)
	if R.t - R.fine > 18 and (not INT or R.P.all(func(w) -> bool: return w.o.get("fuori", false)) or R.t - R.fine > 32): rissa_fine()
func _sirena() -> void:
	for i in 8: dopo_timer(i * .42 + .01, func() -> void: tone(960 if i % 2 else 720, .4, "square", .035))
## arma in mano: scappano tutti e arrivano le stelle
func _rissa_arma() -> void:
	for w in rissa.P: if w.r != "ko" and w.r != "via": _ris_scappa(w)
	rissa.arma = player.weapon; crime(1)
	if not rissa.has("fine"): rissa.fine = rissa.t; rissa.conto = 1

func _ris_passo(w: Dictionary, dt: float) -> void:
	var o = w.o; var fuori: bool = o is E
	if fuori and o.state != "rissa":  # a terra, in fuga o investito: ci pensa update_ped
		w.r = "ko" if o.state == "ko" else "via"
		return
	o.hurt = maxf(0, o.hurt - dt); o.atk = o.atk + dt * 4 if o.atk > 0 else 0.0
	if o.atk > 1: o.atk = 0.0
	if not fuori and w.r == "ko":
		w.via_t += dt
		if w.via_t > 9: o.ko = false; _ris_scappa(w)
		return
	if w.r == "via":
		if fuori or o.get("fuori"): return
		w.via_t += dt; var k: int = int(o.y / 6) * 1000 + int(o.x / 6); var g: int = rissa.via.get(k, -2)
		if g == -1 or w.via_t > 14: o.fuori = true; return
		var m := Vector2((g % 1000) * 6 + 3, (g / 1000) * 6 + 3) if g >= 0 else _casella(o)
		_ris_verso(w, m, 80, dt); return
	w.dec -= dt; w.cambia -= dt
	if w.dec <= 0: w.dec = .2 + randf() * .05; _ris_decidi(w)
	if w.r != "mena":
		var C := Vector2(rissa.x, rissa.y); var m: Vector2 = w.get("meta", Vector2(o.x, o.y))
		if Vector2(o.x, o.y).distance_to(m) > 9: _ris_verso(w, m, 45, dt)
		else: o.a = (C - Vector2(o.x, o.y)).angle()
		return
	var tu: bool = w.av is String; if w.av == null: return
	var b = player if tu else w.av.o; var d := Vector2(b.x - o.x, b.y - o.y); var L := maxf(.01, d.length()); o.a = d.angle(); w.cd -= dt
	if L > 17 and w.wind <= 0:
		if _ris_sposta(o, d / L * 68 * dt): w.bl = maxf(0, w.bl - dt); o.walk += dt * 14
		else: w.bl += dt
	elif L < 11: _ris_sposta(o, -d / L * 40 * dt)
	if L < 25 and w.cd <= 0 and w.wind <= 0: w.wind = .28
	if w.wind <= 0: return
	w.wind -= dt
	if w.wind > 0: return
	o.atk = .001; w.cd = .7 + randf() * .8; if _sente(o.x, o.y) > .5: sfx("swing")
	if L > 29 or randf() < .15: return
	if not tu: _colpo(w.av, 5 + randf() * 5, Vector2(o.x, o.y)); return
	player.hp -= 4 + randf() * 3; player.last_hurt = time; sfx("hurt"); flash_hurt(); _botto(player.x, player.y, .8)
	if free_circle(player.x + d.x / L * 9, player.y + d.y / L * 9, 7): player.x += d.x / L * 9; player.y += d.y / L * 9
func _ris_verso(w: Dictionary, m: Vector2, v: float, dt: float) -> void:
	var o = w.o; var d := m - Vector2(o.x, o.y); var L := d.length(); if L < .5: return
	o.a = d.angle(); o.walk += dt * v * .17; _ris_sposta(o, d / L * minf(v * dt, L))
## la casella con la strada per la porta più vicina a uno che ne è uscito di poco
func _casella(o) -> Vector2:
	var ci := int(o.x / 6); var cj := int(o.y / 6)
	for r in range(1, 5):
		for j in range(-r, r + 1):
			for i in range(-r, r + 1): if rissa.via.has((cj + j) * 1000 + ci + i): return Vector2((ci + i) * 6 + 3, (cj + j) * 6 + 3)
	return Vector2(INT.door.x, INT.h - 6)
## 4–5 volte al secondo, ognuno al suo turno: avversario, posto nel cerchio, chi divide
func _ris_decidi(w: Dictionary) -> void:
	var R: Dictionary = rissa; var qui := Vector2(w.o.x, w.o.y); var tuo := Vector2(player.x, player.y)
	if w.r != "mena":
		var C := Vector2(R.x, R.y); var v := qui - C
		if w.r == "divide":
			var b = null; var bd := 1e9
			for q in R.P: if q.r == "mena": var d := qui.distance_squared_to(Vector2(q.o.x, q.o.y)); if d < bd: bd = d; b = q
			w.meta = Vector2(b.o.x, b.o.y) + (qui - Vector2(b.o.x, b.o.y)).normalized() * 24 if b else qui
			if b and bd < 32 * 32 and randf() < .012: b.wind = 0.0; _ris_scappa(b)  # qualcuno si lascia convincere
		else:
			var r := v.length(); w.meta = C + (v / r if r > 1 else Vector2.from_angle(w.an)) * (62.0 + w.k * 22) if r < 55 or r > 105 else qui
		return
	var ok: bool = w.av is String and R.tu and tuo.distance_to(qui) < 130 or (w.av is Dictionary and w.av.r == "mena")
	if ok and w.cambia > 0 and w.bl < 1.5: return
	w.cambia = 3 + randf() * 4; w.bl = 0.0; var vecchio = w.av; w.av = null; var bd := 1e9
	if R.tu and R.addosso < 3 and tuo.distance_to(qui) < 130 and not player.in_car: bd = tuo.distance_to(qui) * (.6 + randf() * .8); w.av = "tu"
	for q in R.P:
		if is_same(q, w) or q.r != "mena" or (is_same(q, vecchio) and randf() < .6): continue
		var d := qui.distance_to(Vector2(q.o.x, q.o.y)) * (.8 + randf() * .5)
		if d < bd: bd = d; w.av = q
	if w.av is String: R.addosso += 1
	if w.av == null and vecchio is Dictionary and vecchio.r == "mena": w.av = vecchio
	if w.av == null: w.r = "guarda"  # è rimasto solo
## mai durante una missione, al massimo una ogni 8–10 minuti di gioco
func _rissa_da_sola(dt: float) -> void:
	if in_missione() or wanted > 0 or not _luogo_ok(): return
	_ris_t -= dt
	if _ris_t > 0: return
	_ris_t = 5.0
	for o in _persone(player.x, player.y, 250):
		if Vector2(o.x - player.x, o.y - player.y).length() > (50 if not INT else 0) and calca(o.x, o.y) and rissa_avvia(o.x, o.y): _ris_t = 480 + randf() * 120; return
func rissa_fine() -> void:
	if rissa == null: return
	var R: Dictionary = rissa; rissa = null; ris_bub.clear(); senza_npc = false
	for w in R.P:
		w.av = null; var o = w.o  # via i riferimenti in tondo
		if o is E:
			if o.state == "rissa": o.atk = 0.0; scare(o, R.x, R.y); o.t = 3.0
		elif not is_same(R.dentro, INT): _com_era(w)
	if INT and is_same(R.dentro, INT): _da_rimettere = R.P
	else: _cocci.clear(); _soldi_int.clear()
var _da_rimettere: Array = []  # chi se n'è andato torna al suo posto quando esci
func _com_era(w: Dictionary) -> void:
	if w.has("com_era"): w.o.clear(); w.o.merge(w.com_era)
func exit_interior() -> void:
	super()
	if INT: return
	rissa_fine(); _rimetti_int()
func _rimetti_int() -> void:
	for w in _da_rimettere: _com_era(w)
	_da_rimettere = []; _cocci.clear(); _soldi_int.clear()
func enter_interior(I: Dictionary, out_pos: Dictionary) -> void: rissa_fine(); _rimetti_int(); super(I, out_pos)

func ped_special(p: E, dt: float) -> bool: return true if p.state == "rissa" else super(p, dt)
func hit_ped(p: E, W_: Dictionary) -> void:
	if rissa:
		for w in rissa.P:
			if w.o != p: continue
			if player.weapon > 0: break
			rissa.tu = true; if p.state == "rissa": _colpo(w, W_.dmg * (.85 + randf() * .3), Vector2(player.x, player.y)); w.av = "tu"
			return
		super(p, W_); if player.weapon > 0 and rissa: _rissa_arma()
		return
	var folla: bool = player.weapon == 0 and calca(p.x, p.y)
	super(p, W_)
	if folla and p.state != "ko" and p.state != "dead": rissa_avvia(p.x, p.y, true, p); _botto(p.x, p.y, .4)
func _attacca_dentro(preso: Callable, W_: Dictionary) -> void:
	if not _luogo_ok(): return
	if rissa and player.weapon > 0: _rissa_arma(); return
	if rissa == null:
		if player.weapon > 0: return
		for n in INT.npcs:
			if _cliente(n) and preso.call(n) and _persone(n.x, n.y).size() >= RIS_CALCA and rissa_avvia(n.x, n.y, true, n): break
		if rissa == null: return
	for w in rissa.P:
		if w.r == "ko" or w.o.get("fuori") or not preso.call(w.o): continue
		rissa.tu = true; w.av = "tu"; _colpo(w, W_.dmg * (.85 + randf() * .3), Vector2(player.x, player.y))
## prova (DebugShot, Prova prestazioni, Prova automatica): n persone attorno al giocatore che si picchiano
func rissa_prova(n: int) -> bool:
	if not INT:
		for i in n:
			var a := i * 2.4; var r := 30.0 + i * 6; var q := free_spot_near(player.x + cos(a) * r, player.y + sin(a) * r)
			if Vector2(q.x - player.x, q.y - player.y).length() > 110: continue
			var p := make_ped(q.x, q.y); p.temper = "rissoso"; peds.append(p)
	else:
		for q in INT.npcs: if _cliente(q) and calca(q.x, q.y) and rissa_avvia(q.x, q.y): return true
	return rissa_avvia(player.x, player.y)

# ------------------------------------------------------------------ agganci
func notifica_ferma() -> bool: return rissa != null or cc.size() > 0 or verbale.size() > 0 or super()
func osp_tick(dt: float) -> void: super(dt); cc_tick(dt); rissa_tick(dt)
func _aud_tick() -> void:
	super()
	if suono and rissa and not muted and not paused:  # la folla sale e cala con la rissa
		suono.amb.hum_t += .11 * _sente(rissa.x, rissa.y) * clampf(rissa.t / 3, 0, 1) * (1.0 if not rissa.has("fine") else clampf(1 - (rissa.t - rissa.fine) / 8, 0, 1))
func osp_draw(x: Ctx) -> void:
	super(x)
	if INT: return
	for f in cc:
		if not vis(f): continue
		x.save(); x.translate(f.x, f.y); x.rotate(f.a)
		draw_person(x, CC_LOOKS[f.x_.sx], {walk = f.walk if f.x_.get("moto") else 0.0, atk = 0.0, hurt = f.hurt, ko = f.state == "ko", lying = f.state == "ko" and not vista3d.has_area(), a = f.a, chi = f}); x.restore()
func osp_draw_top(x: Ctx) -> void:
	super(x)
	if not INT: for b in ris_bub: bubble(x, b.o.x, b.o.y - 20, b.t)
func osp_draw_int(x: Ctx, I: Dictionary) -> void:
	super(x, I)
	for c in _cocci:
		x.save(); x.translate(c[0], c[1]); x.rotate(c[2]); x.fill_style = "rgba(190,150,70,.28)"; x.circle(1, 1, 4.5); x.fill_style = "rgba(225,240,245,.9)"
		x.fill_rect(-2, -1, 1.8, 1.2); x.fill_rect(1.5, .5, 1.2, 1.6); x.fill_rect(0, -2.6, 1, 1.4); x.restore()
	for s in _soldi_int: x.fill_style = "#5fae6a"; x.fill_rect(s.x - 5, s.y - 3, 9, 5)
func osp_draw_int_top(x: Ctx, I: Dictionary) -> void:
	super(x, I)
	for b in ris_bub: if not b.o.get("fuori"): bubble(x, b.o.x, b.o.y - 20, b.t)
