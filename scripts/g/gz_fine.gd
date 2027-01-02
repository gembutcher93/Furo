extends "res://scripts/g/gze_pallavolo.gd"
## Ultimo anello della catena dei moduli: è l'autoload G.

## --fai per fotografare i pannelli (prove in verticale): pausa, mappa, codici, fine, zaino, parole, negozio
func debug_moduli(a: Dictionary) -> void:
	super(a)
	if a.has("poi"):  # G0.10: --poi=Nome entra in quel negozio o locale (prove degli interni 3D)
		for p in POIS:
			if p.get("n", "") == a.poi: p.door = door_of(p); player.x = p.x; player.y = p.y; cam_x = p.x; cam_y = p.y; dopo_timer(float(a.get("entra_dopo", "1.5")), func() -> void: enter_door({kind = "poi", p = p}); _dentro(a)); break
	match a.get("fai", ""):
		"pausa": set_pause(true)
		"mappa": toggle_big()
		"codici": open_codes()
		"fine": open_end("fine")
		"zaino": bag_apri()
		"ruota", "armeria":  # G0.13; 0.15.0: con tutte le armi
			player.money = 500; for W in WEAPONS: if W.k != "" and not W.has("gioco"): add_item(W.k)
			add_item("colpi", 12); add_item("cartucce", 10)
			if a.fai == "ruota": wheel_apri()
			else: player.inv.erase("doppietta"); player.inv.erase("mazza"); use_service({armeria = 1})
		"caccia": caccia_prova(a.has("subito"), int(a.get("onda", "0")))  # 0.15.0: la battuta (--subito [--onda=0..6]: già alla posta, quell'ondata tra 2 s)
		"torneo": torneo_prova(a)  # 0.16.0: --arena=0..2 [--salta=secondi già giocati] [--chip=scatto,ogu,nuraghe] [--arma2=g_mitra] [--schermo=fuori|fine|iscrizione]
		"pallavolo": pv_prova(a)  # 0.17.0: --turno=0..2|-1|-2 [--ferma=ricevi|alza|schiaccia|mura|tuffo|punto] [--salta=S] [--finto] [--schermo=presenta|fine|chiede]
		"cacciatori": dopo_timer(3.0, func() -> void: if INT: print("CACCIATORI ", gruppo_metti(INT)); player.x = _gruppo.x; player.y = _gruppo.y + 24)  # con --poi=Locale
		"benzina":  # 0.16.2: in auto alla pompa di San Sebastiano; --serb=0.12 serbatoio, --pieno rifornimento in corso, --distr=N un altro posto
			M1_step = 6; var s: Dictionary = DISTR[int(a.get("distr", "0"))]; var q := di(s, s.get("ie", [0.0])[0] + .5, s.iso[0] + 2.2 * s.get("solo", 1.0)); var c := make_car(q.x, q.y, s.a, "", "#c9302c"); c.x_.benzina = float(a.get("serb", ".12")); cars.append(c); player.in_car = c; player.x = q.x; player.y = q.y; cam_x = q.x; cam_y = q.y; player.money = 100
			if a.has("pieno"): dopo_timer(float(a.pieno) if a.pieno is String and a.pieno.is_valid_float() else 2.0, _pieno_premi)
		"cellulare": tel_prova(); notif = null; notif_q.clear(); tel_apri(a.get("app", ""), a.get("chi", ""))  # 0.14.0: --app=messaggi --chi=gem
		"notifica": messaggio("gem", "Passa in studio quando puoi, ti spiego tutto lì.")
		"verbale":
			player.money = 1840; add_item("leppa"); add_item("revolver"); add_item("resolza")
			player.weapon = 2; game_over("ARRESTATO")
		"rissa": player.money = maxi(player.money, 100); dopo_timer(4.0 if a.has("poi") else .1, func() -> void:
			dlg_open = false; dlg_queue = []
			if rissa_prova(int(a.get("quanti", "10"))) and INT: var q := int_safe_spot(rissa.x, rissa.y + 40); player.x = q.x; player.y = q.y)  # 0.14.0: --quanti=N
		"carabinieri": crime(2); var pc := free_spot_near(player.x + 70, player.y); var c := make_car(pc.x, pc.y, 0, "police"); cars.append(c)
		"chiamata": phone_call("Gem Butcher", func() -> void: print("CHIAMATA risposta"))
		"sbronzo": NT.alc = .8
		"secondarie": M1_step = 6
		"furgone": M1_step = 6; sq_fatte.vicky_visto = 1; talk_vicky(); dlg_open = false; dlg_queue = []
		"fumo": fumo_start(); NT.fumo = 120.0; NT.hallT = .2
		"carlo":
			for p in POIS:
				if p.get("n", "") == "Taras": p.door = door_of(p); player.x = p.x; player.y = p.y; cam_x = p.x; cam_y = p.y; dopo_timer(4.0, func() -> void: enter_door({kind = "poi", p = p})); break
			dopo_timer(5.0, func() -> void: if INT and INT.get("carlo"): player.x = INT.carlo.x; player.y = INT.carlo.y + 26; talk_carlo())
		"interni":  # come tools/interni-tutti.mjs del web: genera tutti gli interni e stampa i problemi trovati dal controllo
			var n := 0; var bad := 0; var t0 := Time.get_ticks_msec()
			for p in POIS:
				if not enterable(p): continue
				var old := {name = p.n, svc = []}; var k := shop_kind(p); var cu: String = p.get("custom", "")
				if GEN_SKIP.has(k) or cu != "": continue
				var PL = PIANTE.get(p.n); var I := planned_interior(p, old, PL) if PL else gen_interior(p, old); n += 1
				INT = I; var cl: Array = I.npcs.filter(_cliente); INT = null  # 0.14.0: dove può partire una rissa
				if cl.size() >= 2 and I.npcs.size() >= RIS_CALCA: print("CALCA ", p.n, " (", I.kind, "): ", I.npcs.size(), " persone, ", cl.size(), " clienti")
				var pr: Array = gen_check(I) if PL else I.probs
				if pr.size(): bad += 1; print("INTERNO ", p.n, " (", I.kind, "): ", pr)
			print("INTERNI: %d generati, %d con problemi, %d ms" % [n, bad, Time.get_ticks_msec() - t0])
		"garage":  # in macchina in fondo alla rampa del Cantareddu: si entra nel parcheggio sotterraneo
			var w := ctW(CT_RL - .5, 0); var c := make_car(w[0] * PXM, w[1] * PXM, atan2(CT_U[1], CT_U[0]), ""); cars.append(c); player.in_car = c; player.x = c.x; player.y = c.y; cam_x = c.x; cam_y = c.y
		"dalvero":  # Pausa → Codici → Dal vero (con --scrivi=CODICE prova il campo)
			open_codes(); get_tree().root.get_node("Main/HUD/Hud").cod_tab = 1
		"stazione":  # missione 1 al passo 2, dentro la stazione, verso il deposito bagagli
			go_step(2); player.x = pStaz.x; player.y = pStaz.y; cam_x = player.x; cam_y = player.y
			dopo_timer(2.0, func() -> void: enter_door({kind = "poi", p = pStaz}); player.x = 200; player.y = 150)
		"hangar", "ballo":
			for p in POIS:
				if p.get("custom", "") == "hangar": enter_door({kind = "poi", p = p}); break
			if a.fai == "ballo": dlg_open = false; dlg_queue = []; dance_start()
		"negozio", "parole":
			for p in POIS:
				if p.get("custom", "") == "pizzeria": enter_door({kind = "poi", p = p}); break
			if a.fai == "parole":
				origas_start(); dlg_open = false; dlg_queue = []
				ORG.phrases.pop_front(); new_phrase(BT.origas_frasi[0])

func tel_prova() -> void:
	for c in ["gem", "luca", "vicky", "rai", "bonaria"]: contatto(c)
	give_money(150, "Il pacco"); give_money(-7, "Pizza intera"); give_money(-15, "Taglio nuovo"); _recente("gem", "ricevuta"); _recente("vicky", "persa")
	messaggio("gem", "Studio Podere 173, piazzetta Mannu. Ti aspetto lì."); tel_letti("gem")
	messaggio("gem", "Ho un lavoretto per te, {nome}. Ci stai?", [{t = "Ci sto", id = "si"}, {t = "Adesso no", id = "no"}], "prova"); messaggio("vicky", "Se passi da Oschiri fatti vedere!")

## prova della griglia delle collisioni (DebugShot --bench)
func debug_bench() -> void:
	super()
	var nuovo := func() -> Dictionary: return {passi = 0, ms0 = 0.0, fermo = false, buoni = 0.0, attesa = 4.0, salita = 99.0}
	# 0.13.3.1: bloccato a 30 con la GPU tranquilla: non scende e, se era scesa, risale
	var s1: Dictionary = nuovo.call(); var b1 := 0.6
	for i in 80: b1 = c3d.adatta(s1, b1, 33.3, 12.0 * (b1 / 0.78) ** 2, 16.7, 0.78); s1.salita += 0.5
	# GPU pesante ma fps che non cambiano: due gradini e basta
	var s2: Dictionary = nuovo.call(); var b2 := 0.78
	for i in 80: b2 = c3d.adatta(s2, b2, 33.3, 25.0, 16.7, 0.78); s2.salita += 0.5
	print("BENCH risoluzione 3D: bloccato a 30 %.0f%%, senza guadagno %.0f%% %s" % [b1 * 100, b2 * 100, "OK" if b1 == 0.78 and is_equal_approx(b2, 0.66) else "NO"])
	# risoluzione automatica: 20 ms di GPU a piena risoluzione (calano col quadrato) devono fermarsi sotto i 16,7 senza ballare
	var st: Dictionary = nuovo.call(); var sc := 0.78; var cambi := 0; var fine := 0.0
	for i in 240:
		var gp := 20.0 * (sc / 0.78) ** 2; var prima := sc; sc = c3d.adatta(st, sc, maxf(16.7, gp), gp, 16.7, 0.78); st.salita += 0.5
		if i > 20 and sc != prima: cambi += 1
		fine = gp
	print("BENCH risoluzione 3D: %.0f%%, GPU %.1f ms, %d cambi in 110 s %s" % [sc * 100, fine, cambi, "OK" if fine < 18.8 and cambi < 8 else "NO"])
	print("BENCH impronta: strade %d archi %d scale %d nodi %d" % [hash(ROADS.map(func(f: F) -> Array: return [f.p, f.w, f.cls, f.name, f.cut, f.pw])), hash(EDGES.map(func(e: Edge) -> Array: return [e.a, e.b, e.p, e.drive, e.ow])), hash(SCALE.map(func(q) -> Array: return [q.pezzi, q.n, q.ha, q.tagli.map(func(r) -> int: return r.id if r else -1)])), hash(NODES)], " case ", hash(BLDS.map(func(f: F) -> Array: return [f.p, f.ri, f.k, f.ang])))
	# 0.13.3: la griglia a celle non deve mai dire "libero" dove la prova vera dice "bloccato" (con le sbarre abbassate e in auto)
	seed(3); var falsi := 0; var liberi := 0; var tc := 0; var auto_ := E.new(); player.in_car = auto_; cur_o = auto_
	for c: Vector2 in [Vector2(player.x, player.y), Vector2(CNT.cx, CNT.cy), Vector2(CT.bb[0], CT.bb[1]), Vector2(SB.x, SB.y), Vector2(STATION_YARD.x, STATION_YARD.y), Vector2(30320, 25210) * PXM]:
		for i in 15000:
			var p := c + Vector2(randf_range(-1500, 1500), randf_range(-1500, 1500)); var t := Time.get_ticks_usec(); var v := cel(p.x, p.y); tc += Time.get_ticks_usec() - t
			if v: liberi += 1
			if (v & 1 and car_blocked(p.x, p.y)) or (v & 2 and solid_at(p.x, p.y)) or (v and solid_at(p.x, p.y) and not SOLID_HARD and not drive_core(p.x, p.y)): falsi += 1
	player.in_car = null; cur_o = null
	print("BENCH celle: %s, %d falsi liberi, %d%% dei punti saltati, %d celle, %.1f µs l'una" % ["OK" if falsi == 0 else "ERRORE", falsi, liberi / 900, _celle.size(), float(tc) / _celle.size()])
	var c0 := player.x; var c1 := player.y; seed(5); var t0 := Time.get_ticks_usec(); var h := 0
	for i in 5000:
		if drive_core(c0 + randf_range(-900, 900), c1 + randf_range(-900, 900)): h += 1
	var t1 := Time.get_ticks_usec()
	for i in 5000: update_ped(peds[i % peds.size()], .001)
	var t2 := Time.get_ticks_usec()
	for i in 5000: solid_at(c0 + randf_range(-900, 900), c1 + randf_range(-900, 900))
	var t3 := Time.get_ticks_usec()
	for i in 5000: upd_lv(peds[i % peds.size()])
	var t4 := Time.get_ticks_usec()
	for i in 5000: lagged(func(): return 0)
	var t5 := Time.get_ticks_usec()
	for i in 2000: veg_c(c0 + i, c1); forest_at(c0 + i, c1)
	var t6 := Time.get_ticks_usec()
	for i in 2000: h_at(c0 + i, c1); h_at(c0, c1 + i)
	print("BENCH µs: drive_core %.1f (%d), update_ped %.1f, solid_at %.1f, upd_lv %.1f, lagged %.1f, veg+forest %.1f, 2 h_at %.1f" % [(t1 - t0) / 5000.0, h, (t2 - t1) / 5000.0, (t3 - t2) / 5000.0, (t4 - t3) / 5000.0, (t5 - t4) / 5000.0, (t6 - t5) / 2000.0, (Time.get_ticks_usec() - t6) / 2000.0])
## --dentro=0.3,0.5 (con --poi, 0.14.2): il giocatore in quel punto della stanza (parti di larghezza e profondità)
func _dentro(a: Dictionary) -> void:
	if INT == null or not a.has("dentro"): return
	var q := str(a.dentro).split(","); var p := int_safe_spot(float(q[0]) * INT.w, float(q[1]) * INT.h); player.x = p.x; player.y = p.y; cam_x = p.x; cam_y = p.y
