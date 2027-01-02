extends Node3D
## 0.15.0, armi in 3D: modelli in mano (fatti di pochi pezzi), linea di mira, lampo, fumo, scia e segni dove il colpo arriva.
## Nodo figlio di Citta3D. Chi spara sta in gy_armi: qui si guarda G.spari e G.mira e si disegna.
var C: Node3D
var _mesh := {}
var _linea: MeshInstance3D
var _punta: MeshInstance3D
var _vivi: Array = []  # [nodo, nato, dura, cosa]
var _m_luce: StandardMaterial3D
var _segni: Array = []
const SEGNI_MAX := 24

func _mat(c: Color, somma := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if somma: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m
func _mi(mesh: Mesh, m: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = mesh; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); return n
func _init(c: Node3D) -> void: C = c
func _ready() -> void:
	var b := BoxMesh.new(); b.size = Vector3(.07, .07, 1); _linea = _mi(b, _mat(Color(1, .35, .22, .6))); _linea.visible = false
	var d := CylinderMesh.new(); d.top_radius = 1; d.bottom_radius = 1; d.height = .03; d.radial_segments = 20; d.rings = 0; _punta = _mi(d, _mat(Color(1, .35, .22, .4))); _punta.visible = false
	_m_luce = _mat(Color(1, .86, .5, .95), true)

## punto del mondo: x, y in px del gioco, z in m assoluti (nei locali dal pavimento)
func punto(x: float, y: float, z: float) -> Vector3:
	return Vector3(x / G.PXM, C.Y_INT + z, y / G.PXM) if C.in_int else Vector3(x / G.PXM - C.O.x, z - C.q0, y / G.PXM - C.O.y)

## l'asse della mano destra: +Y lungo le dita (canna), +Z verso il pollice (lama). Misure vere in metri
func modello(k: String) -> Mesh:
	if k == "": return null
	if _mesh.has(k): return _mesh[k]
	var a = C.Arr.new()
	var P := func(x: float, y: float, z: float, lx: float, ly: float, lz: float, col: String, giu := 0.0) -> void:  # scatola: centro, misure, inclinazione attorno a x
		var s = C.Arr.new(); s.scatola(Vector3(0, -lz / 2, 0), lx / 2, ly / 2, lz, 0, Color(col), .0)
		a.metti(s, Transform3D(Basis(Vector3.RIGHT, PI / 2 + giu), Vector3(x, y, z)))
	match k:
		"leppa", "resolza":
			var l := .26 if k == "leppa" else .19  # un po' più lunghe del vero: da quassù si devono vedere
			P.call(0, .09, 0, .025, .03, .12, "#cdb88c" if k == "leppa" else "#5b4634"); P.call(0, .09, .06 + l / 2, .012, .036, l, "#dfe3e8"); P.call(0, .083, .06 + l + .015, .012, .018, .03, "#dfe3e8")
		"revolver":
			P.call(0, .085, -.01, .03, .045, .11, "#6b4326", .25); P.call(0, .12, .055, .036, .06, .045, "#7c838c"); P.call(0, .225, .065, .02, .17, .022, "#9aa0a8"); P.call(0, .3, .08, .006, .012, .012, "#4b5057"); P.call(0, .075, .07, .012, .02, .03, "#4b5057")
		"doppietta":
			P.call(0, -.1, -.01, .038, .3, .075, "#6b4326", .22); P.call(0, .07, .03, .042, .13, .06, "#7c838c"); P.call(.012, .47, .045, .021, .72, .022, "#4a5058"); P.call(-.012, .47, .045, .021, .72, .022, "#4a5058"); P.call(0, .27, .02, .046, .26, .035, "#7d5230")
		"catena":
			for i in 11: P.call(0 if i % 2 else .004, .09 + sin(i * .5) * .025, .05 + i * .062, .034 if i % 2 else .012, .012 if i % 2 else .034, .06, "#b5bbc3" if i % 2 else "#8b929b")
			P.call(0, .09, -.02, .04, .045, .09, "#8b929b")
		"spranga": P.call(0, .09, .33, .028, .028, .86, "#8b929b"); P.call(0, .115, .76, .026, .07, .022, "#8b929b", .5)
		"mazza": P.call(0, .09, .08, .034, .034, .36, "#2f2a26"); P.call(0, .09, .36, .05, .05, .3, "#c79a5b"); P.call(0, .09, .6, .068, .068, .28, "#c79a5b")
		# 0.16.0, torneo: giocattoli colorati, più grossi del vero
		"g_pistola": P.call(0, .085, -.01, .04, .05, .12, "#ff8a1f", .25); P.call(0, .2, .065, .05, .26, .055, "#f4f1e6"); P.call(0, .16, .125, .07, .09, .07, "#ff3d7f"); P.call(0, .345, .065, .06, .03, .065, "#ff8a1f")
		"g_mitra": P.call(0, .085, -.01, .04, .05, .12, "#ff8a1f", .25); P.call(0, .22, .065, .055, .46, .06, "#f4f1e6"); P.call(0, .24, -.03, .045, .07, .17, "#2fb7ff"); P.call(0, .47, .065, .065, .05, .07, "#ff8a1f")
		"g_rosa": P.call(0, -.1, -.01, .045, .3, .08, "#ff8a1f", .22); P.call(0, .28, .05, .07, .55, .075, "#f4f1e6"); P.call(0, .3, -.005, .06, .2, .05, "#4fe06a"); P.call(0, .58, .05, .12, .08, .12, "#ff8a1f")
		"g_preciso": P.call(0, -.1, -.01, .045, .3, .08, "#ff8a1f", .22); P.call(0, .4, .05, .04, .85, .045, "#f4f1e6"); P.call(0, .2, .12, .05, .22, .05, "#a96bff"); P.call(0, .84, .05, .06, .05, .065, "#ff8a1f")
		"g_gavettoni": P.call(0, .085, -.02, .05, .06, .12, "#ff8a1f", .25); P.call(0, .25, .07, .13, .46, .13, "#f4f1e6"); P.call(0, .5, .07, .16, .07, .16, "#2fb7ff")
	_mesh[k] = C._am(a); return _mesh[k]

## ogni fotogramma, per chi può avere un'arma (classe E): modello in mano, posa di mira, ricarica
func tieni(p: Node3D, o, dt: float, st: Dictionary) -> void:
	var W: Dictionary = G.WEAPONS[o.weapon]; p.arma(W.k, modello(W.k), C.M.colore)
	if not W.has("fuoco"): p.mira(false, dt); return
	p.mira(o.x_.get("mira", false) or G.time - o.x_.get("sparato", -9.0) < 1.1, dt)
	var ric: float = o.x_.get("ric", 0.0)
	if ric > st.get("ric", 0.0) + .01: p.sparo(true)
	st.ric = ric
## il colpo: pugni, lama, botta pesante o sparo
func colpo(p: Node3D, o) -> void:
	var W: Dictionary = G.WEAPONS[o.weapon]
	if W.has("fuoco"): o.x_.sparato = G.time; p.sparo()
	elif W.k == "": p.pugno()
	else: p.colpo_arma({catena = "largo", spranga = "pesante", mazza = "pesante"}.get(W.k, "fendente"))

func _process(_dt: float) -> void:
	if not C.attiva: _linea.visible = false; _punta.visible = false; return
	var m = G.mira; var on: bool = m != null and not m.annulla and G.fuoco(G.player)
	_linea.visible = on; _punta.visible = on
	if on:
		var M: Dictionary = G.mira_punto(); var v := Vector2.from_angle(m.a) * 9
		var a := punto(G.player.x + v.x - v.y * .35, G.player.y + v.y + v.x * .35, G.piedi(G.player) + 2.3); var b := punto(M.x, M.y, M.z + (.6 if M.preso else .0)); var l := a.distance_to(b)
		if l > .3: _linea.look_at_from_position((a + b) / 2, b + Vector3(0, .0001, 0)); _linea.scale = Vector3(1, 1, l)
		_punta.position = b; _punta.scale = Vector3(1, 1, 1) * clampf(M.r / G.PXM, .18, 3.0); _punta.scale.y = 1
		(_punta.material_override as StandardMaterial3D).albedo_color = Color(1, .8, .2, .75) if M.preso else Color(1, .35, .22, .4)
	while G.spari.size(): _spara(G.spari.pop_front())
	for i in range(_vivi.size() - 1, -1, -1):
		var q: Array = _vivi[i]; var u: float = (G.time - q[1]) / q[2]; var n: MeshInstance3D = q[0]
		if u >= 1 or u < 0: n.queue_free(); _vivi.remove_at(i); continue
		if q[3] == "fumo": n.scale = Vector3.ONE * lerpf(.5, 1.9, u); n.position.y += _dt * .7; n.transparency = lerpf(.45, 1.0, u)
		else: n.transparency = u
func _vivo(mesh: Mesh, m: Material, pos: Vector3, dura: float, cosa: String) -> MeshInstance3D:
	var n := _mi(mesh, m); n.position = pos; _vivi.append([n, G.time, dura, cosa]); return n
func _spara(s: Dictionary) -> void:
	if G.time - s.t > .5: return
	if s.k.begins_with("g_"): _vernice(s); return
	var d := Vector2.from_angle(s.a); var forte: bool = s.k == "doppietta"; var av := 22.0 if forte else 15.0; var canna := punto(s.x + d.x * av - d.y * 3.2, s.y + d.y * av + d.x * 3.2, s.z + 1.0)  # +1,1: i personaggi sono alti 3,2 m
	var f := SphereMesh.new(); f.radius = .38 if forte else .26; f.height = f.radius * 2; f.radial_segments = 8; f.rings = 4
	_vivo(f, _m_luce, canna, .09, "lampo").scale = Vector3(1, .8, 1)
	var fu := SphereMesh.new(); fu.radius = .35; fu.height = .7; fu.radial_segments = 8; fu.rings = 4
	for i in 3 if forte else 2: _vivo(fu, _mat(Color(.86, .85, .82, .5)), canna + Vector3(d.x, 0, d.y) * i * .35, .7 + i * .2, "fumo")
	for p in s.punti:
		var b := punto(p.x, p.y, p.z); var l := canna.distance_to(b)
		if l > 1:
			var sc := BoxMesh.new(); sc.size = Vector3(.035, .035, l); var n := _vivo(sc, _m_luce, (canna + b) / 2, .07, "scia"); n.look_at_from_position((canna + b) / 2, b + Vector3(0, .0001, 0))
		if p.cosa == "": continue
		_vivo(fu, _mat(Color(.72, .66, .58, .55) if p.cosa in ["muro", "terra", "auto", "tronco"] else Color(.9, .88, .84, .4)), b, .45, "fumo").scale = Vector3.ONE * .5  # polvere: niente sangue
		if p.cosa in ["muro", "terra", "auto", "tronco"]:
			var q := SphereMesh.new(); q.radius = .07; q.height = .14; q.radial_segments = 6; q.rings = 3
			var sg := _mi(q, _mat(Color(.1, .09, .08, .85))); sg.position = b; _segni.append(sg)
			if _segni.size() > SEGNI_MAX: (_segni.pop_front() as Node).queue_free()

## 0.16.0, torneo: palline di vernice del colore di chi spara. Niente lampo e niente fumo; dove arrivano resta la macchia
func _vernice(s: Dictionary) -> void:
	if G.torneo == null: return
	var col := Color(s.chi.x_.g.col); var d := Vector2.from_angle(s.a); var canna := punto(s.x + d.x * 15 - d.y * 3.2, s.y + d.y * 15 + d.x * 3.2, s.z + 1.0); var T = C.torneo3d
	for p in s.punti:
		var b := punto(p.x, p.y, p.z); var l := canna.distance_to(b)
		if l > 1:
			var n := _vivo(T.palla(.13, 6), T.mat(col), (canna + b) / 2, .09, "scia"); n.look_at_from_position((canna + b) / 2, b + Vector3(0, .0001, 0)); n.scale = Vector3(1, 1, l * 3.4)
		if p.cosa in ["muro", "terra", "auto", "tronco"]: T.macchia(b, col, .22 if s.k != "g_rosa" else .15, p.cosa == "terra")
