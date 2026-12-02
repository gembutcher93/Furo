extends SceneTree
## Prova: h2 in GDScript deve dare gli stessi numeri della web app (valori calcolati con node).
func _init() -> void:
	var C = load("res://scripts/g/g0_core.gd")
	var attesi := [[304230, 252630, 0.9434110450092703], [-5, 7, 0.31298556737601757], [123456, -98765, 0.7660055821761489], [0, 0, 0.0]]
	var ok := true
	for a in attesi:
		var v: float = C.h2(a[0], a[1])
		if absf(v - a[2]) > 1e-12: ok = false; print("h2(%d,%d) = %f, atteso %f" % [a[0], a[1], v, a[2]])
	print("h2: ", "OK" if ok else "SBAGLIATO")
	quit(0 if ok else 1)
