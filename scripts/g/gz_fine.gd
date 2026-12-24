extends "res://scripts/g/go_scale.gd"
## Ultimo anello della catena dei moduli: è l'autoload G.

## --fai per fotografare i pannelli (prove in verticale): pausa, mappa, codici, fine, zaino, parole, negozio
func debug_moduli(a: Dictionary) -> void:
	super(a)
	if a.has("poi"):  # G0.10: --poi=Nome entra in quel negozio o locale (prove degli interni 3D)
		for p in POIS:
			if p.get("n", "") == a.poi: p.door = door_of(p); player.x = p.x; player.y = p.y; cam_x = p.x; cam_y = p.y; dopo_timer(float(a.get("entra_dopo", "1.5")), func() -> void: enter_door({kind = "poi", p = p})); break
	match a.get("fai", ""):
		"pausa": set_pause(true)
		"mappa": toggle_big()
		"codici": open_codes()
		"fine": open_end("fine")
		"zaino": bag_apri()
		"ruota": wheel_apri()  # G0.13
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
