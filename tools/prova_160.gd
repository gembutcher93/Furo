extends SceneTree
## 0.16.0, senza finestra: Godot --headless --path . --script res://tools/prova_160.gd -- partite:arena:quante:seme | zone:arena | rientro | salvataggio
var g: Node
var male := 0
const DT := 1 / 30.0
func dillo(ok: bool, s: String) -> void: male += int(not ok); print("P160 ", "OK   " if ok else "MALE ", s)
func _initialize() -> void: avvia.call_deferred()
func avvia() -> void:
	g = root.get_node("G"); g.carica(); g._modo(true); g.cambia_modo(); g._prova = true; g.player.look = g.DEFAULT_LOOK.duplicate(); g.started = true; g.paused = false
	if g._nav_m[0] == null: 
		for i in 3:
			var t0 := Time.get_ticks_msec(); var f := "user://prova-nav%d.bin" % i  # solo per provare più in fretta: si cancella a mano
			if FileAccess.file_exists(f): g._nav_m[i] = FileAccess.get_file_as_bytes(f)
			else: g._nav_m[i] = g.nav_maschera(i); FileAccess.open(f, FileAccess.WRITE).store_buffer(g._nav_m[i]); print("P160 maschera %d in %d ms" % [i, Time.get_ticks_msec() - t0])
	for a in OS.get_cmdline_user_args():
		var k: PackedStringArray = a.split(":")
		match k[0]:
			"partite": _partite(int(k[1]), int(k[2]), int(k[3]) if k.size() > 3 else 1)
			"zone": _zone(int(k[1]))
			"rientro": _rientro()
			"salvataggio": _salvataggio()
			"giro": await _giro()
	print("P160 ", "TUTTO A POSTO" if male == 0 else "%d PROBLEMI" % male); quit(mini(male, 1))
func _partite(arena: int, quante: int, seme: int) -> void:
	var N = g.nav_fai(arena); var durate: Array = []; var per_posto := []; var per_liv := [0, 0, 0]; var zona := 0; var salti := 0; var fermi := 0; var lotta := 0; per_posto.resize(12); per_posto.fill(0); var vivi := [0.0, 0.0, 0.0, 0.0]; var ms := 0.0; var passi := 0
	for n in quante:
		seed(seme * 1000 + n); g.torneo_sim = true; g.torneo_arriva(arena, 0, N); var K: Dictionary = g.torneo; K.fase = "gioco"; var fermo := {}; var dove := {}
		while K.fase == "gioco" and K.t < 500:
			var t0 := Time.get_ticks_usec(); g.update(DT); ms += (Time.get_ticks_usec() - t0) / 1000.0; passi += 1
			if K.turno % 30 == 0:
				for o in K.g:
					if o.x_.g.out: continue
					var p := Vector2(o.x, o.y); var i: int = o.x_.g.i
					if not dove.has(i) or p.distance_to(dove[i]) > 15 or o.x_.g.via.is_empty(): dove[i] = p; fermo[i] = 0
					else:
						fermo[i] += 1
						if fermo[i] == 11: fermi += 1; print("P160 fermo >10 s: arena %d partita %d t %.0f %s in %.1f,%.1f fa=%s via %s lv %d muri %d punto %s blk %.1f" % [arena, n, K.t, o.x_.g.n, o.x / 10, o.y / 10, o.x_.g.fa, o.x_.g.via.slice(o.x_.g.vi, o.x_.g.vi + 3), o.lv, K.muri.size(), N.pos.has(N.id_di(p)), o.x_.g.blk])
		for i in 4: vivi[i] += K.g.filter(func(o) -> bool: return not o.x_.g.out or K.get("fuori_t", {}).get(o.x_.g.i, 999.0) > [60, 120, 180, 225][i]).size() / float(quante)
		durate.append(K.t); var v = K.get("vince"); zona += K.via_zona; salti += K.bloccati
		if v != null: per_posto[v.x_.g.posto] += 1; per_liv[v.x_.g.liv] += 1
		lotta += 11 - K.via_zona; g.torneo_annulla(); g.torneo_sim = false
	durate.sort(); var som: float = durate.reduce(func(a, b): return a + b, 0.0)
	print("P160 DATI arena=%d partite=%d media=%.0f min=%.0f max=%.0f posti=%s bravura=%s colpiti=%d zona=%d saltati=%d fermi=%d ms=%.2f vivi a 60/120/180/225 s: %s" % [arena, quante, som / quante, durate[0], durate[-1], per_posto, per_liv, lotta, zona, salti, fermi, ms / passi, vivi])
	dillo(durate[0] > 200 and durate[-1] < 395, "durata tra 3,5 e 6,5 minuti"); dillo(fermi == 0, "nessuno fermo più di 10 secondi")
func _zone(arena: int) -> void:
	var N = g.nav_fai(arena); var A: Array = g.ARENE[arena]; var fuori := 0; var irragg := 0; var poco := 0
	g.torneo_sim = true; g.torneo_arriva(arena, 0, N)
	for n in 500:
		seed(n); var c: Vector2 = N.c; var r: float = g.AR_R
		for f in 4:
			var nr: float = g.ZONE[f][0]; var q: Vector2 = g.zona_centro(N, c, r, nr); var i: int = N.vicino(q)
			if q.distance_to(c) + nr > r + 1: fuori += 1
			if i < 0 or N.pos[i].distance_to(q) > 15: irragg += 1
			elif g._spazio(N, i, q, maxf(nr, 40)) < 12: poco += 1
			c = q; r = nr
	g.torneo_annulla(); g.torneo_sim = false
	dillo(fuori == 0, "%s: 500 estrazioni, cerchi non tutti dentro il vecchio: %d" % [A[0], fuori]); dillo(irragg == 0, "centri irraggiungibili: %d" % irragg); dillo(poco == 0, "centri chiusi in poco spazio: %d" % poco)
func _foto() -> Array:
	var P = g.player; return [P.x, P.y, P.a, P.lv, P.br, P.hp, P.money, P.weapon, P.inv.duplicate(true), (P.x_.get("carico", {}) as Dictionary).duplicate(), g.main_obj, g.MISS.duplicate(), g.INT == null, P.x_.has("g")]
func _rientro() -> void:
	var P = g.player; P.x = g.ARENE[0][1]; P.y = g.ARENE[0][2]; var q: Vector2 = g.debug_libero(P.x, P.y); P.x = q.x; P.y = q.y; P.money = 90; P.inv = {leppa = 1, colpi = 7}; P.hp = 64.0; P.x_.carico = {}; P.weapon = 1; g.main_obj = "prova"
	g.torneo_st = {giorno = "", o = 0, n = 0, rec = []}; P.money = 90
	var prima := _foto(); var guasti := 0
	for n in 12:
		seed(n); g.torneo_arriva(n % 3, 20, null); g.torneo.conta = .1; g.torneo_sim = n % 2 == 0
		for i in n * 260: if g.torneo.fase != "fine": g.update(DT)
		if not g.write_save(): guasti += 1
		g.torneo_sim = false; g.modo_annulla()
		if str(_foto()) != str(prima): guasti += 1; print("P160 diverso al giro ", n, "\n ", prima, "\n ", _foto())
	dillo(guasti == 0, "12 interruzioni in momenti diversi: tutto com'era, iscrizione tornata"); dillo(not g.in_modo(), "nessuna partita aperta")
	g.torneo_arriva(1, 20, null); g.torneo_paga(2, 4); dillo(P.money == 90 - 20 + 125 and g.torneo_st.rec == [[2, 4]], "secondo posto: 20 pagati, 125 presi, risultato segnato")
	for i in 2: g.torneo_arriva(1, 20, null); g.torneo_paga(1, 3)
	dillo(g.torneo_premio(1) == 75 and g.torneo_premio(3) == 18, "dal quarto torneo del giorno premi al 30%")
func _salvataggio() -> void:
	g.torneo_st = {giorno = "x", o = 2, n = 5, rec = [[1, 3]]}; var d := {}; g.salva_extra(d); var s: Dictionary = JSON.parse_string(JSON.stringify(d)); g.torneo_st = {}; g.tel_carica(s); dillo(g.torneo_st.n == 5 and g.torneo_st.rec == [[1, 3]], "risultati salvati e riletti")
	s.erase("torneo"); g.tel_carica(s); dillo(g.torneo_st.n == 0 and g.torneo_st.rec == [], "salvataggio vecchio senza torneo: si apre")
## dall'Hangar alla fine della partita, con gli stessi passi del giocatore
func _giro() -> void:
	var t_ := 0
	var P = g.player; P.money = 90; g.torneo_st = {giorno = "", o = 0, n = 0, rec = []}; P.inv = {leppa = 1}; P.x = g.ARENE[0][1]; P.y = g.ARENE[0][2]
	var L: Array = []
	for i in g.WEAPONS.size(): if g.WEAPONS[i].has("gioco"): L.append(g.owned(i))
	dillo(not true in L, "le armi del torneo non si hanno fuori dal torneo")
	g.M1_step = 6; P.money = 0; var vip: bool = g.hang_vip(); for q in g.POIS: if q.get("custom") == "hangar": g.enter_door({kind = "poi", p = q})
	dillo(P.money == 0 and g.INT != null, "al verde si entra lo stesso all'Hangar (vip %s)" % vip); t_ = Time.get_ticks_msec()
	while g.INT == null and Time.get_ticks_msec() - t_ < 4000: await process_frame
	dillo(g.INT != null and P.money == 0 and g.INT.svc.any(func(s) -> bool: return s.has("grodde")), "dentro c'è Grodde, niente pagato"); g.exit_interior(); P.money = 90
	g.talk_grodde(); dillo(g.dlg_open, "Grodde parla"); var n := 0
	while g.dlg_open and n < 30: g.next_line(); n += 1
	dillo(g.iscrizione, "finito di parlare si apre l'iscrizione"); g.iscrizione = false
	g.torneo_parti(0); var t0 := Time.get_ticks_msec()
	while (g.torneo == null or g.fade_txt != "") and Time.get_ticks_msec() - t0 < 12000: await process_frame
	dillo(g.torneo != null and P.money == 70 and not g.paused, "partita aperta, 20 € pagati")
	g.torneo.conta = .01; g.update(DT); dillo(g.torneo.fase == "gioco", "si parte"); dillo(g.WEAPONS[P.weapon].k == "g_pistola", "pistola a vernice in mano")
	for i in range(1, 12): g.torneo.g[i].x_.g.ultimo = P; g.torneo.g[i].hp = 0.0
	g.update(DT); dillo(g.torneo.fase == "fine" and P.x_.g.pos == 1 and P.x_.g.fuori == 11, "undici fuori: primo posto")
	g.torneo_chiudi(); t0 = Time.get_ticks_msec()
	while (g.torneo != null or g.fade_txt != "") and Time.get_ticks_msec() - t0 < 5000: await process_frame
	dillo(P.money == 320 and P.inv == {leppa = 1}, "premio 250 €, zaino com'era"); dillo(g.giochi().any(func(q) -> bool: return q.n == "Torneo di Grodde"), "nell'app Giochi c'è il torneo")
