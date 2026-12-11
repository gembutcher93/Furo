extends SceneTree
## G0.10: confronta i palazzi della città 3D con le strade carrabili e la collisione del 2D.
## C:\Godot\Godot.exe --headless --path . --script res://scripts/ControlloPalazzi.gd   →   docs/controllo-palazzi.md
## Per ogni palazzo: quanto entrava nel corridoio delle strade prima della G0.10 (ora tagliato, come la collisione del 2D)
## e quanto entra ancora nella carreggiata intera (lì anche il 2D ferma le auto: si corregge a mano nell'editor della G0.11).
const SOGLIA := 0.5  # m: sotto non si segna

func _initialize() -> void:
	var G = root.get_node("G")
	G.carica()
	await process_frame
	var t0 := Time.get_ticks_msec()
	var tagliati: Array = []; var carreggiata: Array = []
	for f in G.BLDS:
		if f.area < 600 or f.pv.size() < 3: continue
		var strade := _strade_vicine(G, f.bb)
		if strade.is_empty(): continue
		var prima := _invade(f.pv, strade, true)
		var pezzi: Array = G.senza_corridoio(f)
		if pezzi.is_empty(): pezzi = [f.pv]
		var dopo := [0.0, 0.0, ""]
		for q in pezzi:
			var r := _invade(q, strade, false)
			if r[0] > dopo[0]: dopo = r
		var nome: String = f.name if f.name != "" else ""
		if prima[0] > SOGLIA: tagliati.append([prima[0], prima[1], _nome(f, prima[2]), f])
		if dopo[0] > SOGLIA: carreggiata.append([dopo[0], dopo[1], _nome(f, dopo[2]), f])
	tagliati.sort_custom(func(a, b): return a[0] > b[0]); carreggiata.sort_custom(func(a, b): return a[0] > b[0])
	var L := PackedStringArray()
	L.append("# Controllo dei palazzi 3D (G0.10)\n")
	L.append("Fatto da `scripts/ControlloPalazzi.gd` (`C:\\Godot\\Godot.exe --headless --path . --script res://scripts/ControlloPalazzi.gd`). Misure in metri, punto peggiore del muro a terra.\n")
	L.append("**Perché alcuni palazzi bloccavano la strada.** Nelle vie strette le case di OpenStreetMap sporgono sulla carreggiata. Dalla web app 0.26 il 2D apre un corridoio lungo la mezzeria delle strade carrabili (1,7 m per parte, 2,8–3,6 m sugli incroci) dove le case non fermano le auto. La città 3D invece alzava i muri sul contorno intero, quindi il palazzo chiudeva una strada che nel 2D era libera. Dalla G0.10 i muri 3D si alzano sul contorno senza quel corridoio, cioè sulla stessa collisione del 2D.\n")
	L.append("## 1. Corretti in automatico: entravano nel corridoio delle strade (%d palazzi)\n" % tagliati.size())
	L.append("| Palazzo o via | Entrava di (m) | Area tolta (m²) | Punto (m, coordinate del gioco) |\n|---|---|---|---|")
	for r in tagliati: L.append("| %s | %.1f | %.0f | %d, %d |" % [r[2], r[0], r[1], roundi(r[3].cx / G.PXM), roundi(r[3].cy / G.PXM)])
	L.append("\n## 2. Da sistemare a mano nell'editor (G0.11): entrano ancora nella carreggiata (%d palazzi)\n" % carreggiata.size())
	L.append("Qui anche il 2D ferma le auto, quindi le strade restano percorribili solo nel corridoio centrale. Se nella realtà la strada è libera, il contorno di OSM è sbagliato.\n")
	L.append("| Palazzo o via | Entra di (m) | Area in carreggiata (m²) | Punto (m) |\n|---|---|---|---|")
	for r in carreggiata: L.append("| %s | %.1f | %.0f | %d, %d |" % [r[2], r[0], r[1], roundi(r[3].cx / G.PXM), roundi(r[3].cy / G.PXM)])
	var fa := FileAccess.open("res://docs/controllo-palazzi.md", FileAccess.WRITE); fa.store_string("\n".join(L) + "\n"); fa.close()
	print("CONTROLLO: %d tagliati, %d ancora in carreggiata (%d ms)" % [tagliati.size(), carreggiata.size(), Time.get_ticks_msec() - t0])
	quit()

func _strade_vicine(G, bb: PackedFloat32Array) -> Array:
	var visti := {}; var out: Array = []
	for cy in range(floori((bb[1] - 80) / G.CS), floori((bb[3] + 80) / G.CS) + 1):
		for cx in range(floori((bb[0] - 80) / G.CS), floori((bb[2] + 80) / G.CS) + 1):
			for r in G.cell(G.gi(cx, cy)):
				if r.L == 2 and r.pr >= 4 and not visti.has(r): visti[r] = true; out.append(r)
	return out

## quanto il poligono (px) entra nel corridoio (solo=true) o nella carreggiata intera: [profondità m, area m², nome della via]
func _invade(poly: PackedVector2Array, strade: Array, solo: bool) -> Array:
	var best := [0.0, 0.0, ""]
	for r in strade:
		var mezza: float = minf(r.w / 2, 17.0) if solo else r.w / 2
		var p: PackedFloat32Array = r.p
		var area := 0.0; var prof := 0.0
		for i in range(0, p.size() - 2, 2):
			var a := Vector2(p[i], p[i + 1]); var b := Vector2(p[i + 2], p[i + 3])
			for band in Geometry2D.offset_polyline(PackedVector2Array([a, b]), mezza, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT):
				for q in Geometry2D.intersect_polygons(poly, band):
					area += absf(_area(q))
					for v: Vector2 in q: prof = maxf(prof, mezza - Geometry2D.get_closest_point_to_segment(v, a, b).distance_to(v))
		if prof / 10.0 > best[0]: best = [prof / 10.0, area / 100.0, r.name]
	return best

static func _area(q: PackedVector2Array) -> float:
	var s := 0.0
	for i in q.size(): var j := (i + 1) % q.size(); s += q[i].x * q[j].y - q[j].x * q[i].y
	return s / 2

func _nome(f, via: String) -> String:
	var n: String = f.name
	if n != "" and via != "": return n + " (" + via + ")"
	if n != "": return n
	return via if via != "" else "senza nome"
