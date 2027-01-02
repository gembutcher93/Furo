extends Node3D
## Un personaggio 3D (G0.10): corpi "Regular" dei Universal Base Characters di Quaternius (CC0) con vestiti, capelli e
## accessori fatti da tools/genera_vestiti.py (assets/personaggi/uomo.glb, donna.glb), animazioni delle Universal
## Animation Library 1 e 2 (assets/personaggi/animazioni.glb). Ricette e colori in data/personaggi.json, shader a
## tavolozza (shaders/personaggio.gdshader), contorno da fumetto. I pezzi si cambiano anche mentre si muove (imposta()).
## Logica, collisioni e fisica restano quelle del 2D: qui si guarda e basta.

const VEL_CAMMINA := 0.97  # m/s del ciclo Walk_Loop (root motion della versione _RM: 1,30 m in 1,33 s)
const VEL_CORSA := 5.36    # Jog_Fwd_Loop: 5 m in 0,93 s
const PASSO_M := 1.30      # 0.13.4: metri per ciclo delle due animazioni (misurati: tools/prova_passi.gd)
const CORSA_M := 5.6
const GESTI := ["parla", "braccia_conserte", "telefono", "seduto", "seduto_parla", "guida", "accovacciato", "ripara", "spinge", "balla", "no"]
const COLPI := ["jab", "diretto", "gancio"]
const COLPI_ARMA := ["fendente", "largo", "pesante"]  # 0.15.0: coltelli, catena, spranga e mazza
const DUR_ARMA := [.62, .55, .8]
const CICLI := ["fermo", "cammina", "corre", "sprint", "seduto", "seduto_parla", "spinge", "guida", "parla", "braccia_conserte", "telefono", "no", "balla", "porta", "accovacciato"]
static var _scene := {}
static var _anim: AnimationLibrary
static var DATI := {}
static var PEZZI := {}
static var _mat_contorno: ShaderMaterial
static var _tex := {}

var corpo := ""
var radice: Node3D
var at: AnimationTree
var mat: ShaderMaterial
var scala := 1.0
var _b := 0.0
var _terra := false
var _colpo := 0
var _t_colpo := -10.0
var _posa := ""
var con_contorno := true
var _mesh := {}  # nome del pezzo -> MeshInstance3D
var _forma: SkeletonModifier3D
const ALT_MODELLO := {uomo = 1.81, donna = 1.766}  # altezza dei corpi generati (pezzi.json)

static func dati() -> Dictionary:
	if DATI.is_empty(): DATI = JSON.parse_string(FileAccess.get_file_as_string("res://data/personaggi.json"))
	return DATI
static func pezzi_info() -> Dictionary:
	if PEZZI.is_empty(): PEZZI = JSON.parse_string(FileAccess.get_file_as_string("res://assets/personaggi/pezzi.json"))
	return PEZZI
static func contorno_mat() -> ShaderMaterial:
	if not _mat_contorno: _mat_contorno = ShaderMaterial.new(); _mat_contorno.shader = load("res://shaders/personaggio_contorno.gdshader")
	return _mat_contorno
static func _texture(p: String) -> Texture2D:
	if p == "": return null
	if not _tex.has(p): _tex[p] = load(p)
	return _tex[p]
## animazioni condivise da tutti: solo rotazioni (più la posizione del bacino), così vanno bene su uomo e donna
static func libreria() -> AnimationLibrary:
	if _anim: return _anim
	var sc: Node = load("res://assets/personaggi/animazioni.glb").instantiate()
	var ap: AnimationPlayer = sc.find_children("*", "AnimationPlayer", true, false)[0]
	_anim = AnimationLibrary.new()
	for n in ap.get_animation_list():
		var a: Animation = ap.get_animation(n).duplicate()
		for i in range(a.get_track_count() - 1, -1, -1):
			var t := a.track_get_type(i)
			if t == Animation.TYPE_SCALE_3D or (t == Animation.TYPE_POSITION_3D and String(a.track_get_path(i)).get_slice(":", 1) != "pelvis"): a.remove_track(i)
		a.loop_mode = Animation.LOOP_LINEAR if n in CICLI else Animation.LOOP_NONE
		_anim.add_animation(n, a)
	sc.free()
	return _anim
## nome del pezzo dal nome del nodo (v_maglietta -> maglietta, c_capelli_rasati -> capelli_rasati)
static func _pezzo(n: String) -> String:
	return n.substr(2) if n.length() > 2 and n[1] == "_" and n[0] in ["v", "a", "c"] else n

## G0.11: per ogni corpo, una volta sola: le mesh dei pezzi (nome -> Mesh), la skin e una scena leggera con il solo scheletro.
## Con l'unione dei pezzi non serve istanziare i 140 nodi del glb a ogni personaggio (era il picco di 120–150 ms).
static var _pezzi := {}
static var _skin := {}
static var _leggera := {}
static func prepara(c: String) -> void:
	if _leggera.has(c): return
	if not _scene.has(c): _scene[c] = load("res://assets/personaggi/%s.glb" % c)
	var t: Node = _scene[c].instantiate(); var pz := {}
	for mi: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
		pz[_pezzo(String(mi.name))] = mi.mesh
		for si in mi.mesh.get_surface_count(): _livelli(mi.mesh, si); _arrays(mi.mesh, si)
		if not _skin.has(c): _skin[c] = mi.skin
		mi.get_parent().remove_child(mi); mi.free()
	_pezzi[c] = pz
	for n in t.find_children("*", "", true, false): n.owner = t
	var ps := PackedScene.new(); ps.pack(t); _leggera[c] = ps; t.free()
## all'avvio (mentre si vedono menu e intro): corpi, animazioni e una mesh unita, così il primo personaggio non blocca
static var _avvio := -2  # compito del thread (-2 = mai partito); Main lo fa partire insieme alla mappa, Citta3D lo aspetta
static func avvia() -> int:
	if _avvio == -2: _avvio = WorkerThreadPool.add_task(prepara_tutto, true, "personaggi 3D")
	return _avvio
static func scalda_texture(R: Dictionary) -> void: _texture(R.get("stampa", "")); _texture(R.get("tatuaggi", ""))
static func prepara_tutto() -> void:
	libreria(); dati(); pezzi_info()
	for c in ["uomo", "donna"]: prepara(c)

## ricetta: {corpo, pezzi: [], colori: {posto: "#hex"}, stampa, tatuaggi}
func imposta(R: Dictionary) -> void:
	if R.corpo != corpo:
		if radice: radice.queue_free()
		unito = null; _forma = null; _mano = null; _arma = ""; _ik = null; _in_salto = false
		corpo = R.corpo
		prepara(corpo)
		radice = (_leggera[corpo] if UNISCI else _scene[corpo]).instantiate(); add_child(radice)
		mat = ShaderMaterial.new(); mat.shader = load("res://shaders/personaggio.gdshader")
		var Q := "res://assets/terzi/quaternius/universal_base_characters/"
		mat.set_shader_parameter("pelle", _texture(Q + "pelle_%s.png" % corpo))
		mat.set_shader_parameter("occhi", _texture(Q + "occhi.png"))
		mat.set_shader_parameter("capelli1", _texture(Q + "capelli_1.png")); mat.set_shader_parameter("capelli2", _texture(Q + "capelli_2.png"))
		_mesh.clear()
		for mi: MeshInstance3D in radice.find_children("*", "MeshInstance3D", true, false):
			_mesh[_pezzo(String(mi.name))] = mi; mi.material_override = mat
		_albero()
	for p in _mesh: _mesh[p].visible = false
	_unisci(visibili(R))
	var D := dati()
	var tav := PackedColorArray(); tav.resize(16)
	var posti: Array = D.posti
	var col: Dictionary = D.colori_base.duplicate(); col.merge(R.colori, true)
	if not R.colori.has("cuciture"): col.cuciture = "#" + Color(col.pantaloni).darkened(.25).to_html(false)
	for i in posti.size(): tav[i] = Color(col.get(posti[i], "#808080")).srgb_to_linear()
	mat.set_shader_parameter("tav", tav)
	mat.set_shader_parameter("reggiseno", Color(tav[posti.find("maglia1")], 1.0) if corpo == "donna" and "canotta" in R.pezzi else Color(0, 0, 0, 0))
	var st := _texture(R.get("stampa", "")); var ta := _texture(R.get("tatuaggi", ""))
	mat.set_shader_parameter("stampa", st); mat.set_shader_parameter("ha_stampa", 1.0 if st else 0.0)
	mat.set_shader_parameter("tatuaggi", ta); mat.set_shader_parameter("ha_tatuaggi", 1.0 if ta else 0.0)
	contorno(con_contorno)
	if R.has("posa"): posa(R.posa)
	# G0.11: altezza vera (metri; l'uomo del modello è alto 1,81 e vale scala 1 a 1,80) e corporatura
	radice.scale = Vector3.ONE * float(R.get("altezza", ALT_MODELLO[corpo])) / ALT_MODELLO[corpo] * (ALT_MODELLO.uomo / 1.8 if R.has("altezza") else 1.0)
	var f: String = R.get("forma", "normale")
	if f != "normale" or _forma:
		if not _forma:
			_forma = preload("res://scripts/Forma3D.gd").new(); radice.find_child("Skeleton3D", true, false).add_child(_forma)
		_forma.imposta(f)

## i pezzi che si vedono con questa ricetta (0.13.4: anche senza un personaggio, per preparare le unioni)
static func visibili(R: Dictionary) -> Array:
	var ins: Dictionary = dati().insieme; var corpo: String = R.corpo
	var accesi := {"occhi": true, "sopracciglia": true}
	for p in R.pezzi:
		accesi[p] = true
		for q in ins.get(p, []): accesi[q] = true
	var nasc := {}
	var N: Dictionary = pezzi_info()[corpo].nasconde
	for k in N:
		if accesi.has(_pezzo(k)):
			for q in N[k]: nasc[q] = true
	var out: Array = []
	for p in _pezzi[corpo]:
		if (not nasc.has(p)) if String(p).begins_with("pelle_") else accesi.has(p): out.append(p)
	return out

## G0.11: tutti i pezzi visibili (pelle, vestiti, capelli, accessori) uniti in una mesh sola con un materiale solo: una
## chiamata di disegno per personaggio (più il contorno e l'ombra) invece di una per pezzo (9 personaggi facevano 480 draw
## call nel bar Taras). Le mesh unite si tengono per combinazione di pezzi (i colori sono nel materiale), al massimo UNITE_MAX.
## G0.12: i livelli di dettaglio sono quelli di ogni pezzo (fatti all'importazione) messi insieme. Nella G0.11 si
## ricalcolavano sulla mesh unita e la semplificazione toglieva pezzi interi: prima le maniche, poi il busto (sul telefono
## l'anteprima della creazione prendeva un livello basso e le maniche sparivano). Per i lontani il primo livello sotto 1.500 triangoli.
const UNITE_MAX := 48
static var _unite := {}  # chiave -> [mesh coi livelli, mesh leggera]
static var _unite_ordine: Array = []
var unito: MeshInstance3D
static var UNISCI := true  # false: i pezzi separati come nella G0.10 (prove)
static func chiave_di(c: String, vis: Array) -> String:
	vis.sort(); return c + "|" + ",".join(vis)
static func pronta(R: Dictionary) -> bool: return _unite.has(chiave_di(R.corpo, visibili(R)))
static func lavori() -> int: return _lavori.size()
## 0.13.4: unisce i pezzi in un thread. Le quattro mesh si caricano una per fotogramma (pausa tra l'una e l'altra), tranne dietro il
## caricamento; quella intera (20 mila triangoli) solo per anteprima e vetrina
static var veloce := false
static func prepara_unione(c: String, vis: Array, intera := false, pezzi := []) -> String:
	var k := chiave_di(c, vis)
	if pezzi: _combinazioni[k] = [c, pezzi.duplicate()]
	var mm: Array = _unite.get(k, [])
	if (mm.is_empty() or (intera and mm[0] == null)) and not _lavori.has(k):
		# G0.12: l'unione si fa tutta in un thread (sul thread principale costava 9–38 ms); il personaggio compare appena è pronta
		var PZ: Dictionary = _pezzi[c]; var ms: Array = vis.map(func(p): return PZ[p]); var pausa := 0 if veloce else 20
		_lavori[k] = WorkerThreadPool.add_task(func() -> void:
			var t0 := Time.get_ticks_usec(); var ap := arrays_uniti(ms); var r := mesh_unite(ap[0], ap[1], intera, pausa)
			t_unione = (Time.get_ticks_usec() - t0) / 1000.0; _finito.call_deferred(k, r), veloce, "unione personaggio")
	return k
## la stessa persona coi pezzi di una combinazione già pronta (colori suoi): i passanti non fanno mai nascere mesh nuove in partita
static var _combinazioni := {}  # chiave -> [corpo, pezzi]
static func simile(R: Dictionary) -> Dictionary:
	if pronta(R): return R
	var best = null; var bn := -1
	for k in _combinazioni:
		if _combinazioni[k][0] != R.corpo or not _unite.has(k): continue
		var n := 0
		for p in _combinazioni[k][1]: if p in R.pezzi: n += 1
		if n > bn: bn = n; best = _combinazioni[k][1]
	if best != null: R.pezzi = best.duplicate()
	return R
func _unisci(vis: Array) -> void:
	if not UNISCI:
		for p in vis: _mesh[p].visible = true
		return
	_vis = vis; _chiave = prepara_unione(corpo, vis, dettaglio >= 1.0)
	var mm: Array = _unite.get(_chiave, [])
	if not unito:
		unito = MeshInstance3D.new(); unito.name = "unito"; radice.find_child("Skeleton3D", true, false).add_child(unito)
		unito.skeleton = NodePath(".."); unito.skin = _skin[corpo]; unito.material_override = mat
		unito.lod_bias = dettaglio if LOD_PROVA < 0 else LOD_PROVA
	unito.mesh = null if mm.is_empty() else _quale(mm)
var _chiave := ""
var _vis: Array = []
## 0.13.3: in gioco un personaggio è alto 100-200 pixel: 18-21 mila triangoli (più contorno e ombra) erano quasi tutto il disegno del bar.
## Anteprima e vetrina: intera; giocatore: primo livello (circa 9.000); gli altri: il secondo (circa 5.000); lontani: sotto LONTANO_TRI
var principale := false
func _quale(mm: Array) -> Mesh:
	return (mm[0] if mm[0] else mm[3]) if dettaglio >= 1.0 else (mm[1] if _lontano or _dentro else mm[3 if principale else 2])
## G0.12: in gioco il livello di dettaglio scende prima (nel bar Taras 9 personaggi facevano 167 mila triangoli); 1 = come Godot
## (anteprima della creazione e vetrina)
var dettaglio := 0.4
static var LOD_PROVA := -1.0  # G0.13: DebugShot --lod=x (livelli bassi anche a camera vicina, per le prove)
const LONTANO_TRI := 3000  # G0.12: sotto, maniche e pancia si bucano
static var _lavori := {}  # chiave -> lavoro nel WorkerThreadPool
## nel thread principale, a lavoro finito: la mesh coi livelli va a chi ha quella combinazione
static func _finito(k: String, r: Array) -> void:
	if _lavori.has(k): WorkerThreadPool.wait_for_task_completion(_lavori[k]); _lavori.erase(k)
	if not _unite.has(k): _unite_ordine.append(k)
	_unite[k] = r
	if _unite_ordine.size() > UNITE_MAX: _unite.erase(_unite_ordine.pop_front())
	for p in _vivi:
		if is_instance_valid(p) and p._chiave == k and p.unito:
			p.unito.mesh = p._quale(r)
			if p.dettaglio >= 1.0 and r[0] == null: p._unisci(p._vis)
static var _vivi: Array = []  # personaggi esistenti (per _finito)
func _enter_tree() -> void: if not _vivi.has(self): _vivi.append(self)
func _exit_tree() -> void: _vivi.erase(self)
## prima di uscire: i lavori a metà devono finire (uscendo con un lavoro in corso Godot si chiudeva male)
static func aspetta_lavori() -> void:
	for k in _lavori: WorkerThreadPool.wait_for_task_completion(_lavori[k])
	_lavori.clear()
## [mesh coi livelli di dettaglio, mesh leggera per i lontani] (nel thread)
static func mesh_unite(arr: Array, parti: Array, intera := true, pausa := 0) -> Array:
	var lv := _livelli_uniti(parti)  # [[bordo, indici]...] dal livello 1 in giù
	var m: ArrayMesh = null
	if intera:
		var lods := {}
		for l in lv: lods[l[0]] = l[1]
		m = ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], lods)
	var lo: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for l in lv:
		lo = l[1]
		if lo.size() / 3 <= LONTANO_TRI: break
	var out := [m]
	for ix in [lo, lv[mini(1, lv.size() - 1)][1] if lv.size() else lo, lv[0][1] if lv.size() else lo]:
		var ml := ArrayMesh.new(); var co := _compatta(arr, ix)
		if pausa: OS.delay_msec(pausa)
		ml.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, co); out.append(ml)
	return out
## 0.13.3: solo i vertici usati da questi indici: la GPU muove con lo scheletro tutti i vertici della mesh, anche quelli non disegnati
static func _compatta(arr: Array, ix: PackedInt32Array) -> Array:
	var nv: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var nuovo := PackedInt32Array(); nuovo.resize(nv); nuovo.fill(-1)
	var usati := PackedInt32Array(); var I := PackedInt32Array(); I.resize(ix.size())
	for k in ix.size():
		var v := ix[k]
		if nuovo[v] < 0: nuovo[v] = usati.size(); usati.append(v)
		I[k] = nuovo[v]
	var out := []; out.resize(Mesh.ARRAY_MAX); out[Mesh.ARRAY_INDEX] = I
	for f in Mesh.ARRAY_MAX:
		if f == Mesh.ARRAY_INDEX or arr[f] == null: continue
		var s = arr[f]; var per: int = s.size() / nv; var o = s.duplicate(); o.resize(usati.size() * per)
		var j := 0
		for v in usati:
			for c in per: o[j] = s[v * per + c]; j += 1
		out[f] = o
	return out
static var t_unione := 0.0  # ms dell'ultima unione, nel thread (per le misure)
static func arrays_uniti(meshes: Array) -> Array:
	var V := PackedVector3Array(); var N := PackedVector3Array(); var T := PackedFloat32Array(); var C := PackedColorArray(); var U := PackedVector2Array()
	var B := PackedInt32Array(); var W := PackedFloat32Array(); var I := PackedInt32Array()
	var parti: Array = []  # [scarto, indici, livelli del pezzo]
	for me: Mesh in meshes:
		for si in me.get_surface_count():
			var a := _arrays(me, si); var o := V.size(); var n: int = a[Mesh.ARRAY_VERTEX].size()
			V.append_array(a[Mesh.ARRAY_VERTEX]); N.append_array(a[Mesh.ARRAY_NORMAL])
			if a[Mesh.ARRAY_TANGENT] != null: T.append_array(a[Mesh.ARRAY_TANGENT])
			else:
				var t := PackedFloat32Array(); t.resize(n * 4); T.append_array(t)
			if a[Mesh.ARRAY_COLOR] != null: C.append_array(a[Mesh.ARRAY_COLOR])
			else:
				var c := PackedColorArray(); c.resize(n); C.append_array(c)
			if a[Mesh.ARRAY_TEX_UV] != null: U.append_array(a[Mesh.ARRAY_TEX_UV])
			else:
				var u := PackedVector2Array(); u.resize(n); U.append_array(u)
			B.append_array(a[Mesh.ARRAY_BONES]); W.append_array(a[Mesh.ARRAY_WEIGHTS])
			var idx: PackedInt32Array = (a[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate()
			if o: for k in idx.size(): idx[k] += o
			I.append_array(idx); parti.append([o, idx, _livelli(me, si)])
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V; arr[Mesh.ARRAY_NORMAL] = N; arr[Mesh.ARRAY_TANGENT] = T; arr[Mesh.ARRAY_COLOR] = C; arr[Mesh.ARRAY_TEX_UV] = U
	arr[Mesh.ARRAY_BONES] = B; arr[Mesh.ARRAY_WEIGHTS] = W; arr[Mesh.ARRAY_INDEX] = I
	return [arr, parti]
## livello i della mesh unita = per ogni pezzo il suo livello i (o l'ultimo che ha)
static func _livelli_uniti(parti: Array) -> Array:
	var LV: Array = []
	var nl := 0
	for q in parti: nl = maxi(nl, (q[2] as Array).size())
	for i in nl:
		var ix := PackedInt32Array(); var bordo := 0.0
		for q in parti:
			var L: Array = q[2]
			if L.is_empty(): ix.append_array(q[1]); continue
			var l: Array = L[mini(i, L.size() - 1)]
			bordo = maxf(bordo, l[0])  # anche chi è già all'ultimo livello: così il bordo cresce sempre col livello
			var o: int = q[0]; var d: PackedInt32Array = (l[1] as PackedInt32Array).duplicate()
			if o: for k in d.size(): d[k] += o
			ix.append_array(d)
		LV.append([bordo + i * 1e-6, ix])
	return LV
## livelli di dettaglio di un pezzo, fatti all'importazione: [[bordo, indici]...] (letti una volta)
static var _liv_pezzi := {}
static func _livelli(me: Mesh, si: int) -> Array:
	var k := me.get_instance_id() * 8 + si
	if not _liv_pezzi.has(k):
		var s: Dictionary = RenderingServer.mesh_get_surface(me.get_rid(), si); var o: Array = []
		var u16: bool = int(s.get("vertex_count", 0)) <= 65535
		for l in s.get("lods", []):
			var b: PackedByteArray = l.index_data
			var ix := b.to_int32_array() if not u16 else PackedInt32Array()
			if u16:
				ix.resize(b.size() / 2)
				for j in ix.size(): ix[j] = b.decode_u16(j * 2)
			o.append([float(l.edge_length), ix])
		_liv_pezzi[k] = o
	return _liv_pezzi[k]
## gli array di un pezzo si leggono una volta sola (poi restano in memoria)
static var _arr_pezzi := {}
static func _arrays(me: Mesh, si: int) -> Array:
	var k := me.get_instance_id() * 8 + si
	if not _arr_pezzi.has(k): _arr_pezzi[k] = me.surface_get_arrays(si)
	return (_arr_pezzi[k] as Array).duplicate()

func contorno(on: bool) -> void:
	con_contorno = on
	if mat: mat.next_pass = contorno_mat() if on else null

func _an(n: String) -> AnimationNodeAnimation:
	var a := AnimationNodeAnimation.new(); a.animation = n; return a

func _albero() -> void:
	if _bt == null: _bt = _fai_albero()
	at = AnimationTree.new(); radice.add_child(at)
	at.add_animation_library("", libreria())
	at.root_node = NodePath(".."); at.tree_root = _bt; at.active = true
	at.set("parameters/stato/transition_request", "piedi")
	at.set("parameters/posa/transition_request", "loco"); at.set("parameters/aria/transition_request", "terra")
static var _bt: AnimationNodeBlendTree  # 0.13.3: uno per tutti (i parametri stanno in ogni AnimationTree)
func _fai_albero() -> AnimationNodeBlendTree:
	var bt := AnimationNodeBlendTree.new()
	var bs := AnimationNodeBlendSpace1D.new(); bs.sync = true; bs.min_space = 0; bs.max_space = 2
	# 0.13.4: passo e corsa durano tutti e due 1 s di ciclo, così nel misto i piedi battono insieme (prima 1,33 e 0,93 s: pattinavano)
	var ca := _an("cammina"); var co := _an("corre")
	for n: AnimationNodeAnimation in [ca, co]: n.use_custom_timeline = true; n.stretch_time_scale = true; n.timeline_length = 1.0; n.loop_mode = Animation.LOOP_LINEAR
	bs.add_blend_point(_an("fermo"), 0, -1, "fermo"); bs.add_blend_point(ca, 1, -1, "cammina"); bs.add_blend_point(co, 2, -1, "corre")  # senza nome Godot stampa un avviso (30 ms l'uno)
	bt.add_node("loco", bs); bt.add_node("ts", AnimationNodeTimeScale.new()); bt.connect_node("ts", 0, "loco")
	# posa: in piedi che si muove, oppure un gesto fermo (personaggi fissi)
	var po := AnimationNodeTransition.new(); po.xfade_time = .35; po.add_input("loco")
	for g in GESTI: po.add_input(g)
	bt.add_node("posa", po); bt.connect_node("posa", 0, "ts")
	for i in GESTI.size(): bt.add_node("g_" + GESTI[i], _an(GESTI[i])); bt.connect_node("posa", i + 1, "g_" + GESTI[i])
	var tr := AnimationNodeTransition.new(); tr.add_input("piedi"); tr.add_input("terra"); tr.add_input("lettino"); tr.xfade_time = .3
	bt.add_node("stato", tr); bt.add_node("terra", _an("morte")); bt.connect_node("stato", 0, "posa"); bt.connect_node("stato", 1, "terra")
	# G0.13: sdraiato sul lettino (clienti dello studio, letti dell'ospedale): il primo fotogramma di "rialzati", fermo
	bt.add_node("lettino_ts", AnimationNodeTimeScale.new()); bt.add_node("lettino_a", _an("rialzati"))
	bt.connect_node("lettino_ts", 0, "lettino_a"); bt.connect_node("stato", 2, "lettino_ts")
	# quale gesto lo sceglie un parametro di ognuno (AnimationNodeTransition): l'albero è di tutti e non si cambia
	for o in [["colpito", "stato", ["colpito", "colpito_testa"]], ["pugno", "colpito", COLPI + COLPI_ARMA], ["azione", "pugno", ["tocca", "prende", "si", "beve", "rialzati", "siede", "si_alza", "atterra"]]]:
		var os := AnimationNodeOneShot.new(); os.fadein_time = .08; os.fadeout_time = .2
		bt.add_node(o[0], os); bt.connect_node(o[0], 0, o[1])
		var sc := AnimationNodeTransition.new(); for g in o[2]: sc.add_input(g)
		bt.add_node(o[0] + "_a", sc); bt.connect_node(o[0], 1, o[0] + "_a")
		for i in o[2].size(): bt.add_node(o[0] + "_" + o[2][i], _an(o[2][i])); bt.connect_node(o[0] + "_a", i, o[0] + "_" + o[2][i])
	for i in COLPI_ARMA.size():
		var na: AnimationNodeAnimation = bt.get_node("pugno_" + COLPI_ARMA[i]); na.use_custom_timeline = true; na.stretch_time_scale = true; na.timeline_length = DUR_ARMA[i]
	# 0.15.0: mira, sparo e ricarica solo dalla vita in su, sopra a tutto il resto (le gambe continuano a camminare)
	var mi := AnimationNodeBlend2.new(); _busto(mi); bt.add_node("mira", mi); bt.add_node("mira_a", _an("mira"))
	bt.disconnect_node("azione", 0); bt.connect_node("mira", 0, "pugno"); bt.connect_node("mira", 1, "mira_a")
	var sp := AnimationNodeOneShot.new(); sp.fadein_time = .03; sp.fadeout_time = .15; _busto(sp); bt.add_node("sparo", sp); bt.connect_node("sparo", 0, "mira")
	var sq := AnimationNodeTransition.new(); sq.add_input("spara"); sq.add_input("ricarica"); bt.add_node("sparo_a", sq); bt.connect_node("sparo", 1, "sparo_a")
	for i in 2: bt.add_node("sparo_" + str(i), _an(["spara", "ricarica"][i])); bt.connect_node("sparo_a", i, "sparo_" + str(i))
	bt.connect_node("azione", 0, "sparo")
	# 0.13.4: il salto sta sopra a tutto; il tempo dell'animazione lo dà il salto stesso (salta())
	var sa := AnimationNodeTransition.new(); sa.xfade_time = .06
	for i in SALTI.size(): sa.add_input(SALTI[i]); bt.add_node("salto_" + SALTI[i], _an(SALTI[i]))
	bt.add_node("salto_a", sa)
	for i in SALTI.size(): bt.connect_node("salto_a", i, "salto_" + SALTI[i])
	bt.add_node("salto_t", AnimationNodeTimeSeek.new()); bt.connect_node("salto_t", 0, "salto_a")
	var ar := AnimationNodeTransition.new(); ar.xfade_time = .1; ar.add_input("terra"); ar.add_input("aria")
	bt.add_node("aria", ar); bt.connect_node("aria", 0, "azione"); bt.connect_node("aria", 1, "salto_t")
	bt.connect_node("output", 0, "aria")
	return bt

static func _busto(n: AnimationNode) -> void:
	n.filter_enabled = true; var a := libreria().get_animation("mira")
	for i in a.get_track_count():
		var o := String(a.track_get_path(i)).get_slice(":", 1)
		if not (o in ["root", "pelvis"] or o.begins_with("thigh") or o.begins_with("calf") or o.begins_with("foot") or o.begins_with("ball")): n.set_filter_path(a.track_get_path(i), true)
var _mira := 0.0
var _arma := ""
var _mano: BoneAttachment3D
## 0.15.0: quale arma tiene in mano ("" = niente); il modello lo dà Armi3D
func arma(k: String, modello: Mesh, m: Material) -> void:
	if k == _arma and (k == "" or is_instance_valid(_mano)): return
	_arma = k
	if not radice: return
	if not is_instance_valid(_mano):
		_mano = BoneAttachment3D.new(); radice.find_child("Skeleton3D", true, false).add_child(_mano); _mano.bone_name = "hand_r"
		var mi := MeshInstance3D.new(); mi.name = "arma"; _mano.add_child(mi)
	var q: MeshInstance3D = _mano.get_node("arma"); q.mesh = modello; q.material_override = m; q.visible = k != ""
## punta l'arma (on) o la abbassa, piano
func mira(on: bool, dt: float) -> void:
	if not at or (not on and _mira == 0.0): return
	_mira = move_toward(_mira, 1.0 if on else 0.0, dt * 9); at.set("parameters/mira/blend_amount", _mira)
func sparo(ricarica := false) -> void:
	if not at: return
	at.set("parameters/sparo_a/transition_request", "ricarica" if ricarica else "spara"); at.set("parameters/sparo/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
func colpo_arma(n: String) -> void:
	if not at: return
	at.set("parameters/pugno_a/transition_request", n); at.set("parameters/pugno/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

static var PIEGA := [0.0, .85, .25]  # radianti: salta, scavalca, arrampica
const SALTI := ["stacco", "arrampica"]
var _in_salto := false
var _att := false  # sta finendo l'atterraggio da fermo: se riparte si interrompe
var _ik: TwoBoneIK3D
var _mani: Array = []
## 0.13.4: S = salto in corso (gp_salto) o null; bordo = punto del mondo dove si appoggiano le mani, lato = verso destra (unitario)
func salta(S, bordo := Vector3.ZERO, lato := Vector3.ZERO) -> void:
	if not at: return
	if S == null:
		if not _in_salto: return
		_in_salto = false; at.set("parameters/aria/transition_request", "terra")
		if _ik: _ik.active = false
		radice.rotation.x = 0.0
		if _b < .3: azione("atterra"); _att = true
		return
	var u: float = S.get("u", 0.0); var k: int = S.k
	if not _in_salto:
		_in_salto = true; at.set("parameters/aria/transition_request", "aria"); at.set("parameters/salto_a/transition_request", SALTI[mini(k, 1)])
		if k and _ik == null: _fai_ik()
		if _ik: _ik.active = k > 0
	# la salita di ClimbUp_1m dura 0,667 s
	at.set("parameters/salto_t/seek_request", u * S.dur if k == 0 else .66 * (smoothstep(.02, .85, u) if k == 1 else clampf((u - .18) / .56, 0, 1)))
	if k == 0: return
	# il busto si butta in avanti finché le mani sono sul bordo: i personaggi sono alti 3,2 m (scala 1,8) e da dritti a un muretto non ci arrivano
	# (sotto i 90 cm si passa di slancio, senza mani)
	var mani: bool = S.h > .85
	radice.rotation.x = PIEGA[k] * smoothstep(0.0, .14, u) * (1 - smoothstep(.3, .7, u)) if mani else 0.0
	var a := .14 if k == 1 else .16; var b := .25 if k == 1 else .3  # poi il corpo è già sopra e le mani lasciano
	_ik.influence = 0.0 if not mani else smoothstep(a - .08, a, u) * (1 - smoothstep(b, b + .1, u))
	for i in 2: (_mani[i] as Node3D).global_position = bordo + lato * (.2 if i else -.2) * scala
## 0.16.0: mani in alto ("Fuori!" nel torneo), con le stesse ossa del bordo
var _su := false
func mani_su(on: bool) -> void:
	if on == _su or not at: return
	_su = on
	if on and _ik == null: _fai_ik()
	_ik.active = on; _ik.influence = 1.0
	if on: for i in 2: (_mani[i] as Node3D).global_position = global_transform * Vector3(-.34 if i else .34, 2.0, .05)
## 0.17.0: gesti della pallavolo sullo stesso scheletro: le mani vanno dove servono (x in fuori, y su, z avanti, in metri del modello), il busto
## si piega. u = 0..1 dentro il gesto; "" = niente, torna a correre o a stare fermo
const PV_MANI := {attesa = [Vector3(.30, 1.02, .42), .28], bagher = [Vector3(.05, .92, .62), .42], fermo = [Vector3(.30, .98, .12), 0.0], giu = [Vector3(.24, .80, .12), .30], muro = [Vector3(.20, 2.35, .24), .02], esulta = [Vector3(.42, 2.2, .05), -.06], tuffo = [Vector3(.14, 2.25, .18), 1.32]}
var _pvm := [Vector3.ZERO, Vector3.ZERO]; var _pvi := 0.0; var _pvb := 0.0
func pallavolo(k: String, u: float, t: float) -> void:
	if k == "" and _pvi == 0.0 or not at: return
	if _ik == null: _fai_ik()
	var D := Vector3.ZERO; var S := Vector3.ZERO; var busto := 0.0  # mano destra (x = verso l'esterno), sinistra
	match k:
		"palleggio": D = Vector3(.15, lerpf(1.78, 2.15, smoothstep(.3, .65, u)), .28); S = D
		"schiaccia", "servizio_salto", "servizio":
			var a := smoothstep(0.0, .3, u) * (1 - smoothstep(.42, .55, u)); var c := smoothstep(.42, .55, u) * (1 - smoothstep(.62, .85, u))
			D = Vector3(.34, 1.9, -.38) * a + Vector3(.12, 2.3, .42) * c + Vector3(.05, .95, .5) * (1 - a - c); S = Vector3(.16, 2.1, .36).lerp(Vector3(.34, 1.0, .1), smoothstep(.35, .6, u)); busto = lerpf(-.22, .34, smoothstep(.35, .62, u))
		"bagher": D = PV_MANI.bagher[0] + Vector3(0, .34, .05) * smoothstep(.4, .75, u); S = D; busto = .42 - .2 * smoothstep(.4, .8, u)
		"": D = _pvm[1]; S = _pvm[0]
		_: D = PV_MANI[k][0]; S = D; busto = PV_MANI[k][1]
	if k == "esulta": D.y += sin(t * 11) * .12; S.y -= sin(t * 11) * .12
	if k == "tuffo": busto *= smoothstep(0, .22, u) * (1 - smoothstep(.75, 1.0, u))
	var dt := minf(get_process_delta_time(), .05); var e := 1 - exp(-(26.0 if k in ["schiaccia", "servizio", "servizio_salto", "muro"] else 15.0) * dt)
	_pvm[1] = (_pvm[1] as Vector3).lerp(D, e) if _pvi > 0 else D; _pvm[0] = (_pvm[0] as Vector3).lerp(S, e) if _pvi > 0 else S
	_pvi = move_toward(_pvi, 0.0 if k == "" else 1.0, dt * 8); _pvb = lerpf(_pvb, busto, e); radice.rotation.x = _pvb; radice.position.y = .22 * _pvb if k == "tuffo" else 0.0
	_ik.active = _pvi > 0; _ik.influence = _pvi; if _pvi == 0: radice.rotation.x = 0.0; radice.position.y = 0.0; return
	for i in 2: var m: Vector3 = _pvm[i]; (_mani[i] as Node3D).global_position = radice.global_transform * Vector3(-m.x if i else m.x, m.y, m.z)
func _fai_ik() -> void:
	var sk: Skeleton3D = radice.find_child("Skeleton3D", true, false)
	_ik = TwoBoneIK3D.new(); sk.add_child(_ik); _ik.set_setting_count(2); _mani.clear()
	for i in 2:
		var l := "_r" if i else "_l"; var m := Node3D.new(); m.top_level = true; _ik.add_child(m); _mani.append(m)
		var g := Node3D.new(); g.position = Vector3(-.7 if i else .7, 1.0, -.6); _ik.add_child(g)  # gomiti in fuori e indietro
		_ik.set_root_bone_name(i, "upperarm" + l); _ik.set_middle_bone_name(i, "lowerarm" + l); _ik.set_end_bone_name(i, "hand" + l)
		_ik.set_target_node(i, _ik.get_path_to(m)); _ik.set_pole_node(i, _ik.get_path_to(g))

## v in m al secondo (già divisa per la scala del personaggio fuori); chiamare ogni fotogramma
func muovi(v: float, dt := .0167) -> void:
	if not at: return
	var vv := v / (scala * radice.scale.y)  # 0.13.4: chi è più basso fa passi più corti
	if vv > .15 and _posa != "": posa("")
	if _att and vv > .4: _att = false; at.set("parameters/azione/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	var voluto := 0.0
	if vv > .15: voluto = clampf(vv / VEL_CAMMINA, .35, 1.0) if vv < VEL_CAMMINA * 1.8 else clampf(1 + (vv - VEL_CAMMINA * 1.8) / (VEL_CORSA - VEL_CAMMINA * 1.8), 1, 2)
	_b = lerpf(_b, voluto, 1 - exp(-17 * dt))
	at.set("parameters/loco/blend_position", _b)
	# velocità dei piedi = velocità vera: il ciclo misto corre a una velocità di riferimento tra passo e corsa
	# 0.13.4: metri per ciclo (il ciclo dura 1 s): passo 1,30, corsa 5,0; sotto il passo il misto col fermo accorcia il passo
	var rif := lerpf(PASSO_M, CORSA_M, _b - 1) if _b > 1 else PASSO_M * maxf(_b, .35)
	at.set("parameters/ts/scale", clampf(vv / rif, .3, 2.6) if vv > .15 else 1.0)

## gesto fermo ("" = torna a camminare)
func posa(g: String) -> void:
	if not at or g == _posa: return
	_posa = g; at.set("parameters/posa/transition_request", "loco" if g == "" else g)
func a_terra(on: bool) -> void:
	if on == _terra or not at: return
	_terra = on; at.set("parameters/stato/transition_request", "terra" if on else "piedi")
	if not on: azione("rialzati")
## G0.13: sdraiato a pancia in su sul lettino, braccia lungo i fianchi (non la posa della caduta, che ha le braccia sopra la testa)
var _letto := false
func sdraiato(on: bool) -> void:
	if on == _letto or not at: return
	_letto = on; _terra = false
	at.set("parameters/lettino_ts/scale", 0.0)
	at.set("parameters/stato/transition_request", "lettino" if on else "piedi")
## pugni in combinazione: jab, diretto, gancio se arrivano entro 0,9 s l'uno dall'altro
func pugno() -> void:
	if not at: return
	var t := Time.get_ticks_msec() / 1000.0
	_colpo = (_colpo + 1) % COLPI.size() if t - _t_colpo < .9 else 0
	_t_colpo = t
	at.set("parameters/pugno_a/transition_request", COLPI[_colpo])
	at.set("parameters/pugno/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
func colpito() -> void:
	if not at: return
	at.set("parameters/colpito_a/transition_request", "colpito" if randf() < .5 else "colpito_testa")
	at.set("parameters/colpito/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
## gesto una volta: tocca, prende, si, beve, rialzati, siede, si_alza
func azione(n: String) -> void:
	if not at: return
	at.set("parameters/azione_a/transition_request", n)
	at.set("parameters/azione/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
## nel pacchetto non c'è salire in auto: allunga la mano alla portiera (la dissolvenza la fa Citta3D)
func auto(_sali: bool) -> void:
	azione("tocca")
## lontano: niente contorno, animazione aggiornata meno spesso, dettaglio basso (LOD dell'importazione con lod_bias
## 0,1 e via i pezzi più piccoli di un pixel): misurati 5,3 mila triangoli vicino e 2,3 mila lontano (sotto non scende:
## i bordi tra i pezzi di pelle bloccano la semplificazione)
const PICCOLI := ["occhi", "sopracciglia", "dilatatori", "cargo_tasche", "divisa_distintivo", "occhiali_sole_lenti", "occhiali_goccia_lenti"]
var _lontano := false
## 0.13.3: contorno e ombra solo per chi sta vicino al giocatore
var _vicino := true
func vicino(on: bool) -> void:
	if on == _vicino: return
	_vicino = on
	if unito: unito.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on and not _dentro else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mat: mat.next_pass = null if _lontano or not on or not con_contorno else contorno_mat()
## 0.13.4: negli interni livello leggero e una macchia scura sotto i piedi al posto dell'ombra vera (il bar Taras: 46 mila triangoli e 101 mila di ombre)
var _dentro := false
var _macchia: MeshInstance3D
static var _macchia_m: Array = []
func dentro(on: bool) -> void:
	if on == _dentro: return
	_dentro = on
	if on and not _macchia:
		if _macchia_m.is_empty():
			var g := Gradient.new(); g.colors = PackedColorArray([Color(0, 0, 0, .45), Color(0, 0, 0, 0)])
			var tx := GradientTexture2D.new(); tx.gradient = g; tx.fill = GradientTexture2D.FILL_RADIAL; tx.fill_from = Vector2(.5, .5); tx.fill_to = Vector2(1, .5); tx.width = 64; tx.height = 64
			var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture = tx
			var q := PlaneMesh.new(); q.size = Vector2(.95, .95); q.material = m; _macchia_m = [q]
		_macchia = MeshInstance3D.new(); _macchia.mesh = _macchia_m[0]; _macchia.position.y = .03; _macchia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_macchia)
	if _macchia: _macchia.visible = on
	if unito:
		if _unite.has(_chiave): unito.mesh = _quale(_unite[_chiave])
		unito.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _vicino and not on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func lontano(on: bool) -> void:
	if not at or on == _lontano: return
	_lontano = on
	if unito and _unite.has(_chiave): unito.mesh = _quale(_unite[_chiave])
	if mat: mat.next_pass = null if on or not _vicino or not con_contorno else contorno_mat()
	at.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if on else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
var _acc := 0.0
func avanza_lontano(dt: float) -> void:
	_acc += dt
	if _acc > .1 and at: at.advance(_acc); _acc = 0.0

# ------------------------------------------------------------------ ricette
static func ricetta(nome: String) -> Dictionary:
	var R: Dictionary = (dati().personaggi[nome] as Dictionary).duplicate(true)
	var a = altezza_vera(nome)
	if a: R.altezza = a
	return R
## G0.11: altezza dei personaggi fissi dai ritratti della web (campo "altezza", metri)
static var _alt := {}
static func altezza_vera(nome: String):
	if _alt.is_empty(): _alt = JSON.parse_string(FileAccess.get_file_as_string("res://data/ritratti.json")).personaggi
	var d = _alt.get("gem" if nome == "gembutcher" else nome)
	return float(d.altezza) if d is Dictionary and d.get("altezza") else null
static func gembutcher() -> Dictionary: return ricetta("gembutcher")
static func _scegli(r: RandomNumberGenerator, L: Array) -> String:
	var tot := 0.0
	for x in L: tot += float(x[1])
	var v := r.randf() * tot
	for x in L:
		v -= float(x[1])
		if v <= 0: return x[0]
	return L[-1][0]
## ricetta a caso (passanti, e il tasto di debug che cambia GemButcher): gente di paese, giovani e anziani
static func casuale(seme: int, donna = null) -> Dictionary:
	var r := RandomNumberGenerator.new(); r.seed = seme
	var C: Dictionary = dati().casuale
	var d: bool = (r.randf() < .45) if donna == null else donna
	var anziano := r.randf() < .3
	var S: Dictionary = C[("donna" if d else "uomo") + ("_anziano" if anziano else "")]
	var pz := []
	for k in ["capelli", "barba", "sopra", "sotto", "cappello", "occhiali", "scarpe"]: pz.append(_scegli(r, S.get(k, C[k])))
	if not anziano and r.randf() < .05: pz.append("dilatatori")
	pz.append("calzini_alti" if pz.has("cargo") and r.randf() < .4 else "calzini")
	var pk := func(k: String) -> String: return C.colori[k][r.randi() % C.colori[k].size()]
	var col := {pelle = pk.call("pelle"), capelli = pk.call("capelli_anziani" if anziano else "capelli"), maglia1 = pk.call("vestiti"), maglia2 = pk.call("vestiti"),
		pantaloni = pk.call("pantaloni"), scarpe = pk.call("scarpe"), suola = "#e9e4d8" if r.randf() < .6 else "#2a2a2a",
		calzini = "#f2f2ee" if r.randf() < .6 else "#222222", cappello = pk.call("cappelli" if anziano else "vestiti")}
	return {corpo = "donna" if d else "uomo", pezzi = pz.filter(func(p): return p != ""), colori = col}
## G0.11: il personaggio creato dal giocatore. Tutto deciso dalle scelte (niente a caso); L.h come nel 2D (1 = 1,72 m)
const CR_SOPRA := {maglietta = "maglietta", canotta = "canotta", felpa = "felpa", giubbotto = "giacca", cappotto = "giacca", camicia = "camicia", maglia = "maglia_calcio"}
static func chiave_look(L: Dictionary) -> int:  # senza "_k" (cache dello sprite 2D, cambia da sola)
	var c := L.duplicate(); c.erase("_k"); return c.hash()
static func da_creatore(L: Dictionary, skins: Array, capelli: Array, vestiti: Array, pantaloni: Array) -> Dictionary:
	var M: Dictionary = dati().da_look
	var d: bool = L.get("sex", "m") == "f"
	var pz := []
	var hs: String = L.get("hs", "")
	if hs == "": hs = ["rasato", "corti", "lunghiLisci", "cresta", "coda", "pelato", "undercut", "tirati", "sfumati", "ricci", "afro", "chignon", "raccolti", "lunghiMossi", "caschetto", "dreadlock"][clampi(int(L.get("style", 1)), 0, 15)]
	if M.capelli.get(hs, "") != "": pz.append(M.capelli[hs])
	if not d and L.get("beard"): pz.append({corta = "barba_corta", curata = "pizzetto", baffi = "baffi"}.get(str(L.beard), "barba_corta"))
	if L.get("glasses"): pz.append("occhiali_sole" if str(L.glasses) == "sole" else "occhiali_vista")
	if L.get("cap") is String and M.cappello.has(L.cap): pz.append(M.cappello[L.cap])
	pz.append(CR_SOPRA.get(L.get("top", "maglietta"), "maglietta"))
	pz.append("gonna" if L.get("bottom") is String and L.bottom == "gonna" else str(L.get("sotto3d", "jeans")))
	pz.append(str(L.get("shoes", "scarpe_ginnastica"))); pz.append("calzini")
	if L.get("plugs"): pz.append("dilatatori")
	var pick := func(a: Array, k: String, hex: String, def: int) -> String: return L[hex] if L.get(hex) is String else a[clampi(int(L.get(k, def)), 0, a.size() - 1)]
	var col := {pelle = pick.call(skins, "skin", "skinHex", 1), capelli = pick.call(capelli, "hair", "hairHex", 1), maglia1 = pick.call(vestiti, "shirt", "shirtHex", 0),
		maglia2 = pick.call(vestiti, "shirt", "shirtHex", 0), pantaloni = pick.call(pantaloni, "pants", "pantsHex", 0), cappello = pick.call(vestiti, "capc", "capHex", 0),
		scarpe = "#1b1b1b" if L.get("shoes", "") != "scarpe_ginnastica" else "#f0eee8", suola = "#e9e4d8", calzini = "#f2f2ee"}
	var R := {corpo = "donna" if d else "uomo", pezzi = pz, colori = col, altezza = 1.72 * float(L.get("h", 1.0)), forma = str(L.get("build", "normale"))}
	if L.get("tat") is String and L.tat != "": R.tatuaggi = "res://assets/personaggi/tatuaggi_%s_%s.png" % [L.tat, R.corpo]
	return R
## dall'aspetto 2D del pedone (people.js): stessi colori e, dove si può, stessi pezzi; il resto a caso col suo seme
static func da_look(L: Dictionary, seme: int, skins: Array) -> Dictionary:
	var R := casuale(seme, L.get("sex", "m") == "f")
	var M: Dictionary = dati().da_look
	var pz: Array = R.pezzi
	var sost := func(pref: Array, nuovo: String) -> void:
		for i in range(pz.size() - 1, -1, -1):
			for p in pref:
				if String(pz[i]).begins_with(p): pz.remove_at(i); break
		if nuovo != "": pz.append(nuovo)
	if L.get("hs") and M.capelli.has(L.hs): sost.call(["capelli_"], M.capelli[L.hs])
	if L.get("top") and M.sopra.has(L.top): sost.call(M.tutti_sopra, M.sopra[L.top])
	if L.get("cap") is String and M.cappello.has(L.cap): sost.call(["cappello_", "coppola"], M.cappello[L.cap])
	elif L.get("cap"): sost.call(["cappello_", "coppola"], "cappello_visiera")
	if L.get("glasses"): sost.call(["occhiali_"], "occhiali_sole" if str(L.glasses) == "sole" else "occhiali_vista")
	if L.get("beard") and L.get("sex", "m") != "f": sost.call(["barba_", "baffi", "basettoni", "pizzetto"], "barba_corta")
	if L.get("plugs") and not pz.has("dilatatori"): pz.append("dilatatori")
	var c: Dictionary = R.colori
	if L.get("skinHex"): c.pelle = L.skinHex
	elif L.has("skin") and skins.size(): c.pelle = skins[clampi(int(L.skin), 0, skins.size() - 1)]
	for k in [["hairHex", "capelli"], ["shirtHex", "maglia1"], ["pantsHex", "pantaloni"], ["capHex", "cappello"]]:
		if L.get(k[0]) is String: c[k[1]] = L[k[0]]
	if L.get("h"): R.altezza = 1.72 * float(L.h)  # come il 2D (G0.11): anziani più bassi ecc.
	return R
