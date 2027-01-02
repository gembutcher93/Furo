extends "res://scripts/g/gzd_benzina.gd"
## 0.17.0: il palazzetto da dentro e la pallavolo. Regole e intelligenza stanno in scripts/Pallavolo.gd (senza schermo), la stanza, la palla e
## le pose in Palazzetto3D.gd, lo schermo in HudPallavolo.gd. Qui: la porta, l'allenatore, le partite sopra gy1_modo, comandi, premi, suoni.
## Ogni partita è una modalità a sé (se si interrompe torna tutto com'era); tra una partita e l'altra il punto del torneo resta salvato.

const Volley := preload("res://scripts/Pallavolo.gd")
const PV_PREMI := [30, 60, 150]     # quarti, semifinale, finale
const PV_AMICHEVOLE := 20
const PV_PERSO := 10
const PV_TURNI := ["Quarti di finale", "Semifinale", "Finale"]
const PV_NOI := ["Sa Banda de Othieri", "#f2b632", "#20242c"]
const PV_SQUADRE := [["Sas Janas", "#2f9e57", "#e9e6df"], ["Sos Boes Rujos", "#c0392b", "#1d1d1f"], ["Bentu Malu", "#2c6fb5", "#e9e6df"], ["Sa Perda Longa", "#7a4bb0", "#1d1d1f"], ["Cuaddos Birdes", "#1f8f86", "#f4f1e6"], ["Sos Trunconis", "#d8662b", "#1d1d1f"]]
## il campo nella stanza (metri): angolo in alto a sinistra del campo da pallavolo; i personaggi qui sono grandi 1,25 volte e non 1,8
const PV_X := 14.5
const PV_Y := 8.5
const PV_SCALA := 1.25
const PALA_W := 38.0
const PALA_H := 36.0
const PALA_OTTO := [[8, 0], [30, 0], [38, 8], [38, 28], [30, 36], [8, 36], [0, 28], [0, 8]]
var MISTER_LOOK := {sex = "m", skin = 1, hairHex = "#8d8a84", hs = "corti", beard = true, top = "felpa", shirtHex = "#f2b632", pantsHex = "#20242c", glasses = 1}

var pv = null            # la partita in corso: {m = Volley, turno (-1 amichevole, -2 lezione), avv, torna, schermo, set, t}
var pv_st := {giorno = "", o = 0, n = 0, turno = 0, vinti = 0, v = 0, p = 0}  # o = tornei e amichevoli pagati oggi, turno = a che punto è il torneo
var pv_chiede := false   # finestra dell'allenatore
var PALA := {}
var _palleggio := {}     # chi palleggia quando non si gioca: [Gi, Gi, Gi], palla

static func pvq(x: float, y: float) -> Vector2: return Vector2(PV_X + x, PV_Y + y) * 10.0
func pers_scala() -> float: return PV_SCALA if INT != null and INT.get("kind") == "palazzetto" else 1.8

# ------------------------------------------------------------------ la stanza
func dopo_core() -> void:
	super(); SPEAKERS.mister = {n = "Mister Bainzu", c = "#f2b632"}
	PALA = {name = "Palazzetto dello Sport", kind = "palazzetto", w = PALA_W * 10, h = PALA_H * 10, act = 1, floors = [{r = [0, 0, PALA_W * 10, PALA_H * 10], c = "#c9982f"}], walls = [], solids = [], chairs = [], npcs = [], svc = [], stairs = [], door = {x = 190.0, w = 40}, spawn = [190, 338], talk = null}
	var S := func(x: float, y: float, w: float, h: float) -> void: PALA.solids.append({r = [x * 10, y * 10, w * 10, h * 10], k = "vuoto"})
	for s in 2:  # tribune coi muretti, angoli tagliati
		S.call(0 if s == 0 else PALA_W - 9.0, 8, 9.0, 20)
		for i in 8: S.call(0 if s == 0 else PALA_W - 8 + i, i, 8 - i, 1); S.call(0 if s == 0 else PALA_W - 8 + i, PALA_H - 1 - i, 8 - i, 1)
	S.call(PV_X - 1.0, PV_Y + 8.8, 11.0, .4)  # rete
	S.call(PV_X - 2.4, PV_Y + 8.4, 1.1, 1.2); S.call(PV_X + 11.0, PV_Y + 7.9, .8, 2.2)  # seggiolone, tavolo
	S.call(PV_X + 11.0, PV_Y + 2, .6, 4); S.call(PV_X + 11.0, PV_Y + 12, .6, 4)  # panchine
	S.call(18, 2.2, 2, 3); S.call(25.6, 31.4, 2.4, 2)  # canestri sui carrelli
	PALA.npcs.append({x = 236.0, y = 292.0, a = -PI / 2, look = MISTER_LOOK, name = "Mister Bainzu", walk = 0.0}); PALA.svc.append({x = 236.0, y = 306.0, label = "PARLA", mister = 1})
	var p := PALA_POI(); p.custom = "palazzetto"; p.int = PALA; p._ent = true  # il punto sulla mappa c'è dalla 0.16.1 (gzc_luoghi._luogo)
func _int_a(x: Ctx, I: Dictionary) -> void:
	if I.get("kind") != "palazzetto": super(x, I); return
	x.fill_style = "#0d0e10"; x.fill_rect(-4000, -4000, I.w + 8000, I.h + 8000); _paint_pala(x)
func _int_sopra(x: Ctx, I: Dictionary, d: Dictionary) -> void: if pv == null: super(x, I, d)
func _int_b(x: Ctx, I: Dictionary) -> void: if I.get("kind") != "palazzetto": super(x, I)
## pavimento: bordeaux col giallo attorno e nelle aree, righe del basket sottili e quelle della pallavolo ben visibili. Nel 2D anche le tribune
func _paint_pala(x: Ctx) -> void:
	var P := PackedVector2Array(); for p in PALA_OTTO: P.append(Vector2(p[0], p[1]) * 10)
	x.fill_style = "#c9982f"; x.fill_path(P); var cx := (PV_X + 4.5) * 10; var cy := (PV_Y + 9) * 10
	x.fill_style = "#64202e"; x.fill_rect(cx - 75, cy - 140, 150, 280); x.fill_style = "#702536"; x.fill_rect(cx - 45, cy - 90, 90, 180)
	x.fill_style = "#c9982f"; x.fill_rect(cx - 24.5, cy - 140, 49, 50); x.fill_rect(cx - 24.5, cy + 90, 49, 50)
	x.stroke_style = "rgba(255,255,255,.42)"; x.line_width = .5; x.stroke_rect(cx - 75, cy - 140, 150, 280)
	x.begin_path(); x.move_to(cx - 75, cy); x.line_to(cx - 45, cy); x.move_to(cx + 45, cy); x.line_to(cx + 75, cy); x.stroke(); x.begin_path(); x.arc(cx, cy, 18, 0, TAU); x.stroke()
	for s in [-1, 1]:
		x.stroke_rect(cx - 24.5, cy + (90 if s > 0 else -140), 49, 50); x.begin_path(); x.arc(cx, cy + s * 124.3, 67.5, PI if s > 0 else 0.0, TAU if s > 0 else PI); x.stroke()
	x.stroke_style = "#ffffff"; x.line_width = 1.1; x.stroke_rect(cx - 45, cy - 90, 90, 180)
	for y in [-30, 0, 30]: x.begin_path(); x.move_to(cx - 45, cy + y); x.line_to(cx + 45, cy + y); x.stroke()
	x.stroke_style = "rgba(0,0,0,.07)"; x.line_width = .3
	for i in 21: x.begin_path(); x.move_to(cx - 75 + i * 7.5, cy - 140); x.line_to(cx - 75 + i * 7.5, cy + 140); x.stroke()
	if vista3d.has_area(): return
	for s in 2:
		for i in 8: x.fill_style = ["#4a3a36", "#5a4742"][i % 2]; x.fill_rect((i if s == 0 else 37 - i) * 10, 80, 10, 200)
		x.fill_style = "#efece4"; x.fill_rect(80 if s == 0 else 290, 80, 10, 200)
	x.fill_style = "#dfe3e6"; x.fill_rect(cx - 50, cy - 1, 100, 2); x.stroke_style = "#efece4"; x.line_width = 6; x.stroke_path(P, true); x.fill_style = "#3a2a20"; x.fill_rect(170, 354, 40, 8)
	for r in PALA.solids.slice(-3): x.fill_style = "#3f4a5c"; x.fill_rect(r.r[0], r.r[1], r.r[2], r.r[3])

# ------------------------------------------------------------------ allenatore e app Giochi
func use_service(s) -> void:
	if s is Dictionary and s.has("mister"): talk_mister(); return
	super(s)
func talk_mister() -> void:
	var no := gioco_no()
	if no != "": say([["mister", "Ne riparliamo dopo: %s." % (no[0].to_lower() + no.substr(1))]]); return
	var apri := func() -> void: pv_chiede = true
	if int(pv_st.n) == 0: say([["mister", "Ajò {nome}, capiti giusto: mi manca uno per fare sei contro sei."], ["mister", "Ricezione, alzata, schiacciata. Se non hai mai giocato te lo faccio provare io, due minuti e sai tutto."]], apri); return
	say([["mister", "Eccoti! %s" % ("Ci aspetta la %s." % PV_TURNI[int(pv_st.turno)].to_lower() if int(pv_st.turno) > 0 else "Torneo o due palle tra di noi?")]], apri)
func gioco_no() -> String: return "Sei già in partita" if pv != null else super()
func pv_oggi() -> int: return int(pv_st.o) if pv_st.giorno == oggi() else 0
func pv_premio(turno: int, vinta: bool) -> int:
	if turno < -1: return 0
	var p: int = (PV_AMICHEVOLE if turno == -1 else PV_PREMI[turno]) if vinta else PV_PERSO
	return p if pv_oggi() == 0 else p / 2
func giochi() -> Array:
	var L := super()
	if int(pv_st.n) > 0: L.push_front({n = "Pallavolo al palazzetto", x = "Sei contro sei, un set ai 15. Torneo: %d, %d e %d €%s.\nPartite vinte %d, perse %d, tornei vinti %d." % [pv_premio(0, true), pv_premio(1, true), pv_premio(2, true), " (oggi a metà premio)" if pv_oggi() else "", pv_st.v, pv_st.p, pv_st.vinti],
		no = gioco_no(), fn = func() -> void: pv_chiede = true})
	return L

# ------------------------------------------------------------------ partita
## turno: 0..2 torneo, -1 amichevole, -2 lezione
func pv_parti(turno: int) -> void:
	if pv != null or fade_txt != "" or gioco_no() != "": return
	pv_chiede = false; write_save(); fade_txt = "Si entra in campo…"; paused = true; sfx("door"); await get_tree().create_timer(.4).timeout
	pv_arriva(turno); await get_tree().create_timer(.5).timeout
	var t0 := Time.get_ticks_msec()
	while pv != null and c3d and not pv_pronta() and Time.get_ticks_msec() - t0 < 6000: await get_tree().process_frame
	fade_txt = ""; paused = false
func pv_pronta() -> bool: return c3d.interno3d != null and c3d.fissi.size() >= 12
func pv_arriva(turno: int, seme := 0) -> void:
	var torna := modo_mette(); modo_sgombra(); INT = PALA; int_return = {x = PALA_POI().door.x, y = PALA_POI().door.y}
	player.weapon = 0; var c := pvq(4.5, 9); player.x = c.x; player.y = c.y; cam_x = c.x; cam_y = c.y; main_obj = ""; MISS.clear()
	var avv: Array = PV_SQUADRE[(int(pv_st.n) * 2 + maxi(turno, 0)) % PV_SQUADRE.size()]
	pv = {turno = turno, avv = avv, torna = torna, schermo = "presenta", set = [0, 0], parz = [], t = 0.0, premuto = 0, fatto = {}, looks = [[], []], m = null, seme = seme}
	for s in 2:
		var q: Array = PV_NOI if s == 0 else avv
		for i in 6:
			var L: Dictionary = player.look.duplicate() if s == 0 and i == 1 else random_look(pick(HAIR), q[1]); L.erase("_k"); var R: Dictionary
			if s == 0 and i == 1: R = preload("res://scripts/Personaggio3D.gd").da_creatore(L, SKINS, HAIRCOLS, CLOTHES, PANTS)
			else: R = preload("res://scripts/Personaggio3D.gd").da_look(L, 300 + s * 50 + i * 7 + int(pv_st.n), SKINS)
			R.pezzi = R.pezzi.filter(func(p) -> bool: return p.begins_with("capelli") or p.begins_with("barba") or p in ["pizzetto", "baffi", "basettoni", "dilatatori", "occhiali_vista"]) + ["maglia_calcio", "cargo", "scarpe_ginnastica", "calzini"]
			R.colori.maglia1 = q[1]; R.colori.maglia2 = q[2]; R.colori.pantaloni = q[2]; R.colori.scarpe = "#f0eee8"; R.altezza = 1.80 if i != 0 else 1.74
			pv.looks[s].append({sex = L.get("sex", "m"), skin = L.get("skin", 1), hairHex = "#3a2a20", shirtHex = q[1], pantsHex = q[2], _ricetta = R})
	_pv_set()
	if c3d: c3d.azzera_camera()
func PALA_POI() -> Dictionary:
	for p in POIS: if p.n == "Palazzetto dello Sport": return p
	return {}
func _pv_set() -> void:
	pv.m = Volley.new(pv.seme, clampi(pv.turno, 0, 2), true); pv.seme = pv.seme + 1 if pv.seme else 0
	if pv.turno == -1: pv.m.liv[1] = Volley.LIVELLI[mini(1, int(pv_st.v) / 4)].duplicate()
	if pv.turno == -2: pv.m.lezione()
func pv_inizia() -> void: pv.schermo = ""; sfx("pv_fischio")
func update(dt: float) -> void:
	if pv == null: super(dt); return
	time += dt; var K: Dictionary = pv; var m = K.m; K.t += dt; cam_z = minf(W, H) / 240.0; var c := pvq(4.5, 9); cam_x = c.x; cam_y = c.y
	if K.schermo != "": return
	var j := Vector2((1.0 if kd([KEY_D, KEY_RIGHT]) else 0.0) - (1.0 if kd([KEY_A, KEY_LEFT]) else 0.0), (1.0 if kd([KEY_S, KEY_DOWN]) else 0.0) - (1.0 if kd([KEY_W, KEY_UP]) else 0.0)).limit_length(1)
	if joy_mag > .15: j = Vector2(joy_x, joy_y)
	if K.has("finto"): m.finto()
	else: m.joy = j
	m.passo(dt * (.7 if K.turno == -2 else 1.0))
	for s in m.suoni: _pv_suono(s[0], s[1])
	m.suoni.clear()
	if K.turno == -2: _pv_lezione()
	elif m.fase == "fine": _pv_fine_set()
func _pv_suono(k: String, f: float) -> void:
	match k:
		"palla": sfx("pv_palla%d" % (1 if f < .4 else (2 if f < .8 else 3)))
		"botta": if pv.m.ultimo and pv.m.ultimo.t == 0: Input.vibrate_handheld(35)
		"punto": sfx("pv_boato" if f > 0 else "pv_mormorio")
		_: sfx("pv_" + k)
	if k == "palla" and pv.m.toc_scambio in [8, 14, 20]: sfx("pv_folla")
	if k == "palla" and randf() < .35: sfx("pv_scarpe")
func _pv_fine_set() -> void:
	var K: Dictionary = pv; var p: Array = K.m.punti; var chi := 0 if p[0] > p[1] else 1; K.set[chi] += 1; K.parz.append(p.duplicate())
	K.conti = K.get("conti", [{}, {}])
	for s in 2: for k in K.m.stat[s]: K.conti[s][k] = K.conti[s].get(k, 0) + K.m.stat[s][k]
	K.vinta = K.set[0] > K.set[1]; K.schermo = "fine" if K.set.max() >= (2 if K.turno == 2 else 1) else "set"; sfx("win" if K.schermo == "fine" and K.vinta else "pv_fischio")
func pv_altro_set() -> void: _pv_set(); pv.schermo = ""
## la lezione: una ricezione, un'alzata, una schiacciata; finisce da sola dopo due schiacciate
func _pv_lezione() -> void:
	var m = pv.m
	if m.momento in ["ricevi", "alza", "attacca"]: pv.fatto[m.momento] = true
	if m.ultimo and m.ultimo.t == 0 and m.tipo in ["attacco", "pallonetto"]: pv.fatto[m.bt] = true  # una voce per ogni schiacciata
	if pv.fatto.size() >= 5 and m.fase == "punto" and m.t - m.tf > 1.0 or pv.t > 75.0: pv.schermo = "imparato"
func pv_chiudi() -> void:
	if pv == null or fade_txt != "": return
	var turno: int = pv.turno; var vinta: bool = pv.get("vinta", false); var finita: bool = pv.schermo == "fine"; pv.schermo = "via"; fade_txt = "Si esce dal campo…"; paused = true
	await get_tree().create_timer(.5).timeout
	if pv != null: pv_paga(turno, vinta) if finita else pv_annulla()
	await get_tree().create_timer(.3).timeout
	fade_txt = ""; paused = false
	if finita and turno >= 0 and vinta and turno < 2: pv_chiede = true
func pv_paga(turno: int, vinta: bool) -> void:
	var premio := pv_premio(turno, vinta); pv_annulla(); var fine := turno == -1 or not vinta or turno == 2
	pv_st.o = pv_oggi() + int(fine); pv_st.giorno = oggi(); pv_st.n = int(pv_st.n) + 1; pv_st.v = int(pv_st.v) + int(vinta); pv_st.p = int(pv_st.p) + int(not vinta)
	if turno >= 0: pv_st.turno = turno + 1 if vinta and turno < 2 else 0
	if turno == 2 and vinta: pv_st.vinti = int(pv_st.vinti) + 1
	give_money(premio, "Pallavolo"); write_save(); banner("TORNEO VINTO!" if turno == 2 and vinta else ("PARTITA VINTA" if vinta else "PARTITA PERSA"), "%d €" % premio, 3600)
func pv_annulla() -> void:
	if pv == null: return
	var T: Dictionary = pv.torna; pv = null; modo_rimette(T); INT = null; modo_posto(T)
func in_modo() -> bool: return pv != null or super()
func modo_annulla() -> void: pv_annulla(); super()
func notifica_ferma() -> bool: return pv != null or pv_chiede or super()
func salva_extra(d: Dictionary) -> void: super(d); d.pallavolo = pv_st.duplicate()
func tel_carica(s: Dictionary) -> void:
	pv = null; pv_chiede = false; super(s); pv_st = {giorno = "", o = 0, n = 0, turno = 0, vinti = 0, v = 0, p = 0}; var c = s.get("pallavolo")
	if c is Dictionary:
		for k in pv_st: pv_st[k] = str(c.get(k, "")) if k == "giorno" else maxi(0, int(c.get(k, 0)))
		pv_st.turno = mini(pv_st.turno, 2)

# ------------------------------------------------------------------ comandi
func near_door(): return null if pv != null else super()
func near_service(): return null if pv != null else super()
func toggle_car() -> void: if pv == null: super()
func bag_apri() -> void: if pv == null: super()
func wheel_apri() -> void: if pv == null: super()
func btn_visibile(n: String) -> bool:
	if pv == null: return super(n)
	if not pv.schermo in ["", "foto"]: return false
	match n:
		"atk": return pv.m.momento in ["servizio", "ricevi", "attacca", "mura"]
		"act": return pv.m.momento == "attacca" and pv.m.prem > 0
		"ric": return pv.m.momento == "ricevi" and not pv.m.prossimo.is_empty() and pv.m.prossimo.cosa == "bagher"
	return false
func btn_testo(n: String) -> Array:
	if pv != null:
		match n:
			"atk": return [{servizio = "BATTI", ricevi = "BAGHER", mura = "MURO"}.get(pv.m.momento, "SALTA" if pv.m.prem < 0 else "COLPISCI"), "", ""]
			"act": return ["PALLONETTO", "", ""]
			"ric": return ["CAMBIA", "", ""]
	return super(n)
func premi(n: String) -> void:
	if pv == null: super(n); return
	if pv.schermo != "": return
	match n:
		"atk": pv.premuto = Time.get_ticks_msec(); pv.m.premi()
		"act": pv.m.pallonetto()
		"ric": pv.m.cambia()
func rilascia(n: String) -> void:
	super(n)
	if pv != null and n == "atk": pv.m.lascia((Time.get_ticks_msec() - pv.premuto) / 1000.0)
func tasto(e: InputEvent) -> void:
	if pv == null or not e is InputEventKey: super(e); return
	if e.echo: return
	match e.physical_keycode:
		KEY_J, KEY_SPACE: premi("atk") if e.pressed else rilascia("atk")
		KEY_K: if e.pressed: premi("act")
		KEY_C: if e.pressed: premi("ric")
		KEY_ESCAPE, KEY_P: if e.pressed: super(e)

# ------------------------------------------------------------------ persone e palla
func _int_persone(x: Ctx, I: Dictionary) -> void:
	if I.get("kind") != "palazzetto": super(x, I); return
	if pv == null:
		super(x, I)
		if _palleggio.is_empty(): _fai_palleggio()
		_palleggia()
		for g in _palleggio.g: _pv_disegna(x, g, g.get_meta("look"))
		if not vista3d.has_area(): var b := pv_palla(); var q := pvq(b.x, b.y); x.fill_style = "#f6c52c"; x.circle(q.x, q.y, 1.6 + b.z * .5)
		return
	for s in 2: for i in 6: _pv_disegna(x, pv.m.sq[s][i], pv.looks[s][i])
	if _palleggio.is_empty(): _fai_palleggio()
	_palleggio.arb.a = lerp_angle(_palleggio.arb.a, (Vector2(pv.m.pos().x, pv.m.pos().y) - _palleggio.arb.p()).angle(), .08); _pv_disegna(x, _palleggio.arb, _palleggio.arb.get_meta("look"))
	x.save(); x.translate(PV_X * 10 + 118, PV_Y * 10 + 165); x.rotate(-2.4); draw_person(x, MISTER_LOOK, {walk = 0.0}); x.restore()
func _pv_disegna(x: Ctx, g, look: Dictionary) -> void:
	var q := pvq(g.x, g.y); x.save(); x.translate(q.x, q.y); x.rotate(g.a); draw_person(x, look, {walk = .01, a = g.a, pv = g}); x.restore()
## tre che si scambiano la palla in tondo quando non si gioca
func _fai_palleggio() -> void:
	_palleggio = {g = [], t0 = time, da = 0}
	for i in 4:
		var g := Volley.Gi.new(); var q: Vector2 = [Vector2(2.6, 12.0), Vector2(6.4, 12.2), Vector2(4.5, 15.4), Vector2(-1.85, 9.0)][i]; g.x = q.x; g.y = q.y; g.a = (Vector2(4.5, 13.2) - q).angle()
		g.set_meta("look", random_look(pick(HAIR), ["#2f9e57", "#e9e6df", "#c0392b", "#f4f4f2"][i]))
		if i < 3: _palleggio.g.append(g)
		else: g.anim = "fermo"; g.a = 0.0; g.z = 1.15; _palleggio.arb = g
func pv_palla() -> Vector3:  # dove sta la palla adesso (metri del campo)
	if pv != null:
		var m = pv.m
		if m.fase == "servizio": var b = m.battitore; return Vector3(b.x + .25, b.y + (-.35 if b.t == 0 else .35), 1.15 + (absf(sin(m.t * 5)) * .25 if m.carica < 0 else .6))
		return m.pos()
	if _palleggio.is_empty(): return Vector3(4.5, 9, -5)
	var u: float = (time - _palleggio.t0) / 1.25; var A = _palleggio.g[_palleggio.da]; var B = _palleggio.g[(_palleggio.da + 1) % 3]
	return Vector3(lerpf(A.x, B.x, u), lerpf(A.y, B.y, u), 2.1 + 6.0 * u * (1 - u))
func _palleggia() -> void:
	var t := time
	if t - _palleggio.t0 > 1.25: _palleggio.t0 = t; _palleggio.da = (_palleggio.da + 1) % 3; if randf() < .8 and Vector2(player.x, player.y).distance_to(pvq(4.5, 13)) < 200: sfx("pv_palla1")
	var g = _palleggio.g[(_palleggio.da + 1) % 3]
	if t - _palleggio.t0 > .85 and g.anim != "palleggio": g.anim = "palleggio"; g.at = t; g.ad = .7
	for o in _palleggio.g: if t - o.at > o.ad: o.anim = "attesa"
func pv_tempo() -> float: return pv.m.t if pv != null else time

func sfx(k: String) -> void:
	match k:
		"pv_palla1": noise(.03, .07, 900); tone(230, .05, "sine", .10, 170)
		"pv_palla2": noise(.05, .13, 1300); tone(200, .07, "sine", .16, 120)
		"pv_palla3": noise(.08, .24, 2100); tone(170, .10, "triangle", .24, 70)
		"pv_terra": noise(.07, .14, 500); tone(120, .09, "sine", .18, 70)
		"pv_rete": noise(.12, .07, 2600)
		"pv_fischio": tone(2350, .28, "square", .035, 2300); tone(2480, .28, "sine", .05, 2420)
		"pv_scarpe": tone(1900 + randf() * 500, .05, "sine", .02, 2600)
		"pv_boato": noise(1.3, .16, 900); noise(.9, .08, 1900)
		"pv_mormorio": noise(.8, .06, 420)
		"pv_folla": noise(1.6, .07, 700)
		_: super(k)
## prove e foto: --fai=pallavolo [--turno=0..2|-1|-2] [--salta=secondi] [--finto] [--ferma=momento] [--schermo=presenta|set|fine|chiede] [--seme=N]
func pv_prova(a := {}) -> void:
	if pv != null or not started: return
	while c3d and not (c3d.attiva and _t3d): await get_tree().process_frame
	if a.get("schermo", "") == "chiede": pv_chiede = true; return
	pv_arriva(int(a.get("turno", "1")), int(a.get("seme", "3"))); var m = pv.m; pv.schermo = a.get("schermo", ""); if a.has("finto"): pv.finto = true
	if pv.schermo == "presenta": return
	if pv.schermo in ["set", "fine"]:
		pv.schermo = ""; while m.fase != "fine": m.finto(); m.passo(1 / 60.0)
		return
	var k := 0; var voglio: String = a.get("ferma", "")
	while k < 60 * 400 and (m.t < float(a.get("salta", "0")) or (voglio != "" and not _pv_momento(voglio))): k += 1; m.finto(); m.passo(1 / 60.0)
	m.suoni.clear(); m.joy = Vector2.ZERO
	if voglio != "": pv.schermo = "foto"
func _pv_momento(v: String) -> bool:
	var m = pv.m; var P: Dictionary = m.prossimo
	match v:
		"ricevi": return m.momento == "ricevi" and m.tipo == "servizio" and P.size() and P.tc - m.t < .45
		"alza": return m.momento == "alza" and m.qual == 2 and P.tc - m.t < .5 and m.scelta != ""
		"schiaccia": return m.fase == "gioco" and m.momento == "attacca" and P.size() and P.cosa == "attacco" and m.prem > 0 and P.tc - m.t < .06 and P.muro.any(func(g) -> bool: return g.z > .3)
		"mura": return m.momento == "mura" and m.attivo.z > .4
		"tuffo": return m.sq[0].any(func(g) -> bool: return g.anim == "tuffo" and m.t - g.at > .3)
		"punto": return m.fase == "punto" and m.detto.chi == 0 and m.t - m.tf > .5
	return true
