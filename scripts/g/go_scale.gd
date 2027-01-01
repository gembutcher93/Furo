extends "res://scripts/g/gn_editor.gd"
## G0.13: scale vere. Ogni strada "steps" (OSM, correzioni, editor) diventa una scala con gradini: quota alle due estremità
## dalle quote vere (quota()), alzata intorno ai 16 cm, pianerottoli dove la scala gira. Il profilo serve a Citta3D (gradini,
## muretti) e a chi cammina in 3D (altezza dei piedi, scala_su). Le collisioni restano quelle di sempre.

const ALZATA := 0.16           # m: alzata voluta
const PIANEROTTOLO := 0.7      # m prima e dopo ogni curva (più di 30°)
var SCALE: Array = []          # profili (Dictionary), uno per scala
var _pezzi_id := {}            # numero della strada -> pezzi con i gradini veri
var SCALA_DI := {}             # F -> profilo

const SCALA_MIN := 1.5         # m: un pezzo di scala più corto, dopo il taglio alle strade, non si disegna
const NON_CARRABILI := ["footway", "path", "steps", "cycleway", "pedestrian", "track"]

func dopo_core() -> void:
	super()
	SCALE.clear(); SCALA_DI.clear()
	var piatte := 0; var per_id := {}
	for f in ROADS: per_id[f.id] = f
	var auto: Array = ROADS.filter(func(f: F) -> bool: return f.L == 2 and not NON_CARRABILI.has(f.cls))
	for f in ROADS:
		if f.cls != "steps" or f.p.size() < 4: continue
		var S := _profilo_scala(f)
		if S.is_empty(): continue
		var g = _scale_l.get(f.id)
		if g: S.pezzi = g[0]; S.corti = g[1]; S.tagli = g[2].map(func(id: int): return per_id.get(id))
		else:
			_taglia_scala(S)
			_scale_l[f.id] = [S.pezzi, S.get("corti", 0), S.tagli.map(func(r) -> int: return r.id if r else -1)]
		SCALE.append(S); SCALA_DI[f] = S; _pezzi_id[f.id] = S.pezzi
		if S.piatta: piatte += 1
	print("G: %d scale (%d quasi in piano: dislivello sotto 30 cm)" % [SCALE.size(), piatte])
	if _prova and Array(OS.get_cmdline_user_args()).has("--prova-scale"): _prova_scale(auto)
	if _prova and Array(OS.get_cmdline_user_args()).has("--elenco-scale"):  # le scale vicino a piazza Garibaldi, per le prove
		var v := SCALE.filter(func(S) -> bool: return Vector2(S.cx, S.cy).distance_to(Vector2(303420, 252620)) < 6000)
		v.sort_custom(func(a, b) -> bool: return absf(a.hb - a.ha) > absf(b.hb - b.ha))
		for S in v.slice(0, 12): print("SCALA a %d,%d m: %.1f m, dislivello %.1f m, %d gradini" % [S.cx / PXM, S.cy / PXM, S.L, S.hb - S.ha, S.n])

## 0.13.6: scale come sono nelle correzioni dell'editor, senza rifare la mappa (rdi_di: id -> numero della strada della mappa che sostituisce)
var SCALE0: Array = []
func scale_vive(l: Array, rdi_di: Dictionary) -> void:
	if SCALE0.is_empty(): SCALE0 = SCALE.duplicate()
	var cambiate := {}; var via := {}; var nel_gioco := {}
	for c in CORR: nel_gioco[c.get("id", "")] = c
	for c in l:
		if c.get("tipo") != "strada": continue
		if nel_gioco.has(c.id) and JSON.stringify(nel_gioco[c.id]) == JSON.stringify(c): continue
		cambiate[c.id] = c
		if rdi_di.has(c.id): via[rdi_di[c.id]] = 1
	for id in nel_gioco: if not l.any(func(c) -> bool: return c.get("id") == id): cambiate[id] = {}  # annullata
	SCALE = SCALE0.filter(func(S) -> bool: return not cambiate.has(CORR_IDX.R.get(S.f.rdi, "")) and not via.has(S.f.rdi)).map(func(S) -> Dictionary:
		var T := _profilo_scala(S.f); T.pezzi = S.pezzi; T.tagli = S.tagli; SCALA_DI[S.f] = T; return T)  # le quote sotto possono essere cambiate
	for id in cambiate:
		var c: Dictionary = cambiate[id]
		if c.get("classe") != "steps" or c.get("elimina") or c.get("annullata") or c.get("punti", []).size() < 2: continue
		var f := F.new(); f.L = 2; f.cls = "steps"; f.rdi = -1; f.pw = float(c.get("larghezza", 3.0)) * PXM / 2
		for q in c.punti: f.p.append(q[0] * PXM); f.p.append(q[1] * PXM)
		f.bb = bb_of(f.p); var S := _profilo_scala(f, c)
		if S.size(): _taglia_scala(S); SCALE.append(S)
func _profilo_scala(f: F, ed_c := {}) -> Dictionary:
	var c = CORR_IDX.R.get(f.rdi) if f.rdi >= 0 else null; var C := ed_c
	if ed_c.is_empty() and c is String: for cc in CORR: if cc.get("id") == c: C = cc
	var P: Array[Vector2] = []
	if C.get("punti"): for q in C.punti: P.append(Vector2(q[0], q[1]) * PXM)  # 0.13.6: i punti veri (nella mappa sono arrotondati a mezzo metro)
	else: for i in range(0, f.p.size(), 2): P.append(Vector2(f.p[i], f.p[i + 1]))
	var cum: Array[float] = [0.0]
	for i in range(1, P.size()): cum.append(cum[i - 1] + P[i].distance_to(P[i - 1]) / PXM)
	var L: float = cum[-1]
	if L < 0.5: return {}
	# pianerottoli: intorno ai vertici dove la scala gira
	var piani: Array = []
	for i in range(1, P.size() - 1):
		var a := (P[i] - P[i - 1]).angle(); var b := (P[i + 1] - P[i]).angle()
		if absf(angle_difference(a, b)) > deg_to_rad(30): piani.append([maxf(0.0, cum[i] - PIANEROTTOLO), minf(L, cum[i] + PIANEROTTOLO)])
	var piano := 0.0
	for q in piani: piano += q[1] - q[0]
	var ha := quota(P[0].x, P[0].y); var hb := quota(P[-1].x, P[-1].y)
	if C.get("quote"): ha = float(C.quote[0]); hb = float(C.quote[1])  # quote scelte nell'editor
	var dh := hb - ha; var n := 0; var a_mano := false
	if C.get("gradini"): n = int(C.gradini); a_mano = true
	var cima: String = C.get("cima", "ringhiera" if C.get("id") == "gobbo-scala" else "")
	if n == 0: n = clampi(roundi(absf(dh) / ALZATA), 2, 400)
	var corsa := maxf(0.5, L - piano)
	return {f = f, P = P, cum = cum, L = L, ha = ha, hb = hb, n = n, piani = piani, corsa = corsa, w = f.pw * 2 / PXM, piatta = absf(dh) < 0.3, a_mano = a_mano, cima = cima, sempre = C.has("cima"), id = C.get("id", ""),
		cx = (P[0].x + P[-1].x) / 2, cy = (P[0].y + P[-1].y) / 2}

## G0.13: le scale di OSM finiscono sulla mezzeria della strada. Si tengono solo i tratti fuori dalla strada carrabile
## (carreggiata vera, f.w con le correzioni, più il marciapiede se c'è): S.pezzi = [[s0, s1], ...] in m lungo la scala.
## Una scala che attraversa una strada diventa due pezzi; sotto SCALA_MIN non si disegna. Le scale corrette a mano
## con l'editor (gradini scelti) restano intere. Il taglio vale solo per il disegno 3D e l'altezza dei piedi.
func _taglia_scala(S: Dictionary) -> void:
	S.pezzi = [[0.0, S.L]]; S.tagli = []
	if S.a_mano: return
	var P: Array = S.P
	var bb := Rect2(P[0], Vector2.ZERO)
	for q: Vector2 in P: bb = bb.expand(q)
	var vicine: Array = []; var visti := {}
	each_cell(PackedFloat32Array([bb.position.x - 100, bb.position.y - 100, bb.end.x + 100, bb.end.y + 100]), func(ci: int) -> void:  # 0.13.3: solo le strade delle celle vicine
		for r: F in cell_l(2, ci):
			if not NON_CARRABILI.has(r.cls): visti[r] = true)
	var ord := visti.keys(); ord.sort_custom(func(a: F, b: F) -> bool: return a.id < b.id)
	for r: F in ord:
		var m := r.w / 2 + _marciapiede(r) + 2
		if Rect2(r.bb[0] - m, r.bb[1] - m, r.bb[2] - r.bb[0] + 2 * m, r.bb[3] - r.bb[1] + 2 * m).intersects(bb): vicine.append(r)
	if vicine.is_empty(): return
	var fuori := func(s: float) -> bool: return _strada_a(scala_punto(S, s), vicine, true) == null
	var passo := 0.2; var n := maxi(2, ceili(S.L / passo))
	var pezzi: Array = []; var a := -1.0
	var prima: bool = fuori.call(0.0)
	if prima: a = 0.0
	for i in range(1, n + 1):
		var sv: float = S.L * i / n
		var ora: bool = fuori.call(sv)
		if ora != prima:
			var lo: float = S.L * (i - 1) / n; var hi := sv
			for k in 7:  # bordo preciso a pochi cm
				var mid := (lo + hi) / 2
				if fuori.call(mid) == prima: lo = mid
				else: hi = mid
			var b := (lo + hi) / 2
			S.tagli.append(_strada_a(scala_punto(S, hi if prima else lo), vicine, true))
			if ora: a = b
			else: pezzi.append([a, b])
		prima = ora
	if prima: pezzi.append([a, S.L])
	S.pezzi = pezzi.filter(func(q) -> bool: return q[1] - q[0] >= SCALA_MIN)
	S.corti = pezzi.size() - S.pezzi.size()
	if S.tagli.is_empty(): S.tagli.append(_strada_a(scala_punto(S, S.L / 2), vicine, true))
func _marciapiede(r: F) -> float:
	if r.marc > 0: return r.marc
	return 11.0 if r.marc < 0 and r.urb and r.pr >= 2 and r.cls != "pedestrian" else 0.0
## la strada carrabile che contiene il punto (con o senza marciapiede), null se nessuna
func _strada_a(p: Vector2, strade: Array, marc: bool):
	for r: F in strade:
		var m := r.w / 2 + (_marciapiede(r) if marc else 0.0)
		if _seg_vicino(r.p, p.x, p.y, m * m): return r
	return null
func scala_vera(f: F) -> bool: return not _pezzi_id.get(f.id, []).is_empty()
## 0.14.4: il pavimento sotto i gradini solo dove ci sono i gradini: il resto restava come un riquadro chiaro in mezzo alla strada
func scala_strisce(f: F) -> Array:
	var S: Dictionary = SCALA_DI.get(f, {}); var out := []
	if S.is_empty():
		for T in SCALE:
			if T.f.id == f.id: S = T; break
	if S.is_empty(): return [f.pv]
	for q in S.pezzi:
		var l := PackedVector2Array([scala_punto(S, q[0])])
		for i in S.P.size():
			if S.cum[i] > q[0] + .05 and S.cum[i] < q[1] - .05: l.append(S.P[i])
		l.append(scala_punto(S, q[1])); out.append(l)
	return out
func scala_dentro(S: Dictionary, s: float) -> bool:
	for q in S.pezzi:
		if s >= q[0] and s <= q[1]: return true
	return false

## prova (DebugShot --prova-scale): metri di scala rimasti in carreggiata (deve essere 0) e scale dubbie in docs/scale-da-sistemare.md
func _prova_scale(auto: Array) -> void:
	var dentro := 0.0; var entrano := 0; var attraversano := 0; var righe: Array = []
	for S in SCALE:
		var P: Array = S.P
		var vicine: Array = auto.filter(func(r: F) -> bool:
			var bb := Rect2(P[0], Vector2.ZERO)
			for q: Vector2 in P: bb = bb.expand(q)
			return Rect2(r.bb[0] - 60, r.bb[1] - 60, r.bb[2] - r.bb[0] + 120, r.bb[3] - r.bb[1] + 120).intersects(bb))
		var tocca := false; var giri := 0; var era := false
		var s := 0.0
		while s <= S.L:
			var r = _strada_a(scala_punto(S, s), vicine, false)
			if r != null:
				tocca = true
				if scala_dentro(S, s): dentro += 0.1
			if r != null and not era and s > 0.3 and s < S.L - 0.3: giri += 1
			era = r != null
			s += 0.1
		if tocca: entrano += 1
		var attraversa: bool = S.pezzi.size() >= 2
		if attraversa: attraversano += 1
		var tenuto := 0.0
		for q in S.pezzi: tenuto += q[1] - q[0]
		if S.a_mano: continue
		var perche := ""
		if S.pezzi.is_empty(): perche = "tolta: dopo il taglio restava meno di %.1f m" % SCALA_MIN
		elif attraversa: perche = "attraversa la strada: divisa in %d pezzi" % S.pezzi.size()
		elif tenuto < S.L * 0.5: perche = "tagliata più di metà (restano %.1f m su %.1f)" % [tenuto, S.L]
		elif S.get("corti", 0) > 0: perche = "tolto un pezzo corto"
		if perche == "": continue
		var vie := {}
		for r in S.tagli: if r != null and r.name != "": vie[r.name] = true
		righe.append("| %s | %d, %d | %.1f m | %s |" % [", ".join(vie.keys()) if vie.size() else "(senza nome)", S.cx / PXM, S.cy / PXM, S.L, perche])
	print("PROVA SCALE: %d scale, %d toccano una carreggiata (%d la attraversano), metri di scala rimasti in carreggiata: %.1f" % [SCALE.size(), entrano, attraversano, dentro])
	var f := FileAccess.open("res://docs/scale-da-sistemare.md", FileAccess.WRITE)
	if f == null: return
	f.store_string("# Scale da sistemare (G0.13)\n\nScritto da `DebugShot --prova-scale`. Le scale di OSM che finiscono sulle strade sono tagliate al bordo della strada (marciapiede compreso); queste sono quelle dubbie, da guardare con l'editor. Coordinate in metri come `--at`.\n\n")
	f.store_string("Totale: %d scale, %d toccano una carreggiata, %d la attraversano; metri rimasti in carreggiata: %.1f.\n\n| Via | --at | Lunghezza | Cosa |\n|---|---|---|---|\n" % [SCALE.size(), entrano, attraversano, dentro])
	for r in righe: f.store_string(r + "\n")
	print("PROVA SCALE: %d scale dubbie in docs/scale-da-sistemare.md" % righe.size())

## posizione lungo la scala (m dal primo punto) del punto più vicino a (x, y) px
func scala_s(S: Dictionary, x: float, y: float) -> float:
	var P: Array = S.P; var best := INF; var bs := 0.0
	for i in range(1, P.size()):
		var a: Vector2 = P[i - 1]; var b: Vector2 = P[i]; var ab := b - a; var l2 := ab.length_squared()
		var t := 0.0 if l2 == 0 else clampf((Vector2(x, y) - a).dot(ab) / l2, 0, 1)
		var d := (a + ab * t).distance_squared_to(Vector2(x, y))
		if d < best: best = d; bs = S.cum[i - 1] + (S.cum[i] - S.cum[i - 1]) * t
	return bs
## punto (px) alla posizione s (m) lungo la scala
func scala_punto(S: Dictionary, s: float) -> Vector2:
	var P: Array = S.P; var cum: Array = S.cum
	for i in range(1, P.size()):
		if s <= cum[i] or i == P.size() - 1:
			var l: float = cum[i] - cum[i - 1]
			return (P[i - 1] as Vector2).lerp(P[i], 0.0 if l <= 0 else clampf((s - cum[i - 1]) / l, 0, 1))
	return P[0]
## pedata che contiene s: [inizio, fine] in m lungo la scala (un pianerottolo è una pedata sola)
func scala_pedata(S: Dictionary, s: float) -> Array:
	for q in S.piani:
		if s >= q[0] and s <= q[1]: return q
	var u := s
	for q in S.piani:
		if s >= q[1]: u -= q[1] - q[0]
	var passo: float = S.corsa / S.n; var k := clampi(floori(u / passo), 0, S.n - 1)
	var ua := k * passo; var ub := (k + 1) * passo
	# da u (senza pianerottoli) di nuovo a s
	var da := func(v: float) -> float:
		var r := v
		for q in S.piani:
			if r >= q[0]: r += q[1] - q[0]
		return r
	return [clampf(da.call(ua), 0, S.L), clampf(da.call(ub), 0, S.L)]
## altezza (quota vera, m) della pedata che contiene s: il terreno più alto della pedata, così la scala segue il pendio vero
## e non finisce mai sotto terra (le quote a 40 m curvano: una retta tra le due estremità ci passava dentro)
## G0.13: anche ai due bordi (il terreno che pende di traverso spuntava a triangoli scuri lungo i lati)
func scala_h(S: Dictionary, s: float) -> float:
	var q := scala_pedata(S, s)
	var a := scala_punto(S, q[0]); var b := scala_punto(S, q[1]); var m := scala_punto(S, (q[0] + q[1]) / 2)
	var d := (b - a).normalized() if b.distance_squared_to(a) > 0.01 else Vector2.RIGHT
	var lat := Vector2(-d.y, d.x) * (maxf(1.2, S.w) / 2 + 0.1) * PXM
	var h := -INF
	var qm := quota(m.x, m.y)
	for p: Vector2 in [a, b, m, a + lat, a - lat, b + lat, b - lat, m + lat, m - lat]:
		var q1 := quota(p.x, p.y)
		if q1 < qm + .8: h = maxf(h, q1)  # 0.13.5: di là dal muro è un altro piano
	return h + 0.04
## quanto alzare chi cammina sopra una scala rispetto al terreno (m); 0 fuori dalle scale
func scala_su(x: float, y: float) -> float:
	if SCALE.is_empty(): return 0.0
	var f = ped_at(x, y)
	if f == null or f.cls != "steps": return 0.0
	var S = SCALA_DI.get(f)
	if S == null: return 0.0
	var s := scala_s(S, x, y)
	if not scala_dentro(S, s): return 0.0  # G0.13: tratto tagliato (sulla strada)
	return scala_h(S, s) - quota(x, y)

# ------------------------------------------------------------------ G0.13: vista della città 3D (tasto V)
func tasto(e: InputEvent) -> void:
	super(e)
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_V and started and not dlg_open and c3d and c3d.attiva:
		c3d.cambia_vista(); sfx("tick")
