extends "res://scripts/g/g3_interni.gd"
## shops.js della web app: locali messi a mano (Cantaro, Torino, Cardinale, Centrale, Nazionale, Armeria, fioraio),
## piazza Garibaldi com'è davvero (portico, parcheggi, alberi, panchine, aiuola, veranda e gazebo del Torino, statua, fontana),
## piazza Cantareddu rialzata col parcheggio sotterraneo, interni per tipo di locale, pizzeria Sanna a due piani, lavoretti.

var CENTRALE: Dictionary
var CARDINALE: Dictionary
var TOR_D := [30330.8, 25269.0]
var TOR_A := -0.549
var CROWDS: Array = []
var PARK_SLOTS: Array = []
var park_t := 0.0
var CANT := {x = 30398.0, y = 25355.0, ux = .496, uy = .868}
var SIDE = null

func road_tangent(x: float, y: float) -> Array:
	var bd := 1e18; var tang := [1.0, 0.0]
	for f: F in cell_l(2, gi(floori(x / CS), floori(y / CS))):
		if f.pr == 0: continue
		var p := f.p
		for i in range(2, p.size(), 2):
			var d := seg_d2(x, y, p[i - 2], p[i - 1], p[i], p[i + 1])
			if d < bd:
				bd = d; var dx := p[i] - p[i - 2]; var dy := p[i + 1] - p[i - 1]; var L := Vector2(dx, dy).length()
				if L == 0: L = 1
				tang = [dx / L, dy / L]
	return [-tang[0], -tang[1]] if tang[0] < 0 else tang
## nome → chiave degli oggetti della mappa (0.31): minuscole, senza accenti, '_' al posto del resto
static func slug_n(n: String) -> String:
	var t := n.to_lower()
	var A := "àáâäèéêëìíîïòóôöùúûüçñ"; var B := "aaaaeeeeiiiioooouuuucn"
	for i in A.length(): t = t.replace(A[i], B[i])
	t = RegEx.create_from_string("[^a-z0-9]+").sub(t, "_", true)
	return t.trim_prefix("_").trim_suffix("_")
static func r1m(v: float) -> float: return roundf(v / PXM * 10) / 10
## 0.31: ogni locale messo a mano e ogni porta spostata è un oggetto della mappa con un nome: posizione e porta stanno nei dati
func place_poi(o: Dictionary) -> Dictionary:
	var v: Dictionary = P("loc." + slug_n(o.n), {pos = [o.x, o.y], porta = [o.dx, o.dy], a = o.a})
	var p := {i = 9000 + POIS.size(), c = o.c, n = o.n, t = o.get("t", ""), custom = o.get("custom", ""), x = v.pos[0] * PXM, y = v.pos[1] * PXM, door = {x = v.porta[0] * PXM, y = v.porta[1] * PXM, a = v.a}}
	POIS.append(p); return p
func fix_poi(re: String, o: Dictionary):
	var rx := RegEx.create_from_string(re)
	for p in POIS:
		if rx.search(p.n):
			if o.has("dx"):
				var v: Dictionary = P("porta." + slug_n(o.get("n", p.n)), {porta = [o.dx, o.dy], a = o.a})
				p.door = {x = v.porta[0] * PXM, y = v.porta[1] * PXM, a = v.a}
			if o.has("n"): p.n = o.n
			return p
	return null

func dopo_core() -> void:
	super()
	# i tre locali del Cantaro, accanto a Idexe'
	var idx = null
	for p in POIS:
		if p.n.to_lower().contains("idexe"): idx = p; break
	if idx:
		var d0 = door_of(idx)
		if d0:
			var tang := road_tangent(d0.x, d0.y)
			for a in [[15, 0, "Bar Il Cantaro", "cafe", "cantaro"], [24, 1, "Pizzeria Sanna", "restaurant", "pizzeria"], [33, 2, "Tabaccheria Il Mago di Oz", "tobacco", "tabacchi"]]:
				var x: float = d0.x + tang[0] * a[0] * PXM; var y: float = d0.y + tang[1] * a[0] * PXM
				var v: Dictionary = P("loc." + slug_n(a[2]), {pos = [r1m(x + (idx.x - d0.x)), r1m(y + (idx.y - d0.y))], porta = [r1m(x), r1m(y)], a = d0.a})
				var p := {i = 9000 + POIS.size(), c = a[1], n = a[2], t = a[3], custom = a[4], x = v.pos[0] * PXM, y = v.pos[1] * PXM}
				p.door = {x = v.porta[0] * PXM, y = v.porta[1] * PXM, a = v.a}; POIS.append(p)
	var tv: Array = P("garibaldi.torino"); TOR_D = [tv[0], tv[1]]; TOR_A = tv[2]
	fix_poi("^Farmacia Bogliolo$", {dx = 30511.6, dy = 25394.6, a = PI / 2})
	fix_poi("^Manunta Sport$", {n = "Manunta Sport Abbigliamento"})
	place_poi({n = "Bar Nazionale", c = 0, t = "ice_cream", custom = "nazionale", x = 30487.5, y = 25386, dx = 30487.5, dy = 25390.3, a = 1.82})
	CENTRALE = place_poi({n = "La Centrale", c = 0, t = "bar", custom = "centrale", x = 30310, y = 25371, dx = 30310, dy = 25366.4, a = -1.795})
	fix_poi("^Torino$", {n = "Caffè Torino", dx = TOR_D[0] + .6 * cos(TOR_A), dy = TOR_D[1] + .6 * sin(TOR_A), a = TOR_A})
	CARDINALE = place_poi({n = "Cardinale caffè", c = 0, t = "cafe", custom = "cardinale", x = 30357, y = 25302, dx = 30356.1, dy = 25298.7, a = -1.338})
	# 0.26: Manunta Sport Calzature e l'Armeria stanno sotto i portici di piazza Garibaldi, poco più su del Caffè Torino,
	# con le porte sul porticato (prima erano finite su via Trento, la via dietro)
	PORT_V = P("garibaldi.portico")
	for m in POIS:
		if m.n == "Manunta" and str(m.t).contains("shoes"):
			m.n = "Manunta Sport Calzature"; por_shop(m, 67)
			POIS.append(por_shop({i = 9000 + POIS.size(), c = 2, n = "Armeria", t = "weapons", custom = "armeria"}, 77))
			break
	# Oschiri: bar pizzeria Rosso 27, viale Italia 24 (indirizzo da Gem). Lì lavoricchia Vicky (0.24)
	ROSSO27 = place_poi({n = "Rosso 27", c = 0, t = "bar", x = 39047, y = 10451, dx = 39045, dy = 10445.5, a = -1.926})
	place_poi({n = "L'Isola fiorita di Pietro Amati", c = 2, t = "florist", custom = "fioraio", x = 30283, y = 25381, dx = 30280.2, dy = 25381, a = PI})
	CROWDS = [{x = CENTRALE.door.x, y = CENTRALE.door.y, a = CENTRALE.door.a, on = false}]
	_piazza_garibaldi()
	_cantareddu()

var ROSSO27: Dictionary
var PORT_V: Array = []
const POR_U := [.477, .879]
const POR_O := [.879, -.477]
const POR_A := -0.497
## porta sotto i portici a s metri dall'inizio della facciata
func por_shop(p: Dictionary, s_: float) -> Dictionary:
	var d0 := {x = (PORT_V[0][0] + POR_U[0] * s_ - POR_O[0] * 1.6) * PXM, y = (PORT_V[0][1] + POR_U[1] * s_ - POR_O[1] * 1.6) * PXM, a = POR_A}
	var v: Dictionary = P("porta." + slug_n(p.n), {porta = [r1m(d0.x), r1m(d0.y)], a = d0.a})
	var d := {x = v.porta[0] * PXM, y = v.porta[1] * PXM, a = v.a}
	p.door = d; p.x = d.x - POR_O[0] * 80; p.y = d.y - POR_O[1] * 80; return p
func locals_update(dt: float) -> void:
	piazza_update(dt); cant_update()
	for s in CROWDS:
		var d := Vector2(player.x - s.x, player.y - s.y).length()
		if d > 1400: s.on = false
		if not s.on and not INT and d < 900:
			s.on = true
			var fx := -sin(s.a); var fy := cos(s.a); var ox := cos(s.a); var oy := sin(s.a)
			for gn in [[-38, 4], [34, 3], [64, 2]]:
				var g: float = gn[0]; var n: int = gn[1]
				for k in n:
					var an := float(k) / n * 6.283 + g; var r := 9 + (k % 2) * 3; var cx: float = s.x + fx * g + ox * 14; var cy: float = s.y + fy * g + oy * 14
					var p := make_ped(cx + cos(an) * r, cy + sin(an) * r)
					if solid_at(p.x, p.y): continue
					p.state = "hang"; p.e = -1; p.ha = atan2(cy - p.y, cx - p.x); p.a = p.ha; p.temper = "rissoso" if randf() < .3 else "normale"; peds.append(p)

# ------------------------------------------------------------------ piazza Garibaldi
func piazza_update(dt: float) -> void:
	park_t -= dt
	if park_t > 0 or INT: return
	park_t = 1
	if PARK_SLOTS.size() < 7: return
	var q0: Dictionary = PARK_SLOTS[6]
	if Vector2(player.x - q0.x, player.y - q0.y).length() > 2000: return
	for q in PARK_SLOTS:
		if not q.full or (q.car and cars.has(q.car)): continue
		if Vector2(player.x - q.x, player.y - q.y).length() < 700: continue
		var busy := false
		for o in cars:
			if Vector2(o.x - q.x, o.y - q.y).length() < 40: busy = true; break
		if busy: continue
		q.car = make_car(q.x, q.y, q.a, ""); cars.append(q.car)
## 0.13.3: ang = verso della cornice di pietra col 3D (INF = è già in un'aiuola, niente cornice)
func _add_tree(x: float, y: float, r: float, ang := 0.0) -> void:
	var k := gi(floori(x / CS), floori(y / CS))
	if not REALT.has(k): REALT[k] = []
	REALT[k].append([x, y, r, ang])
var PANCHINE: Array = []  # [x, y, angolo] delle panchine della piazza: le usa la città 3D (G0.8)
func _piazza_garibaldi() -> void:
	var M := PXM
	for f: F in cell(gi(floori(30320 * M / CS), floori(25210 * M / CS))):
		if f.L == 0 and f.t == 6 and absf(f.bb[0] / M - 30288) < 3 and absf(f.bb[3] / M - 25250) < 3: f.t = 13; f.o = AREA_ORDER[13]
	PORTICO(PORT_V[0][0], PORT_V[0][1], PORT_V[1][0], PORT_V[1][1], PORT_V[2], PORT_V[3], PORT_V[4])
	# fascia tra i pilastri e l'anello: strada con i parcheggi in fila
	var F0: Array = PORT_V[0]; var dd := [.4773, .8788]; var o := [.8788, -.4773]
	var at := func(t: float, v: float) -> Array: return [(F0[0] + dd[0] * t + o[0] * v) * M, (F0[1] + dd[1] * t + o[1] * v) * M]
	var a := atan2(dd[1], dd[0])
	var t := 6.8
	while t <= 83:
		var q: Array = at.call(t, 5.3); PARK_SLOTS.append({x = q[0], y = q[1], a = a, full = randf() < .7, car = null}); t += 5.6
	var band := [at.call(-2, 4), at.call(90, 4), at.call(90, 10.8), at.call(-2, 10.8)]; var A: Array = at.call(4, 6.4); var B: Array = at.call(85.8, 6.4)
	var cx: float = (band[0][0] + band[2][0]) / 2; var cy: float = (band[0][1] + band[2][1]) / 2
	var segni: Array = []
	var tt := 4.0
	while tt <= 86: segni.append([at.call(tt, 4.2), at.call(tt, 6.4)]); tt += 5.6
	DECOR.append({x = cx, y = cy, r = 520, fisso = true, lo = func(x: Ctx) -> void:
		x.fill_style = ROADCOL[4]; x.begin_path()
		for q in band: x.line_to(q[0], q[1])
		x.close_path(); x.fill()
		x.stroke_style = "rgba(245,240,225,.75)"; x.line_width = 1.4; x.begin_path(); x.move_to(A[0], A[1]); x.line_to(B[0], B[1])
		for s in segni: x.move_to(s[0][0], s[0][1]); x.line_to(s[1][0], s[1][1])
		x.stroke()})
	# alberi e panchine lungo i due bracci dell'anello
	var BEN: Array = []
	for r in P("garibaldi.alberi_panchine"):
		var t2 := 12.0
		while t2 <= r[6]:
			_add_tree((r[0] + r[2] * t2 + r[4] * 5.5) * M, (r[1] + r[3] * t2 + r[5] * 5.5) * M, 26, atan2(r[3], r[2]))
			if t2 + 6.5 <= r[6]:
				var x: float = (r[0] + r[2] * (t2 + 6.5) + r[4] * 5.5) * M; var y: float = (r[1] + r[3] * (t2 + 6.5) + r[5] * 5.5) * M; var aa := atan2(r[3], r[2])
				BEN.append([x, y, aa]); add_solid(box_poly(x, y, aa, 9, 2.6), .5)
			t2 += 13
	PANCHINE = BEN
	for b in BEN:
		var bx: float = b[0]; var by: float = b[1]; var ba: float = b[2]
		DECOR.append({x = bx, y = by, r = 14, fisso = true, solo2d = true, lo = func(x: Ctx) -> void:
			x.save(); x.translate(bx, by); x.rotate(ba); x.fill_style = "rgba(0,0,0,.28)"; x.fill_rect(-8, -1, 18, 6)
			x.fill_style = "#3a3a3e"; x.fill_rect(-8, -2.8, 2, 5.6); x.fill_rect(6, -2.8, 2, 5.6); x.fill_style = "#8a6a48"
			var k := -2.4
			while k < 2.5: x.fill_rect(-9, k, 18, 1.1); k += 1.6
			x.restore()})
	# aiuola lunga con alberi a bordo strada (lato est)
	if true:
		var AI: Array = P("garibaldi.aiuola"); var ax: float = AI[0][0]; var ay: float = AI[0][1]; var bx: float = AI[1][0]; var by: float = AI[1][1]; var aa := atan2(by - ay, bx - ax); var L := Vector2(bx - ax, by - ay).length() * M / 2
		var acx := (ax + bx) / 2 * M; var acy := (ay + by) / 2 * M
		add_solid(box_poly(acx, acy, aa, L, 10), .5)
		var t3 := -L + 20
		while t3 <= L - 20: _add_tree(acx + cos(aa) * t3, acy + sin(aa) * t3, 36, INF); t3 += 42
		DECOR.append({x = acx, y = acy, r = L + 30, fisso = true, lo = func(x: Ctx) -> void:
			x.save(); x.translate(acx, acy); x.rotate(aa); x.fill_style = "rgba(0,0,0,.25)"; x.fill_rect(-L + 2, -7, 2 * L, 20)
			x.fill_style = "#b7ad99"; x.fill_rect(-L, -10, 2 * L, 20); x.fill_style = "#5b4330"; x.fill_rect(-L + 2.5, -7.5, 2 * L - 5, 15)
			x.fill_style = "#4f7a3a"
			var u := -L + 8
			while u < L - 6: x.circle(u, fmod(absf(u * 7), 5) - 2, 3.2); u += 9
			x.restore()})
	# Caffè Torino: veranda fissa e gazebo aperto
	var n := [cos(TOR_A), sin(TOR_A)]; var w := [-n[1], n[0]]
	var at2 := func(u: float, v: float) -> Array: return [(TOR_D[0] + n[0] * u + w[0] * v) * M, (TOR_D[1] + n[1] * u + w[1] * v) * M]
	var tbl := func(x: Ctx, tx: float, ty: float) -> void:
		x.fill_style = "rgba(0,0,0,.25)"; x.circle(tx + 2, ty + 3, 5.5); x.fill_style = "#d6d1c4"
		for oo in [-7.5, 7.5]: x.circle(tx + oo, ty, 2.5)
		x.fill_style = "#f4f1ea"; x.circle(tx, ty, 5)
	if true:
		var c0: Array = at2.call(2.4, 0); var vcx: float = c0[0]; var vcy: float = c0[1]; var HU := 22.0; var HV := 57.0
		var TB := [[-9, -28], [9, -28], [0, -47], [-9, 28], [9, 28], [0, 47]]
		add_tettoia(box_poly(vcx, vcy, TOR_A, HU, HV), false, "#2e2c31")
		for q in [[2.4, -5.7, HU, 1.5], [2.4, 5.7, HU, 1.5], [4.6, -3.4, 1.5, 23], [4.6, 3.4, 1.5, 23]]:
			var p: Array = at2.call(q[0], q[1]); add_solid(box_poly(p[0], p[1], TOR_A, q[2], q[3]))
		DECOR.append({x = vcx, y = vcy, r = 70, fisso = true, misto = true, lo = func(x: Ctx) -> void:
			x.save(); x.translate(vcx, vcy); x.rotate(TOR_A); x.fill_style = "rgba(0,0,0,.28)"; x.fill_rect(-HU + 3, -HV + 4, 2 * HU + 9, 2 * HV)
			for k in 3: x.fill_style = ["#a99e89", "#bcb29d", "#cfc5b0"][k]; x.fill_rect(HU + 5.4 - k * 2.7, -11, 2.7, 22); x.fill_style = "rgba(0,0,0,.2)"; x.fill_rect(HU + 5.4 - k * 2.7, -11, .7, 22)
			x.fill_style = "#8f6c48"; x.fill_rect(-HU, -HV, 2 * HU, 2 * HV); x.fill_style = "rgba(0,0,0,.12)"
			var v := -HV
			while v < HV: x.fill_rect(-HU, v, 2 * HU, 1); v += 5
			x.fill_style = "#a3805a"; x.fill_rect(-HU, -9, 2 * HU, 18)
			if senza_ogg: x.restore(); return
			x.stroke_style = "rgba(205,232,240,.9)"; x.line_width = 2; x.begin_path(); x.move_to(-HU, -HV); x.line_to(HU, -HV); x.line_to(HU, -11); x.move_to(HU, 11); x.line_to(HU, HV); x.line_to(-HU, HV); x.stroke()
			for q in TB: tbl.call(x, q[0], q[1])
			x.restore()})
	if true:
		var c1: Array = at2.call(9.6, 0); var gcx: float = c1[0]; var gcy: float = c1[1]; var HU := 42.0; var HV := 50.0
		var g := add_tettoia(box_poly(gcx, gcy, TOR_A, HU, HV), false, "#f3f1ea"); var c := cos(TOR_A); var s := sin(TOR_A)
		for xx in [-24, 24]:
			for yy in [-30, 0, 30]: g.tables.append([gcx + xx * c - yy * s, gcy + xx * s + yy * c])
		var pp2: Array = at2.call(13.8, 0); add_solid(box_poly(pp2[0], pp2[1], TOR_A, 1.5, HV))
		DECOR.append({x = gcx, y = gcy, r = 70, fisso = true, solo2d = true, lo = func(x: Ctx) -> void:
			x.save(); x.translate(gcx, gcy); x.rotate(TOR_A); x.fill_style = "rgba(0,0,0,.08)"; x.fill_rect(-HU, -HV, 2 * HU, 2 * HV)
			x.fill_style = "rgba(160,205,225,.55)"; x.fill_rect(HU - 2, -HV, 3, 2 * HV); x.stroke_style = "rgba(230,245,250,.9)"; x.line_width = 1; x.stroke_rect(HU - 2, -HV, 3, 2 * HV)
			x.fill_style = "#5d5a55"
			for q in [[-HU, -HV], [HU, -HV], [-HU, HV], [HU, HV]]: x.fill_rect(q[0] - 2, q[1] - 2, 4, 4)
			x.restore()})
	# gazebo del Cardinale
	if true:
		var GC: Array = P("garibaldi.gazebo_cardinale"); var p := PackedFloat32Array()
		var gx0 := 1e9; var gx1 := -1e9; var gy0 := 1e9; var gy1 := -1e9
		for q in GC: p.append(q[0]); p.append(q[1]); gx0 = minf(gx0, q[0]); gx1 = maxf(gx1, q[0]); gy0 = minf(gy0, q[1]); gy1 = maxf(gy1, q[1])
		for i in p.size(): p[i] *= M
		var g := add_tettoia(p, false, "#f3f1ea"); var Dd: Dictionary = CARDINALE.door
		var xx := gx0 + 1
		while xx < gx1 + 1:
			var yy := gy0
			while yy < gy1 + .5:
				var X := xx * M; var Y := yy * M
				if pip(p, X, Y) and Vector2(X - Dd.x, Y - Dd.y).length() >= 20:
					var ok := true
					for i in range(0, p.size(), 2):
						var j := (i + 2) % p.size()
						if seg_d2(X, Y, p[i], p[i + 1], p[j], p[j + 1]) < 110: ok = false; break
					if ok: g.tables.append([X, Y])
				yy += 2.6
			xx += 2.6
	# statua di Garibaldi sulla seduta quadrata
	if true:
		var ST: Array = P("garibaldi.statua"); var scx: float = ST[0] * M; var scy: float = ST[1] * M; var sa: float = ST[2]; var c := cos(sa); var s := sin(sa); var R := 36.0; var I := 27.0
		for q in [[0, -31.5, R, 4.5], [0, 31.5, R, 4.5], [-31.5, 0, 4.5, I], [31.5, 0, 4.5, I]]: add_solid(box_poly(scx + q[0] * c - q[1] * s, scy + q[0] * s + q[1] * c, sa, q[2], q[3]))
		DECOR.append({x = scx, y = scy, r = 56, fisso = true, misto = true, lo = func(x: Ctx) -> void:
			if senza_ogg: x.save(); x.translate(scx, scy); x.rotate(sa); x.fill_style = "#6f8a4e"; x.fill_rect(-I, -I, 2 * I, 2 * I); x.restore(); return
			x.save(); x.translate(scx, scy); x.rotate(sa); x.fill_style = "rgba(0,0,0,.28)"; x.fill_rect(-R + 3, -R + 4, 2 * R, 2 * R)
			x.fill_style = "#a8a296"; x.fill_rect(-R, -R, 2 * R, 2 * R); x.fill_style = "#cbc5b8"; x.fill_rect(-R + 1.5, -R + 1.5, 2 * R - 3, 2 * R - 3); x.fill_style = "#6f8a4e"; x.fill_rect(-I, -I, 2 * I, 2 * I)
			x.fill_style = "rgba(255,255,255,.15)"
			var k := -R + 9
			while k < R: x.fill_rect(k, -R, .8, R - I); x.fill_rect(k, I, .8, R - I); k += 9
			x.stroke_style = "rgba(60,50,40,.5)"; x.line_width = 1; x.stroke_rect(-R, -R, 2 * R, 2 * R); x.stroke_rect(-I, -I, 2 * I, 2 * I)
			x.fill_style = "#8f897c"; x.fill_rect(-10, -10, 20, 20); x.fill_style = "#b4ada0"; x.fill_rect(-8.5, -8.5, 17, 17); x.restore(),
			hi = func(x: Ctx) -> void:
			if senza_ogg: return
			x.save(); x.translate(scx, scy); x.fill_style = "rgba(0,0,0,.3)"; x.begin_path(); x.ellipse(7, 10, 8, 12, sa, 0, PI2); x.fill(); x.rotate(sa + PI / 2); x.scale(1.4, 1.4)
			var Bc := "#55664a"; var Bl := "#7d9068"; var Bd := "#34402c"; x.fill_style = Bd; x.begin_path(); x.ellipse(-2, 0, 4.5, 7.5, 0, 0, PI2); x.fill()
			x.fill_style = Bc; x.begin_path(); x.ellipse(0, 0, 3.4, 6.4, 0, 0, PI2); x.fill(); x.stroke_style = Bd; x.line_width = .7; x.stroke()
			x.stroke_style = Bc; x.line_width = 2; x.begin_path(); x.move_to(1, 4.5); x.line_to(6, 7.5); x.stroke()
			x.stroke_style = "#9aa48c"; x.line_width = .9; x.begin_path(); x.move_to(-1, 5.6); x.line_to(7.5, 5.2); x.stroke()
			x.fill_style = Bl; x.begin_path(); x.arc(.6, 0, 2.6, 0, PI2); x.fill(); x.stroke_style = Bd; x.line_width = .6; x.stroke()
			x.fill_style = Bd; x.begin_path(); x.arc(.3, 0, 1.6, 0, PI2); x.fill(); x.fill_rect(1.4, -1.2, 1.6, 2.4); x.restore()})
	# fontana a raso
	if true:
		var FG: Array = P("garibaldi.fontana"); FONT_GAR = FG; var fcx: float = FG[0] * M; var fcy: float = FG[1] * M; var R := 32.0; var N := 12; var J: Array = []
		var wet := Ctx.radial(fcx, fcy, 4, fcx, fcy, 46); wet.add_color_stop(0, "rgba(40,55,70,.55)"); wet.add_color_stop(.75, "rgba(40,55,70,.35)"); wet.add_color_stop(1, "rgba(40,55,70,0)")
		for j in N:
			var a0 := float(j) / N * 6.2832; var a1 := a0 + PI / 2
			J.append([fcx + cos(a0) * R, fcy + sin(a0) * R, fcx + cos(a1) * R, fcy + sin(a1) * R, j * .9, a0])
		DECOR.append({x = fcx, y = fcy, r = 70, r_hi = 70, lo = func(x: Ctx) -> void:
			x.fill_style = "#6d6a66"; x.circle(fcx, fcy, 42); x.fill_style = wet; x.circle(fcx, fcy, 46)
			x.stroke_style = "rgba(255,255,255,.12)"; x.line_width = 1
			if not suolo_fermo():  # col 3D l'acqua è vera (Citta3D._fontane), qui restano il fondo e gli ugelli
				for k in 3: x.begin_path(); x.arc(fcx, fcy, 12 + k * 11 + fmod(time * 6, 11), 0, PI2); x.stroke()
			for q in J:
				x.save(); x.translate(q[0], q[1]); x.rotate(q[5]); x.fill_style = "#2a2b2e"; x.fill_rect(-2.5, -4, 5, 8); x.fill_style = "#55575c"
				var k := -3
				while k < 4: x.fill_rect(-2, k, 4, .8); k += 2
				x.restore()
			if suolo_fermo(): return
			x.fill_style = Color(1, 1, 1, .1 + .06 * sin(time * 2)); x.begin_path(); x.ellipse(fcx - 14, fcy - 10, 10, 4, -.6, 0, PI2); x.fill(),
			hi = func(x: Ctx) -> void:
			if suolo_fermo(): return
			for q in J:
				var h := clamp_(sin(time * 1.4 + q[4]) * 1.4, 0, 1)
				if h < .05: continue
				var Hh := 26 * h; var mx: float = (q[0] + q[2]) / 2; var my: float = (q[1] + q[3]) / 2
				x.stroke_style = "rgba(0,0,0,.07)"; x.line_width = 2; x.begin_path(); x.move_to(q[0], q[1]); x.line_to(q[2], q[3]); x.stroke()
				x.stroke_style = Color(225 / 255.0, 242 / 255.0, 1, .35 + .35 * h); x.line_width = 1.6; x.begin_path(); x.move_to(q[0], q[1]); x.quadratic_curve_to(mx, my - 2 * Hh, q[2], q[3]); x.stroke()
				x.fill_style = "rgba(240,250,255,.8)"
				for k in range(1, 9):
					var t4 := fmod(k / 9.0 + time * .9 + q[4], 1.0); var px: float = q[0] + (q[2] - q[0]) * t4; var py: float = q[1] + (q[3] - q[1]) * t4 - 4 * Hh * t4 * (1 - t4)
					x.fill_rect(px - .8, py - .8, 1.6, 1.6)
				var sp := fmod(time * 2.2 + q[4], 1.0); x.stroke_style = Color(230 / 255.0, 245 / 255.0, 1, .6 * (1 - sp) * h); x.line_width = 1
				x.begin_path(); x.arc(q[2], q[3], 2 + sp * 6, 0, PI2); x.stroke()
				x.begin_path(); x.arc(q[0], q[1], 1.5 + h * 1.5, 0, PI2); x.stroke()})

var FONT_GAR: Array = []
# ------------------------------------------------------------------ piazza Cantareddu
func _cant_loc(x: float, y: float) -> Array:
	var E_ := CANT; var vx: float = -E_.uy; var vy: float = E_.ux
	var dx: float = x / PXM - E_.x; var dy: float = y / PXM - E_.y
	return [dx * E_.ux + dy * E_.uy, dx * vx + dy * vy]
func _cantareddu() -> void:
	var E_ := CANT; var M := PXM; var vx: float = -E_.uy; var vy: float = E_.ux
	E_.ox = (E_.x - E_.ux * 4) * M; E_.oy = (E_.y - E_.uy * 4) * M; E_.oa = atan2(-E_.uy, -E_.ux)
	var sq = null
	for f: F in cell(gi(floori(30418 * M / CS), floori(25385 * M / CS))):
		if f.L == 0 and f.t == 13 and pip(f.p, 30418 * M, 25385 * M): sq = f; break
	if sq: RAISED.append({p = sq.p, bb = sq.bb, allow = func(x: float, y: float) -> bool:
		var uv := _cant_loc(x, y); return uv[0] > -1 and uv[0] < 7 and absf(uv[1]) < 3.2})
	var a := atan2(E_.uy, E_.ux); var cx: float = E_.x * M; var cy: float = E_.y * M
	var px: float = cx + (-E_.ux * 4 + vx * 3.8) * M; var py: float = cy + (-E_.uy * 4 + vy * 3.8) * M
	DECOR.append({x = cx, y = cy, r = 120, fisso = true, lo = func(x: Ctx) -> void:
		x.save(); x.translate(cx, cy); x.rotate(a)
		var g := Ctx.linear(0, 0, 62, 0); g.add_color_stop(0, "#5a5b60"); g.add_color_stop(1, "#141417"); x.fill_style = g; x.fill_rect(0, -27, 62, 54)
		x.fill_style = "#b9b3a6"; x.fill_rect(0, -31, 62, 4); x.fill_rect(0, 27, 62, 4); x.fill_style = "rgba(0,0,0,.35)"
		var u := 6
		while u < 62: x.fill_rect(u, -27, 1.5, 54); u += 8
		var v := -27
		while v < 27: x.fill_style = "#e8c13a"; x.fill_rect(-2, v, 5, 4.5); x.fill_style = "#1b1b1e"; x.fill_rect(-2, v + 4.5, 5, 4.5); v += 9
		x.restore(),
		hi = func(x: Ctx) -> void:
		x.save(); x.translate(px, py); x.fill_style = "rgba(0,0,0,.3)"; x.fill_rect(-9, -7, 24, 24)
		x.fill_style = "#3a3a3e"; x.fill_rect(-1.5, -1.5, 3, 3); x.fill_style = "#1e5bd0"; x.fill_rect(-12, -12, 24, 24); x.stroke_style = "#fff"; x.line_width = 2; x.stroke_rect(-10.5, -10.5, 21, 21)
		x.fill_style = "#fff"; x.font("900 18px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_text("P", 0, 1)
		if Vector2(player.x - cx, player.y - cy).length() < 400:
			x.font("800 8px Rubik, sans-serif"); x.line_width = 3; x.stroke_style = "rgba(0,0,0,.8)"; x.stroke_text("PARCHEGGIO", 0, 20); x.fill_text("PARCHEGGIO", 0, 20)
		x.restore()})
func cant_update() -> void:
	if INT: return
	var o: E = player.in_car if player.in_car else player
	var uv := _cant_loc(o.x, o.y)
	if uv[0] > 1.2 and uv[0] < 6 and absf(uv[1]) < 2.8: enter_garage(CANT)

# ------------------------------------------------------------------ interni dei locali
func shop_kind(p: Dictionary) -> String:
	var t: String = (str(p.get("t", "")) + " " + p.n.to_lower())
	var cu: String = p.get("custom", "")
	if cu == "pizzeria": return "pizzeria"
	if cu == "cardinale": return "cardinale"
	if cu == "nazionale": return "gelateria"
	if cu == "centrale": return "centrale"
	if cu == "armeria": return "armeria"
	var m := func(re: String) -> bool: return RegEx.create_from_string(re).search(t) != null
	if m.call("florist|fiorist|fiorai|fiorit"): return "fioraio"
	if m.call("farmac|pharmacy|chemist|herbal|erboris|optic|ottic|hearing|acustic"): return "farmacia"
	if m.call("tobacco|tabacc|newsagent|edicol|stationery|cartoler|ticket|copyshop"): return "tabacchi"
	if m.call("clothes|shoes|abbigli|moda|boutique|calzat|sport|tailor|sewing|jewel|gioiell"): return "abiti"
	if m.call("hairdress|parrucch|barbier|acconc|estetic|beauty"): return "parrucchiere"
	if m.call("bakery|pastry|panific|pasticc|forno|dolci|dairy|latter"): return "forno"
	if m.call("supermarket|convenience|greengrocer|butcher|alimentar|market|conad|despar|eurospin|lidl|sisa|crai|macell|ortofr|beverages|alcohol|wine|coffee"): return "market"
	if m.call("hardware|ferrament|agrarian|plumbing|houseware|trade|edil|car_repair|car"): return "ferramenta"
	if p.c == 0: return "bar"
	if p.c == 1: return "ristorante"
	return "negozio"
const PALE := ["#d9c9a8", "#c9c2b4", "#b9a585", "#8a6a4a", "#e6e2d8"]
func bartender() -> Dictionary:
	return {skin = int(randf() * 5), hair = int(randf() * 6), style = int(randf() * 5), width = 1, shirtHex = pick(["#f2f0ea", "#1d1d1f", "#7a1f1f"]), pants = 0}
func make_shop_interior(p: Dictionary) -> Dictionary:
	var k := shop_kind(p)
	if k == "pizzeria": return make_pizzeria(p)
	var R := Rnd.new(int(p.i) * 7 + 3)
	var I := {name = p.n, kind = k, w = 150.0, h = 200.0, floors = [], walls = [], solids = [], chairs = [], npcs = [], svc = [], stairs = []}
	var staff := func(x: float, y: float, a: float) -> void: I.npcs.append({x = x, y = y, a = a, look = bartender(), walk = 0.0})
	var S := func(r: Array, kk: String, l = null, o := {}) -> void:
		var s := {r = r, k = kk}
		if l: s.l = l
		s.merge(o); I.solids.append(s)
	var floor_ := func(c: String, o := {}) -> void:
		var f := {r = [0, 0, I.w, I.h], c = c}; f.merge(o); I.floors.append(f)
	var seat := func(i: int, a: float) -> void: I.npcs.append({x = I.chairs[i][0], y = I.chairs[i][1], a = a, look = bartender(), seated = true, walk = 0.0})
	match k:
		"bar":
			I.w = 150.0; I.h = 225.0; floor_.call(pick(PALE), {wood = R.n() < .5, tile = 12})
			S.call([0, 20, 12, 150], "bottiglie"); S.call([38, 30, 22, 125], "banco", "Banco"); S.call([66, 6, 40, 12], "macchinacaffe")
			staff.call(22, 92, 0); I.svc.append({x = 72, y = 92, label = "ORDINA", items = [{n = "Caffè", p = 1.5, hp = 15}, {n = "Panino", p = 4, hp = 40}]})
			for q in [[105, 55], [110, 120], [100, 180]]: S.call([q[0] - 11, q[1] - 11, 22, 22], "tavolo"); I.chairs.append([q[0] - 17, q[1]]); I.chairs.append([q[0] + 17, q[1]])
			if R.n() < .7: seat.call(2, 0)
			if p.get("custom") == "cantaro":
				I.name = "Bar Il Cantaro"; I.svc.append({x = 72, y = 150, label = "LAVORETTO", job = "commissione", giver = "Marilena", items = [{n = "Una commissione per Marilena", p = 0, hp = 0}]})
			else: I.svc.append({x = 72, y = 150, label = "LAVORETTO", job = "commissione", giver = "il barista", items = [{n = "Una commissione", p = 0, hp = 0}]})
		"cardinale":
			I.w = 210.0; I.h = 240.0; floor_.call("#cdb894", {wood = true}); I.name = "Cardinale caffè"; I.floors.append({r = [144, 0, 66, 64], c = "#d9dcdf", tile = 9})
			I.walls.append([140, 0, 4, 64]); I.walls.append([144, 64, 44, 4]); S.call([150, 6, 56, 20], "cucina", "Cucina"); staff.call(178, 40, -PI / 2)
			S.call([0, 0, 96, 16], "bottiglie"); S.call([12, 28, 84, 20], "banco", "Bancone bar"); S.call([100, 4, 36, 12], "macchinacaffe"); staff.call(54, 22, PI / 2)
			I.svc.append({x = 54, y = 62, label = "ORDINA", items = [{n = "Caffè", p = 1.3, hp = 15}, {n = "Cornetto", p = 1.5, hp = 20}, {n = "Spremuta", p = 3, hp = 25}]})
			I.svc.append({x = 118, y = 84, label = "PRANZO", items = [{n = "Menù del giorno", p = 13, hp = 100}, {n = "Primo e caffè", p = 9, hp = 70}]})
			for r in 3:
				for c in 2:
					var tx := 52 + c * 96; var ty := 118 + r * 44; S.call([tx - 15, ty - 11, 30, 22], "tavolo", null, {sq = true}); I.chairs.append([tx - 21, ty]); I.chairs.append([tx + 21, ty])
			seat.call(1, PI); seat.call(6, 0); seat.call(7, PI)
			I.talk = [["narr", "Al Cardinale si prende il caffè al banco e a mezzogiorno si pranza: tovaglie a quadri e profumo di sugo dalla cucina."]]
		"gelateria":
			I.w = 170.0; I.h = 220.0; floor_.call("#e8e2d6", {check = "#3a3430", tile = 14}); I.name = "Bar Nazionale"
			S.call([0, 0, 170, 16], "bottiglie"); S.call([128, 18, 36, 12], "macchinacaffe"); S.call([18, 46, 112, 24], "vetrinaGelati", "Gelati"); S.call([130, 46, 26, 24], "banco")
			staff.call(74, 32, PI / 2); I.svc.append({x = 74, y = 86, label = "ORDINA", items = [{n = "Coppetta di gelato", p = 2.5, hp = 20}, {n = "Caffè", p = 1.2, hp = 15}, {n = "Granita al limone", p = 3, hp = 25}]})
			for q in [[34, 128], [136, 128], [34, 186], [136, 186]]: S.call([q[0] - 11, q[1] - 11, 22, 22], "tavolo"); I.chairs.append([q[0] - 17, q[1]]); I.chairs.append([q[0] + 17, q[1]])
			seat.call(0, 0); seat.call(5, PI)
			I.talk = [["narr", "Il Bar Nazionale: vetrina dei gelati, specchi vecchi e il profumo del caffè. Qui il tempo va piano."]]
		"centrale":
			I.w = 180.0; I.h = 230.0; floor_.call("#2f2f36", {tile = 15}); I.name = "La Centrale"; I.party = true
			S.call([0, 20, 12, 150], "bottiglie"); S.call([34, 30, 22, 120], "banco", "Banco"); S.call([64, 6, 40, 12], "macchinacaffe"); S.call([150, 6, 26, 26], "cassa"); S.call([150, 196, 26, 26], "cassa")
			staff.call(20, 90, 0); I.svc.append({x = 68, y = 92, label = "ORDINA", items = [{n = "Birra", p = 3, hp = 5}, {n = "Spritz", p = 4, hp = 5}, {n = "Panino", p = 4, hp = 40}]})
			I.svc.append({x = 68, y = 150, label = "LAVORETTO", job = "commissione", giver = "il barista", items = [{n = "Una commissione per il barista", p = 0, hp = 0}]})
			I.svc.append({x = 150, y = 120, label = "PARLA", job = "chiacchiere", items = [{n = "Fai due chiacchiere", p = 0, hp = 0}]})
			for q in [[118, 62, 4], [110, 150, 3], [150, 170, 3]]:
				for i in q[2]:
					var an = float(i) / q[2] * 6.283; I.npcs.append({x = q[0] + cos(an) * 13, y = q[1] + sin(an) * 13, a = an + PI, look = bartender(), walk = 0.0})
			I.talk = [["narr", "Musica alta, risate, gente che si saluta da un tavolo all'altro: La Centrale è il posto dove a Ozieri succede tutto."]]
		"armeria":
			I.w = 160.0; I.h = 190.0; floor_.call("#9c9a94", {tile = 16}); S.call([0, 0, 160, 16], "metallo"); S.call([0, 20, 16, 130], "metallo"); S.call([144, 20, 16, 130], "metallo"); S.call([40, 56, 80, 20], "banco", "Bancone"); staff.call(80, 42, PI / 2)
			I.svc.append({x = 80, y = 96, label = "COMPRA", armeria = 1, items = [{n = "Armeria", p = 0, hp = 0}]})
			I.talk = [["narr", "L'armiere alza gli occhi dal bancone: \"Buongiorno. Guardi pure con calma, e se ha domande chieda.\""]]
		"fioraio":
			I.w = 150.0; I.h = 180.0; floor_.call("#e6ece0", {tile = 12})
			S.call([0, 0, 150, 18], "fiori"); S.call([0, 22, 16, 110], "fiori"); S.call([134, 22, 16, 110], "fiori"); S.call([44, 60, 62, 22], "banco", "Banco"); staff.call(75, 46, PI / 2)
			I.svc.append({x = 75, y = 96, label = "COMPRA", items = [{n = "Mazzo di fiori", p = 12, hp = 0, item = "fiori"}, {n = "Una rosa", p = 3, hp = 0, item = "fiori"}]})
		"ristorante":
			I.w = 200.0; I.h = 250.0; floor_.call(pick(PALE), {wood = true})
			S.call([150, 170, 50, 26], "banco", "Cassa"); staff.call(176, 212, -PI / 2)
			I.svc.append({x = 150, y = 218, label = "MANGIA", items = [{n = "Menù del giorno", p = 12, hp = 100}]})
			I.svc.append({x = 120, y = 200, label = "LAVORETTO", job = "consegna", giver = "il ristorante", items = [{n = "Consegna a domicilio", p = 0, hp = 0}]})
			for r in 3:
				for c in 2:
					var tx := 40 + c * 70; var ty := 40 + r * 60; S.call([tx - 14, ty - 12, 28, 24], "tavolo", null, {sq = true}); I.chairs.append([tx - 20, ty]); I.chairs.append([tx + 20, ty])
			seat.call(1, PI)
		"farmacia":
			I.w = 160.0; I.h = 190.0; floor_.call("#eef0f1", {tile = 12})
			S.call([0, 0, 160, 16], "farmascaffale"); S.call([0, 30, 14, 120], "farmascaffale"); S.call([146, 30, 14, 120], "farmascaffale"); S.call([30, 58, 100, 18], "bancoBianco", "Banco")
			S.call([64, 104, 32, 22], "espositore"); staff.call(80, 40, PI / 2); I.sign = "croce"
			I.svc.append({x = 80, y = 88, label = "COMPRA", items = [{n = "Kit di pronto soccorso", p = 25, hp = 100}, {n = "Cerotti", p = 5, hp = 25}]})
		"abiti":
			I.w = 160.0; I.h = 200.0; floor_.call("#ece7df", {wood = R.n() < .6})
			S.call([0, 0, 160, 14], "appendiabiti"); S.call([0, 20, 14, 130], "appendiabiti"); S.call([40, 50, 26, 26], "stender"); S.call([90, 50, 26, 26], "stender"); S.call([40, 110, 26, 26], "stender"); S.call([90, 110, 26, 26], "stender")
			S.call([140, 20, 20, 40], "camerino", "Camerino"); S.call([124, 150, 36, 22], "banco", "Cassa"); I.mann = [[110, 170], [30, 170]]; staff.call(142, 140, PI / 2)
			I.svc.append({x = 132, y = 184, label = "COMPRA", items = [{n = "Maglia nuova", p = 25, hp = 0, look = "shirt"}, {n = "Pantaloni nuovi", p = 30, hp = 0, look = "pants"}]})
		"market", "forno":
			I.w = 170.0; I.h = 210.0; floor_.call("#dcdad4", {tile = 14})
			if k == "forno":
				S.call([20, 40, 130, 22], "vetrina", "Bancone"); S.call([0, 0, 170, 16], "pane"); staff.call(85, 24, PI / 2)
				I.svc.append({x = 85, y = 76, label = "COMPRA", items = [{n = "Pane e focaccia", p = 3, hp = 30}, {n = "Seadas", p = 4, hp = 35}]})
			else:
				S.call([0, 0, 170, 16], "frigo2"); S.call([0, 20, 14, 140], "frutta"); S.call([40, 40, 14, 100], "gondola"); S.call([80, 40, 14, 100], "gondola"); S.call([120, 40, 14, 100], "gondola")
				S.call([20, 168, 40, 20], "cassaNastro", "Cassa"); staff.call(40, 160, PI / 2)
				I.svc.append({x = 70, y = 190, label = "COMPRA", items = [{n = "Acqua e snack", p = 2, hp = 10}, {n = "Spesa veloce", p = 6, hp = 45}]})
		"parrucchiere":
			I.w = 150.0; I.h = 180.0; floor_.call("#e9e4dc", {tile = 10})
			S.call([0, 20, 12, 120], "specchio")
			for y in [40, 80, 120]: S.call([16, y - 10, 20, 20], "poltrona")
			S.call([120, 10, 30, 40], "lavatesta"); S.call([110, 140, 40, 20], "banco", "Cassa")
			staff.call(44, 80, PI); I.npcs.append({x = 26, y = 40, a = PI, look = bartender(), seated = true, walk = 0.0})
			I.svc.append({x = 60, y = 120, label = "TAGLIO", items = [{n = "Taglio nuovo", p = 15, hp = 0, look = "hair"}]})
		"tabacchi":
			I.w = 140.0; I.h = 170.0; floor_.call("#cfc8bb", {tile = 12})
			S.call([0, 0, 140, 18], "sigarette"); S.call([20, 40, 100, 18], "banco", "Banco"); S.call([0, 70, 14, 80], "riviste"); S.call([110, 100, 24, 24], "lotto", "Lotto"); staff.call(70, 26, PI / 2)
			I.svc.append({x = 70, y = 72, label = "COMPRA", items = [{n = "Gratta e vinci", p = 2, hp = 0, item = "gratta"}, {n = "Acqua", p = 1, hp = 5}]})
			if p.get("custom") == "tabacchi": I.name = "Tabaccheria Il Mago di Oz"
		"ferramenta":
			I.w = 160.0; I.h = 200.0; floor_.call("#bdbab2", {tile = 16})
			S.call([0, 0, 160, 16], "metallo"); S.call([0, 20, 16, 140], "metallo"); S.call([50, 40, 16, 100], "metallo"); S.call([100, 40, 16, 100], "metallo"); S.call([120, 160, 40, 22], "banco", "Banco"); staff.call(140, 150, PI / 2)
			I.svc.append({x = 128, y = 190, label = "COMPRA", items = [{n = "Attrezzi (nessun effetto, per ora)", p = 5, hp = 0}]})
		_:
			I.w = 150.0; I.h = 190.0; floor_.call(pick(PALE), {tile = 12})
			S.call([0, 0, 150, 16], "scatole"); S.call([0, 20, 14, 120], "scatole"); S.call([40, 60, 30, 30], "espositore"); S.call([90, 60, 30, 30], "espositore"); S.call([110, 150, 40, 22], "banco", "Cassa"); staff.call(130, 140, PI / 2)
			I.svc.append({x = 118, y = 180, label = "COMPRA", items = [{n = "Acqua e snack", p = 2, hp = 10}]})
	I.door = {x = I.w * 0.5, w = 40.0}; I.spawn = [I.door.x, I.h - 18]
	return I

# ------------------------------------------------------------------ pizzeria Sanna: piano terra e soppalco
var SUPPIO := {x = 84.0, y = 26.0, a = PI / 2, walk = 0.0, look = {skin = 2, hair = 5, style = 0, width = 1.18, shirtHex = "#f2f0ea", pants = 0}, name = "Supio"}
func make_pizzeria(_p: Dictionary) -> Dictionary:
	var G_ := {name = "Pizzeria Sanna", kind = "pizzeria", w = 100.0, h = 175.0, floors = [{r = [0, 0, 100, 175], c = "#b99a76", tile = 11}, {r = [0, 0, 48, 44], c = "#d9d2c4", tile = 8}], walls = [], chairs = [], npcs = [], svc = [], stairs = [],
		solids = [{r = [0, 0, 46, 18], k = "fornoLegna", l = "Forno"}, {r = [0, 22, 40, 10], k = "piano"}, {r = [0, 48, 14, 14], k = "frigo3"}, {r = [0, 64, 14, 14], k = "frigo3"},
			{r = [56, 40, 44, 16], k = "banco", l = "Bancone"}, {r = [86, 56, 14, 30], k = "banco"}, {r = [8, 104, 16, 16], k = "tavolo", sq = true}, {r = [8, 136, 16, 16], k = "tavolo", sq = true}],
		bagno = {x = 0, y = 84, h = 14}, stepsR = [70, 96, 30, 64], door = {x = 42.0, w = 30.0}, spawn = [42, 160]}
	G_.chairs.append([30, 112]); G_.chairs.append([30, 144])
	var pizzaiolo := {x = 22.0, y = 40.0, a = -PI / 2, walk = 0.0, look = {skin = 1, hair = 0, style = 1, width = 1.05, shirtHex = "#f2f0ea", pants = 0}}
	G_.npcs.append_array([SUPPIO, pizzaiolo, {x = 30.0, y = 144.0, a = PI, look = bartender(), seated = true, walk = 0.0}])
	G_.svc.append({x = 70, y = 70, label = "ORDINA", items = [{n = "Pizza al taglio", p = 3, hp = 30}, {n = "Pizza intera", p = 7, hp = 70}]})
	G_.svc.append({x = 66, y = 30, label = "LAVORETTO", job = "consegna", giver = "Supio", items = [{n = "Consegna pizze per Supio", p = 0, hp = 0}]})
	var Up := {name = "Pizzeria Sanna · soppalco", kind = "soppalco", w = 100.0, h = 125.0, floors = [{r = [0, 0, 100, 125], c = "#a3825e", wood = true}], walls = [], chairs = [], npcs = [], svc = [], stairs = [],
		solids = [{r = [0, 72, 62, 53], k = "vuoto"}, {r = [10, 14, 18, 18], k = "tavolo", sq = true}, {r = [44, 14, 18, 18], k = "tavolo", sq = true}, {r = [76, 30, 18, 18], k = "tavolo", sq = true}, {r = [76, 62, 14, 14], k = "tavolo", sq = true}],
		stepsR = [66, 96, 34, 29], door = {x = 0.0, w = 0.0}, spawn = [82, 92]}
	Up.chairs.append_array([[19, 40], [53, 40], [70, 39], [94, 39]])
	Up.npcs.append_array([{x = 19.0, y = 40.0, a = -PI / 2, look = bartender(), seated = true, walk = 0.0}, {x = 53.0, y = 40.0, a = -PI / 2, look = bartender(), seated = true, walk = 0.0}])
	G_.talk = [["suppio", "Ajò, {nome}! Ti faccio una pizza? Oppure, se hai una macchina, ho delle consegne da fare."]]
	G_.stairs.append({trig = [70, 96, 30, 12], to = Up, spawn = [82, 90], msg = "Soppalco"})
	Up.stairs.append({trig = [66, 116, 34, 9], to = G_, spawn = [84, 112], msg = "Piano terra"})
	return G_

# ------------------------------------------------------------------ arredi
func draw_furniture(x: Ctx, o: Dictionary) -> bool:
	var r: Array = o.r; var ox: float = r[0]; var oy: float = r[1]; var w: float = r[2]; var h: float = r[3]
	var box := func(c: String) -> void: x.fill_style = c; rrc(x, ox, oy, w, h, 2)
	var hz := w > h
	match o.k:
		"macchinacaffe": box.call("#9aa0a8"); x.fill_style = "#222"; x.fill_rect(ox + 4, oy + 3, 8, 6); x.fill_rect(ox + 16, oy + 3, 8, 6); x.fill_style = "#c0392b"; x.fill_rect(ox + 30, oy + 4, 5, 4)
		"farmascaffale":
			box.call("#f7f8f8"); var n := floori((w if hz else h) / 9)
			for i in n:
				x.fill_style = ["#2f9e57", "#e8f0f6", "#3b82c4", "#f2f0ea", "#e8473b"][i % 5]
				if hz: x.fill_rect(ox + 2 + i * 9, oy + 3, 7, h - 6)
				else: x.fill_rect(ox + 3, oy + 2 + i * 9, w - 6, 7)
		"bancoBianco": box.call("#f4f4f2"); x.fill_style = "#2f9e57"; x.fill_rect(ox, oy + h - 3, w, 3); x.fill_style = "#ccc"; x.fill_rect(ox + 10, oy + 4, 10, 8)
		"espositore":
			box.call("#e6e1d6")
			for i in 4: x.fill_style = ["#e8473b", "#3b82c4", "#f2b632", "#2f9e57"][i]; x.fill_rect(ox + 4 + (i % 2) * (w / 2 - 2), oy + 4 + (i / 2) * (h / 2 - 2), w / 2 - 6, h / 2 - 6)
		"appendiabiti":
			box.call("#3a3530"); var n := floori((w if hz else h) / 6)
			for i in n:
				x.fill_style = ["#b8312f", "#2c5aa0", "#e0a526", "#ddd", "#2f7d4f", "#1d1d1f", "#8e44ad"][(i * 3) % 7]
				if hz: x.fill_rect(ox + 1 + i * 6, oy + 2, 5, h + 6)
				else: x.fill_rect(ox + 2, oy + 1 + i * 6, w + 6, 5)
		"stender":
			x.stroke_style = "#888"; x.line_width = 1.5; x.begin_path(); x.arc(ox + w / 2, oy + h / 2, w / 2 - 2, 0, PI2); x.stroke()
			for i in 10:
				var a := i / 10.0 * 6.283; x.fill_style = ["#b8312f", "#2c5aa0", "#e0a526", "#ddd", "#2f7d4f"][i % 5]
				x.save(); x.translate(ox + w / 2 + cos(a) * (w / 2 - 2), oy + h / 2 + sin(a) * (h / 2 - 2)); x.rotate(a); x.fill_rect(-1, -4, 6, 8); x.restore()
		"camerino":
			box.call("#6b2f3a"); x.fill_style = "#8a3d4a"
			var i := 0.0
			while i < h: x.fill_rect(ox, oy + i, w, 2); i += 5
		"vetrinaGelati":
			box.call("#6b4a30"); x.fill_style = "rgba(210,235,245,.75)"; x.fill_rect(ox + 3, oy + 3, w - 6, h - 6)
			var n := floori((w - 8) / 11); var cs := ["#f4e7c5", "#7a4a2a", "#f2a7b8", "#9fd36b", "#f6d54a", "#e8473b", "#fffaf0", "#c98a45"]
			for i in n:
				for j in 2: x.fill_style = cs[(i * 2 + j) % cs.size()]; rrc(x, ox + 5 + i * 11, oy + 5 + j * (h / 2 - 4), 9, h / 2 - 7, 2)
		"cassa":
			box.call("#1b1b20"); var pp := 1 + .12 * maxf(0, sin(time * 25.1)); x.fill_style = "#444"; x.circle(ox + w / 2, oy + h / 2, w * .36 * pp); x.fill_style = "#111"; x.circle(ox + w / 2, oy + h / 2, w * .16)
		"fiori":
			box.call("#5b6b4a"); var n := floori((w if hz else h) / 10)
			for i in n:
				var cx := ox + 5 + i * 10 if hz else ox + w / 2; var cy := oy + h / 2 if hz else oy + 5 + i * 10
				x.fill_style = "#3d5a2a"; x.circle(cx, cy, 4.5); x.fill_style = ["#e8473b", "#f2b632", "#f4f1ea", "#c084fc", "#ff7ab8"][i % 5]
				for k in 4: x.circle(cx + cos(k * 1.57 + i) * 2.2, cy + sin(k * 1.57 + i) * 2.2, 1.6)
		"vetrina":
			box.call("#7b5a3a"); x.fill_style = "rgba(200,230,240,.6)"; x.fill_rect(ox + 3, oy + 3, w - 6, h - 6)
			for i in 14: x.fill_style = "#c98a45" if i % 3 else "#e8c27a"; x.begin_path(); x.ellipse(ox + 8 + i * 9, oy + h / 2, 4, 3, 0, 0, PI2); x.fill()
		"pane":
			box.call("#6b4a30")
			for i in int(ceil(w / 10)): x.fill_style = "#c98a45"; x.begin_path(); x.ellipse(ox + 6 + i * 10, oy + h / 2, 4.5, 4, 0, 0, PI2); x.fill()
		"frigo2":
			box.call("#e9eef2"); x.fill_style = "rgba(110,170,220,.55)"
			for i in int(ceil(w / 24)): x.fill_rect(ox + 3 + i * 24, oy + 3, 20, h - 6)
		"frutta":
			var n := floori(h / 14)
			for i in n:
				x.fill_style = "#8a6a48"; x.fill_rect(ox, oy + i * 14, w, 13); x.fill_style = ["#e8473b", "#f2b632", "#5fae3a", "#e67e22", "#8e44ad"][i % 5]
				for j in 4: x.circle(ox + 3 + (j % 2) * 7, oy + i * 14 + 3 + (j / 2) * 6, 2.6)
		"gondola":
			box.call("#c7c9cc"); var n := floori(h / 8)
			for i in n: x.fill_style = ["#e8473b", "#3b82c4", "#f2b632", "#2f9e57", "#f2f0ea", "#e67e22"][(i + int(ox)) % 6]; x.fill_rect(ox + 2, oy + 1 + i * 8, w / 2 - 3, 7); x.fill_rect(ox + w / 2 + 1, oy + 1 + i * 8, w / 2 - 3, 7)
		"cassaNastro": box.call("#3a3a3f"); x.fill_style = "#111"; x.fill_rect(ox + 3, oy + 4, w - 14, h - 8); x.fill_style = "#ddd"; x.fill_rect(ox + w - 10, oy + 3, 8, 8)
		"specchio": box.call("#bcd8e6"); x.fill_style = "rgba(255,255,255,.5)"; x.fill_rect(ox + 2, oy + 4, 3, h - 8)
		"poltrona": x.fill_style = "#1c1c20"; x.circle(ox + w / 2, oy + h / 2, w / 2); x.fill_style = "#c0392b"; x.circle(ox + w / 2, oy + h / 2, w / 2 - 3)
		"lavatesta": box.call("#2a2a2e"); x.fill_style = "#e9eef2"; x.begin_path(); x.ellipse(ox + w / 2, oy + 12, 9, 7, 0, 0, PI2); x.fill()
		"sigarette":
			box.call("#3a2f28"); var n := floori(w / 5)
			for i in n:
				for j in 3: x.fill_style = ["#e6e6e6", "#c0392b", "#f2b632", "#2c5aa0", "#111"][(i + j * 2) % 5]; x.fill_rect(ox + 1 + i * 5, oy + 2 + j * 5, 4, 4)
		"riviste":
			box.call("#6b5a4a")
			for i in int(ceil(h / 9)): x.fill_style = ["#e8473b", "#3b82c4", "#f2b632", "#ddd"][i % 4]; x.fill_rect(ox + 2, oy + 2 + i * 9, w - 4, 7)
		"lotto": box.call("#2f9e57"); x.fill_style = "#f2b632"; x.fill_rect(ox + 4, oy + 4, w - 8, 6); x.fill_style = "#fff"; x.fill_rect(ox + 4, oy + 13, w - 8, 6)
		"metallo":
			box.call("#7c8087"); var n := floori((w if hz else h) / 10)
			for i in n:
				x.fill_style = ["#b9bec6", "#e8473b", "#f2b632", "#555"][i % 4]
				if hz: x.fill_rect(ox + 2 + i * 10, oy + 4, 7, h - 8)
				else: x.fill_rect(ox + 4, oy + 2 + i * 10, w - 8, 7)
		"scatole":
			box.call("#8a7050"); var n := floori((w if hz else h) / 12)
			for i in n:
				x.fill_style = ["#c9a46a", "#b8862f", "#d9c49a"][i % 3]
				if hz: x.fill_rect(ox + 2 + i * 12, oy + 3, 10, h - 6)
				else: x.fill_rect(ox + 3, oy + 2 + i * 12, w - 6, 10)
		"fornoLegna":
			x.fill_style = "#6b6157"; rrc(x, ox, oy, w, h, 3); x.fill_style = "#8a3a22"; x.begin_path(); x.ellipse(ox + w / 2, oy + h * 0.45, w * 0.36, h * 0.36, 0, 0, PI2); x.fill()
			x.fill_style = "#ffb347"; x.global_alpha = .7 + .3 * sin(time * 9); x.begin_path(); x.ellipse(ox + w / 2, oy + h * 0.45, w * 0.18, h * 0.18, 0, 0, PI2); x.fill(); x.global_alpha = 1
		"piano": box.call("#cfd3d8"); x.fill_style = "#f2efe6"; x.circle(ox + 12, oy + 5, 4); x.fill_style = "#c0392b"; x.circle(ox + 24, oy + 5, 4)
		"frigo3": box.call("#e9eef2"); x.fill_style = "rgba(110,170,220,.55)"; x.fill_rect(ox + 2, oy + 2, w - 4, h - 4); x.fill_style = "#e8473b"; x.fill_rect(ox + 3, oy + 4, 3, 3)
		"vuoto":
			x.fill_style = "rgba(0,0,0,.55)"; x.fill_rect(ox, oy, w, h); x.stroke_style = "#5a4030"; x.line_width = 2.5; x.stroke_rect(ox + 1, oy + 1, w - 2, h - 2)
			x.line_width = 1
			var i := ox + 4
			while i < ox + w: x.begin_path(); x.move_to(i, oy); x.line_to(i, oy + 3); x.stroke(); i += 6
			x.fill_style = "rgba(255,255,255,.4)"; x.font("600 5px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 0; x.fill_text("(si vede il piano di sotto)", ox + w / 2, oy + h / 2)
		_: return false
	return true
func draw_interior_extras(x: Ctx, I: Dictionary) -> void:
	if I.get("stepsR"):
		var r: Array = I.stepsR; x.fill_style = "#8f7a62"; x.fill_rect(r[0], r[1], r[2], r[3])
		var i := 0
		while i < r[3]: x.fill_style = Color(0, 0, 0, 0.08 + 0.25 * (float(i) / r[3])); x.fill_rect(r[0], r[1] + i, r[2], 2); i += 6
		var sop: bool = I.kind == "soppalco"
		var ts := "↓ scale" if sop else "↑ scale al soppalco"
		if not testo3d(ts, r[0] + r[2] / 2, r[1] + r[3] / 2, "mobile", "", 0.5):
			x.fill_style = "rgba(255,255,255,.7)"; x.font("700 5px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 0; x.fill_text(ts, r[0] + r[2] / 2, r[1] + (r[3] - 4 if sop else 6))
	if I.get("bagno"):
		var b: Dictionary = I.bagno; x.fill_style = "#e7e2d6"; x.fill_rect(b.x, b.y, 3, b.h); x.fill_style = "#6b4a30"; x.fill_rect(b.x, b.y + 1, 4, b.h - 2)
		x.fill_style = "rgba(255,255,255,.6)"; x.font("600 4px Rubik, sans-serif"); x.text_align = 0; x.text_baseline = 0; x.fill_text("WC", b.x + 6, b.y + b.h / 2 + 1)
	if I.get("mann"):
		for m in I.mann:
			x.fill_style = "#d9cfc0"; x.begin_path(); x.ellipse(m[0], m[1], 6, 9, 0, 0, PI2); x.fill(); x.fill_style = "#b8312f"; x.begin_path(); x.ellipse(m[0], m[1], 5, 7, 0, 0, PI2); x.fill(); x.fill_style = "#d9cfc0"; x.circle(m[0], m[1], 3)
	if I.get("sign") == "croce":
		var sx: float = I.w - 16; var sy: float = I.h - 16; x.fill_style = "#2f9e57"; x.fill_rect(sx - 2, sy - 6, 4, 12); x.fill_rect(sx - 6, sy - 2, 12, 4)
func check_stairs() -> void:
	if not INT or not INT.get("stairs"): return
	for s in INT.stairs:
		var r: Array = s.trig
		if player.x > r[0] and player.x < r[0] + r[2] and player.y > r[1] and player.y < r[1] + r[3]:
			INT = s.to; var sp := int_safe_spot(s.spawn[0], s.spawn[1]); player.x = sp.x; player.y = sp.y; cam_x = player.x; cam_y = player.y; sfx("door"); show_district(s.msg); return

# ------------------------------------------------------------------ lavoretti: consegne e commissioni
func random_dest(min_d: float, max_d: float):
	for t in 40:
		var b: F = BLDS[randi() % BLDS.size()]; var d := Vector2(b.cx - player.x, b.cy - player.y).length()
		if d < min_d or d > max_d: continue
		var r = nearest_road_point(b.cx, b.cy)
		if not r: continue
		var st := street_at(r[0], r[1])
		return {x = r[0], y = r[1], street = st if st != "" else district_at(r[0], r[1])}
	return null
const CHIACCHIERE := ["Stasera c'è gente da Chilivani, si sta tutti qui fino a tardi.", "Hai visto che hanno rifatto il campetto? Domenica partita, se ci sei.",
	"Mio cugino dice che a Pattada fanno le resolze più belle della Sardegna. Io dico che ha ragione.", "Ajò, offri tu il prossimo giro?",
	"Se ti serve una mano per qualche lavoretto, chiedi al barista: lui sa sempre chi cerca qualcuno.", "Questa canzone la mettono ogni sera. Ormai la sa a memoria tutta Ozieri."]
func start_job(s) -> void:
	if s.job == "chiacchiere": say([["narr", pick(CHIACCHIERE)]]); return
	if SIDE: banner("Hai già un lavoretto", "Finisci prima quello", 1800); return
	var out := {x = int_return.x, y = int_return.y} if not int_return.is_empty() else {x = player.x, y = player.y}
	if s.job == "consegna":
		var d = random_dest(4000, 18000)
		if not d: return
		var dist := Vector2(d.x - out.x, d.y - out.y).length(); var T := roundi(dist / 230 + 35)
		SIDE = {type = "consegna", giver = s.giver, t = "Consegna", text = "Porta le pizze in " + d.street, target = d, timer = float(T), max = T, reward = roundi(8 + dist / 900), home = out}
		add_item("pizze")
		say([["suppio" if s.giver == "Supio" else "narr", ("Oh {nome}! Mi porti queste pizze in " + d.street + "? Calde, eh: hai " + str(T) + " secondi.") if s.giver == "Supio" else ("Una consegna in " + d.street + ", hai " + str(T) + " secondi.")]])
	else:
		var d = random_dest(2500, 9000)
		if not d: return
		SIDE = {type = "commissione", giver = s.giver, t = "Commissione", text = "Ritira la busta in " + d.street, target = d, stage = 0, reward = 15, home = out}
		say([["marilena" if s.giver == "Marilena" else "narr", "Mi fai un favore, {nome}? C'è una busta da ritirare in " + d.street + ". Poi riportamela qui."]])
	sfx("pick")
func side_update(dt: float) -> void:
	if not SIDE or SIDE.get("demo"): return
	if SIDE.has("timer"):
		SIDE.timer -= dt
		if SIDE.timer <= 0: banner("Consegna fallita", "Le pizze si sono freddate", 2200); remove_item("pizze"); SIDE = null; return
	if INT: return
	var d := Vector2(player.x - SIDE.target.x, player.y - SIDE.target.y).length()
	if d < 60 and (not player.in_car or Vector2(player.in_car.vx, player.in_car.vy).length() < 60):
		if SIDE.type == "consegna":
			var bonus := roundi(SIDE.timer / SIDE.max * 8); give_money(SIDE.reward + bonus, "Consegna"); remove_item("pizze"); banner("CONSEGNATO", "+" + str(SIDE.reward + bonus) + " €", 2200); sfx("win"); SIDE = null
		elif SIDE.stage == 0:
			SIDE.stage = 1; add_item("busta"); SIDE.text = "Riporta la busta a " + ("Marilena al Cantaro" if SIDE.giver == "Marilena" else "al bar"); SIDE.target = SIDE.home; sfx("pick"); banner("Busta ritirata", "Riportala indietro", 1800)
		else: remove_item("busta"); give_money(SIDE.reward, "Commissione"); banner("FATTO", "+" + str(SIDE.reward) + " €", 2000); sfx("win"); SIDE = null

# agganci successivi
func tone(_f: float, _d: float, _type := "sine", _vol := .3, _slide := 0.0) -> void: pass
func noise(_d: float, _vol := .3, _freq := 1200.0) -> void: pass
func remove_item(_k: String, _n := 1) -> void: pass
