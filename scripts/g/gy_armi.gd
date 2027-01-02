extends "res://scripts/g/gx_quattro.gd"
## 0.15.0, armi: mira, colpi che si fermano sul primo ostacolo o bersaglio, munizioni, armeria. Le armi stanno in WEAPONS (g5_storia).
## Mira, colpo e munizioni non sanno chi è il giocatore: prendono una persona qualunque (classe E) e usano il suo `weapon`, il suo zaino
## `inv` (munizioni di scorta) e `x_` (carico = colpi nell'arma per nome, ric = secondi che mancano alla ricarica, ferma = secondi da fermo).
## In 3D lampo, fumo, segni, linea di mira e arma in mano li fa Armi3D.gd.

const CANNA := 1.35            # m da terra: sopra un muretto basso il colpo passa
const AUTO_H := 1.5
const AVANTI := .26            # rad: il tocco veloce cerca un bersaglio in questo cono
const RAGGI := {foe = 7.0, ped = 7.0, cc = 7.0, tu = 7.0, cow = 13.0, boar = 9.0, sheep = 9.0}  # px
const SPARO_R := 450.0         # px: chi lo sente scappa
var mira = null                # del giocatore: {a, annulla, rel = la camera segue (viste Media e Inclinata)} oppure null
var mira_dopo := {t = -9.0, a = 0.0, mirato = false}  # 0.15.1: dopo lo sparo la camera resta dov'è fino a t
const MIRA_SENS := [.6, 1.0, 1.6]
var _mx := 0.0; var _mt := 0; var _premuto := -1.0
var spari: Array = []          # per Armi3D e per il 2D: {t, chi, x, y, z, a, k, punti = [{x, y, z, cosa}]}
var _sparo_t := -99.0
var _clic := false
var armeria_open := false
var cani: Array[E] = []         # cani da caccia (gy2_caccia)

func fuoco(chi: E) -> bool: return WEAPONS[chi.weapon].has("fuoco")
func carico(chi: E) -> int: return int((chi.x_.get("carico", {}) as Dictionary).get(WEAPONS[chi.weapon].k, 0))
func scorta(chi: E) -> int: return int(chi.inv.get(WEAPONS[chi.weapon].fuoco.mun, 0)) if fuoco(chi) else 0
func metti_carico(chi: E, k: String, n: int) -> void: chi.x_.get_or_add("carico", {})[k] = n

# ------------------------------------------------------------------ il colpo
## quota assoluta (m) dei piedi: nei locali e col 2D il mondo è piatto
func piedi(o) -> float:
	if INT or not _t3d: return 0.0
	return quota(o.x, o.y) + scala_su(o.x, o.y) + (o.z if o is E else 0.0)
## cima (m, assoluta) di quello che solid_at ha appena toccato
func _cima(x: float, y: float) -> float:
	if SOLID_H == INF or not _t3d: return INF if SOLID_H > CANNA else -INF
	var s := _muro_a(x, y, MURO_R)
	if s:
		var n := Vector2(s[2] - s[0], s[3] - s[1]).orthogonal().normalized() * 14
		return maxf(quota(x + n.x, y + n.y), quota(x - n.x, y - n.y)) + s[6]
	return quota(x, y) + SOLID_H
## dove un'auto ferma il segmento (px lungo la direzione), INF = non la tocca
func _auto_ferma(c: E, x: float, y: float, d: Vector2, L: float, z0: float, pend: float) -> float:
	var m: Array = MODELS.get(c.model, MODELS.panda); var u := Vector2.from_angle(c.a); var v := u.orthogonal(); var q := Vector2(x - c.x, y - c.y)
	var t0 := 0.0; var t1 := L
	for k in 2:
		var ax := u if k == 0 else v; var h: float = m[k] / 2.0; var p := q.dot(ax); var s := d.dot(ax)
		if absf(s) < 1e-5:
			if absf(p) > h: return INF
			continue
		var a := (-h - p) / s; var b := (h - p) / s
		t0 = maxf(t0, minf(a, b)); t1 = minf(t1, maxf(a, b))
	if t0 > t1: return INF
	return INF if _t3d and z0 + pend * t0 / PXM > quota(c.x, c.y) + AUTO_H else t0
## il volo del colpo senza contare i bersagli: {d = px fatti, cosa = "" | "muro" | "auto" | "terra"}. z0 in m, pend in m al metro
func vola(chi: E, x: float, y: float, z0: float, a: float, pend: float, L: float) -> Dictionary:
	var d := Vector2.from_angle(a); var fine_ := L; var cosa := ""
	if not INT:
		for c: E in cars:
			if c == chi.in_car or absf(c.x - x) > L + 40 or absf(c.y - y) > L + 40: continue
			var t := _auto_ferma(c, x, y, d, fine_, z0, pend)
			if t < fine_: fine_ = t; cosa = "auto"
	var c0 := cur_o; cur_o = null if INT else chi; var s := 4.0
	if not INT:  # 0.15.1: i tronchi fermano il colpo, chiome e cespugli no
		var t := tronco_davanti(x, y, d, fine_)
		if t < fine_: fine_ = t; cosa = "tronco"
	_sparo = true
	while s < fine_:
		var px := x + d.x * s; var py := y + d.y * s; var z := z0 + pend * s / PXM
		if INT:
			if not int_free(px, py, 1): fine_ = s; cosa = "muro"
		elif not cel(px, py) & 2 and solid_at(px, py) and z < _cima(px, py): fine_ = s; cosa = "muro"
		elif _t3d and int(s) % 10 == 0 and z < quota(px, py): fine_ = s; cosa = "terra"
		s += 2.0
	_sparo = false; cur_o = c0
	return {d = fine_, cosa = cosa}
## px fino al primo tronco (raggio vero) lungo d, INF = nessuno. Il tronco a cui sei appoggiato non conta
func tronco_davanti(x: float, y: float, d: Vector2, L: float) -> float:
	var a := Vector2(x, y); var b := a + d * L; var best := INF
	for cy in range(floori((minf(a.y, b.y) - 10) / CS), floori((maxf(a.y, b.y) + 10) / CS) + 1):
		for cx in range(floori((minf(a.x, b.x) - 10) / CS), floori((maxf(a.x, b.x) + 10) / CS) + 1):
			var t = tree_cells.get(gi(cx, cy))
			if not t: continue
			var k: PackedFloat32Array = t.trunks
			for i in range(0, k.size(), 3):
				var vx := k[i] - x; var vy := k[i + 1] - y; var l := vx * d.x + vy * d.y
				if l < 6 or l > L or l > best: continue
				var o := absf(vx * d.y - vy * d.x)
				if o < k[i + 2]: best = maxf(0.0, l - sqrt(k[i + 2] * k[i + 2] - o * o))
	return best
## pendenza del tiro senza bersaglio: segue il terreno dolce, non i gradini (un muraglione lo ferma)
func _pendenza_tiro(chi: E, a: float) -> float:
	if INT or not _t3d: return 0.0
	var d := Vector2.from_angle(a) * PXM; var q0 := quota(chi.x, chi.y); var q := q0; var n := 0
	for i in range(1, 11):
		var k := quota(chi.x + d.x * i, chi.y + d.y * i)
		if absf(k - q) > .6: break
		q = k; n = i
	return clampf((q - q0) / n, -.5, .5) if n else 0.0

## chi può essere colpito: [chi, tipo, raggio in px, altezza del centro in m]
func bersagli(chi: E) -> Array:
	var L: Array = []
	for f in foes: if f.state != "dead": L.append([f, "foe", RAGGI.foe, 1.1])
	if INT: return L
	for p in peds: if p.state != "dead" and p.state != "ko": L.append([p, "ped", RAGGI.ped, 1.1])
	for c in cc: if c.state != "ko": L.append([c, "cc", RAGGI.cc, 1.1])
	for n in animals: if n.state != "dead": L.append([n, "animale", RAGGI.get(n.type, 6.0), .6])
	if chi != player and not player.in_car: L.append([player, "tu", RAGGI.tu, 1.1])
	return L.filter(func(b) -> bool: return not lv_clash(b[0], chi))
func _alto(b: Array) -> float: return piedi(b[0]) + b[3]
## niente in mezzo tra la canna e il bersaglio
func in_vista(chi: E, b: Array) -> bool:
	var v := Vector2(b[0].x - chi.x, b[0].y - chi.y); var l := v.length()
	if l < 4: return true
	var z0 := piedi(chi) + CANNA; var pend := (_alto(b) - z0) / (l / PXM)
	return absf(pend) < 1.2 and vola(chi, chi.x, chi.y, z0, v.angle(), pend, l).cosa == ""
## il primo bersaglio lungo la direzione a (con l'errore già dentro), o null
func _primo(chi: E, a: float, L: float, B: Array, viste: Dictionary) -> Variant:
	var d := Vector2.from_angle(a); var best = null; var bd := L
	for i in B.size():
		var b: Array = B[i]; var v := Vector2(b[0].x - chi.x, b[0].y - chi.y); var l := v.dot(d)
		if l <= 0 or l > bd or absf(v.cross(d)) > b[2]: continue
		if not viste.has(i): viste[i] = in_vista(chi, b)
		if viste[i]: bd = l; best = b
	return best
## il più vicino davanti entro il cono, che si veda davvero (tocco veloce, e mira di chi è guidato dal gioco)
func mira_auto(chi: E, a: float, cono := AVANTI) -> Variant:
	var d := Vector2.from_angle(a); var C: Array = []; var L: float = WEAPONS[chi.weapon].range
	for b in bersagli(chi):
		var v := Vector2(b[0].x - chi.x, b[0].y - chi.y); var l := v.length()
		if l < L and l > 1 and absf(v.angle_to(d)) < cono + atan(b[2] / l): C.append([l, b])
	C.sort_custom(func(p, q) -> bool: return p[0] < q[0])
	for c in C: if in_vista(chi, c[1]): return c[1]
	return null
## errore del tiro (rad): da fermi da mezzo secondo è quello dell'arma, camminando il triplo
func errore(chi: E) -> float:
	return WEAPONS[chi.weapon].fuoco.cono * lerpf(3.0, 1.0, clampf(float(chi.x_.get("ferma", 0.0)) / .5, 0, 1)) * (1.0 + (1.5 * alc_lvl() if chi == player else 0.0))
## un tiro nella direzione a: niente munizioni, niente suoni. Ogni pallino si ferma sul primo bersaglio o ostacolo.
## → {punti = [{x, y, z, cosa}], presi = [[bersaglio, danno]]}
func tira(chi: E, a: float) -> Dictionary:
	var W: Dictionary = WEAPONS[chi.weapon]; var F: Dictionary = W.fuoco; var L: float = W.range; var B := bersagli(chi); var viste := {}
	var z0 := piedi(chi) + CANNA; var pend := _pendenza_tiro(chi, a); var e := errore(chi); var a0 := a + randfn(0, e * .5); var punti: Array = []; var presi: Array = []
	for i in int(F.pallini):
		var ai: float = a0 + (randfn(0, F.rosa * .5) if F.rosa else 0.0); var d := Vector2.from_angle(ai); var b: Variant = _primo(chi, ai, L, B, viste)
		if b != null:
			var l := Vector2(b[0].x - chi.x, b[0].y - chi.y).length(); var danno: float = W.dmg / float(F.pallini) * lerpf(1.0, .6, l / L); var gia := false
			for q in presi: if is_same(q[0][0], b[0]): q[1] += danno; gia = true
			if not gia: presi.append([b, danno])
			punti.append({x = b[0].x, y = b[0].y, z = _alto(b), cosa = b[1]})
		elif punti.size() < 4:  # ponytail: per la rosa bastano quattro segni, gli altri pallini mancati non si seguono
			var v := vola(chi, chi.x, chi.y, z0, ai, pend, L); punti.append({x = chi.x + d.x * v.d, y = chi.y + d.y * v.d, z = z0 + pend * v.d / PXM, cosa = v.cosa})
	return {punti = punti, presi = presi}
## spara davvero: munizioni, tempo tra un colpo e l'altro, danni, suono, gente che scappa. {} se non è partito niente
func spara(chi: E, a: float) -> Dictionary:
	if not fuoco(chi) or chi.atk_cd > 0 or chi.x_.get("ric", 0.0) > 0: return {}
	var W: Dictionary = WEAPONS[chi.weapon]
	if carico(chi) <= 0:
		if not ricarica(chi) and chi == player: sfx("scatto"); banner("Scarico", "Non hai più %s" % ITEMS[W.fuoco.mun].n.to_lower(), 1300)
		return {}
	metti_carico(chi, W.k, carico(chi) - 1); chi.atk_cd = W.cd; chi.atk = .001; chi.a = a
	var R := tira(chi, a)
	spari.append({t = time, chi = chi, x = chi.x, y = chi.y, z = piedi(chi) + CANNA, a = a, k = W.k, punti = R.punti})
	for p in R.presi: colpito(chi, p[0][0], p[0][1], p[1], W)
	sfx("sparo_" + W.k); sparo_sentito(chi, R)
	if chi == player: scossa(.5 if W.k == "doppietta" else .3); mira_dopo = {t = time + 1.5, a = a, mirato = mira != null or (mira_dopo.mirato and time < mira_dopo.t)}
	if carico(chi) <= 0: ricarica(chi)
	return R
func colpito(chi: E, o, tipo: String, danno: float, W: Dictionary) -> void:
	var W2 := W.duplicate(); W2.dmg = danno; var d := Vector2(o.x - chi.x, o.y - chi.y).normalized()
	match tipo:
		"foe": colpisci_foe(o, danno); if o.state == "idle": o.state = "chase"
		"ped" when chi == player: hit_ped(o, W2)
		"cc" when chi == player: _cc_colpito(o, W2)
		"animale": hit_animals(func(q) -> bool: return is_same(q, o), danno)
		"tu": o.hp -= danno; o.last_hurt = time; sfx("hurt"); flash_hurt()
		_:
			o.hp -= danno; o.hurt = .25; if o.hp <= 0: o.state = "dead"; o.t = 40.0
	if tipo in ["foe", "ped", "cc"] and (o.state == "dead" or o.state == "ko"): o.a = d.angle() + PI  # cade all'indietro, dalla parte del colpo
## lo sentono tutti: la gente scappa, gli animali pure; in paese (gente o case vicine) si muovono i carabinieri
func sparo_sentito(chi: E, _R: Dictionary) -> void:
	if INT: return
	var gente := false
	for p in peds:
		if p.state in ["dead", "ko", "rissa"] or Vector2(p.x - chi.x, p.y - chi.y).length() > SPARO_R: continue
		gente = true; scare(p, chi.x, chi.y); p.t = 5 + randf() * 3
	for n in animals:
		if n.state != "dead" and n.state != "charge" and Vector2(n.x - chi.x, n.y - chi.y).length() < SPARO_R: n.state = "flee"; n.t = 3.5
	for f in foes: if f.state == "idle" and Vector2(f.x - chi.x, f.y - chi.y).length() < SPARO_R: f.state = "chase"
	if chi != player or not (gente or in_paese(chi.x, chi.y)) or foes.any(func(f) -> bool: return f.state == "chase"): return  # chi si difende dagli scagnozzi no
	if time - _sparo_t > 4: _sparo_t = time; crime(2 if wanted == 0 else 1)
func in_paese(x: float, y: float) -> bool:
	for k in 8:
		var v := Vector2.from_angle(k * PI / 4) * 250
		if solid_at(x + v.x, y + v.y) or solid_at(x + v.x * .5, y + v.y * .5): return true
	return false

# ------------------------------------------------------------------ ricarica
func ricarica(chi: E) -> bool:
	if not fuoco(chi) or chi.x_.get("ric", 0.0) > 0 or scorta(chi) <= 0 or carico(chi) >= int(WEAPONS[chi.weapon].fuoco.cap): return false
	chi.x_.ric = WEAPONS[chi.weapon].fuoco.ric; chi.x_.ric_k = WEAPONS[chi.weapon].k
	if chi == player: sfx("ricarica")
	return true
## a ogni passo per chi ha un'arma da fuoco (il giocatore lo fa osp_tick)
func arma_tick(chi: E, dt: float) -> void:
	var p := Vector2(chi.x, chi.y); var X: Dictionary = chi.x_
	X.ferma = X.get("ferma", 0.0) + dt if p.distance_to(X.get("fermo_a", p)) < 3.0 * dt else 0.0  # 0,3 m/s
	X.fermo_a = p
	if X.get("ric", 0.0) <= 0: return
	if X.ric_k != WEAPONS[chi.weapon].k: X.ric = 0.0; return  # cambiata arma: si ricomincia
	X.ric -= dt
	if X.ric > 0: return
	var F: Dictionary = WEAPONS[chi.weapon].fuoco; var n := mini(int(F.cap) - carico(chi), scorta(chi)); X.ric = 0.0
	metti_carico(chi, X.ric_k, carico(chi) + n); chi.inv[F.mun] = scorta(chi) - n
	if chi.inv[F.mun] <= 0: chi.inv.erase(F.mun)

# ------------------------------------------------------------------ il giocatore
func _pronto_a_sparare() -> bool:
	return started and not paused and not dlg_open and not call_open and not player.in_car and not player.salto and player.pausa <= 0 and not ed_on and fuoco(player)
## nei locali pubblici no: resta un posto tranquillo
func _qui_no() -> bool:
	if INT and not foes.any(func(f) -> bool: return f.state != "dead"): banner("Qui dentro no", "", 1100); return true
	return false
func attack() -> void:
	if not fuoco(player): super(); return
	if _presa > .15 and not _divincolato and not INT: divincolati(); return
	if not _pronto_a_sparare() or player.atk_cd > 0 or _qui_no(): return
	var b: Variant = mira_auto(player, player.a); spara(player, atan2(b[0].y - player.y, b[0].x - player.x) if b != null else player.a)
func arriva(o) -> bool: return in_vista(player, [o, "", 7.0, 1.0])
## 0.15.1: nelle viste Media e Inclinata la camera sta alle spalle e il pollice lavora a spostamento; Dall'alto e nei locali come prima
func mira_rel() -> bool: return _t3d and INT == null and c3d != null and c3d.attiva and c3d.vista_i >= 1
func _mira_inizia() -> void:
	if time < mira_dopo.t and mira_dopo.mirato: player.a = mira_dopo.a
	mira = {a = player.a, annulla = false, rel = true}; _premuto = -1.0
func mira_premi() -> void: _premuto = 0.0; _mx = 0.0; _mt = Time.get_ticks_msec()
## dx in px: veloce gira di più (il bordo dello schermo è vicino), vicino a un bersaglio un po' meno
func mira_gira(dx: float) -> void:
	var ora := Time.get_ticks_msec(); var vel := absf(dx) * 1000.0 / maxf(ora - _mt, 4.0); _mt = ora
	var k: float = .0055 * MIRA_SENS[clampi(int(ls_get("furo_mira", 1)), 0, 2)] * clampf(.6 + vel / 500.0, .6, 2.2)
	if mira_auto(player, mira.a, .05) != null: k *= .55
	mira.a = wrapf(mira.a + dx * k, -PI, PI); player.a = mira.a
## il pollice trascinato da SPARA: v in px dello schermo dal punto del tocco; via = è sulla ✕ (lasciando lì non si spara)
func mira_trascina(v: Vector2, via := false) -> void:
	if not _pronto_a_sparare(): mira = null; return
	if mira_rel():
		var dx := v.x - _mx; _mx = v.x
		if mira == null:
			if v.length() < 10: return
			_mira_inizia(); _mt = Time.get_ticks_msec(); return
		mira.annulla = via
		if not via: mira_gira(dx)
		return
	if via:
		if mira: mira.annulla = true
		return
	if v.length() < 18:
		if mira: mira.annulla = true
		return
	if _t3d and not INT or (INT and c3d and c3d.attiva): v.y /= cos(deg_to_rad(c3d.incl))  # la linea segue il dito anche con la camera inclinata
	player.a = giro_comandi(v.x, v.y).angle(); mira = {a = player.a, annulla = false}
## si lascia: se non si è mai trascinato è il tocco veloce
func mira_lascia() -> void:
	var m = mira; mira = null; _premuto = -1.0
	if m == null:
		if time < mira_dopo.t and mira_dopo.mirato: player.a = mira_dopo.a
		attack()
	elif not m.annulla and _pronto_a_sparare() and not _qui_no():
		mira_dopo.mirato = true; spara(player, m.a); mira_dopo = {t = time + 1.5, a = m.a, mirato = true}
func step_foot(dt: float) -> void:
	if mira == null or mira.annulla: super(dt); return
	super(dt * .45); player.a = mira.a
func osp_tick(dt: float) -> void:
	super(dt); arma_tick(player, dt); player.x_.mira = mira != null and not mira.annulla
	if mira and not _pronto_a_sparare(): mira = null
	if _premuto >= 0 and mira == null and mira_rel() and _pronto_a_sparare():  # tenuto premuto senza muovere il pollice: si mira lo stesso
		_premuto += dt; if _premuto > .22: _mira_inizia()
	if mira == null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if DisplayServer.is_touchscreen_available() or prove.has("prova"): return
	# PC: tasto destro del mouse = mira, sinistro = spara
	var su := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and _pronto_a_sparare() and mira_rel():  # 0.15.1: il movimento orizzontale gira
		if mira == null: _mira_inizia(); mira.mouse = true; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if su and not _clic and not _qui_no(): spara(player, mira.a)
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and _pronto_a_sparare():
		var p := _sotto_il_mouse(); var v := p - Vector2(player.x, player.y)
		if v.length() > 5: player.a = v.angle(); mira = {a = player.a, annulla = false, mouse = true}
		if su and not _clic and mira != null and not _qui_no(): spara(player, player.a)
	elif mira and mira.has("mouse"): mira = null
	_clic = su
func _input(e: InputEvent) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: return
	if mira == null or paused: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif e is InputEventMouseMotion and mira.has("mouse"): mira_gira(e.screen_relative.x * .6)
func _sotto_il_mouse() -> Vector2:
	var vp := get_viewport(); var m: Vector2 = vp.get_mouse_position()
	if c3d and c3d.attiva: return c3d.da_schermo(m, vp.get_visible_rect().size)
	return vp.get_canvas_transform().affine_inverse() * m
func tasto(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and started and not dlg_open and not paused:
		if e.physical_keycode == KEY_X or (e.physical_keycode == KEY_R and not ACT): ricarica(player)
	super(e)
func set_weapon(i: int) -> bool:
	if i == player.weapon: return true
	var ok := super(i); if ok: mira = null; player.x_.ric = 0.0; if fuoco(player) and carico(player) <= 0: ricarica(player)
	return ok
func game_over(t: String) -> void: mira = null; super(t)
func enter_interior(I: Dictionary, out_pos: Dictionary) -> void: mira = null; super(I, out_pos)
func weapon_label() -> String: return super() + (" %d/%d" % [carico(player), scorta(player)] if fuoco(player) else "")

# ------------------------------------------------------------------ pulsanti
func btn_visibile(n: String) -> bool:
	if n == "ric": return super("atk") and fuoco(player) and carico(player) < int(WEAPONS[player.weapon].fuoco.cap) and scorta(player) > 0
	return super(n)
func btn_testo(n: String) -> Array:
	if n == "ric": return ["…" if player.x_.get("ric", 0.0) > 0 else "RICARICA", "", ""]
	if n == "atk" and fuoco(player): return ["ANNULLA" if mira and mira.annulla else "SPARA", "", ""]
	if n == "wpn" and fuoco(player): return [WEAPONS[player.weapon].ic, "", "", "%d · %d" % [carico(player), scorta(player)]]
	return super(n)
func premi(n: String) -> void:
	if n == "ric": ricarica(player)
	else: super(n)

# ------------------------------------------------------------------ munizioni nello zaino, nei salvataggi e nel sequestro
func add_item(k: String, n := 1) -> void:
	var i := arma_i(k); var nuova: bool = i > 0 and not has_item(k); super(k, n)
	if nuova and WEAPONS[i].has("fuoco"): metti_carico(player, k, WEAPONS[i].fuoco.cap)  # un'arma presa è carica
func salva_extra(d: Dictionary) -> void: super(d); d.carico = (player.x_.get("carico", {}) as Dictionary).duplicate()
func tel_carica(s: Dictionary) -> void:
	super(s); var c = s.get("carico"); player.x_.carico = {}; player.x_.ric = 0.0; mira = null; mira_dopo.t = -9.0; spari.clear(); armeria_open = false
	if c is Dictionary: for k in c: metti_carico(player, k, int(c[k]))
	elif s.get("inv") is Dictionary and s.inv.has("revolver"):  # salvataggio di prima della 0.15: il revolver non contava i colpi
		metti_carico(player, "revolver", 6); s.inv.colpi = int(s.inv.get("colpi", 0)) + 12
func after_respawn(t: String) -> void:
	super(t); if t != "ARRESTATO": return
	for W in WEAPONS: if W.has("fuoco"): player.inv.erase(W.fuoco.mun); (player.x_.get("carico", {}) as Dictionary).erase(W.k)
	write_save()

# ------------------------------------------------------------------ armeria di piazza Garibaldi
const ARMERIA := [["catena", 1, 60], ["spranga", 1, 45], ["mazza", 1, 50], ["doppietta", 1, 380], ["cartucce", 10, 15], ["colpi", 12, 20]]
func use_service(s) -> void:
	if not s.get("armeria"): super(s); return
	bag_apri(); armeria_open = bag_open
func bag_close() -> void: armeria_open = false; super()
func compra_arma(i: int) -> void:
	var v: Array = ARMERIA[i]; var k: String = v[0]; var n: String = ITEMS[k].n
	if arma_i(k) and has_item(k): banner("Ce l'hai già", n, 1300); sfx("hurt"); return
	if player.money < v[2]: banner("Non bastano i soldi", "%s: %d €" % [n, v[2]], 1500); sfx("hurt"); return
	give_money(-v[2], n); add_item(k, v[1]); sfx("pick"); write_save()

# ------------------------------------------------------------------ disegni (ruota, zaino, pulsante) e 2D
const DISEGNATE := ["leppa", "resolza", "revolver", "doppietta", "catena", "spranga", "mazza", "colpi", "cartucce", "g_pistola", "g_mitra", "g_rosa", "g_preciso", "g_gavettoni"]
func paint_knife(c: Ctx, kind: String) -> void:
	if kind == "leppa" or kind == "resolza": super(c, kind); return
	var O := "rgba(25,18,12,.9)"; c.join("round"); c.stroke_style = O; c.line_width = .5
	var P := func(col: String, pts: Array) -> void:
		c.fill_style = col; c.begin_path(); c.move_to(pts[0], pts[1])
		for i in range(2, pts.size(), 2): c.line_to(pts[i], pts[i + 1])
		c.close_path(); c.fill(); c.stroke()
	match kind:
		"revolver":
			P.call("#6b4326", [-7, -1, -4, -1, -3.4, 4.6, -6.6, 5.6]); P.call("#9aa0a8", [-5, -2, 8.5, -2, 8.5, -.2, -5, .6]); P.call("#c9ccd2", [-2.6, -2.4, 1.6, -2.4, 1.6, 1.6, -2.6, 1.6])
			c.begin_path(); c.arc(-2.4, 2.4, 1.3, 0, PI); c.stroke()
		"doppietta": P.call("#6b4326", [-11, -.6, -3, -1.2, -3, 1, -6, 1.2, -11, 3.2]); P.call("#5d646c", [-3, -1.4, 11, -1.4, 11, 0, -3, 0]); P.call("#8d6a3e", [-1, 0, 5, 0, 4.4, 1, -1, 1.1]); P.call("#3a3f46", [-3, -.7, 11, -.7, 11, -.5, -3, -.5])
		"catena":
			c.line_width = 1.0
			for i in 7:
				c.stroke_style = "#2a2f36"; c.begin_path(); c.ellipse(-9 + i * 3, sin(i * 1.1) * 1.6, 2.1, 1.2, 0, 0, PI2); c.stroke(); c.stroke_style = "#c9ccd2"; c.line_width = .6; c.stroke(); c.line_width = 1.0
		"spranga": P.call("#8b929b", [-10, -.9, 9, -.9, 11, -3, 12, -2.2, 10, .9, -10, .9])
		"mazza": P.call("#c79a5b", [-10, -.7, -2, -.9, 6, -2, 10.4, -2, 11.2, 0, 10.4, 2, 6, 2, -2, .9, -10, .7]); P.call("#2f2a26", [-10, -.8, -5, -.8, -5, .8, -10, .8])
		"cartucce": for i in 3: P.call("#b3372a", [-6 + i * 4.4, -4, -3 + i * 4.4, -4, -3 + i * 4.4, 3, -6 + i * 4.4, 3]); P.call("#d9b26a", [-6 + i * 4.4, 1.6, -3 + i * 4.4, 1.6, -3 + i * 4.4, 4, -6 + i * 4.4, 4])
		"colpi": for i in 3: P.call("#d9b26a", [-5.6 + i * 4.2, -1, -3.2 + i * 4.2, -1, -3.2 + i * 4.2, 4, -5.6 + i * 4.2, 4]); P.call("#8b6a52", [-5.6 + i * 4.2, -1, -4.4 + i * 4.2, -4, -3.2 + i * 4.2, -1])
## col 2D acceso la linea di mira e il lampo si dipingono qui (il 3D ha Armi3D)
func draw_animals(x: Ctx) -> void:
	if c3d and c3d.attiva: return  # 0.15.0: in 3D ci pensano Animali3D e Armi3D
	super(x)
	if mira and not mira.annulla:
		var M := mira_punto(); x.stroke_style = "rgba(255,90,60,.75)"; x.line_width = 1.2; x.begin_path(); x.move_to(player.x, player.y); x.line_to(M.x, M.y); x.stroke()
		x.fill_style = "rgba(255,90,60,.35)"; x.circle(M.x, M.y, maxf(3, M.r))
	while spari.size() and time - spari[0].t > .12: spari.pop_front()
	for s in spari:
		x.stroke_style = "rgba(255,225,150,.8)"; x.line_width = .8
		for p in s.punti: x.begin_path(); x.move_to(s.x, s.y); x.line_to(p.x, p.y); x.stroke()
		x.fill_style = "#ffe9a8"; x.circle(s.x + cos(s.a) * 12, s.y + sin(s.a) * 12, 4)
## dove arriva la linea di mira del giocatore: {x, y, z, r = errore in px, preso}
func mira_punto() -> Dictionary:
	var W: Dictionary = WEAPONS[player.weapon]; var a: float = mira.a; var d := Vector2.from_angle(a); var b: Variant = _primo(player, a, W.range, bersagli(player), {})
	var z0 := piedi(player) + CANNA; var pend := _pendenza_tiro(player, a); var l: float
	if b != null: l = Vector2(b[0].x - player.x, b[0].y - player.y).length()
	else: l = vola(player, player.x, player.y, z0, a, pend, W.range).d
	return {x = player.x + d.x * l, y = player.y + d.y * l, z = _alto(b) if b != null else z0 + pend * l / PXM, r = l * (errore(player) + W.fuoco.rosa), preso = b != null}
func sfx(k: String) -> void:
	match k:
		"sparo_revolver": noise(.22, .6, 1500); tone(150, .16, "square", .28, 50); noise(.5, .2, 420)
		"sparo_doppietta": noise(.34, .75, 900); tone(95, .3, "square", .35, 34); noise(.8, .28, 300)
		"ricarica": tone(620, .05, "square", .08); noise(.06, .2, 3200)
		"scatto": tone(1900, .03, "square", .07)
		_: super(k)
