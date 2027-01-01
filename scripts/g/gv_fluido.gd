extends "res://scripts/g/gu_oggetti.gd"
## 0.14.2: conti che si facevano la prima volta che si passava in un posto (scatti da 25 a 120 ms): adesso si fanno tutti nel thread
## del caricamento, per il 2D e per il 3D (i muraglioni ci sono solo col 3D), e restano in data/pronti ("posti"). Con le bozze
## dell'editor si rifanno durante il caricamento e restano in user://pronti.
## Chi aggiunge un posto cercato con wall_spot o free_spot_near lo mette in _liste_posti(): mai calcolarlo mentre si gioca.

var _posti_ok := false
var _od_fatto := false
func _oggetti_demo() -> void:  # avvio() la richiama: i posti sono già al loro posto
	if _od_fatto: return
	_od_fatto = true; super()
## [nome, [dizionari che ricevono "s"], conto]
func _liste_posti() -> Array:
	var graf: Array = [GRAFF]; var post: Array = PPOS.map(func(q) -> Dictionary: return {x = q[0] * PXM, y = q[1] * PXM}); _muri_manifesti = post
	return [["a", CODES.filter(func(c) -> bool: return not c.has("int") and not c.has("reward")), func(c) -> Dictionary: return wall_spot(c.x * PXM, c.y * PXM)],
		["b", NPCS, func(c) -> Dictionary: return free_spot_near(c.x * PXM, c.y * PXM)],
		["c", STOPS + STAZ, func(c) -> Dictionary: return free_spot_near(c.x, c.y)],
		["d", DEALERS + graf + post, func(c) -> Dictionary: return wall_spot(c.x, c.y)]]
var _muri_manifesti: Array = []
func muri_manifesti() -> Array: return _muri_manifesti.map(func(q) -> Dictionary: return q.s.duplicate())

func prepara_posti() -> void:  # fine di carica(), nel thread
	_oggetti_demo()
	var liste := _liste_posti(); var pr = Pronti.leggi("posti"); var t0 := Time.get_ticks_msec()
	if pr == null:
		pr = [{}, {}]; var era := _t3d
		for m in 2:
			_modo(m == 1)
			for l in liste: pr[m][l[0]] = l[1].map(l[2])
			var C := PackedFloat32Array(); C.resize(EDGES.size())
			for i in EDGES.size():
				var e := EDGES[i]; C[i] = 0.0
				if not e.drive: continue
				# col 3D ci sono gli stessi ostacoli del 2D più i muraglioni (e le cabine, diverse): si guardano solo quelli
				var cab := false
				for c in CABINE: if m == 1 and Vector2(e.p[0] - c.x, e.p[1] - c.y).length() < 200 + e.len: cab = true
				if m == 0 or cab: C[i] = _corsia(e)
				elif pr[0].corsie[i] != 0.0: C[i] = _corsia(e, true)
			pr[m].corsie = C
		_modo(era); Pronti.scrivi("posti", pr); print("G: posti e corsie in %d ms" % (Time.get_ticks_msec() - t0))
	for l in liste:
		for i in l[1].size(): l[1][i].s2 = [pr[0][l[0]][i], pr[1][l[0]][i]]; l[1][i].s = l[1][i].s2[0]
	for i in EDGES.size(): EDGES[i].lane = pr[0].corsie[i]; EDGES[i].lane3 = pr[1].corsie[i]
	_liste = liste; _posti_ok = true
var _liste: Array = []
func _modo(tre: bool) -> void: _t3d = tre; _celle.clear(); _zone.clear()
## la città 3D si accende o si spegne (gq_terrazze.update): i posti sono quelli di quel modo
func cambia_modo() -> void:
	super()
	for l in _liste:
		for c in l[1]: c.s = c.s2[int(_t3d)]

## limite scelto in Impostazioni, ma mai più alto dello schermo: a 120 su uno schermo a 60 Hz i fotogrammi in più aspettano soltanto
func limite_fps() -> void:
	if _prova: return
	var v := clampi(int(ls_get("furo_maxfps", 60)), 30, 120); var hz := roundi(DisplayServer.screen_get_refresh_rate())
	Engine.max_fps = mini(v, hz) if hz >= 30 else v
	costanti(bool(ls_get("furo_costanti", false)))
## 0.14.3: Prestazioni costanti (Prestazioni.gd); la misura del disegno serve per dire ad Android quanto dura davvero un fotogramma
func costanti(on: bool) -> void:
	PRES.metti(on, Engine.max_fps)
	if PRES.sessione: RenderingServer.viewport_set_measure_render_time(c3d.get_viewport().get_viewport_rid() if c3d else get_viewport().get_viewport_rid(), true)
const PRES := preload("res://scripts/Prestazioni.gd")

# ------------------------------------------------------------------ corsie
## lo stesso conto di prima (una prova ogni 12 px, a destra e a sinistra), saltando i tratti dove non c'è niente che possa fermare un'auto
func _corsia(E_: Edge, solo_muri := false) -> float:
	if E_.ow: return 0.0
	var o := E_.w * .25; var r := o + 11.0; var P := E_.p
	for k in range(1, E_.n):
		var x0 := P[2 * k - 2]; var y0 := P[2 * k - 1]; var x1 := P[2 * k]; var y1 := P[2 * k + 1]; var l := Vector2(x1 - x0, y1 - y0).length()
		if l == 0: l = 1
		var nx := -(y1 - y0) / l; var ny := (x1 - x0) / l; var d := 0.0
		while d <= l:
			var fine := d + 240.0; var q0 := Vector2(x0 + (x1 - x0) * d / l, y0 + (y1 - y0) * d / l); var dd := minf(fine, l); var q1 := Vector2(x0 + (x1 - x0) * dd / l, y0 + (y1 - y0) * dd / l)
			var L := _vicini_auto(Rect2(q0, Vector2.ZERO).expand(q1).grow(r + 2), solo_muri)
			if L.is_empty(): d = fine; continue
			while d < fine and d <= l:
				var cx := x0 + (x1 - x0) * d / l; var cy := y0 + (y1 - y0) * d / l
				for sg in [-1, 1]:
					var x: float = cx + nx * sg * r; var y: float = cy + ny * sg * r; var p := Vector2(x, y)
					for b: Rect2 in L:
						if not b.has_point(p): continue
						if solid_at(x, y, true): return 0.0
						break
				d += 12.0
	return o
## riquadri di tutto quello che può fermare un'auto (solid_at con car = true) dentro R. Chi aggiunge ostacoli a solid_at li aggiunge qui
func _vicini_auto(R: Rect2, solo_muri := false) -> Array[Rect2]:
	var out: Array[Rect2] = []; var B := R.end
	if solo_muri: _vicini_muri(R, out); return out
	if R.position.x < 30 or R.position.y < 30 or B.x > WX - 30 or B.y > WY - 30: out.append(R)
	for P: Portico in PORTICI: var q := Rect2(P.cx - P.r, P.cy - P.r, P.r * 2, P.r * 2).grow(1); if q.intersects(R): out.append(q)
	if not CNT.is_empty(): var q := Rect2(CNT.bb[0], CNT.bb[1], CNT.bb[2] - CNT.bb[0], CNT.bb[3] - CNT.bb[1]).grow(1); if q.intersects(R): out.append(q)
	if not BLOCCHI.is_empty() and BLOCCHI_BB.grow(1).intersects(R): out.append(BLOCCHI_BB.grow(1))
	for c in CABINE: for v in [Vector2(c.x, c.y), Vector2(c.x2, c.y2)]: var q := Rect2(v, Vector2.ZERO).grow(61); if q.intersects(R): out.append(q)
	for cy in range(floori(R.position.y / BCS), floori(B.y / BCS) + 1):
		for cx in range(floori(R.position.x / BCS), floori(B.x / BCS) + 1):
			var k := cy * BGW + cx
			for f: F in bgrid.get(k, EMPTY): var b := f.bb; var q := Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1]).grow(1); if q.intersects(R): out.append(q)
	if _t3d: _vicini_muri(R, out)
	return out
func _vicini_muri(R: Rect2, out: Array[Rect2]) -> void:
	var B := R.end
	for cy in range(floori(R.position.y / BCS), floori(B.y / BCS) + 1):
		for cx in range(floori(R.position.x / BCS), floori(B.x / BCS) + 1):
			for s: Array in _tseg.get(cy * BGW + cx, EMPTY): var q := Rect2(s[0], s[1], 0, 0).expand(Vector2(s[2], s[3])).grow(MURO_R + 1); if q.intersects(R): out.append(q)
func lane_off(E_: Edge) -> float: return E_.lane3 if _t3d else E_.lane

# ------------------------------------------------------------------ chi c'è vicino: una griglia rifatta una volta per passo
## le auto si spostano mentre tocca alle altre: si guarda 30 px più in là e si rifà la prova vera con la posizione di adesso
const VIC := 130.0
var _vic_p := {}; var _vic_a := {}; var _vic_n := -1
func _griglia_vicini() -> void:
	_vic_n = _passo; _vic_p.clear(); _vic_a.clear()
	for p in peds: if p.state != "dead": _vic_p.get_or_add(floori(p.y / VIC) * 65536 + floori(p.x / VIC), []).append(p)
	for c in cars: _vic_a.get_or_add(floori(c.y / VIC) * 65536 + floori(c.x / VIC), []).append(c)
func davanti_tutti(c: E, fx: float, fy: float, target: float) -> float:
	if _vic_n != _passo: _griglia_vicini()
	var cx := c.x; var cy := c.y
	for gy in range(floori((cy - 130) / VIC), floori((cy + 130) / VIC) + 1):
		for gx in range(floori((cx - 130) / VIC), floori((cx + 130) / VIC) + 1):
			var k := gy * 65536 + gx
			if _vic_a.has(k): for o: E in _vic_a[k]: if absf(o.x - cx) < 100 and absf(o.y - cy) < 100 and o != c: target = _davanti(c, o, fx, fy, target)
			if _vic_p.has(k): for p: E in _vic_p[k]: if absf(p.x - cx) < 100 and absf(p.y - cy) < 100 and p.state != "dead": target = _davanti(c, p, fx, fy, target)
	if not player.in_car: target = _davanti(c, player, fx, fy, target)
	return target
func pedoni_vicini(c: E) -> Array:  # entro 130 px (i pedoni non si muovono tra la griglia e le collisioni)
	if _vic_n != _passo: return peds
	var out: Array = []
	for gy in range(floori((c.y - 130) / VIC), floori((c.y + 130) / VIC) + 1):
		for gx in range(floori((c.x - 130) / VIC), floori((c.x + 130) / VIC) + 1): out.append_array(_vic_p.get(gy * 65536 + gx, EMPTY))
	return out

# ------------------------------------------------------------------ pedoni: "sono dentro una casa?"
## la risposta può essere sì solo dentro la pianta di un edificio: una griglia da mezzo metro dice dove le piante sono lontane
## (riempita quando serve, vale per tutta la partita: gli edifici non si muovono); lì si salta la prova vera, che costa 24 µs
const CASA_C := 5.0
var _case := {}
func ped_house_at(x: float, y: float) -> bool:
	var k := floori(y / CASA_C) * 262144 + floori(x / CASA_C); var v = _case.get(k)
	if v == null:
		v = false; var cx := (floorf(x / CASA_C) + .5) * CASA_C; var cy := (floorf(y / CASA_C) + .5) * CASA_C; var r := 3.7
		for gy in range(floori((cy - r) / BCS), floori((cy + r) / BCS) + 1):
			for gx in range(floori((cx - r) / BCS), floori((cx + r) / BCS) + 1):
				if v: break
				for f: F in bgrid.get(gy * BGW + gx, EMPTY):
					var b := f.bb
					if f.hard or cx < b[0] - r or cx > b[2] + r or cy < b[1] - r or cy > b[3] + r: continue
					if poli_vicino(f.p, cx, cy, r): v = true; break
		_case[k] = v
	if not v: return false
	for f: F in fine(0, bgrid, x, y):  # vicino a una casa ma fuori dalla pianta: no
		var b := f.bb
		if not f.hard and x >= b[0] and x <= b[2] and y >= b[1] and y <= b[3] and pip_f(f, x, y): return super(x, y)
	return false
