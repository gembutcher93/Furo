extends "res://scripts/g/gzc_luoghi.gd"
## 0.16.2: distributori e benzina. I modelli 3D sono in scripts/Distributori3D.gd. Marche, nomi e prezzi inventati.

# ------------------------------------------------------------------ numeri: tutti qui
const PIENO_KM := {ape = 25.0, furgone = 40.0, pickup = 40.0}  # quanta strada fa un pieno; gli altri PIENO_KM_BASE
const PIENO_KM_BASE := 35.0
const RISERVA_KM := 8.0
const TOSSE_KM := .3            # ultimi metri: il motore tossisce
const FORTE := 1.3              # consumo oltre i due terzi della velocità massima
const PIENO_EURO := 40.0
const LITRO_EURO := 1.79
const PIENO_S := 9.0            # secondi per un pieno intero
const TANICA_EURO := 15
const TANICA_KM := 8.0
const SOCCORSO_EURO := 30
const SOCCORSO_KM := 8.0
const SOCCORSO_S := 45.0        # dopo quanto si vede arrivare il furgone (poi fa l'ultimo pezzo di strada)

# ------------------------------------------------------------------ i posti
const MARCHE := {
	mirto = {n = "Mirto Carburanti", c = "#5f3b8c", c2 = "#f3efe2", s = "MIRTO"},
	pompa = {n = "Sa Pompa", c = "#e8772e", c2 = "#2b2b2e", s = "SA POMPA"},
	benthu = {n = "Benthu", c = "#12877c", c2 = "#f2d43c", s = "BENTHU"},
	chervu = {n = "Chervu", c = "#4f8a3c", c2 = "#f3efe2", s = "CHERVU"}}
## solo = da che parte dell'isola si rifornisce, se dall'altra non c'è posto; c = centro della pensilina (m), a = verso in cui passano le auto, he / hs = mezza lunghezza / mezza larghezza, iso = dove stanno le isole di traverso,
## ie = e per il lungo, li = quanto sono lunghe, ch = chiosco [per il lungo, di traverso], to = totem, poi = il segnaposto della mappa
const DISTR := [
	{id = "sseb", m = "mirto", c = [30449.06, 25043.95], a = -.747, he = 8.0, hs = 6.0, iso = [-3.3], ie = [-4.0, 4.0], li = 3.6, ch = [0.0, 3.5], chl = 6.0, chp = 2.0, to = [3.0, -10.1], lamp = [-5.0, -10.1], poi = [30438.5, 25041.5]},
	{id = "veneto", m = "pompa", c = [30353.7, 25085.6], a = 2.07, he = 3.2, hs = 3.7, iso = [1.1], li = 3.4, ch = [7.6, 4.4], chl = 1.6, chp = 1.3, to = [5.0, 4.4], poi = [30353.5, 25085.5]},
	{id = "umberto", m = "benthu", c = [30351.3, 25140.8], a = -.75, he = 7.2, hs = 3.9, iso = [3.2], solo = -1.0, to = [-2.0, -6.5], poi = [30351, 25140.5]},
	{id = "chilivani", m = "chervu", c = [29590.5, 22781.1], a = 1.885, he = 10.5, hs = 5.5, iso = [0.0], ie = [-5.0, 5.0], ch = [0.0, 8.4], to = [-12.0, 6.5], poi = [29596, 22763]},
	{id = "chilivani2", m = "mirto", c = [29235.3, 23202.3], a = -3.07, he = 6.0, hs = 12.6, iso = [-4.2, .5, 5.2], ch = [0.0, 11.4], to = [9.0, -11.0], poi = [29233.5, 23207]},
	{id = "s4", m = "pompa", c = [38258.9, 10653.1], a = 2.138, he = 6.5, hs = 5.4, iso = [1.5], ch = [0.0, 8.2], to = [8.0, -4.6], poi = [38259.5, 10653]},
	{id = "s5", m = "chervu", c = [38555.9, 10512.5], a = 1.249, he = 6.5, hs = 5.0, iso = [.6], ch = [0.0, 7.2], to = [9.0, -6.0], poi = [38557.5, 10514.5]},
	{id = "s1", m = "benthu", c = [38824, 26289.25], a = -.511, he = 6.5, hs = 4.5, iso = [-2.9], ch = [13.5, -4.9], to = [-9.0, 3.2], poi = [38817.5, 26291.5]},
	{id = "s8", m = "pompa", c = [6985.3, 16894.8], a = 2.53, he = 4.3, hs = 8.3, iso = [1.4, -4.9], to = [7.0, -10.0], poi = [6984.5, 16892.5]},
	{id = "s3", m = "mirto", c = [14546.2, 9366.7], a = .661, he = 8.7, hs = 3.9, iso = [0.0], ch = [0.0, 9.0], to = [8.5, -5.5], poi = [14545.5, 9369.5]},
	{id = "s2", m = "chervu", c = [19458.8, 20007.8], a = -2.6, he = 3.7, hs = 4.1, iso = [2.5], ch = [0.0, 8.6], to = [5.0, -4.2], poi = [19458.5, 20007]},
	{id = "s12", m = "benthu", c = [7357.8, 24151.4], a = 2.2535, he = 6.0, hs = 4.0, iso = [-1.9], to = [8.0, -6.6], poi = [7351.5, 24143.5]},
	{id = "s13", m = "mirto", c = [48349.8, 26014.3], a = 2.62, he = 4.8, hs = 8.5, iso = [-1.0, 4.0], to = [8.0, -7.5], poi = []}]
var POMPE: Array = []          # {x, y (px), d (indice in DISTR)}
var DISTR_STRADE := {}         # id -> [da, a] (px): raccordo d'asfalto fino alla strada, dove la stradina di servizio non passa già sotto
func di(s: Dictionary, e: float, v: float) -> Vector2: var u := Vector2.from_angle(s.a); return (Vector2(s.c[0], s.c[1]) + u * e + u.orthogonal() * -v) * PXM
func isola_l(s: Dictionary) -> float: return s.get("li", minf(6.0, 2 * s.he - 1.2))
## posti delle pompe lungo un'isola: due se ci stanno
func pompe_isola(s: Dictionary) -> Array: return [-isola_l(s) * .22, isola_l(s) * .22] if isola_l(s) >= 4.6 else [0.0]
func distr_di(x: float, y: float) -> Dictionary:  # la pensilina della mappa che questo distributore sostituisce nel 3D
	for s: Dictionary in DISTR: if Vector2(s.c[0], s.c[1]).distance_to(Vector2(x, y) / PXM) < 6.0: return s
	return {}
func _distributori() -> void:
	for f: F in BLDS: if f.bi == SSEB_BI: _sseb_p = f.pv; _sseb_bb = Rect2(f.bb[0], f.bb[1], f.bb[2] - f.bb[0], f.bb[3] - f.bb[1])
	for i in DISTR.size():
		var s: Dictionary = DISTR[i]; var M: Dictionary = MARCHE[s.m]; var u := Vector2.from_angle(s.a); var li := isola_l(s); var trovato := false
		for p in POIS: if p.c == 3 and s.poi and Vector2(p.x, p.y).distance_to(Vector2(s.poi[0], s.poi[1]) * PXM) < 60: p.n = M.n; p.sigla = s.id; trovato = true
		if not trovato: var c0 := di(s, 0, 0); POIS.append({i = 9000 + POIS.size(), c = 3, n = M.n, t = "", custom = "", x = c0.x, y = c0.y, door = {x = c0.x, y = c0.y, a = 0.0}, _ent = false, sigla = s.id})
		for v: float in s.iso:
			for e: float in s.get("ie", [0.0]):
				ferma(di(s, e, v), li / 2, .45, s.a, .2)
				for k: float in pompe_isola(s): var q := di(s, e + k, v); ferma(q, .42, .3, s.a, 1.75); POMPE.append({x = q.x, y = q.y, d = i})
				for k: float in [-1.0, 1.0]: ferma(di(s, e + k * (li / 2 - .25), v), .16, .16, s.a, 4.5)
		if s.has("ch"): ferma(di(s, s.ch[0], s.ch[1]), s.get("chl", 2.4), s.get("chp", 1.5), s.a, 3.1)
		ferma(di(s, s.to[0], s.to[1]), .5, .15, s.a, 5.5)
		if s.has("lamp"): ferma(di(s, s.lamp[0], s.lamp[1]), .1, .1, 0, 7.0)
		# la stradina di servizio passa sotto o accanto? se no un raccordo fino alla più vicina
		var m := di(s, 0, 0); var bd := INF; var qui := Vector2.ZERO; var w := 0.0
		for f: F in ROADS:
			if f.pr < 2 or m.x < f.bb[0] - 400 or m.x > f.bb[2] + 400 or m.y < f.bb[1] - 400 or m.y > f.bb[3] + 400: continue
			for k in range(2, f.p.size(), 2):
				var z := Geometry2D.get_closest_point_to_segment(m, Vector2(f.p[k - 2], f.p[k - 1]), Vector2(f.p[k], f.p[k + 1])); var d := z.distance_to(m)
				if d < bd: bd = d; qui = z; w = f.w
		if bd > s.hs * PXM + w / 2: DISTR_STRADE[s.id] = [m, qui]
		DECOR.append({x = m.x, y = m.y, r = 400.0, solo3d = true, fisso = true, lo = _piazzale.bind(s)})
		var z := []
		for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: var p := di(s, k[0] * (s.he + 5), k[1] * (s.hs + 3)) / PXM; z.append([p.x - 30000, p.y - 25000])
		_pulito(z); _duro.append(_poli(z)); _piazzali.append(_niente_alberi[-1])
func _piazzale(x: Ctx, s: Dictionary) -> void:
	if DISTR_STRADE.has(s.id): var S: Array = DISTR_STRADE[s.id]; x.stroke_style = "#55565a"; x.line_width = 60; x.cap("butt"); x.begin_path(); x.move_to(S[0].x, S[0].y); x.line_to(S[1].x, S[1].y); x.stroke()
	var c := di(s, 0, 0); var L: float = s.he * 20 + 90; var W_: float = s.hs * 20 + 24
	x.save(); x.translate(c.x, c.y); x.rotate(s.a); x.fill_style = "#4b4d52"; x.fill_rect(-L / 2, -W_ / 2, L, W_)
	x.fill_style = "#a9a7a0"; x.fill_rect(-s.he * 10, -s.hs * 10, s.he * 20, s.hs * 20)
	x.stroke_style = "rgba(0,0,0,.14)"; x.line_width = 1; for i in range(1, int(s.he / 2)): x.stroke_rect(-s.he * 10 + i * 40, -s.hs * 10, .5, s.hs * 20)
	for v: float in s.iso:  # strisce gialle ai lati delle isole
		for e: float in s.get("ie", [0.0]):
			for k: float in [-1.0, 1.0]: x.fill_style = "#e5c33c"; x.fill_rect((e - isola_l(s) / 2) * 10, (v + k * .75) * 10 - .8, isola_l(s) * 10, 1.6)
	x.restore()

# ------------------------------------------------------------------ serbatoio: c.x_.benzina da 0 a 1
var benz := {debito = 0}       # nel salvataggio, campo "benz"
var _mia: E = null             # l'ultima auto guidata: è quella della tanica, del soccorso e del salvataggio
var _prima_piena := false      # salvataggio vecchio: la prima auto parte col pieno
var pieno = null               # rifornimento in corso: {c, pagato, euro, t0, tieni, lib}
var _tossito := 0.0
func benzina_on() -> bool: return bool(ls_get("furo_benzina", true))
func pieno_km(c: E) -> float: return PIENO_KM.get(c.model, PIENO_KM_BASE)
func km_rimasti(c: E) -> float: return benzina_di(c) * pieno_km(c)
func benzina_di(c: E) -> float:
	if not c.x_.has("benzina"): c.x_.benzina = 1.0 if _prima_piena else randf_range(.35, .9); _prima_piena = false
	return c.x_.benzina
func in_missione() -> bool: return SIDE != null or QST != null or (M1_step >= 1 and M1_step < 6)
## ha un serbatoio: solo le auto (non elicotteri e aerei)
func ha_serbatoio(c) -> bool: return c != null and c is E and MODELS.has(c.model) and not c.x_.has("rpm") and not c.x_.has("fly")
func consuma_ora(c: E) -> bool: return benzina_on() and c == player.in_car and not INT and not in_modo() and not in_missione() and not prove.has("prova") and not prove.has("autoprova") and ha_serbatoio(c)
func consuma(c: E, metri: float) -> void:
	var b := benzina_di(c); var k := pieno_km(c); var km := b * k; var dopo := maxf(0, km - metri / 1000.0 * (FORTE if absf(c.sp) > c.max * 2 / 3 else 1.0)); c.x_.benzina = dopo / k
	if km > RISERVA_KM and dopo <= RISERVA_KM: _riserva(c)
	if km > 0 and dopo <= 0: sfx("hurt"); banner("Benzina finita", "Versa la tanica o chiama il soccorso stradale dal cellulare", 3600)
func step_car2(c: E, inp: Dictionary, dt: float) -> void:
	if c.ai == "soccorso": return  # lo muove _soccorso_passo
	if not consuma_ora(c): super(c, inp, dt); return
	_mia = c; var km := km_rimasti(c); var fermo: bool = km <= 0 or (pieno != null and pieno.c == c)
	if fermo and (inp.throttle > 0 or c.sp <= 5): inp = inp.duplicate(); inp.throttle = 0.0  # senza benzina restano sterzo e freni
	elif km < TOSSE_KM and inp.throttle > 0 and fmod(time * 1.7 + sin(time * 5) * .2, 1.0) < .38:
		inp = inp.duplicate(); inp.throttle = 0.0
		if time - _tossito > .55: _tossito = time; tone(70, .09, "sawtooth", .05)
	var x := c.x; var y := c.y; super(c, inp, dt); var m := Vector2(c.x - x, c.y - y).length() / PXM
	if m > 0 and m < 20: consuma(c, m)
func vicino_distr(x: float, y: float) -> Dictionary:
	var b := {}; var bd := INF
	for s: Dictionary in DISTR: var d := di(s, 0, 0).distance_to(Vector2(x, y)); if d < bd: bd = d; b = {s = s, d = d / PXM, x = di(s, 0, 0).x, y = di(s, 0, 0).y}
	return b
func _riserva(c: E) -> void:
	tone(880, .18, "sine", .08); contatto("soccorso"); var v := vicino_distr(c.x, c.y)
	notifica("mappa", "Sei in riserva", "Il distributore più vicino è a %s" % (("%.1f km" % (v.d / 1000)).replace(".", ",") if v.d >= 1000 else "%d m" % roundi(v.d)), "benzina")
func tocca_notifica() -> void:
	if notif and notif.get("arg", "") == "benzina": notif = null; var v := vicino_distr(player.x, player.y); segna(MARCHE[v.s.m].n, "Il distributore più vicino", v.x, v.y); return
	super()
## per l'HUD: [] = niente, altrimenti [barretta 0..44, -1 o i km rimasti × 10 in riserva]
func benzina_hud() -> Array:
	var c = player.in_car
	if not benzina_on() or INT or in_modo() or not ha_serbatoio(c): return []
	var b := benzina_di(c); var km := b * pieno_km(c); return [roundi(b * 44), roundi(km * 10) if km <= RISERVA_KM else -1]
## dove lampeggia la pompa sulle mappe: solo in riserva
func pompa_segno():
	var c = player.in_car if player.in_car else _mia
	if not benzina_on() or in_modo() or not ha_serbatoio(c) or not c.x_.has("benzina") or km_rimasti(c) > RISERVA_KM or (player.in_car == null and Vector2(c.x - player.x, c.y - player.y).length() > 2600): return null
	return vicino_distr(player.x, player.y)
func chiave_mini(lato: float) -> Array:
	var k := super(lato); var v = pompa_segno()
	if v: k.append([v.s.id, int(time * 3) % 2])
	return k
func _pompa_disegna(c: Ctx, x: float, y: float, r: float) -> void:
	if int(time * 3) % 2: c.stroke_style = "#ff9d2e"; c.line_width = 3; c.begin_path(); c.arc(x, y, r * 1.55, 0, PI2); c.stroke()
	c.fill_style = "#ff9d2e"; c.stroke_style = "#111"; c.line_width = 1.5; c.begin_path(); c.arc(x, y, r, 0, PI2); c.fill(); c.stroke(); pompa_icona(c, x, y, r * .62, "#111")
## pompa di benzina stilizzata, alta 2r
func pompa_icona(c: Ctx, x: float, y: float, r: float, col: String) -> void:
	c.fill_style = col; c.fill_rect(x - r * .75, y - r, r * 1.0, r * 2); c.fill_rect(x - r * .95, y + r * .85, r * 1.4, r * .2)
	c.stroke_style = col; c.line_width = maxf(1, r * .2); c.begin_path(); c.move_to(x + r * .25, y); c.line_to(x + r * .6, y); c.line_to(x + r * .6, y + r * .6); c.line_to(x + r * .9, y + r * .6); c.line_to(x + r * .9, y - r * .4); c.line_to(x + r * .55, y - r * .8); c.stroke()
	c.fill_style = "#ff9d2e" if col == "#111" else "rgba(0,0,0,.55)"; c.fill_rect(x - r * .58, y - r * .78, r * .66, r * .55)
func demo_mini(c: Ctx, ox: float, oy: float, sc: float, w: float) -> void:
	super(c, ox, oy, sc, w); var v = pompa_segno()
	if not v: return
	var x: float = (v.x - ox) * sc; var y: float = (v.y - oy) * sc
	if x < 12 or y < 12 or x > w - 12 or y > w - 12: var a := atan2(y - w / 2, x - w / 2); x = w / 2 + cos(a) * (w / 2 - 14); y = w / 2 + sin(a) * (w / 2 - 14)
	_pompa_disegna(c, x, y, 10)
func draw_big(x: Ctx) -> void:
	super(x); var v = pompa_segno()
	if v: _pompa_disegna(x, (v.x - bv.cx) * bv.s + bW / 2, (v.y - bv.cy) * bv.s + bH / 2, 9)

# ------------------------------------------------------------------ alla pompa: si tiene premuto, oppure un tocco per il pieno
func pompa_vicina(x: float, y: float, r: float):
	for p in POMPE: if absf(p.x - x) < r and absf(p.y - y) < r and Vector2(p.x - x, p.y - y).length() < r: return p
	return null
func osp_act() -> bool:
	if INT or not benzina_on() or in_modo(): return super()
	var c = player.in_car
	if c and ha_serbatoio(c):
		if pieno: set_act("FERMA" if not pieno.tieni else "…", _pieno_premi); return true
		if absf(c.sp) < 12 and pompa_vicina(c.x, c.y, 42) != null and benzina_di(c) < .995: set_act("BENZINA", _pieno_premi); return true
	elif not c:
		if player.inv.has("tanica") and _mia and is_instance_valid(_mia) and cars.has(_mia) and benzina_di(_mia) < .995 and Vector2(_mia.x - player.x, _mia.y - player.y).length() < 42: set_act("VERSA", func() -> void: versa_tanica()); return true
		if pompa_vicina(player.x, player.y, 20) != null: set_act("TANICA\n%d €" % TANICA_EURO, func() -> void: compra_tanica()); return true
	return super()
var _dito := false  # il pulsante è sotto il dito: si può tenere premuto (da tastiera E fa sempre il pieno)
func premi(n: String) -> void: _dito = n == "act"; super(n); _dito = false
func _pieno_premi() -> void:
	if pieno: pieno_basta(); return
	var c: E = player.in_car
	if player.money < 1: banner("Non hai soldi", "La benzina si paga mentre si riempie", 1800); sfx("hurt"); return
	c.vx = 0; c.vy = 0; pieno = {c = c, euro = 0.0, tolti = 0, t0 = time, tieni = _dito, da = benzina_di(c)}; sfx("pick")
func rilascia(n: String) -> void:
	super(n)
	if n != "act" or not pieno or not pieno.tieni: return
	if time - pieno.t0 > .35: pieno_basta()
	else: pieno.tieni = false  # un tocco solo: va avanti da sé fino al pieno
func pieno_passo(dt: float) -> void:
	if not pieno: return
	var c: E = pieno.c
	if player.in_car != c or INT or in_modo() or Vector2(c.vx, c.vy).length() > 25: pieno_basta(); return
	var d := minf(dt / PIENO_S, 1.0 - c.x_.benzina); var costo: float = pieno.euro + d * PIENO_EURO; var puoi: float = pieno.tolti + player.money
	if costo > puoi: d = maxf(0, (puoi - pieno.euro) / PIENO_EURO); costo = puoi
	c.x_.benzina = minf(1, c.x_.benzina + d); pieno.euro = costo; var t := ceili(costo - .001); player.money -= t - int(pieno.tolti); pieno.tolti = t  # si paga mentre si riempie, a euro interi
	if int(time * 5) != int((time - dt) * 5): tone(210 + 60 * c.x_.benzina, .05, "triangle", .025)
	if c.x_.benzina >= .9999: c.x_.benzina = 1.0; pieno_basta()
	elif player.money <= 0 and costo >= puoi - .001: pieno_basta()
func pieno_basta() -> void:
	var P = pieno; pieno = null
	if not P or P.tolti <= 0: return
	tel.mov.push_front({n = -int(P.tolti), w = "Benzina", t = ora_txt()}); tel.mov.resize(mini(tel.mov.size(), 20)); sfx("door")
	banner("Pieno fatto" if P.c.x_.benzina >= 1 else "Rifornimento", "%s litri · %d €" % [("%.1f" % (P.euro / LITRO_EURO)).replace(".", ","), P.tolti], 2200); write_save()
func compra_tanica() -> bool:
	if player.inv.has("tanica"): banner("Hai già una tanica", "Si versa stando accanto all'auto", 1600); return false
	if player.money < TANICA_EURO: banner("Non bastano i soldi", "La tanica costa %d €" % TANICA_EURO, 1600); sfx("hurt"); return false
	give_money(-TANICA_EURO, "Tanica di benzina"); add_item("tanica"); banner("Tanica piena", "Versala stando accanto all'auto", 2000); sfx("pick"); write_save(); return true
func versa_tanica() -> bool:
	if not player.inv.has("tanica"): return false
	if _mia == null or not cars.has(_mia) and player.in_car != _mia or Vector2(_mia.x - player.x, _mia.y - player.y).length() > 60: banner("Nessuna auto qui", "La tanica si versa accanto alla tua auto", 1800); return false
	remove_item("tanica"); aggiungi_km(_mia, TANICA_KM); sfx("pick"); banner("Tanica versata", "+%d km" % TANICA_KM, 1800); write_save(); return true
func aggiungi_km(c: E, km: float) -> void: c.x_.benzina = minf(1, benzina_di(c) + km / pieno_km(c))
func use_item(k: String) -> void:
	if k == "tanica": versa_tanica(); return
	super(k)

# ------------------------------------------------------------------ soccorso stradale
var soccorso = null            # {t, c, v (furgone), via: [px], s, fase, esce}
func tel_chiama(chi: String) -> void:
	if chi != "soccorso": super(chi); return
	tel_chiudi(); _recente(chi, "fatta"); chiama_soccorso()
func chiama_soccorso() -> bool:
	if in_modo() or INT: say([["soccorso", "Da lì non la sentiamo bene: ci richiami quando è accanto all'auto."]]); return false
	if soccorso: say([["soccorso", "Siamo già per strada, un attimo di pazienza!"]]); return false
	var c = player.in_car if ha_serbatoio(player.in_car) else _mia
	if c == null or not (cars.has(c) or player.in_car == c) or Vector2(c.x - player.x, c.y - player.y).length() > 2000: say([["soccorso", "Ma l'auto dov'è? Ci richiami quando ce l'ha vicino."]]); return false
	if km_rimasti(c) > RISERVA_KM: say([["soccorso", "Con quella benzina un distributore lo trova da solo, mi creda. Se resta a secco ci chiami."]]); return false
	soccorso = {t = 0.0, c = c, v = null, via = [], s = 0.0, fase = "parte"}
	say([["soccorso", "Soccorso stradale! Arriviamo in un minuto: %d km di benzina, %d €.%s" % [SOCCORSO_KM, SOCCORSO_EURO, "" if player.money >= SOCCORSO_EURO else " Se non ha soldi fa niente, ci paga quando può."]]]); return true
## la strada dell'ultimo pezzo: dal punto della carreggiata più vicino all'auto si torna indietro lungo le strade per `m` metri
func _via_soccorso(c: E, m: float) -> Array:
	var q := Vector2(c.x, c.y); var bd := INF; var b := -1; var bk := 1; var bp := q
	for i in EDGES.size():
		var E_ = EDGES[i]
		if not E_.drive: continue
		var p = E_.p
		for k in range(1, ep_n(E_)):
			var A := ep(E_, 1, k - 1); var B := ep(E_, 1, k); var z := Geometry2D.get_closest_point_to_segment(q, Vector2(A.x, A.y), Vector2(B.x, B.y)); var d := z.distance_squared_to(q)
			if d < bd: bd = d; b = i; bk = k; bp = z
	if b < 0: return [q]
	var out := [bp]; var tot := 0.0; var e := b; var dir := -1 if can_enter([b, 1]) else 1; var k := bk - 1 if dir < 0 else bk; var visti := {b: 1}
	while tot < m * PXM:
		var E_ = EDGES[e]; var n := ep_n(E_); var i := k
		while i >= 0 and i < n and tot < m * PXM: var z := ep(E_, 1, i); var v := Vector2(z.x, z.y); tot += v.distance_to(out[-1]); out.append(v); i += dir
		var nodo: int = E_.b if dir > 0 else E_.a; var poi = null
		for o in ADJ[nodo]: if not visti.has(o[0]) and EDGES[o[0]].drive: poi = o; break
		if poi == null: break
		e = poi[0]; visti[e] = 1; dir = poi[1]; k = 1 if dir > 0 else ep_n(EDGES[e]) - 2
	out.reverse(); return out
func ep_n(E_) -> int: return E_.p.size() / 2 if E_.p is PackedFloat32Array else E_.p.size()
static func lungo(P: Array, s: float) -> Array:  # punto e verso a s px dall'inizio
	for i in range(1, P.size()):
		var L: float = P[i - 1].distance_to(P[i])
		if s <= L or i == P.size() - 1: return [P[i - 1].lerp(P[i], clampf(s / maxf(L, .01), 0, 1)), (P[i] - P[i - 1]).angle()]
		s -= L
	return [P[0], 0.0]
static func lunga(P: Array) -> float:
	var t := 0.0
	for i in range(1, P.size()): t += P[i - 1].distance_to(P[i])
	return t
func _soccorso_passo(dt: float) -> void:
	if not soccorso: return
	var S: Dictionary = soccorso; S.t += dt; var c: E = S.c
	if S.v and player.in_car == S.v: S.v.ai = ""; soccorso = null; return  # il furgone se l'è preso il giocatore
	match S.fase:
		"parte":
			if S.t < SOCCORSO_S: return
			if not cars.has(c) and player.in_car != c: soccorso = null; notifica("telefono", "Soccorso stradale", "Non abbiamo trovato l'auto"); return
			S.via = _via_soccorso(c, 130); S.lung = lunga(S.via); var v := make_car(S.via[0].x, S.via[0].y, 0, "soccorso", "#f2a51e"); v.model = "furgone"; v.x_.soccorso = true; S.v = v; cars.append(v); S.fase = "arriva"; S.s = 0.0
			notifica("telefono", "Soccorso stradale", "Il furgone sta arrivando")
		"arriva":
			var resta: float = S.lung - S.s - 55.0; S.s += clampf(resta * 1.2, 12, 130) * dt; _posa_furgone(S)
			if resta <= 2: S.fase = "versa"; S.t = 0.0; sfx("door")
		"versa":
			S.v.vx = 0; S.v.vy = 0; S.v.sp = 0
			if S.t < 4: return
			aggiungi_km(c, SOCCORSO_KM); var ho := mini(SOCCORSO_EURO, player.money); if ho: give_money(-ho, "Soccorso stradale")
			benz.debito += SOCCORSO_EURO - ho; sfx("pick"); banner("Rifornito", "+%d km%s" % [SOCCORSO_KM, "" if ho == SOCCORSO_EURO else " · restano %d € di debito" % benz.debito], 2600); S.fase = "va"; S.t = 0.0; write_save()
		"va":  # torna indietro in retromarcia fino a sparire dalla vista
			S.s = maxf(0, S.s - 70 * dt); _posa_furgone(S)
			if S.s <= 0 or not cars.has(S.v): cars.erase(S.v); soccorso = null
func _posa_furgone(S: Dictionary) -> void:
	var v: E = S.v; var z := lungo(S.via, S.s); var p: Vector2 = z[0]; v.sp = Vector2(v.x, v.y).distance_to(p) * 60; v.x = p.x; v.y = p.y; v.a = lerp_angle(v.a, z[1], .2) if S.s > 20 else z[1]
	if not cars.has(v): cars.append(v)  # oltre i 260 m le auto spariscono: questa no
func give_money(n: int, why := "") -> void:
	super(n, why)
	if n > 0 and int(benz.debito) > 0 and not in_modo():  # il debito col soccorso si scala dal primo incasso
		var q := mini(benz.debito, mini(n, player.money)); benz.debito -= q; super(-q, "Debito col soccorso stradale"); notifica("soldi", "Soccorso stradale", "Scalati %d €%s" % [q, "" if benz.debito <= 0 else ", ne restano %d" % benz.debito])

# ------------------------------------------------------------------ passo, salvataggio
func osp_tick(dt: float) -> void: super(dt); pieno_passo(dt); _soccorso_passo(dt)
func salva_extra(d: Dictionary) -> void:
	super(d); d.benz = {debito = int(benz.debito)}; var c = player.in_car if ha_serbatoio(player.in_car) else _mia
	if c and not c.police and not INT and (c == player.in_car or cars.has(c)): d.benz.auto = {m = c.model, c = c.color, x = c.x, y = c.y, a = c.a, b = benzina_di(c)}
	elif benz.has("auto"): d.benz.auto = benz.auto
func tel_carica(s: Dictionary) -> void:
	super(s); contatto("soccorso"); pieno = null; soccorso = null; _mia = null; benz = {debito = 0}; var b = s.get("benz"); _prima_piena = not b is Dictionary and s.has("at")  # "at" = salvataggio vero, non una partita nuova
	if b is Dictionary:
		benz.debito = int(b.get("debito", 0))
		if b.get("auto") is Dictionary and b.auto.has_all(["m", "x", "y"]) and MODELS.has(b.auto.m): benz.auto = b.auto
func menu_continua() -> void:
	super(); var z = benz.get("auto")  # l'auto lasciata torna dov'era, col suo serbatoio
	if not z: return
	var c := make_car(float(z.x), float(z.y), float(z.get("a", 0)), "", str(z.get("c", "#8a8f96"))); c.model = z.m; c.x_.benzina = clampf(float(z.get("b", 1)), 0, 1)
	if car_hits(c.x, c.y, c.a): var q := free_spot_near(c.x, c.y); c.x = q.x; c.y = q.y
	cars.append(c); _mia = c
func dopo_core() -> void:
	super(); SPEAKERS.soccorso = {n = "Soccorso stradale", c = "#f2a51e"}
	ITEMS.tanica = {n = "Tanica di benzina", ic = "⛽", d = "%d km. Si versa stando accanto all'auto." % TANICA_KM, use = true}; _distributori()
## nel 3D al posto del palazzo B1550 c'è il distributore di San Sebastiano
const SSEB_BI := 1550
var _sseb_p := PackedVector2Array(); var _sseb_bb := Rect2()
func solid_at(x: float, y: float, car := false) -> bool:
	if _t3d and _sseb_bb.has_point(Vector2(x, y)) and Geometry2D.is_point_in_polygon(Vector2(x, y), _sseb_p): return _solo_ferma(x, y)
	return super(x, y, car)
## il piazzale è asfalto: le auto ci passano anche dove la mappa aveva bosco o prato
func car_blocked(x: float, y: float) -> bool:
	if _t3d and not INT:
		for z in _piazzali: if (z[0] as Rect2).has_point(Vector2(x, y)) and Geometry2D.is_point_in_polygon(Vector2(x, y), z[1]): return solid_at(x, y, true)
	return super(x, y)
func in_piazzale(x: float, y: float) -> bool: return _piazzali.any(func(z) -> bool: return (z[0] as Rect2).has_point(Vector2(x, y)) and Geometry2D.is_point_in_polygon(Vector2(x, y), z[1]))
var _piazzali: Array = []      # [riquadro, contorno] in px
func _solo_ferma(x: float, y: float) -> bool:
	for o: Array in _qs.get(Vector2i(floori(x / Q_CEL), floori(y / Q_CEL)), []):
		var dx: float = x - o[0]; var dy: float = y - o[1]
		if absf(dx * o[2] + dy * o[3]) < o[4] and absf(dy * o[2] - dx * o[3]) < o[5]: SOLID_H = o[6]; SOLID_HARD = true; return true
	return false
func _cel_bit(x: float, y: float) -> int: return 0 if _t3d and _sseb_bb.grow(20).has_point(Vector2(x, y)) else super(x, y)
