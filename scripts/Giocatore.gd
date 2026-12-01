class_name Giocatore
extends CharacterBody2D
## Gem a piedi: cammina, corre, colpisce. In auto il corpo si nasconde e guida `auto`.

var corpo: Personaggio
var auto: Auto = null
var _colpo := 0.0
var _forma: CollisionShape2D

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_forma = CollisionShape2D.new()
	var c := _forma
	var sh := CircleShape2D.new()
	sh.radius = 0.3 * Furo.M
	c.shape = sh
	add_child(c)
	corpo = Personaggio.new()
	corpo.nome = "gem"
	add_child(corpo)

func _physics_process(dt: float) -> void:
	if auto:
		global_position = auto.global_position
		return
	var d := Furo.direzione()
	var corre := Input.is_action_pressed("corri")
	var v := (Furo.CORRE if corre else Furo.CAMMINA) * minf(d.length(), 1.0)
	velocity = d.normalized() * v * Furo.M
	move_and_slide()
	if Input.is_action_just_pressed("colpisci"):
		_colpo = 0.33
		corpo.suona("pugno")
		corpo.anim.seek(0, true)
	_colpo -= dt
	if d.length() > 0.15:
		corpo.direzione = rotate_toward(corpo.direzione, d.angle(), 14.0 * dt)
	if _colpo > 0:
		return
	var reale := get_real_velocity().length() / Furo.M
	if reale < 0.3:
		corpo.suona("fermo")
	else:
		corpo.suona("corsa" if corre else "camminata", reale)

func sali(a: Auto) -> void:
	auto = a
	a.guidata = true
	corpo.visible = false
	_forma.set_deferred("disabled", true)

func scendi() -> void:
	var a := auto
	auto = null
	a.guidata = false
	# esce dal lato del guidatore (sinistra), o da destra se c'è il muro
	for lato in [-1.0, 1.0]:
		var p := a.global_position + Vector2.from_angle(a.rotation + lato * PI / 2) * 1.4 * Furo.M
		if not test_move(Transform2D(0, p), Vector2(0, 0.5)):
			global_position = p
			break
	corpo.visible = true
	corpo.direzione = a.rotation
	_forma.set_deferred("disabled", false)
