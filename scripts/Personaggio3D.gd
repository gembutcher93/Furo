extends Node3D
## Un personaggio 3D a pezzi (G0.9): corpo e pezzi da assets/personaggi/<corpo>.glb (tools/genera_personaggi.py),
## ricetta e colori da data/personaggi.json, shader a tavolozza (shaders/personaggio.gdshader), contorno da fumetto,
## AnimationTree con passaggi morbidi: fermo/cammina/corre (velocità dei piedi uguale a quella vera), pugno, colpito,
## a terra, sali/scendi dall'auto. Logica, collisioni e fisica restano quelle del 2D: qui si guarda e basta.

const VEL_CAMMINA := 1.37  # m al secondo a velocità normale dell'animazione (passo misurato sul ciclo di 1 s)
const VEL_CORSA := 3.3     # ciclo di 0,67 s
static var _scene := {}
static var DATI := {}
static var _mat_contorno: ShaderMaterial
static var _tex := {}

var corpo := ""
var radice: Node3D
var at: AnimationTree
var mat: ShaderMaterial
var scala := 1.0
var _b := 0.0
var _terra := false
var con_contorno := true

static func dati() -> Dictionary:
	if DATI.is_empty(): DATI = JSON.parse_string(FileAccess.get_file_as_string("res://data/personaggi.json"))
	return DATI
static func contorno_mat() -> ShaderMaterial:
	if not _mat_contorno: _mat_contorno = ShaderMaterial.new(); _mat_contorno.shader = load("res://shaders/personaggio_contorno.gdshader")
	return _mat_contorno
static func _texture(p: String) -> Texture2D:
	if p == "": return null
	if not _tex.has(p): _tex[p] = load(p)
	return _tex[p]

## ricetta: {corpo, pezzi: [], colori: {posto: "#hex"}, stampa, tatuaggi}
func imposta(R: Dictionary) -> void:
	if R.corpo != corpo:
		if radice: radice.queue_free()
		corpo = R.corpo
		if not _scene.has(corpo): _scene[corpo] = load("res://assets/personaggi/%s.glb" % corpo)
		radice = _scene[corpo].instantiate(); add_child(radice)
		mat = ShaderMaterial.new(); mat.shader = load("res://shaders/personaggio.gdshader")
		_albero()
	var accesi := {}
	for p in R.pezzi: accesi[p] = true
	for mi: MeshInstance3D in radice.find_children("*", "MeshInstance3D", true, false):
		mi.visible = accesi.has(String(mi.name)); mi.material_override = mat
	var tav := PackedColorArray(); tav.resize(16)
	var posti: Array = dati().posti
	for i in posti.size(): tav[i] = Color(R.colori.get(posti[i], "#808080")).srgb_to_linear()
	if not R.colori.has("barba"): tav[13] = tav[1]
	if not R.colori.has("occhi"): tav[9] = Color("#15110f").srgb_to_linear()
	if not R.colori.has("labbra"): tav[10] = Color(R.colori.get("pelle", "#c89070")).darkened(.25).srgb_to_linear()
	mat.set_shader_parameter("tav", tav)
	var st := _texture(R.get("stampa", "")); var ta := _texture(R.get("tatuaggi", ""))
	mat.set_shader_parameter("stampa", st); mat.set_shader_parameter("ha_stampa", 1.0 if st else 0.0)
	mat.set_shader_parameter("tatuaggi", ta); mat.set_shader_parameter("ha_tatuaggi", 1.0 if ta else 0.0)
	contorno(con_contorno)

func contorno(on: bool) -> void:
	con_contorno = on
	if mat: mat.next_pass = contorno_mat() if on else null

func _albero() -> void:
	var ap: AnimationPlayer = radice.find_children("*", "AnimationPlayer", true, false)[0]
	for n in ["idle", "cammina", "corre", "a_terra"]: ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	var an := func(n: String) -> AnimationNodeAnimation: var a := AnimationNodeAnimation.new(); a.animation = n; return a
	var bt := AnimationNodeBlendTree.new()
	var bs := AnimationNodeBlendSpace1D.new(); bs.sync = true; bs.min_space = 0; bs.max_space = 2
	bs.add_blend_point(an.call("idle"), 0, -1, "idle"); bs.add_blend_point(an.call("cammina"), 1, -1, "cammina"); bs.add_blend_point(an.call("corre"), 2, -1, "corre")
	bt.add_node("loco", bs); bt.add_node("ts", AnimationNodeTimeScale.new()); bt.connect_node("ts", 0, "loco")
	var tr := AnimationNodeTransition.new(); tr.add_input("piedi"); tr.add_input("terra"); tr.xfade_time = .3
	bt.add_node("stato", tr); bt.add_node("terra", an.call("a_terra")); bt.connect_node("stato", 0, "ts"); bt.connect_node("stato", 1, "terra")
	for o in [["colpito", "stato"], ["pugno", "colpito"], ["auto", "pugno"]]:
		var os := AnimationNodeOneShot.new(); os.fadein_time = .08; os.fadeout_time = .15
		bt.add_node(o[0], os); bt.connect_node(o[0], 0, o[1])
		bt.add_node(o[0] + "_a", an.call({colpito = "colpito", pugno = "pugno", auto = "sali_auto"}[o[0]])); bt.connect_node(o[0], 1, o[0] + "_a")
	bt.connect_node("output", 0, "auto")
	at = AnimationTree.new(); radice.add_child(at)
	at.add_animation_library("", ap.get_animation_library(""))
	at.root_node = NodePath(".."); at.tree_root = bt; at.active = true
	at.set("parameters/stato/transition_request", "piedi")
	ap.active = false

## v in m al secondo (già divisa per la scala del personaggio fuori); chiamare ogni fotogramma
func muovi(v: float) -> void:
	if not at: return
	var vv := v / scala
	var voluto := 0.0
	if vv > .15: voluto = clampf(vv / VEL_CAMMINA, .35, 1.0) if vv < VEL_CAMMINA * 1.7 else clampf(1 + (vv - VEL_CAMMINA * 1.7) / (VEL_CORSA - VEL_CAMMINA * 1.7 + .01), 1, 2)
	_b = lerpf(_b, voluto, .25)
	at.set("parameters/loco/blend_position", _b)
	var rif := lerpf(VEL_CAMMINA, VEL_CORSA, clampf(_b - 1, 0, 1))
	at.set("parameters/ts/scale", clampf(vv / rif, .6, 2.6) if vv > .15 else 1.0)

func a_terra(on: bool) -> void:
	if on == _terra or not at: return
	_terra = on; at.set("parameters/stato/transition_request", "terra" if on else "piedi")
func pugno() -> void:
	if at: at.set("parameters/pugno/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
func colpito() -> void:
	if at: at.set("parameters/colpito/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
func auto(sali: bool) -> void:
	if not at: return
	(at.tree_root as AnimationNodeBlendTree).get_node("auto_a").animation = "sali_auto" if sali else "scendi_auto"
	at.set("parameters/auto/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
## lontano: niente contorno e animazione aggiornata meno spesso (LOD)
func lontano(on: bool) -> void:
	if not at: return
	if mat: mat.next_pass = null if on or not con_contorno else contorno_mat()
	at.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if on else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
var _acc := 0.0
func avanza_lontano(dt: float) -> void:
	_acc += dt
	if _acc > .1 and at: at.advance(_acc); _acc = 0.0

# ------------------------------------------------------------------ ricette
static func gembutcher() -> Dictionary: return (dati().gembutcher as Dictionary).duplicate(true)
static func _scegli(r: RandomNumberGenerator, L: Array) -> String:
	var tot := 0.0
	for x in L: tot += float(x[1])
	var v := r.randf() * tot
	for x in L:
		v -= float(x[1])
		if v <= 0: return x[0]
	return L[-1][0]
## ricetta a caso (passanti, e il tasto di debug che cambia GemButcher)
static func casuale(seme: int, donna = null) -> Dictionary:
	var r := RandomNumberGenerator.new(); r.seed = seme
	var C: Dictionary = dati().casuale
	var d: bool = (r.randf() < .45) if donna == null else donna
	var S: Dictionary = C["donna" if d else "uomo"]
	var pz := ["corpo"]
	for k in ["capelli", "barba", "sopra", "sotto"]: pz.append(_scegli(r, S[k]))
	pz.append(_scegli(r, C.cappello)); pz.append(_scegli(r, C.occhiali)); pz.append(_scegli(r, C.scarpe_pezzo))
	if r.randf() < .06: pz.append("dilatatori")
	if (pz.has("cargo") or pz.has("gonna")) and r.randf() < .3: pz.append("calzini_alti")
	var pk := func(k: String) -> String: return C[k][r.randi() % C[k].size()]
	var col := {pelle = pk.call("pelle"), capelli = pk.call("capelli"), maglia1 = pk.call("vestiti"), maglia2 = pk.call("vestiti"), pantaloni = pk.call("pantaloni"),
		scarpe = pk.call("scarpe"), suola = "#e9e4d8" if r.randf() < .6 else "#2a2a2a", accessori = "#151515", calzini = "#f2f2ee" if r.randf() < .7 else "#222", cappello = pk.call("vestiti")}
	return {corpo = "donna" if d else "uomo", pezzi = pz.filter(func(p): return p != ""), colori = col}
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
	if L.get("top") and M.sopra.has(L.top): sost.call(["maglietta", "maglia_calcio", "felpa", "camicia", "giubbotto", "canotta"], M.sopra[L.top])
	if L.get("cap") is String and M.cappello.has(L.cap): sost.call(["cappello_"], M.cappello[L.cap])
	elif L.get("cap"): sost.call(["cappello_"], "cappello_visiera")
	if L.get("glasses"): sost.call(["occhiali_"], "occhiali_sole" if str(L.glasses) == "sole" else "occhiali_vista")
	if L.get("beard") and L.get("sex", "m") != "f": sost.call(["barba_"], "barba_lunga" if str(L.beard) == "lunga" else "barba_corta")
	if L.get("plugs") and not pz.has("dilatatori"): pz.append("dilatatori")
	var c: Dictionary = R.colori
	if L.get("skinHex"): c.pelle = L.skinHex
	elif L.has("skin") and skins.size(): c.pelle = skins[clampi(int(L.skin), 0, skins.size() - 1)]
	for k in [["hairHex", "capelli"], ["shirtHex", "maglia1"], ["pantsHex", "pantaloni"], ["capHex", "cappello"]]:
		if L.get(k[0]) is String: c[k[1]] = L[k[0]]
	return R
