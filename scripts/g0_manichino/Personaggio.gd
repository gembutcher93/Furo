class_name Personaggio
extends Node2D
## Personaggio a pezzi (cutout) montato dal rig del Manichino: Skeleton2D + Bone2D + uno Sprite2D per pezzo.
## I file li prepara tools/importa_personaggi.gd in res://assets/personaggi/<nome>/.
## Il personaggio guarda verso l'alto (−y): `direzione` è l'angolo di marcia (0 = destra).

@export var nome := "gem"

# durata di un fotogramma per animazione (s) e animazioni che girano in loop
const PASSO := {"camminata": 0.1, "corsa": 0.075, "pugno": 0.055, "coltello": 0.065, "catena": 0.07}
const LOOP := ["fermo", "camminata", "corsa", "guida"]
const BRACCIA := ["braccio-sup-sx", "avambraccio-sx", "braccio-sup-dx", "avambraccio-dx"]

var anim: AnimationPlayer
var direzione := -PI / 2:
	set(v):
		direzione = v
		if _corpo:
			_corpo.rotation = v + PI / 2
			_ombra.rotation = _corpo.rotation

var _corpo: Node2D
var _ombra: Sprite2D

func _ready() -> void:
	var dir := "res://assets/personaggi/%s/" % nome
	var rig: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + nome + "_rig.json"))
	var s: float = Furo.M / float(rig.px_per_metro_pezzi)
	var sprite := func(pezzo: String, parent: Node, z := 0) -> Sprite2D:
		var sp := Sprite2D.new()
		sp.name = pezzo
		sp.texture = load(dir + "%s_%s.png" % [nome, pezzo])
		sp.scale = Vector2(s, s)
		sp.z_index = z
		parent.add_child(sp)
		return sp

	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# ombra a terra separata: 6 cm in basso a destra, non gira con la luce (sempre da in alto a sinistra)
	_ombra = sprite.call("ombra", self, -5)
	_ombra.position = Vector2(0.06, 0.06) * Furo.M
	_corpo = Node2D.new()
	_corpo.name = "corpo"
	add_child(_corpo)
	var sk := Skeleton2D.new()
	sk.name = "scheletro"
	_corpo.add_child(sk)
	var osso := func(n: String, z := 0) -> Bone2D:
		var b := Bone2D.new()
		b.name = n
		b.z_index = z
		b.set_autocalculate_length_and_angle(false)
		b.set_length(10)
		sk.add_child(b)
		return b
	for lato in ["sx", "dx"]:
		sprite.call("piede-" + lato, osso.call("piede-" + lato, -2))
	for n in BRACCIA:  # disegnati verso l'alto: dentro l'osso girano di +90° così "su" segue l'osso
		var sp: Sprite2D = sprite.call(n, osso.call(n, -1))
		sp.rotation = PI / 2
	for lato in ["sx", "dx"]:
		var m: Bone2D = osso.call("mano-" + lato, -1)
		sprite.call("mano-%s-aperta" % lato, m)
		sprite.call("mano-%s-pugno" % lato, m).visible = false
	var busto: Bone2D = osso.call("busto")
	sprite.call("busto", busto)
	sprite.call("testa", busto)
	if ResourceLoader.exists(dir + "%s_capelli.png" % nome):
		sprite.call("capelli", busto)
	for b in sk.get_children():
		b.rest = b.transform

	anim = AnimationPlayer.new()
	anim.name = "anim"
	_corpo.add_child(anim)
	var lib := AnimationLibrary.new()
	var td: float = rig.corpo_cm.spessore_busto / 100.0
	for k in rig.animazioni:
		lib.add_animation(k, _animazione(k, rig.animazioni[k], float(rig.px_per_metro), td))
	anim.add_animation_library("", lib)
	anim.play("fermo")
	direzione = direzione

## un'animazione dai fotogrammi del rig: posizioni, rotazioni e allungamenti delle ossa, mani aperte o a pugno
func _animazione(k: String, a: Dictionary, pxm: float, td: float) -> Animation:
	var fr: Array = a.fotogrammi
	var dt: float = PASSO.get(k, 0.1)
	var meta := Vector2(a.tela_px, a.tela_px) / 2.0
	var pos := func(p: Array) -> Vector2: return (Vector2(p[0], p[1]) - meta) / pxm * Furo.M
	var an := Animation.new()
	an.length = dt * fr.size()
	an.loop_mode = Animation.LOOP_LINEAR if k in LOOP else Animation.LOOP_NONE
	var tracce := {}
	var chiave := func(path: String, t: float, v: Variant, discreta := false) -> void:
		if not tracce.has(path):
			var i := an.add_track(Animation.TYPE_VALUE)
			an.track_set_path(i, "scheletro/" + path)
			if discreta:
				an.value_track_set_update_mode(i, Animation.UPDATE_DISCRETE)
			else:
				an.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC_ANGLE if path.ends_with(":rotation") else Animation.INTERPOLATION_CUBIC)
			an.track_set_interpolation_loop_wrap(i, an.loop_mode != Animation.LOOP_NONE)
			tracce[path] = i
		an.track_insert_key(tracce[path], t, v)
	for i in fr.size():
		var f: Dictionary = fr[i]
		var t := i * dt
		chiave.call("busto:rotation", t, float(f.busto.rot))
		for lato in ["sx", "dx"]:
			chiave.call("piede-%s:position" % lato, t, pos.call(f.piedi[lato]))
			var mano: Dictionary = f["mano-" + lato]
			var mp: Vector2 = pos.call(mano.perno)
			chiave.call("mano-%s:position" % lato, t, mp)
			var pugno: bool = mano.tipo == "pugno"
			chiave.call("mano-%s/mano-%s-pugno:visible" % [lato, lato], t, pugno, true)
			chiave.call("mano-%s/mano-%s-aperta:visible" % [lato, lato], t, not pugno, true)
			# braccio davanti al busto quando la mano è oltre il petto (come nel Manichino)
			var z := 1 if mp.y < -(td / 2 + 0.02) * Furo.M else -1
			chiave.call("mano-%s:z_index" % lato, t, z, true)
			for n in ["braccio-sup-" + lato, "avambraccio-" + lato]:
				var o: Dictionary = f[n]
				chiave.call(n + ":position", t, pos.call(o.perno))
				chiave.call(n + ":rotation", t, float(o.rot))
				chiave.call(n + ":scale", t, Vector2(maxf(float(o.scala_lunghezza), 0.02), 1))
				chiave.call(n + ":z_index", t, z, true)
	return an

## sceglie l'animazione; `velocita` in m/s regola il passo
func suona(k: String, velocita := 0.0) -> void:
	if anim.current_animation != k:
		anim.play(k, 0.12)
	if k == "camminata":
		anim.speed_scale = clampf(velocita / Furo.CAMMINA, 0.5, 1.5)
	elif k == "corsa":
		anim.speed_scale = clampf(velocita / Furo.CORRE, 0.6, 1.3)
	else:
		anim.speed_scale = 1.0
