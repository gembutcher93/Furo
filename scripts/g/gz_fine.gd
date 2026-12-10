extends "res://scripts/g/ga_ospstrade.gd"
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
		"negozio", "parole":
			for p in POIS:
				if p.get("custom", "") == "pizzeria": enter_door({kind = "poi", p = p}); break
			if a.fai == "parole":
				origas_start(); dlg_open = false; dlg_queue = []
				ORG.phrases.pop_front(); new_phrase(BT.origas_frasi[0])
