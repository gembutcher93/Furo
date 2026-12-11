extends Node3D
## Un personaggio 3D (G0.10): corpi "Regular" dei Universal Base Characters di Quaternius (CC0) con vestiti, capelli e
## accessori fatti da tools/genera_vestiti.py (assets/personaggi/uomo.glb, donna.glb), animazioni delle Universal
## Animation Library 1 e 2 (assets/personaggi/animazioni.glb). Ricette e colori in data/personaggi.json, shader a
## tavolozza (shaders/personaggio.gdshader), contorno da fumetto. I pezzi si cambiano anche mentre si muove (imposta()).
## Logica, collisioni e fisica restano quelle del 2D: qui si guarda e basta.

const VEL_CAMMINA := 0.97  # m/s del ciclo Walk_Loop (root motion della versione _RM: 1,30 m in 1,33 s)
const VEL_CORSA := 5.36    # Jog_Fwd_Loop: 5 m in 0,93 s
const GESTI := ["parla", "braccia_conserte", "telefono", "seduto", "seduto_parla", "guida", "accovacciato", "ripara", "spinge", "balla", "no"]
const COLPI := ["jab", "diretto", "gancio"]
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

## ricetta: {corpo, pezzi: [], colori: {posto: "#hex"}, stampa, tatuaggi}
func imposta(R: Dictionary) -> void:
	if R.corpo != corpo:
		if radice: radice.queue_free()
		corpo = R.corpo
		if not _scene.has(corpo): _scene[corpo] = load("res://assets/personaggi/%s.glb" % corpo)
		radice = _scene[corpo].instantiate(); add_child(radice)
		mat = ShaderMaterial.new(); mat.shader = load("res://shaders/personaggio.gdshader")
		var Q := "res://assets/terzi/quaternius/universal_base_characters/"
		mat.set_shader_parameter("pelle", _texture(Q + "pelle_%s.png" % corpo))
		mat.set_shader_parameter("occhi", _texture(Q + "occhi.png"))
		mat.set_shader_parameter("capelli1", _texture(Q + "capelli_1.png")); mat.set_shader_parameter("capelli2", _texture(Q + "capelli_2.png"))
		_mesh.clear()
		for mi: MeshInstance3D in radice.find_children("*", "MeshInstance3D", true, false):
			_mesh[_pezzo(String(mi.name))] = mi; mi.material_override = mat
		_albero()
	var D := dati(); var ins: Dictionary = D.insieme
	var accesi := {"occhi": true, "sopracciglia": true}
	for p in R.pezzi:
		accesi[p] = true
		for q in ins.get(p, []): accesi[q] = true
	var nasc := {}
	var N: Dictionary = pezzi_info()[corpo].nasconde
	for k in N:
		if accesi.has(_pezzo(k)):
			for q in N[k]: nasc[q] = true
	for p in _mesh:
		_mesh[p].visible = (not nasc.has(p)) if String(p).begins_with("pelle_") else accesi.has(p)
	var tav := PackedColorArray(); tav.resize(16)
	var posti: Array = D.posti
	var col: Dictionary = D.colori_base.duplicate(); col.merge(R.colori, true)
	if not R.colori.has("cuciture"): col.cuciture = "#" + Color(col.pantaloni).darkened(.25).to_html(false)
	for i in posti.size(): tav[i] = Color(col.get(posti[i], "#808080")).srgb_to_linear()
	mat.set_shader_parameter("tav", tav)
	var st := _texture(R.get("stampa", "")); var ta := _texture(R.get("tatuaggi", ""))
	mat.set_shader_parameter("stampa", st); mat.set_shader_parameter("ha_stampa", 1.0 if st else 0.0)
	mat.set_shader_parameter("tatuaggi", ta); mat.set_shader_parameter("ha_tatuaggi", 1.0 if ta else 0.0)
	contorno(con_contorno)
	if R.has("posa"): posa(R.posa)

func contorno(on: bool) -> void:
	con_contorno = on
	if mat: mat.next_pass = contorno_mat() if on else null

func _an(n: String) -> AnimationNodeAnimation:
	var a := AnimationNodeAnimation.new(); a.animation = n; return a

func _albero() -> void:
	var bt := AnimationNodeBlendTree.new()
	var bs := AnimationNodeBlendSpace1D.new(); bs.sync = true; bs.min_space = 0; bs.max_space = 2
	bs.add_blend_point(_an("fermo"), 0); bs.add_blend_point(_an("cammina"), 1); bs.add_blend_point(_an("corre"), 2)
	bt.add_node("loco", bs); bt.add_node("ts", AnimationNodeTimeScale.new()); bt.connect_node("ts", 0, "loco")
	# posa: in piedi che si muove, oppure un gesto fermo (personaggi fissi)
	var po := AnimationNodeTransition.new(); po.xfade_time = .35; po.add_input("loco")
	for g in GESTI: po.add_input(g)
	bt.add_node("posa", po); bt.connect_node("posa", 0, "ts")
	for i in GESTI.size(): bt.add_node("g_" + GESTI[i], _an(GESTI[i])); bt.connect_node("posa", i + 1, "g_" + GESTI[i])
	var tr := AnimationNodeTransition.new(); tr.add_input("piedi"); tr.add_input("terra"); tr.xfade_time = .3
	bt.add_node("stato", tr); bt.add_node("terra", _an("morte")); bt.connect_node("stato", 0, "posa"); bt.connect_node("stato", 1, "terra")
	for o in [["colpito", "stato", "colpito"], ["pugno", "colpito", "jab"], ["azione", "pugno", "tocca"]]:
		var os := AnimationNodeOneShot.new(); os.fadein_time = .08; os.fadeout_time = .2
		bt.add_node(o[0], os); bt.connect_node(o[0], 0, o[1])
		bt.add_node(o[0] + "_a", _an(o[2])); bt.connect_node(o[0], 1, o[0] + "_a")
	bt.connect_node("output", 0, "azione")
	at = AnimationTree.new(); radice.add_child(at)
	at.add_animation_library("", libreria())
	at.root_node = NodePath(".."); at.tree_root = bt; at.active = true
	at.set("parameters/stato/transition_request", "piedi")
	at.set("parameters/posa/transition_request", "loco")

## v in m al secondo (già divisa per la scala del personaggio fuori); chiamare ogni fotogramma
func muovi(v: float) -> void:
	if not at: return
	var vv := v / scala
	if vv > .15 and _posa != "": posa("")
	var voluto := 0.0
	if vv > .15: voluto = clampf(vv / VEL_CAMMINA, .35, 1.0) if vv < VEL_CAMMINA * 1.8 else clampf(1 + (vv - VEL_CAMMINA * 1.8) / (VEL_CORSA - VEL_CAMMINA * 1.8), 1, 2)
	_b = lerpf(_b, voluto, .25)
	at.set("parameters/loco/blend_position", _b)
	# velocità dei piedi = velocità vera: il ciclo misto corre a una velocità di riferimento tra passo e corsa
	var rif := lerpf(VEL_CAMMINA, VEL_CORSA, clampf(_b - 1, 0, 1))
	at.set("parameters/ts/scale", clampf(vv / rif, .5, 2.2) if vv > .15 else 1.0)

## gesto fermo ("" = torna a camminare)
func posa(g: String) -> void:
	if not at or g == _posa: return
	_posa = g; at.set("parameters/posa/transition_request", "loco" if g == "" else g)
func a_terra(on: bool) -> void:
	if on == _terra or not at: return
	_terra = on; at.set("parameters/stato/transition_request", "terra" if on else "piedi")
	if not on: azione("rialzati")
## pugni in combinazione: jab, diretto, gancio se arrivano entro 0,9 s l'uno dall'altro
func pugno() -> void:
	if not at: return
	var t := Time.get_ticks_msec() / 1000.0
	_colpo = (_colpo + 1) % COLPI.size() if t - _t_colpo < .9 else 0
	_t_colpo = t
	(at.tree_root as AnimationNodeBlendTree).get_node("pugno_a").animation = COLPI[_colpo]
	at.set("parameters/pugno/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
func colpito() -> void:
	if not at: return
	(at.tree_root as AnimationNodeBlendTree).get_node("colpito_a").animation = "colpito" if randf() < .5 else "colpito_testa"
	at.set("parameters/colpito/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
## gesto una volta: tocca, prende, si, beve, rialzati, siede, si_alza
func azione(n: String) -> void:
	if not at: return
	(at.tree_root as AnimationNodeBlendTree).get_node("azione_a").animation = n
	at.set("parameters/azione/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
## nel pacchetto non c'è salire in auto: allunga la mano alla portiera (la dissolvenza la fa Citta3D)
func auto(_sali: bool) -> void:
	azione("tocca")
## lontano: niente contorno, animazione aggiornata meno spesso, dettaglio basso (LOD dell'importazione con lod_bias
## 0,1 e via i pezzi più piccoli di un pixel): misurati 5,3 mila triangoli vicino e 2,3 mila lontano (sotto non scende:
## i bordi tra i pezzi di pelle bloccano la semplificazione)
const PICCOLI := ["occhi", "sopracciglia", "dilatatori", "cargo_tasche", "divisa_distintivo", "occhiali_sole_lenti", "occhiali_goccia_lenti"]
var _lontano := false
func lontano(on: bool) -> void:
	if not at or on == _lontano: return
	_lontano = on
	for k in _mesh:
		_mesh[k].lod_bias = .1 if on else 1.0
		if k in PICCOLI: _mesh[k].set_layer_mask_value(1, not on)
	if mat: mat.next_pass = null if on or not con_contorno else contorno_mat()
	at.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if on else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
var _acc := 0.0
func avanza_lontano(dt: float) -> void:
	_acc += dt
	if _acc > .1 and at: at.advance(_acc); _acc = 0.0

# ------------------------------------------------------------------ ricette
static func ricetta(nome: String) -> Dictionary: return (dati().personaggi[nome] as Dictionary).duplicate(true)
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
	return R
