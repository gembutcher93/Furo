## "Prova automatica" (0.13.4): il gioco si prova da solo. Dal pannello di debug (5 tocchi sulla versione) o dal PC con DebugShot --autoprova.
## La logica del gioco sta ferma (G.prove.logica): i passi, le porte, le sbarre e i salti li fa questa prova con le stesse funzioni del gioco,
## quindi non partono missioni e non si scrive niente. Alla fine rimette tutto com'era. Un tocco la ferma.
## Sul telefono ha tre minuti: di porte e punti ne fa una parte ogni volta, riprende da dove era arrivata e scrive quali.
extends Node

const SEGNO := "user://prova-automatica.json"  # da dove riprendere
const FILE := "user://prova-automatica.txt"
const FASI := ["Palazzi", "Ospedale", "Oggetti", "Salto", "Quote", "Muri", "Strade", "Modifiche", "Cellulare", "Arresto", "Risse", "Locali", "Punti", "Porte"]
const SECONDI := {Locali = 30.0, Arresto = 25.0, Risse = 40.0, Salto = 25.0, Quote = 20.0, Muri = 20.0, Punti = 20.0, Porte = 130.0}  # sul telefono; le altre fasi durano poco
const TOLL := .20  # m: quanto può galleggiare o sprofondare un oggetto

var attiva := false
var fetta: PackedStringArray = []  # dal PC --autoprova=Porte:2/3: la seconda di tre fette
var cerca := ""       # dal PC --autoporta=Nome: solo quei locali
var tutto := false     # dal PC: niente limiti di tempo
var rapporto := ""
var corto := ""
var mostra := true
var fase := ""
var _stop := false
var _male: PackedStringArray = []
var _fatto: PackedStringArray = []
var _salvo := {}
var _segno := {}

func _input(e: InputEvent) -> void:
	if attiva and not tutto and ((e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed)): _stop = true; get_viewport().set_input_as_handled()

## solo: una parte sola (DebugShot --autoprova=Porte), così dal PC le parti si provano insieme, ognuna in una finestra
func avvia(tutto_ := false, solo := "") -> void:
	if attiva or not G.started: return
	if not (G.c3d and G.c3d.attiva): G.banner("Serve la città 3D", "Accendila in Impostazioni, Grafica", 2500); return
	if G.player.in_car or G.INT or G.QST or G.foes.size() or G.in_modo(): G.banner("Non adesso", "Si fa a piedi, all'aperto e senza una missione in corso", 2800); return
	attiva = true; tutto = tutto_; mostra = true; rapporto = ""; corto = ""; _stop = false; _male.clear(); _fatto.clear()
	var f := FileAccess.open(SEGNO, FileAccess.READ); var d = JSON.parse_string(f.get_as_text()) if f else null
	_segno = d if d is Dictionary and not tutto else {}
	_salva(); var t0 := Time.get_ticks_msec()
	for n in FASI:
		if _stop: break
		if solo != "" and n != solo: continue
		fase = n; var t1 := Time.get_ticks_msec(); await call("_" + n.to_lower())
		print("AUTOPROVA %s: %.1f s, %d problemi finora" % [n, (Time.get_ticks_msec() - t1) / 1000.0, _male.size()])
		if G.INT: G.exit_interior()
	_rimetti()
	if not tutto: var w := FileAccess.open(SEGNO, FileAccess.WRITE); if w: w.store_string(JSON.stringify(_segno))
	attiva = false; _scrivi((Time.get_ticks_msec() - t0) / 1000.0)

# ------------------------------------------------------------------ prima e dopo
const DEL_G := ["paused", "muted", "wanted", "wheel_open", "cam_x", "cam_y", "M1_step", "SIDE", "sequestro", "verbale", "_ris_t", "main_obj", "int_return", "cur_district", "joy_x", "joy_y", "joy_mag", "_prova", "dlg_open", "tel", "tel_open", "notif", "notif_q", "sospesa", "call_open", "MISS", "started", "sq_fatte"]
const DEL_GIOCATORE := ["x", "y", "a", "hp", "money", "walk", "run", "lv", "br", "in_car", "weapon", "last_hurt", "salto", "z", "pausa", "look", "name"]
func _salva() -> void:
	_salvo = {g = {}, p = {}, ls = G.LS.duplicate(true), inv = G.player.inv.duplicate(true), sb = G.SB.duplicate(), pb = G.PB.duplicate(), vista = get_parent().visible}
	for k in DEL_G: _salvo.g[k] = G.get(k)
	for k in DEL_GIOCATORE: _salvo.p[k] = G.player.get(k)
	G.tel = G.tel.duplicate(true); G.MISS = G.MISS.duplicate(); G.notif = null; G.notif_q = []  # 0.14.0: la prova lavora su copie
	G._prova = true  # niente si scrive su furo.json
	G.muted = true; G.prove.logica = true; G.paused = false
func _rimetti() -> void:
	if G.INT: G.exit_interior()
	for k in DEL_GIOCATORE: G.player.set(k, _salvo.p[k])
	G.LS = _salvo.ls; G.player.inv = _salvo.inv; G.SB.merge(_salvo.sb, true); G.PB.merge(_salvo.pb, true)
	for k in DEL_G: G.set(k, _salvo.g[k])
	G.look_changed(G.player.look); G.dlg_queue = []; G.prove.erase("logica"); G.c3d.azzera_camera()
func _problema(nome: String, x: float, y: float, cosa: String) -> void:
	_male.append("%s: %s (%.1f, %.1f)" % [nome, cosa, x / G.PXM, y / G.PXM])

# ------------------------------------------------------------------ mani e piedi
func _vai(x: float, y: float) -> void:
	G.player.x = x; G.player.y = y; G.player.salto = null; G.player.z = 0.0; G.player.pausa = 0.0; G.player.lv = -1; G.player.br = null; G.cam_x = x; G.cam_y = y
## n passi da 1/30 s verso d (coordinate del mondo), con lo stesso codice del joystick
func _cammina(d: Vector2, n: int) -> void:
	var j := d.normalized().rotated(G.giro_cam); G.joy_x = j.x; G.joy_y = j.y; G.joy_mag = 1.0
	for i in n: G.step_foot(1 / 30.0)
	G.joy_x = 0.0; G.joy_y = 0.0; G.joy_mag = 0.0
## allarga a macchia da (x, y) a passi di un metro finché ok(punto) è vero; INF se non ci arriva
func _arriva(p: Vector2, ok: Callable, massimo := 5000, P := 10.0) -> bool:
	var visti := {Vector2i.ZERO: 1}; var coda: Array[Vector2i] = [Vector2i.ZERO]; var i := 0
	while i < coda.size() and i < massimo:
		var c := coda[i]; i += 1; var q := p + Vector2(c) * P
		if ok.call(q): return true
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + d
			if visti.has(n): continue
			visti[n] = 1; var w := p + Vector2(n) * P
			if G.free_circle(w.x, w.y, 7) and not G.trunk_hit(w.x, w.y, 6) and G.free_circle(w.x - d.x * P / 2, w.y - d.y * P / 2, 7): coda.append(n)
	return false
## raggiungibile = da lì si arriva a una strada, oppure ci si allontana di 50 m (campagna e paesi lontani): non è un posto chiuso
func _alla_strada(p: Vector2) -> bool:
	var ok := func(q: Vector2) -> bool: return G.on_road_at(q.x, q.y) or q.distance_to(p) > 500
	return _arriva(p, ok, 12000) or _arriva(p, ok, 20000, 4.0)  # passaggi stretti: si riguarda a passi di 40 cm
func _tempo(t0: int) -> bool: return _stop or (not tutto and Time.get_ticks_msec() - t0 > SECONDI[fase] * 1000)
## elementi di L da dove si era rimasti; fa(elemento) finché c'è tempo; scrive quanti
func _a_giro(L: Array, cosa: String, fa: Callable) -> void:
	if fetta: L = range(int(fetta[0]) - 1, L.size(), int(fetta[1])).map(func(i): return L[i])
	var t0 := Time.get_ticks_msec(); var da: int = int(_segno.get(cosa, 0)) % maxi(1, L.size()); var n := 0
	var meta := L.size() if tutto or cosa != "Porte" else ceili(L.size() / 2.0)  # 0.13.5: sul telefono le porte metà e metà, due prove le fanno tutte
	while n < meta and not _tempo(t0):
		await fa.call(L[(da + n) % L.size()]); n += 1
		if tutto and n % 25 == 0: print("AUTOPROVA %s %d/%d, %.0f s, %d problemi" % [cosa, n, L.size(), (Time.get_ticks_msec() - t0) / 1000.0, _male.size()])
	_segno[cosa] = (da + n) % maxi(1, L.size())
	_fatto.append("%s: %d su %d%s" % [cosa, n, L.size(), "" if n == L.size() else " (dal n. %d al n. %d, il resto le prossime volte)" % [da + 1, (da + n - 1) % L.size() + 1]])

# ------------------------------------------------------------------ 1. ospedale: sbarre, pedonale, paletti
func _ospedale() -> void:
	var n0 := _male.size()
	for q in [["Sbarra di Rai", G.SB, "sb_tick", 1.0], ["Sbarra del parcheggio", G.PB, "pb_tick", 1.0]]:
		var s: Dictionary = q[1]; s.open = 0.0; s.wait = 0.0; var my: float = s.y + s.len / 2
		for verso: float in [-1.0, 1.0]:
			_vai(s.x - verso * 30, my); _cammina(Vector2(verso, 0), 40)
			if (G.player.x - s.x) * verso > 0: _problema(q[0], s.x, my, "a piedi si passa con la sbarra giù"); continue
			var S: Dictionary = G.salto_trova(G.player, verso, 0.0, 0.0)
			if S.k == 0: _problema(q[0], G.player.x, G.player.y, "il pulsante non propone di scavalcarla"); continue
			await _salta(S)
			if (G.player.x - s.x) * verso < 0: _problema(q[0], G.player.x, G.player.y, "saltando non si arriva dall'altra parte")
		# in auto: ferma con la sbarra giù, poi si alza
		var c = G.make_car(s.x + 60, my, PI, "", "#e8c13a"); G.player.in_car = c; G.player.money = maxi(G.player.money, 1000)
		G.cur_o = c; var chiusa: bool = G.blk_hit(G.CARBLK, s.x, my, 0)
		for i in 150: G.call(q[2], 1 / 30.0)
		var aperta: bool = not G.blk_hit(G.CARBLK, s.x, my, 0)
		G.cur_o = null; G.player.in_car = null; s.open = 0.0; s.wait = 0.0
		if not chiusa: _problema(q[0], s.x, my, "giù non ferma le auto")
		if not aperta: _problema(q[0], s.x, my, "non si alza per l'auto")
		await get_tree().process_frame
	# il pedonale: si passa da una parte all'altra camminando, senza allontanarsi più di 25 m
	var b: Array = G.SB_BOLL; var m := (Vector2(b[0][1][0], b[0][1][1]) + Vector2(b[1][0][0], b[1][0][1])) / 2 * G.PXM
	var e1 := Vector2(G.SB.x + 30, G.SB.y + G.SB.len / 2); var e2 := Vector2(G.SB.x - 30, e1.y)
	if not _arriva(e1, func(q: Vector2) -> bool: return q.distance_to(e2) < 12, 2500): _problema("Pedonale di Rai", m.x, m.y, "a piedi non si passa accanto alla sbarra")
	for g in G.OW_GATES:
		var u := Vector2(g.ux, g.uy); var p := Vector2(g.x, g.y); var c = G.make_car(p.x, p.y, 0.0, "", "#e8c13a"); G.player.in_car = c; G.cur_o = c
		c.vx = u.x * 40; c.vy = u.y * 40; g.open = 0.0
		if not G.blk_hit(G.CARBLK, p.x, p.y, 0): _problema("Paletti dell'uscita", p.x, p.y, "non fermano chi entra contromano")
		c.vx = -u.x * 40; c.vy = -u.y * 40
		if G.blk_hit(G.CARBLK, p.x, p.y, 0): _problema("Paletti dell'uscita", p.x, p.y, "restano su per chi esce")
		G.cur_o = null; G.player.in_car = null
		if not _arriva(p + u * 40, func(q: Vector2) -> bool: return q.distance_to(p - u * 40) < 12, 2500): _problema("Paletti dell'uscita", p.x, p.y, "a piedi non si passa")
	_fatto.append("Ospedale: 2 sbarre, pedonale, %d uscite coi paletti" % G.OW_GATES.size())

# ------------------------------------------------------------------ 0.14.1: oggetti veri: fermate, cabina di Rai, pullman e pensilina sul terreno, risse davanti alla Centrale
func _posati(quando: String) -> void:
	var A = G.c3d.Arredi3D
	for b in G.SSEB_BUS:
		var P: Array = A.pullman_posa(G.c3d, b); var basso := INF
		for i in range(-20, 21): for j in range(-5, 6):
			var v: Vector3 = P[0] * Vector3(b.hl / 10 * i / 20.0, A.BUS_FONDO, b.hw / 10 * j / 5.0); basso = minf(basso, v.y - G.c3d._alt((v.x + G.c3d.O.x) * 10, (v.z + G.c3d.O.y) * 10))
		if basso < -.02: _problema("Pullman " + quando, b.x, b.y, "%.2f m sotto terra" % -basso)
		if basso > A.BUS_FONDO + .1: _problema("Pullman " + quando, b.x, b.y, "sospeso di %.2f m" % (basso - A.BUS_FONDO))
		for r: Vector3 in P[1]: if absf(r.y - A.RUOTA - G.c3d._alt((r.x + G.c3d.O.x) * 10, (r.z + G.c3d.O.y) * 10)) > .1: _problema("Pullman " + quando, b.x, b.y, "una ruota non tocca terra")
	var S: Dictionary = G.SSEB_PENS; var q: Array = A.sotto(G, S.x, S.y, S.a, S.hl, S.hw)
	if A.pensilina_tetto(G, S) < q[1] + 2.3: _problema("Pensilina " + quando, S.x, S.y, "tetto troppo basso")
func _ms(n: int) -> Array:  # tempo medio e peggiore del lavoro di un fotogramma (ms)
	var s := 0.0; var m := 0.0
	for i in n: await get_tree().process_frame; var t0 := Time.get_ticks_usec(); await RenderingServer.frame_pre_draw; var t := (Time.get_ticks_usec() - t0) / 1000.0; s += t; m = maxf(m, t)
	return [s / n, m]
func _tasto() -> String: return G.ACT.label if G.ACT else ""
func _oggetti() -> void:
	# fermate e cartelli: fuori dalla strada, e ci si arriva
	for s in G.STOPS + G.STAZ:
		if G.on_drive_road_at(s.x, s.y): _problema("Fermata " + s.n, s.x, s.y, "in mezzo alla strada")
		if not G.OGG_NUOVI.size() and not G.free_circle(s.x + 11, s.y, 7) and not G.free_circle(s.x - 11, s.y, 7) and not G.free_circle(s.x, s.y + 11, 7) and not G.free_circle(s.x, s.y - 11, 7): _problema("Fermata " + s.n, s.x, s.y, "non ci si arriva")
	# la cabina: dalla strada alla sedia, SIEDITI, ALZATI; Rai esce se gli parli e poi rientra
	var c: Dictionary = G.CABINE[0]; var sedia: Vector2 = G.cab_mondo(c, G.CAB_SEDIA); var A = G.c3d.Arredi3D; var q: Array = A.sotto(G, c.x, c.y, c.a, c.hl - 3, c.hw - 3)
	print("AUTOPROVA cabina: terreno sotto tra %.2f e %.2f, al centro %.2f" % [q[0], q[1], G.quota(c.x, c.y)])
	var ok := false
	for off in 4: ok = ok or _arriva(sedia + Vector2(off % 2, off / 2) * 2, func(p: Vector2) -> bool: return G.on_road_at(p.x, p.y), 12000, 4.0)
	if not ok: _problema("Cabina di Rai", c.x, c.y, "dalla strada non si entra")
	var V: PackedVector2Array = G._rai_via()
	for i in range(1, V.size()): for k in 11: var p := V[i - 1].lerp(V[i], k / 10.0); if G.solid_at(p.x, p.y) and not (i == V.size() - 1 and k == 10): _problema("Rai", p.x, p.y, "passa attraverso qualcosa"); break
	_vai(c.x, c.y + 120); G._rai_t = 0.0
	for i in 400: G.rai_tick(1 / 30.0)
	if not G.RAI.siede: _problema("Rai", G.RAI.x, G.RAI.y, "non torna a sedersi")
	G._rai_t = 8.0
	for i in 150: G.rai_tick(1 / 30.0)
	if G.RAI.siede or Vector2(G.RAI.x - G.RAI_POS.x, G.RAI.y - G.RAI_POS.y).length() > 3: _problema("Rai", G.RAI.x, G.RAI.y, "non esce dalla cabina")
	_vai(sedia.x + 4, sedia.y); G.osp_act()
	if _tasto() != "SIEDITI": _problema("Cabina di Rai", c.x, c.y, "manca il tasto SIEDITI (%s)" % _tasto())
	else:
		G.ACT.fn.call(); G.osp_act(); if _tasto() != "ALZATI": _problema("Cabina di Rai", c.x, c.y, "manca il tasto ALZATI")
		_cammina(Vector2.RIGHT, 6); if G.player.x_.has("sedia"): _problema("Cabina di Rai", c.x, c.y, "camminando non ci si alza")
	G.player.x_.erase("sedia")
	# San Sebastiano: metà piazza in piano, 80 cm più su; poi si toglie
	var P0 := Vector2(G.SSEB_PENS.x, G.SSEB_PENS.y); _vai(303870, 250400); await _citta(6000); await _ms(30); var m0: Array = await _ms(60)
	_posati("com'è"); var prima: Array = G.RITO.map(func(r) -> Dictionary: return r.c); var l0: String = str(G.SSEB_BUS.map(func(b) -> Transform3D: return A.pullman_posa(G.c3d, b)[0]))
	while not G.c3d.libera_terreno(): G.ed_terra = true; await get_tree().process_frame
	G.ed_terra = true; var com_era: String = G.impronta_terreno(); var h: float = G._qm(Vector2(30396, 25030)) + .8
	var f := {id = "finta-sseb", tipo = "t_piano", ord = 9e9, poligono = [[30382, 25012], [30403, 25012], [30403, 25045], [30382, 25045]], quota = h, bordo = "muro", aspetto = 1, cima = "niente", raccordo = 4.0}
	var z: Rect2 = G.ritocca(G.ritocchi_di(prima + [f])); _posati("sul piano di prova"); G.ed_terra = false; G.c3d.rifai_blocchi(z)
	if str(G.SSEB_BUS.map(func(b) -> Transform3D: return A.pullman_posa(G.c3d, b)[0])) == l0: _problema("Pullman", P0.x, P0.y, "non seguono il terreno")
	if not G.SSEB_BUS.any(func(b) -> bool: return A.sotto(G, b.x, b.y, b.a, b.hl, b.hw)[2] > .5): _problema("Pullman", P0.x, P0.y, "la prova non mette nessuno a metà tra due quote")
	var m1: Array = await _ms(60); await _citta(8000); await _ms(20); var m2: Array = await _ms(60)
	while not G.c3d.libera_terreno(): G.ed_terra = true; await get_tree().process_frame
	G.ed_terra = true; G.ritocca(G.ritocchi_di(prima)); G.ed_terra = false; G.c3d.rifai_blocchi(z)
	if G.impronta_terreno() != com_era or str(G.SSEB_BUS.map(func(b) -> Transform3D: return A.pullman_posa(G.c3d, b)[0])) != l0: _problema("San Sebastiano", P0.x, P0.y, "tolto il piano non torna com'era")
	_fatto.append("San Sebastiano, lavoro per fotogramma (medio / peggiore): prima %.1f / %.1f ms, appena cambiato il terreno %.1f / %.1f, dopo %.1f / %.1f" % [m0[0], m0[1], m1[0], m1[1], m2[0], m2[1]]); print(_fatto[-1])
	# dieci risse col gruppo fermo davanti alla Centrale
	var s = null
	for w in G.CROWDS: if s == null or Vector2(w.x - G.POL_DOOR.x, w.y - G.POL_DOOR.y).length() < Vector2(s.x - G.POL_DOOR.x, s.y - G.POL_DOOR.y).length(): s = w
	var gente0: Array = G.peds.duplicate(); var fatte := 0; var dentro := 0
	for k in 10:
		G.peds.clear(); G.wanted = 0; G.player.hp = 100.0; s.on = false; s.erase("rif"); _vai(s.x + 60, s.y + 30); G.locals_update(.1)
		var fermi: Array = G.peds.filter(func(p) -> bool: return p.state == "hang"); var via := false
		for p in fermi: if G.calca(p.x, p.y) and G.rissa_avvia(p.x, p.y): via = true; break
		if not via: _problema("Rissa alla Centrale %d" % (k + 1), s.x, s.y, "non parte (%d fermi)" % fermi.size()); continue
		fatte += 1; dentro += G.rissa.P.filter(func(w) -> bool: return fermi.has(w.o)).size(); var t := 0.0
		while G.rissa and t < 95:
			G.time += 1 / 30.0; t += 1 / 30.0; G.rissa_tick(1 / 30.0); G.player.hp = 100.0
			for p in G.peds: G.update_ped(p, 1 / 30.0)
		if G.rissa: _problema("Rissa alla Centrale", s.x, s.y, "non finisce"); G.rissa_fine()
		if G.peds.any(func(p) -> bool: return p.state == "hang" or p.state == "rissa"): _problema("Rissa alla Centrale", s.x, s.y, "finita la rissa qualcuno resta lì fermo")
		if not s.has("rif"): _problema("Rissa alla Centrale", s.x, s.y, "il gruppo non si riforma")
		await get_tree().process_frame
	s.on = false; s.erase("rif"); G.wanted = 0; G.peds.clear(); G.peds.append_array(gente0); G.DROPS.clear()
	_fatto.append("Oggetti: %d fermate, cabina di Rai, 3 pullman e pensilina su due terreni, %d risse alla Centrale con %d persone del gruppo" % [G.STOPS.size() + G.STAZ.size(), fatte, dentro])

## 0.13.6: con una strada e un palazzo in più gli altri palazzi restano identici (altezza, tetto, colori: tutto viene da f.asp e f.ri)
func _aspetti() -> int: return hash(G.BLDS.filter(func(f) -> bool: return f.bi < G.ASP_NUOVI).map(func(f) -> Array: return [f.bi, f.asp, f.ri, G.c3d._forma(f)]))
func _palazzi() -> void:
	var prima := _aspetti(); var fid0: int = G.fid; var n: int = G.BLDS.size(); var visti := {}
	G.fid += 1  # la strada finta: un numero in meno per tutti quelli dopo
	for f in G.BLDS:
		if f.bi < G.ASP_NUOVI: f.id += 1
		var a: int = G._aspetto(f)
		if a != f.asp: _problema("Palazzo %d" % f.bi, f.cx, f.cy, "cambia aspetto"); break
		visti[a] = 1
	if _aspetti() != prima: _problema("Palazzi", 0, 0, "una strada in più cambia le facciate")
	for f in G.BLDS: if f.bi < G.ASP_NUOVI: f.id -= 1
	G.fid = fid0
	_fatto.append("Palazzi: %d, aspetto stabile (impronta %d)" % [n, prima])

# ------------------------------------------------------------------ 2. salti
var _dal_vivo := 0
func _salta(S: Dictionary) -> void:
	G.salto_via(G.player, S); _dal_vivo += 1; var passi := 0
	while G.player.salto and passi < 200:
		G.salto_avanza(G.player, 1 / 30.0); passi += 1; G.cam_x = G.player.x; G.cam_y = G.player.y
		if _dal_vivo <= 14: await get_tree().process_frame; await get_tree().process_frame  # i primi si guardano
	G.player.pausa = 0.0
	if passi >= 200: _problema("Salto", G.player.x, G.player.y, "non finisce")
func _salto() -> void:
	var t0 := Time.get_ticks_msec(); var n := [0, 0, 0]; var prove := 0; _dal_vivo = 0
	var luoghi: Array = [[30342, 25262, 45], [G.CNT.cx / G.PXM, G.CNT.cy / G.PXM, 45], [G.SB.x / G.PXM, G.SB.y / G.PXM, 40], [G.PB.x / G.PXM, G.PB.y / G.PXM, 40]]
	for w in G.MURETTI3D: luoghi.append([(w[0] + w[2]) / 2 / G.PXM, (w[1] + w[3]) / 2 / G.PXM, 3])
	while n[0] + n[1] + n[2] < (60 if fetta.is_empty() else int(fetta[1])) and prove < 4000 and not _tempo(t0):
		prove += 1
		if prove % 4 == 0: await get_tree().process_frame
		var l: Array = luoghi[prove % luoghi.size()]; var x: float = (l[0] + randf_range(-l[2], l[2])) * G.PXM; var y: float = (l[1] + randf_range(-l[2], l[2])) * G.PXM
		if not G.free_circle(x, y, 7) or G.trunk_hit(x, y, 6): continue
		_vai(x, y)
		for i in 60:  # i tronchi degli alberi arrivano a zone attorno al giocatore: senza, si salterebbe dentro un albero che ancora non c'è
			await get_tree().process_frame
			if G.tree_cells.has(G.gi(floori(x / G.CS), floori(y / G.CS))) and i: break
		if G.trunk_hit(x, y, 6): continue
		var a := randf() * TAU; _cammina(Vector2.from_angle(a), 6)  # fino al muro, se c'è
		var S: Dictionary = G.salto_trova(G.player, cos(a), sin(a), 1.0)
		if S.k == 0 and n[0] >= 15: continue
		n[S.k] += 1; var p0 := Vector2(G.player.x, G.player.y); await _salta(S)
		var p := Vector2(G.player.x, G.player.y); var nome: String = ["Salto", "Scavalca", "Arrampica"][S.k]
		if G.ostacolo(p.x, p.y, 7) > 0: _problema(nome, p.x, p.y, "arrivo dentro un ostacolo, partenza %.1f, %.1f" % [p0.x / G.PXM, p0.y / G.PXM]); continue
		var mosso := 0.0
		for i in 8: _vai(p.x, p.y); _cammina(Vector2.from_angle(i * TAU / 8), 4); mosso = maxf(mosso, p.distance_to(Vector2(G.player.x, G.player.y)))
		if mosso < 5: _problema(nome, p.x, p.y, "dopo l'arrivo non ci si muove")
	_fatto.append("Salto: %d salti, %d scavalcamenti, %d arrampicate" % n)
	if n[1] < 10: _fatto.append("  (pochi scavalcamenti trovati)")

# ------------------------------------------------------------------ 3. quote: gli oggetti e la gente poggiano sul terreno che si vede
func _quote() -> void:
	var t0 := Time.get_ticks_msec(); var posti := 0; var visti := {}; var n := 0; var C: Node3D = G.c3d
	for p: Vector2 in [Vector2(30342, 25262), Vector2(30483, 25373), Vector2(30205, 25300), Vector2(30300, 25500), Vector2(30480, 25740), Vector2(30200, 25100), Vector2(30500, 25150)]:
		if _tempo(t0): break
		var q: Vector2 = G.debug_libero(p.x * G.PXM, p.y * G.PXM); _vai(q.x, q.y); var a := Time.get_ticks_msec()
		for i in 5: await get_tree().process_frame
		while not C.blocchi_pronti() and Time.get_ticks_msec() - a < 6000: await get_tree().process_frame
		posti += 1
		for k in C.blocchi.keys():
			if visti.has(k) or not C.blocchi.has(k): continue
			visti[k] = 1; var B: Node3D = C.blocchi[k].n; var terra := _griglia(C.blocchi[k])
			if terra.is_empty(): continue
			for mi in B.get_children():
				if not mi is MultiMeshInstance3D or mi.multimesh == null: continue
				var tot: int = mi.multimesh.instance_count
				for j in range(0, tot, maxi(1, tot / 60)):
					var o: Vector3 = mi.transform * mi.multimesh.get_instance_transform(j).origin; var h := _altezza(terra, o)
					if is_nan(h): continue
					for T in G.TERRAZZE:  # 0.15.2: i tavoli del Teatro poggiano sulla terrazza, non a terra
						var x: float = (o.x + C.O.x) * G.PXM; var y: float = (o.z + C.O.y) * G.PXM
						if T.sopra(x, y) and absf(o.y + C.q0 - T.quota(x, y)) < TOLL: h = o.y
					n += 1; var d := o.y - h
					if mi.get_meta("tipo", "") == "rete_r" and d > 1.0: d -= 1.45  # 0.16.1: la rete da pallavolo comincia a 1,45 m da terra
					if absf(d) > TOLL: _problema("Quota, " + str(mi.get_meta("tipo", "albero" if mi.has_meta("albero") else "oggetto")), (o.x + C.O.x) * G.PXM, (o.z + C.O.y) * G.PXM, "%s di %.0f cm" % ["galleggia" if d > 0 else "sprofonda", absf(d) * 100])
			for j in 60:  # la gente: _pp usa la quota vera, il terreno è a triangoli da 5 m
				var bx: int = k % 100000; var by: int = k / 100000; var w: Vector2 = Vector2(bx + randf(), by + randf()) * C.BLK
				var h := _altezza(terra, C._p3(w.x, w.y)); n += 1
				if not is_nan(h) and absf(C._alt(w.x, w.y) - h) > TOLL and G.on_road_at(w.x, w.y) and not G.solid_at(w.x, w.y): _problema("Quota, chi cammina", w.x, w.y, "%.0f cm dal terreno" % ((C._alt(w.x, w.y) - h) * 100))
			await get_tree().process_frame
	_fatto.append("Quote: %d punti in %d blocchi, da %d posti" % [n, visti.size(), posti])
## triangoli del terreno del blocco per cella da 5 m (0.13.5: la mesh è più fitta vicino ai muri)
func _griglia(B: Dictionary) -> Dictionary:  # la maglia piena, quella che si vede entro 60 m (0.13.7)
	var out := {}
	for q: Array in B.terra:
		var a: Array = q[2].surface_get_arrays(0); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, I.size(), 3):
			var m := (V[I[t]] + V[I[t + 1]] + V[I[t + 2]]) / 3.0; var c := Vector2i(floori(m.x / 5.0), floori(m.z / 5.0))
			if not out.has(c): out[c] = PackedVector3Array()
			out[c].append(V[I[t]]); out[c].append(V[I[t + 1]]); out[c].append(V[I[t + 2]])
	return out
## quota della mesh sotto o
func _altezza(g: Dictionary, o: Vector3) -> float:
	for d: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, -Vector2i.ONE, Vector2i.ONE]:
		var T = g.get(Vector2i(floori(o.x / 5.0), floori(o.z / 5.0)) + d)
		if T == null: continue
		for t in range(0, T.size(), 3):
			var a := Vector2(T[t + 1].x - T[t].x, T[t + 1].z - T[t].z); var b := Vector2(T[t + 2].x - T[t].x, T[t + 2].z - T[t].z); var k := a.cross(b)
			if absf(k) < 1e-6: continue
			var v := Vector2(o.x - T[t].x, o.z - T[t].z); var wa := v.cross(b) / k; var wb := a.cross(v) / k
			if wa > -.001 and wb > -.001 and wa + wb < 1.001: return T[t].y + wa * (T[t + 1].y - T[t].y) + wb * (T[t + 2].y - T[t].y)
	return NAN

# ------------------------------------------------------------------ 0.13.6: modifiche al terreno fatte con l'editor
## 1. quelle del gioco: il piano è alla sua quota, il muro c'è, quello tolto no, la scala va da una quota all'altra; 2. modifiche finte (una per
## tipo): provate allo stesso modo, uguali se si rifanno da capo, e togliendole torna tutto com'era
func _modifiche() -> void:
	var prima: Array = G.RITO.map(func(r) -> Dictionary: return r.c); _controlla_modifiche(prima)
	while not G.c3d.libera_terreno(): G.ed_terra = true; await get_tree().process_frame
	G.ed_terra = true; var com_era: String = G.impronta_terreno(); var m := {}; var c := Vector2.ZERO
	for M in G.TMU:  # un muro alto senza modifiche attorno
		var k: int = (M.p.size() / 10) * 5; var p := Vector2(M.p[k], M.p[k + 1])
		if M.op == "" and M.p[k + 3] - M.p[k + 2] > 2 and M.u[-1] > 15 and not G.RITO.any(func(r) -> bool: return r.z.grow(60).has_point(p)): m = M; c = p; break
	if m.is_empty(): _fatto.append("Modifiche: %d del gioco" % prima.size()); G.ed_terra = false; return
	var W: Array = []; for k in range(0, m.p.size(), 5): W.append([snappedf(m.p[k], .01), snappedf(m.p[k + 1], .01), snappedf(m.p[k + 2], .01), snappedf(m.p[k + 3], .01)])
	var u := Vector2(-(W[-1][1] - W[0][1]), W[-1][0] - W[0][0]).normalized(); var a := c + u * 45; var q: float = snappedf(G._qm(a), .1) + .8
	var finte: Array = [{id = "finta-piano", tipo = "t_piano", poligono = [[a.x - 8, a.y - 6], [a.x + 8, a.y - 6], [a.x + 8, a.y + 6], [a.x - 8, a.y + 6]], quota = q, bordo = "muro", aspetto = 1, cima = "ringhiera", raccordo = 4.0},
		{id = "finta-naturale", tipo = "t_naturale", poligono = [[c.x - 9, c.y - 9], [c.x + 9, c.y - 9], [c.x + 9, c.y + 9], [c.x - 9, c.y + 9]]},
		{id = "finta-togli", tipo = "t_togli", punti = W, come = "scarpata"}, {id = "finta-varco", tipo = "t_varco", pos = [c.x, c.y], punti = W, larghezza = 4.0, alto = 2.5, come = "rampa"},
		{id = "finta-muro", tipo = "t_muro", punti = W.map(func(v) -> Array: return [v[0], v[1], v[2], v[3] + (.5 if v[3] - v[2] > .5 else 0.0)]), togli = W, aspetto = 3, cima = "muretto", raccordo = 8.0},
		{id = "finta-scala", tipo = "strada", classe = "steps", punti = [[c.x - u.x * 4, c.y - u.y * 4], [c.x + u.x * 4, c.y + u.y * 4]], larghezza = 3.0, gradini = 16, quote = [snappedf(G._qm(c - u * 4), .01), snappedf(G._qm(c + u * 4), .01)]}]
	for f in finte:
		f.ord = 9e9; G.ritocca(G.ritocchi_di(prima + [f])); var i1: String = G.impronta_terreno(); _controlla_modifiche([f])
		G.ritocca([]); G.ritocca(G.ritocchi_di(prima + [f])); if G.impronta_terreno() != i1: _problema(f.id, c.x * 10, c.y * 10, "rifatta da capo viene diversa")
		await get_tree().process_frame
	G.ritocca(G.ritocchi_di(prima)); G.ed_terra = false
	if G.impronta_terreno() != com_era: _problema("Modifiche finte", c.x * 10, c.y * 10, "togliendole il terreno non torna com'era")
	_fatto.append("Modifiche: %d del gioco, %d finte" % [prima.size(), finte.size()])
func _controlla_modifiche(L: Array) -> void:
	for n in L.size():
		var c: Dictionary = L[n]; var dopo := L.slice(n + 1).map(func(d) -> Rect2: return G._zona_op(d))  # dove ha lavorato anche una modifica fatta dopo non si guarda
		var libero := func(p: Vector2) -> bool: return not dopo.any(func(z: Rect2) -> bool: return z.has_point(p))
		var male := func(p: Vector2, cosa: String) -> void: _problema("Modifica %s %s" % [c.tipo, c.id], p.x * 10, p.y * 10, cosa)
		match c.tipo:
			"t_piano":
				if c.get("quota2") != null: continue
				for G2 in Geometry2D.offset_polygon(PackedVector2Array(c.poligono.map(func(v) -> Vector2: return Vector2(v[0], v[1]))), -2.0):
					for p: Vector2 in G2: if libero.call(p) and absf(G._qm(p) - float(c.quota)) > .05: male.call(p, "il piano è a %.2f m invece di %.2f" % [G._qm(p), c.quota]); break
			"t_naturale":
				var P := PackedVector2Array(c.poligono.map(func(v) -> Vector2: return Vector2(v[0], v[1])))
				for M in G.TMU: for i in range(0, M.p.size(), 5): var p := Vector2(M.p[i], M.p[i + 1]); if M.p[i + 3] - M.p[i + 2] > .3 and Geometry2D.is_point_in_polygon(p, P) and libero.call(p): male.call(p, "nella terrazza tolta c'è ancora un muro"); break
			"t_muro", "t_togli":
				var P: Array = c.punti; var k := 0; for i in P.size(): if P[i][3] - P[i][2] > P[k][3] - P[k][2]: k = i
				var p := Vector2(P[k][0], P[k][1]); if P[k][3] - P[k][2] < 1 or not libero.call(p): continue
				var h := 0.0; for M in G.TMU: for i in range(0, M.p.size(), 5): if Vector2(M.p[i], M.p[i + 1]).distance_to(p) < .9: h = maxf(h, M.p[i + 3] - M.p[i + 2])
				if c.tipo == "t_togli" and h > .3: male.call(p, "il muro tolto c'è ancora")
				elif c.tipo == "t_muro" and not c.get("sfuma") and absf(h - (P[k][3] - P[k][2])) > .35: male.call(p, "il muro è alto %.2f m invece di %.2f" % [h, P[k][3] - P[k][2]])
			"t_varco": var p := Vector2(c.pos[0], c.pos[1]); if libero.call(p) and not G._muro_a(p.x * 10, p.y * 10, 5).is_empty(): male.call(p, "nel varco c'è ancora il muro")
			"strada":
				for i in range(1, 4):
					var L2: Dictionary = G._linea(c.punti); var s: float = L2.s[-1] * i / 4; var p := Vector2.ZERO
					for j in L2.p.size() - 1: if s <= L2.s[j + 1]: p = L2.p[j].lerp(L2.p[j + 1], (s - L2.s[j]) / (L2.s[j + 1] - L2.s[j])); break
					if libero.call(p) and absf(G._qm(p) - lerpf(c.quote[0], c.quote[1], i / 4.0)) > .25: male.call(p, "la scala è a %.2f m invece di %.2f" % [G._qm(p), lerpf(c.quote[0], c.quote[1], i / 4.0)])

# ------------------------------------------------------------------ 0.13.5: muraglioni e strade
## in fondo a ogni muraglione si torna su a piedi (e in cima non si resta chiusi); 40 salti giù da altezze diverse
func _muri() -> void:
	var L: Array = []
	for M in G.TMU:
		var p: PackedFloat32Array = M.p; var alto := 0.0; var c := 0
		for i in p.size() / 5 - 1: var h: float = (p[i * 5 + 3] - p[i * 5 + 2] + p[i * 5 + 8] - p[i * 5 + 7]) / 2; if h > alto: alto = h; c = i
		if alto > 1.0 and M.s: L.append([M, c, alto])
	await _a_giro(L, "Muraglioni", func(q: Array) -> void:
		var D := _lato(q[0], q[1])
		for z in [[-1.0, "in fondo al muro"], [1.0, "in cima al muro"]]:
			for r: float in [13.0, 18.0]:
				var w: Vector2 = D[0] + D[1] * z[0] * r
				if not G.free_circle(w.x, w.y, 7) or G.trunk_hit(w.x, w.y, 6) or (G.livello(w.x, w.y) > D[2]) != (z[0] > 0): continue
				var giu := false
				if z[0] > 0: _vai(w.x, w.y); G.player.a = (-D[1]).angle(); var S: Dictionary = G.salto_trova(G.player, -D[1].x, -D[1].y, 1.0); giu = S.k > 0 and S.q0 > S.q1  # da un terrazzino si può sempre saltare giù
				if not giu and not _alla_strada(w) and z[0] > 0:  # 0.14.3: un ciglio chiuso da ringhiere basse: si scavalca e da lì si torna in strada
					for k in 8:
						var d := Vector2.from_angle(TAU * k / 8); _vai(w.x, w.y); G.player.a = d.angle(); var S: Dictionary = G.salto_trova(G.player, d.x, d.y, 1.0)
						if S.k > 0 and _alla_strada(Vector2(S.x1, S.y1)): giu = true; break
				if not giu and not _alla_strada(w): _problema("Muro alto %.1f m" % q[2], w.x, w.y, "%s si resta chiusi" % z[1])
				break
		if randf() < .1: await get_tree().process_frame)
	var fatti := 0; var alt := [0, 0, 0]; var t0 := Time.get_ticks_msec(); var voluti := 40; var prove := 0; var c0 := G.cam_x
	while fatti < voluti and prove < 3000 and not _stop and (tutto or Time.get_ticks_msec() - t0 < 40000):
		prove += 1
		if prove % 40 == 0: await get_tree().process_frame
		var q: Array = L[randi() % L.size()]; var M: Dictionary = q[0]; var D := _lato(M, randi() % (M.p.size() / 5 - 1)); var p: Vector2 = D[0] + D[1] * 14
		var a := 0 if D[3] <= 2 else (1 if D[3] <= 4 else 2)
		if D[3] < 1.0 or D[3] > 6.8 or alt[a] > voluti / 3 or not G.free_circle(p.x, p.y, 7) or G.trunk_hit(p.x, p.y, 6) or G.livello(p.x, p.y) < D[2]: continue
		_vai(p.x, p.y); G.player.hp = 100.0; G.player.a = (-D[1]).angle()
		var S: Dictionary = G.salto_trova(G.player, -D[1].x, -D[1].y, 1.0)
		if S.k == 0 or S.q0 - S.q1 < .8: continue  # di là c'è una casa o un albero
		await _salta(S); fatti += 1; alt[a] += 1; var voluto: float = maxf(0.0, 100.0 - G.danno_caduta(S.q0 - S.q1)[0]); var w := Vector2(G.player.x, G.player.y)
		if absf(G.player.hp - voluto) > .1: _problema("Salto giù di %.1f m" % (S.q0 - S.q1), p.x, p.y, "restano %.0f punti vita invece di %.0f" % [G.player.hp, voluto])
		if G.ostacolo(w.x, w.y, 7) > 0: _problema("Salto giù", w.x, w.y, "arrivo dentro un ostacolo")
		elif not _alla_strada(w): _problema("Salto giù", w.x, w.y, "da lì non si torna alla strada")
	_fatto.append("Salti giù: %d (fino a 2 m %d, fino a 4 m %d, oltre %d)" % [fatti, alt[0], alt[1], alt[2]])
	if fatti < voluti and not _stop: _fatto.append("  (trovati meno di %d posti da cui saltare)" % voluti)
## a metà del tratto i del muro: [punto px, verso il lato alto, quota a metà del salto, salto]
func _lato(M: Dictionary, i: int) -> Array:
	var p: PackedFloat32Array = M.p; var k := i * 5; var a := Vector2(p[k], p[k + 1]); var b := Vector2(p[k + 5], p[k + 6]); var d := (b - a).normalized()
	var lo := (p[k + 2] + p[k + 7]) / 2; var hi := (p[k + 3] + p[k + 8]) / 2
	return [(a + b) / 2 * G.PXM, Vector2(-d.y, d.x), (lo + hi) / 2, hi - lo]
## punto della strada a s px dall'inizio del tratto che finisce in i (anche nei tratti prima e dopo)
func _lungo(p: PackedFloat32Array, i: int, s: float) -> Vector2:
	while true:
		var a := Vector2(p[i - 2], p[i - 1]); var b := Vector2(p[i], p[i + 1]); var l := a.distance_to(b)
		if s < 0 and i > 2: i -= 2; s += Vector2(p[i - 2], p[i - 1]).distance_to(Vector2(p[i], p[i + 1])); continue
		if s > l and i < p.size() - 2: s -= l; i += 2; continue
		return a + (b - a) / maxf(l, .1) * s
	return Vector2.ZERO
## le strade in auto: nessun muro in carreggiata, nessun gradino; i giri dei tre posti con l'ingombro vero dell'auto; poi 10 s di traffico guardato
func _strade() -> void:
	var L: Array = G.ROADS.filter(func(f) -> bool: return f.pr >= 2 and f.p.size() >= 4 and G.quota(f.p[0], f.p[1]) != G.quota0(f.p[0], f.p[1]))
	var t0 := Time.get_ticks_msec(); var metri := 0.0; var n := 0
	for f in L:
		if _stop: break
		n += 1
		if n % 20 == 0: await get_tree().process_frame
		var giro: bool = f.name in ["Via Vittorio Veneto", "Via Trento", "Via San Michele", "Via Amsicora"] or (f.name in ["Via Roma", "Via Colle Cappuccini", ""] and Vector2(f.p[0], f.p[1]).distance_to(Vector2(304300, 257220)) < 1000)
		var c = G.make_car(0, 0, 0, "", "#e8c13a"); var visto := false
		for i in range(2, f.p.size(), 2):
			var a := Vector2(f.p[i - 2], f.p[i - 1]); var b := Vector2(f.p[i], f.p[i + 1]); var l := a.distance_to(b); var d := (b - a) / maxf(l, .1); var s := 0.0; var d0 := d; metri += l / G.PXM
			while s < l and not visto:
				d = d0; var q := a + d * s; s += 10.0
				if (i == 2 and s < 35) or (i == f.p.size() - 2 and l - s < 25): continue  # in cima a una strada chiusa il muso sporge
				var dq := absf(G.quota(q.x, q.y) - G.quota(q.x + d.x * 10, q.y + d.y * 10))
				if dq > .6 and G.ponte_vicino(q.x, q.y) == false: _problema("Strada " + f.name, q.x, q.y, "gradino di %.0f cm" % (dq * 100)); visto = true
				var r1 := _lungo(f.p, i, s - 28); var r2 := _lungo(f.p, i, s + 8); d = (r2 - r1).normalized(); q = (r1 + r2) / 2  # in curva l'auto sta sulla corda, non gira sullo spigolo
				for lato: float in ([0.0, -.15, .15] if f.w > 45 else [0.0]):
					var w: Vector2 = q + Vector2(-d.y, d.x) * f.w * lato
					if G.muro_auto(w.x, w.y, d.angle()): _problema("Strada " + f.name, w.x, w.y, "un muro tocca le auto"); visto = true; break
				if giro and not visto:
					G.cur_o = c; c.x = q.x; c.y = q.y
					var no: bool = G.car_hits(q.x, q.y, d.angle())
					if no: G._t3d = false; G._celle.clear(); no = not G.car_hits(q.x, q.y, d.angle()); G._t3d = true; G._celle.clear()  # già chiusa anche senza muri: non c'entra
					if no: _problema("Giro in auto, " + f.name, q.x, q.y, "l'auto non passa"); visto = true
					G.cur_o = null
	_fatto.append("Strade: %d (%.1f km) senza muri in mezzo né gradini" % [n, metri / 1000.0] if _male.is_empty() else "Strade: %d (%.1f km)" % [n, metri / 1000.0])
	# il traffico e la gente per 10 s al Gobbo e all'ospedale: nessuno cambia livello di colpo
	var visti := {}; var g0: float = G.player.hp
	for p: Vector2 in [Vector2(30200, 25090), Vector2(30430, 25716)]:
		var q: Vector2 = G.debug_libero(p.x * G.PXM, p.y * G.PXM); _vai(q.x, q.y); await _citta(8000); G.prove.logica = false; var prima := {}; var t1 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < 5000 and not _stop:
			await get_tree().process_frame; G.player.hp = 100.0
			for o in G.cars + G.peds:
				if o.br != null or o.salto != null or (o is Object and o.get("heli")): continue
				var h: float = G.quota(o.x, o.y); var e = prima.get(o)
				if e and Vector2(e.x, e.y).distance_to(Vector2(o.x, o.y)) < 15 and absf(h - e.z) > .8: _problema("Traffico e pedoni", o.x, o.y, "salto di quota di %.1f m" % absf(h - e.z))
				prima[o] = Vector3(o.x, o.y, h); visti[o] = 1
		G.prove.logica = true
	G.player.hp = g0
	_fatto.append("Traffico: %d tra auto e pedoni seguiti per 10 s" % visti.size())

# ------------------------------------------------------------------ 4. punti delle missioni, personaggi fissi e fermate: ci si arriva a piedi
func _punti() -> void:
	var L: Array = [["Partenza", G.SPAWN.x, G.SPAWN.y], ["Porta dello studio", G.STUDIO_DOOR.x, G.STUDIO_DOOR.y], ["Ospedale", G.OSP_DOOR.x, G.OSP_DOOR.y], ["Pronto soccorso", G.PS_DOOR.x, G.PS_DOOR.y],
		["Commissariato", G.POL_DOOR.x, G.POL_DOOR.y], ["Stazione di Chilivani", G.STAZ_DOOR.x, G.STAZ_DOOR.y], ["Binari di Chilivani", G.STAZ_BIN.x, G.STAZ_BIN.y], ["Cortile della stazione", G.STATION_YARD.x, G.STATION_YARD.y]]
	for n in G.NPCS: var s: Dictionary = G.npc_spot(n); L.append(["Chi dà le commissioni: " + n.who, s.x, s.y])
	for k in G.QDEST: L.append(["Consegna: " + k, G.QDEST[k].x * G.PXM, G.QDEST[k].y * G.PXM])
	for q in G.PPOS: var w: Dictionary = G.wall_spot(q[0] * G.PXM, q[1] * G.PXM); L.append(["Manifesto", w.x, w.y])
	for s in G.STOPS: var p: Dictionary = G.stop_spot(s); L.append(["Fermata " + str(s.n), p.x, p.y])
	await _a_giro(L, "Punti e fermate", func(q: Array) -> void:
		await get_tree().process_frame
		var p := Vector2(q[1], q[2])
		if not G.free_circle(p.x, p.y, 7): p = G.debug_libero(p.x, p.y)
		if p.distance_to(Vector2(q[1], q[2])) > 60: _problema(q[0], q[1], q[2], "nessun posto libero entro 6 m"); return
		if not _alla_strada(p): _problema(q[0], q[1], q[2], "non ci si arriva a piedi dalla strada"))

# ------------------------------------------------------------------ cellulare e salvataggi (0.14.0)
func _dice(ok: bool, nome: String, cosa: String) -> void: if not ok: _problema(nome, G.player.x, G.player.y, cosa)
## scrive il salvataggio e lo rilegge come farebbe il gioco riaperto (passando dal testo JSON)
func _riapri() -> void: G.write_save(); G.LS = JSON.parse_string(JSON.stringify(G.LS)); G.menu_continua()
func _cellulare() -> void:
	var K: String = G.SAVE_KEY; var c := G.STUDIO as Dictionary; var N := "Salvataggio vecchio"
	var vecchio := {look = {sex = "f", skin = 2, hair = 3, style = 1, shirt = 4, pants = 1, top = "felpa", width = 1}, name = "Vecchia", m1 = 6.0, weapon = 2.0, money = 1234.0, inv = {leppa = 1.0, revolver = 1.0, panino = 3.0}, pos = {x = c.x, y = c.y}, at = 1.0}
	G.LS[K] = JSON.parse_string(JSON.stringify(vecchio)); G.sq_fatte = {pane = 1}; G.menu_continua()
	for i in 2:
		_dice(G.player.name == "Vecchia" and G.player.money == 1234 and G.player.weapon == 2 and G.M1_step == 6, N, "nome, soldi, arma o missione cambiati (giro %d)" % i)
		_dice(int(G.player.inv.get("panino", 0)) == 3 and G.has_item("revolver") and G.player.look.top == "felpa", N, "zaino o aspetto cambiati (giro %d)" % i)
		_dice(G.tel.contatti.has("gem") and G.tel.contatti.has("bonaria") and not G.tel.contatti.has("rai"), N, "rubrica sbagliata: %s" % [G.tel.contatti])
		_riapri()
	for k in vecchio: _dice(G.LS[K].has(k), N, "manca il campo " + k)
	G.LS[K].tel = "rotto"; G.menu_continua(); _dice(G.tel.mov is Array and G.player.money == 1234, N, "un campo rovinato non si recupera")
	N = "Cellulare"; G.started = true; G.tel_carica({tel = {}}); var fatto := [0]
	for i in 35: G.messaggio("vicky", "Prova %d" % i); G.give_money(1, "Prova")
	_dice(G.tel.msg.vicky.size() == 30 and G.tel.mov.size() == 20 and G.non_letti() == 30, N, "conti sbagliati: %d messaggi, %d movimenti, %d non letti" % [G.tel.msg.vicky.size(), G.tel.mov.size(), G.non_letti()])
	G.messaggio("gem", "Vieni?", [{t = "Sì", id = "si"}], "a"); G.messaggio("gem", "Vieni?", [], "a"); _dice(G.tel.msg.gem.size() == 1, N, "lo stesso messaggio arriva due volte")
	G.tel_rispondi("gem", G.tel.msg.gem[0], {t = "Sì", id = "si"}); _riapri(); _dice(G.tel.msg.gem.size() >= 2 and int(G.tel.msg.gem[1].io) == 1 and G.tel.msg.vicky.size() == 30, N, "messaggi persi salvando")
	G.phone_call("Gem Butcher", func() -> void: fatto[0] += 1); G.rifiuta_call(); _dice(not G.call_open and G.sospesa != null and G.tel.recenti[0].k == "persa", N, "chiamata rifiutata persa")
	G.tel_chiama("gem"); _dice(fatto[0] == 1 and G.sospesa == null, N, "richiamando Gem la missione non riparte")
	G.notif = null; G.notif_q = []; G.notifica("eventi", "a", "b"); G.notifica("eventi", "c", "d"); G.dlg_open = true; G.dopo_render(.1); _dice(G.notif == null, N, "notifica durante un dialogo")
	G.dlg_open = false; G.dopo_render(.1); _dice(G.notif != null and G.notif_q.size() == 1, N, "le notifiche non vanno una per volta"); G.tocca_notifica(); _dice(G.tel_open and G.tel_app == "eventi" and G.paused, N, "la notifica non apre l'app"); G.tel_indietro(); G.tel_indietro(); _dice(not G.tel_open and not G.paused, N, "non si chiude")
	# la prima telefonata di Gem: squilla da sola, si risponde, si parla e parte la missione
	G.tel_carica({tel = {}}); G.go_step(0); var t0 := Time.get_ticks_msec()
	while not G.call_open and Time.get_ticks_msec() - t0 < 6000: await get_tree().process_frame
	_dice(G.call_open and G.call_who == "Gem Butcher", N, "la prima telefonata non arriva"); G.answer_call(); _dice(G.dlg_open, N, "rispondendo non si parla")
	for i in 40: if G.dlg_open: G.next_line()
	_dice(G.M1_step == 1 and G.MISS.size() == 1, N, "dopo la telefonata la missione non parte"); G.dlg_open = false
	_fatto.append("Cellulare: salvataggio vecchio, messaggi, chiamate, notifiche, prima telefonata")

# ------------------------------------------------------------------ 0.14.0: arresto, carabinieri a piedi
func _arresta() -> void:
	G.game_over("ARRESTATO"); var t0 := Time.get_ticks_msec()
	while G.verbale.is_empty() and Time.get_ticks_msec() - t0 < 6000: await get_tree().process_frame
	_dice(G.verbale.size() > 0 and not G.puo_aggiornare(), "Arresto", "il verbale non si apre"); await get_tree().process_frame
func _arresto() -> void:
	var N := "Arresto"; var P = G.player; var porta := Vector2(G.POL_DOOR.x, G.POL_DOOR.y); G.tel_carica({tel = {}}); G.M1_step = 6
	var davanti := func() -> bool: return G.INT == null and Vector2(P.x, P.y).distance_to(porta) < 200 and G.free_circle(P.x, P.y, 7)
	for c in [[0, 0], [80, 72], [10000, 9500]]:
		P.inv = {}; P.weapon = 0; P.money = c[0]; await _arresta()
		_dice(P.money == c[1], N, "con %d € ne restano %d invece di %d" % [c[0], P.money, c[1]]); _dice(davanti.call(), N, "non si riparte davanti al commissariato")
		_dice(P.weapon == 0 and G.verbale.armi.is_empty(), N, "armi sbagliate a mani vuote"); G.verbale_chiudi(); _dice(G.puo_aggiornare(), N, "chiuso il verbale il gioco resta fermo")
	P.inv = {panino = 2, colpi = 9, cartucce = 9}
	for W in G.WEAPONS: if W.k != "": P.inv[W.k] = 1  # 0.15.0: tutte, dall'unico elenco
	P.weapon = 2; P.money = 1000; await _arresta(); G.verbale_chiudi()
	_dice(G.has_item("leppa") and P.weapon == 1 and P.inv.size() == 2 and int(P.inv.panino) == 2, N, "il sequestro ha preso le cose sbagliate")
	_riapri(); P = G.player; _dice(G.sequestro.size() == 2 and not G.has_item("revolver"), N, "il sequestro si perde salvando")
	_dice(G.tel.msg.has("commissariato"), N, "manca il messaggio del commissariato")
	G.notif = null; G.notif_q = []; G.enter_interior(G.POLI, {x = porta.x, y = porta.y + 30}); P.x = 58; P.y = 58; P.money = 100
	var ritira := func() -> void:
		G.ACT = null; G.osp_act(); if G.ACT and G.ACT.label == "RITIRA": G.ACT.fn.call()
		for i in 12: if G.dlg_open: G.next_line()
		G.dlg_open = false
	ritira.call(); _dice(P.money == 100 and not G.has_item("revolver"), N, "il revolver esce senza i soldi")
	P.money = 400; ritira.call(); _dice(P.money == 250 and G.has_item("revolver") and G.sequestro.size() == 1, N, "il revolver non si riprende (soldi %d)" % P.money)
	ritira.call(); _dice(P.money == 100 and G.has_item("resolza") and G.sequestro.is_empty(), N, "la resolza non si riprende"); G.exit_interior()
	# missione 1 a metà: si torna al passo 2 (andare alla stazione), senza scagnozzi né pacco
	G.M1_step = 3; G.foes.append(G.make_foe(P.x + 300, P.y)); await _arresta(); G.verbale_chiudi()
	_dice(G.M1_step == 2 and G.foes.is_empty() and davanti.call(), N, "arresto a metà missione: passo %d, %d scagnozzi" % [G.M1_step, G.foes.size()])
	# carabinieri a piedi: scendono in due, mai più di quattro, prendono chi sta fermo, ci si divincola una volta, poi tornano in macchina
	N = "Carabinieri"; G.M1_step = 6; var auto0: Array = G.cars.duplicate(); var p0 := Vector2(P.x, P.y); G.cars.clear(); var M: Array = []
	for i in 3: var q := G.free_spot_near(p0.x + [90, -90, 0][i], p0.y + [0, 20, 110][i]) as Dictionary; var c = G.make_car(q.x, q.y, 0.0, "police"); c.ai = "police"; G.cars.append(c); M.append(c)
	G.wanted = 1; var presa := -1.0; var div := -1.0; var mx := 0; var s := 0.0
	while s < 20 and G.msg_text == "":
		G.cc_tick(1 / 30.0); G.time += 1 / 30.0; s += 1 / 30.0; mx = maxi(mx, G.cc.size())
		if div < 0 and G._presa > .5: div = s; G.attack()
	presa = s; _dice(mx >= 2 and mx <= 4, N, "a piedi in %d" % mx); _dice(div > 0 and G.wanted == 1, N, "non ci si divincola"); _dice(G.msg_text == "ARRESTATO" and presa > div + 1.2, N, "arresto dopo %.1f s, divincolato a %.1f" % [presa, div])
	var t0 := Time.get_ticks_msec()
	while G.verbale.is_empty() and G.msg_text != "" and Time.get_ticks_msec() - t0 < 6000: await get_tree().process_frame
	G.verbale_chiudi(); _vai(p0.x, p0.y); G.cars.clear(); G.cars.append(M[0]); M[0].x_ = {}; G.wanted = 1
	for i in 60: G.cc_tick(1 / 30.0)
	mx = G.cc.size(); if mx: G._cc_colpito(G.cc[0], G.WEAPONS[0]); _dice(G.wanted == 2, N, "colpirne uno non dà una stella")
	G.wanted = 0
	for i in 1200: G.cc_tick(1 / 30.0)
	_dice(mx == 2 and G.cc.is_empty() and M[0].x_.fuori == 0, N, "scesi %d, a piedi ne restano %d" % [mx, G.cc.size()])
	G.cars.clear(); G.cars.append_array(auto0); G.paused = false
	_fatto.append("Arresto: 0, 80 e 10.000 €, armi, sportello, missione a metà, carabinieri a piedi (presa in %.1f s)" % presa)

# ------------------------------------------------------------------ 0.14.0: venti risse
func _risse() -> void:
	var posti: Array = []; var gente0: Array = G.peds.duplicate(); G.M1_step = 6; G.tel_carica({tel = {}})
	for i in 7: posti.append(["Piazza", null]); posti.append(["Strada", null])
	for c in ["hangar", "Taras", "Sa Figu Bianca"]:
		for p in G.POIS:
			if p.get("n", "") == c or p.get("custom", "") == c:
				if not p.get("int"): p.int = G.make_shop_interior(p)
				for i in 2: posti.append([str(p.n), p.int])
				break
	var strade: Array = G.POIS.filter(func(p) -> bool: return G.enterable(p) and G.porta_vera(p)); var durata := 0.0; var n := 0; var ko := 0; var via := 0
	for k in posti.size():
		if _stop: break
		var N: String = "Rissa %d, %s" % [k + 1, posti[k][0]]; var I = posti[k][1]; G.peds.clear(); G.wanted = 0; G.player.hp = 100.0; G.player.weapon = 0
		if I:
			I.talked = true; G.enter_interior(I, {x = G.POL_DOOR.x, y = G.POL_DOOR.y + 40})
			var prima := JSON.stringify(I.npcs.map(func(q) -> Array: return [q.x, q.y, q.get("seated", false)]))
			var cl: Array = I.npcs.filter(G._cliente); var ok := false
			for q in cl: if G.calca(q.x, q.y) and G.rissa_avvia(q.x, q.y): ok = true; break
			if not ok: _fatto.append("%s: poca gente per una rissa (%d persone, %d clienti)" % [posti[k][0], I.npcs.size(), cl.size()]); G.exit_interior(); continue
			posti[k].append(prima)
		else:
			var q := G.PXM * Vector2(30342 + randf() * 20, 25262 + randf() * 20); if posti[k][0] == "Strada": var pv = G.porta_vera(pick_(strade)); q = Vector2(pv.x, pv.y)
			q = G.debug_libero(q.x, q.y); _vai(q.x, q.y)
			if not G.rissa_prova(6 + randi() % 7): _problema(N, q.x, q.y, "non parte"); continue
		if k % 3 == 0: G.rissa.tu = true; G.rissa.primo = true  # una su tre contro il giocatore
		var R: Dictionary = G.rissa; var W: Array = R.P.duplicate(); var s := 0.0; var muro := 0; var mena := W.filter(func(w) -> bool: return w.r == "mena").size()
		var t1 := Time.get_ticks_msec()
		while G.rissa and s < 95:
			G.time += 1 / 30.0; s += 1 / 30.0; G.rissa_tick(1 / 30.0); G.player.hp = 100.0
			if not I: for p in G.peds: G.update_ped(p, 1 / 30.0)
			if int(s * 30) % 10 == 0:
				G.senza_npc = true
				for w in W: if not w.o.get("fuori") and not (G.int_free(w.o.x, w.o.y, 5) if I else not G.solid_at(w.o.x, w.o.y)): muro += 1
				G.senza_npc = false
			if Time.get_ticks_msec() - t1 > 12: await get_tree().process_frame; t1 = Time.get_ticks_msec()
		durata = maxf(durata, s); n += 1; ko += W.filter(func(w) -> bool: return w.hp <= 0).size(); via += W.size()
		_dice(s < 90 and G.rissa == null, N, "dopo %.0f s non è finita" % s); _dice(muro == 0, N, "%d volte qualcuno in un muro" % muro); _dice(mena >= 2, N, "combattono in %d" % mena)
		_dice(R.has("conto") and G.wanted == 1, N, "stelle: %d" % G.wanted)
		if not I: _dice(not W.any(func(w) -> bool: return w.o.state == "rissa" or w.o.state == "dead"), N, "qualcuno resta in rissa o muore")
		else:
			G.exit_interior(); _dice(JSON.stringify(I.npcs.map(func(q) -> Array: return [q.x, q.y, q.get("seated", false)])) == posti[k][2] and not I.npcs.any(func(q) -> bool: return q.has("rissa")), N, "al rientro il locale non è a posto")
	G.wanted = 0; G.peds.clear(); G.peds.append_array(gente0); G.DROPS.clear()
	_fatto.append("Risse: %d, la più lunga %.0f s, %d persone, %d finite a terra" % [n, durata, via, ko])
func pick_(a: Array): return a[randi() % a.size()]

# ------------------------------------------------------------------ 0.14.2: negozi e bar: si entra, si arriva al banco, si torna alla porta; quanto pesano i modelli
var _loc := {t = 0, c = 0, ms = 0.0, chi = "", monta = 0.0, quanti = 0, entra = 0.0, lenti = 0}
func _locali() -> void:
	var L: Array = G.POIS.filter(func(p) -> bool: return G.enterable(p))
	await _a_giro(L, "Locali", _locale)
	_fatto.append("Mobili veri in %d locali: al massimo %d triangoli (%s) e %d chiamate; preparati nel thread in %.0f ms al massimo, montati in %.1f ms; fotogramma peggiore subito dopo %.0f ms, %d locali oltre 30" % [_loc.quanti, _loc.t, _loc.chi, _loc.c, _loc.ms, _loc.monta, _loc.entra, _loc.lenti])
func _locale(p: Dictionary) -> void:
	if not p.get("int"): p.int = G.make_shop_interior(p)
	var I: Dictionary = p.int; var nome := str(p.n); var parla = I.get("talked"); I.talked = true; G.player.money = maxi(G.player.money, 1000)
	G.enter_interior(I, {x = p.x, y = p.y}); var p0 := Vector2(G.player.x, G.player.y); var g := 4.0
	var visti := {Vector2i.ZERO: 1}; var coda: Array[Vector2i] = [Vector2i.ZERO]; var i := 0  # tutti i punti dove si arriva a piedi dalla porta
	while i < coda.size():
		var c := coda[i]; i += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + d; var w := p0 + Vector2(n) * g
			if not visti.has(n) and w.x > 0 and w.y > 0 and w.x < I.w and w.y < I.h: visti[n] = 1; if G.int_free(w.x, w.y, 6): coda.append(n)
	for s in I.svc:
		if not coda.any(func(c: Vector2i) -> bool: return (p0 + Vector2(c) * g).distance_to(Vector2(s.x, s.y)) < 24): _problema(nome, s.x, s.y, "dalla porta non si arriva a «%s»" % s.get("label", ""))
	var t0 := Time.get_ticks_msec(); await get_tree().process_frame
	while (not G.c3d.in_int or not G.c3d.mobili_pronti()) and Time.get_ticks_msec() - t0 < 4000: await get_tree().process_frame
	var m = G.c3d.mob_ultimo
	if not G.c3d.in_int or not G.c3d.mobili_pronti(): _problema(nome, p0.x, p0.y, "i mobili 3D non arrivano")
	elif m and m.I == I:
		var q: Array = m.conto(); _loc.quanti += 1; _loc.c = maxi(_loc.c, q[1]); _loc.ms = maxf(_loc.ms, m.ms); _loc.monta = maxf(_loc.monta, m.monta)
		var mx := 0.0; var chi := ""
		for k in 10:
			var a := Time.get_ticks_usec(); await get_tree().process_frame; var t := (Time.get_ticks_usec() - a) / 1000.0
			if t > mx: mx = t; chi = "fotogramma %d: %s" % [k, G.perche(t)]
		_loc.entra = maxf(_loc.entra, mx); _loc.lenti += int(mx > 30)
		if mx > 30: print("AUTOPROVA lento: n. %d %s %.0f ms, %s" % [_loc.quanti, nome, mx, chi])
		if q[0] > _loc.t: _loc.t = q[0]; _loc.chi = nome
		if q[0] > 60000 or q[1] > 15: _problema(nome, p0.x, p0.y, "mobili troppo pesanti: %d triangoli, %d chiamate" % q)
	G.exit_interior(); if G.INT: _problema(nome, p.x, p.y, "non si esce")
	if parla == null: I.erase("talked")
	else: I.talked = parla
	await get_tree().process_frame

# ------------------------------------------------------------------ 5. porte: si raggiunge, si entra, si esce, fuori c'è la città
func _porte() -> void:
	var L: Array = [{kind = "studio"}]
	if cerca != "": L = []
	for p in G.POIS: if G.enterable(p) and G.porta_vera(p) and (cerca == "" or cerca in str(p.n)): L.append({kind = "poi", p = p})
	await _a_giro(L, "Porte", _porta)
func _porta(d: Dictionary) -> void:
	var st: bool = d.kind == "studio"; var nome: String = "Studio Podere 173" if st else str(d.p.n)
	var pv = (G.STUDIO_3D if G.STUDIO_3D.size() else G.STUDIO) if st else G.porta_vera(d.p)
	if not st and not d.p.get("int"): d.p.int = G.make_shop_interior(d.p)
	var I = G.STUDIO_INT if st else d.p.int
	if not I: _problema(nome, pv.x, pv.y, "non ha un interno"); return
	var p := Vector2(pv.x, pv.y)
	if not G.free_circle(p.x, p.y, 7): p = G.debug_libero(p.x, p.y)
	_vai(p.x, p.y)
	if not st and d.p.has("su3d"):  # 0.15.2: la porta del Teatro sta sopra i portici
		for T in G.TERRAZZE: if T.sopra(pv.x, pv.y): _vai(pv.x, pv.y); G.player.br = T; G.player.lv = 1
	if G.near_door() == null: _problema(nome, pv.x, pv.y, "davanti alla porta non si può stare (posto libero più vicino a %.1f m)" % (p.distance_to(Vector2(pv.x, pv.y)) / G.PXM)); return
	if not _alla_strada(p): _problema(nome, pv.x, pv.y, "la porta non si raggiunge a piedi dalla strada")
	if not await _citta(15000): _problema(nome, pv.x, pv.y, "davanti alla porta la città non compare"); return  # come giocando: si entra da un posto già caricato
	var parla = I.get("talked"); I.talked = true  # niente dialoghi d'ingresso
	G.player.money = maxi(G.player.money, 1000)  # l'Hangar si paga; alla fine i soldi tornano quelli di prima
	G.enter_door(d)
	if not G.INT: _problema(nome, pv.x, pv.y, "non si entra")
	else:
		if not G.int_free(G.player.x, G.player.y, 7): _problema(nome, pv.x, pv.y, "dentro si parte in un muro o in un mobile")
		await get_tree().process_frame; await get_tree().process_frame
		if not G.c3d.in_int: _problema(nome, pv.x, pv.y, "l'interno 3D non si vede")
		G.exit_interior()
		if G.INT: _problema(nome, pv.x, pv.y, "non si esce")
	if parla == null: I.erase("talked")
	else: I.talked = parla
	if not G.free_circle(G.player.x, G.player.y, 7): _problema(nome, G.player.x, G.player.y, "uscendo ci si trova in un muro")
	elif Vector2(G.player.x, G.player.y).distance_to(Vector2(pv.x, pv.y)) > 80: _problema(nome, G.player.x, G.player.y, "si esce a %.0f m dalla porta" % (Vector2(G.player.x, G.player.y).distance_to(Vector2(pv.x, pv.y)) / G.PXM))
	await get_tree().process_frame; await get_tree().process_frame
	if G.c3d.in_int or not await _citta(1000): _problema(nome, G.player.x, G.player.y, "fuori la città non si vede")
## aspetta (al massimo ms) il blocco 3D sotto il giocatore, acceso
func _citta(ms: int) -> bool:
	var C: Node3D = G.c3d; var k: int = floori(G.player.y / C.BLK) * 100000 + floori(G.player.x / C.BLK); var a := Time.get_ticks_msec()
	while not C.blocchi.has(k) and Time.get_ticks_msec() - a < ms: await get_tree().process_frame
	return C.blocchi.has(k) and (C.blocchi[k].n as Node3D).visible

# ------------------------------------------------------------------ rapporto
func _scrivi(sec: float) -> void:
	var s := "FURO %s · prova automatica · %s · %.0f s%s\n" % [Furo.VERSIONE, Time.get_datetime_string_from_system(false, true), sec, " · fermata con un tocco" if _stop else ""]
	s += "Fatto:\n  " + "\n  ".join(_fatto) + "\n"
	s += "OK: nessun problema\n" if _male.is_empty() else "Problemi: %d (coordinate in metri)\n  %s\n" % [_male.size(), "\n  ".join(_male)]
	rapporto = s; corto = s if _male.size() <= 12 else s.left(s.find(_male[12])) + "… (gli altri %d nel rapporto da condividere)\n" % (_male.size() - 12)
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f: f.store_string(s)
	print(s)
	G.banner("Prova automatica finita", "Tutto a posto" if _male.is_empty() else "%d problemi: tocca Condividi rapporto" % _male.size(), 2500)
func condividi() -> void: DisplayServer.clipboard_set(rapporto); G.banner("Rapporto copiato", "Incollalo in una chat o in una mail", 2500)
