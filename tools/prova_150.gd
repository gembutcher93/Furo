extends SceneTree
## 0.15.0, senza finestra: Godot --headless --path . --script res://tools/prova_150.gd -- [armi|arresto|caccia …]
var g: Node
var male := 0
func dillo(ok: bool, s: String) -> void: male += int(not ok); print("P150 ", "OK   " if ok else "MALE ", s)
func _initialize() -> void: avvia.call_deferred()
func avvia() -> void:
	g = root.get_node("G"); g.carica(); g._modo(true); g.cambia_modo(); g._prova = true; g.player.look = g.DEFAULT_LOOK.duplicate(); g.started = true; g.paused = false
	var A := OS.get_cmdline_user_args()
	if A.is_empty() or "armi" in A: _armi()
	if A.is_empty() or "arresto" in A: _arresto()
	for a in A: if a.begins_with("battute:"): _battute(int(a.substr(8)))
	if (A.is_empty() or "caccia" in A) and has_method("_caccia"): call("_caccia")
	print("P150 ", "TUTTO A POSTO" if male == 0 else "%d PROBLEMI" % male); quit(mini(male, 1))
func pulisci() -> void: g.foes.clear(); g.peds.clear(); g.cars.clear(); g.animals.clear(); g.cc.clear(); g.wanted = 0; g._sparo_t = -99.0
func nemico(x: float, y: float): var f = g.make_foe(x, y); f.hp = 1000.0; g.foes.append(f); return f
func metti(x: float, y: float, w: int) -> void:
	var P = g.player; P.x = x; P.y = y; P.lv = -1; P.weapon = w; P.atk_cd = 0.0; P.x_.ric = 0.0; P.x_.ferma = 9.0; P.in_car = null
	if g.WEAPONS[w].has("fuoco"): g.metti_carico(P, g.WEAPONS[w].k, g.WEAPONS[w].fuoco.cap)
func tiro(a: float) -> Dictionary: g.player.atk_cd = 0.0; g.player.x_.ferma = 9.0; return g.spara(g.player, a)
## un punto aperto: 25 m liberi e quasi piani verso est
func aperto() -> Vector2:
	for k in 4000:
		var v := Vector2(30300 + (k % 80) * 20 - 800, 25250 + (k / 80) * 20 + 500) * 10; var ok := true
		for i in range(-2, 30):
			for j in [-2, 0, 2]:
				var q := v + Vector2(i, j) * 10
				if g.solid_at(q.x, q.y) or absf(g.quota(q.x, q.y) - g.quota(v.x, v.y)) > 1.0: ok = false; break
			if not ok: break
		if ok: return v
	return Vector2.ZERO
func _armi() -> void:
	seed(7); pulisci(); var v := aperto(); dillo(v != Vector2.ZERO, "punto aperto trovato (%.0f, %.0f)" % [v.x / 10, v.y / 10]); var P = g.player
	metti(v.x, v.y, 2); var f = nemico(v.x + 150, v.y); var f2 = nemico(v.x + 180, v.y); var n := 0
	for i in 6: n += int(tiro(0).presi.size() == 1); f.x = v.x + 150; f.y = v.y; f2.x = v.x + 180; f2.y = v.y
	dillo(f.hp < 1000 and f2.hp == 1000, "in fila: preso solo il primo (%d colpi su 6)" % n); dillo(g.carico(P) == 0, "sei colpi sparati, tamburo vuoto")
	dillo(tiro(0).is_empty(), "a vuoto non spara")
	P.inv.colpi = 8; tiro(0); dillo(P.x_.ric > 0, "a vuoto parte la ricarica"); var t := 0.0
	while P.x_.ric > 0 and t < 5: g.arma_tick(P, .05); t += .05
	dillo(g.carico(P) == 6 and P.inv.colpi == 2, "ricaricati 6 in %.1f s, ne restano 2" % t)
	metti(v.x, v.y, 2); g.metti_carico(P, "revolver", 5); g.ricarica(P); g.set_weapon(0); P.inv.leppa = 1; g.set_weapon(1); g.arma_tick(P, 9); dillo(int(P.inv.colpi) == 2, "cambiando arma la ricarica si ferma")
	P.inv.erase("colpi"); metti(v.x, v.y, 2); g.metti_carico(P, "revolver", 0); dillo(tiro(0).is_empty() and P.x_.ric == 0.0, "senza munizioni non spara e non ricarica")
	# auto in mezzo
	metti(v.x, v.y, 2); var h0: float = f.hp; var c = g.make_car(v.x + 75, v.y, PI / 2, ""); g.cars.append(c); g.player.x_.ferma = 9.0
	n = 0; for i in 6: n += int(tiro(0).presi.is_empty())
	dillo(n == 6 and f.hp == h0, "l'auto ferma i colpi"); dillo(g.mira_auto(P, 0.0) == null, "dietro l'auto la mira veloce non lo prende"); g.cars.clear()
	# muretto basso e muro alto
	g.add_solid(g.box_poly(v.x + 60, v.y, PI / 2, 100, 4), .9); _rifai(); n = 0; metti(v.x, v.y, 2); for i in 6: n += tiro(0).presi.size(); f.x = v.x + 150; f.y = v.y
	dillo(g.solid_at(v.x + 60, v.y) and n >= 4, "sopra il muretto da 90 cm passa (%d su 6)" % n)
	g.add_solid(g.box_poly(v.x + 90, v.y, PI / 2, 100, 4)); _rifai(); metti(v.x, v.y, 2); n = 0; for i in 6: n += tiro(0).presi.size(); f.x = v.x + 150; f.y = v.y
	dillo(n == 0, "il muro alto ferma tutto"); P.x_.ferma = 9.0
	var p0: Dictionary = {}; metti(v.x, v.y, 2); p0 = tiro(0); dillo(p0.punti[0].cosa == "muro" and absf(p0.punti[0].x - v.x - 90) < 8, "il segno sta sul muro (%.1f m)" % ((p0.punti[0].x - v.x) / 10))
	metti(v.x, v.y, 1); P.a = 0; f.x = v.x + 30; f.y = v.y; f2.x = v.x + 32; f2.y = v.y + 6; h0 = f.hp; var h2: float = f2.hp; P.inv.leppa = 1; g.attack(); dillo(f.hp < h0 and f2.hp == h2, "la leppa ne prende uno")
	metti(v.x, v.y, 5); f.x = v.x + 30; f.y = v.y; f2.x = v.x + 32; f2.y = v.y + 6; h0 = f.hp; h2 = f2.hp; g.attack(); dillo(f.hp < h0 and f2.hp < h2, "la catena ne prende due")
	# palazzi e muraglioni veri
	pulisci(); var male_ := 0; var prove := 0
	for F in g.BH_LISTA if "BH_LISTA" in g else _case():
		var bb: PackedFloat32Array = F.bb; var y: float = (bb[1] + bb[3]) / 2; var x: float = bb[0] - 60
		if g.solid_at(x, y): continue
		g.foes.clear(); nemico(bb[2] + 30, y); metti(x, y, 2); var w := (bb[2] - bb[0])
		if w > 200 or w < 60 or not g.solid_at((bb[0] + bb[2]) / 2, y): continue
		prove += 1; male_ += int(not tiro(0).presi.is_empty())
		if prove >= 40: break
	dillo(prove >= 20 and male_ == 0, "%d palazzi veri, %d attraversati" % [prove, male_])
	prove = 0; male_ = 0; var su := 0
	for M in g.TMU:
		if not M.s: continue
		for j in M.p.size() / 5 - 1:
			var k: int = j * 5; var a := Vector2(M.p[k], M.p[k + 1]) * 10; var b := Vector2(M.p[k + 5], M.p[k + 6]) * 10
			if M.p[k + 3] - M.p[k + 2] < 2.6 or M.p[k + 8] - M.p[k + 7] < 2.6 or a.distance_to(b) < 20: continue
			var o := (b - a).orthogonal().normalized() * 40; var m := (a + b) / 2; if g.quota(m.x + o.x, m.y + o.y) > g.quota(m.x - o.x, m.y - o.y): o = -o
			var q := m + o  # sotto
			if g.solid_at(q.x, q.y) or g.solid_at(m.x - o.x, m.y - o.y) or g.quota(m.x - o.x, m.y - o.y) - g.quota(q.x, q.y) < 2.4: continue
			g.foes.clear(); nemico(m.x - o.x * 1.5, m.y - o.y * 1.5); metti(q.x, q.y, 2); prove += 1; male_ += int(not tiro((-o).angle()).presi.is_empty()); break
		if prove >= 60: break
	dillo(prove >= 20 and male_ <= prove / 20, "%d muraglioni da sotto, %d attraversati" % [prove, male_])
	# 0.15.1: un tronco ferma il colpo, un cespuglio no
	pulisci(); var tr := 0; var trp := 0; var ce := 0; var cep := 0
	for cy in range(int(g.ZONA.y / g.CS) - 1, int(g.ZONA.y / g.CS) + 2): for cx in range(int(g.ZONA.x / g.CS) - 1, int(g.ZONA.x / g.CS) + 2):
		g.alberi_ora(cx, cy); var T: Dictionary = g.tree_cells[g.gi(cx, cy)]
		for i in range(0, T.trees.size(), 4):
			var q := Vector2(T.trees[i], T.trees[i + 1]); var bosco: bool = T.trees[i + 3] != 1; if tr >= 40 and bosco or ce >= 40 and not bosco: continue
			var da := q - Vector2(40, 0); var aa := q + Vector2(40, 0); if g.solid_at(da.x, da.y) or g.trunk_hit(da.x, da.y, 7) or absf(g.quota(da.x, da.y) - g.quota(aa.x, aa.y)) > .8: continue
			if not bosco and g.tronco_davanti(da.x, da.y, Vector2.RIGHT, 80) < INF: continue
			g.foes.clear(); nemico(aa.x, aa.y); metti(da.x, da.y, 2); var R := tiro(0)
			if bosco: tr += 1; trp += int(R.presi.is_empty() and g.mira_auto(P, 0.0) == null)
			else: ce += 1; cep += int(R.presi.size() > 0)
	dillo(tr > 10 and trp >= tr - 2, "%d tronchi su %d fermano il colpo" % [trp, tr]); dillo(ce > 5 and cep >= ce * .8, "%d cespugli su %d lo lasciano passare" % [cep, ce])
	pulisci(); metti(v.x, v.y, 4); P.inv.doppietta = 1; var t0 := Time.get_ticks_usec(); for i in 20: g.metti_carico(P, "doppietta", 2); tiro(PI)
	print("P150 doppietta a vuoto: %.2f ms a colpo" % ((Time.get_ticks_usec() - t0) / 20000.0))
	g.mira = {a = 0.0, annulla = false}; t0 = Time.get_ticks_usec(); for i in 50: g.mira_punto()
	print("P150 linea di mira: %.2f ms" % ((Time.get_ticks_usec() - t0) / 50000.0)); g.mira = null
	# un avversario guidato dal gioco usa le stesse funzioni
	pulisci(); metti(v.x + 50, v.y - 60, 0); var e = nemico(v.x, v.y - 60); e.weapon = 4; e.inv = {cartucce = 4}; g.metti_carico(e, "doppietta", 2); var hp: float = P.hp; P.in_car = null
	var b2 = g.mira_auto(e, 0.0); dillo(b2 != null and is_same(b2[0], P), "un avversario prende di mira il giocatore"); g.spara(e, 0.0); dillo(P.hp < hp and g.carico(e) == 1 and int(e.inv.cartucce) == 4, "e gli spara coi suoi colpi (%.0f danni)" % (hp - P.hp)); P.hp = 100.0
	# in paese
	pulisci(); metti(30311 * 10, 25250 * 10, 2); var p = g.make_ped(P.x + 100, P.y); p.state = "walk"; g.peds.append(p); tiro(PI / 2); dillo(g.wanted == 2 and p.state == "flee", "in piazza la gente scappa e si muovono i carabinieri (%d stelle)" % g.wanted); pulisci()
func _case() -> Array:
	var out := []; for k in g.bgrid: for F in g.bgrid[k]: if Vector2(F.bb[0] - 303110, F.bb[1] - 252730).length() < 6000: out.append(F)
	return out
func _rifai() -> void: g._celle.clear(); for k in g._fini.size(): g._fini[k].clear()
func _arresto() -> void:
	pulisci(); var P = g.player; P.inv = {panino = 2}; for W in g.WEAPONS: if W.k != "" and not W.has("gioco"): g.add_item(W.k)
	P.inv.colpi = 20; P.inv.cartucce = 10; P.money = 2000; P.weapon = 4; g.sequestro = []; g.after_respawn("ARRESTATO")
	dillo(P.inv.keys().filter(func(k): return g.arma_i(k) > 0) == ["leppa"] and int(P.inv.panino) == 2, "arresto: resta solo la leppa (%s)" % ", ".join(P.inv.keys()))
	dillo(not P.inv.has("colpi") and not P.inv.has("cartucce") and g.carico(P) == 0, "via anche le munizioni"); dillo(g.sequestro == ["revolver", "resolza"] and g.verbale.armi.size() == 6, "allo sportello revolver e resolza, sei armi nel verbale"); g.verbale = {}
	var s := {m1 = 6, weapon = 2, inv = {leppa = 1, revolver = 1, panino = 3}, money = 77, tel = {}}; g.tel_carica(s); P.inv = s.inv; P.weapon = 2
	dillo(g.carico(P) == 6 and int(P.inv.colpi) == 12 and int(P.inv.panino) == 3, "salvataggio 0.14: il revolver si apre carico, con 12 colpi di scorta")
	var d := {}; P.x_.carico = {revolver = 3}; g.salva_extra(d); d.inv = P.inv; d = JSON.parse_string(JSON.stringify(d)); g.tel_carica(d); dillo(g.carico(P) == 3 and int(P.inv.colpi) == 12, "salvato e riaperto: 3 colpi nel tamburo, niente regali")
	P.money = 1000; P.inv = {}; for i in g.ARMERIA.size(): g.compra_arma(i)
	dillo(P.money == 1000 - 570 and g.has_item("doppietta") and int(P.inv.cartucce) == 10 and int(P.inv.colpi) == 12, "armeria: comprato tutto per 570 €"); g.compra_arma(0); dillo(P.money == 430, "la stessa arma due volte no"); P.money = 10; g.compra_arma(4); dillo(P.money == 10, "senza soldi no")

# ------------------------------------------------------------------ caccia
func _bar() -> Dictionary:
	for p in g.POIS:
		if g.enterable(p) and g.shop_kind(p) == "bar" and p.get("custom", "") == "": p.door = g.door_of(p); p.int = _crea(p); return p
	return {}
## la pianta senza il disegno (senza finestra non c'è dove dipingere)
func _crea(p: Dictionary) -> Dictionary: var old := {name = p.n, svc = []}; var PL = g.PIANTE.get(p.n); return g.planned_interior(p, old, PL) if PL else g.gen_interior(p, old)
## gioca la battuta a passi da 1/60: ferma alla posta, punta l'animale più vicino con un po' di ritardo e di errore
func _gioca(bravo: float, corre := 0, fermo := -1) -> Dictionary:  # fermo = resta sempre a quella posta; -1 = va dove chiamano; corre 2 = corre attorno
	var P = g.player; var C: Dictionary = g.caccia; var n := 0; var mira_t := 0.0; var visti := {}; var uno := {min = 1e9, peg = 0.0, vicini = 0, fermi = 0, varchi = 0, tempi = C.prog.map(func(e) -> float: return e.t)}; var mio := maxi(fermo, 0) if fermo >= 0 else 1; var gr := {}; var mg := {}; var stop := {}
	while C.fase in ["vai", "caccia"] and n < 60 * 320:
		n += 1; var dt := 1.0 / 60; g.dlg_open = false; var t0 := Time.get_ticks_usec()
		if fermo < 0: for j in 3: if C.acceso[j] > C.t and C.acceso[j] - C.t > 15: mio = j
		var qui := Vector2(P.x, P.y); var m: Vector2 = C.poste[mio] - qui; g.joy_mag = 0.0
		if corre == 2 and C.fase == "caccia": m = Vector2.from_angle(n * .02); g.joy_x = m.x; g.joy_y = m.y; g.joy_mag = 1.0
		elif m.length() > 18: m = m.normalized(); g.joy_mag = .82; g.joy_x = m.x * .82; g.joy_y = m.y * .82
		g.update(dt)
		uno.peg = maxf(uno.peg, (Time.get_ticks_usec() - t0) / 1000.0)
		for a in g.animals: if a.state != "dead":
			visti[a] = a.type; gr[a.x_.g] = true; var l := Vector2(a.x - P.x, a.y - P.y).length()
			if l < 300: mg[a.x_.g] = true
			if a.type != "partridge" and C.fase == "caccia": uno[a] = minf(uno.get(a, 1e9), Vector2(a.x, a.y).distance_to(a.x_.p))
			var v: Array = stop.get_or_add(a, [Vector2(a.x, a.y), 0.0])
			if (v[0] as Vector2).distance_to(Vector2(a.x, a.y)) > 8: v[0] = Vector2(a.x, a.y); v[1] = 0.0
			else: v[1] += dt; if v[1] > 2.0 and a.state == "corsa": uno.fermi += 1; v[1] = -99.0
		if C.fase == "caccia" and n % 30 == 0: for c in g.compagni: for p: Vector2 in C.poste: if absf((Vector2(c.x, c.y) - p).dot(C.u)) < 70 and C.t > 15: uno.varchi += 1
		uno.corre = maxf(uno.get("corre", 0.0), C.corre)
		if C.fase != "caccia" or corre: continue
		var b = null; var bd := 290.0
		for a in g.animals:
			var d := Vector2(a.x - P.x, a.y - P.y).length()
			if a.state != "dead" and d < bd: bd = d; b = a
		if b == null: mira_t = 0.0; continue
		mira_t += dt
		if mira_t > .7 and P.atk_cd <= 0 and P.x_.get("ric", 0.0) <= 0 and g.in_vista(P, [b, "animale", 6.0, .6]):
			var R: Dictionary = g.spara(P, atan2(b.y - P.y, b.x - P.x) + randfn(0, bravo)); mira_t = .25 if R.size() else .0
	for k in visti: uno[visti[k]] = uno.get(visti[k], 0) + 1
	uno.t = n / 60.0; uno.gruppi = gr.size(); uno.vicini = mg.size(); return uno
## 0.15.1: una fetta di battute simulate: -- battute:0/3 (cinque per fetta, sei fette). Tiratore medio, uno su tre quasi perfetto
func _battute(k0: int) -> void:
	pulisci(); var P = g.player; P.inv = {leppa = 1}; P.weapon = 1; P.x_.carico = {}; P.lv = -1; P.in_car = null; P.x = 303000.0; P.y = 252500.0; g.INT = null
	for k in range(k0 * 5, k0 * 5 + 5):
		seed(1000 + k); g.caccia_arriva(); g.caccia.fase = "vai"; g.caccia.t = 0.0; var C: Dictionary = g.caccia; var te: Array = C.prog.map(func(e) -> float: return e.t); var bravo: float = [.05, .02, .09][k % 3]; var fermo := 1 if k % 10 == 9 else (0 if k % 10 == 8 else -1)
		var U := _gioca(bravo, 0, fermo); print("BATT %d tiro %.2f %s: %.0f s, passaggi %d, visti da vicino %d, presi %s, loro %d, vuoto %d, paga %d, richiami %d, fermi %d, compagni nei varchi %d, ultimo a %.0f s, peggiore %.1f ms" % [k, bravo, "fermo" if fermo >= 0 else "gira", U.t, te.size(), U.vicini, C.presi, C.loro, C.sprechi, g.paga_di(C), C.richiami, U.fermi, U.varchi, te[-1], U.peg])
		g.dlg_open = false; g.dlg_queue = []; g.caccia_annulla()
func _caccia() -> void:
	pulisci(); seed(11); var P = g.player; var bar := _bar(); dillo(bar.size() > 0, "c'è un bar dove provare"); P.inv = {leppa = 1, mirto = 2}; P.weapon = 1; P.x_.carico = {}; P.money = 100; P.lv = -1; P.in_car = null
	g.caccia_st = {giorno = "", n = 0}; P.x = bar.x; P.y = bar.y; g.enter_door({kind = "poi", p = bar}); var I = g.INT; g._gruppo_via(); var n0: int = I.npcs.size(); print("P150      ", I.name, " tipo ", I.get("kind"))
	dillo(g.gruppo_metti(I) and I.npcs.size() == n0 + 3, "tre cacciatori nel bar"); P.x = g._gruppo.x; P.y = g._gruppo.y; g.osp_act(); dillo(g.ACT != null and g.ACT.label == "PARLA", "si parla con loro")
	g.caccia_invito(); g.dlg_open = false; g.dlg_queue = []; g._gruppo.invito = true; g.osp_act(); dillo(g.ACT.label == "VADO A CACCIA", "invito, poi si parte")
	var bar_n := 0; var ok_n := 0
	for p in g.POIS:
		if g.enterable(p) and g.shop_kind(p) == "bar" and p.get("custom", "") == "":
			bar_n += 1; if not p.get("int"): p.int = _crea(p)
			g._gruppo_via(); ok_n += int(g.gruppo_metti(p.int))
	g._gruppo_via(); print("P150      bar: %d, con posto per i cacciatori %d" % [bar_n, ok_n]); dillo(ok_n * 10 >= bar_n * 8, "i cacciatori ci stanno quasi ovunque")
	# la posta
	var t0 := Time.get_ticks_msec(); var po: Array = g.caccia_posto(); print("P150      posta a %.0f m dal centro, quota %.0f, %d ms" % [(po[0] as Vector2).distance_to(g.ZONA) / 10, g.quota(po[0].x, po[0].y), Time.get_ticks_msec() - t0])
	# otto battute intere: quattro brave, quattro scarse
	var paghe: Array = []; var bar_x: float = P.x; var tot := {}
	for k in 2:
		seed(100 + k); g.caccia_arriva(); dillo(g.owned(4) and g.carico(P) == 2, "doppietta prestata e carica") if k == 0 else null
		g.caccia.fase = "vai"; g.caccia.t = 0.0; var U := _gioca(.02 if k < 1 else .09); var C: Dictionary = g.caccia; var paga: int = g.paga_di(C)
		print("P150      battuta %d: %.0f s, presi %s, compagni %d, a vuoto %d, paga %d €, animali %s, hp %.0f, update peggiore %.1f ms" % [k, U.t, C.presi, C.loro, C.sprechi, paga, [U.get("hare", 0), U.get("partridge", 0), U.get("boar", 0)], P.hp, U.peg])
		paghe.append(paga); var m0: int = P.money
		if k == 0: dillo(C.fase == "fine" and U.t > 180 and U.t < 300, "dura %.1f minuti" % (U.t / 60))
		g.dlg_open = false; g.dlg_queue = []; g.caccia_paga(paga, "")
		if k == 0: dillo(is_same(g.INT, I) and absf(P.x - bar_x) < 1 and P.money == m0 + paga, "di nuovo al bar, pagato"); dillo(not g.has_item("doppietta") and not P.inv.has("cartucce") and P.weapon == 1 and int(P.inv.mirto) == 2 and g.animals.is_empty(), "le mie cose come prima, doppietta restituita"); dillo(g.tel.msg.has("bobore"), "messaggio sul cellulare"); dillo(g.caccia_st.giorno == g.oggi(), "una al giorno")
	dillo(paghe[0] >= 110, "una buona battuta arriva a 120 € (%s)" % [paghe])
	# con la mia doppietta: uso le mie cartucce
	P.inv.doppietta = 1; P.inv.cartucce = 20; g.metti_carico(P, "doppietta", 1); g.caccia_arriva(); dillo(g.carico(P) == 1 and int(P.inv.cartucce) == 20, "con la mia uso le mie"); P.inv.cartucce = 15; g.caccia_annulla(); dillo(int(P.inv.cartucce) == 15 and g.has_item("doppietta"), "mi restano 15 cartucce"); P.inv.erase("doppietta"); P.inv.erase("cartucce")
	# di corsa: gli animali girano al largo
	var med := []
	for q in [1, 2]:
		seed(5); g.caccia_annulla(); g.caccia_arriva(); g.caccia.fase = "vai"; var U2 := _gioca(.02, q); var so := 0.0; var nn := 0
		for z in U2: if z is Object: nn += 1
		for z in U2: if z is Object and U2[z] < 80: so += 1000.0  # passati entro 8 m
		med.append(so / 10.0 / maxi(nn, 1))
	g.caccia_annulla(); dillo(med[1] < med[0] * .6, "correndo passano più al largo: entro 8 m il %.0f%%, da fermi il %.0f%%" % [med[1], med[0]])
	# verso i compagni
	seed(6); g.caccia_arriva(); var C2: Dictionary = g.caccia; C2.fase = "caccia"; P.x = C2.posta.x; P.y = C2.posta.y
	for c in g.compagni: c.x = c.x_.posta.x; c.y = c.x_.posta.y
	var v := Vector2(g.compagni[1].x - P.x, g.compagni[1].y - P.y); g.time += 1; P.atk_cd = 0.0; dillo(g.spara(P, v.angle()).is_empty() and C2.richiami == 1 and g.carico(P) == 2, "verso Mialinu: colpo fermato e richiamo"); g.spara(P, v.angle()); dillo(C2.richiami == 1, "subito dopo non conta due volte")
	C2.t += 5; g.spara(P, v.angle()); dillo(C2.fase == "fine", "la seconda volta finisce"); g.dlg_open = false; g.dlg_queue = []; var s0: int = P.money; g.caccia_paga(0, ""); dillo(P.money == s0 and is_same(g.INT, I), "senza paga, al bar")
	# allontanarsi, interruzioni
	g.caccia_arriva(); g.caccia.fase = "caccia"; P.x = g.caccia.posta.x + 1300; P.y = g.caccia.posta.y; g.osp_tick(.016); dillo(Vector2(P.x, P.y).distance_to(g.caccia.posta) < 60, "troppo lontano: ti riportano"); dillo(g.write_save(), "salvare in battuta non scrive"); g.crime(2); dillo(g.wanted == 0, "niente carabinieri in montagna")
	s0 = P.money; g.esci_al_menu(); g.hide_menu(); g.started = true; dillo(g.caccia == null and P.money == s0 and not g.has_item("doppietta") and g.cani.is_empty(), "uscita dal menu in mezzo: tutto come prima")
	g.INT = I; P.x = bar_x; g.caccia_arriva(); g.caccia.fase = "caccia"; g.game_over("IN OSPEDALE"); dillo(g.caccia.fase == "via" and P.hp == 100, "a terra: si torna al bar"); g.caccia_paga(0, ""); dillo(P.money == s0 and is_same(g.INT, I), "e non perdi niente")
	g.caccia_arriva(); g.tel_carica({m1 = 6, tel = {}, caccia = {giorno = "2020-01-01", n = 3}}); dillo(g.caccia == null and g.caccia_st.n == 3, "caricare un salvataggio in mezzo"); g.exit_interior() if g.INT else null
