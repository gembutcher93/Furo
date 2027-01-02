extends Node3D
## 0.17.0: il palazzetto da dentro (stanza a otto lati, tribune, rete, canestri), la palla e i segni a terra della partita. Muri e soffitto hanno
## una faccia sola, verso l'interno: dalla camera, che sta fuori o sopra, ci si vede attraverso. Seggiolini e pubblico in MultiMesh.
## Le misure in pianta sono vere; le altezze di rete e palla sono moltiplicate per ZK come i personaggi (grandi 1,25 volte).
const ZK := 1.25
const H := 8.6          # altezza dei muri
var C: Node3D; var G: Node
var palla: MeshInstance3D; var ombra: MeshInstance3D; var cerchio: MeshInstance3D; var anello: MeshInstance3D; var freccia: MeshInstance3D; var scelte: Array = []; var folla: Array = []
var _eccita := 0.0; var tri := 0

static func _piatto(c: Color, alfa := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(c, alfa); m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if alfa < 1.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m
func p(x: float, y: float, h := 0.0) -> Vector3: return C._pp(x * 10, y * 10, h)
func campo(v: Vector3) -> Vector3: return p(G.PV_X + v.x, G.PV_Y + v.y, v.z * ZK)
func _init(c: Node3D, g: Node) -> void: C = c; G = g; name = "Palazzetto3D"

func costruisci() -> void:
	var a = C.Arr.new(); var v = C.Arr.new(); var lu = C.Arr.new(); var O: Array = G.PALA_OTTO; var cx := 19.0; var cy := 17.5
	var bianco := Color("#eeebe2"); var scuro := Color("#37424c")
	for i in 8:
		var A := Vector2(O[i][0], O[i][1]); var B := Vector2(O[(i + 1) % 8][0], O[(i + 1) % 8][1]); var n2 := (Vector2(cx, 18) - (A + B) / 2).normalized(); var d := (B - A).normalized(); n2 = d.orthogonal() * signf(d.orthogonal().dot(n2)); var n := Vector3(n2.x, 0, n2.y); var L := A.distance_to(B)
		var P := func(s: float, h: float, dd := 0.0) -> Vector3: var q := A + d * s + n2 * dd; return p(q.x, q.y, h)
		var porta: bool = i == 4  # muro a sud, con la porta
		for z in ([[0.0, L]] if not porta else [[0.0, L / 2 - 2], [L / 2 + 2, L]]):
			a.quad(P.call(z[0], 0), P.call(z[1], 0), P.call(z[1], .3), P.call(z[0], .3), n, Color("#8a7f74")); a.quad(P.call(z[0], .3), P.call(z[1], .3), P.call(z[1], 3.1), P.call(z[0], 3.1), n, bianco)
		a.quad(P.call(0, 3.1), P.call(L, 3.1), P.call(L, H), P.call(0, H), n, bianco)
		lu.quad(P.call(.6, 6.3, .03), P.call(L - .6, 6.3, .03), P.call(L - .6, 7.9, .03), P.call(.6, 7.9, .03), n, Color("#e3f2f8"))
		var k := maxi(3, int(L / 1.9))
		for j in k + 1: var s := lerpf(.6, L - .6, float(j) / k); a.quad(P.call(s - .07, 6.25, .06), P.call(s + .07, 6.25, .06), P.call(s + .07, 7.95, .06), P.call(s - .07, 7.95, .06), n, scuro)
		for h: float in [6.25, 7.45, 7.9]: a.quad(P.call(.5, h, .06), P.call(L - .5, h, .06), P.call(L - .5, h + .09, .06), P.call(.5, h + .09, .06), n, scuro)
		# soffitto: due fasce che salgono verso il centro, coi faretti
		var c1 := Vector2(cx, 18); var A1 := A.lerp(c1, .5); var B1 := B.lerp(c1, .5); var so := Color("#e6e3db")
		a.quad(p(A.x, A.y, H), p(B.x, B.y, H), p(B1.x, B1.y, H + 1.5), p(A1.x, A1.y, H + 1.5), Vector3.DOWN, so); a.tri(p(A1.x, A1.y, H + 1.5), p(B1.x, B1.y, H + 1.5), p(c1.x, c1.y, H + 2.0), Vector3.DOWN, so.lightened(.2))
		for f in [.3, .65]: var q := ((A + B) / 2).lerp(c1, f); var hh := lerpf(H, H + 1.5, minf(1, f * 2)) - .06; lu.quad(p(q.x - .45, q.y - .45, hh), p(q.x + .45, q.y - .45, hh), p(q.x + .45, q.y + .45, hh), p(q.x - .45, q.y + .45, hh), Vector3.DOWN, Color("#fffdf2"))
	# tribune: sette gradoni, muretto bianco davanti, ringhiere rosse
	var posti := [[], []]; var gente: Array = []; var r := RandomNumberGenerator.new(); r.seed = 9; var rosso := Color("#b5362c")
	for s in 2:
		var X := func(t: float) -> float: return 8.3 - t if s == 0 else 29.7 + t  # t = metri dal muretto verso il muro
		for i in 7:
			var h := .75 + i * .42; var t0 := .2 + i * .95; var x0: float = X.call(t0); var x1: float = X.call(t0 + .95 if i < 6 else 8.3); var n := Vector3(1 if s == 0 else -1, 0, 0); var c := Color("#54443f") if i % 2 else Color("#4a3b37")
			a.quad(p(x0, 8.4, h - .42 if i else 0.0), p(x0, 27.6, h - .42 if i else 0.0), p(x0, 27.6, h), p(x0, 8.4, h), n, c.darkened(.15)); a.quad(p(x0, 8.4, h), p(x0, 27.6, h), p(x1, 27.6, h), p(x1, 8.4, h), Vector3.UP, c)
			for z in [[8.4, -1], [27.6, 1]]: a.quad(p(x0, z[0], 0), p(x1, z[0], 0), p(x1, z[0], h), p(x0, z[0], h), Vector3(0, 0, z[1]), c.darkened(.25))
			for j in 29:
				var y := 9.1 + j * .635; if j in [9, 19]: continue  # due scalette
				var b := int(j / 10.0) + i; var q := Transform3D(Basis(Vector3.UP, PI / 2 if s == 0 else -PI / 2), p(X.call(t0 + .5), y, h)); posti[0 if b % 2 else 1].append(q)
				if r.randf() < .36: gente.append(q)
		var xm: float = X.call(0.0); a.scatola(p(xm, 18, 0), .1, 9.6, 1.0, 0, bianco); a.scatola(p(xm, 18, 1.0), .13, 9.6, .07, 0, Color("#2f5f9e"))
		for h: float in [1.45, 1.8]: a.scatola(p(xm, 18, h), .03, 9.6, .05, 0, rosso)
		for j in 9: a.scatola(p(xm, 8.6 + j * 2.35, 1.0), .03, .03, .85, 0, rosso)
	# rete, pali, aste
	var nx: float = G.PV_X; var ny: float = G.PV_Y + 9.0; var top := 2.43 * ZK
	for x: float in [nx - .75, nx + 9.75]: a.scatola(p(x, ny, 0), .07, .07, top + .15, 0, Color("#e9ecee")); a.scatola(p(x, ny, 0), .13, .13, 1.9, 0, Color("#2f5f9e"))
	a.scatola(p(nx + 4.5, ny, top - .09), 5.2, .025, .09, 0, Color.WHITE); a.scatola(p(nx + 4.5, ny, top - 1.02 * ZK), 5.2, .02, .06, 0, Color("#dfe3e6"))
	for x: float in [nx, nx + 9]: for j in 8: a.scatola(p(x, ny, top - 1.0 * ZK + j * .28), .022, .03, .28, 0, rosso if j % 2 else Color.WHITE)
	for j in 41: var x := nx - .5 + j * .25; v.quad(p(x - .012, ny, top - 1.0 * ZK), p(x + .012, ny, top - 1.0 * ZK), p(x + .012, ny, top - .08), p(x - .012, ny, top - .08), Vector3.BACK, Color(.96, .97, 1, .62))
	for j in 5: var h := top - .28 - j * .21; v.quad(p(nx - .5, ny, h), p(nx + 9.5, ny, h), p(nx + 9.5, ny, h + .02), p(nx - .5, ny, h + .02), Vector3.BACK, Color(.96, .97, 1, .62))
	# seggiolone, tavolo segnapunti, panchine
	for z in [[-.45, -.45], [.45, -.45], [-.45, .45], [.45, .45]]: a.scatola(p(nx - 1.85 + z[0], ny + z[1], 0), .035, .035, 1.35, 0, Color("#e9ecee"))
	a.scatola(p(nx - 1.85, ny, 1.35), .5, .5, .07, 0, Color("#2f5f9e")); for h: float in [.45, .9]: a.scatola(p(nx - 1.85, ny + .45, h), .45, .03, .05, 0, Color("#e9ecee"))
	a.scatola(p(nx + 11.4, ny, 0), .38, 1.1, .95, 0, Color("#2c3350")); a.scatola(p(nx + 11.4, ny, .95), .42, 1.15, .05, 0, bianco); a.scatola(p(nx + 11.3, ny, 1.0), .05, .5, .35, 0, Color("#16181c"))
	for y: float in [4.0, 14.0]:
		a.scatola(p(nx + 11.3, G.PV_Y + y, .42), .2, 2.0, .07, 0, Color("#a9743f")); for z: float in [-1.7, 1.7]: a.scatola(p(nx + 11.3, G.PV_Y + y + z, 0), .17, .05, .42, 0, scuro)
		for j in 3: gente.append(Transform3D(Basis(Vector3.UP, -PI / 2), p(nx + 11.3, G.PV_Y + y - 1.1 + j * 1.1, .06)))
	_canestro(a, v, 19.0, 3.4, 1.0); _canestro(a, v, 26.8, 32.4, -1.0)
	var col = C._mesh(self, a.arrays(), C.M.colore, false); C._mesh(self, v.arrays(), C.M.vetro, false); var ml := _piatto(Color.WHITE); ml.vertex_color_use_as_albedo = true; ml.vertex_color_is_srgb = true; ml.cull_mode = BaseMaterial3D.CULL_BACK; C._mesh(self, lu.arrays(), ml, false)
	tri = (a.V.size() + v.V.size() + lu.V.size()) / 3
	# striscioni: scritte inventate
	for z in [["AJÒ!", 11.5, 0.15, 0.0, "#2f5f9e"], ["SA BANDA DE OTHIERI", 19.0, 0.15, 0.0, "#b5362c"], ["FORTZA E CORO", 26.5, 0.15, 0.0, "#2f9e57"]]:
		var la := Label3D.new(); la.text = z[0]; la.font = Furo.font_bungee(); la.font_size = 64; la.pixel_size = .0105; la.modulate = Color("#fff8e6"); la.outline_size = 0; la.position = p(z[1], z[2] + .03, 4.9); add_child(la)
		var f := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(la.font.get_string_size(z[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * .0105 + .7, 1.05); q.material = _piatto(Color(z[4])); f.mesh = q; f.position = p(z[1], z[2], 4.9); add_child(f); tri += 2
	# seggiolini e pubblico
	var sg = C.Arr.new(); sg.scatola(Vector3(0, .1, -.02), .24, .2, .09, 0, Color.WHITE); sg.scatola(Vector3(0, .19, -.22), .24, .03, .34, 0, Color(.94, .94, .94))
	for k in 2: _mm(sg, posti[k], [Color("#d9a91f"), Color("#b5302a")][k], null)
	var gm = C.Arr.new(); gm.scatola(Vector3(0, .2, .02), .19, .12, .6, 0, Color.WHITE); for z: float in [-.23, .23]: gm.scatola(Vector3(z, .36, .1), .05, .17, .1, 0, Color(.94, .94, .94))  # maglia e braccia, del colore di ognuno
	var gc = C.Arr.new(); var pelle := Color("#d9a584"); gc.scatola(Vector3(0, .2, .3), .17, .22, .13, 0, Color("#333b4c")); gc.scatola(Vector3(0, .78, .03), .05, .05, .1, 0, pelle); _testa(gc, Vector3(0, .98, .03), .135, pelle, Color("#3a281c"))
	var m2 := [[], []]; for i in gente.size(): m2[i % 2].append(gente[i])
	var tinte := [Color("#f2b632"), Color("#e9e6df"), Color("#2c6fb5"), Color("#c0392b"), Color("#2f9e57"), Color("#3a4150"), Color("#d98aa6")]; var carni := [Color.WHITE, Color(1.1, 1.08, 1.05), Color(.8, .76, .72), Color(.94, .9, .86)]
	for k in 2: folla.append(_mm(gm, m2[k], Color.WHITE, func(_i: int) -> Color: return tinte[r.randi() % 7])); folla.append(_mm(gc, m2[k], Color.WHITE, func(_i: int) -> Color: return carni[r.randi() % 4]))
	_segni(); print("Palazzetto: %d triangoli, %d persone in tribuna" % [tri, gente.size()])
func _testa(a, c: Vector3, r: float, pelle: Color, capelli: Color) -> void:
	var P := func(i: int, k: float, y: float) -> Vector3: return c + Vector3(cos(i * TAU / 6) * k, y, sin(i * TAU / 6) * k) * r
	for i in 6:
		var n := Vector3(cos((i + .5) * TAU / 6), .2, sin((i + .5) * TAU / 6)).normalized(); var dav: bool = n.z > .4
		a.quad(P.call(i, .62, -1.1), P.call(i + 1, .62, -1.1), P.call(i + 1, 1.0, 0.0), P.call(i, 1.0, 0.0), n, pelle if n.z > -.6 else capelli)
		a.quad(P.call(i, 1.0, 0.0), P.call(i + 1, 1.0, 0.0), P.call(i + 1, .78, .8), P.call(i, .78, .8), n, pelle if dav else capelli); a.tri(P.call(i, .8, .78), P.call(i + 1, .8, .78), c + Vector3(0, 1.1 * r, 0), Vector3.UP, capelli)
func _mm(arr, T: Array, c: Color, tinta) -> MultiMeshInstance3D:
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr.arrays(), [], {}, Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = am; mm.instance_count = T.size()
	for i in T.size(): mm.set_instance_transform(i, T[i]); mm.set_instance_color(i, tinta.call(i) if tinta else c)
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = C.M.colore; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); tri += T.size() * arr.V.size() / 3; return mi
## canestro su carrello, bianco con l'imbottitura blu; w = verso dove guarda (1 = sud)
func _canestro(a, v, x: float, y: float, w: float) -> void:
	var b := Color("#eef0f2"); var blu := Color("#2456a8")
	a.scatola(p(x, y - w * .9, .12), .75, 1.1, .3, 0, b); a.scatola(p(x, y, .1), .3, .16, 2.3, 0, blu); a.scatola(p(x, y - w * .25, .4), .14, .12, 3.3, 0, b)
	for i in 6: a.scatola(p(x, y + w * (i * .33 - .1), 3.45 + i * .06), .1, .2, .16, 0, b)
	for s: float in [-.5, .5]: for i in 6: a.scatola(p(x + s, y - w * (1.7 - i * .34), .4 + i * .52), .035, .18, .52, 0, b)
	a.scatola(p(x, y + w * 1.95, 3.5), 1.1, .04, .08, 0, blu); a.scatola(p(x, y + w * 1.95, 4.75), 1.1, .04, .06, 0, b); for s: float in [-1.08, 1.08]: a.scatola(p(x + s, y + w * 1.95, 3.5), .03, .04, 1.3, 0, b)
	v.quad(p(x - 1.08, y + w * 1.95, 3.55), p(x + 1.08, y + w * 1.95, 3.55), p(x + 1.08, y + w * 1.95, 4.75), p(x - 1.08, y + w * 1.95, 4.75), Vector3.BACK, Color(.85, .93, .97, .3))
	for i in 10: var q := i * TAU / 10; a.scatola(p(x + cos(q) * .27, y + w * 2.35 + sin(q) * .27, 3.8), .09, .025, .04, q + PI / 2, Color("#d8552b"))

# ------------------------------------------------------------------ palla e segni
func _segni() -> void:
	palla = MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .24; s.height = .48; s.radial_segments = 14; s.rings = 7; palla.mesh = s; palla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var im := Image.create(32, 8, false, Image.FORMAT_RGB8)
	for x in 32: for y in 8: im.set_pixel(x, y, [Color("#f6c52c"), Color("#2b5fb4"), Color("#f4f1e6")][int((x + y * 2) / 5.0) % 3])
	var m := StandardMaterial3D.new(); m.albedo_texture = ImageTexture.create_from_image(im); m.roughness = .6; m.emission_enabled = true; m.emission = Color("#5a5030"); palla.material_override = m; add_child(palla)
	ombra = _disco(.2, 0.0, Color(0, 0, 0), .4); cerchio = _disco(1.0, .88, Color("#ffffff"), .95); anello = _disco(.62, .48, Color("#ffd21f"), .95)
	freccia = MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .2; c.bottom_radius = 0.0; c.height = .34; c.radial_segments = 4; freccia.mesh = c; freccia.material_override = _piatto(Color("#ffd21f")); add_child(freccia)
	for i in 4: scelte.append(_disco(.7, .5, Color("#fff4dc"), .9))
func _disco(r1: float, r0: float, c: Color, alfa: float) -> MeshInstance3D:
	var a = C.Arr.new(); for i in 32: var k := i * TAU / 32; var z := (i + 1) * TAU / 32; var u := Vector3(cos(k), 0, sin(k)); var w := Vector3(cos(z), 0, sin(z)); a.quad(u * r0, w * r0, w * r1, u * r1, Vector3.UP, Color.WHITE)
	var m := MeshInstance3D.new(); var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a.arrays(), [], {}, Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); m.mesh = am
	m.material_override = _piatto(c, alfa); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visible = false; add_child(m); return m
func _process(dt: float) -> void:
	if palla == null: return
	var K = G.pv; var b: Vector3 = G.pv_palla(); palla.position = campo(b); palla.rotate_x(dt * 7); palla.rotate_z(dt * 3); ombra.visible = true; ombra.position = campo(Vector3(b.x, b.y, .02)); ombra.scale = Vector3.ONE * clampf(1.5 - b.z * .12, .7, 1.5)
	var on: bool = K != null and K.schermo in ["", "foto"]; cerchio.visible = false; anello.visible = false; freccia.visible = false; for s in scelte: s.visible = false
	var voglio := 0.0
	if on:
		var m = K.m
		if m.attivo:
			var g = m.attivo; anello.visible = true; anello.position = campo(Vector3(g.x, g.y, .03)); freccia.visible = true; freccia.position = campo(Vector3(g.x, g.y, g.z + 2.55)) + Vector3(0, sin(m.t * 7) * .06, 0)
		var P: Dictionary = m.prossimo
		if m.fase == "gioco" and P.has("tc") and P.g.t == 0 and P.cosa in ["bagher", "appoggio", "attacco"]:  # dove cade, e si stringe fino al momento del tocco
			var q := maxf(0.0, P.tc - m.t); cerchio.visible = true; cerchio.position = campo(Vector3(P.p.x, P.p.y, .025)); cerchio.scale = Vector3.ONE * (.55 + minf(q, 1.6) * 1.05)
			(cerchio.material_override as StandardMaterial3D).albedo_color = Color("#4fe06a", .95) if q < .3 else Color(1, 1, 1, .9)
		if m.momento == "alza":
			var i := 0
			for k: String in ["sx", "ce", "dx", "se"]:
				var s: MeshInstance3D = scelte[i]; i += 1; var si: bool = (m.scelta if m.scelta != "" else "sx") == k
				if m.qual == 0 and k in ["ce", "se"]: continue
				var w: Vector2 = {sx = Vector2(.9, 10.2), ce = Vector2(4.5, 10.2), dx = Vector2(8.1, 10.2), se = Vector2(6.2, 12.6)}[k]; s.visible = true; s.position = campo(Vector3(w.x, w.y, .025)); s.scale = Vector3.ONE * (1.35 if si else .8)
				(s.material_override as StandardMaterial3D).albedo_color = Color("#ffd21f", 1.0) if si else Color("#fff4dc", .55)
		voglio = clampf((m.toc_scambio - 5) / 10.0, 0, 1) if m.fase == "gioco" else (1.0 if m.fase == "punto" else 0.0)
	_eccita += (voglio - _eccita) * (1 - exp(-3 * dt))
	for k in folla.size(): folla[k].visible = K != null; folla[k].position.y = absf(sin(G.time * 6.5 + (k >> 1) * 1.6)) * .16 * _eccita

# ------------------------------------------------------------------ personaggi e camera
## posa di un giocatore (chiamata da Citta3D._fissi)
static func posa(pers: Node3D, g, t: float) -> void:
	var u := clampf((t - g.at) / maxf(g.ad, .01), 0, 1)
	pers.pallavolo(g.anim if Vector2(g.vx, g.vy).length() < 2.6 or g.anim != "attesa" else "", u, t)
## di tre quarti da dietro il nostro campo, alta: tutto il campo, la rete e gli avversari sempre nello schermo. Si sposta poco, seguendo la palla
static var _v := Vector2.ZERO; static var _fit := {}; static var _seg := Vector2.ZERO
static func camera(c: Node3D, g: Node, cam: Camera3D, vs: Vector2, dt: float) -> void:
	var vert := vs.y > vs.x; var cm := func(v: Vector3) -> Vector3: return c._pp((g.PV_X + v.x) * 10, (g.PV_Y + v.y) * 10, v.z * ZK)
	var el := deg_to_rad(40.0 if vert else 33.0); var gi := deg_to_rad(7.0 if vert else 13.0); var dir := Vector3(sin(gi) * cos(el), sin(el), cos(gi) * cos(el)); cam.near = .5; cam.far = 140
	if _v != vs:  # una volta per schermo: la distanza più corta che tiene dentro campo, battitore e palla alta
		_v = vs; var pts: Array = [Vector3(-.6, -.4, 0), Vector3(9.6, -.4, 0), Vector3(-.9, 18.9, 0), Vector3(9.9, 18.9, 0), Vector3(0, 9, 4.6), Vector3(9, 9, 4.6)]
		var d := 30.0; var T: Vector3 = cm.call(Vector3(4.5, 9, 0)); var R := Rect2(.03, .17, .94, .60) if vert else Rect2(.10, .14, .74, .82)
		for giro in 40:
			cam.position = T + dir * d; cam.look_at(T, Vector3.UP); var a := Vector2(INF, INF); var b := -a
			for q in pts: var s: Vector2 = cam.unproject_position(cm.call(q)) / vs; a = a.min(s); b = b.max(s)
			var k := maxf((b.x - a.x) / R.size.x, (b.y - a.y) / R.size.y); var e := (a + b) / 2 - R.get_center(); var largo := 2 * d * tan(deg_to_rad(cam.fov) / 2) * (1.0 if vert else vs.x / vs.y)
			T += cam.basis.x * e.x * largo * .6 - cam.basis.y * e.y * largo * (vs.y / vs.x) * .6; d = clampf(d * lerpf(1.0, k, .6), 8, 70)
		_fit = {T = T, d = d}
	var b: Vector3 = g.pv_palla(); _seg = _seg.lerp(Vector2(clampf(b.x - 4.5, -5, 5) * .10, clampf(b.y - 9, -9, 9) * .035), 1 - exp(-1.8 * dt))
	var T2: Vector3 = _fit.T + Vector3(_seg.x, 0, _seg.y); cam.position = T2 + dir * _fit.d; cam.look_at(T2, Vector3.UP)
