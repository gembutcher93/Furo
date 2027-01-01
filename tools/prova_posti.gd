extends SceneTree
## 0.14.2: i posti (codici, commissioni, fermate, muri) e le corsie calcolati al caricamento sono gli stessi del conto di prima, fatto qui
## com'era. Dice solo "uguali" o "diversi", mai dove. Senza finestra, a fette: sh tools/prova_posti.sh
var g: Node
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var k := int(a[0]); var n := int(a[1]); var modo := k % 2; k /= 2; n /= 2
	g = load("res://scripts/g/gz_fine.gd").new(); g.carica(); g._modo(modo == 1)
	var div := 0; var tot := 0
	for l in g._liste:
		for i in l[1].size():
			if i % n != k: continue
			var c: Dictionary = l[1][i]; var s: Dictionary = c.s2[modo]; var v: Dictionary
			match l[0]:
				"a": v = vecchio_muro(c.x * 10.0, c.y * 10.0)
				"d": v = vecchio_muro(c.x, c.y)
				"b": v = g.free_spot_near(c.x * 10.0, c.y * 10.0)
				"c": v = g.free_spot_near(c.x, c.y)
			tot += 1; div += int(v.x != s.x or v.y != s.y or v.get("wa", 0.0) != s.get("wa", 0.0) or v.get("wall", 0) != s.get("wall", 0))
	var cd := 0; var ct := 0
	for i in range(k, g.EDGES.size(), n): if g.EDGES[i].drive: ct += 1; cd += int(vecchia_corsia(g.EDGES[i]) != g.lane_off(g.EDGES[i]))
	print("POSTI %s: %d posti %s, %d corsie %s" % ["3D" if modo else "2D", tot, "uguali" if div == 0 else "DIVERSI", ct, "uguali" if cd == 0 else "DIVERSE (%d)" % cd])
	quit(int(div + cd > 0))
func vecchio_muro(x: float, y: float) -> Dictionary:
	var s: Dictionary = g.free_spot_near(x, y); var r := 0
	while r <= 160:
		for k in (16 if r else 1):
			var a := k * PI / 8; var px: float = s.x + cos(a) * r; var py: float = s.y + sin(a) * r
			if not g.free_circle(px, py, 7): continue
			for j in 8:
				var b := j * PI / 4
				if g.solid_at(px + cos(b) * 11, py + sin(b) * 11): return {x = px, y = py, wa = b, wall = 1}
		r += 8
	return {x = s.x, y = s.y, wa = 0.0, wall = 0}
func vecchia_corsia(E_) -> float:
	if E_.ow: return 0.0
	var o: float = E_.w * .25
	for k in range(1, E_.n):
		var x0: float = E_.p[2 * k - 2]; var y0: float = E_.p[2 * k - 1]; var x1: float = E_.p[2 * k]; var y1: float = E_.p[2 * k + 1]; var l := Vector2(x1 - x0, y1 - y0).length()
		if l == 0: l = 1
		var nx := -(y1 - y0) / l; var ny := (x1 - x0) / l; var d := 0.0
		while d <= l:
			for sg in [-1, 1]: if g.solid_at(x0 + (x1 - x0) * d / l + nx * sg * (o + 11), y0 + (y1 - y0) * d / l + ny * sg * (o + 11), true): return 0.0
			d += 12
	return o
