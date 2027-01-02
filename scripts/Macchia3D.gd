extends Node3D
## 0.15.1: il bosco della battuta di caccia in 3D: macchia mediterranea, massi, tronchi caduti, muretti rotti, sentiero e cerchi delle tre
## poste. Cosa e dove lo dice G.caccia.macchia (gy2_caccia); qui solo i modelli, tutto in MultiMesh. Fuori dalla battuta non c'è niente.
const TINTE := {lentisco = ["#567a3a", "#648a42", "#4c6f38"], cisto = ["#8d9d70", "#9aa97c", "#7f9064"], corbezzolo = ["#5c8a40", "#6b9a48", "#507c3c"], felce = ["#8fae48", "#a2b850", "#b09a4a"],
	erba = ["#c2b46a", "#d0bd74", "#a9ab5c"], masso = ["#a39c8f", "#8e887d", "#b0a797"], tronco = ["#6a5240", "#7b6450"], muretto = ["#9a9385", "#857f73"]}
var C: Node3D
var _per = null           # la battuta per cui è costruito
var _mesh := {}
var _mm := {}             # tipo -> MultiMesh
var _dove: Array = []     # cespugli che si muovono: [x, y, mm, i, Transform3D, fino a quando]
var _cerchi: Array = []
var tri := 0

func _init(c: Node3D) -> void: C = c
func _palla(a, c: Vector3, r: Vector3, col: Color, storto := 0.0, seg := 5, an := 3) -> void:
	var P := func(i: int, j: int) -> Vector3:
		var th := PI * j / an; var ph := TAU * (i % seg) / seg + j * .4; var k := 1.0 + storto * (G.h2(i % seg * 7 + 3, j * 13) - .5) * (1.0 if j > 0 and j < an else 0.0)
		return c + Vector3(sin(th) * cos(ph) * r.x, cos(th) * r.y, sin(th) * sin(ph) * r.z) * k
	for j in an:
		for i in seg:
			var q := [P.call(i, j), P.call(i + 1, j), P.call(i + 1, j + 1), P.call(i, j + 1)]; var n: Vector3 = ((q[0] + q[1] + q[2] + q[3]) / 4 - c).normalized(); var k := col.darkened(.34 * (.5 - n.y * .5) + .1 * G.h2(i + 5, j + 3))
			if j > 0: a.tri(q[0], q[1], q[2], n, k)
			if j < an - 1: a.tri(q[0], q[2], q[3], n, k)
func _foglie(a, n: int, h: float, largo: float, fuori: float, col: Color, base := 0.0) -> void:
	for i in n:
		var an := i * 2.39996; var d := Vector3(cos(an), 0, sin(an)); var w := Vector3(-d.z, 0, d.x) * largo; var o := d * (.1 + .25 * G.h2(i, 7)) + Vector3(0, base, 0); var p := d * fuori + Vector3(0, base + h * (.7 + .5 * G.h2(i, 3)), 0); var k := col.darkened(.25 * G.h2(i, 9))
		for s in [1.0, -1.0]: a.tri(o - w, o + w, p, (Vector3.UP * .8 + d * .4 * s).normalized(), k); if s > 0: a.tri(o + w, o - w, p, Vector3.UP, k)
func _modello(t: String) -> Mesh:
	if _mesh.has(t): return _mesh[t]
	var a = C.Arr.new(); var B := Color.WHITE
	match t:
		"lentisco": _palla(a, Vector3(0, .55, 0), Vector3(1.1, .75, 1.0), B, .5); _foglie(a, 5, .6, .18, 1.15, B.darkened(.05), .45)
		"corbezzolo":
			_palla(a, Vector3(0, 1.35, 0), Vector3(1.0, 1.15, 1.0), B, .45); _foglie(a, 7, .8, .17, 1.1, B.darkened(.08), 1.0)
			for i in 4: var an := i * 1.7; var p := Vector3(cos(an) * .9, 1.3 + .25 * (i % 3), sin(an) * .9); a.tri(p, p + Vector3(.16, 0, .05), p + Vector3(.05, .17, 0), Vector3.UP, Color(2.6, .62, .45))
		"cisto":
			_palla(a, Vector3(0, .35, 0), Vector3(.7, .45, .7), B, .4)
			for i in 5: var an := i * 2.4; var p := Vector3(cos(an) * .42, .72, sin(an) * .42); a.tri(p, p + Vector3(.17, .02, .04), p + Vector3(.03, .05, .17), Vector3.UP, Color(2.0, 1.75, 2.2))
		"felce": _foglie(a, 9, .55, .13, .85, B)
		"erba": _foglie(a, 5, 1.0, .08, .45, B)
		"masso": _palla(a, Vector3(0, .5, 0), Vector3(1.0, .95, .85), B, .55, 6, 3)
		"tronco":
			for i in 6:
				var a0 := TAU * i / 6; var a1 := TAU * (i + 1) / 6; var p := Vector3(0, .42 + sin(a0) * .42, cos(a0) * .42); var q := Vector3(0, .42 + sin(a1) * .42, cos(a1) * .42); var u := Vector3(2.3, 0, 0); var n := Vector3(0, sin((a0 + a1) / 2), cos((a0 + a1) / 2))
				a.quad(p - u, q - u, q + u, p + u, n, B.darkened(.3 * G.h2(i, 2))); a.tri(Vector3(2.3, .42, 0), p + u, q + u, Vector3.RIGHT, Color(1.5, 1.4, 1.2)); a.tri(Vector3(-2.3, .42, 0), p - u, q - u, Vector3.LEFT, Color(1.5, 1.4, 1.2))
			a.scatola(Vector3(.9, .7, .2), .1, .1, .8, .4, B)
		"muretto": for i in 3: a.scatola(Vector3((i - 1) * .62, 0, .06 * (i % 2)), .32, .34, .55 + .3 * G.h2(i, 4), .12 * (i - 1), B.darkened(.16 * (i % 2)))
	_mesh[t] = C._am(a); return _mesh[t]
func _process(_dt: float) -> void:
	var K = G.caccia
	if K == null or not C.attiva:
		if _per != null: _togli()
		visible = false; return
	visible = true
	if not is_same(_per, K): _togli(); _fai(K)
	for j in _cerchi.size():
		var on: bool = K.acceso[j] > K.t; var m: StandardMaterial3D = _cerchi[j].material_override
		m.albedo_color = Color(1, .78, .2, .6 + .35 * sin(K.t * 7)) if on else Color(.95, .92, .8, .38); _cerchi[j].scale = Vector3.ONE
	if Engine.get_process_frames() % 2: return
	for q in _dove:
		for a in G.animals:
			if a.state != "dead" and a.z < .5 and absf(a.x - q[0]) < 13 and absf(a.y - q[1]) < 13: q[5] = K.t + .55; break
		var tr: Transform3D = q[4]; var r: float = q[5] - K.t
		if r > 0: q[2].set_instance_transform(q[3], Transform3D(Basis(Vector3(cos(q[0]), 0, sin(q[0])), sin(K.t * 26) * .22 * minf(1, r * 3)) * tr.basis, tr.origin)); q[6] = true
		elif q[6]: q[2].set_instance_transform(q[3], tr); q[6] = false
func _togli() -> void:
	for n in get_children(): n.queue_free()
	_mm = {}; _dove.clear(); _cerchi.clear(); _per = null; tri = 0
func _fai(K: Dictionary) -> void:
	_per = K; var per := {}
	for m in K.macchia: per.get_or_add(m.k, []).append(m)
	for t: String in per:
		var L: Array = per[t]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = _modello(t); mm.instance_count = L.size(); _mm[t] = mm; var col: Array = TINTE[t]
		for i in L.size():
			var m: Dictionary = L[i]; var b := Basis(Vector3.UP, -m.a).scaled(Vector3(m.s, m.s * m.h, m.s)); var p: Vector3 = C._p3(m.x, m.y)
			if t in ["tronco", "muretto"]:  # lunghi: seguono la pendenza
				var d := Vector2.from_angle(m.a) * 15; b = Basis(Vector3.UP, -m.a) * Basis(Vector3.BACK, atan((G.quota(m.x + d.x, m.y + d.y) - G.quota(m.x - d.x, m.y - d.y)) / 3.0)) * Basis.from_scale(Vector3(m.s, m.s * m.h, m.s))
			var tr := Transform3D(b, p - Vector3(0, .12, 0)); mm.set_instance_transform(i, tr); mm.set_instance_color(i, Color(col[int(m.c * col.size()) % col.size()]))
			if t in ["lentisco", "corbezzolo", "cisto", "felce"]: _dove.append([m.x, m.y, mm, i, tr, -9.0, false])
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = C.M.colore; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if t in ["erba", "felce", "cisto"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON; add_child(n); tri += C._tri(mm.mesh) * L.size()
	if OS.has_feature("editor"): print("MACCHIA ", per.keys().map(func(k) -> String: return "%s %d" % [k, per[k].size()]), " triangoli ", tri)
	# sentiero
	var a = C.Arr.new(); var S: PackedVector2Array = K.sentiero
	for i in S.size() - 1:
		var d := (S[i + 1] - S[i]).normalized().orthogonal() * (8.0 + 2.5 * sin(i * .9)); var e := (S[mini(i + 2, S.size() - 1)] - S[mini(i + 1, S.size() - 2)]).normalized().orthogonal() * (8.0 + 2.5 * sin((i + 1) * .9)); var P := func(v: Vector2) -> Vector3: return C._p3(v.x, v.y, .07)
		a.quad(P.call(S[i] - d), P.call(S[i] + d), P.call(S[i + 1] + e), P.call(S[i + 1] - e), Vector3.UP, Color("#a58a62").darkened(.1 * G.h2(i, 3)))
	var ms := MeshInstance3D.new(); ms.mesh = C._am(a); ms.material_override = C.M.colore; ms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(ms); tri += C._tri(ms.mesh)
	for p: Vector2 in K.poste:
		var q = C.Arr.new()
		for i in 28:
			var P := func(k: int, r: float) -> Vector3: var v := p + Vector2.from_angle(TAU * k / 28) * r; return C._p3(v.x, v.y, .12)
			q.quad(P.call(i, 21.0), P.call(i + 1, 21.0), P.call(i + 1, 25.0), P.call(i, 25.0), Vector3.UP, Color.WHITE)
		var n := MeshInstance3D.new(); n.mesh = C._am(q); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; n.material_override = mt; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); _cerchi.append(n)
