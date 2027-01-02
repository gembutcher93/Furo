extends Node3D
## 0.16.0: il torneo in 3D (gzb_torneo): parete di luce della zona, casse, cose a terra, airdrop, abilità, schizzi di vernice. Guarda G.torneo e
## tiene un nodo per ogni cosa: quando la cosa sparisce dalla partita sparisce anche il nodo. Niente luci vere e niente ombre.
var C: Node3D
var _n := {}        # cosa (dizionario della partita) -> nodo
var _zona: MeshInstance3D
var _mz: ShaderMaterial
var _per = null
var _mesh := {}
var _mat := {}
var _segni: Array = []
const SEGNI := 70   # macchie di vernice che restano

func _init(c: Node3D) -> void: C = c
func mat(col: Color, somma := false) -> StandardMaterial3D:
	var k := [col, somma]
	if not _mat.has(k):
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = col; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if col.a < 1: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if somma: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat[k] = m
	return _mat[k]
func nodo(mesh: Mesh, m: Material, padre: Node = null, vista := 90.0) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = mesh; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visibility_range_end = vista
	(padre if padre else self).add_child(n); return n
func palla(r: float, seg := 12) -> Mesh:
	var k := "p%.2f_%d" % [r, seg]
	if not _mesh.has(k): var s := SphereMesh.new(); s.radius = r; s.height = r * 2; s.radial_segments = seg; s.rings = seg / 2; _mesh[k] = s
	return _mesh[k]
func disco(r: float, alto := .04) -> Mesh:
	var k := "d%.2f_%.2f" % [r, alto]
	if not _mesh.has(k): var s := CylinderMesh.new(); s.top_radius = r; s.bottom_radius = r; s.height = alto; s.radial_segments = 24; s.rings = 0; _mesh[k] = s
	return _mesh[k]
func cassa(oro := false) -> Mesh:
	var k := "cassa%s" % oro
	if not _mesh.has(k):
		var a = C.Arr.new(); var b := Color("#e8a92c") if oro else Color("#8a5a34"); var f := Color("#fff1c2") if oro else Color("#ff8a1f")
		a.scatola(Vector3.ZERO, .72, .5, .75, 0, b); a.scatola(Vector3(0, .75, 0), .76, .54, .16, 0, b.lightened(.15))
		for s: float in [-.45, .45]: a.scatola(Vector3(s, 0, 0), .07, .55, .93, 0, f)
		a.scatola(Vector3(0, .5, .52), .12, .05, .22, 0, Color("#2a2622")); _mesh[k] = C._am(a)
	return _mesh[k]
## numero di una cosa della partita (un dizionario come chiave cambierebbe valore quando cambia il contenuto)
var _cont := 0
func id(c: Dictionary) -> int:
	if not c.has("_k"): _cont += 1; c._k = _cont
	return c._k
func p3(x: float, y: float, q: float) -> Vector3: return Vector3(x / G.PXM - C.O.x, q - C.q0, y / G.PXM - C.O.y)

func _process(_dt: float) -> void:
	var K = G.torneo
	if not is_same(K, _per) or K == null or not C.attiva:
		if _per != null and (K == null or not is_same(K, _per)): _pulisci()
		_per = K
		if K == null: return
	var t: float = K.t; var vivi := {}
	_parete(K)
	for c in K.casse: if not c.aperta: vivi[id(c)] = true; if not _n.has(id(c)): var n := nodo(cassa(), C.M.colore, null, 85.0); n.position = p3(c.x, c.y, c.q); n.rotation.y = c.a; _n[id(c)] = n
	for c in K.drop: if not c.aperta: vivi[id(c)] = true; _drop(c)
	for c in K.terra: vivi[id(c)] = true; _cosa(c)
	for f in K.fumo: vivi[id(f)] = true; _fumo(f, t)
	for m in K.muri:
		vivi[id(m)] = true
		if not _n.has(id(m)): _n[id(m)] = _muretto(m)
		_n[id(m)].scale.y = smoothstep(0.0, .2, t - m.t) * (1 - smoothstep(7.7, 8.0, t - m.t)) + .01
	for c in K.cupole: vivi[id(c)] = true; _cupola(c, t)
	for c in K.piogge: vivi[id(c)] = true; _pioggia(c)
	for g in K.gav:
		vivi[id(g)] = true; if not _n.has(id(g)): _n[id(g)] = nodo(palla(.32), mat(Color(g.chi.x_.g.col)))
		var u: float = clampf(g.t / g.dur, 0, 1); var p: Vector2 = g.a.lerp(g.b, u); _n[id(g)].position = p3(p.x, p.y, lerpf(g.z0, g.z1, u) + sin(u * PI) * 4.5)
	K.scie = K.scie.filter(func(s) -> bool: return t - s.t < .6)
	for s in K.scie: vivi[id(s)] = true; _scia(s, t)
	K.spruzzi = K.spruzzi.filter(func(s) -> bool: return t - s.t < .35)
	for s in K.spruzzi:
		vivi[id(s)] = true
		if not _n.has(id(s)):
			var n := Node3D.new(); add_child(n); n.position = p3(s.x, s.y, s.z); _n[id(s)] = n
			for i in 6: nodo(palla(.13, 6), mat(Color(s.c)), n)
		var u: float = (t - s.t) / .35
		for i in 6: var d := Vector3(cos(i * 1.05), .5 + .5 * sin(i * 2.3), sin(i * 1.05)); _n[id(s)].get_child(i).position = d * u * 1.5 - Vector3(0, u * u * 1.2, 0)
	for o in K.g:  # chi esce: colonna del colore di chi l'ha preso; Ogu: rombo sopra la testa anche dietro i palazzi
		var X: Dictionary = o.x_.g
		if X.out and X.out_t < 3.0:
			vivi["x%d" % X.i] = true; if not _n.has("x%d" % X.i): _n["x%d" % X.i] = nodo(disco(1.0, 8.0), mat(Color(Color(X.ultimo.x_.g.col if X.ultimo != null else X.col), .30), true))
			_n["x%d" % X.i].position = p3(o.x, o.y, G.piedi(o) + 4); _n["x%d" % X.i].scale = Vector3(1, 1, 1) * (1 - smoothstep(2.2, 3.0, X.out_t))
	if G.player.x_.g.ogu > t:
		for o in K.g:
			if o == G.player or o.x_.g.out or Vector2(o.x - G.player.x, o.y - G.player.y).length() > 450: continue
			vivi["o%d" % o.x_.g.i] = true
			if not _n.has("o%d" % o.x_.g.i): var m := mat(Color(o.x_.g.col)).duplicate() as StandardMaterial3D; m.no_depth_test = true; m.render_priority = 5; _n["o%d" % o.x_.g.i] = nodo(palla(.45, 4), m, null, 0.0)
			_n["o%d" % o.x_.g.i].position = p3(o.x, o.y, G.piedi(o) + 4.3)
	if G.player.x_.g.umbra > t and not G.player.x_.g.out:
		vivi["u"] = true; if not _n.has("u"): _n["u"] = nodo(disco(1.3, .05), mat(Color(.66, .42, 1, .35)))
		_n["u"].position = p3(G.player.x, G.player.y, G.piedi(G.player) + .08)
	if C.gem: C.gem.visible = C.gem.visible and K.vista == null and not (G.player.x_.g.out and K.schermo != "fuori")
	for k in _n.keys(): if not vivi.has(k): _n[k].queue_free(); _n.erase(k)
func _pulisci() -> void:
	for k in _n: _n[k].queue_free()
	_n.clear(); for s in _segni: s.queue_free()
	_segni.clear(); if _zona: _zona.visible = false
func _parete(K: Dictionary) -> void:
	if _zona == null:
		var m := CylinderMesh.new(); m.top_radius = 1; m.bottom_radius = 1; m.height = 1; m.radial_segments = 96; m.rings = 0; m.cap_top = false; m.cap_bottom = false
		_mz = ShaderMaterial.new(); _mz.shader = load("res://shaders/c3d_zona.gdshader"); _zona = nodo(m, _mz, null, 0.0); _zona.extra_cull_margin = 200
	var Z: Dictionary = K.z; _zona.visible = Z.r > 3; var q: float = G.quota(Z.c.x, Z.c.y); _zona.position = p3(Z.c.x, Z.c.y, q + 15); _zona.scale = Vector3(maxf(.1, Z.r / 10), 110, maxf(.1, Z.r / 10)); _mz.set_shader_parameter("giro", Z.r / 10 * TAU)
func _drop(c: Dictionary) -> void:
	if not _n.has(id(c)):
		var n := Node3D.new(); add_child(n); _n[id(c)] = n; nodo(cassa(true), C.M.colore, n, 0.0); var v := nodo(palla(1.9, 10), mat(Color("#ff8a1f")), n, 0.0); v.scale = Vector3(1, .55, 1); v.position.y = 4.2
		for i in 4: var f := nodo(disco(.03, 3.4), mat(Color("#fff1c2")), n, 40.0); f.position = Vector3(cos(i * PI / 2) * .8, 2.6, sin(i * PI / 2) * .8); f.rotation = Vector3(sin(i * PI / 2) * .5, 0, -cos(i * PI / 2) * .5)
		var l := nodo(disco(.8, 90), mat(Color(1, .82, .25, .20), true), n, 0.0); l.name = "luce"; l.position.y = 45
	var u: float = clampf(c.t / G.DROP_S, 0, 1); _n[id(c)].position = p3(c.x, c.y, c.q + (1 - u) * (1 - u) * 45)
	for i in range(1, 6): _n[id(c)].get_child(i).visible = u < 1
const COL_COSE := {scudo = "#4fb4ff", vita = "#63e07a", chip = "#ffd21f", speciale = "#ff3d7f"}
func _cosa(c: Dictionary) -> void:
	if not _n.has(id(c)) or _n[id(c)].get_meta("v") != str(c.v):
		if _n.has(id(c)): _n[id(c)].queue_free()
		var n := Node3D.new(); add_child(n); n.set_meta("v", str(c.v)); _n[id(c)] = n; n.position = p3(c.x, c.y, c.q)
		if c.k == "arma": var a := nodo(C.armi.modello(c.v), C.M.colore, n, 60.0); a.scale = Vector3.ONE * 2.2; a.rotation.z = PI / 2; a.position.y = .9
		else: var a := nodo(palla(.34, 4 if c.k in ["chip", "speciale"] else 10), mat(Color(COL_COSE[c.k])), n, 60.0); a.position.y = .9
		var d := nodo(disco(.75, .04), mat(Color(Color(COL_COSE.get(c.k, "#ffffff")), .35)), n, 60.0); d.position.y = .06
	_n[id(c)].get_child(0).rotation.y = G.time * 1.6
func _fumo(f: Dictionary, t: float) -> void:
	if not _n.has(id(f)):
		var n := Node3D.new(); add_child(n); n.position = p3(f.x, f.y, f.q); _n[id(f)] = n
		for i in 9: var a := i * 2.4; var s := nodo(palla(2.1, 10), mat(Color(.82, .83, .86, .55) if i % 2 else Color(.72, .74, .78, .55)), n, 0.0); s.position = Vector3(cos(a) * 2.3 * sqrt(i / 9.0), 1.1 + (i % 3) * 1.0, sin(a) * 2.3 * sqrt(i / 9.0))
	var e: float = t - f.t; var k := smoothstep(0.0, .5, e) * (1 - smoothstep(6.2, 7.0, e))
	for i in 9: _n[id(f)].get_child(i).scale = Vector3.ONE * (k * (1 + .08 * sin(t * 1.5 + i)) + .01)
func _muretto(m: Dictionary) -> Node3D:
	var a = C.Arr.new(); var L: float = m.a.distance_to(m.b) / 10; var n := ceili(L / .55)
	for r in 4:
		for i in n: var w := L / n; a.scatola(Vector3((i + .5 + (r % 2) * .25 - n / 2.0) * w, r * .52, 0), w * .5, .34 - r * .03, .54, (G.h2(i, r) - .5) * .14, Color("#a59c8b").darkened(G.h2(i * 3, r) * .3))
	var q := nodo(C._am(a), C.M.colore, null, 0.0); var c: Vector2 = (m.a + m.b) / 2; q.position = p3(c.x, c.y, m.q - .1); q.rotation.y = -(m.b - m.a).angle(); return q
func _cupola(c: Dictionary, t: float) -> void:
	if not _n.has(id(c)):  # un nuraghe di luce: anelli di pietra che si chiudono in alto
		var n := Node3D.new(); add_child(n); n.position = p3(c.x, c.y, c.q); _n[id(c)] = n; var r: float = G.CUPOLA / 10; nodo(palla(r, 24), mat(Color(.95, .75, .45, .22)), n, 0.0)
		for i in 5: var a := i * .28; var an := TorusMesh.new(); an.inner_radius = r * cos(a) - .10; an.outer_radius = r * cos(a) + .10; an.rings = 28; an.ring_segments = 5; var g := nodo(an, mat(Color(1, .82, .5, .65)), n, 0.0); g.position.y = r * sin(a)
	var e: float = t - c.t; _n[id(c)].scale = Vector3.ONE * (smoothstep(0.0, .25, e) * (1 - smoothstep(6.7, 7.0, e)) + .01)
func _pioggia(c: Dictionary) -> void:
	var col := Color(c.chi.x_.g.col)
	if not _n.has(id(c)):
		var n := Node3D.new(); add_child(n); n.position = p3(c.x, c.y, c.q); _n[id(c)] = n; nodo(disco(5.5, .06), mat(Color(col, .30)), n, 0.0).position.y = .15
		for i in 22: nodo(palla(.16, 6), mat(col), n, 0.0)
	for i in 22:
		var g: Node3D = _n[id(c)].get_child(i + 1); g.visible = c.t > 1.3; var u := fmod(c.t * 1.7 + G.h2(i, 3), 1.0); var a := G.h2(i, 5) * TAU + floorf(c.t * 1.7 + G.h2(i, 3)) * 2.1; var r := sqrt(G.h2(i, 9)) * 5.3; g.position = Vector3(cos(a) * r, 12 * (1 - u), sin(a) * r)
func _scia(s: Dictionary, t: float) -> void:
	var u: float = (t - s.t) / .6
	if s.c == "vento":
		if not _n.has(id(s)): var n := Node3D.new(); add_child(n); n.position = p3(s.x, s.y, G.piedi(G.player) if Vector2(s.x - G.player.x, s.y - G.player.y).length() < 20 else G.quota(s.x, s.y)); _n[id(s)] = n; for i in 9: nodo(palla(.5, 8), mat(Color(.85, .95, 1, .35)), n, 0.0)
		for i in 9: var a: float = s.a + (i % 3 - 1) * .5; var l := (2 + (i / 3) * 3.3) * (.4 + u); _n[id(s)].get_child(i).position = Vector3(cos(a) * l, 1.5, sin(a) * l); _n[id(s)].get_child(i).scale = Vector3.ONE * (1.6 - u * 1.5)
		return
	if not _n.has(id(s)):
		_n[id(s)] = nodo(palla(s.r / 10, 12), mat(Color(Color(s.c), .45)), null, 0.0); _n[id(s)].position = p3(s.x, s.y, G.quota(s.x, s.y))
		for i in 5: var a := i * 1.26; var d: Vector2 = Vector2.from_angle(a) * s.r * (.15 + .4 * G.h2(i, int(s.x))); macchia(p3(s.x + d.x, s.y + d.y, G.quota(s.x + d.x, s.y + d.y) + .08), Color(s.c), .9, true)
	_n[id(s)].scale = Vector3(1, .45, 1) * (.3 + .7 * sqrt(u)) * (1 - smoothstep(.6, 1.0, u) * .9)
## una macchia di vernice che resta (le più vecchie spariscono)
func macchia(p: Vector3, col: Color, r := .2, a_terra := false) -> void:
	var n := nodo(palla(1, 8), mat(col), null, 60.0); n.position = p; n.scale = Vector3(r, .05 if a_terra else r * .8, r); _segni.append(n)
	if _segni.size() > SEGNI: (_segni.pop_front() as Node).queue_free()
