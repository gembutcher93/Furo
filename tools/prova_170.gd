extends SceneTree
## 0.17.0, senza finestra: Godot --headless --path . --script res://tools/prova_170.gd -- set:quanti:livello:cpu|io:seme | regole | modo | giro
## (tutto insieme, in parallelo: sh tools/prova_170.sh)
const V := preload("res://scripts/Pallavolo.gd")
var g: Node
var male := 0
func dillo(ok: bool, s: String) -> void: male += int(not ok); print("P170 ", "OK   " if ok else "MALE ", s)
func _initialize() -> void: avvia.call_deferred()
func avvia() -> void:
	for a in OS.get_cmdline_user_args():
		var k: PackedStringArray = a.split(":")
		match k[0]:
			"set": _set_(int(k[1]), int(k[2]), k[3] == "io", int(k[4]) if k.size() > 4 else 1)
			"regole": _regole()
			"modo": _carica(); _modo()
			"giro": _carica(); await _giro()
	print("P170 ", "TUTTO A POSTO" if male == 0 else "%d PROBLEMI" % male); quit(mini(male, 1))
func _carica() -> void:
	g = root.get_node("G"); g.carica(); g._modo(true); g.cambia_modo(); g._prova = true; g.player.look = g.DEFAULT_LOOK.duplicate(); g.started = true; g.paused = false; g.M1_step = 6; g.tel_carica({})
func _set_(n: int, liv: int, io: bool, seme: int) -> void:
	var vinte := 0; var T := 0.0; var C := {}; var fermi := 0; var storte := 0; var strani := 0; var t0 := Time.get_ticks_msec()
	for i in n:
		var m := V.new(10000 * seme + 1000 * liv + i + 1, liv, io); var k := 0; var era := ""; var ob: Array = m.off.duplicate(); var bb: int = m.batte
		if not io: m.liv[0] = V.LIVELLI[liv].duplicate()
		while m.fase != "fine" and k < 60000:
			k += 1
			if io: m.finto()
			m.passo(1 / 60.0); m.suoni.clear()
			if m.n_tocchi > 3 and m.fase == "gioco": strani += 1
			if m.fase != era:
				if m.fase == "servizio":
					for s in 2:
						if not V.posizioni_ok(m.schiera(s)): storte += 1
						var giri: int = int(m.batte == s and bb != s)  # gira solo chi si riprende la battuta, di un posto
						if m.off[s] != (ob[s] + giri) % 6: storte += 1
					if m.posto(m.battitore) != 1: storte += 1
					ob = m.off.duplicate(); bb = m.batte
				era = m.fase
		if k >= 60000: fermi += 1
		var a: int = m.punti.max(); var b: int = m.punti.min()
		if not (a == 21 or (a >= 15 and a - b >= 2)) or (a > 15 and a < 21 and a - b != 2): strani += 1
		T += m.t; vinte += int(m.punti[0] > m.punti[1])
		for c in m.conto: C[c] = C.get(c, 0) + m.conto[c]
	print("P170 DATI %s liv=%d set=%d vinte=%d durata=%.2f scambi=%d tocchi=%d servizio=%d attacco=%d muro=%d errore=%d fermi=%d ms=%d" % ["finto" if io else "cpu", liv, n, vinte, T / n / 60, C.scambi, C.tocchi, C.servizio, C.attacco, C.muro, C.errore, C.fermi, (Time.get_ticks_msec() - t0) / n])
	dillo(fermi == 0 and storte == 0 and strani == 0, "set non finiti %d, rotazioni o posizioni sbagliate %d, punteggi o tocchi strani %d" % [fermi, storte, strani]); dillo(C.fermi <= C.scambi / 200, "palle cadute senza che nessuno si muova: %d su %d" % [C.fermi, C.scambi])
func _regole() -> void:
	var m := V.new(5, 1, false); var a = m.sq[0][0]; var b = m.sq[0][1]; var c = m.sq[0][2]; var d = m.sq[0][3]
	var pulisci := func() -> void: m.ultimo = null; m.dopo_muro = false; m.lato_t = -1; m.n_tocchi = 0; m.fase = "gioco"
	pulisci.call(); dillo([m.tocca(a), m.tocca(b), m.tocca(c)] == ["", "", ""] and m.tocca(d) == "Quattro tocchi", "tre tocchi sì, il quarto no")
	pulisci.call(); m.tocca(a); dillo(m.tocca(a) == "Doppio tocco", "due volte lo stesso: doppio tocco")
	pulisci.call(); m.off = [0, 0]; var w = m.in_posto(0, 3); m.tocca(m.sq[1][0]); m.tocca(w, true); dillo([m.tocca(w), m.tocca(a), m.tocca(b)] == ["", "", ""] and m.tocca(c) == "Quattro tocchi", "chi mura può ritoccare e il muro non conta nei tre")
	dillo(m.tocca(m.in_posto(0, 6), true) != "", "la seconda linea non mura")
	var s = m.in_posto(0, 5); dillo(not m.attacco_ok(s, 2.9, 1.5) and m.attacco_ok(s, 2.9, 3.2) and m.attacco_ok(s, 2.2, 1.5) and m.attacco_ok(w, 2.9, .5), "seconda linea: non attacca sopra il nastro da dentro i tre metri")
	dillo(not m.finito(15, 14) and m.finito(15, 13) and not m.finito(14, 14) and m.finito(16, 14) and not m.finito(20, 19) and m.finito(21, 20), "vantaggi a 14 pari, tetto a 21")
	m.punti = [3, 3]; m.batte = 0; m.off = [2, 4]; m.fase = "gioco"; m.punto(0, "x", "attacco"); dillo(m.off == [2, 4] and m.batte == 0, "punto di chi batte: non gira nessuno")
	var p2 = m.in_posto(1, 2); m.fase = "gioco"; m.punto(1, "x", "attacco"); dillo(m.off == [2, 5] and m.batte == 1 and m.posto(p2) == 1, "cambio palla: girano in senso orario, dal posto 2 si va a battere")
	m = V.new(5, 1, false); m.fase = "gioco"; m.ultimo = m.sq[0][1]; m.lato_t = 0; m._lancia(Vector3(4, 15, 3), Vector3(4, -1.0, .11), 1.4, "attacco"); m._dopo_lancio(); m.prossimo = {}; while m.fase == "gioco": m.passo(1 / 60.0)
	dillo(m.detto.chi == 1, "palla fuori: punto agli altri (%s)" % m.detto.x)
	m = V.new(5, 1, false); m.fase = "gioco"; m.ultimo = m.sq[0][1]; m.lato_t = 0; m._lancia(Vector3(9.5, 15, 3), Vector3(9.5, 3, .11), 1.6, "attacco"); m.prossimo = {}; while m.fase == "gioco": m.passo(1 / 60.0)
	dillo(m.detto.x == "Fuori dalle aste", "oltre l'asta: fallo")
func _foto() -> Array:
	var P = g.player; return [P.x, P.y, P.a, P.lv, P.hp, P.money, P.weapon, P.inv.duplicate(true), g.main_obj, g.MISS.duplicate(), g.INT == null, g.cam_z, P.in_car == null]
func _fermati() -> void: var d: Vector2 = g.q4(1126, 531); g.player.x = d.x; g.player.y = d.y; g.player.money = 90; g.player.inv = {leppa = 1}; g.player.hp = 64.0; g.player.weapon = 1; g.main_obj = "prova"; g.cam_z = 2.0
func _modo() -> void:
	_fermati(); var prima := _foto(); var guasti := 0; g.pv_st.n = 3; var st: Dictionary = g.pv_st.duplicate()
	for n in 12:
		g.pv_arriva([0, 1, 2, -1, -2][n % 5], n + 1); g.pv_inizia(); if not g.in_modo() or not g.notifica_ferma(): guasti += 1
		for i in n * 300: if g.pv.schermo == "": g.pv.finto = true; g.update(1 / 60.0)
		if not g.write_save(): guasti += 1  # a metà non scrive, e non è un errore
		g.modo_annulla(); g.cam_z = 2.0
		if str(_foto()) != str(prima) or g.pv_st != st: guasti += 1; print("P170 diverso ", n, "\n ", prima, "\n ", _foto())
	dillo(guasti == 0 and not g.in_modo(), "12 interruzioni in momenti diversi: tutto com'era")
	g.pv_arriva(1, 4); g.pv_inizia(); g.phone_call("Gem Butcher", func() -> void: pass); for i in 300: g.update(1 / 60.0)
	dillo(g.pv != null and g.pv.m.t > .5, "telefonata durante la partita: si continua a giocare"); g.modo_annulla(); g.cam_z = 2.0; dillo(str(_foto()) == str(prima), "e dopo tutto com'era"); g.tel_carica({})
	# premi e avanzamento del torneo
	g.pv_st = {giorno = "", o = 0, n = 0, turno = 0, vinti = 0, v = 0, p = 0}; var soldi := []
	for z in [[0, true], [1, true], [2, true], [0, true], [1, false], [-1, true], [-1, false]]: g.player.money = 0; g.pv_arriva(z[0], 1); g.pv_paga(z[0], z[1]); soldi.append(g.player.money)
	dillo(soldi == [30, 60, 150, 15, 5, 10, 5] and g.pv_st.turno == 0 and g.pv_st.vinti == 1, "premi: %s (il primo torneo del giorno pieno, poi metà)" % [soldi])
	g.pv_st.turno = 2; var d := {}; g.salva_extra(d); var s: Dictionary = JSON.parse_string(JSON.stringify(d)); g.tel_carica(s); dillo(g.pv_st.turno == 2 and g.pv_st.vinti == 1, "il punto del torneo resta nel salvataggio"); s.erase("pallavolo"); g.tel_carica(s); dillo(g.pv_st.n == 0 and g.pv_st.turno == 0, "salvataggio vecchio senza pallavolo: si apre")
func _aspetta(f: Callable, ms := 8000) -> void:
	var t0 := Time.get_ticks_msec(); while not f.call() and Time.get_ticks_msec() - t0 < ms: await process_frame
func _passo(a: Vector2) -> bool:  # 10 cm verso a, se non c'è un muro
	var P = g.player; var v := (a - Vector2(P.x, P.y)).normalized()
	if g.solid_at(P.x + v.x * 5, P.y + v.y * 5): return false
	P.x += v.x; P.y += v.y; return true
func _giro() -> void:
	var P = g.player; _fermati(); g.pv_st = {giorno = "", o = 0, n = 0, turno = 0, vinti = 0, v = 0, p = 0}; g.citta3d = 1
	var D: Dictionary = g.PALA_POI(); dillo(g.enterable(D), "il palazzetto si apre"); var porta = g.porta_vera(D)
	var A: Vector2 = g.q4(1126, 534); var via := 0; P.x = A.x; P.y = A.y  # dalla strada all'ingresso a piedi, coi muri veri
	while g.near_door() == null and via < 400 and _passo(Vector2(porta.x, porta.y)): via += 1
	var nd = g.near_door(); dillo(nd != null and nd.p == D, "dalla strada si arriva alla porta (%d cm)" % (via * 10))
	if nd == null: return
	g.enter_door(nd); await _aspetta(func() -> bool: return g.INT != null and g.fade_txt == ""); dillo(g.INT == g.PALA, "dentro c'è il palazzetto")
	var mister: Dictionary = g.PALA.svc[0]; via = 0
	while g.near_service() == null and via < 300 and _passo(Vector2(mister.x, mister.y)): via += 1
	var ns = g.near_service(); dillo(ns != null, "si arriva all'allenatore")
	g.talk_mister() if not g._t3d else g.use_service(mister); var n := 0
	while g.dlg_open and n < 30: g.next_line(); n += 1
	dillo(g.pv_chiede, "parla e poi si sceglie la partita"); var qui := Vector2(P.x, P.y); var m0: int = P.money; g.pv_parti(0); await _aspetta(func() -> bool: return g.pv != null and g.fade_txt == "")
	dillo(g.pv != null and g.pv.schermo == "presenta", "si entra in campo"); g.pv_inizia(); g.pv.finto = true; var k := 0
	while g.pv.schermo == "" and k < 60000: k += 1; g.update(1 / 60.0)
	dillo(g.pv.schermo == "fine", "set finito %d-%d" % g.pv.parz[0]); var vinta: bool = g.pv.vinta; g.pv_chiudi(); await _aspetta(func() -> bool: return g.pv == null and g.fade_txt == "")
	dillo(P.money - m0 == (30 if vinta else 10) and g.INT == g.PALA and Vector2(P.x, P.y).distance_to(qui) < 1, "premio %d €, di nuovo accanto all'allenatore" % (P.money - m0)); dillo(g.pv_chiede == vinta and g.pv_st.turno == int(vinta), "se hai vinto propone la semifinale"); dillo(g.giochi().any(func(q) -> bool: return q.n.begins_with("Pallavolo")), "nell'app Giochi c'è la pallavolo")
	g.pv_chiede = false; g.exit_interior(); await _aspetta(func() -> bool: return g.INT == null and g.fade_txt == ""); dillo(g.INT == null and Vector2(P.x, P.y).distance_to(Vector2(porta.x, porta.y)) < 60, "si esce davanti al palazzetto")
	# lezione giocata dal finto
	g.pv_arriva(-2, 2); g.pv_inizia(); g.pv.finto = true; k = 0; while g.pv.schermo == "" and k < 9000: k += 1; g.update(1 / 60.0)
	dillo(g.pv.schermo == "imparato" and g.pv.fatto.size() >= 5, "lezione del finto: %.0f s" % g.pv.t); g.modo_annulla()
