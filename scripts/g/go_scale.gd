extends "res://scripts/g/gn_editor.gd"
## G0.13: scale vere. Ogni strada "steps" (OSM, correzioni, editor) diventa una scala con gradini: quota alle due estremità
## dalle quote vere (quota()), alzata intorno ai 16 cm, pianerottoli dove la scala gira. Il profilo serve a Citta3D (gradini,
## muretti) e a chi cammina in 3D (altezza dei piedi, scala_su). Le collisioni restano quelle di sempre.

const ALZATA := 0.16           # m: alzata voluta
const PIANEROTTOLO := 0.7      # m prima e dopo ogni curva (più di 30°)
var SCALE: Array = []          # profili (Dictionary), uno per scala
var SCALA_DI := {}             # F -> profilo

func dopo_core() -> void:
	super()
	SCALE.clear(); SCALA_DI.clear()
	var piatte := 0
	for f in ROADS:
		if f.cls != "steps" or f.p.size() < 4: continue
		var S := _profilo_scala(f)
		if S.is_empty(): continue
		SCALE.append(S); SCALA_DI[f] = S
		if S.piatta: piatte += 1
	print("G: %d scale (%d quasi in piano: dislivello sotto 30 cm)" % [SCALE.size(), piatte])
	if _prova and Array(OS.get_cmdline_user_args()).has("--elenco-scale"):  # le scale vicino a piazza Garibaldi, per le prove
		var v := SCALE.filter(func(S) -> bool: return Vector2(S.cx, S.cy).distance_to(Vector2(303420, 252620)) < 6000)
		v.sort_custom(func(a, b) -> bool: return absf(a.hb - a.ha) > absf(b.hb - b.ha))
		for S in v.slice(0, 12): print("SCALA a %d,%d m: %.1f m, dislivello %.1f m, %d gradini" % [S.cx / PXM, S.cy / PXM, S.L, S.hb - S.ha, S.n])

func _profilo_scala(f: F) -> Dictionary:
	var P: Array[Vector2] = []
	for i in range(0, f.p.size(), 2): P.append(Vector2(f.p[i], f.p[i + 1]))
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
	var ha := quota(P[0].x, P[0].y); var hb := quota(P[-1].x, P[-1].y); var dh := hb - ha
	var n := 0
	var c = CORR_IDX.R.get(f.rdi) if f.rdi >= 0 else null
	if c is String:
		for cc in CORR: if cc.get("id") == c and cc.get("gradini"): n = int(cc.gradini)
	if n == 0: n = clampi(roundi(absf(dh) / ALZATA), 2, 400)
	var corsa := maxf(0.5, L - piano)
	return {f = f, P = P, cum = cum, L = L, ha = ha, hb = hb, n = n, piani = piani, corsa = corsa, w = f.pw * 2 / PXM, piatta = absf(dh) < 0.3,
		cx = (P[0].x + P[-1].x) / 2, cy = (P[0].y + P[-1].y) / 2}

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
func scala_h(S: Dictionary, s: float) -> float:
	var q := scala_pedata(S, s)
	var a := scala_punto(S, q[0]); var b := scala_punto(S, q[1]); var m := scala_punto(S, (q[0] + q[1]) / 2)
	return maxf(maxf(quota(a.x, a.y), quota(b.x, b.y)), quota(m.x, m.y)) + 0.04
## quanto alzare chi cammina sopra una scala rispetto al terreno (m); 0 fuori dalle scale
func scala_su(x: float, y: float) -> float:
	if SCALE.is_empty(): return 0.0
	var f = ped_at(x, y)
	if f == null or f.cls != "steps": return 0.0
	var S = SCALA_DI.get(f)
	if S == null: return 0.0
	return scala_h(S, scala_s(S, x, y)) - quota(x, y)

# ------------------------------------------------------------------ G0.13: vista della città 3D (tasto V)
func tasto(e: InputEvent) -> void:
	super(e)
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_V and started and not dlg_open and c3d and c3d.attiva:
		c3d.cambia_vista(); sfx("tick")
