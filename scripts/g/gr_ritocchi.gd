extends "res://scripts/g/gq_terrazze.gd"
## 0.13.6: le modifiche fatte a mano con l'editor (strumento Terrazze) sopra data/terrazze.bin. Sono correzioni come le altre (bozze e
## data/correzioni.json); qui c'è l'UNICO codice che le applica: al caricamento (gioco finito e APK) e mentre si modifica (ritocca()).
## terrazze.bin non si ricalcola più: si parte sempre da quello e si rifanno, in ordine (campo ord), solo le operazioni della zona toccata.
## Tipi (metri e quote vere): t_piano {poligono, quota, [quota2, da, a], bordo muro|basso|scarpata, aspetto, cima, raccordo};
## t_muro {punti [x, y, sotto, sopra], togli [vecchia linea], aspetto, cima, raccordo, sfuma (m in cui gli estremi scendono a terra)}; t_togli {punti, come scarpata|rampa};
## t_naturale {poligono} (0.13.8): via i muri dentro, il terreno torna una pendenza liscia tra le quote del bordo;
## t_varco {pos, punti, larghezza, alto, come}; t_strada {pos, alza, tratti [[x, y, peso]], largo}; strada a gradini con quote = [qa, qb].
## Lato alto di un muro: verso (-dy, dx), come in terrazze.bin. Regola che tiene insieme tutto: c'è un taglio (TG) se e solo se c'è un muro.

const T_TIPI := ["t_piano", "t_muro", "t_togli", "t_varco", "t_strada", "t_naturale"]
const T_ASPETTI := ["pietra ambra", "pietra grigia", "cemento", "intonaco"]
const SPOSTA := Vector2(.0137, .0171)  # m: una linea esattamente su una riga della griglia non sta né di qua né di là
const RAMPA_P := .14            # 0.14.3: pendenza della rampa dove un piano lascia passare una strada; oltre RAMPA_MAX metri di dislivello resta il muro
const RAMPA_L := 24.0
const RAMPA_MAX := 4.8
const MURO_MIN := .4           # m: sotto si raccorda, niente muro; a 2 volte il muro è tutto muro
var TQ0 := PackedByteArray(); var TLIV0 := PackedByteArray(); var TG0 := {}; var TMU0: Array = []  # com'è in terrazze.bin
var TMU0_BB: Array = []        # riquadro (m) di ogni muro di partenza
var RITO: Array = []            # operazioni applicate, in ordine: {id, s (testo), z (zona in m), c}
var TX0M := 0.0; var TY0M := 0.0; var TPM := 1.25

func carica_quote() -> void:
	super()
	metti_strati(CORR)
	if TN == 0: return
	TX0M = TX0 / PXM; TY0M = TY0 / PXM; TPM = TP / PXM
	TQ0 = TQ.duplicate(); TLIV0 = TLIV.duplicate(); TG0 = TG.duplicate(); TMU0 = TMU.duplicate(); TMU0_BB.clear(); RITO.clear()
	for i in TMU0.size():
		TMU0[i].o = i; TMU0[i].op = ""; var p: PackedFloat32Array = TMU0[i].p; var r := Rect2(p[0], p[1], 0, 0)
		for k in range(5, p.size(), 5): r = r.expand(Vector2(p[k], p[k + 1]))
		TMU0_BB.append(r)
	ritocca(ritocchi_di(CORR))
## le operazioni sul terreno dentro un elenco di correzioni, nell'ordine in cui si applicano
func ritocchi_di(l: Array) -> Array:
	var out: Array = l.filter(func(c) -> bool: return c is Dictionary and not c.get("elimina", false) and not c.get("annullata", false) and not c.get("da_parte") and (c.get("tipo") in T_TIPI or (c.get("classe") == "steps" and c.get("quote") is Array)))
	out.sort_custom(func(a, b) -> bool: return a.get("ord", 0.0) < b.get("ord", 0.0) if a.get("ord", 0.0) != b.get("ord", 0.0) else str(a.id) < str(b.id))
	return out

# ------------------------------------------------------------------ applicare: solo la zona toccata
## porta il terreno da com'è a com'è con queste operazioni; torna il riquadro cambiato (px, vuoto = niente). Il risultato è lo stesso
## che si parta da zero o da una modifica: le operazioni che si toccano (zona o muro in comune) si rifanno tutte da terrazze.bin
func ritocca(ops: Array) -> Rect2:
	if TN == 0: return Rect2()
	var nuovi: Array = ops.map(func(c) -> Dictionary: return {id = str(c.id), s = JSON.stringify(c), z = _zona_op(c), c = c})
	var prima := {}; for r in RITO: prima[r.id] = r
	_maschere(ops)
	var tocca: Array = []; var ids := {}  # zone cambiate
	for r in nuovi:
		ids[r.id] = 1
		if not prima.has(r.id): tocca.append(r.z)
		elif prima[r.id].s != r.s: tocca.append(r.z); tocca.append(prima[r.id].z)
	for r in RITO: if not ids.has(r.id): tocca.append(r.z)
	if tocca.is_empty(): RITO = nuovi; return Rect2()
	var muri := {}; var tutte: Array = RITO + nuovi; var preso := {}; var cambiato := true; var zone: Array = tocca.duplicate()
	var i0 := 0
	while cambiato:
		cambiato = false
		while i0 < zone.size():  # muri di partenza che passano di qui
			for m in TMU0.size(): if not muri.has(m) and zone[i0].grow(TPM * 2).intersects(TMU0_BB[m]): muri[m] = 1
			i0 += 1
		for n in tutte.size():
			if preso.has(n): continue
			var z: Rect2 = tutte[n].z; var si := false
			for q: Rect2 in zone: if q.intersects(z): si = true; break
			if not si: for m in muri: if z.intersects(TMU0_BB[m]) and _tocca_muro(z, m): si = true; break
			if si: preso[n] = 1; zone.append(z); cambiato = true
	# com'era in terrazze.bin
	var op_prese := {}; for n in preso: op_prese[tutte[n].id] = 1
	for z: Rect2 in zone: _ripristina(_gr(z))
	TMU = TMU.filter(func(M) -> bool: return not (muri.has(M.o) if M.o >= 0 else op_prese.has(M.op)))
	for m in muri: TMU.append(TMU0[m])
	RITO = nuovi
	for n in nuovi.size(): if preso.has(tutte.size() - nuovi.size() + n): _applica_op(nuovi[n].c, nuovi[n].z)
	_ritratta()
	var tot := Rect2(zone[0]); for z: Rect2 in zone: tot = tot.merge(z)
	return Rect2(tot.position * PXM, tot.size * PXM)
## impronta di quote, tagli e muri del terreno com'è adesso (prova: quello dell'editor e quello del gioco devono essere uguali)
func impronta_terreno() -> String:
	var k: Array = TG.keys(); k.sort(); var h := HashingContext.new(); h.start(HashingContext.HASH_MD5); h.update(TQ); h.update(TFLAG); h.update(var_to_bytes(k.map(func(e: int) -> Array: return [e, TG[e]])))
	var m: Array = TMU.map(func(M) -> String: return var_to_str([M.a, M.muretto, M.p])); m.sort(); h.update("".join(m).to_utf8_buffer()); return h.finish().hex_encode()
func _tocca_muro(z: Rect2, m: int) -> bool:
	var p: PackedFloat32Array = TMU0[m].p
	for k in range(0, p.size() - 5, 5): if z.intersects(Rect2(p[k], p[k + 1], 0, 0).expand(Vector2(p[k + 5], p[k + 6])).grow(.01)): return true
	return false
func _gr(z: Rect2) -> Rect2i:  # zona in m -> punti della griglia
	var a := Vector2i(clampi(floori((z.position.x - TX0M) / TPM), 1, TN - 2), clampi(floori((z.position.y - TY0M) / TPM), 1, TN - 2))
	var b := Vector2i(clampi(ceili((z.end.x - TX0M) / TPM), 1, TN - 2), clampi(ceili((z.end.y - TY0M) / TPM), 1, TN - 2)); return Rect2i(a, b - a)
func _ripristina(g: Rect2i) -> void:
	for j in range(g.position.y - 1, g.end.y + 2):
		for i in range(g.position.x - 1, g.end.x + 2):
			var k := j * TN + i; TQ.encode_u16(k * 2, TQ0.decode_u16(k * 2))
			for e in [k * 2, k * 2 + 1]:
				if TG0.has(e): TG[e] = TG0[e]
				else: TG.erase(e)
	_quadretti(g, func(q: int) -> void: TLIV[q] = TLIV0[q])
	_segna_celle(g)
func _quadretti(g: Rect2i, fa: Callable) -> void:
	for qj in range(maxi(0, (g.position.y - 1) / 4), mini(TNQ - 1, (g.end.y + 1) / 4) + 1):
		for qi in range(maxi(0, (g.position.x - 1) / 4), mini(TNQ - 1, (g.end.x + 1) / 4) + 1): fa.call(qj * TNQ + qi)
func _alza_liv(z: Rect2) -> void: _quadretti(_gr(z), func(q: int) -> void: TLIV[q] = 2)
func _segna_celle(g: Rect2i) -> void:
	for j in range(maxi(1, g.position.y - 2), mini(TN - 2, g.end.y + 2) + 1):
		for i in range(maxi(1, g.position.x - 2), mini(TN - 2, g.end.x + 2) + 1):
			var k := j * TN + i; TFLAG[k] = 1 if TG.has(k * 2) or TG.has(k * 2 + 1) or TG.has((k + 1) * 2 + 1) or TG.has((k + TN) * 2) else 0
func _ritratta() -> void:
	TMB = {}; _tseg = {}; _fini[3].clear()
	for i in TMU.size():
		var M: Dictionary = TMU[i]
		for j in M.p.size() / 5 - 1: _tratto(M, i, j)
	_celle.clear(); _zone.clear()

# ------------------------------------------------------------------ 0.13.8: il pennello Terreno a strati
## ed-terreno: celle3d (i dati di sempre: vengono prima di tutto) e strati3d = [{ord, celle3d}] per quello dipinto dopo un piano. Dentro un
## t_piano o un t_naturale conta solo il pennello usato dopo; attorno torna piano piano. Eliminando il piano torna anche il pennello di prima
var TERRA_Q := {}         # 0.14.1: i quadrati da 5 m toccati dal pennello: solo lì il terreno 3D vuole la maglia fitta
var STRATI: Array = []   # {ord, c: Vector2i -> m, bb (px)}
var MASCH: Array = []    # {ord, p (m), f: m di sfumatura attorno, bb (m)}
static func strati_di(l: Array) -> Array:
	var S: Array = []
	for c in l:
		if not c is Dictionary or c.get("tipo") != "terreno" or c.get("elimina", false) or c.get("annullata", false): continue
		for q in [{ord = -1.0, celle3d = c.get("celle3d")}] + c.get("strati3d", []):
			if not q.celle3d is Dictionary or q.celle3d.is_empty(): continue
			var s := {ord = float(q.ord), c = {}, bb = Rect2()}
			for k: String in q.celle3d:
				var v := Vector2i(k.get_slice(",", 0).to_int(), k.get_slice(",", 1).to_int()); s.c[v] = float(q.celle3d[k])
				var r := Rect2(v.x - 1, v.y - 1, 3, 3); s.bb = r if not s.bb.has_area() else s.bb.merge(r)
			# 0.14.1: la griglia già pronta (il dizionario a ogni quota costava); se le pennellate sono lontanissime tra loro resta il dizionario
			s.i0 = int(s.bb.position.x) - 1; s.j0 = int(s.bb.position.y) - 1; s.w = int(s.bb.size.x) + 3; var h := int(s.bb.size.y) + 3; s.g = PackedFloat64Array()
			if s.w * h < 2000000:
				s.g.resize(s.w * h)
				for v: Vector2i in s.c: s.g[(v.y - s.j0) * s.w + v.x - s.i0] = s.c[v]
			s.bb = Rect2(s.bb.position * TERR_CELL, s.bb.size * TERR_CELL); S.append(s)
	return S
## mette gli strati di queste correzioni; torna il riquadro cambiato (px)
func metti_strati(l: Array) -> Rect2:
	var S := strati_di(l); var A := {}; var B := {}; var out := Rect2()
	for q in [[STRATI, A], [S, B]]: for s in q[0]: for k in s.c: q[1][[s.ord, k]] = q[1].get([s.ord, k], 0.0) + s.c[k]
	for q in [[A, B], [B, A]]: for k in q[0]: if q[0][k] != q[1].get(k): var r := Rect2(Vector2(k[1] - Vector2i.ONE) * TERR_CELL, Vector2(3, 3) * TERR_CELL); out = r if not out.has_area() else out.merge(r)
	STRATI = S; TERR3D = {}; TERR3D_BB = Rect2(); TERRA_Q = {}
	for s in S: TERR3D[s.ord] = 1; TERR3D_BB = s.bb if not TERR3D_BB.has_area() else TERR3D_BB.merge(s.bb)
	for s in S: for v: Vector2i in s.c:
		var a := Vector2i(floori(((v.x - 1) * TERR_CELL - TX0) / 50), floori(((v.y - 1) * TERR_CELL - TY0) / 50)); var b := Vector2i(floori(((v.x + 2) * TERR_CELL - TX0) / 50), floori(((v.y + 2) * TERR_CELL - TY0) / 50))
		for j in range(a.y, b.y + 1): for i in range(a.x, b.x + 1): TERRA_Q[Vector2i(i, j)] = 1
	return out
func _ritocco(x: float, y: float) -> float: return 0.0 if STRATI.is_empty() or not TERR3D_BB.has_point(Vector2(x, y)) else ritocco_di(STRATI, x, y)
func ritocco_di(S: Array, x: float, y: float) -> float:
	var gx := x / TERR_CELL - .5; var gy := y / TERR_CELL - .5; var i := floori(gx); var j := floori(gy); var fx := gx - i; var fy := gy - j; var tot := 0.0
	for s in S:
		if not s.bb.has_point(Vector2(x, y)): continue
		var v: float
		if s.g.size():
			var q: PackedFloat64Array = s.g; var k: int = (j - s.j0) * s.w + i - s.i0; var k2: int = k + s.w
			v = (q[k] * (1 - fx) + q[k + 1] * fx) * (1 - fy) + (q[k2] * (1 - fx) + q[k2 + 1] * fx) * fy
			if v != 0.0: tot += v if MASCH.is_empty() else v * _scoperto(Vector2(x, y) / PXM, s.ord)
			continue
		var c: Dictionary = s.c
		v = (c.get(Vector2i(i, j), 0.0) * (1 - fx) + c.get(Vector2i(i + 1, j), 0.0) * fx) * (1 - fy) + (c.get(Vector2i(i, j + 1), 0.0) * (1 - fx) + c.get(Vector2i(i + 1, j + 1), 0.0) * fx) * fy
		if v != 0.0: tot += v * _scoperto(Vector2(x, y) / PXM, s.ord)
	return tot
func _scoperto(p: Vector2, ord: float) -> float:
	var k := 1.0
	for m in MASCH:
		if m.ord <= ord or not m.bb.has_point(p): continue
		if Geometry2D.is_point_in_polygon(p, m.p): return 0.0
		k = minf(k, smoothstep(0, m.f, _dist_p(p, m.p)))
	return k
func _copre(c: Dictionary) -> float: return 6.0 if c.tipo == "t_naturale" else maxf(3.0, float(c.get("raccordo", 4)))
func _maschere(ops: Array) -> void:
	MASCH = []
	for c in ops: if c.tipo in ["t_piano", "t_naturale"] and c.poligono.size() > 2: MASCH.append({ord = float(c.get("ord", 0.0)), p = PackedVector2Array(c.poligono.map(func(q) -> Vector2: return Vector2(q[0], q[1]) + SPOSTA)), f = _copre(c), bb = _bb(c.poligono).grow(_copre(c) + .1)})

# ------------------------------------------------------------------ geometria (m)
static func _bb(P: Array) -> Rect2:
	var r := Rect2(P[0][0], P[0][1], 0, 0)
	for q in P: r = r.expand(Vector2(q[0], q[1]))
	return r
## i punti di un muro come li scrive l'editor (t_togli, t_muro): pochi e arrotondati al centimetro
func punti_muro(M: Dictionary) -> Array:
	var P: Array = []; for k in range(0, M.p.size(), 5): P.append([M.p[k], M.p[k + 1], M.p[k + 2], M.p[k + 3]])
	return semplifica(P).map(func(q) -> Array: return q.map(func(v: float) -> float: return snappedf(v, .01)))
## meno punti (Douglas-Peucker): 25 cm di posizione, 20 cm di quota
static func semplifica(P: Array) -> Array:
	if P.size() < 3: return P
	var a: Array = P[0]; var b: Array = P[-1]; var L := 0.0; var S := [0.0]
	for i in range(1, P.size()): L += Vector2(P[i][0] - P[i - 1][0], P[i][1] - P[i - 1][1]).length(); S.append(L)
	var peggio := 1.0; var n := -1
	for i in range(1, P.size() - 1):
		var t: float = S[i] / maxf(L, .001); var v := Vector2(P[i][0], P[i][1])
		var e := maxf(v.distance_to(Geometry2D.get_closest_point_to_segment(v, Vector2(a[0], a[1]), Vector2(b[0], b[1]))) / .25, maxf(absf(P[i][2] - lerpf(a[2], b[2], t)), absf(P[i][3] - lerpf(a[3], b[3], t))) / .2)
		if a[0] == b[0] and a[1] == b[1]: e = v.distance_to(Vector2(a[0], a[1])) / .25
		if e > peggio: peggio = e; n = i
	if n < 0: return [a, b]
	var A := semplifica(P.slice(0, n + 1)); A.pop_back(); return A + semplifica(P.slice(n))
func alto_max(P: Array) -> float: return P.reduce(func(m: float, q) -> float: return maxf(m, q[3] - q[2]) if q.size() > 3 else m, 0.0)
## metà larghezza della scarpata (metà altezza per metro) o della rampa (16%) che prende il posto di un muro alto h
func largo_togli(h: float, come: String) -> float: return clampf(h / .32, 2.0, 24.0) if come == "rampa" else clampf(h, 1.5, 10.0)
func _zona_op(c: Dictionary) -> Rect2:
	match c.tipo:
		"t_piano": return _bb(c.poligono).grow(c.get("aperti", []).reduce(func(m: float, a) -> float: return maxf(m, a[3] if a.size() > 3 else RAMPA_L), _copre(c)) + 2)
		"t_naturale": return _bb(c.poligono).grow(22)
		"t_muro": return _bb(c.punti + c.get("togli", [])).grow(float(c.get("raccordo", 8)) + 2)
		"t_togli": return _bb(c.punti).grow(largo_togli(alto_max(c.punti), c.get("come", "scarpata")) + 2)
		"t_varco": return Rect2(c.pos[0], c.pos[1], 0, 0).grow(_varco_sfuma(c) + float(c.larghezza) / 2 + largo_togli(float(c.alto), c.get("come", "rampa")) + 2)
		"t_strada": return _bb(c.tratti.reduce(func(a, t): return a + t, [])).grow(float(c.largo) / 2 + _strada_sfuma(c) + 2)
	return _bb(c.punti).grow(maxf(1.3, float(c.get("larghezza", 2.5)) / 2) + 4)
func _varco_sfuma(c: Dictionary) -> float: return maxf(2.0, float(c.alto) * 1.5)
func _strada_sfuma(c: Dictionary) -> float: return clampf(absf(float(c.alza)) * 3, 3.0, 12.0)
## polilinea fitta: punti ogni 1,25 m al massimo, con tutti i numeri di ogni punto interpolati
static func _fitta(P: Array, passo := 1.25) -> Array:
	var out: Array = []
	for i in P.size() - 1:
		var a: Array = P[i]; var b: Array = P[i + 1]; var n := maxi(1, ceili(Vector2(b[0] - a[0], b[1] - a[1]).length() / passo))
		for k in n: out.append(range(a.size()).map(func(q: int) -> float: return lerpf(a[q], b[q], k / float(n))))
	out.append(P[-1].duplicate()); return out
## linea pronta per i conti: punti, metri dall'inizio, normali (verso il lato alto) dei tratti e dei vertici
func _linea(P: Array, chiusa := false) -> Dictionary:
	var L := {p = PackedVector2Array(), s = PackedFloat32Array(), n = PackedVector2Array(), nv = PackedVector2Array(), chiusa = chiusa}
	for q in P:
		var v := Vector2(q[0], q[1])
		if L.p.size() and v.distance_to(L.p[-1]) < .01: continue
		L.s.append(L.s[-1] + v.distance_to(L.p[-1]) if L.p.size() else 0.0); L.p.append(v)
	var n: int = L.p.size()
	for i in n - 1: var d: Vector2 = (L.p[i + 1] - L.p[i]).normalized(); L.n.append(Vector2(-d.y, d.x))
	for i in n:
		var a: Vector2 = L.n[i - 1] if i else (L.n[n - 2] if chiusa else Vector2.ZERO); var b: Vector2 = L.n[i] if i < n - 1 else (L.n[0] if chiusa else Vector2.ZERO)
		L.nv.append((a + b).normalized() if a != Vector2.ZERO and b != Vector2.ZERO else Vector2.ZERO)
	return L
## punto più vicino sulla linea: Vector3(distanza, metri lungo la linea, lato: +1 alto, -1 basso, tra i due oltre un estremo)
func _vicino_l(L: Dictionary, q: Vector2, R := INF) -> Vector3:
	var best := R * R; var out := Vector3(INF, 0, 0); var P: PackedVector2Array = L.p
	for i in P.size() - 1:
		var a := P[i]; var ab := P[i + 1] - a; var t := clampf((q - a).dot(ab) / ab.length_squared(), 0, 1); var v := q - a - ab * t; var d2 := v.length_squared()
		if d2 >= best: continue
		best = d2; out = Vector3(sqrt(d2), L.s[i] + (L.s[i + 1] - L.s[i]) * t, _lato_l(L, i, t, v))
	return out
func _lato_l(L: Dictionary, i: int, t: float, v: Vector2) -> float:
	if t > 0.0 and t < 1.0: return 1.0 if v.dot(L.n[i]) >= 0 else -1.0
	var nv: Vector2 = L.nv[i if t <= 0.0 else i + 1]
	if nv != Vector2.ZERO: return 1.0 if v.dot(nv) >= 0 else -1.0
	var d := v.length(); return v.dot(L.n[i]) / d if d > .01 else 1.0  # oltre un estremo si sfuma a zero sul prolungamento
## valore di V (uno per punto della linea) a s metri
func _val_a(L: Dictionary, V: PackedFloat32Array, s: float) -> float:
	var S: PackedFloat32Array = L.s; var i := clampi(S.bsearch(s) - 1, 0, S.size() - 2); return lerpf(V[i], V[i + 1], clampf((s - S[i]) / maxf(S[i + 1] - S[i], .001), 0, 1))
func _qm(p: Vector2) -> float: return quota_t(p.x * PXM, p.y * PXM)
func _pm(k: int) -> Vector2: return Vector2(TX0M + (k % TN) * TPM, TY0M + (k / TN) * TPM)
func _metti_q(k: int, h: float) -> void: TQ.encode_u16(k * 2, clampi(roundi((h - TBASE) * 100), 0, 65535))
func _leggi_q(k: int) -> float: return TBASE + TQ.decode_u16(k * 2) * .01

## sposta il terreno attorno a una linea: f(distanza, metri lungo la linea, lato) -> m da sommare. Punti e quote ai due lati dei tagli
func _deforma(L: Dictionary, R: float, f: Callable, fuori := {}, lati := .05) -> void:
	var P: PackedVector2Array = L.p; var r := Rect2(P[0], Vector2.ZERO); for q in P: r = r.expand(q)
	var g := _gr(r.grow(R)); var w := g.size.x + 1; var h := g.size.y + 1
	var D := PackedFloat32Array(); D.resize(w * h); D.fill(R * R); var S := PackedFloat32Array(); S.resize(w * h); var La := PackedFloat32Array(); La.resize(w * h)
	for i in P.size() - 1:  # ogni tratto guarda solo i punti attorno a sé
		var a := P[i]; var ab := P[i + 1] - a; var l2 := ab.length_squared(); var s0: float = L.s[i]; var ds: float = L.s[i + 1] - s0; var z := _gr(Rect2(a, Vector2.ZERO).expand(P[i + 1]).grow(R)); var no: Vector2 = L.n[i]
		for j in range(z.position.y, z.end.y + 1):
			var y := TY0M + j * TPM - a.y; var o := (j - g.position.y) * w - g.position.x
			for ii in range(z.position.x, z.end.x + 1):
				var x := TX0M + ii * TPM - a.x; var t := clampf((x * ab.x + y * ab.y) / l2, 0, 1); var vx := x - ab.x * t; var vy := y - ab.y * t; var d2 := vx * vx + vy * vy
				if d2 < D[o + ii]: D[o + ii] = d2; S[o + ii] = s0 + ds * t; La[o + ii] = (1.0 if vx * no.x + vy * no.y >= 0 else -1.0) if t > 0.0 and t < 1.0 else _lato_l(L, i, t, Vector2(vx, vy))
	for j in h:
		for i in w:
			var o := j * w + i; var k := (j + g.position.y) * TN + i + g.position.x
			if D[o] < R * R and not fuori.has(k): _metti_q(k, _leggi_q(k) + f.call(sqrt(D[o]), S[o], La[o]))
			for e: int in [k * 2, k * 2 + 1]:
				if not TG.has(e): continue
				var v: Vector3 = TG[e]; var a := _pm(k); var u := Vector2(0, TPM) if e & 1 else Vector2(TPM, 0); var c: Vector2 = a + u * v.x; var n1 := _vicino_l(L, c - u * lati, R); var n2 := _vicino_l(L, c + u * lati, R)
				if n1.x < R and not (fuori.has(k)): v.y += f.call(n1.x, n1.y, n1.z)
				if n2.x < R and not (fuori.has(k + (TN if e & 1 else 1))): v.z += f.call(n2.x, n2.y, n2.z)
				TG[e] = v

# ------------------------------------------------------------------ muri: staccare, tagliare, rimettere in pari
## lati della griglia attraversati da una linea: [s, lato, dove 0..1, il punto a sta sul lato alto?, posizione], in ordine; chi passa due volte dallo stesso lato si annulla
func _incroci(L: Dictionary) -> Array:
	var out: Array = []; var P: PackedVector2Array = L.p; var visti := {}
	for i in P.size() - 1:
		var a := (P[i] - Vector2(TX0M, TY0M)) / TPM; var b := (P[i + 1] - Vector2(TX0M, TY0M)) / TPM; var no: Vector2 = L.n[i]; var qui: Array = []
		for c in range(ceili(minf(a.x, b.x)), floori(maxf(a.x, b.x)) + 1):
			if a.x == b.x or (c == b.x and i < P.size() - 2): continue
			var t := (c - a.x) / (b.x - a.x); var y := lerpf(a.y, b.y, t); var j := floori(y); qui.append([t, (j * TN + c) * 2 + 1, y - j, no.y < 0])
		for c in range(ceili(minf(a.y, b.y)), floori(maxf(a.y, b.y)) + 1):
			if a.y == b.y or (c == b.y and i < P.size() - 2): continue
			var t := (c - a.y) / (b.y - a.y); var x := lerpf(a.x, b.x, t); var ii := floori(x); qui.append([t, (c * TN + ii) * 2, x - ii, no.x < 0])
		qui.sort_custom(func(x, y) -> bool: return x[0] < y[0])
		for q in qui:
			if visti.has(q[1]): out[visti[q[1]]] = null; visti.erase(q[1]); continue
			visti[q[1]] = out.size(); out.append([lerpf(L.s[i], L.s[i + 1], q[0]), q[1], q[2], q[3], P[i].lerp(P[i + 1], q[0])])
	return out.filter(func(q) -> bool: return q != null)
## taglia il terreno lungo la linea (lo, hi per ogni punto) e aggiunge il muro, coi vertici dove attraversa la griglia: muro e terreno combaciano
func _nuovo_muro(L: Dictionary, lo: PackedFloat32Array, hi: PackedFloat32Array, c: Dictionary) -> void:
	var cima: String = c.get("cima", "ringhiera"); var p := PackedFloat32Array(); var n: int = L.p.size()
	var metti := func(q: Vector2, l: float, h: float) -> void: p.append_array([q.x, q.y, l, maxf(l, h), 1.0 if cima != "niente" and h - l > .6 else 0.0])
	metti.call(L.p[0], lo[0], hi[0])
	for q in _incroci(L):
		var l := _val_a(L, lo, q[0]); var h := _val_a(L, hi, q[0])
		if h - l < .03: TG.erase(q[1]); continue
		TG[q[1]] = Vector3(q[2], h if q[3] else l, l if q[3] else h)
		if q[4].distance_to(Vector2(p[-5], p[-4])) > .06: metti.call(q[4], l, h)
	if n > 1: metti.call(L.p[-1], lo[-1], hi[-1])
	if p.size() >= 10: TMU.append(_muro_da(p, int(c.get("aspetto", 0)), cima == "muretto", -1, str(c.id)))
func _muro_da(p: PackedFloat32Array, a: int, muretto: bool, o: int, op: String) -> Dictionary:
	var M := {a = a, s = true, muretto = muretto, p = p, u = PackedFloat32Array([0.0]), o = o, op = op}
	for j in range(1, p.size() / 5): M.u.append(M.u[-1] + Vector2(p[j * 5] - p[j * 5 - 5], p[j * 5 + 1] - p[j * 5 - 4]).length())
	return M
## toglie dai muri i tratti (a, b) dove via(a, b) è vero; torna i pezzi tolti [x, y, sotto, sopra]. spezza(a, b) -> dove tagliare (0..1)
func _stacca(z: Rect2, spezza: Callable, via: Callable, quasi_tutto := false) -> Array:
	var tolti: Array = []; var restano: Array = []
	for M: Dictionary in TMU:
		var p: PackedFloat32Array = M.p; var r := Rect2(p[0], p[1], 0, 0)
		for k in range(5, p.size(), 5): r = r.expand(Vector2(p[k], p[k + 1]))
		if not r.intersects(z): restano.append(M); continue
		var pezzi: Array = []; var ora := []; var era := false; var tocco := false  # [tolto?, punti]
		for k in range(0, p.size() - 5, 5):
			var a := Array(p.slice(k, k + 5)); var b := Array(p.slice(k + 5, k + 10)); var T: Array = [0.0] + spezza.call(Vector2(a[0], a[1]), Vector2(b[0], b[1])) + [1.0]
			for q in T.size() - 1:
				if T[q + 1] - T[q] < .001: continue
				var a1 := _tra(a, b, T[q]); var b1 := _tra(a, b, T[q + 1]); var si: bool = via.call(Vector2(a1[0], a1[1]), Vector2(b1[0], b1[1])); tocco = tocco or si
				if ora.is_empty(): ora = [a1]; era = si
				elif si != era: pezzi.append([era, ora]); ora = [a1]; era = si
				ora.append(b1)
		if ora.size() > 1: pezzi.append([era, ora])
		if tocco and quasi_tutto: var tl := 0.0; for q in pezzi: tl += _lungh(q[1]) if q[0] else 0.0; tocco = tl > M.u[-1] * .5
		if not tocco: restano.append(M); continue
		for q in pezzi:
			if q[0]: tolti.append(q[1])
			else:  # 0.14.3: a capo: scritto in riga il `for` si prendeva anche l'append e il muro si copiava una volta per ogni suo punto
				var pp := PackedFloat32Array()
				for v in q[1]: pp.append_array(v)
				restano.append(_muro_da(pp, M.a, M.muretto, M.o, M.op))
	TMU = restano; return tolti
static func _lungh(P: Array) -> float:
	var l := 0.0; for i in range(1, P.size()): l += Vector2(P[i][0] - P[i - 1][0], P[i][1] - P[i - 1][1]).length()
	return l
static func _tra(a: Array, b: Array, t: float) -> Array: return range(5).map(func(i: int) -> float: return lerpf(a[i], b[i], t)) if t > 0 and t < 1 else (a.duplicate() if t <= 0 else b.duplicate())
## i muri che stanno su questa linea (entro 45 cm coi due capi e per più di metà: un muro che parte di lato non c'entra)
func _stacca_linea(P: Array, z: Rect2) -> Array:
	var L := _linea(P); return _stacca(z, func(_a, _b) -> Array: return [], func(a: Vector2, b: Vector2) -> bool: return _vicino_l(L, a, .45).x < .45 and _vicino_l(L, b, .45).x < .45, true)
## dopo ogni operazione: via i tagli rimasti senza muro, poi i muri della zona riprendono posizione e quote dai tagli
func _pareggia(z: Rect2) -> void:
	var g := _gr(z); var vic := {}; var qui: Array = []
	for i in TMU.size():
		var p: PackedFloat32Array = TMU[i].p; var si := false
		for k in range(0, p.size() - 5, 5):
			var r := Rect2(p[k], p[k + 1], 0, 0).expand(Vector2(p[k + 5], p[k + 6])).grow(.4)
			if not r.intersects(z.grow(1)): continue
			si = true
			for cy in range(floori(r.position.y / 5), floori(r.end.y / 5) + 1): for cx in range(floori(r.position.x / 5), floori(r.end.x / 5) + 1): vic.get_or_add(Vector2i(cx, cy), []).append([Vector2(p[k], p[k + 1]), Vector2(p[k + 5], p[k + 6])])
		if si: qui.append(i)
	for j in range(g.position.y, g.end.y + 1):
		for i in range(g.position.x, g.end.x + 1):
			for e: int in [(j * TN + i) * 2, (j * TN + i) * 2 + 1]:
				if not TG.has(e): continue
				var c: Vector2 = _pm(e >> 1) + (Vector2(0, TPM) if e & 1 else Vector2(TPM, 0)) * TG[e].x; var ok := false
				for s in vic.get(Vector2i((c / 5).floor()), EMPTY): if Geometry2D.get_closest_point_to_segment(c, s[0], s[1]).distance_to(c) < .3: ok = true; break
				if not ok: TG.erase(e)
	_segna_celle(g)
	for i in qui: TMU[i] = null if TMU[i].op != "" and TMU[i].p.size() < 10 else _in_pari(TMU[i], z)
	TMU = TMU.filter(func(M) -> bool: return M != null)
func _in_pari(M: Dictionary, z: Rect2) -> Dictionary:
	var p: PackedFloat32Array = M.p; var v: Array = []; var n := p.size() / 5
	for k in n - 1:  # solo i tratti nella zona: gli altri restano com'erano
		var a := Vector2(p[k * 5], p[k * 5 + 1]); var b := Vector2(p[k * 5 + 5], p[k * 5 + 6]); v.append([0, Array(p.slice(k * 5, k * 5 + 5)), k == 0])
		if not z.intersects(Rect2(a, Vector2.ZERO).expand(b).grow(.01)) or a.distance_to(b) < .02: continue
		var L := _linea([a, b])
		for q in _incroci(L): v.append([1, [q[4].x, q[4].y, 0, 0, maxf(p[k * 5 + 4], p[k * 5 + 9])], q])
	v.append([0, Array(p.slice(n * 5 - 5)), true])
	var out: Array = []; var chiavi := {}
	for q in v:
		if q[0] == 1:
			var e: int = q[2][1]
			if not TG.has(e) or absf(TG[e].x - q[2][2]) > .3 or chiavi.has(e): continue
			chiavi[e] = 1; var g: Vector3 = TG[e]; var c := _pm(e >> 1) + (Vector2(0, TPM) if e & 1 else Vector2(TPM, 0)) * g.x
			q[1][0] = c.x; q[1][1] = c.y; q[1][2] = g.z if q[2][3] else g.y; q[1][3] = g.y if q[2][3] else g.z; out.append([q[1], true, false]); continue
		out.append([q[1], not z.has_point(Vector2(q[1][0], q[1][1])), q[2]])
	# vertici vecchi nella zona: gli estremi seguono il vicino, gli altri si tengono solo se non sono su un taglio già ripreso
	var fine: Array = []
	for i in out.size():
		var q: Array = out[i][0]
		if out[i][1]: fine.append(q); continue
		var vicino = null; for d in [1, -1, 2, -2]: if i + d >= 0 and i + d < out.size() and out[i + d][1]: vicino = out[i + d][0]; break
		if vicino and Vector2(q[0], q[1]).distance_to(Vector2(vicino[0], vicino[1])) < .3 and not out[i][2]: continue
		if not out[i][2]: continue
		if q[3] - q[2] < .06 or vicino == null: var h := _qm(Vector2(q[0], q[1])); q[2] = h; q[3] = h
		else: q[2] = vicino[2]; q[3] = vicino[3]
		fine.append(q)
	var pp := PackedFloat32Array()
	for q in fine:
		if pp.size() and Vector2(q[0] - pp[-5], q[1] - pp[-4]).length() < .02: continue
		if q[3] < q[2]: q[3] = q[2]
		if q[3] - q[2] < .6: q[4] = 0.0
		pp.append_array(q)
	return _muro_da(pp, M.a, M.muretto, M.o, M.op) if pp.size() >= 10 else M

# ------------------------------------------------------------------ le operazioni
func _applica_op(c: Dictionary, z: Rect2) -> void:
	_alza_liv(z)
	match c.tipo:
		"t_piano": _op_piano(c, z)
		"t_naturale": _op_naturale(c, z)
		"t_muro": _op_muro(c, z)
		"t_togli": var R := largo_togli(alto_max(c.punti), c.get("come", "scarpata")); for q in _stacca_linea(c.punti, z): _addolcisci(q, R)
		"t_varco": _op_varco(c, z)
		"t_strada": _op_strada(c, z)
		_: _op_scala(c, z)
	_pareggia(z)
	if c.tipo == "t_naturale": _capi_a_terra(c)
## dove c'era un muro il terreno sale piano: metà salto da una parte e metà dall'altra, fino a R. peso (per punto) < 1: solo in parte
func _addolcisci(P: Array, R: float, peso := [], lati := .05) -> void:
	var F: Array = []; for i in P.size(): F.append([P[i][0], P[i][1], (P[i][3] - P[i][2]) * (peso[i] if peso else 1.0) / 2])
	F = _fitta(F); var L := _linea(F)
	if L.p.size() < 2: return
	var V := _per_punto(L, F, 2)
	if peso.is_empty(): _deforma(L, R, func(d: float, s: float, l: float) -> float: return -l * _val_a(L, V, s) * (1 - d / R), {}, lati); return
	# t_naturale: allontanandosi conta la media del salto su mezza distanza per parte, se no un muro che finisce di colpo lascia un gradino di lato
	var A := PackedFloat32Array([0.0]); for i in range(1, V.size()): A.append(A[-1] + (V[i] + V[i - 1]) / 2 * (L.s[i] - L.s[i - 1]))
	_deforma(L, R, func(d: float, s: float, l: float) -> float: return -l * (_val_a(L, V, s) if d < .05 else (_area_a(L, V, A, s + d / 2) - _area_a(L, V, A, s - d / 2)) / d) * (1 - d / R), {}, lati)
func _area_a(L: Dictionary, V: PackedFloat32Array, A: PackedFloat32Array, s: float) -> float:  # somma di V dall'inizio della linea a s
	var S: PackedFloat32Array = L.s
	if s <= 0.0: return V[0] * s  # oltre i capi il salto resta quello del capo
	if s >= S[-1]: return A[-1] + V[-1] * (s - S[-1])
	var i := clampi(S.bsearch(s) - 1, 0, S.size() - 2); return A[i] + (V[i] + lerpf(V[i], V[i + 1], (s - S[i]) / (S[i + 1] - S[i]))) / 2 * (s - S[i])
## la colonna q di F per ogni punto rimasto nella linea (quelli doppi saltano)
func _per_punto(L: Dictionary, F: Array, q: int) -> PackedFloat32Array:
	var V := PackedFloat32Array(); var i := 0
	for f in F:
		if i < L.p.size() and L.p[i].distance_to(Vector2(f[0], f[1])) < .001: V.append(f[q]); i += 1
	while V.size() < L.p.size(): V.append(V[-1])
	return V
func _op_muro(c: Dictionary, z: Rect2) -> void:
	var R := float(c.get("raccordo", 8))
	var vecchi: Array = []  # [linea, metà del salto] di quello che c'era: dove il muro non si è spostato torna tutto identico
	if c.get("togli"):
		for q in _stacca_linea(c.togli, z):
			_addolcisci(q, R); var l := _linea(q)
			if l.p.size() > 1: vecchi.append([l, _per_punto(l, q.map(func(v) -> Array: return [v[0], v[1], (v[2] + v[3]) / 2]), 2)])
	var F := _fitta(c.punti.map(func(q) -> Array: return [q[0] + SPOSTA.x, q[1] + SPOSTA.y, q[2], q[3]])); var L := _linea(F)
	if L.p.size() < 2: return
	_stacca_linea(c.punti, z)  # un muro che era già proprio qui
	var lo := _per_punto(L, F, 2); var hi := _per_punto(L, F, 3); var sf := float(c.get("sfuma", 0))
	if sf > 0: for i in L.p.size(): hi[i] = lo[i] + (hi[i] - lo[i]) * clampf(minf(L.s[i], L.s[-1] - L.s[i]) / minf(sf, L.s[-1] / 2), 0, 1)  # gli estremi scendono a terra
	var su := PackedFloat32Array(); var giu := PackedFloat32Array()
	for i in L.p.size():
		var g := _qm(L.p[i])
		for v in vecchi: var n := _vicino_l(v[0], L.p[i], .3); if n.x < .3: g = _val_a(v[0], v[1], n.y); break
		su.append(hi[i] - g); giu.append(lo[i] - g)
	_deforma(L, R, func(d: float, s: float, l: float) -> float: return absf(l) * _val_a(L, su if l >= 0 else giu, s) * (1 - d / R))
	_nuovo_muro(L, lo, hi, c)
func _op_varco(c: Dictionary, z: Rect2) -> void:
	var W := float(c.larghezza) / 2; var F := _varco_sfuma(c); var L := _linea(c.punti); var s0 := _vicino_l(L, Vector2(c.pos[0], c.pos[1])).y; var R := largo_togli(float(c.alto), c.get("come", "rampa"))
	# il muro attorno al varco (con gli scivoli ai lati) si stacca, si addolcisce col peso e rientra senza il pezzo in mezzo
	var tagli := func(a: Vector2, b: Vector2) -> Array:
		var na := _vicino_l(L, a); var nb := _vicino_l(L, b)
		if na.x > .6 or nb.x > .6 or absf(nb.y - na.y) < .01: return []
		var T: Array = []
		for s: float in [s0 - W - F, s0 - W, s0 + W, s0 + W + F]: var t := (s - na.y) / (nb.y - na.y); if t > .001 and t < .999: T.append(t)
		T.sort(); return T
	var sul := func(m: Vector2, w: float) -> bool: var v := _vicino_l(L, m, .6); return v.x < .6 and absf(v.y - s0) < w
	var prima: Array = TMU.duplicate()
	var tratti := _stacca(z, tagli, func(a: Vector2, b: Vector2) -> bool: return sul.call((a + b) / 2, W + F))
	TMU = prima; _stacca(z, tagli, func(a: Vector2, b: Vector2) -> bool: return sul.call((a + b) / 2, W))
	for q in tratti:
		q = _fitta(q); var pesi: Array = q.map(func(v) -> float: return clampf(1 - (absf(_vicino_l(L, Vector2(v[0], v[1])).y - s0) - W) / F, 0, 1)); _addolcisci(q, R, pesi)
## punti della griglia dentro un poligono
func _dentro_p(P: PackedVector2Array) -> Dictionary:
	var out := {}; var r := Rect2(P[0], Vector2.ZERO); for q in P: r = r.expand(q)
	var g := _gr(r)
	for j in range(g.position.y, g.end.y + 1):
		var y := TY0M + j * TPM; var X := PackedFloat32Array()
		for i in P.size():
			var a := P[i]; var b := P[(i + 1) % P.size()]
			if (a.y > y) != (b.y > y): X.append(a.x + (y - a.y) / (b.y - a.y) * (b.x - a.x))
		X.sort()
		for q in range(0, X.size() - 1, 2):
			for i in range(maxi(ceili((X[q] - TX0M) / TPM), g.position.x), mini(floori((X[q + 1] - TX0M) / TPM), g.end.x) + 1): out[j * TN + i] = 1
	return out
func _op_piano(c: Dictionary, z: Rect2) -> void:
	var q1 := float(c.quota); var f := func(_p: Vector2) -> float: return q1
	if c.get("quota2") != null and c.get("da") and c.get("a"):
		var A := Vector2(c.da[0], c.da[1]); var d := Vector2(c.a[0], c.a[1]) - A; var q2 := float(c.quota2)
		if d.length() > .1: f = func(p: Vector2) -> float: return lerpf(q1, q2, clampf((p - A).dot(d) / d.length_squared(), 0, 1))
	_op_area(PackedVector2Array(c.poligono.map(func(q) -> Vector2: return Vector2(q[0], q[1]))), f, str(c.get("bordo", "muro")), float(c.get("raccordo", 4)), c, z)
## dove ab attraversa il poligono (0..1), in ordine
static func _tagli_p(a: Vector2, b: Vector2, P: PackedVector2Array) -> Array:
	var T: Array = []
	for i in P.size():
		var x = Geometry2D.segment_intersects_segment(a, b, P[i], P[(i + 1) % P.size()]); if x != null: T.append(clampf(a.distance_to(x) / maxf(a.distance_to(b), .001), 0, 1))
	T.sort(); return T
func _bordo_naturale(c: Dictionary) -> PackedVector2Array:
	var P := PackedVector2Array(c.poligono.map(func(q) -> Vector2: return Vector2(q[0], q[1]) + SPOSTA)); var G2 := Geometry2D.offset_polygon(P, .4); return G2[0] if G2.size() else P
func _capi_a_terra(c: Dictionary) -> void:  # l'ultimo punto dei muri tagliati sul bordo sta per terra
	var P := _bordo_naturale(c)
	for i in TMU.size():
		var M: Dictionary = TMU[i]; var p: PackedFloat32Array = M.p; var si := false
		for k: int in [0, p.size() - 5]:
			var v := Vector2(p[k], p[k + 1]); if absf(p[k + 3] - p[k + 2]) < .02 or _dist_p(v, P) > .8: continue
			if not si: p = p.duplicate(); si = true
			var h := _qm(v); p[k + 2] = h; p[k + 3] = h; p[k + 4] = 0.0
		if si: TMU[i] = _muro_da(p, M.a, M.muretto, M.o, M.op)
static func _dist_p(p: Vector2, P: PackedVector2Array) -> float:
	var d := INF; for i in P.size(): d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, P[i], P[(i + 1) % P.size()])))
	return d
## 0.13.8: "Togli terrazza". Dentro niente muri, e il terreno è la superficie più liscia che passa per le quote del bordo (equazione di
## Laplace: niente gradoni, e mai più alta o più bassa del bordo). Fuori, i muri che attraversano il bordo scendono a terra in 2 m (4 quelli alti)
func _op_naturale(c: Dictionary, z: Rect2) -> void:
	var P := _bordo_naturale(c)
	if P.size() < 3: return
	var code: Array = []
	for M: Dictionary in TMU:
		var p: PackedFloat32Array = M.p; var S: Array = []  # metri lungo il muro dove passa il bordo
		if not z.intersects(Rect2(p[0], p[1], 0, 0).grow(M.u[-1])): continue
		for k in p.size() / 5 - 1:
			var a := Vector2(p[k * 5], p[k * 5 + 1]); var b := Vector2(p[k * 5 + 5], p[k * 5 + 6])
			for t in _tagli_p(a, b, P): S.append(lerpf(M.u[k], M.u[k + 1], t))
		var W: Array = []; for k in range(0, p.size(), 5): W.append(Array(p.slice(k, k + 5)))
		for k in [0, W.size() - 1]:  # un muro che finisce a un passo dal bordo toccava uno di quelli tolti: scende anche lui
			var v := Vector2(W[k][0], W[k][1]); if _dist_p(v, P) < .8: S.append(M.u[k])
		if S.is_empty(): continue
		var F := clampf(alto_max(W) * .6, 2, 4)
		var ora: Array = []; var u := 0.0; W = _fitta(W, .3)
		for g: Array in [[0, 1], [-1, -2]]:  # la linea prosegue un po' oltre i capi: il taglio sta proprio sul capo
			var v: Array = W[g[0]].duplicate(); var o: Vector2 = Vector2(v[0] - W[g[1]][0], v[1] - W[g[1]][1]).normalized() * .4; v[0] += o.x; v[1] += o.y
			if g[0] == 0: W.push_front(v); u = -.4
			else: W.append(v)
		for k in W.size():
			if k: u += Vector2(W[k][0] - W[k - 1][0], W[k][1] - W[k - 1][1]).length()
			var d: float = S.reduce(func(m: float, s: float) -> float: return minf(m, absf(u - s)), INF); var f := Geometry2D.is_point_in_polygon(Vector2(W[k][0], W[k][1]), P)
			if d < (.7 if f else F + .8): ora.append([W[k], 1.0 if f else clampf(1 - (d - .8) / F, 0, 1)])
			elif ora.size(): code.append(ora); ora = []
		if ora.size(): code.append(ora)
	for q in code:
		var Q: Array = q.map(func(v) -> Array: return v[0])
		if Q.size() > 1: _addolcisci(Q, clampf(alto_max(Q) / .4, 2, 18), q.map(func(v) -> float: return v[1]), .35)  # il taglio può stare a qualche cm dalla linea del muro
	_stacca(z, func(a: Vector2, b: Vector2) -> Array: return _tagli_p(a, b, P), func(a: Vector2, b: Vector2) -> bool: return Geometry2D.is_point_in_polygon((a + b) / 2, P))
	# punti dentro (incogniti) e attorno (fermi): si ripassa finché si muovono meno di 1 mm
	var K: Array = _dentro_p(P).keys(); var n := K.size(); var dove := {}; var V := PackedFloat32Array(); var N := PackedInt32Array()
	for i in n: dove[K[i]] = i; V.append(_leggi_q(K[i]))
	for k: int in K:
		for e: int in [k * 2, k * 2 + 1, (k - 1) * 2, (k - TN) * 2 + 1]: TG.erase(e)
		for k2: int in [k - 1, k + 1, k - TN, k + TN]:
			if not dove.has(k2): dove[k2] = V.size(); V.append(_leggi_q(k2))
			N.append(dove[k2])
	var om := 2.0 / (1 + sin(PI / (sqrt(n) + 1)))
	for giro in 500:
		var peggio := 0.0
		for i in n: var d := (V[N[i * 4]] + V[N[i * 4 + 1]] + V[N[i * 4 + 2]] + V[N[i * 4 + 3]]) * .25 - V[i]; V[i] += d * om; peggio = maxf(peggio, absf(d))
		if peggio < .001: break
	for i in n: _metti_q(K[i], V[i])
## scala con le sue quote: una striscia in salita da un capo all'altro, coi muri ai lati dove serve
func striscia(P: Array, w: float) -> PackedVector2Array:
	var L := _linea(P); var su := PackedVector2Array(); var giu := PackedVector2Array(); var n: int = L.p.size()
	for i in n:
		var no: Vector2 = L.nv[i] if L.nv[i] != Vector2.ZERO else L.n[mini(i, n - 2)]; var k: float = 1 / maxf(.5, no.dot(L.n[mini(i, n - 2)])); su.append(L.p[i] + no * w * k); giu.append(L.p[i] - no * w * k)
	giu.reverse(); return su + giu
func _op_scala(c: Dictionary, z: Rect2) -> void:
	var L := _linea(c.punti)
	if L.p.size() < 2: return
	var lun: float = L.s[-1]; var qa := float(c.quote[0]); var qb := float(c.quote[1])
	_op_area(striscia(c.punti, maxf(1.3, float(c.get("larghezza", 2.5)) / 2)), func(p: Vector2) -> float: return lerpf(qa, qb, _vicino_l(L, p).y / lun), "muro", 1.5, {id = c.id, aspetto = c.get("aspetto", 0), cima = "niente"}, z)  # la ringhiera la fa la scala (Citta3D._scale3d)
func _op_area(P: PackedVector2Array, f: Callable, bordo: String, R: float, c: Dictionary, z: Rect2) -> void:
	if P.size() < 3: return
	for i in P.size(): P[i] += SPOSTA
	if Geometry2D.is_polygon_clockwise(P): P.reverse()  # così (-dy, dx) guarda sempre dalla stessa parte
	var B := _fitta(Array(P + PackedVector2Array([P[0]])).map(func(v: Vector2) -> Array: return [v.x, v.y])); var L := _linea(B, true); var n: int = L.p.size()
	var verso := 1.0 if Geometry2D.is_point_in_polygon(L.p[0].lerp(L.p[1], .5) + L.n[0] * .02, P) else -1.0  # + = la normale guarda dentro
	var fuori := PackedFloat32Array(); var dentro := PackedFloat32Array(); var racc := PackedFloat32Array(); var lungo := PackedFloat32Array(); var Rm := R
	for i in n:
		var no: Vector2 = L.nv[i] if L.nv[i] != Vector2.ZERO else L.n[mini(i, n - 2)]; var e := _qm(L.p[i] - no * verso * .35); var h: float = f.call(L.p[i]); var g := h - e
		var muro := bordo == "muro" or (bordo == "basso" and g > 0); fuori.append(e); dentro.append(h)
		racc.append(g if not muro or absf(g) <= MURO_MIN else signf(g) * maxf(0, 2 * MURO_MIN - absf(g)))  # la parte che si raccorda: il resto è muro
		lungo.append(R)
		for a: Array in c.get("aperti", []):  # 0.14.3: qui passa una strada [x, y, metà larghezza, m di rampa (facoltativi)]: niente muro, ai lati cresce piano
			if a.size() < 4 and absf(g) > RAMPA_MAX: continue
			var d: float = L.p[i].distance_to(Vector2(a[0], a[1])) - float(a[2]); var F := maxf(1.5, absf(g)); var k := 1 - smoothstep(0.0, F, d)
			if k > 0.0: racc[i] = lerpf(racc[i], g, k); lungo[i] = lerpf(lungo[i], maxf(R, float(a[3]) if a.size() > 3 else minf(RAMPA_L, absf(g) / RAMPA_P)), k); Rm = maxf(Rm, lungo[i])
	# dentro: niente muri né tagli, terreno in piano
	var G2 := Geometry2D.offset_polygon(P, .4); var Pg: PackedVector2Array = G2[0] if G2.size() else P; var sotto := _dentro_p(P)
	_stacca(z, func(a: Vector2, b: Vector2) -> Array: return _tagli_p(a, b, Pg), func(a: Vector2, b: Vector2) -> bool: return Geometry2D.is_point_in_polygon((a + b) / 2, Pg))
	for k: int in sotto:
		for e: int in [k * 2, k * 2 + 1, (k - 1) * 2, (k - TN) * 2 + 1]: TG.erase(e)
		_metti_q(k, f.call(_pm(k)))
	_deforma(L, Rm, func(d: float, s: float, l: float) -> float: return 0.0 if l * verso > 0 else _val_a(L, racc, s) * maxf(0, 1 - d / _val_a(L, lungo, s)), sotto)
	# muri lungo il bordo: un pezzo per ogni tratto di fila con lo stesso lato alto
	var i := 0
	while i < n:
		var g := dentro[i] - fuori[i] - racc[i]
		if absf(g) < .03: i += 1; continue
		var a := i; var s := signf(g)
		while i + 1 < n and (dentro[i + 1] - fuori[i + 1] - racc[i + 1]) * s >= .03: i += 1
		var lo := PackedFloat32Array(); var hi := PackedFloat32Array(); var pp: Array = []; var da := maxi(0, a - 1); var fi := mini(n - 1, i + 1)
		for k in range(da, fi + 1):
			var x := dentro[k]; var y := fuori[k] + racc[k]
			if k < a or k > i: y = x
			pp.append([L.p[k].x, L.p[k].y]); lo.append(minf(x, y)); hi.append(maxf(x, y))
		if s * verso < 0: pp.reverse(); lo.reverse(); hi.reverse()  # il lato alto deve stare verso (-dy, dx)
		_nuovo_muro(_linea(pp), lo, hi, c); i += 1
## la strada sale o scende (peso 1 nel punto toccato, 0 alla distanza scelta); di lato si sfuma, senza passare i muri: i muri accanto si allungano
func _op_strada(c: Dictionary, z: Rect2) -> void:
	var g := _gr(z); var w := g.size.x + 1; var h := g.size.y + 1; var hw := float(c.largo) / 2; var F := _strada_sfuma(c); var alza := float(c.alza)
	var D := PackedFloat32Array(); D.resize(w * h); D.fill(INF); var V := PackedFloat32Array(); V.resize(w * h)
	for T: Array in c.tratti:
		for q in T.size() - 1:
			var a := Vector2(T[q][0], T[q][1]); var b := Vector2(T[q + 1][0], T[q + 1][1]); var ab := b - a; var l2 := maxf(ab.length_squared(), .0001); var zz := _gr(Rect2(a, Vector2.ZERO).expand(b).grow(hw))
			for j in range(maxi(zz.position.y, g.position.y), mini(zz.end.y, g.end.y) + 1):
				for i in range(maxi(zz.position.x, g.position.x), mini(zz.end.x, g.end.x) + 1):
					var v := Vector2(TX0M + i * TPM, TY0M + j * TPM) - a; var t := clampf(v.dot(ab) / l2, 0, 1); var o := (j - g.position.y) * w + i - g.position.x
					if (v - ab * t).length_squared() <= hw * hw: D[o] = 0.0; V[o] = maxf(V[o], lerpf(T[q][2], T[q + 1][2], t))
	for giro in 3:  # distanze che non attraversano i tagli, avanti e indietro
		for verso: int in [1, -1]:
			for jj in h:
				var j := jj if verso > 0 else h - 1 - jj
				for ii in w:
					var i := ii if verso > 0 else w - 1 - ii; var o := j * w + i; var d := D[o]
					if d == 0.0: continue
					var k := (j + g.position.y) * TN + i + g.position.x; var a := i - verso; var b := j - verso
					if a >= 0 and a < w and D[o - verso] + TPM < d and not TG.has((k - (1 if verso > 0 else 0)) * 2): d = D[o - verso] + TPM; V[o] = V[o - verso]
					if b >= 0 and b < h and D[o - verso * w] + TPM < d and not TG.has((k - (TN if verso > 0 else 0)) * 2 + 1): d = D[o - verso * w] + TPM; V[o] = V[o - verso * w]
					if a >= 0 and a < w and b >= 0 and b < h and D[o - verso * w - verso] + TPM * 1.414 < d and not TFLAG[k - (TN + 1 if verso > 0 else 0)]: d = D[o - verso * w - verso] + TPM * 1.414; V[o] = V[o - verso * w - verso]
					var a2 := i + verso
					if a2 >= 0 and a2 < w and b >= 0 and b < h and D[o - verso * w + verso] + TPM * 1.414 < d and not TFLAG[k - (TN if verso > 0 else 1)]: d = D[o - verso * w + verso] + TPM * 1.414; V[o] = V[o - verso * w + verso]
					D[o] = d
	var su := func(o: int) -> float: return 0.0 if D[o] >= F else alza * V[o] * (1 - smoothstep(0, F, D[o]))
	for j in h:
		for i in w:
			var o := j * w + i; var k := (j + g.position.y) * TN + i + g.position.x; var dq: float = su.call(o)
			if dq != 0.0: _metti_q(k, _leggi_q(k) + dq)
			for e: int in [k * 2, k * 2 + 1]:
				if not TG.has(e): continue
				var v: Vector3 = TG[e]; v.y += dq; if (i < w - 1 if e & 1 == 0 else j < h - 1): v.z += su.call(o + (w if e & 1 else 1))
				TG[e] = v
