extends "res://scripts/g/gf_carlo.gd"
## Ultimo anello della catena dei moduli: è l'autoload G.

## --fai per fotografare i pannelli (prove in verticale): pausa, mappa, codici, fine, zaino, parole, negozio
func debug_moduli(a: Dictionary) -> void:
	super(a)
	match a.get("fai", ""):
		"pausa": set_pause(true)
		"mappa": toggle_big()
		"codici": open_codes()
		"fine": open_end("fine")
		"zaino": bag_apri()
		"sbronzo": NT.alc = .8
		"secondarie": M1_step = 6
		"furgone": M1_step = 6; sq_fatte.vicky_visto = 1; talk_vicky(); dlg_open = false; dlg_queue = []
		"fumo": fumo_start(); NT.fumo = 120.0; NT.hallT = .2
		"carlo":
			for p in POIS:
				if p.get("n", "") == "Taras": p.door = door_of(p); player.x = p.x; player.y = p.y; enter_door({kind = "poi", p = p}); break
			dopo_timer(1.0, func() -> void: if INT and INT.get("carlo"): player.x = INT.carlo.x; player.y = INT.carlo.y + 26; talk_carlo())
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
