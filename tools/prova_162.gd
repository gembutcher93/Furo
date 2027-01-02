extends "res://tools/prova_144.gd"
## 0.16.2, senza finestra: Godot --headless --path . --script res://tools/prova_162.gd -- [consumo|soldi|soccorso|salva|posti …]
func avvia() -> void:
	g = root.get_node("G"); g.carica(); g._modo(true); g.cambia_modo(); g._prova = true; var t := Time.get_ticks_msec()
	g.started = true; g.M1_step = 6; g.player.look = g.DEFAULT_LOOK.duplicate(); g.tel_carica({}); g.LS = g.LS.duplicate(true); g.LS.furo_benzina = true
	for a in OS.get_cmdline_user_args(): call("_" + a)
	print("P162 %s in %.0f s" % ["TUTTO A POSTO" if male == 0 else "%d PROBLEMI" % male, (Time.get_ticks_msec() - t) / 1000.0]); quit(mini(male, 1))
func macchina(modello := "panda", q := Vector2(303300, 252600)):
	var c = g.make_car(q.x, q.y, 0, "", "#aa3333"); c.model = modello; g.cars.append(c); g.player.in_car = c; g.player.x = c.x; g.player.y = c.y; return c
func _consumo() -> void:
	for z in [["panda", 35.0], ["ape", 25.0], ["furgone", 40.0], ["pickup", 40.0]]:
		var c = macchina(z[0]); c.x_.benzina = 1.0; var km := 0.0; var avvisi := 0; var ris := 0.0; g.notif_q.clear(); g.notif = null; c.sp = 100.0
		while c.x_.benzina > 0 and km < 60:
			g.consuma(c, 10.0); km += .01
			if g.notif_q.size(): avvisi += g.notif_q.size(); ris = km; g.notif_q.clear()
		dillo(absf(km - z[1]) < .05 and avvisi == 1 and absf(z[1] - ris - 8) < .05, "%s: %.2f km con un pieno, %d avviso a %.2f km dalla fine" % [z[0], km, avvisi, km - ris])
	var c = macchina(); c.x_.benzina = 1.0; c.sp = c.max * .9; g.consuma(c, 10000); dillo(absf(35 * (1 - c.x_.benzina) - 13) < .01, "a tutta velocità 10 km ne costano 13")
	# con la fisica vera: consuma quello che si muove, da fermi niente, a secco si ferma e sterza ancora
	c = macchina(); c.x_.benzina = .5; var b0 := Vector2(c.x, c.y); g.step_car(c, {throttle = 0.0, steer = 0.0, hand = true}, .016); var mosso := Vector2(c.x, c.y).distance_to(b0) / 10; dillo(absf((.5 - c.x_.benzina) * 35000 - mosso) < .01, "senza gas consuma solo i metri che rotola (%.3f m)" % mosso)
	c.x_.benzina = .5; var x0 := Vector2(c.x, c.y); for i in 60: g.step_car(c, {throttle = 1.0, steer = 0.0, hand = false}, .016)
	dillo(c.x_.benzina < .5 and x0.distance_to(Vector2(c.x, c.y)) > 20, "si muove di %.0f m e consuma %.0f m" % [x0.distance_to(Vector2(c.x, c.y)) / 10, (.5 - c.x_.benzina) * 35000])
	c.x_.benzina = 0.0; c.vx = 200; c.vy = 0; c.a = 0
	for i in 900: g.step_car(c, {throttle = 1.0, steer = 0.0, hand = false}, .016)
	dillo(Vector2(c.vx, c.vy).length() < 8, "a secco, col gas premuto, si ferma (%.1f px/s)" % Vector2(c.vx, c.vy).length())
	# quando non conta
	c.x_.benzina = .5; g.M1_step = 2; dillo(not g.consuma_ora(c), "nella missione 1 non consuma"); g.M1_step = 6; dillo(g.consuma_ora(c), "fuori dalle missioni sì")
	g.prove.autoprova = true; dillo(not g.consuma_ora(c), "nelle prove no"); g.prove.erase("autoprova"); g.LS.furo_benzina = false; dillo(not g.consuma_ora(c) and g.benzina_hud().is_empty(), "spenta dalle Impostazioni no"); g.LS.furo_benzina = true
	g.player.in_car = null; dillo(not g.consuma_ora(c), "le auto non guidate no")
	var v := {}; for i in 40: var d = g.make_car(0, 0, 0, "traffic"); var b: float = g.benzina_di(d); v[b] = 1; if b < .35 or b > .9 or b != g.benzina_di(d): dillo(false, "valore iniziale %f" % b)
	dillo(v.size() > 30, "auto prese in strada: valori diversi tra 0,35 e 0,9, sempre uguali per la stessa auto")
func riempi(c, soldi: int) -> void:
	g.player.money = soldi; g._pieno_premi(); var n := 0
	while g.pieno and n < 2000: g.pieno_passo(.016); n += 1
func _soldi() -> void:
	var P: Dictionary = g.POMPE[0]; var c = macchina("panda", Vector2(P.x, P.y) + Vector2(25, 0)); c.x_.benzina = 0.0; riempi(c, 100); dillo(c.x_.benzina == 1.0 and g.player.money == 60, "pieno da vuoto: restano %d € su 100" % g.player.money)
	c.x_.benzina = 0.0; riempi(c, 10); dillo(absf(c.x_.benzina - .25) < .001 and g.player.money == 0, "con 10 €: serbatoio %.3f, soldi %d" % [c.x_.benzina, g.player.money])
	c.x_.benzina = .5; riempi(c, 0); dillo(c.x_.benzina == .5 and g.pieno == null, "senza soldi non parte")
	c.x_.benzina = .2; g.player.money = 50; g._pieno_premi(); for i in 60: g.pieno_passo(.016)
	c.vx = 90; g.pieno_passo(.016); c.vx = 0; var m: int = g.player.money; dillo(g.pieno == null and m < 50 and m > 40 and c.x_.benzina > .25, "se riparti si ferma e hai pagato quello che hai messo (%d €)" % (50 - m))
	g.ACT = null; dillo(g.osp_act() and g.ACT.label == "BENZINA", "fermo alla pompa: pulsante BENZINA")
	g.player.money = 14; dillo(not g.compra_tanica(), "tanica: con 14 € no"); g.player.money = 20; dillo(g.compra_tanica() and g.player.money == 5 and not g.compra_tanica(), "tanica comprata, una sola per volta")
	c.x_.benzina = 0.0; g._mia = c; g.player.in_car = null; g.player.x = c.x + 20; g.player.y = c.y; g.osp_act(); dillo(g.ACT.label == "VERSA", "accanto all'auto: VERSA"); g.ACT.fn.call(); dillo(absf(g.km_rimasti(c) - 8) < .01 and not g.player.inv.has("tanica"), "tanica versata: %.1f km" % g.km_rimasti(c))
func _soccorso() -> void:
	for soldi in [100, 12]:
		var c = macchina(); c.x_.benzina = 0.0; g.player.money = soldi; g.benz.debito = 0; g.player.in_car = null; g.player.x = c.x + 20; g._mia = c; g.dlg_open = false; var ok: bool = g.chiama_soccorso(); g.dlg_open = false; var t := 0.0; var dist := INF
		while g.soccorso and t < 200:
			g._soccorso_passo(.033); t += .033
			if g.soccorso and g.soccorso.fase == "versa": dist = minf(dist, Vector2(g.soccorso.v.x - c.x, g.soccorso.v.y - c.y).length() / 10)
			if absf(g.km_rimasti(c) - 8) < .01 and t < 1e5 and not c.x_.has("_t"): c.x_._t = t
		dillo(ok and absf(g.km_rimasti(c) - 8) < .01 and c.x_.get("_t", 999) < 75 and dist < 20, "soccorso: rifornita dopo %.0f s, furgone a %.0f m, finito dopo %.0f s" % [c.x_.get("_t", 999), dist, t])
		dillo(g.player.money == maxi(0, soldi - 30) and g.benz.debito == maxi(0, 30 - soldi) and not g.cars.any(func(o): return o.ai == "soccorso"), "con %d €: restano %d €, debito %d €, il furgone è andato via" % [soldi, g.player.money, g.benz.debito])
	g.give_money(50, "prova"); dillo(g.benz.debito == 0 and g.player.money == 32, "il primo incasso paga il debito: %d €" % g.player.money)
	var c2 = macchina(); c2.x_.benzina = .9; g._mia = c2; dillo(not g.chiama_soccorso() and g.soccorso == null, "col serbatoio pieno non vengono")
func _salva() -> void:
	var c = macchina("furgone"); c.x_.benzina = .42; g.benz.debito = 7; var d := {}; g.salva_extra(d); var j: Dictionary = JSON.parse_string(JSON.stringify(d))
	dillo(absf(j.benz.auto.b - .42) < .001 and j.benz.auto.m == "furgone" and j.benz.debito == 7, "salvataggio: %s" % j.benz)
	g.cars.clear(); g.player.in_car = null; g.tel_carica(j); dillo(g.benz.debito == 7 and absf(g.benz.auto.b - .42) < .001, "ricaricato")
	g.LS[g.SAVE_KEY] = {look = {}, name = "Prova", m1 = 6, money = 5, inv = {}, pos = {x = c.x + 40, y = c.y}, at = 1.0, tel = j.tel, benz = j.benz}; g.menu_continua()
	dillo(g._mia != null and g._mia.model == "furgone" and absf(g.benzina_di(g._mia) - .42) < .001, "Continua: il furgone è dov'era con la sua benzina")
	g.cars.clear(); g._mia = null; g.LS[g.SAVE_KEY] = {look = {}, name = "Vecchio", m1 = 6, money = 5, inv = {}, pos = {x = c.x, y = c.y}, at = 1.0}; g.menu_continua(); var v = macchina()
	dillo(g.benzina_di(v) == 1.0 and g.benz.debito == 0, "salvataggio vecchio: la prima auto ha il pieno")
## ogni distributore: le due corsie dell'isola sono larghe 3,5 m, tre sagome passano nei due versi, e da ogni capo si arriva alla strada
func _posti() -> void:
	for s in g.DISTR:
		var guai := []; var buone := 0
		for zi in s.iso.size() * s.get("ie", [0.0]).size():
			var v: float = s.iso[zi % s.iso.size()]; var e0: float = s.get("ie", [0.0])[zi / s.iso.size()]; var h: float = g.isola_l(s) / 2
			for l: float in ([s.solo] if s.has("solo") else [-1.0, 1.0]):
				var w: float = v + l * 2.3; var ok := true
				for i in range(int((e0 - h) * 5), int((e0 + h) * 5) + 1):
					for k in 15: var q: Vector2 = g.di(s, i * .2, v + l * (.55 + .25 * k)); if g.solid_at(q.x, q.y): ok = false; if guai.size() < 4: guai.append("corsia %.1f a e=%.1f v=%.1f" % [w, i * .2, v + l * (.55 + .25 * k)])
					for m in ["panda", "furgone", "pickup"]:
						var M: Array = g.MODELS[m]
						for a in [[1, 1], [1, -1], [-1, 1], [-1, -1], [1, 0], [-1, 0], [0, 1], [0, -1]]: var q: Vector2 = g.di(s, i * .2 + a[0] * M[0] / 20.0, w + a[1] * M[1] / 20.0); if g.car_blocked(q.x, q.y): ok = false; if guai.size() < 4: guai.append("%s e=%.1f v=%.1f" % [m, i * .2, w])
				for k: float in [-1.0, 1.0]:
					var st: Vector2 = g.di(s, e0 + k * h, w); var da := {Vector2i.ZERO: 1}; var coda := [Vector2i.ZERO]; var i := 0; var arr := false
					while i < coda.size() and i < 9000 and not arr:
						var c: Vector2i = coda[i]; i += 1; var z := st + Vector2(c) * 6
						arr = g.on_drive_road_at(z.x, z.y)
						for e in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
							if da.has(c + e): continue
							var n := st + Vector2(c + e) * 6; var lib := true
							for a in 8: lib = lib and not g.car_blocked(n.x + cos(a * PI / 4) * 12, n.y + sin(a * PI / 4) * 12)
							if lib: da[c + e] = 1; coda.append(c + e)
					if not arr: ok = false; guai.append("dal capo %d non si arriva alla strada" % k)
				buone += int(ok)
		var att: int = s.iso.size() * s.get("ie", [0.0]).size() * (1 if s.has("solo") else 2); dillo(buone == att, "%s: %d corsie buone su %d %s" % [s.id, buone, att, guai.slice(0, 5)])
	for s in g.DISTR:
		for z in [["chiosco", s.get("ch"), s.get("chl", 2.4), s.get("chp", 1.5)], ["totem", s.to, .5, .15]]:
			if z[1] == null: continue
			var lo := INF; var hi := -INF;
			for a in 5: for b in 5: var q: Vector2 = g.di(s, z[1][0] + (a - 2) * z[2] / 2, z[1][1] + (b - 2) * z[3] / 2); var h: float = g.quota(q.x, q.y); lo = minf(lo, h); hi = maxf(hi, h)
			if hi - lo > .9: dillo(false, "%s: %s su un dislivello di %.1f m" % [s.id, z[0], hi - lo])
	var n: int = g.POIS.filter(func(p): return p.c == 3).size(); dillo(n == 13 and g.POIS.all(func(p): return p.c != 3 or p.has("sigla")), "%d segnaposti benzina, tutti con nome inventato" % n)
func _chi() -> void:  # cosa ostruisce: numero del distributore, e, v
	for z in [["sseb", -11, -4.2], ["sseb", -11, -5.6], ["veneto", -6.2, 4.5], ["umberto", -10.2, 4.5], ["umberto", -10.2, 5.5], ["s1", -9.4, -5.2], ["s1", -7.4, -5.9], ["s12", 8.7, -3.9], ["s12", 8.7, -4.2]]:
		var s: Dictionary = g.DISTR.filter(func(d): return d.id == z[0])[0]; var q: Vector2 = g.di(s, z[1], z[2]); var chi := ""
		for a in 9:
			var v: Vector2 = q + (Vector2.ZERO if a == 0 else Vector2.from_angle(a * PI / 4) * 14)
			for f in g.BLDS: if f.bb[0] <= v.x and f.bb[2] >= v.x and f.bb[1] <= v.y and f.bb[3] >= v.y and Geometry2D.is_point_in_polygon(v, f.pv): chi += " casa B%d" % f.bi
			for o in g._qs.get(Vector2i(floori(v.x / g.Q_CEL), floori(v.y / g.Q_CEL)), []): if absf((v.x - o[0]) * o[2] + (v.y - o[1]) * o[3]) < o[4] and absf((v.y - o[1]) * o[2] - (v.x - o[0]) * o[3]) < o[5]: chi += " ferma(%.1f x %.1f)" % [o[4] / 5, o[5] / 5]
			if g.muro_auto(v.x, v.y, s.a): chi += " muro"
			if g.car_blocked(v.x, v.y): chi += " B" + str(a) + ("s" if g.solid_at(v.x, v.y, true) else "") + ("a" if g.water_at(v.x, v.y) else "") + ("t" if g.has_method("tree_hit") and g.tree_hit(v.x, v.y, 3) else "")
		var mur := []
		for M in g.TMU: for i in M.p.size() / 5: var w := Vector2(M.p[i * 5], M.p[i * 5 + 1]); if w.distance_to(q) < 25 or (w * 10).distance_to(q) < 25: mur.append([i, M.get("rif") if M is Dictionary else 0]); break
		print("P162 ", z, " ", (q / 10).snappedf(.1), " h %.1f" % g.quota(q.x, q.y), chi, " muri vicini ", mur.size())
## le strade attorno a ogni distributore restano libere lungo la mezzeria e a 60 cm di lato: nessun pezzo del distributore ci sta sopra
func _strade() -> void:
	for s in g.DISTR:
		var c: Vector2 = g.di(s, 0, 0); var guai := {}; var n := 0
		for f in g.ROADS:
			if f.pr < 2 or c.x < f.bb[0] - 300 or c.x > f.bb[2] + 300 or c.y < f.bb[1] - 300 or c.y > f.bb[3] + 300: continue
			for k in range(2, f.p.size(), 2):
				var a := Vector2(f.p[k - 2], f.p[k - 1]); var b := Vector2(f.p[k], f.p[k + 1]); var d := (b - a).normalized()
				for j in int(a.distance_to(b) / 5) + 1:
					var m := a + d * j * 5
					if m.distance_to(c) > 280: continue
					for l: float in [-6.0, 0.0, 6.0]:
						n += 1
						for q: Vector2 in g.CARPTS: var v := m + d.orthogonal() * l + q.rotated(d.angle()); if g._solo_ferma(v.x, v.y): guai["R%d (%.0f m da e=%.1f v=%.1f)" % [f.rdi, l / 10, (v - c).dot(Vector2.from_angle(s.a)) / 10, (v - c).dot(Vector2.from_angle(s.a + PI / 2)) / 10]] = 1
		dillo(guai.is_empty(), "%s: %d posizioni sulle strade attorno, %d toccano %s" % [s.id, n, guai.size(), guai.keys().slice(0, 5)])
