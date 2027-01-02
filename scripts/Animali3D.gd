extends Node3D
## 0.15.0: animali in 3D (data/animali.bin, fatto da tools/animali.py): niente scheletri, una fila di pose già pronte che scorre.
## Disegna G.animals e G.cani vicino al giocatore; il 2D a terra col 3D acceso non si disegna più.
const SCALA := 1.8             # come le persone
const PIU := {hare = 1.35, partridge = 1.5, cow = .95, dog = 1.05}  # le bestie piccole un po' più grandi, se no da quassù non si vedono
const MAX := 20
const LONTANO := 62.0          # m dal giocatore
const TAV := {
	cow = ["#f1ede4", "#2a2422", "#d9a79a"], sheep = ["#e9e4d6", "#2a2522"], boar = ["#4a3626", "#2a1f18", "#2f2219", "#8a6a58", "#efe6d2"],
	dog = ["#ece5d6", "#7a4526", "#241d19"], hare = ["#9a7650", "#efe6d2", "#2a211a"], partridge = ["#8f6f4f", "#c98a55", "#8d8f93", "#c0392b", "#e9dcc2", "#6e5238"]}
const CICLO := {cow = 2.6, sheep = 1.3, boar = 1.5, dog = 1.35, hare = 1.5, partridge = 1.0}  # m veri per ciclo di corsa (al passo la metà)
var C: Node3D
var _testa := {}
var _dati: PackedByteArray
var _base := 0
var _mesh := {}
var _nodi := {}  # animale -> {n, a, giu, x, y, u}
var n_vivi := 0

func _init(c: Node3D) -> void:
	C = c; _dati = FileAccess.get_file_as_bytes("res://data/animali.bin").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	if _dati.size() < 8: push_error("animali.bin non valido"); return
	var n := _dati.decode_u32(0); _testa = JSON.parse_string(_dati.slice(4, 4 + n).get_string_from_utf8()); _base = 4 + n
func alto(t: String) -> float: return _testa[t].alto * SCALA * PIU.get(t, 1.0)
## una posa: facce piatte coi colori della tavolozza (circa 1 ms la prima volta, poi resta)
func posa(t: String, p: String, i: int, tinta := "") -> Mesh:
	var H: Dictionary = _testa[t]; var k: int = int(H.pose[p][0]) + i % int(H.pose[p][1]); var ch := "%s%d%s" % [t, k, tinta]
	if _mesh.has(ch): return _mesh[ch]
	var nt := int(H.t); var nv := int(H.v); var o := _base + int(H.da); var oc := o + nt * 6; var ov := oc + nt + nt % 2 + k * nv * 6
	var col: Array = TAV[t].map(func(c: String) -> Color: return Color(c)); if tinta != "": col[0] = Color(tinta)
	var V := PackedVector3Array(); var N := PackedVector3Array(); var K := PackedColorArray(); V.resize(nt * 3); N.resize(nt * 3); K.resize(nt * 3); var cu := PackedFloat32Array(); cu.resize(nt * 3)
	var P := PackedVector3Array(); P.resize(nv)
	for j in nv: P[j] = Vector3(_dati.decode_s16(ov + j * 6), _dati.decode_s16(ov + j * 6 + 2), _dati.decode_s16(ov + j * 6 + 4)) / 5000.0
	for j in nt:
		var a := P[_dati.decode_u16(o + j * 6)]; var b := P[_dati.decode_u16(o + j * 6 + 2)]; var c := P[_dati.decode_u16(o + j * 6 + 4)]; var n := (b - a).cross(c - a).normalized(); var q := j * 3
		V[q] = a; V[q + 1] = c; V[q + 2] = b; var cc: Color = col[_dati[oc + j]]
		for w in 3: N[q + w] = n; K[q + w] = cc
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_COLOR] = K; A[Mesh.ARRAY_CUSTOM0] = cu
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); _mesh[ch] = m; return m
## tutte le pose di questi animali, una per fotogramma (dietro lo schermo nero della battuta): true quando sono pronte
func prepara(tipi: Array) -> bool:
	for t: String in tipi:
		for p: String in _testa[t].pose:
			for i in int(_testa[t].pose[p][1]): if not _mesh.has("%s%d" % [t, int(_testa[t].pose[p][0]) + i]): posa(t, p, i); return false
	return true

func _process(dt: float) -> void:
	if not C.attiva or C.in_int:
		if _nodi.size(): for o in _nodi.keys(): _via(o)
		return
	var t0 := Time.get_ticks_usec(); var p := Vector2(G.player.x, G.player.y); var L: Array = []
	for o in G.animals + G.cani:
		var d := p.distance_squared_to(Vector2(o.x, o.y)); if d < (LONTANO * G.PXM) ** 2: L.append([d, o])
	L.sort_custom(func(a, b) -> bool: return a[0] < b[0]); var tieni := {}; var nuovi := 0
	for q in L.slice(0, MAX):
		var o = q[1]; tieni[o] = true
		if not _nodi.has(o):
			if nuovi >= 2: continue
			nuovi += 1; var mi := MeshInstance3D.new(); mi.material_override = C.M.colore; add_child(mi); _nodi[o] = {n = mi, giu = 0.0, x = o.x, y = o.y, u = randf(), v = 0.0, a = o.a}
		_muovi(o, _nodi[o], dt, q[0] < 90000.0)
	for o in _nodi.keys(): if not tieni.has(o): _via(o)
	n_vivi = _nodi.size(); G.pp["animali3d"] = G.pp.get("animali3d", 0) + Time.get_ticks_usec() - t0
func _via(o) -> void: (_nodi[o].n as Node).queue_free(); _nodi.erase(o)
func _muovi(o, S: Dictionary, dt: float, ombra: bool) -> void:
	var t: String = o.type; var n: MeshInstance3D = S.n; var k: float = SCALA * PIU.get(t, 1.0) * float(o.x_.get("gr", 1.0)); var morto: bool = o.state == "dead"
	var v := Vector2(o.x - S.x, o.y - S.y).length() / G.PXM / maxf(dt, .001); S.x = o.x; S.y = o.y; S.v = lerpf(S.v, minf(v, 30.0), 1 - exp(-10 * dt))
	var vola: bool = t == "partridge" and o.z > .05; var nome := "fermo"; var i := 0
	if morto: pass
	elif vola: nome = "corsa"; S.u = fposmod(S.u + dt * 5.5, 1.0); i = int(S.u * 6)
	elif S.v > .25:
		nome = "corsa" if S.v > (3.2 if t != "partridge" else 99.0) else "passo"; S.u = fposmod(S.u + dt * clampf(S.v / (CICLO[t] * k * (1.0 if nome == "corsa" else .5)), .5, 4.5), 1.0); i = int(S.u * 6)
	elif o.x_.get("punta", false) or (not o.moving and fmod(G.time * .13 + o.seed, 1.0) > .45): nome = "giu"  # bruca, annusa; il cane che punta
	n.mesh = posa(t, nome, i, o.color if o.color != "" and t == "cow" else "")
	S.giu = move_toward(S.giu, 1.0 if morto else 0.0, dt * 3.5); S.a = lerp_angle(S.a, o.a, 1 - exp(-12 * dt))
	var g: float = S.giu * S.giu; var pos: Vector3 = C._pp(o.x, o.y, o.z); var b := Basis(Vector3.UP, -S.a)
	if not vola and not morto:  # segue la pendenza del terreno
		var d := Vector2.from_angle(S.a) * 8; b = b * Basis(Vector3.BACK, clampf(atan((G.quota(o.x + d.x, o.y + d.y) - G.quota(o.x - d.x, o.y - d.y)) / 1.6), -.6, .6))
	n.transform = Transform3D(b * Basis(Vector3.RIGHT, g * 1.45) * Basis.from_scale(Vector3.ONE * k), pos + Vector3(0, g * float(_testa[t].largo) * k * .8, 0))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
