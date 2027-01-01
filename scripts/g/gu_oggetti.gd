extends "res://scripts/g/gt_risse.gd"
## 0.14.1: oggetti veri in 3D al posto dei disegni a terra (i modelli sono in scripts/Arredi3D.gd) e oggetti della mappa che si spostano
## dall'editor. Lo spostamento è una correzione {tipo = "oggetto", cosa = "mappa", ref, pos [m], angolo (rad), id = "ogg-" + ref}:
## carica_oggetti la scrive sopra i dati di oggetti.json, così collisioni, 2D, 3D e missioni la seguono da soli.

var OGG_ORIG := {}              # valori di oggetti.json prima degli spostamenti
var OGG_NUOVI := {}             # ref -> correzione
var OGG_MAPPA: Array = []       # quello che l'editor può scegliere: {ref, nome, x, y, a, hl, hw} (px; centro del riquadro = x, y)
var CABINE: Array = []          # {x, y, a, hl, hw, rai, id}: cabine col 3D; col 2D quella di Rai è il gabbiotto di sempre

func carica_oggetti() -> void:
	super()
	for id in ["osp.gabbiotto", "osp.sbarra_rai", "osp.sbarra_parcheggio"]: OGG_ORIG[id] = OGG_DATI[id].v.duplicate()
	for c in CORR:
		if c.get("cosa") != "mappa" or not c.has("ref") or not c.has("pos"): continue
		var r: String = c.ref; var p := [float(c.pos[0]), float(c.pos[1])]; var a := float(c.get("angolo", 0.0)); OGG_NUOVI[r] = c
		if r.begins_with("sseb.pullman."):
			var i := r.get_slice(".", 2).to_int()
			if i < OGG_DATI["sseb.pullman"].v.size(): OGG_DATI["sseb.pullman"].v[i] = p + [rad_to_deg(a)]
		elif r == "fontana.grixoni": OGG_DATI[r].v = p + [rad_to_deg(a)]
		elif r == "sseb.pensilina": OGG_DATI[r].v = p + [rad_to_deg(a)] + OGG_DATI[r].v.slice(3)
		elif OGG_ORIG.has(r): OGG_DATI[r].v = p + [a]
		elif r.begins_with("treno."): OGG_DATI[r] = {v = p}
func _corr_oggetto(c: Dictionary):
	if c.get("cosa") == "mappa": return null
	if c.get("cosa") == "cabina": CABINE.append(_cabina(_cM(c.pos[0]), _cM(c.pos[1]), float(c.get("angolo", 0.0)))); CORR_OBJ.append(c); return null
	return super(c)
func corr_draw_obj(g: Ctx, c: Dictionary) -> void:
	if c.get("cosa") == "cabina": draw_gabbiotto(g, {x = _cM(c.pos[0]), y = _cM(c.pos[1]), a = float(c.get("angolo", 0.0)), hl = 13.0, hw = 10.0})
	else: super(g, c)
func misure_ogg(c: Dictionary) -> Vector2:
	if c.get("cosa") == "cabina": return Vector2(CAB_HL, CAB_HW) / PXM
	if c.get("cosa") == "mappa":
		for o in OGG_MAPPA: if o.ref == c.get("ref"): return Vector2(o.hl, o.hw) / PXM
	return super(c)
## l'oggetto della mappa sotto il punto m (metri), come correzione pronta da spostare ({} = niente)
func ogg_mappa_a(m: Vector2) -> Dictionary:
	for o in OGG_MAPPA:
		var l := (m * PXM - Vector2(o.x, o.y)).rotated(-o.a)
		if absf(l.x) < maxf(o.hl, 6) + 3 and absf(l.y) < maxf(o.hw, 6) + 3:
			return {tipo = "oggetto", cosa = "mappa", ref = o.ref, nome = o.nome, pos = [snappedf(o.x / PXM, .01), snappedf(o.y / PXM, .01)], angolo = o.a, id = "ogg-" + o.ref}
	return {}

func dopo_core() -> void:
	super()
	var g := GABBIOTTO; var rai := _cabina(g.x, g.y, g.a); rai.rai = true; CABINE.push_front(rai)
	if not OGG_NUOVI.has("osp.gabbiotto"): rai.x = CAB_RAI.x; rai.y = CAB_RAI.y; rai.a = CAB_RAI.z  # il gabbiotto del 2D sta a cavallo del muraglione
	# Rai sta allo stesso posto rispetto alla cabina, anche se Gem la sposta
	var g0: Array = OGG_ORIG["osp.gabbiotto"]
	RAI_POS = _v2d(Vector2(g.x, g.y) + (Vector2(RAI_POS.x, RAI_POS.y) - Vector2(g0[0], g0[1]) * PXM).rotated(g.a - float(g0[2]))); RAI.x = RAI_POS.x; RAI.y = RAI_POS.y
	_stops()
	if STAZ.size() and not STAZ[0].has("a"): _staz()
	for i in SSEB_BUS.size(): var b: Dictionary = SSEB_BUS[i]; _mappa("sseb.pullman.%d" % i, "pullman", b.x, b.y, b.a, b.hl, b.hw)
	var S := SSEB_PENS; _mappa("sseb.pensilina", "pensilina", S.x, S.y, S.a, S.hl, S.hw)
	_mappa("osp.gabbiotto", "cabina di Rai", rai.x, rai.y, rai.a, CAB_HL, CAB_HW)
	_mappa("osp.sbarra_rai", "sbarra di Rai", SB.x, SB.y, SB.a, 5, 5); _mappa("osp.sbarra_parcheggio", "sbarra del parcheggio", PB.x, PB.y, PB.a, 5, 5)
func _mappa(ref: String, nome: String, x: float, y: float, a: float, hl: float, hw: float) -> void: OGG_MAPPA.append({ref = ref, nome = nome, x = x, y = y, a = a, hl = hl, hw = hw})
static func _v2d(v: Vector2) -> Dictionary: return {x = v.x, y = v.y}

# ------------------------------------------------------------------ fermate e stazioni: un palo vero, mai in mezzo alla strada
func _stops() -> void:
	if STOPS.size(): return
	super()
	for s in STOPS: _posto_palo(s, "fermata:%s@%d,%d" % [s.n, roundi(s.x / PXM), roundi(s.y / PXM)])
## il palo: dove l'ha messo Gem, altrimenti il posto libero più vicino fuori dalla carreggiata (a San Sebastiano accanto alla pensilina)
func _posto_palo(s: Dictionary, ref: String) -> void:
	s.a = 0.0; s.solo2d = true
	if OGG_NUOVI.has(ref): var c: Dictionary = OGG_NUOVI[ref]; s.x = _cM(c.pos[0]); s.y = _cM(c.pos[1]); s.a = float(c.get("angolo", 0.0))
	else:
		var da := Vector2(s.x, s.y); var P := SSEB_PENS
		if da.distance_to(Vector2(P.x, P.y)) < 400 and s.n.to_upper().contains("SEBASTIANO"): da = Vector2(P.x, P.y) + Vector2(P.hl + 9, 0).rotated(P.a)
		elif ref == "treno.chilivani": da = Vector2(STAZ_DOOR.x, STAZ_DOOR.y) + Vector2(STAZ_N.x, STAZ_N.y) * 22 + Vector2(-STAZ_N.y, STAZ_N.x) * 40  # di fianco alla porta
		var q := _palo_qui(da); s.x = q.x; s.y = q.y
	add_solid(box_poly(s.x, s.y, 0, 1.5, 1.5)); _mappa(ref, str(s.n), s.x, s.y, s.a, 6, 2)
func _palo_ok(p: Vector2) -> bool:
	for o: Vector2 in [Vector2.ZERO, Vector2(5, 0), Vector2(-5, 0), Vector2(0, 5), Vector2(0, -5)]:
		if solid_at(p.x + o.x, p.y + o.y) or on_drive_road_at(p.x + o.x, p.y + o.y) or absf(quota(p.x + o.x, p.y + o.y) - quota(p.x, p.y)) > .3: return false
	return [Vector2(11, 0), Vector2(-11, 0), Vector2(0, 11), Vector2(0, -11)].any(func(o: Vector2) -> bool: return free_circle(p.x + o.x, p.y + o.y, 7))  # e qualcuno ci si può fermare accanto
func _palo_qui(da: Vector2) -> Vector2:
	var r := 0.0
	while r < 300:
		for k in (1 if r == 0 else 16):
			var p := da + Vector2(r, 0).rotated(k * TAU / 16)
			if _palo_ok(p): return p
		r += 5
	return da

func _staz() -> void:
	for s in STAZ: _posto_palo(s, "treno." + ("chilivani" if s.n.ends_with("Chilivani") else "oschiri"))
func _oggetti_demo() -> void:
	super()
	if CABINE.size(): _staz()  # altrimenti ci pensa dopo_core

# ------------------------------------------------------------------ la cabina: si entra camminando (solo col 3D), ferma muri e banchetto
## più grande del vero (3,6 × 2,6 m): i personaggi del gioco sono alti 1,8 volte una persona; tra il muraglione e la strada di più non ci sta
const CAB_RAI := Vector3(304745, 257408.5, .08)  # dove sta quella di Rai col 3D
const CAB_HL := 18.0
const CAB_HW := 13.0
const CAB_T := 2.0              # muri
const CAB_P0 := -11.0           # porta sul lato +x, da qui...
const CAB_P1 := 5.0             # ...a qui
const CAB_BANCO := 6.0          # profondità del banchetto, lungo il lato +y
const CAB_SEDIA := Vector2(-3, -2)
var _cab_n := 0
func _cabina(x: float, y: float, a: float) -> Dictionary: _cab_n += 1; return {x = x, y = y, a = a, x2 = x, y2 = y, a2 = a, hl = CAB_HL, hw = CAB_HW, rai = false, id = 2000000.0 + _cab_n}
func cab_loc(c: Dictionary, x: float, y: float) -> Vector2: return (Vector2(x, y) - Vector2(c.x, c.y)).rotated(-c.a)
func cab_mondo(c: Dictionary, l: Vector2) -> Vector2: return Vector2(c.x, c.y) + l.rotated(c.a)
func cabina_di(x: float, y: float) -> Variant:
	if INT or not _t3d: return null
	for c in CABINE: var l := cab_loc(c, x, y); if absf(l.x) < CAB_HL and absf(l.y) < CAB_HW: return c
	return null
func _cab_solida(c: Dictionary, x: float, y: float) -> bool:
	if not _t3d: var g := (Vector2(x, y) - Vector2(c.x2, c.y2)).rotated(-c.a2); return absf(g.x) < 13 and absf(g.y) < 10  # col 2D il gabbiotto di sempre
	var l := cab_loc(c, x, y); var u := absf(l.x); var v := absf(l.y)
	if u > CAB_HL or v > CAB_HW: return false
	if u < CAB_HL - CAB_T and v < CAB_HW - CAB_T: return l.y > CAB_HW - CAB_T - CAB_BANCO
	return not (l.x >= CAB_HL - CAB_T and l.y > CAB_P0 and l.y < CAB_P1)
func solid_at(x: float, y: float, car := false) -> bool:
	if super(x, y, car): return true
	for c in CABINE:
		if absf(x - c.x) < 60 and absf(y - c.y) < 60 and _cab_solida(c, x, y): SOLID_HARD = true; SOLID_H = INF; return true
	return false
## nella cabina e sulla porta si passa stretti: ingombro di 80 cm invece di 1,4 m
func free_circle(x: float, y: float, r: float) -> bool:
	if _t3d and not INT and r > 4:
		for c in CABINE: if absf(x - c.x) < 30 and absf(y - c.y) < 30: var l := cab_loc(c, x, y); if absf(l.x) < CAB_HL + 9 and absf(l.y) < CAB_HW: return super(x, y, 4)
	return super(x, y, r)
func _cel_bit(x: float, y: float) -> int:
	for c in CABINE: if absf(x - c.x) < 60 and absf(y - c.y) < 60: return 0
	return super(x, y)

# ------------------------------------------------------------------ Rai: col 3D sta seduto dentro, esce quando arriva un'auto o gli parli
const RAI_V := 42.0             # px/s
var _rai_s := 0.0               # strada fatta dalla sedia al posto fuori
var _rai_t := 0.0               # secondi che resta ancora fuori
func _rai_via() -> PackedVector2Array:
	var c: Dictionary = CABINE[0]; var l: Array = [CAB_SEDIA, Vector2(6, -3), Vector2(CAB_HL + 8, -3)].map(func(q) -> Vector2: return cab_mondo(c, q)); return PackedVector2Array(l + [Vector2(RAI_POS.x, RAI_POS.y)])
func rai_seduto() -> bool: return _t3d and _rai_s <= 0.0
func talk_rai() -> void: _rai_t = 8.0; super()
func rai_tick(dt: float) -> void:
	super(dt)
	if not _t3d: RAI.x = RAI_POS.x; RAI.y = RAI_POS.y; RAI.siede = false; _rai_s = 0.0
	elif not INT:
		if (dlg_open and dlg_who == "rai"): _rai_t = maxf(_rai_t, 4.0)
		for k in cars:
			if (k == player.in_car or k.ai != "") and absf(k.x - SB.x) < 170 and absf(k.y - SB.y) < 170: _rai_t = maxf(_rai_t, 6.0); break
		_rai_t -= dt
		var V := _rai_via(); var L := 0.0
		for i in range(1, V.size()): L += V[i].distance_to(V[i - 1])
		var c = cabina_di(player.x, player.y); var occupata: bool = not player.in_car and c != null and c.rai  # se dentro ci sei tu aspetta fuori
		var s0 := _rai_s; _rai_s = clampf(_rai_s + RAI_V * dt * (1.0 if _rai_t > 0 or (occupata and _rai_s >= L) else (0.0 if occupata else -1.0)), 0, L)
		var s := _rai_s; var p := V[0]; var d := Vector2.RIGHT
		for i in range(1, V.size()):
			var l := V[i].distance_to(V[i - 1]); d = (V[i] - V[i - 1]) / maxf(l, .01); p = V[i - 1] + d * minf(s, l)
			if s <= l: break
			s -= l
		RAI.x = p.x; RAI.y = p.y; RAI.siede = _rai_s <= 0.0
		if RAI.siede: RAI.a = CABINE[0].a + PI / 2
		elif _rai_s != s0: RAI.a = d.angle() + (0.0 if _rai_s > s0 else PI)
	if QST and SIDE and QST.get("stage") == 1 and QST.id in ["copuletas", "furbu"] and SIDE.get("target"): SIDE.target.x = RAI.x; SIDE.target.y = RAI.y  # il segno della missione gli va dietro

# ------------------------------------------------------------------ SIEDITI
func osp_act() -> bool:
	if not player.in_car:
		if player.x_.get("sedia"): set_act("ALZATI", _alzati_cabina); return true
		var c = cabina_di(player.x, player.y)
		if c != null and not (c.rai and _rai_s < 30.0) and cab_loc(c, player.x, player.y).distance_to(CAB_SEDIA) < 14:
			set_act("SIEDITI", func() -> void: var q := cab_mondo(c, CAB_SEDIA); player.x = q.x; player.y = q.y; player.a = c.a + PI / 2; player.x_.sedia = c); return true
	return super()
func _alzati_cabina() -> void: player.x_.erase("sedia")
func step_foot(dt: float) -> void:
	var p := Vector2(player.x, player.y); super(dt)
	if player.x_.has("sedia") and (INT or not _t3d or p.distance_squared_to(Vector2(player.x, player.y)) > .01): _alzati_cabina()
func osp_tick(dt: float) -> void:
	super(dt)
	if not INT and not _t3d and not player.in_car:  # si spegne il 3D mentre sei dentro: fuori dal gabbiotto
		for c in CABINE: if _cab_solida(c, player.x, player.y): var q := free_spot_near(player.x, player.y); player.x = q.x; player.y = q.y

# ------------------------------------------------------------------ risse: finita la rissa i gruppi fermi si sono sciolti, dopo un po' si riformano (lontano dagli occhi)
func rissa_fine() -> void:
	var R = rissa; super()
	if R and not R.dentro: for s in CROWDS: if Vector2(s.x - R.x, s.y - R.y).length() < RIS_R * 2: s.rif = time + 150
func locals_update(dt: float) -> void:
	for s in CROWDS: if s.get("rif") and time > s.rif and Vector2(player.x - s.x, player.y - s.y).length() > 550: s.erase("rif"); s.on = false
	super(dt)
