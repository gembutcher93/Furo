extends "res://scripts/g/g2_persone.gd"
## interior.js della web app: studio Podere 173 dalla planimetria, vita nello studio, porte dei locali sulla mappa,
## servizi dentro i locali, entrata e uscita, parcheggio sotterraneo di piazza Cantareddu.
## Gli interni sono dizionari come gli oggetti JS (floors, walls, solids, chairs, door, spawn, npcs, svc).

const IK := 0.388
static func IP(x: float, y: float) -> Array: return [(x - 178) * IK, (y - 275) * IK]
static func IR(x0: float, y0: float, x1: float, y1: float) -> Array:
	var a := IP(x0, y0); var b := IP(x1, y1)
	return [a[0], a[1], b[0] - a[0], b[1] - a[1]]

var STAFF_LOOK := {
	gem = {sex = "m", hs = "tirati", style = 7, skin = 1, hairHex = "#0b0909", beard = "corta", glasses = 1, septum = 1, plugs = 1, tattoo = "mani", shirtHex = "#f3f1ec", top = "maglietta", jersey = "666", trim = "#6d1a24", pantsHex = "#141414", width = .97, h = 1.07},
	luca = {sex = "m", hs = "sfumati", style = 8, skin = 1, hairHex = "#2a1d14", beard = "curata", tattoo = "blackwork", shirtHex = "#161616", print = "#c0392b", top = "maglietta", pantsHex = "#24262b", workGloves = "#141418", width = 1.06, arm = 1.2},
	vicky = {sex = "f", hs = "lunghiLisci", style = 2, skin = 0, hairHex = "#0e0c0c", lip = 1, nose = 1, rings = 1, forehead = 1, shirtHex = "#121212", top = "maglietta", pantsHex = "#141414", width = .86, h = .93},
	aldo = {sex = "m", hs = "pelato", style = 5, skin = 1, hairHex = "#d9b99a", shirtHex = "#2b2b30", top = "maglietta", pantsHex = "#2f3d5c", width = 1.08, arm = 1.15}}
var GEM: Dictionary
var VICKY: Dictionary
var LUCA: Dictionary
var ALDO: Dictionary
var STAFF: Array = []
var CLIENT: Dictionary
var STUDIO_INT: Dictionary
var GARAGE: Dictionary
var int_return := {}
var interno: Node2D
var xi: Ctx  # disegno degli interni

func client(x: float, y: float, a: float) -> Dictionary:
	var p := IP(x, y)
	return {x = p[0], y = p[1], a = a, seated = true, lying = true, walk = 0.0,
		look = {skin = int(randf() * 5), hair = int(randf() * 6), style = int(randf() * 5), width = 1, shirtHex = pick(["#7a8fa3", "#b8312f", "#e0a526", "#2f7d4f", "#f2f0ea"]), pants = 1}}

func dopo_core() -> void:
	super()
	GEM = {x = 0.0, y = 0.0, a = 0.0, walk = 0.0, look = STAFF_LOOK.gem, name = "Gem", id = "gem", home = "G"}
	VICKY = {x = 0.0, y = 0.0, a = 0.0, walk = 0.0, look = STAFF_LOOK.vicky, name = "Vicky", id = "vicky", home = "V"}
	LUCA = {x = 0.0, y = 0.0, a = 0.0, walk = 0.0, look = STAFF_LOOK.luca, name = "Luca", id = "luca", home = "L"}
	ALDO = {x = 0.0, y = 0.0, a = 0.0, walk = 0.0, look = STAFF_LOOK.aldo, name = "Aldo", id = "aldo", home = "A", seated = true}
	STAFF = [GEM, VICKY, LUCA, ALDO]
	CLIENT = client(442, 606, -PI / 2)  # 0.13.3: testa sul cuscino (in alto e a sinistra), prima erano al contrario
	STUDIO_INT = {name = "Studio Podere 173", studio = true, w = (460 - 178) * IK, h = (1162 - 275) * IK,
		floors = [{r = IR(178, 275, 460, 852), c = "#c9c6bf", tile = 14}, {r = IR(178, 862, 460, 1162), c = "#6b4a33", wood = true}, {r = IR(178, 275, 332, 462), c = "#e4e7ea", tile = 8}],
		walls = [IR(178, 456, 332, 464), IR(326, 275, 334, 400), IR(178, 384, 250, 390), IR(178, 848, 332, 862), IR(402, 848, 460, 862)],
		solids = [{r = IR(202, 303, 228, 339), k = "wc"}, {r = IR(275, 300, 311, 323), k = "wc"},
			{r = IR(428, 318, 460, 428), k = "madia", c = "#8a6a48", l = "Madia"},
			{r = IR(434, 436, 460, 474), k = "lavandino", l = "Lavandino"},
			{r = IR(178, 508, 296, 552), k = "lettino", l = "Postazione Gem"},
			{r = IR(424, 546, 460, 670), k = "lettino", l = "Postazione Vicky"},
			{r = IR(178, 810, 292, 852), k = "lettino", l = "Postazione Luca"},
			{r = IR(440, 498, 462, 542), k = "carrello"}, {r = IR(178, 573, 200, 612), k = "carrello"}, {r = IR(178, 740, 200, 786), k = "carrello"},
			{r = IR(410, 866, 456, 910), k = "frigo", c = "#d9dde2", l = "Frigo"},
			{r = IR(214, 900, 300, 990), k = "reception", l = "Reception"},
			{r = IR(178, 1003, 210, 1078), k = "libri", c = "#5a4030", l = "Libri"},
			{r = IR(178, 1085, 220, 1158), k = "dispensa", c = "#7c7f86", l = "Dispensa"},
			{r = IR(412, 925, 462, 1078), k = "divano", c = "#2b2b30", l = "Divano"},
			{r = IR(428, 1118, 460, 1158), k = "teca", c = "#9fd3e6", l = "Teca"}],
		chairs = [IP(196, 892), IP(196, 945), IP(318, 975), IP(262, 1030)],
		door = {x = IP(337, 1162)[0], w = (420 - 255) * IK}, spawn = IP(366, 1120),
		npcs = [client(237, 530, PI), CLIENT, client(235, 831, PI), GEM, VICKY, LUCA, ALDO], svc = []}
	for k in SN: SN[k] = IP(SN[k][0], SN[k][1])
	for e in "H-G H-V H-L H-S H-Dn Dn-Ds Ds-A0 A0-A Ds-F Ds-R Ds-P0 P0-P1 P0-P2 P0-P3".split(" "):
		var ab := e.split("-")
		if not SADJ.has(ab[0]): SADJ[ab[0]] = []
		if not SADJ.has(ab[1]): SADJ[ab[1]] = []
		SADJ[ab[0]].append(ab[1]); SADJ[ab[1]].append(ab[0])
	STN = {G = {a = -PI / 2, occ = GEM}, V = {a = 0.0, occ = VICKY}, L = {a = PI / 2, occ = LUCA}}
	studio_reset()
	_garage()

# ------------------------------------------------------------------ vita nello studio
var SN := {H = [340, 690], S = [415, 455], Dn = [367, 835], Ds = [367, 878], A0 = [205, 872], A = [196, 892], F = [392, 888], R = [300, 1000], P0 = [392, 995], P1 = [436, 955], P2 = [436, 1000], P3 = [436, 1045], G = [240, 578], V = [395, 610], L = [235, 787]}
var SADJ := {}
var STN := {}
const LINES := {
	gem = ["Oh amico! Non toccare la macchinetta, è carica.", "Se qualcuno chiede, io oggi ho tatuato e basta. Tutto il giorno.", "Hai visto qualcosa di strano in giro? Dopo me lo racconti… piano.", "Questa linea deve venire dritta. Come le cose che diciamo noi."],
	luca = ["Benvenuto al Podere! Qui l'unica cosa che punge è l'ago.", "Vuoi un tatuaggio? Per te sconto amici: paghi doppio!", "Tranquillo, il cliente non sente niente… quasi niente.", "Io? Io non so niente di niente. Sono solo un tatuatore bellissimo.", "Se vedi Aldo digli che il caffè oggi lo offre lui. L'ha promesso!"],
	vicky = ["Ciao. Non guardare il disegno, è una sorpresa.", "Shh… sto facendo le linee.", "Certe cose si dicono solo a voce bassa.", "Ti starebbe bene una maschera, sai? Così… per dire."],
	aldo = ["Buongiorno! Hai appuntamento? No? Allora sei dei nostri.", "Il telefono squilla sempre quando non ci sono io.", "Io qui vedo tutto e non dico niente.", "Ti faccio un caffè? Così parliamo… di tatuaggi, ovviamente."]}
const CHATS := [["Chi ha finito il nero un'altra volta?", "Non io, giuro."], ["Stanotte ci sei?", "Shh. Qui si parla di tatuaggi."], ["Hai visto chi girava in piazza ieri?", "Visto. Dopo ne parliamo, non qui."],
	["Il cliente delle cinque ha spostato.", "Meglio. Abbiamo… altro da fare."], ["Mi passi le cartucce?", "Prendi, ma stavolta riportale!"], ["Bella quella linea.", "Dritta. Come noi."]]
const HUSH := ["…", "Ehm. Parlavamo di aghi.", "Ciao! Niente, niente.", "Tutto tranquillo, eh."]
func spath(a: String, b: String) -> Array:
	var prev := {a: null}; var q: Array = [a]
	while q.size():
		var n: String = q.pop_front()
		if n == b: break
		for m in SADJ[n]:
			if not prev.has(m): prev[m] = n; q.append(m)
	var r: Array = []
	var n = b
	while n != a and n != null: r.push_front(n); n = prev.get(n)
	return r
func s_go(s: Dictionary, node: String, act: String, dur: float, with_ = null) -> void:
	if STN.has(s.home) and STN[s.home].occ == s and s.node == s.home: STN[s.home].occ = null
	s.path = []
	for k in spath(s.node, node): s.path.append({x = SN[k][0], y = SN[k][1]})
	s.dest = node; s.act = act; s.t = dur; s.with = with_; s.seated = false; s.chat = null
	if with_ and s.path.size():
		var p: Dictionary = s.path[s.path.size() - 1]; var dx: float = SN.H[0] - p.x; var dy: float = SN.H[1] - p.y; var L := Vector2(dx, dy).length()
		if L == 0: L = 1
		p.x += dx / L * 11; p.y += dy / L * 11
func s_bub(s: Dictionary, t: String, d := 3.2) -> void: s.bub = t; s.bubT = d
func s_chat(s: Dictionary, p: Dictionary) -> void: s.chat = {p = p, c = pick(CHATS), k = 0, tt = 0.0}; p.talkTo = s
func studio_reset() -> void:
	for s in STAFF:
		s.node = s.home; s.x = SN[s.home][0]; s.y = SN[s.home][1]; s.path = []; s.act = "reception" if s == ALDO else "lavoro"
		s.t = 3 + randf() * 12; s.cd = 2 + randf() * 4; s.bub = null; s.bubT = 0.0; s.chat = null; s.with = null; s.talkTo = null; s.dest = s.home
	for k in STN:
		for s in [GEM, VICKY, LUCA]:
			if s.home == k: STN[k].occ = s
	ALDO.seated = true
func studio_next(s: Dictionary) -> void:
	var r := randf()
	var R := func(a: float, b: float) -> float: return a + randf() * (b - a)
	if s == ALDO:
		if s.act == "tatua": return
		if s.act != "reception": s_go(s, "A", "reception", R.call(15, 28)); return
		var busy: Array = []
		for o in [GEM, VICKY, LUCA]:
			if o.act == "lavoro" and o.path.is_empty() and o.node == o.home: busy.append(o)
		if r < .45 and busy.size():
			var o: Dictionary = pick(busy); s_go(s, o.home, "aiuto", R.call(5, 8), o); return
		if r < .6: s_go(s, "F", "frigo", R.call(3, 5)); return
		s.t = R.call(10, 20); return
	if s.act != "lavoro":
		var st: Dictionary = STN[s.home]
		if st.occ == ALDO: s_go(ALDO, "A", "reception", R.call(15, 25)); s_bub(ALDO, "Ecco, te l'ho tenuta calda!")
		st.occ = s; s_go(s, s.home, "lavoro", R.call(14, 28)); return
	var mate = VICKY if s == GEM else (GEM if s == VICKY else null)
	if mate and r < .1 and mate.act == "lavoro" and mate.path.is_empty() and mate.node == mate.home:
		var h: String = s.home; s.home = mate.home; mate.home = h; STN[s.home].occ = s; STN[mate.home].occ = mate
		s_go(s, s.home, "lavoro", R.call(14, 28)); s_go(mate, mate.home, "lavoro", R.call(14, 28)); STN[s.home].occ = s; STN[mate.home].occ = mate; s_bub(s, "Scambiamo? Lì c'è più luce."); return
	if r < .3: s_go(s, "S", "lavandino", R.call(4, 7)); return
	if r < .48: s_go(s, "F", "frigo", R.call(3, 5)); return
	if r < .62 and ALDO.act == "reception" and ALDO.path.is_empty(): s_go(s, "R", "reception", R.call(5, 8), ALDO); return
	var others: Array = []
	for o in [GEM, VICKY, LUCA]:
		if o != s and o.act == "lavoro" and o.path.is_empty() and o.node == o.home: others.append(o)
	if r < .82 and others.size():
		var o: Dictionary = pick(others); s_go(s, o.home, "chiacchiera", R.call(5, 8), o); return
	var ps: Array = []
	for k in ["P1", "P2", "P3"]:
		var busy := false
		for o in STAFF:
			if o.dest == k and o.act == "pausa": busy = true
		if not busy: ps.append(k)
	if ps.is_empty(): ps = ["P1"]
	s_go(s, pick(ps), "pausa", R.call(14, 22))
	if ALDO.act == "reception" and ALDO.path.is_empty() and randf() < .7: STN[s.home].occ = ALDO; s_go(ALDO, s.home, "tatua", 999)
func studio_update(dt: float) -> void:
	if dlg_open: return
	var mission := MISS.size() and (m1_step() == 1 or m1_step() == 5)
	for s in STAFF:
		if s.bubT > 0:
			s.bubT -= dt
			if s.bubT <= 0: s.bub = null
		s.cd -= dt
		var pd := Vector2(player.x - s.x, player.y - s.y).length()
		if s.path.size():
			var p: Dictionary = s.path[0]; var dx: float = p.x - s.x; var dy: float = p.y - s.y; var L := Vector2(dx, dy).length(); var v := 32 * dt
			s.a = atan2(dy, dx); s.walk += dt * 11
			if L <= v:
				s.x = p.x; s.y = p.y; s.path.pop_front()
				if s.path.is_empty():
					s.node = s.dest; s.walk = 0.0
					if s.act == "pausa" or (s == ALDO and s.act == "reception"): s.seated = true
					if s.with and (s.act == "chiacchiera" or s.act == "aiuto" or s.act == "reception"): s_chat(s, s.with)
			else: s.x += dx / L * v; s.y += dy / L * v
			continue
		var w = s.with
		if not w and s.get("talkTo") and s.talkTo.chat and s.talkTo.chat.p == s: w = s.talkTo
		var a: float
		if s.get("talkTo") and w == s.talkTo: a = atan2(w.y - s.y, w.x - s.x)
		elif s.act == "lavoro" or s.act == "tatua": a = STN[s.node].a + sin(time * 1.7 + s.x) * .18 if STN.has(s.node) else 0.0
		elif s.act == "pausa": a = PI
		elif s == ALDO and s.act == "reception": a = PI / 4
		elif w: a = atan2(w.y - s.y, w.x - s.x)
		else: a = 0.0
		if pd < 40 and not (s.act == "lavoro" and pd > 26): a = atan2(player.y - s.y, player.x - s.x)
		s.a = a
		if s.chat:
			var c: Dictionary = s.chat; c.tt -= dt
			if pd < 40 or Vector2(player.x - c.p.x, player.y - c.p.y).length() < 40:
				if not c.get("hushed"): c.hushed = 1; s_bub(s, pick(HUSH), 2.5); c.p.a = atan2(player.y - c.p.y, player.x - c.p.x)
			elif c.tt <= 0 and c.k < 2: s_bub(c.p if c.k else s, c.c[c.k], 2.6); c.k += 1; c.tt = 2.8
		elif pd < 38 and s.cd <= 0 and not s.bub and not (s == GEM and mission): s_bub(s, pick(LINES[s.id]), 3.6); s.cd = 12
		s.t -= dt
		if s.t <= 0: studio_next(s)
func draw_bubbles(x: Ctx) -> void:
	x.font("600 5.5px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1
	for s in STAFF:
		if not s.bub or testo3d(s.bub, s.x, s.y): continue
		var w := x.measure_text(s.bub) + 8; var bx := clamp_(s.x, w / 2 + 2, INT.w - w / 2 - 2); var y: float = s.y - 24
		x.global_alpha = minf(1, s.bubT * 3); x.fill_style = "rgba(250,247,240,.95)"; rrc(x, bx - w / 2, y - 6, w, 12, 4)
		x.begin_path(); x.move_to(s.x - 3, y + 5); x.line_to(s.x + 3, y + 5); x.line_to(s.x, y + 10); x.fill()
		x.fill_style = "#1b1b1e"; x.fill_text(s.bub, bx, y + .5); x.global_alpha = 1

# ------------------------------------------------------------------ porte in mappa
func enterable(p: Dictionary) -> bool:
	return p.get("custom", "") != "" or p.c == 0 or p.c == 1 or p.c == 2 or (p.c == 4 and p.n.to_lower().contains("farmac"))
func nearest_road_point(x: float, y: float):
	var best = null; var bd := 420.0 * 420.0
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			for f: F in cell_l(2, gi(floori(x / CS) + ox, floori(y / CS) + oy)):
				if f.pr == 0: continue
				var p := f.p
				for i in range(2, p.size(), 2):
					var ax := p[i - 2]; var ay := p[i - 1]; var dx := p[i] - ax; var dy := p[i + 1] - ay; var L := dx * dx + dy * dy
					if L == 0: L = 1
					var t := clamp_(((x - ax) * dx + (y - ay) * dy) / L, 0, 1)
					var qx := ax + t * dx; var qy := ay + t * dy; var d := (qx - x) ** 2 + (qy - y) ** 2
					if d < bd: bd = d; best = [qx, qy]
	return best
func door_of(p: Dictionary):
	if p.has("door"): return p.door
	var r = nearest_road_point(p.x, p.y)
	if not r: p.door = null; return null
	var dx: float = r[0] - p.x; var dy: float = r[1] - p.y; var L := Vector2(dx, dy).length()
	if L == 0: L = 1
	var x: float = p.x; var y: float = p.y
	var s := 0.0
	while s < L:
		x = p.x + dx / L * s; y = p.y + dy / L * s
		if not solid_at(x, y) and not solid_at(x + dx / L * 8, y + dy / L * 8): break
		s += 6
	p.door = {x = x, y = y, a = atan2(dy, dx)}
	return p.door
## 0.13.2: con la città 3D accesa vale la porta 3D (davanti al muro), se c'è; altrimenti il punto 2D
func porta_vera(p: Dictionary):
	if citta3d > 0 and p.has("door3d"): return p.door3d
	return door_of(p)
func near_door():
	if INT or player.in_car: return null
	if Vector2(player.x - STUDIO.x, player.y - STUDIO.y).length() < 34: return {kind = "studio"}
	if citta3d > 0 and STUDIO_3D.size() and Vector2(player.x - STUDIO_3D.x, player.y - STUDIO_3D.y).length() < 30: return {kind = "studio"}
	for p in POIS:
		if absf(p.x - player.x) > 500 or absf(p.y - player.y) > 500 or not enterable(p): continue  # G0.12: la distanza prima (enterable costava)
		var d = porta_vera(p)
		if d and Vector2(player.x - d.x, player.y - d.y).length() < 30: return {kind = "poi", p = p}
	return null
func enter_door(d) -> void:
	if d.kind == "studio":
		var s3: bool = citta3d > 0 and STUDIO_3D.size() > 0
		enter_interior(STUDIO_INT, {x = STUDIO_3D.x if s3 else STUDIO.x, y = STUDIO_3D.y if s3 else STUDIO.y}); return
	var p: Dictionary = d.p
	if not p.get("int"): p.int = make_shop_interior(p)
	var pv = porta_vera(p)
	enter_interior(p.int, {x = pv.x, y = pv.y})
const DCOL := ["#c0392b", "#e67e22", "#2c5aa0", "#888", "#2f9e57"]
## 0.13.3: col 3D le porte a terra stanno nelle piastrelle (solo quelle senza porta 3D) e qui restano i nomi dei locali vicini;
## l'elenco dei vicini si rifà ogni 10 m
var _porte_vic: Array = []; var _porte_da := Vector2.INF
func _porte_3d() -> void:
	var p0 := Vector2(player.x, player.y)
	if p0.distance_squared_to(_porte_da) > 10000.0:
		_porte_da = p0; _porte_vic.clear()
		for p in POIS:
			if absf(p.x - p0.x) > 900 or absf(p.y - p0.y) > 900 or not enterable(p): continue
			var d = p.door3d if p.has("door3d") else door_of(p)
			if d and Vector2(d.x, d.y).distance_to(p0) < 380: _porte_vic.append([p, Vector2(d.x, d.y), 3.6 if p.has("door3d") else 2.7])
	for v in _porte_vic:
		if p0.distance_squared_to(v[1]) < 67600.0: testo3d(v[0].n, v[1].x, v[1].y, "insegna", "", v[2])
func prepara_suolo(r: Rect2, fine: int) -> bool:
	if not super(r, fine): return false
	for p in POIS:
		if not r.grow(400).has_point(Vector2(p.x, p.y)) or not enterable(p): continue
		if p.has("door3d"):
			if p.has("door_it") and p.door_vis: p.door_vis = false; RenderingServer.canvas_item_set_visible(p.door_it, false)
			continue
		var d = door_of(p)
		if d and not p.has("door_it"):
			p.door_it = _fisso(Z_PAV, 3, func(xf: Ctx) -> void: _porta(xf, p, d)); p.door_vis = true; suolo3d.sporca(_quadro(d.x, d.y, 20))
			if Time.get_ticks_usec() > fine: return false
	return true
func draw_doors(x: Ctx) -> void:
	if vista3d.has_area(): _porte_3d(); return
	if cam_z < 0.35: return
	x.text_align = 1; x.text_baseline = 1
	for p in POIS:
		if absf(p.x - cam_x) > 1400 or absf(p.y - cam_y) > 1400 or not enterable(p): continue
		var d = door_of(p)
		if not d: continue
		# G0.12: la porta si disegna una volta sola (elemento fisso): ridisegnarle tutte a ogni fotogramma costava 2–3 ms
		if not p.has("door_it"): p.door_it = _fisso(Z_PAV, 3, func(xf: Ctx) -> void: _porta(xf, p, d)); p.door_vis = true
		var v3: bool = citta3d > 0 and p.has("door3d")  # 0.13.2: col 3D la porta è un oggetto vero, a terra non si disegna
		if p.door_vis == v3: p.door_vis = not v3; RenderingServer.canvas_item_set_visible(p.door_it, not v3)
		if v3: d = p.door3d
		if Vector2(d.x - player.x, d.y - player.y).length() < 260 and not testo3d(p.n, d.x, d.y, "insegna", "", 3.6 if v3 else 2.7):  # 0.13.1: col 3D dritta sopra la porta
			x.font("700 9px Rubik, sans-serif"); x.line_width = 3; x.stroke_style = "rgba(0,0,0,.8)"; x.stroke_text(p.n, d.x, d.y - 16); x.fill_style = "#fff"; x.fill_text(p.n, d.x, d.y - 16)

func _porta(x: Ctx, p: Dictionary, d: Dictionary) -> void:
	x.save(); x.translate(d.x, d.y); x.rotate(d.a + PI / 2); x.fill_style = "rgba(0,0,0,.35)"; x.fill_rect(-9, -3, 18, 8); x.fill_style = "#4a3424"; x.fill_rect(-8, -4, 16, 7)
	x.fill_style = DCOL[p.c] if p.c < DCOL.size() else "#555"; x.fill_rect(-11, -9, 22, 5); x.fill_style = "rgba(255,255,255,.55)"
	var k := -9
	while k < 10: x.fill_rect(k, -9, 2, 5); k += 4
	x.restore()

# ------------------------------------------------------------------ servizi dentro i locali
func near_service():
	if not INT: return null
	for s in INT.svc:
		if Vector2(player.x - s.x, player.y - s.y).length() < 26: return s
	return null
func use_service(s) -> void:
	if s.get("job"): start_job(s); return
	s.k = 0 if not s.has("k") else (s.k + 1) % s.items.size()
	var it: Dictionary = s.items[s.k]
	if player.money < it.p: banner("Non bastano i soldi", it.n + " costa " + ("%.2f" % it.p).replace(".", ",") + " €", 1800); sfx("hurt"); return
	if it.get("item"): give_money(-it.p, it.n); add_item(it.item); sfx("pick"); banner(it.n, "Messo nello zaino", 1400); return
	if it.get("look"):
		give_money(-it.p, it.n); var L: Dictionary = player.look
		if it.look == "shirt": L.shirt = (int(L.get("shirt", 0)) + 1 + int(randf() * (CLOTHES.size() - 1))) % CLOTHES.size(); L.erase("shirtHex")
		if it.look == "pants": L.pants = (int(L.get("pants", 0)) + 1 + int(randf() * (PANTS.size() - 1))) % PANTS.size(); L.erase("pantsHex")
		if it.look == "hair": L.erase("hs"); L.style = (int(L.get("style", 0)) + 1 + int(randf() * (HAIRSTYLES.size() - 1))) % HAIRSTYLES.size()
		look_changed(L); sfx("pick"); banner("Look nuovo", it.n, 1400); write_save(); return
	if player.hp >= 100 and it.hp < 100: banner("Sei già in forma", "Torna quando ti serve", 1500); return
	give_money(-it.p, it.n); player.hp = minf(100, player.hp + it.hp); sfx("pick")

# ------------------------------------------------------------------ entrata, uscita, aggiornamento
func in_car_rect(c: E, x: float, y: float, pad: float) -> bool:
	var m: Array = MODELS.get(c.model, MODELS.panda); var dx := x - c.x; var dy := y - c.y; var ca := cos(c.a); var sa := sin(c.a)
	return absf(dx * ca + dy * sa) < m[0] / 2.0 + pad and absf(-dx * sa + dy * ca) < m[1] / 2.0 + pad
var senza_npc := false  # 0.14.0: nelle risse la gente si muove guardando solo muri e mobili
func int_free(x: float, y: float, r: float, for_car := false) -> bool:
	var I: Dictionary = INT
	if x - r < 0 or x + r > I.w or y - r < 0: return false
	if I.has("cars"):
		for c in I.cars:
			if c != player.in_car and in_car_rect(c, x, y, 1.0 if for_car else r): return false
	if y + r > I.h:
		var d: Dictionary = I.door
		if not (x - r > d.x - d.w / 2 and x + r < d.x + d.w / 2): return false
	for s in I.solids:
		var q: Array = s.r
		if x + r > q[0] and x - r < q[0] + q[2] and y + r > q[1] and y - r < q[1] + q[3]: return false
	for w in I.walls:
		if x + r > w[0] and x - r < w[0] + w[2] and y + r > w[1] and y - r < w[1] + w[3]: return false
	if not for_car:
		if senza_npc: return true
		for n in I.npcs:
			if not n.get("seated") and not n.get("rissa") and not n.get("fuori") and Vector2(x - n.x, y - n.y).length() < r + 6: return false
	return true
## punto di comparsa sicuro dentro un interno (0.27): il punto libero più vicino da cui si arriva a piedi all'uscita
## (ricerca su una griglia di 6 px partendo dalla porta). Le stanze senza porta cercano solo un punto libero
func int_safe_spot(x: float, y: float, r := 10.0) -> Vector2:
	var I: Dictionary = INT; var g := 6; var nx := ceili(I.w / g); var ny := ceili(I.h / g) + 1
	var seen := PackedByteArray(); seen.resize(nx * ny); var q: Array[int] = []
	var ok := func(i: int, j: int) -> bool: return int_free(i * g + g / 2.0, j * g + g / 2.0, r)
	if not I.get("garage") and I.get("door") and I.door.w > 0:
		for i in nx:
			if ok.call(i, ny - 1): seen[(ny - 1) * nx + i] = 1; q.append((ny - 1) * nx + i)
	if q.is_empty():
		if int_free(x, y, r): return Vector2(x, y)
		var d := 6.0
		while d < 400:
			var a := 0.0
			while a < 6.283:
				var px := x + cos(a) * d; var py := y + sin(a) * d
				if int_free(px, py, r): return Vector2(px, py)
				a += .3
			d += 6
		return Vector2(x, y)
	var best := q[0]; var bd := 1e18; var h := 0
	while h < q.size():
		var c := q[h]; var i := c % nx; var j := c / nx; var cx := i * g + g / 2.0; var cy := j * g + g / 2.0; var dd := (cx - x) ** 2 + (cy - y) ** 2
		if dd < bd: bd = dd; best = c
		for o in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
			var a: int = i + o[0]; var b: int = j + o[1]
			if a < 0 or b < 0 or a >= nx or b >= ny: continue
			var k := b * nx + a
			if not seen[k] and ok.call(a, b): seen[k] = 1; q.append(k)
		h += 1
	if int_free(x, y, r) and bd < g * g: return Vector2(x, y)
	return Vector2((best % nx) * g + g / 2.0, (best / nx) * g + g / 2.0)
func enter_interior(I: Dictionary, out_pos: Dictionary) -> void:
	if player.in_car: return
	int_return = out_pos; INT = I; var sp := int_safe_spot(I.spawn[0], I.spawn[1]); player.x = sp.x; player.y = sp.y; player.a = -PI / 2
	cam_x = player.x; cam_y = player.y; sfx("door"); show_district(I.name)
	if I.get("talk") and not I.get("talked"):
		I.talked = true
		get_tree().create_timer(0.5).timeout.connect(func() -> void: say(I.talk))
func exit_interior() -> void:
	var was_g: bool = INT != null and INT.get("garage", false)
	INT = null
	if was_g and player.in_car:
		var c: E = player.in_car; c.x = int_return.x; c.y = int_return.y; c.a = int_return.a; c.vx = cos(c.a) * 60; c.vy = sin(c.a) * 60; c.lv = -1; c.br = null; cars.append(c)
		player.x = c.x; player.y = c.y; player.a = c.a; cam_x = c.x; cam_y = c.y; cur_district = district_at(player.x, player.y); show_district(cur_district); return
	var p := free_spot_near(int_return.x, int_return.y); player.x = p.x; player.y = p.y; player.a = int_return.a if was_g else PI / 2; cam_x = player.x; cam_y = player.y; sfx("door")
	cur_district = district_at(player.x, player.y); show_district(cur_district)
func update_interior(dt: float) -> void:
	time += dt
	if player.in_car:
		var c: E = player.in_car; step_car(c, player_car_input(c), dt); player.x = c.x; player.y = c.y; player.a = c.a
	else: step_foot(dt)
	story_update(dt)
	if not INT: return
	if INT == STUDIO_INT: studio_update(dt)
	else:
		for n in INT.npcs:
			if not n.get("seated") and not n.get("route") and not n.get("rissa") and Vector2(player.x - n.x, player.y - n.y).length() < 90: n.a = atan2(player.y - n.y, player.x - n.x)
	check_stairs()
	if INT.door.w > 0 and player.y > INT.h + 4: exit_interior(); return
	if INT.get("garage"):
		var tg: E = player.in_car if player.in_car else player; var k := minf(1, dt * 4.5); var zt := base_z * user_zoom * (1.1 if player.in_car else 1.6)
		cam_x += (tg.x - cam_x) * k; cam_y += (tg.y - cam_y) * k; cam_z += (zt - cam_z) * minf(1, dt * 2); return
	int_cam(dt)
## la camera segue sempre il personaggio (0.27): stanza più piccola dello schermo → centrata, più grande → segue fermandosi ai bordi.
## Appena entrati (o dopo un salto) parte già al suo posto
var cam_int = null
var cam_t := 0.0
func int_cam(dt: float) -> void:
	var fit_z := minf(W / (INT.w + 60), H / 170) * user_zoom; var snap: bool = cam_int != INT or time - cam_t > .5
	cam_int = INT; cam_t = time
	if snap: cam_z = fit_z
	else: cam_z += (fit_z - cam_z) * minf(1, dt * 4)
	var k := 1.0 if snap else minf(1, dt * 4.5)
	cam_x += (int_cam_axis(player.x, INT.w, W, -30, 30) - cam_x) * k; cam_y += (int_cam_axis(player.y, INT.h, H, -30, 40) - cam_y) * k
	if vista3d.has_area(): cam_x = player.x; cam_y = player.y  # città 3D (G0.11): anche dentro il personaggio sta al centro
func int_cam_axis(p: float, lun: float, scr: float, m0: float, m1: float) -> float:
	var h := scr / (2 * cam_z); var lo := h + m0; var hi := lun - h + m1
	return (m0 + lun + m1) / 2 if lo >= hi else clampf(p, lo, hi)

func attach_moduli() -> void:
	super()
	interno = Node2D.new(); interno.name = "Interno"; interno.z_index = -40; interno.z_as_relative = false; interno.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mondo.add_child(interno)
	# G0.6: tre strati fissi (disegnati una volta per stanza) alternati a tre dinamici, nello stesso ordine di prima
	var mk := func(i: int) -> Ctx:
		var r := Ctx.nuovo_item(); RenderingServer.canvas_item_set_parent(r, interno.get_canvas_item()); RenderingServer.canvas_item_set_draw_index(r, i); return Ctx.new(r)
	_ia = mk.call(0); xi = mk.call(1); _ib = mk.call(2); xi2 = mk.call(3); _ic = mk.call(4); xi3 = mk.call(5)
var xi2: Ctx
var xi3: Ctx
var _ia: Ctx
var _ib: Ctx
var _ic: Ctx
var _int_chiave = null

func render() -> void:
	persone_3d.clear()
	for c: Ctx in [xi, xi2, xi3]: RenderingServer.canvas_item_clear(c.item); c.reset()
	if not INT and _int_chiave != null: _int_fissi_via()
	super()
func _int_fissi_via() -> void:
	for c: Ctx in [_ia, _ib, _ic]: RenderingServer.canvas_item_clear(c.item); c.reset()
	_int_chiave = null
func render_interior() -> void:
	if cam_int != INT and not INT.get("garage"): int_cam(0)
	var I: Dictionary = INT
	var chiave := [I, I.solids.size(), I.walls.size(), I.chairs.size(), vista3d.has_area()]
	if _int_chiave != chiave:
		_int_fissi_via(); _int_chiave = chiave
		for c: Ctx in [_ia, _ib, _ic]: c.oversample = xi.oversample
		_int_a(_ia, I); _ia.flush(); _int_b(_ib, I); _ib.flush()
		if not vista3d.has_area(): _int_c(_ic, I); _ic.flush()  # i nomi dei mobili a terra solo in 2D; in 3D li scrive l'HUD sopra il mobile (_int_sopra)
	var x := xi; var d: Dictionary = I.door
	draw_interior_extras(x, I)
	if I.get("garage"): draw_garage(x, I)
	osp_draw_int(x, I); demo_draw_int(x)
	x.flush(); x = xi2
	_int_persone(x, I)
	x.flush(); x = xi3
	_int_sopra(x, I, d)
	x.flush()
## fisso: fondo, pavimenti, porta, luce, mobili
func _int_a(x: Ctx, I: Dictionary) -> void:
	x.fill_style = "#0d0e10"; x.fill_rect(-4000, -4000, I.w + 8000, I.h + 8000)
	for f in I.floors:
		var r: Array = f.r; var fx: float = r[0]; var fy: float = r[1]; var w: float = r[2]; var h: float = r[3]
		x.fill_style = f.c; x.fill_rect(fx, fy, w, h)
		if f.get("check"):
			x.fill_style = f.check; var i := 0; var gx := 0.0
			while gx < w:
				var j := 0; var gy := 0.0
				while gy < h:
					if (i + j) % 2: x.fill_rect(fx + gx, fy + gy, minf(f.tile, w - gx), minf(f.tile, h - gy))
					gy += f.tile; j += 1
				gx += f.tile; i += 1
		if f.get("tile"):
			x.stroke_style = "rgba(0,0,0,.08)"; x.line_width = .6
			var gx := fx
			while gx < fx + w: x.begin_path(); x.move_to(gx, fy); x.line_to(gx, fy + h); x.stroke(); gx += f.tile
			var gy := fy
			while gy < fy + h: x.begin_path(); x.move_to(fx, gy); x.line_to(fx + w, gy); x.stroke(); gy += f.tile
		if f.get("wood"):
			var gy := fy; var i := 0
			while gy < fy + h:
				x.fill_style = "rgba(0,0,0,.08)" if i % 2 else "rgba(255,255,255,.04)"; x.fill_rect(fx, gy, w, 7)
				x.fill_style = "rgba(0,0,0,.18)"; x.fill_rect(fx + fmod(i * 37, w), gy, 1, 7); gy += 7; i += 1
	var d: Dictionary = I.door
	if d.w > 0: x.fill_style = "#3a2a20"; x.fill_rect(d.x - 22, I.h - 14, 44, 12)
	var lg := Ctx.linear(0, I.h, 0, I.h - 60); lg.add_color_stop(0, "rgba(255,240,200,.18)"); lg.add_color_stop(1, "rgba(255,240,200,0)"); x.fill_style = lg; x.fill_rect(d.x - d.w / 2, I.h - 60, d.w, 60)
	if I.get("studio"):
		var wp := IP(205, 300); var sp := IP(290, 300)
		x.fill_style = "#fff"; x.begin_path(); x.ellipse(wp[0] + 4, wp[1] + 8, 5, 7, 0, 0, PI2); x.fill(); x.stroke_style = "#aab"; x.line_width = .8; x.stroke()
		x.fill_rect(sp[0] - 6, sp[1], 14, 9); x.stroke_rect(sp[0] - 6, sp[1], 14, 9)
	for o in I.solids: if not (vista3d.has_area() and preload("res://scripts/Mobili3D.gd").tipo(I, o.get("k", "")) != ""): _draw_solid(x, o)  # 0.14.2: col 3D il modello
## fisso: sedie, muri, vetrate, porte interne
func _int_b(x: Ctx, I: Dictionary) -> void:
	var d: Dictionary = I.door
	for c in I.chairs:
		if vista3d.has_area() and preload("res://scripts/Mobili3D.gd").speciale(I): break
		x.fill_style = "rgba(0,0,0,.35)"; x.begin_path(); x.arc(c[0] + 1.5, c[1] + 2, 5, 0, PI2); x.fill(); x.fill_style = "#d6d1c4"; x.begin_path(); x.arc(c[0], c[1], 5, 0, PI2); x.fill()
	x.fill_style = "#e7e2d6"
	for w in I.walls: x.fill_rect(w[0], w[1], w[2], w[3])
	x.stroke_style = "#e7e2d6"; x.line_width = 5; x.join("round"); x.cap("round")
	x.begin_path(); x.move_to(0, I.h); x.line_to(0, 0); x.line_to(I.w, 0); x.line_to(I.w, I.h); x.stroke()
	x.begin_path(); x.move_to(0, I.h); x.line_to(d.x - d.w / 2, I.h); x.move_to(d.x + d.w / 2, I.h); x.line_to(I.w, I.h); x.stroke()
	if d.w == 0: x.begin_path(); x.move_to(0, I.h); x.line_to(I.w, I.h); x.stroke()
	if I.get("studio"):
		var ax: float = IP(360, 0)[0]; var bx: float = IP(410, 0)[0]; x.stroke_style = "#9fd3e6"; x.line_width = 3; x.begin_path(); x.move_to(ax, 0); x.line_to(bx, 0); x.stroke()
	x.stroke_style = "#9fd3e6"; x.begin_path(); x.move_to(d.x - d.w / 2, I.h); x.line_to(d.x + d.w / 2, I.h); x.line_width = 2; x.stroke()
	if I.get("decor"):
		for o in I.decor:
			if o.k == "porta": x.fill_style = "#6b4a33"; x.fill_rect(o.x, o.y, 4, 16); x.font("600 5px Rubik, sans-serif"); x.fill_style = "rgba(255,255,255,.7)"; x.text_align = 0; x.text_baseline = 0; x.fill_text(o.l, o.x + 6, o.y + 9)
func _int_persone(x: Ctx, I: Dictionary) -> void:
	for n in I.npcs:
		if n.get("fuori"): continue  # 0.14.0: scappato durante una rissa
		x.save(); x.translate(n.x, n.y); x.rotate(n.get("a", 0.0))
		var L: Dictionary = n.look
		if n.get("act") == "lavoro" and n.look.get("workGloves"):
			if not n.get("wl"): n.wl = n.look.duplicate(); n.wl.gloves = n.look.workGloves; n.wl.erase("_k")
			L = n.wl
		if n.get("rissa"): draw_person(x, L, {walk = n.walk, atk = n.get("atk", 0.0), hurt = n.get("hurt", 0.0), ko = n.get("ko", false), lying = n.get("ko", false) and not vista3d.has_area(), a = n.a}); x.restore(); continue
		draw_person(x, L, {walk = n.walk if n.get("path") and n.path.size() else 0.0, lying = n.get("lying", false), sit = n.get("seated", false) and not n.get("lying", false) and n != ALDO, a = n.get("a", 0.0)}); x.restore()
		if n.get("name") and not testo3d(n.name, n.x, n.y, "nome", "#f2b632"):
			x.font("700 7px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 0; x.line_width = 2; x.stroke_style = "rgba(0,0,0,.8)"; x.stroke_text(n.name, n.x, n.y - 13); x.fill_style = "#f2b632"; x.fill_text(n.name, n.x, n.y - 13)
	if I.get("cars"):
		for c in I.cars: draw_car(x, c)
	if player.in_car: draw_car(x, player.in_car)
	elif not nascosti_3d.has(player):  # G0.10: con gli interni 3D il giocatore è GemButcher 3D
		x.save(); x.translate(player.x, player.y); x.rotate(player.a); draw_person(x, player.look, {walk = player.walk, atk = player.atk, weapon = player.weapon, a = player.a}); x.restore()
## fisso: nomi dei mobili
func _int_c(x: Ctx, I: Dictionary) -> void:
	x.text_align = 1; x.text_baseline = 1; x.font("700 5px Rubik, sans-serif"); x.join("round")
	for o in I.solids:
		if not o.get("l"): continue
		var r: Array = o.r
		x.line_width = 1.6; x.stroke_style = "rgba(0,0,0,.6)"; x.stroke_text(o.l, r[0] + r[2] / 2, r[1] + r[3] / 2); x.fill_style = "rgba(255,255,255,.75)"; x.fill_text(o.l, r[0] + r[2] / 2, r[1] + r[3] / 2)
func _int_sopra(x: Ctx, I: Dictionary, d: Dictionary) -> void:
	x.text_align = 1; x.text_baseline = 1; x.join("round")
	var c = get("c3d")
	if vista3d.has_area() and c:  # G0.13: nomi dei mobili sopra il mobile, leggibili (a terra finivano a pezzi sotto mobili e muri)
		for o in I.solids:
			if o.get("l"): var r: Array = o.r; testo3d(o.l, r[0] + r[2] / 2, r[1] + r[3] / 2, "mobile", "", c.altezza_mobile(o.get("k", ""), I) + 0.25)
	for sv in I.svc:
		var near := Vector2(player.x - sv.x, player.y - sv.y).length() < 26
		x.stroke_style = "rgba(123,227,143,.9)" if near else "rgba(123,227,143,.35)"; x.line_width = 1.2; x.begin_path(); x.arc(sv.x, sv.y, 9, 0, PI2); x.stroke()
		if near and sv.has("items"):
			var it: Dictionary = sv.items[0 if not sv.has("k") else (sv.k + 1) % sv.items.size()]
			x.font("700 6px Rubik, sans-serif"); x.line_width = 2; x.stroke_style = "rgba(0,0,0,.8)"
			var t: String = (it.n + " · " + ("%.2f" % it.p).replace(".", ",") + " €") if it.get("p") else it.n
			if not testo3d(t, sv.x, sv.y, "mobile", "#7be38f", 2.2): x.stroke_text(t, sv.x, sv.y - 14); x.fill_style = "#7be38f"; x.fill_text(t, sv.x, sv.y - 14)
	if I.get("studio"):
		draw_bubbles(x)
		if MISS.size() and (m1_step() == 1 or m1_step() == 5):
			var r := 13 + 2 * sin(time * 4); x.stroke_style = "rgba(255,74,61,.85)"; x.line_width = 1.5; x.begin_path(); x.arc(GEM.x, GEM.y, r, 0, PI2); x.stroke()
	osp_draw_int_top(x, I)
	if d.w > 0: x.font("600 6px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_style = "rgba(255,255,255,.55)"; x.fill_text("↓ uscita", d.x, I.h - 6)

func _draw_solid(x: Ctx, o: Dictionary) -> void:
	var r: Array = o.r; var ox: float = r[0]; var oy: float = r[1]; var w: float = r[2]; var h: float = r[3]; var k: String = o.get("k", "")
	if k == "wc": return
	if k == "lavandino":
		x.fill_style = "rgba(0,0,0,.3)"; x.fill_rect(ox + 2, oy + 3, w, h); x.fill_style = "#eef0f2"; rrc(x, ox, oy, w, h, 2); x.fill_style = "#c9d3da"; rrc(x, ox + 2, oy + 3, w - 5, h - 6, 3); x.fill_style = "#8a9198"; x.fill_rect(ox + w - 3, oy + h / 2 - 1, 3, 2); return
	if k != "reception" and k != "tavolo" and k != "vuoto" and k != "scale" and k != "stender" and k != "poltrona": x.fill_style = "rgba(0,0,0,.35)"; x.fill_rect(ox + 2, oy + 3, w, h)
	match k:
		"lettino":
			x.fill_style = "#1c1c20"; rrc(x, ox, oy, w, h, 4); x.fill_style = "#2e2e35"; rrc(x, ox + 2, oy + 2, w - 4, h - 4, 3); x.fill_style = "#eae6dc"; var hz := w > h; x.fill_rect(ox + 3, oy + 3, 9 if hz else w - 6, h - 6 if hz else 9)
		"carrello": x.fill_style = "#b9bec6"; rrc(x, ox, oy, w, h, 2); x.fill_style = "#e8473b"; x.fill_rect(ox + w / 2 - 2, oy + h / 2 - 2, 4, 4); x.fill_style = "#222"; x.fill_rect(ox + 2, oy + 2, 3, 3)
		"reception":
			var cx := ox + 4; var cy := oy + 4; var R1 := minf(w, h) * 0.95; var R0 := R1 - 15
			x.fill_style = "rgba(0,0,0,.35)"; x.begin_path(); x.arc(cx + 2, cy + 3, R1, -0.25, PI / 2 + 0.25); x.arc(cx + 2, cy + 3, R0, PI / 2 + 0.25, -0.25, true); x.close_path(); x.fill()
			x.fill_style = "#2a2522"; x.begin_path(); x.arc(cx, cy, R1, -0.25, PI / 2 + 0.25); x.arc(cx, cy, R0, PI / 2 + 0.25, -0.25, true); x.close_path(); x.fill()
			x.stroke_style = "#5a4a3c"; x.line_width = 1.5; x.begin_path(); x.arc(cx, cy, R1 - 3, -0.2, PI / 2 + 0.2); x.stroke(); x.fill_style = "#f2b632"; x.fill_rect(cx + R0 * 0.55, cy + R0 * 0.55, 6, 4)
		"cucina":
			x.fill_style = "#8f949b"; rrc(x, ox, oy, w, h, 2); x.fill_style = "#5a3b2a"; x.circle(ox + 14, oy + 10, 9)
			x.fill_style = Color(1, 140 / 255.0, 40 / 255.0, 0.55 + 0.25 * sin(time * 7)); x.circle(ox + 14, oy + 12, 4); x.fill_style = "#d9dde2"; x.fill_rect(ox + 28, oy + 3, 20, 12)
		"scale":
			x.fill_style = "#9a8a74"; x.fill_rect(ox, oy, w, h); x.fill_style = "rgba(0,0,0,.25)"
			var kk := 0.0
			while kk < h: x.fill_rect(ox, oy + kk, w, 2); kk += 6
			x.fill_style = "rgba(0,0,0,.35)"; x.fill_rect(ox - 2, oy, 2, h)
		"vuoto": pass
		"divano":
			x.fill_style = o.c; rrc(x, ox, oy, w, h, 5); x.fill_style = "#3a3a42"
			for kk in 3: rrc(x, ox + 3, oy + 4 + kk * (h - 8) / 3, w - 10, (h - 8) / 3 - 2, 3)
			x.fill_style = "#1f1f24"; x.fill_rect(ox + w - 7, oy + 2, 5, h - 4)
		"teca": x.fill_style = "rgba(159,211,230,.55)"; x.fill_rect(ox, oy, w, h); x.stroke_style = "#dff3fb"; x.line_width = 1; x.stroke_rect(ox, oy, w, h); x.fill_style = "#f2b632"; x.fill_rect(ox + 3, oy + 4, 3, 3); x.fill_style = "#c0392b"; x.fill_rect(ox + 8, oy + 7, 3, 3)
		"libri":
			x.fill_style = o.c; x.fill_rect(ox, oy, w, h); var cs := ["#b8312f", "#2c5aa0", "#e0a526", "#2f7d4f", "#ddd"]
			var kk := 0
			while kk * 4 < h - 2: x.fill_style = cs[kk % 5]; x.fill_rect(ox + 2, oy + 1 + kk * 4, w - 4, 3); kk += 1
		"banco":
			x.fill_style = "#4a3020"; rrc(x, ox, oy, w, h, 2); x.fill_style = "#8a6a48"; x.fill_rect(ox + 2, oy + 2, w - 4, h - 4); x.fill_style = "rgba(255,255,255,.18)"; x.fill_rect(ox + 2, oy + 2, w - 4, 2)
			if w < h: x.fill_style = "#c9ccd2"; x.fill_rect(ox + 4, oy + 10, w - 8, 10); x.fill_style = "#222"; x.fill_rect(ox + 6, oy + 12, 4, 4)
		"bottiglie", "scaffale":
			x.fill_style = "#5a4636"; x.fill_rect(ox, oy, w, h)
			var cs: Array = ["#2f7d4f", "#7a1f1f", "#e0a526", "#c9ccd2", "#3a2a1e"] if k == "bottiglie" else ["#e8473b", "#2c5aa0", "#f2b632", "#2f9e57", "#eee", "#8e44ad"]
			var hz := w > h; var n := floori((w if hz else h) / 4)
			for kk in n:
				x.fill_style = cs[(kk * 7 + int(ox)) % cs.size()]
				if hz: x.fill_rect(ox + 1 + kk * 4, oy + 2, 3, h - 4)
				else: x.fill_rect(ox + 2, oy + 1 + kk * 4, w - 4, 3)
		"tavolo":
			x.fill_style = "rgba(0,0,0,.3)"
			if o.get("sq"): x.fill_rect(ox + 2, oy + 3, w, h)
			else: x.circle(ox + w / 2 + 2, oy + h / 2 + 3, w / 2)
			x.fill_style = "#d9d2c4"
			if o.get("sq"): rrc(x, ox, oy, w, h, 2); x.fill_style = "#b03a2e"; x.fill_rect(ox + 3, oy + 3, w - 6, h - 6); x.fill_style = "#f2efe6"; x.fill_rect(ox + 6, oy + 6, w - 12, h - 12)
			else: x.circle(ox + w / 2, oy + h / 2, w / 2); x.fill_style = "#5a4a3c"; x.circle(ox + w / 2, oy + h / 2, 2.5)
		_:
			if not draw_furniture(x, o): x.fill_style = o.get("c", "#777"); rrc(x, ox, oy, w, h, 2); x.fill_style = "rgba(255,255,255,.12)"; x.fill_rect(ox + 1, oy + 1, w - 2, 2)
func rrc(x: Ctx, ox: float, oy: float, w: float, h: float, r: float) -> void: x.begin_path(); x.round_rect(ox, oy, w, h, r); x.fill()

# ------------------------------------------------------------------ parcheggio sotterraneo di piazza Cantareddu
func _garage() -> void:
	GARAGE = {name = "Parcheggio Cantareddu", garage = true, w = 520.0, h = 380.0, floors = [{r = [0, 0, 520, 380], c = "#56575c"}], walls = [], solids = [], chairs = [], npcs = [], svc = [], cars = [],
		door = {x = 60.0, w = 64.0}, spawn = [60, 350], stalls = []}
	var G_: Dictionary = GARAGE
	var x := 143
	while x < 505: G_.stalls.append({x = x, y = 26, a = -PI / 2}); x += 26
	x = 143
	while x < 430: G_.stalls.append({x = x, y = 176, a = PI / 2}); G_.stalls.append({x = x, y = 228, a = -PI / 2}); x += 26
	x = 183
	while x < 505: G_.stalls.append({x = x, y = 354, a = PI / 2}); x += 26
	x = 130
	while x <= 430: G_.solids.append({r = [x - 4, 198, 8, 8], k = "pilastro", c = "#8d8a84"}); x += 78
	for q in [[130, 56], [300, 56], [470, 56], [514, 200], [300, 324], [470, 324]]: G_.solids.append({r = [q[0] - 4, q[1] - 4, 8, 8], k = "pilastro", c = "#8d8a84"})
	var R := Rnd.new(173)
	for s in G_.stalls:
		if R.n() < .55:
			var c := make_car(s.x, s.y, s.a, ""); c.model = pick(["panda", "berlina", "panda", "pickup", "berlina"]); G_.cars.append(c)
func draw_garage(x: Ctx, I: Dictionary) -> void:
	x.stroke_style = "rgba(240,240,235,.55)"; x.line_width = 1.2; x.begin_path()
	for s in I.stalls:
		var y0: float = s.y - 26; var y1: float = s.y + 26
		x.move_to(s.x - 13, y0); x.line_to(s.x - 13, y1); x.move_to(s.x + 13, y0); x.line_to(s.x + 13, y1)
	x.stroke()
	x.fill_style = "rgba(240,200,60,.5)"
	for q in [[300, 100, 0], [300, 292, PI], [64, 200, -PI / 2], [478, 200, PI / 2]]:
		x.save(); x.translate(q[0], q[1]); x.rotate(q[2])
		x.begin_path(); x.move_to(10, 0); x.line_to(-2, -6); x.line_to(-2, -2.5); x.line_to(-12, -2.5); x.line_to(-12, 2.5); x.line_to(-2, 2.5); x.line_to(-2, 6); x.close_path(); x.fill(); x.restore()
	var d: Dictionary = I.door; var lg := Ctx.linear(0, I.h, 0, I.h - 70); lg.add_color_stop(0, "rgba(255,240,200,.35)"); lg.add_color_stop(1, "rgba(255,240,200,0)"); x.fill_style = lg; x.fill_rect(d.x - d.w / 2, I.h - 70, d.w, 70)
	x.fill_style = "#e8c13a"
	var xx: float = d.x - d.w / 2
	while xx < d.x + d.w / 2: x.fill_rect(xx, I.h - 6, 6, 4); xx += 12
	var lx := 60
	while lx < 520:
		for y in [100, 290]:
			var g := Ctx.radial(lx, y, 2, lx, y, 60); g.add_color_stop(0, "rgba(255,250,220,.16)"); g.add_color_stop(1, "rgba(255,250,220,0)"); x.fill_style = g; x.fill_rect(lx - 60, y - 60, 120, 120)
		lx += 120
	x.font("900 30px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_style = "rgba(60,120,220,.35)"; x.fill_text("P", 64, 120)
	x.font("700 9px Rubik, sans-serif"); x.fill_style = "rgba(255,255,255,.7)"; x.fill_text("↓ USCITA", d.x, I.h - 18)
func enter_garage(Ee: Dictionary) -> void:
	var G_: Dictionary = GARAGE; var c = player.in_car
	int_return = {x = Ee.ox, y = Ee.oy, a = Ee.oa}; INT = G_
	if c:
		cars.erase(c); c.x = G_.door.x; c.y = G_.h - 34; c.a = -PI / 2; c.vx = 0; c.vy = -60; c.lv = -1; c.br = null; player.x = c.x; player.y = c.y
	else: player.x = G_.spawn[0]; player.y = G_.spawn[1]; player.a = -PI / 2
	cam_x = player.x; cam_y = player.y; sfx("door"); show_district(G_.name)

# agganci dei moduli successivi
var STUDIO := {x = 0.0, y = 0.0}
var STUDIO_3D := {}  # 0.13.2: davanti alla porta 3D dello studio (Citta3D._prepara_porte)
func m1_step() -> int: return 0
func free_spot_near(x: float, y: float) -> Dictionary:
	if free_circle(x, y, 10): return {x = x, y = y}
	var r := 20.0
	while r < 600:
		var a := 0.0
		while a < 6.283:
			var px := x + cos(a) * r; var py := y + sin(a) * r
			if free_circle(px, py, 10): return {x = px, y = py}
			a += 0.35
		r += 15
	return {x = x, y = y}
func make_shop_interior(_p: Dictionary) -> Dictionary: return {}
func start_job(_s) -> void: pass
func add_item(_k: String, _n := 1) -> void: pass
func banner(_t: String, _sub := "", _ms := 3200) -> void: pass
func say(_lines: Array, _done = null) -> void: pass
func write_save() -> bool: return true
func check_stairs() -> void: pass
func draw_interior_extras(_x: Ctx, _I: Dictionary) -> void: pass
func osp_draw_int(_x: Ctx, _I: Dictionary) -> void: pass
func osp_draw_int_top(_x: Ctx, _I: Dictionary) -> void: pass
func demo_draw_int(_x: Ctx) -> void: pass
func draw_furniture(_x: Ctx, _o: Dictionary) -> bool: return false
