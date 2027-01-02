extends "res://scripts/g/go_scale.gd"
## 0.13.4: salto, scavalca, arrampica. Vale solo con la città 3D accesa: il 2D puro resta com'è.
## Ogni ostacolo ha un'altezza in metri nei dati (add_solid, wall_line, "altezza" nelle correzioni); G.ostacolo(x, y, r) dice quella che
## ferma un cerchio. Prima di partire si guarda tutta la strada fino al punto di arrivo: se non c'è posto non si parte, e durante il
## movimento la posizione è quella del percorso, quindi non ci si può incastrare.

const NOMI := ["SALTA", "SCAVALCA", "ARRAMPICA"]
const H_SCAVALCA := 1.2   # m
const H_ARRAMPICA := 2.0
const DURATA := [.55, .6, 1.3]
const LENTI := 1.4        # chi insegue ci mette il 40% in più
const CADUTA_LORO := 3.0  # m: chi insegue non salta giù da più in alto
const PRIMA := 18.0       # px: l'ostacolo deve cominciare entro qui
const LUNGO := 63.0       # px: più in là di così non si arriva
const BUFFER := .12       # s: un tocco dato un attimo prima vale lo stesso

## quota del piano su cui si sta in un punto (m). La 0.13.5 la ridefinisce per terrazze e muraglioni: scendere e salire usano questa
func livello(x: float, y: float) -> float: return 0.0 if INT else quota(x, y)
## caduta di m metri -> [danno, secondi fermo]; INF = ospedale
static func danno_caduta(m: float) -> Array:
	if m <= 2.0: return [0.0, 0.0]
	if m <= 4.0: return [12.0, .5]
	if m <= 7.0: return [55.0, 1.2]
	return [INF, 0.0]

## il salto possibile da dove sta o, nel verso (dx, dy); corsa 0..1 = quanto va avanti il salto semplice.
## {k: 0 salta, 1 scavalca, 2 arrampica, x0, y0, x1, y1, q0, q1, h, b: px dal via al bordo, dur, t}
const SBIECO := [0.0, .4, -.4, .8, -.8]  # di sbieco si passa lo stesso
func salto_trova(o: E, dx: float, dy: float, corsa: float, versi := SBIECO) -> Dictionary:
	var prima := cur_o; cur_o = o; var out := {}
	for g: float in versi:
		out = _salto_oltre(o, Vector2(dx, dy).rotated(g))
		if out: break
	if out.is_empty():
		var s := 0.0
		while s < 22.0 * corsa and ostacolo(o.x + dx * (s + 4), o.y + dy * (s + 4), 7) == 0: s += 4
		out = {k = 0, x1 = o.x + dx * s, y1 = o.y + dy * s, h = .55, b = 0.0}
	cur_o = prima
	out.x0 = o.x; out.y0 = o.y; out.q0 = livello(o.x, o.y); out.q1 = livello(out.x1, out.y1); out.t = 0.0
	out.dur = DURATA[out.k] + sqrt(maxf(0, out.q0 - out.q1 - 1.0) / 5.0)
	return out
func _salto_oltre(o: E, d: Vector2) -> Dictionary:
	var h := 0.0; var b := 0.0; var s := 2.0
	while s <= LUNGO:
		var x := o.x + d.x * s; var y := o.y + d.y * s; var a := ostacolo(x, y, 7)
		if a > H_ARRAMPICA: return {}
		if a > 0:
			if h == 0: b = s + 7
			h = maxf(h, a)
		elif h > 0 and _ci_si_muove(x, y):
			var su := livello(x, y) - livello(o.x, o.y)  # su un piano più alto si sale quello, non solo il muretto
			h = maxf(h, su)
			return {} if h > H_ARRAMPICA else {k = 1 if h <= H_SCAVALCA else 2, x1 = x, y1 = y, h = h, b = b}
		elif h == 0 and s > PRIMA: return {}
		s += 3 if h > 0 else 5
	return {}
## da qui ci si muove? (un angolo chiuso non è un posto dove arrivare)
func _ci_si_muove(x: float, y: float) -> bool:
	for u: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:  # dritte: step_foot muove un asse alla volta, un'uscita solo in diagonale non si prende
		var ok := true
		for s: float in [3.0, 6.0, 9.0, 12.0]:
			if ostacolo(x + u.x * s, y + u.y * s, 7) > 0: ok = false; break
		if ok: return true
	return false
func salto_via(o: E, S: Dictionary, lento := 1.0) -> void:
	S.dur *= lento; o.salto = S; o.atk = 0.0; o.wind = 0.0
	if S.k: o.a = atan2(S.y1 - S.y0, S.x1 - S.x0)
	_suono_passo("stacco", o)
## un passo del salto; z = metri sopra il terreno sotto i piedi (il 3D lo legge)
func salto_avanza(o: E, dt: float) -> void:
	var S: Dictionary = o.salto; S.t += dt; var u := minf(1.0, S.t / S.dur)
	var L := Vector2(S.x1 - S.x0, S.y1 - S.y0).length(); var f := u; var su := 0.0
	match int(S.k):
		0: su = S.h * 4 * u * (1 - u)
		1: su = S.h * smoothstep(.22, .5, u) * (1 - smoothstep(.66, 1.0, u)) + .12 * sin(PI * u)
		2:  # fino al bordo, mani sopra, su, e giù dall'altra parte
			var fb: float = clampf((S.b - 4.0) / L, 0, 1)
			f = lerpf(0, fb, smoothstep(0.0, .18, u)) + (1 - fb) * smoothstep(.45, .95, u)
			su = S.h * smoothstep(.18, .62, u) * (1 - smoothstep(.76, 1.0, u))
	o.x = lerpf(S.x0, S.x1, f); o.y = lerpf(S.y0, S.y1, f)
	var piano: float = lerpf(S.q0, S.q1, f) if S.q0 - S.q1 < 1.0 else S.q0 - (S.q0 - S.q1) * u * u
	o.z = maxf(0.0, piano + su - livello(o.x, o.y)); S.u = u
	if u >= 1.0: _salto_fine(o)
func _salto_fine(o: E) -> void:
	var S: Dictionary = o.salto; o.salto = null; o.x = S.x1; o.y = S.y1; o.z = 0.0
	if S.k == 0 and not free_circle(o.x, o.y, 7) and free_circle(S.x0, S.y0, 7): o.x = S.x0; o.y = S.y0  # 0.16.0: a filo di un muro si ricade dov'eri
	_suono_passo("atterra_" + suolo_di(o.x, o.y), o)
	if c3d and c3d.attiva: c3d.polvere(o.x, o.y, suolo_di(o.x, o.y))
	var D := danno_caduta(S.q0 - S.q1)
	if D[0] <= 0: return
	o.pausa = D[1]
	if o != player: return
	player.last_hurt = time; sfx("hurt"); flash_hurt()
	if D[0] == INF: player.hp = 0; game_over("FATTO FUORI")
	else: player.hp -= D[0]
func suolo_di(x: float, y: float) -> String:
	if INT: return "pietra"
	if on_drive_road_at(x, y): return "asfalto"
	var a := area_at(x, y)
	return "erba" if a == 2 or forest_at(x, y) or cnt_in(x, y) or (not on_road_at(x, y) and not ped_at(x, y) and veg_c(x, y) == 2) else "pietra"
func _suono_passo(n: String, o: E) -> void:
	if suono and not muted and Vector2(o.x - player.x, o.y - player.y).length() < 200: suono.effetto(n, .8 if o == player else .35)

# ------------------------------------------------------------------ giocatore
var _salto_buf := 0.0
var _proposta := {}   # quello che farebbe il pulsante adesso (scritta e icona)
var _prop_t := 0
var _prop_i := 0
var _prop_d := Vector3.INF  # da fermi si riguarda ogni tanto (la sbarra che si alza), non dieci volte al secondo
var _chiuso := 0.0
func salto_on() -> bool: return started and c3d != null and c3d.attiva and player.in_car == null and not menu_on() and not ed_on
func salto_premi() -> void: if salto_on() and not paused and not dlg_open: _salto_buf = BUFFER
func proposta() -> Dictionary:
	var ora := Time.get_ticks_msec()
	var dove := Vector3(roundf(player.x), roundf(player.y), roundf(player.a * 10))
	if player.salto or ora - _prop_t < 30 or (_prop_i == 0 and dove == _prop_d and ora - _prop_t < 600): return _proposta
	# una direzione alla volta (0,3 ms): tutte insieme erano un sobbalzo dieci volte al secondo
	_prop_t = ora; _prop_d = dove; var c0 := cur_o; cur_o = player
	var S := _salto_oltre(player, Vector2.from_angle(player.a + SBIECO[_prop_i])); cur_o = c0; _prop_i += 1
	if S: _proposta = S; _prop_i = 0
	elif _prop_i == SBIECO.size(): _proposta = {}; _prop_i = 0
	return _proposta
func step_foot(dt: float) -> void:
	if player.salto:
		salto_avanza(player, dt); _salto_buf = maxf(0, _salto_buf - dt)
		if not INT: upd_lv(player)
		return
	if player.pausa > 0: player.pausa -= dt; return
	var x0 := player.x; var y0 := player.y; player.run = 0
	super(dt)
	if _salto_buf > 0 and salto_on():
		_salto_buf = 0.0; salto_via(player, salto_trova(player, cos(player.a), sin(player.a), minf(1, player.run), SBIECO if proposta().get("k", 0) else [0.0])); return  # di sbieco solo se il pulsante lo proponeva
	_salto_buf = maxf(0, _salto_buf - dt)
	# una sbarra che si abbassa addosso, un salvataggio vecchio: se il posto non è libero e non ci si muove si esce sul punto libero più vicino
	if INT or player.run <= .1 or player.x != x0 or player.y != y0: _chiuso = 0.0; return
	_chiuso += dt
	if _chiuso > .4:
		_chiuso = 0.0
		if not free_circle(player.x, player.y, 7): var p := debug_libero(player.x, player.y); player.x = p.x; player.y = p.y
func attack() -> void: if player.salto == null and player.pausa <= 0: super()
func toggle_car() -> void: if player.salto == null and player.pausa <= 0: super()
func game_over(t: String) -> void: player.salto = null; player.z = 0.0; player.pausa = 0.0; super(t)
func enter_interior(I: Dictionary, out_pos: Dictionary) -> void: player.salto = null; player.z = 0.0; super(I, out_pos)

# ------------------------------------------------------------------ pulsante e barra spaziatrice
func btn_visibile(n: String) -> bool: return salto_on() and not sera if n == "jump" else super(n)
func btn_testo(n: String) -> Array: return [NOMI[proposta().get("k", 0)], "", ""] if n == "jump" else super(n)
func premi(n: String) -> void:
	if n == "jump": salto_premi()
	else: super(n)
func tasto(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_SPACE and not dlg_open: salto_premi()
	super(e)

# ------------------------------------------------------------------ chi insegue a piedi (scagnozzi, ronda; i carabinieri a piedi arrivano con la 0.14)
## un passo di f verso (dx, dy)/d. Se resta bloccato 0,25 s prova a scavalcare (una volta ogni 0,8 s, niente conti a ogni fotogramma);
## se non si può, gira di lato per un po'
func insegui(f: E, dx: float, dy: float, d: float, v: float, dt: float) -> void:
	var u := Vector2(dx, dy) / d; var X: Dictionary = f.x_
	if X.get("giro", 0.0) > 0: X.giro -= dt; u = u.rotated(X.lato * 1.4)
	var nx := f.x + u.x * v * dt; var ny := f.y + u.y * v * dt; var x0 := f.x; var y0 := f.y
	if free_circle(nx, f.y, 7): f.x = nx
	if free_circle(f.x, ny, 7): f.y = ny
	if not (c3d and c3d.attiva) or INT: return
	if Vector2(f.x - x0, f.y - y0).length() > v * dt * .35: f.stuck = maxf(0, f.stuck - dt); return
	f.stuck += dt
	if f.stuck < .25: return
	f.stuck = -.8
	var S := salto_trova(f, dx / d, dy / d, 0.0)
	if S.k and S.q0 - S.q1 <= CADUTA_LORO: X.giro = 0.0; salto_via(f, S, LENTI); return
	X.lato = -X.get("lato", 1.0 if f.seed > 500 else -1.0); X.giro = .8
## true se f sta saltando (o è fermo dopo una caduta): per questo passo non fa altro
func salta_lui(f: E, dt: float) -> bool:
	if f.salto: salto_avanza(f, dt); return true
	if f.pausa > 0: f.pausa -= dt; return true
	return false

# ------------------------------------------------------------------ prova (DebugShot --bench)
func debug_bench() -> void:
	super()
	var ok: bool = danno_caduta(2.0)[0] == 0 and danno_caduta(3.0)[0] < 30 and danno_caduta(6.0)[0] > 40 and danno_caduta(8.0)[0] == INF
	var o := E.new(); var n := [0, 0, 0]; var male := 0; seed(11); var tt := 0; var tc := 0; var volte := 0
	for c: Vector2 in [Vector2(SB.x, SB.y), Vector2(CNT.cx, CNT.cy), Vector2(CT.bb[0] + 300, CT.bb[1] + 300), Vector2(30342, 25262) * PXM]:
		for i in 400:
			o.x = c.x + randf_range(-600, 600); o.y = c.y + randf_range(-600, 600); o.br = null; o.lv = -1
			if ostacolo(o.x, o.y, 7) > 0: continue
			var a := randf() * TAU; var t0 := Time.get_ticks_usec(); var S := salto_trova(o, cos(a), sin(a), 1.0); tc += Time.get_ticks_usec() - t0; volte += 1
			t0 = Time.get_ticks_usec(); salto_trova(o, cos(a), sin(a), 1.0); tt += Time.get_ticks_usec() - t0  # come in gioco: celle già calcolate
			n[S.k] += 1
			if not free_circle(S.x1, S.y1, 7) or (S.k == 1) != (S.k > 0 and S.h <= H_SCAVALCA): male += 1
	print("BENCH salto: %d prove, %d salta, %d scavalca, %d arrampica, %d arrivi sbagliati, cadute %s, %.0f µs l'uno (la prima volta %.0f) %s" % [volte, n[0], n[1], n[2], male, ok, float(tt) / volte, float(tc) / volte, "OK" if ok and male == 0 and n[1] > 0 else "ERRORE"])
