extends "res://scripts/g/gy_armi.gd"
## 0.15.0, caccia: i cacciatori (inventati) nei bar, la battuta in montagna, la paga. Solo con la città 3D, come salto e terrazze.
## Durante la battuta `caccia` non è null: write_save non scrive (nel salvataggio resti al bar, con le tue cose), game_over e menu passano
## da caccia_annulla. Gli animali della battuta stanno in `animals` come gli altri, ma li muove _selvatico (stato "corsa").

const ZONA := Vector2(36100, 34300) * 10.0
const POSTO_R := 700.0                      # px: oltre, il capocaccia ti richiama
const PAGA := {hare = 11, partridge = 7, boar = 32}  # 0.15.1: con 12, 8 e 40 € una buona battuta passava i 200
const PREMIO := 30                          # se non hai sprecato colpi
const DURA := 240.0
const AL_GIORNO := 3                        # battute per giorno vero del telefono
const CORSA := 90.0                        # % del joystick: oltre, ti sentono (uguale su prato e macchia)
## 0.15.1: un passaggio = {t, k = tipo, j = posta, j2 = verso quale posta esce, avv}. I tipi, con quante bestie:
const TIPI := {hare = ["hare", 1], hare2 = ["hare", 2], partridge = ["partridge", 3], boar = ["boar", 1], boar2 = ["boar", 2], scrofa = ["boar", 1]}
const SACCO := ["hare", "hare", "hare", "hare", "hare2", "hare2", "partridge", "partridge", "partridge", "partridge", "boar", "boar", "boar", "?"]
const ORDINALI := ["prima", "seconda", "terza"]
const PASSO := {hare = 185.0, boar = 125.0, partridge = 150.0}  # px/s
const PREDE := {hare = ["lepre", "lepri"], partridge = ["pernice", "pernici"], boar = ["cinghiale", "cinghiali"]}
var CACCIATORI: Array = [  # var: look_key scrive nel look
	{k = "bobore", n = "Tziu Bobore", look = {sex = "m", skin = 1, hairHex = "#b9b2a6", hs = "corti", beard = true, top = "giubbotto", shirtHex = "#4b5334", pantsHex = "#4a3c2a", cap = "coppola", capHex = "#3b3226", h = .97}},
	{k = "mialinu", n = "Mialinu", look = {sex = "m", skin = 2, hairHex = "#2a1c13", hs = "corti", beard = true, top = "giubbotto", shirtHex = "#6a5433", pantsHex = "#3f4630", cap = "visiera", capHex = "#4b5334"}},
	{k = "totoni", n = "Totoni", look = {sex = "m", skin = 1, hairHex = "#5a3a22", hs = "rasato", top = "camicia", shirtHex = "#7a3b2a", pantsHex = "#4a4a3a", cap = "coppola", capHex = "#5a4a34", width = 1.08}}]

var caccia = null              # la battuta in corso (vedi caccia_arriva)
var caccia_st := {giorno = "", n = 0}  # nel salvataggio
var compagni: Array[E] = []
var _gruppo := {}              # nel bar: {I, n = [npc], x, y, invito}
var _chi_spara = null

func _init() -> void:
	for c in CACCIATORI: SPEAKERS[c.k] = {n = c.n, c = "#b8c48a"}
func oggi() -> String: return Time.get_date_string_from_system()

# ------------------------------------------------------------------ al bar
## la sera e la mattina presto, in un bar su tre (ogni giorno diversi)
func caccia_ora() -> bool: var h: int = Time.get_datetime_dict_from_system().hour; return h >= 18 or h < 8
func bar_di_cacciatori(I: Dictionary) -> bool:
	return I.get("kind", "") in ["bar", "centrale", "cardinale"] and not I.get("garage", false) and absi(hash(String(I.name) + oggi())) % 3 == 0
func enter_interior(I: Dictionary, out_pos: Dictionary) -> void:
	_gruppo_via(); super(I, out_pos)
	if _t3d and caccia == null and caccia_ora() and bar_di_cacciatori(I): gruppo_metti(I)
func exit_interior() -> void:
	super(); if INT == null: _gruppo_via()
func _gruppo_via() -> void:
	if _gruppo.is_empty(): return
	for n in _gruppo.n:
		for i in range(_gruppo.I.npcs.size() - 1, -1, -1): if is_same(_gruppo.I.npcs[i], n): _gruppo.I.npcs.remove_at(i)
	_gruppo = {}
## tre in piedi a parlare, dove c'è posto e si arriva a piedi, lontano da porta e servizi
func gruppo_metti(I: Dictionary) -> bool:
	var R := gen_reach(I); var best := Vector2.ZERO; var bd := INF
	for c: int in R.q:
		var p := Vector2((c % int(R.nx)) * R.g + R.g / 2.0, (c / int(R.nx)) * R.g + R.g / 2.0); var d := p.distance_to(Vector2(I.spawn[0], I.spawn[1]))
		if d < 34 or d > bd or p.y > I.h - 30: continue
		var ok: bool = not I.svc.any(func(s) -> bool: return p.distance_to(Vector2(s.x, s.y)) < 30)
		for j in 3:
			var q := p + Vector2.from_angle(j * TAU / 3 - PI / 2) * 11
			ok = ok and int_free_on(I, q.x, q.y, 6) and not I.npcs.any(func(n) -> bool: return q.distance_to(Vector2(n.x, n.y)) < 15)
		if ok: bd = d; best = p
	if bd == INF: return false
	var L: Array = []
	for j in 3:
		var q := best + Vector2.from_angle(j * TAU / 3 - PI / 2) * 11
		L.append({x = q.x, y = q.y, a = (best - q).angle(), look = CACCIATORI[j].look, walk = 0.0, cacciatore = 1}); I.npcs.append(L[j])
	_gruppo = {I = I, n = L, x = best.x, y = best.y, invito = false}; return true
func osp_act() -> bool:
	if _gruppo.size() and INT and is_same(_gruppo.I, INT) and not dlg_open and Vector2(player.x - _gruppo.x, player.y - _gruppo.y).length() < 30:
		if _gruppo.invito: set_act("VADO A CACCIA", caccia_parti)
		else: set_act("PARLA", caccia_invito)
		return true
	return super()
func caccia_oggi() -> int: return int(caccia_st.get("o", 1)) if caccia_st.giorno == oggi() else 0
func caccia_invito() -> void:
	if caccia_oggi() >= AL_GIORNO: say([["bobore", "Per oggi basta così, le bestie devono respirare. Ci vediamo domani, {nome}."]]); return
	if SIDE or QST or wanted > 0: say([["bobore", "Domani si va in montagna, ma tu hai già da fare. Finisci, poi se ne parla."]]); return
	say([["bobore", "Domani si va in montagna. Vieni?"], ["mialinu", "Partenza prima dell'alba. " + ("La doppietta ce l'hai, portala." if has_item("doppietta") else "La doppietta te la prestiamo noi, cartucce comprese.")],
		["totoni", "Se ci stai dillo adesso, se no buonanotte."]], func() -> void: _gruppo.invito = true)

# ------------------------------------------------------------------ andata e ritorno
func owned(i: int) -> bool: return super(i) or (caccia != null and WEAPONS[i].k == "doppietta")
func caccia_parti() -> void:
	if caccia != null or fade_txt != "": return
	write_save(); fade_txt = "Prima dell'alba…"; paused = true; sfx("door")
	await get_tree().create_timer(.4).timeout
	caccia_arriva(); paused = true
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 9000:  # dietro il nero: città, terreno e animali pronti
		await get_tree().process_frame
		if caccia == null: break
		var an: bool = not c3d or c3d.animali.prepara(["hare", "partridge", "boar", "dog"])
		if an and Time.get_ticks_msec() - t0 > 1600 and (not c3d or c3d.blocchi_pronti()): break
	fade_txt = ""; paused = false
	if caccia == null: return
	say([["bobore", "Le poste sono tre, segnate per terra: scegli tu dove stare. Quando grido \"Alla seconda!\" vuol dire che passano di lì: hai dieci secondi, ma senza correre."], ["bobore", "Si spara davanti a te, mai verso di noi. Vai, che fa giorno."]], func() -> void: if caccia: caccia.fase = "vai"; caccia.t = 0.0)
## una radura col bosco da una parte, attorno a ZONA: [punto, direzione da cui arrivano gli animali]. Serve spazio aperto per 25 m (se no
## dall'alto si vedono solo chiome) e alberi a 35-55 m da cui le bestie escono
func caccia_posto() -> Array:
	var best := ZONA; var bv := -INF; var bn := Vector2.UP
	for k in 420:
		var p := ZONA + Vector2.from_angle(k * 2.4) * sqrt(k) * 130.0
		if solid_at(p.x, p.y) or forest_at(p.x, p.y) or water_at(p.x, p.y) or on_road_at(p.x, p.y): continue
		var chiusi := 0
		for i in 48:
			var q := p + Vector2.from_angle(i * 2.4) * (30 + i * 5); chiusi += int(trunk_hit(q.x, q.y, 34)) + 3 * int(solid_at(q.x, q.y))
			if chiusi > 30 or -chiusi < bv: break
		if -chiusi < bv: continue
		var fm := -1; var fn := Vector2.UP
		for i in 8:
			var d := Vector2.from_angle(i * PI / 4); var f := 0
			for r in [350, 430, 520]: f += int(forest_at(p.x + d.x * r, p.y + d.y * r))
			if solid_at(p.x + d.x * 560, p.y + d.y * 560): f -= 2
			if d.y < -.1: f += 1  # meglio se arrivano dall'alto dello schermo
			if f > fm: fm = f; fn = d
		var v := fm * 2.0 - chiusi - p.distance_to(ZONA) / 2000
		if v > bv: bv = v; best = p; bn = fn
	return [best, bn]
## 0.15.1: tre poste a 35-50 m l'una dall'altra, ognuna col suo varco aperto: [[prima, seconda, terza], direzione]
func caccia_poste() -> Array:
	# gli alberi della montagna si calcolano qui: dal bar quelle celle non sono ancora caricate (prima la radura si sceglieva senza vederli)
	for cy in range(floori((ZONA.y - 3600) / CS), floori((ZONA.y + 3600) / CS) + 1):
		for cx in range(floori((ZONA.x - 3600) / CS), floori((ZONA.x + 3600) / CS) + 1): alberi_ora(cx, cy)
	var P := caccia_posto(); var n: Vector2 = P[1]; var u := n.orthogonal(); var L: Array = [P[0]]
	for s in [-1, 1]:
		var best: Vector2 = P[0] + u * s * 430; var bv := INF
		for k in 90:
			var p: Vector2 = (P[0] as Vector2) + u * s * 430 + Vector2.from_angle(k * 2.4) * sqrt(k) * 11; var l := p.distance_to(P[0])
			if l < 360 or l > 495 or solid_at(p.x, p.y) or forest_at(p.x, p.y) or water_at(p.x, p.y): continue
			var chiusi := 0.0
			for i in 32: var q: Vector2 = p + Vector2.from_angle(i * 2.4) * (25 + i * 5); chiusi += int(trunk_hit(q.x, q.y, 28)) + 3 * int(solid_at(q.x, q.y))
			for r in [90, 170, 260, 350]: var q: Vector2 = p + n * r; chiusi += 2 * int(trunk_hit(q.x, q.y, 30)) + 4 * int(solid_at(q.x, q.y))
			if chiusi + k * .03 < bv: bv = chiusi + k * .03; best = p
		L.append(best)
	return [[L[1], L[0], L[2]], n]
## 12-14 passaggi diversi ogni volta: un momento tranquillo, poi due vicini; ogni tanto due insieme da varchi diversi
func caccia_programma() -> Array:
	var S := SACCO.duplicate(); S.shuffle(); var L: Array = []; var t := 14.0; var calmo := false; var j := randi() % 3; var dopp := 0
	if S[0] == "boar": S.reverse()
	while L.size() < 14 and t < 226:
		for z in 2:
			if z == 1 and (dopp >= 2 or L.size() < 2 or L.size() > 12 or randf() > .22): break
			var k: String = S[L.size()]; j = (j + 1 + randi() % 2) % 3
			if k == "?": k = "scrofa" if randf() < .5 else "boar2"
			L.append({t = t + z * 1.5, k = k, j = j, j2 = clampi(j + (1 if randf() < .5 else -1), 0, 2) if randf() < .4 else j, avv = false}); dopp += z
		t += randf_range(22.5, 25) if calmo else randf_range(11, 13); calmo = not calmo
	return L
func posta_vicina(p: Vector2) -> int:
	var b := 0
	for i in 3: if p.distance_to(caccia.poste[i]) < p.distance_to(caccia.poste[b]): b = i
	return b
## la macchia: fitta ai bordi e tra una posta e l'altra, aperta nei varchi; massi e tronchi caduti fermano colpi e passi
func _macchia(po: Array, n: Vector2, sent: PackedVector2Array) -> Array:
	var R := RandomNumberGenerator.new(); R.seed = 1510; var u := n.orthogonal(); var c: Vector2 = po[1]; var L: Array = []; var conta := {}
	var MAX := {lentisco = 112, corbezzolo = 42, cisto = 70, felce = 80, erba = 220, masso = 26, tronco = 7}; var no := FastNoiseLite.new(); no.seed = 3; no.frequency = .009
	var px: Array = []
	for i in 420:  # a cespi: attorno a ogni punto altri sei, così si leggono le macchie e i varchi
		var o := Vector2(R.randf_range(-760, 760), R.randf_range(-260, 520)); px.append(o)
		for z in 6: px.append(o + Vector2.from_angle(R.randf() * TAU) * R.randf_range(13, 46))
	for q: Vector2 in px:
		var p := c + u * q.x + n * q.y; var lat := INF; var vic := INF
		for a: Vector2 in po: lat = minf(lat, absf((p - a).dot(u))); vic = minf(vic, p.distance_to(a))
		if solid_at(p.x, p.y) or water_at(p.x, p.y) or on_road_at(p.x, p.y) or trunk_hit(p.x, p.y, 9): continue
		var via := INF
		for i in range(0, sent.size(), 2): via = minf(via, p.distance_to(sent[i]))
		if via < 19: continue
		var varco := 70.0 + maxf(q.y, 0) * .05; var fitto := smoothstep(varco, varco + 60, lat) * smoothstep(-.12, .12, no.get_noise_2d(p.x, p.y) + .06) * (1.0 if q.y > -60 else .45) * smoothstep(60.0, 110.0, vic)
		var k := ""; var r := R.randf()
		if R.randf() < fitto * .95:
			k = "masso" if r < .07 else ("tronco" if r < .09 else ("corbezzolo" if r < .26 and fitto > .7 else ("lentisco" if r < .55 else ("cisto" if r < .74 else ("felce" if forest_at(p.x, p.y) or r > .9 else "erba")))))
		elif R.randf() < .12: k = "erba"
		if k == "" or conta.get(k, 0) >= MAX[k]: continue
		var s: float = R.randf_range(.8, 1.35) * (1.25 if k == "masso" else 1.0); if k != "erba" and L.any(func(m) -> bool: return m.k != "erba" and absf(m.x - p.x) < 8.5 * s and absf(m.y - p.y) < 8.5 * s): continue
		conta[k] = conta.get(k, 0) + 1; L.append({k = k, x = p.x, y = p.y, a = R.randf() * TAU, s = s, h = R.randf_range(.8, 1.3), c = R.randf()})
	# due muretti a secco rotti, tra una posta e l'altra
	for z in 2:
		var m: Vector2 = (po[z] + po[z + 1]) / 2 + n * (150 - z * 40); var d := u.rotated(.35 - z * .8)
		for i in range(-6, 7):
			var p := m + d * i * 19.0
			if R.randf() < .3 or solid_at(p.x, p.y) or trunk_hit(p.x, p.y, 8) or po.any(func(a: Vector2) -> bool: return absf((p - a).dot(u)) < 75): continue
			L.append({k = "muretto", x = p.x, y = p.y, a = d.angle(), s = 1.0, h = R.randf_range(.6, 1.15), c = R.randf()})
	return L
## massi e tronchi caduti come cerchi: [x, y, raggio]
func _intoppi(L: Array) -> Array:
	var O: Array = []
	for m in L:
		if m.k == "masso": O.append([m.x, m.y, 8.5 * m.s])
		elif m.k == "tronco": for i in range(-2, 3): O.append([m.x + cos(m.a) * i * 10 * m.s, m.y + sin(m.a) * i * 10 * m.s, 4.5 * m.s])
		elif m.k == "muretto": O.append([m.x, m.y, 7.0])
	return O
func trunk_hit(x: float, y: float, r: float) -> bool:
	if super(x, y, r): return true
	if caccia != null: for o in caccia.intoppi: if absf(o[0] - x) < 30 and Vector2(o[0] - x, o[1] - y).length() < o[2] + r: return true
	return false
func tronco_davanti(x: float, y: float, d: Vector2, L: float) -> float:
	var best := super(x, y, d, L)
	if caccia != null:
		for o in caccia.intoppi:
			if o[2] == 7.0: continue  # sopra un muretto il colpo passa
			var l: float = (o[0] - x) * d.x + (o[1] - y) * d.y; var f: float = absf((o[0] - x) * d.y - (o[1] - y) * d.x)
			if l > 6 and l < L and l < best and f < o[2]: best = maxf(0.0, l - sqrt(o[2] * o[2] - f * f))
	return best
## sei nella zona: tutto quello che cambia si rimette a posto in _rimetti_mie
func caccia_arriva() -> void:
	var P := caccia_poste(); var n: Vector2 = P[1]; var u := n.orthogonal(); var posta: Vector2 = P[0][1]
	var torna := {I = INT, out = int_return, x = player.x, y = player.y, a = player.a, weapon = player.weapon, obj = main_obj, miss = MISS.duplicate(),
		inv = player.inv.duplicate(true), carico = (player.x_.get("carico", {}) as Dictionary).duplicate()}
	_gruppo_via(); rissa_fine(); _rimetti_int(); INT = null; player.in_car = null; player.salto = null; player.z = 0.0; animals.clear(); cani.clear(); compagni.clear(); foes.clear()
	caccia = {fase = "parla", t = 0.0, posta = posta, n = n, u = u, torna = torna, presi = {hare = 0, partridge = 0, boar = 0}, loro = 0, sprechi = 0, richiami = 0, rich_t = -9.0,
		prog = caccia_programma(), poste = P[0], acceso = [-9.0, -9.0, -9.0], intoppi = [], macchia = [], sentiero = PackedVector2Array(), via_t = 0.0, prima = caccia_st.n == 0, paga = 0, scan = 0.0, corre = 0.0, px = 0.0, py = 0.0, sec = -1}
	var S: PackedVector2Array = caccia.sentiero
	for j in 2:
		var a: Vector2 = P[0][j]; var b: Vector2 = P[0][j + 1]; var m := int(a.distance_to(b) / 10)
		for i in m + int(j == 1): var w := float(i) / m; S.append(a.lerp(b, w) + n * (-45.0 * sin(w * PI) + 7.0 * sin(w * 17)) * sin(w * PI))
	caccia.sentiero = S; caccia.macchia = _macchia(P[0], n, S); caccia.intoppi = _intoppi(caccia.macchia)
	var campo := _largo_da(posta - n * 130 + u * 60); player.x = campo.x; player.y = campo.y; cam_x = campo.x; cam_y = campo.y; player.lv = -1; player.br = null; player.hp = 100.0
	var mia := int(torna.inv.get("cartucce", 0)); player.inv.cartucce = maxi(mia, 16)
	if not has_item("doppietta") or carico_k("doppietta") <= 0: metti_carico(player, "doppietta", 2)
	player.weapon = arma_i("doppietta"); player.x_.ric = 0.0; mira = null
	for i in 3:
		var c := E.new(); c.type = "cacciatore"; var q := _largo_da(campo + n * 32 + u * (i - 1) * 22); c.x = q.x; c.y = q.y; c.a = (campo - q).angle(); c.weapon = arma_i("doppietta"); c.inv = {cartucce = 999}; c.look = CACCIATORI[i].look
		c.x_ = {i = i, posta = _largo_da([P[0][0] - u * 400, P[0][2] + u * 400, P[0][2] + u * 760][i] - n * 40)}; c.hp = 1e6; metti_carico(c, "doppietta", 2); compagni.append(c)
	var d := _largo_da(campo + n * 20 + u * 45); var k := make_animal("dog", d.x, d.y); k.state = "caccia"; cani.append(k)
	caccia.px = player.x; caccia.py = player.y; cur_district = district_at(player.x, player.y)
	set_objective("Scegli una posta", {t = "Seconda posta", x = posta.x, y = posta.y})
	if c3d: c3d.azzera_camera()
func carico_k(k: String) -> int: return int((player.x_.get("carico", {}) as Dictionary).get(k, 0))
func _largo_da(p: Vector2) -> Vector2:
	for k in 60:
		var q := p + Vector2.from_angle(k * 2.4) * sqrt(k) * 8
		if not solid_at(q.x, q.y) and not trunk_hit(q.x, q.y, 9) and not water_at(q.x, q.y): return q
	return p
## le tue cose com'erano prima di partire, meno le cartucce tue che hai sparato
func _rimetti_mie() -> void:
	var T: Dictionary = caccia.torna; var mie := int(T.inv.get("cartucce", 0)); var restano := int(player.inv.get("cartucce", 0)); var nuove := player.inv
	player.inv = T.inv
	for k in nuove: if k != "cartucce" and not player.inv.has(k): player.inv[k] = nuove[k]  # quello che è arrivato intanto non si perde
	if mie > 0: player.inv.cartucce = mini(mie, restano)
	if int(player.inv.get("cartucce", 0)) <= 0: player.inv.erase("cartucce")
	var c: Dictionary = T.carico; if has_item("doppietta"): c.doppietta = carico_k("doppietta")
	player.x_.carico = c; player.x_.ric = 0.0; player.weapon = T.weapon; mira = null; main_obj = T.obj; MISS.assign(T.miss)
## via dalla montagna subito, senza paga: torni dov'eri con le tue cose (menu, prove, caricamento)
func caccia_annulla() -> void:
	if caccia == null: return
	_rimetti_mie(); var T: Dictionary = caccia.torna; caccia = null; animals.clear(); cani.clear(); compagni.clear(); spari.clear()
	if T.I: enter_interior(T.I, T.out)
	player.x = T.x; player.y = T.y; player.a = T.a; player.hp = 100.0; cam_x = player.x; cam_y = player.y
	if c3d: c3d.azzera_camera()
## fine della battuta: schermo nero, di nuovo al bar, paga
func caccia_torna(paga: int, testo: String) -> void:
	if caccia == null or caccia.fase == "via": return
	caccia.fase = "via"; dlg_open = false; dlg_queue = []; fade_txt = "Si torna in paese…"; paused = true
	await get_tree().create_timer(.9).timeout
	if caccia: caccia_paga(paga, testo)
	await get_tree().create_timer(.5).timeout
	fade_txt = ""; paused = false
func caccia_paga(paga: int, testo: String) -> void:
	var prima: bool = caccia.prima; caccia_st = {giorno = oggi(), n = int(caccia_st.n) + 1, o = caccia_oggi() + 1}; caccia_annulla()
	if paga > 0: give_money(paga, "Caccia"); sfx("win")
	write_save(); banner("BATTUTA FINITA", testo, 5200)
	if prima: messaggio("bobore", "{nome}, in montagna ti sei fatto vedere. Quando vuoi venire ancora ci trovi al bar, la sera o la mattina presto, oppure dall'app Giochi del telefono." if paga > 0 else "{nome}, la prossima volta con più calma. Ci trovi al bar, la sera o la mattina presto.", [], "caccia_prima")
func write_save() -> bool: return true if caccia != null else super()
func salva_extra(d: Dictionary) -> void: super(d); d.caccia = caccia_st.duplicate()
func tel_carica(s: Dictionary) -> void:
	caccia = null; cani.clear(); compagni.clear(); _gruppo_via(); super(s); var c = s.get("caccia"); caccia_st = {giorno = "", n = 0}
	if c is Dictionary: caccia_st = {giorno = str(c.get("giorno", "")), n = int(c.get("n", 0)), o = int(c.get("o", 1))}
func esci_al_menu() -> void: caccia_annulla(); super()
func game_over(t: String) -> void:
	if caccia == null: super(t); return
	player.hp = 100.0; caccia_torna(0, "Ti hanno riportato al bar. Niente di rotto")
func crime(n := 1) -> void: if caccia == null: super(n)
func in_paese(x: float, y: float) -> bool: return caccia == null and super(x, y)

# ------------------------------------------------------------------ la battuta
func osp_tick(dt: float) -> void:
	super(dt)
	if caccia == null or INT or dt <= 0: return
	var C: Dictionary = caccia; C.t += dt; var me := Vector2(player.x, player.y); var posta: Vector2 = C.posta
	C.corre = lerpf(C.corre, (joy_mag if joy_mag > .15 else 1.0) * 100.0 if me.distance_to(Vector2(C.px, C.py)) > 20 * dt else 0.0, 1 - exp(-4 * dt)); C.px = me.x; C.py = me.y
	for c in compagni: _compagno(c, dt)
	for k in cani: _cane(k, dt)
	posta = C.poste[posta_vicina(me)]; var l := me.distance_to(posta)
	if l > POSTO_R and C.fase in ["vai", "caccia"]:
		if l > POSTO_R * 1.6: me = _largo_da(posta); player.x = me.x; player.y = me.y; cam_x = me.x; cam_y = me.y; C.via_t = 0.0; banner("Tziu Bobore ti riporta alla posta", "Di là non si va, c'è da perdersi", 2600)
		elif C.via_t <= 0: C.via_t = 5.0; banner("Tziu Bobore", "Dove vai? Torna alla posta!", 2200); sfx("tick")
	C.via_t -= dt
	match C.fase:
		"vai":
			if l < 35 or C.t > 45: C.fase = "caccia"; C.t = 0.0; C.sec = -1; banner("Alla posta", "Ascolta la voce. Se corri o spari a vuoto cambiano strada", 3600)
		"caccia": _battuta(C)
func _battuta(C: Dictionary) -> void:
	var s := int(maxf(0, DURA - C.t))
	if s != C.sec:
		C.sec = s; main_obj = "Battuta %d:%02d · %s" % [s / 60, s % 60, conto_txt()]  # l'HUD ridisegna il riquadro una volta al secondo
		obj_render(true)
	var chi: PackedStringArray = []
	for e in C.prog:
		if e.avv or C.t < e.t - 10: continue
		e.avv = true; C.acceso[e.j] = e.t + 7; chi.append("alla " + ORDINALI[e.j]); var p: Vector2 = C.poste[e.j]; MISS.clear(); MISS.append({t = ORDINALI[e.j].capitalize() + " posta", d = "", x = p.x, y = p.y})
	if chi.size(): var tx := " e ".join(chi) + "!"; banner(tx.left(1).to_upper() + tx.substr(1), "Tziu Bobore", 1900); sfx("bau")
	if C.prog.size() and C.t >= C.prog[0].t:
		var g := {}
		for a in animals: if a.state != "dead" and a.x_.has("g"): g[a.x_.g] = true
		if g.size() < 3: ondata(C.prog.pop_front())
		else: C.prog[0].t += 1.0
	if C.corre > CORSA and fmod(C.t, .5) < .02: _devia(420.0)  # corri: ti sentono
	if C.t > DURA or (C.prog.is_empty() and C.t > 200 and not animals.any(func(a) -> bool: return a.state != "dead")): caccia_finita()
func conto_txt() -> String:
	var L: PackedStringArray = []
	for k in ["boar", "hare", "partridge"]: if caccia.presi[k]: L.append("%d %s" % [caccia.presi[k], PREDE[k][int(caccia.presi[k] > 1)]])
	return ", ".join(L) if L.size() else "ancora niente"
func paga_di(C: Dictionary) -> int:
	var n := 0; var q := 0
	for k in PAGA: n += PAGA[k] * C.presi[k]; q += C.presi[k]
	return n + (PREMIO if q and C.sprechi == 0 else 0)
func caccia_finita() -> void:
	var C: Dictionary = caccia; C.fase = "fine"; mira = null; var p := paga_di(C); var t := "%s · %d €" % [conto_txt(), p] if p else "Oggi niente, sarà per la prossima"
	say([["bobore", "Basta così, si scende. " + ("Oggi: %s. Sono %d euro." % [conto_txt(), p] if p else "Oggi non hai preso niente, capita a tutti.")]] + ([["bobore", "E neanche un colpo sprecato: %d euro in più, già contati." % PREMIO]] if p and C.sprechi == 0 else []), caccia_torna.bind(p, t))
## un'ondata: dove nascono e dove vanno (davanti alla posta, mai sui compagni)
func ondata(e: Dictionary) -> void:
	var C: Dictionary = caccia; var n: Vector2 = C.n; var u: Vector2 = C.u; var p: Vector2 = C.poste[e.j]; var t: String = TIPI[e.k][0]; C.g = int(C.get("g", 0)) + 1
	if t == "partridge":
		var q := _largo_da(p + n * 170 + u * randf_range(-80, 80)); sfx("frullo")
		for i in 2 + randi() % 3:
			var a := make_animal(t, q.x + i * 7 - 7, q.y + (i % 2) * 6); a.state = "corsa"; a.moving = true; a.a = (-n).angle() + randf_range(-1.2, 1.2) + (i - 1) * .35; a.x_ = {nata = C.t, dev = 9, g = C.g, p = p}; animals.append(a)
		return
	var la := randf_range(-90, 90); var lato := 1 if randf() < .5 else -1; var fuori: Vector2 = C.poste[e.j2]
	for i in TIPI[e.k][1]:
		var da := _largo_da(p + n * (600 + i * 45) + u * (la + i * 25)); var a := make_animal(t, da.x, da.y); a.state = "corsa"; a.moving = true; a.seed = randf() * 9
		if t == "boar": a.hp = 100.0; a.max_hp = 100.0  # da lontano una canna non basta: ferito carica
		a.x_ = {nata = C.t, dev = 0, g = C.g, p = p, meta = fuori - n * (700 if e.j == e.j2 else 250) + u * (randf_range(40, 100) * lato)}
		if e.k == "scrofa": a.hp = 140.0; a.max_hp = 140.0; a.x_.gr = 1.25
		a.a = (a.x_.meta - da).angle(); animals.append(a)
	sfx("bau")
## corri o spari a vuoto: chi deve ancora passare gira al largo (due volte al massimo)
func _devia(quanto: float) -> void:
	for a in animals:
		if a.state != "corsa" or not a.x_.has("meta") or a.x_.dev >= 2 or a.x_.get("dev_t", -9.0) > caccia.t - 2.5: continue
		var r: float = (a.x_.meta - a.x_.p).dot(caccia.u); a.x_.dev += 1; a.x_.dev_t = caccia.t; a.x_.meta += caccia.u * quanto * (1 if r >= 0 else -1)
func spawn_animals() -> void:
	if caccia != null: return
	super()
	# lepri in giro nei prati, solo col 3D (il 2D non le ha)
	if INT or not _t3d or randf() > .1 or animals.size() >= 14: return
	var p := Vector2(player.x, player.y) + Vector2.from_angle(randf() * TAU) * (450 + randf() * 500)
	if veg_c(p.x, p.y) == 0 and not on_road_at(p.x, p.y) and not solid_at(p.x, p.y) and area_at(p.x, p.y) != 0: animals.append(make_animal("hare", p.x, p.y))
func update_animals(dt: float) -> void:
	if caccia == null: super(dt); return
	# carica e rincorsa del cinghiale ferito restano quelle di sempre; il resto lo muove _selvatico
	var tutti := animals; var v: Array[E] = []
	for a in tutti: if a.state in ["charge", "back", "dead"]: v.append(a)
	animals = v; super(dt); animals = tutti
	for i in range(tutti.size() - 1, -1, -1):
		var a := tutti[i]
		if a.state in ["charge", "back", "dead"]: continue
		a.hurt = maxf(0, a.hurt - dt); a.state = "corsa"; _selvatico(a, dt)
		if Vector2(a.x, a.y).distance_to(a.x_.p) > 760 or (a.x_.has("meta") and Vector2(a.x, a.y).distance_to(a.x_.meta) < 25) or caccia.t - a.x_.nata > 24: tutti.remove_at(i)
func _selvatico(a: E, dt: float) -> void:
	# incastrato tra tronchi e massi: per un po' va di lato
	var X: Dictionary = a.x_; var qui := Vector2(a.x, a.y)
	if qui.distance_to(X.get("qui", Vector2.ZERO)) > 9: X.qui = qui; X.qui_t = caccia.t
	elif caccia.t - X.qui_t > .5: X.qui_t = caccia.t; X.lato_t = caccia.t + .9; X.lato = (1 if randf() < .5 else -1) * randf_range(1.2, 2.4)
	if a.type == "partridge":
		a.z = move_toward(a.z, 2.3, dt * 3.0); a.x += cos(a.a) * PASSO.partridge * dt; a.y += sin(a.a) * PASSO.partridge * dt; return
	var v: Vector2 = a.x_.meta - Vector2(a.x, a.y); var dir := v.angle()
	if a.type == "hare": dir += signf(sin(caccia.t * 4.2 + a.seed)) * .75  # zig-zag
	if X.get("lato_t", -1.0) > caccia.t: dir += X.lato
	_corri(a, dir, PASSO[a.type] * (1.15 if a.x_.dev else 1.0), dt)
## un passo verso dir, girando attorno a tronchi e muri
func _corri(a: E, dir: float, v: float, dt: float) -> bool:
	for g in [0.0, .45, -.45, .9, -.9, 1.5, -1.5, 2.3, -2.3]:
		var s := Vector2.from_angle(dir + g); var q := Vector2(a.x, a.y) + s * maxf(v * dt, 6.0)
		if solid_at(q.x, q.y) or trunk_hit(q.x, q.y, 4) or water_at(q.x, q.y): continue
		a.a = lerp_angle(a.a, dir + g, 1 - exp(-9 * dt)); a.x += s.x * v * dt; a.y += s.y * v * dt; a.walk += v * dt * .25; a.moving = true; return true
	a.moving = false; return false
func _verso(a: E, p: Vector2, v: float, dt: float, basta := 10.0) -> bool:
	var d := p - Vector2(a.x, a.y)
	if d.length() < basta: a.moving = false; return true
	_corri(a, d.angle(), minf(v, d.length() / dt), dt); return false
## il cane: punta la direzione da cui arriva la prossima, poi corre dietro agli animali
func _cane(k: E, dt: float) -> void:
	var C: Dictionary = caccia; var posta: Vector2 = C.poste[C.prog[0].j] if C.prog.size() else C.posta; k.x_.punta = false
	if C.fase == "caccia":
		for a in animals:
			if a.state == "dead" or a.type == "partridge": continue
			if C.t - a.x_.nata < 5 and Vector2(a.x, a.y).distance_to(posta) > 120:
				if fmod(C.t, 1.3) < dt: sfx("bau")
				_verso(k, Vector2(a.x, a.y) + C.n * 70, 150, dt, 30); return
		if C.prog.size() and C.prog[0].t - C.t < 10:
			if _verso(k, posta + C.n * 65 + C.u * 25, 110, dt): k.a = lerp_angle(k.a, (C.n as Vector2).angle(), 1 - exp(-6 * dt)); k.x_.punta = true
			return
	_verso(k, Vector2(compagni[0].x, compagni[0].y) + C.u * 22 if C.fase in ["parla", "fine"] else posta + C.u * 40, 80, dt)
func _compagno(c: E, dt: float) -> void:
	var C: Dictionary = caccia; arma_tick(c, dt); c.atk_cd = maxf(0, c.atk_cd - dt)
	if c.atk > 0: c.atk += dt * 3.4; if c.atk >= 1: c.atk = 0
	if C.fase in ["parla", "fine"]: c.a = lerp_angle(c.a, atan2(player.y - c.y, player.x - c.x), 1 - exp(-5 * dt)); return
	if not _verso(c, c.x_.posta, 75, dt): c.x_.mira = false; return
	c.x_.scan = c.x_.get("scan", randf()) - dt
	if c.x_.get("punta_t", 0.0) > 0: c.x_.punta_t -= dt
	else: c.x_.mira = false; c.a = lerp_angle(c.a, (C.n as Vector2).angle(), 1 - exp(-3 * dt))
	if c.x_.scan > 0 or C.loro >= 3: return
	c.x_.scan = .5
	# sparano solo a quello che ti è già passato o che non puoi prendere, e mai più di tre in tutto
	for a in animals:
		if a.state != "corsa": continue
		var p := Vector2(a.x, a.y); var tuo: bool = p.distance_to(Vector2(player.x, player.y)) < 330 and (p - a.x_.get("p", C.posta)).dot(C.n) > -80
		if tuo or p.distance_to(Vector2(c.x, c.y)) > 240: continue
		c.x_.mira = true; c.x_.punta_t = 1.4; c.a = atan2(a.y - c.y, a.x - c.x)
		if randf() < .4: c.x_.sparato = time; spara(c, c.a)
		return

# ------------------------------------------------------------------ colpi
func bersagli(chi: E) -> Array:
	var L := super(chi)
	return L if caccia == null or chi == player else L.filter(func(b) -> bool: return b[1] == "animale")
## un compagno o il cane davanti alla canna
func amico_davanti(a: float) -> bool:
	var d := Vector2.from_angle(a); var me := Vector2(player.x, player.y); var b: Variant = _primo(player, a, 320, bersagli(player), {}); var lb: float = me.distance_to(Vector2(b[0].x, b[0].y)) if b != null else INF
	for o: E in compagni + cani:
		var v := Vector2(o.x, o.y) - me; var l := v.dot(d); var cane := o.type == "dog"
		if l > 0 and l < (240 if cane else 800) and absf(v.cross(d)) < (8.0 if cane else 14 + l * .06) and not (cane and l > lb): return true
	return false
func spara(chi: E, a: float) -> Dictionary:
	if caccia == null or chi != player or not fuoco(chi):
		_chi_spara = chi; var R := super(chi, a); _chi_spara = null; return R
	if caccia.fase != "caccia": banner("Tziu Bobore", "Aspetta, non si spara adesso", 1500); return {}
	if not amico_davanti(a): return super(chi, a)
	if caccia.t - caccia.rich_t > 3: caccia.richiami += 1; caccia.rich_t = caccia.t; sfx("hurt")
	else: return {}
	if caccia.richiami < 2: banner("Fermo!", "Di là ci siamo noi. Un'altra volta e si torna a casa", 3200); return {}
	caccia.fase = "fine"; mira = null; say([["bobore", "Due volte verso di noi. Basta, per oggi è finita, e niente paga."]], caccia_torna.bind(0, "Mandato a casa: si spara lontano dai compagni")); return {}
func sparo_sentito(chi: E, R: Dictionary) -> void:
	if caccia == null: super(chi, R); return
	if chi == player and not R.presi.any(func(p) -> bool: return p[0][1] == "animale"): caccia.sprechi += 1; _devia(260.0)
func hit_animals(hit: Callable, dmg: float) -> bool:
	var ok := super(hit, dmg)
	if caccia != null and _chi_spara != null and _chi_spara != player: for a in animals: if a.state == "charge" and hit.call(a): a.state = "corsa"  # se lo feriscono loro non se la prende con te
	return ok
func kill_animal(a: E, by_car: bool) -> void:
	if caccia == null:
		if a.type == "hare": a.state = "dead"; a.t = 40; sfx("down")
		else: super(a, by_car)
		return
	a.state = "dead"; a.t = 999.0; a.z = 0.0; sfx("down")
	if _chi_spara == null or _chi_spara == player: caccia.presi[a.type] += 1; caccia.sec = -1; banner(PREDE[a.type][0].capitalize(), "+%d €" % PAGA[a.type], 1400)
	else: caccia.loro += 1

# ------------------------------------------------------------------ disegno e suoni
func osp_draw(x: Ctx) -> void:
	super(x)
	for c in compagni:
		x.save(); x.translate(c.x, c.y); x.rotate(c.a); draw_person(x, c.look, {walk = c.walk if c.moving else 0.0, atk = c.atk, weapon = 1, a = c.a, chi = c, arma = 1}); x.restore()
		testo3d(CACCIATORI[c.x_.i].n, c.x, c.y, "nome", "#b8c48a")
func sfx(k: String) -> void:
	match k:
		"bau": tone(420, .09, "sawtooth", .09, 210); noise(.07, .05, 1400)
		"frullo": noise(.5, .16, 900)
		_: super(k)

# ------------------------------------------------------------------ app Giochi del cellulare (0.15.1; il torneo nella 0.16.0)
## perché adesso non si può, "" = si può
func gioco_no() -> String:
	if not _t3d: return "Serve la città 3D accesa (Impostazioni, Grafica)"
	if SIDE or QST: return "Prima finisci la missione"
	if wanted > 0 or rissa or foes.any(func(f) -> bool: return f.state == "chase"): return "Non adesso"
	if caccia != null: return "Sei già in montagna"
	if player.in_car: return "Scendi dall'auto"
	return ""
## righe dell'app: {n, x = testo, no = perché no, fn}
func giochi() -> Array:
	if int(caccia_st.n) == 0: return []
	var o := caccia_oggi()
	return [{n = "Battuta di caccia", x = "Con Tziu Bobore in montagna, quattro minuti. Oggi (giorno vero del telefono): %d su %d." % [o, AL_GIORNO], no = gioco_no() if o < AL_GIORNO else "Per oggi basta, torna domani", fn = caccia_parti}]
## prova: parte subito da dove sei (pannello di debug, DebugShot --fai=caccia, Prova prestazioni)
func caccia_prova(subito := false, onda := 0) -> void:
	if caccia != null or not started: return
	if not subito: caccia_parti(); return
	caccia_arriva(); caccia.fase = "caccia"; var e: Dictionary = caccia.prog[0]; e.k = ["hare", "partridge", "boar", "hare2", "boar2", "scrofa", "partridge"][onda % 7]; e.j = 1; e.j2 = 1; caccia.t = e.t - 2.0; player.x = caccia.posta.x; player.y = caccia.posta.y; caccia.px = player.x; caccia.py = player.y; cam_x = player.x; cam_y = player.y
	for c in compagni: c.x = c.x_.posta.x; c.y = c.x_.posta.y
