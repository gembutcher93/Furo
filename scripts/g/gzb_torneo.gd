extends "res://scripts/g/gza_partenza.gd"
## 0.16.0, il torneo di paintball di Grodde: uno contro undici, niente squadre, niente rete, nessuno si fa male. Le regole della zona e degli
## airdrop vengono da Nexus Royale di Gem (matchCfg, zoneTick, advanceZone). Qui c'è tutta la logica; i modelli e gli effetti stanno in
## scripts/Torneo3D.gd, lo schermo in scripts/HudTorneo.gd. Durante la partita update() è quello di qui: storia, traffico e passanti stanno fermi.
## Il giocatore e gli avversari sono la stessa cosa (classe E): `o.x_.g` tiene quello che serve solo alla partita.

const ARENE := [["Piazza Garibaldi", 303100.0, 253710.0], ["Cantaro", 301600.0, 252950.0], ["San Sebastiano", 304100.0, 250300.0]]
const AR_R := 1100.0           # px: raggio iniziale
# raggio finale (px), attesa (s), quanto ci mette a stringere (s), danno al secondo fuori. L'ultima chiude del tutto: nessuna partita resta a metà
const ZONE := [[750.0, 50.0, 30.0, 2.0], [450.0, 35.0, 25.0, 4.0], [220.0, 25.0, 20.0, 8.0], [80.0, 20.0, 20.0, 14.0], [0.0, 35.0, 25.0, 20.0]]
const QUOTA_T := 20            # iscrizione
const PREMI := [250, 125, 60]
const PIENI_AL_GIORNO := 3
const SCUDO_MAX := 50.0
const VEL := 92.0              # px/s, come chi corre a piedi
const TATTICHE := ["scatto", "ogu", "fumera", "maestrale", "muru", "umbra"]
const SPECIALI := ["nuraghe", "pioggia", "brincu"]
const ABIL := {scatto = ["Scatto", 8.0, "Balzo in avanti"], ogu = ["Ogu", 14.0, "Vedi chi è vicino per 3 secondi"], fumera = ["Fumera", 16.0, "Nuvola di fumo"],
	maestrale = ["Maestrale", 14.0, "Spinge via chi hai davanti"], muru = ["Muru", 16.0, "Muretto che ripara per 8 secondi"], umbra = ["Umbra", 20.0, "Quasi invisibile per 4 secondi, finché non spari"],
	nuraghe = ["Nuraghe", 50.0, "Cupola che ferma i colpi per 7 secondi"], pioggia = ["Pioggia di colore", 50.0, "Area segnata, poi cade vernice"], brincu = ["Brincu", 45.0, "Salto lunghissimo, anche su una terrazza"]}
const ARMI_T := ["g_mitra", "g_rosa", "g_preciso", "g_gavettoni"]
const COLORI := ["#ff3d7f", "#2fb7ff", "#ffd21f", "#4fe06a", "#ff8a1f", "#a96bff", "#1fe0c8", "#ff5a4a", "#c6f135", "#ff9be8", "#5f7bff", "#f4f1e6"]
const NOMI_T := ["Bruncu", "Trempa", "Zizzu", "Mirriu", "Pibiri", "Lodde", "Cuccu", "Tilipirche", "Bobboi", "Saltafossi", "Ispina", "Furriadroxu", "Melone", "Cardu"]
# tempo di reazione (s), errore iniziale della mira (rad), quanto in fretta si assesta, errore che resta, quanto vede (px)
const BRAVURA := [[1.1, .42, .8, .13, 210.0], [.75, .34, 1.1, .095, 250.0], [.5, .26, 1.5, .065, 290.0]]

var torneo = null              # la partita in corso
var torneo_st := {giorno = "", o = 0, n = 0, rec = []}  # nel salvataggio: oggi, totali, tre risultati migliori [posizione, fuori]
var torneo_sim := false        # prove: anche il giocatore lo guida il gioco, niente schermo nero
var _nav_m: Array = [null, null, null]   # maschere dei passaggi, già pronte (Pronti "arene")
var _vede := false             # bersagli(): solo quelli che si vedono (fumo, Umbra)

func _init() -> void:
	super()
	WEAPONS.append_array([{n = "Pistola a vernice", ic = "g_pistola", k = "g_pistola", dmg = 15, range = 260, cd = .30, gioco = 1, fuoco = {mun = "g_v0", cap = 12, ric = 1.2, cono = .03, rosa = 0.0, pallini = 1}},
		{n = "Mitraglietta", ic = "g_mitra", k = "g_mitra", dmg = 10, range = 190, cd = .11, gioco = 1, fuoco = {mun = "g_mitra_v", cap = 28, ric = 1.7, cono = .06, rosa = 0.0, pallini = 1}},
		{n = "Fucile a rosa", ic = "g_rosa", k = "g_rosa", dmg = 88, range = 125, cd = .85, gioco = 1, fuoco = {mun = "g_rosa_v", cap = 5, ric = 2.0, cono = .03, rosa = .17, pallini = 8}},
		{n = "Precisione", ic = "g_preciso", k = "g_preciso", dmg = 65, range = 560, cd = 1.3, gioco = 1, fuoco = {mun = "g_preciso_v", cap = 4, ric = 2.2, cono = .008, rosa = 0.0, pallini = 1}},
		{n = "Lanciagavettoni", ic = "g_gavettoni", k = "g_gavettoni", dmg = 52, range = 240, cd = 1.0, gioco = 1, area = 42.0, fuoco = {mun = "g_gavettoni_v", cap = 2, ric = 2.0, cono = .05, rosa = 0.0, pallini = 1}}])
	for k in ["g_v0", "g_mitra_v", "g_rosa_v", "g_preciso_v", "g_gavettoni_v"]: ITEMS[k] = {n = "Vernice", ic = "", d = "Colori lavabili del torneo."}
	SPEAKERS.grodde = {n = "Grodde", c = "#ff8a1f"}
const SCORTA_T := {g_mitra = 84, g_rosa = 15, g_preciso = 12, g_gavettoni = 6}

# ------------------------------------------------------------------ dove si cammina (calcolato una volta, resta in data/pronti)
const NP := 12.5               # px tra un punto e l'altro
const NM := 92                 # punti dal centro al bordo
const NL := NM * 2 + 1
func prepara_posti() -> void:
	super()
	var pr = Pronti.leggi("arene")
	if pr == null and Pronti.prepara:
		var era := _t3d; _modo(true); pr = []
		for i in 3: pr.append(nav_maschera(i))
		_modo(era); Pronti.scrivi("arene", pr)
	if pr is Array: _nav_m = pr
## libero, e sui ponti solo in mezzo al piano di sopra: sotto e dai lati si resterebbe chiusi tra le spalle del ponte
func _nav_ok(x: float, y: float, r: float) -> bool:
	if not free_circle(x, y, r): return false
	var B = bridge_at(x, y); return B == null or absf(BV) < B.wh - r - 1
## per ogni punto: bit 0 = ci si sta, 1 est, 2 sud, 3 sud-est, 4 sud-ovest = si passa fino al vicino
func nav_maschera(i: int) -> PackedByteArray:
	var A: Array = ARENE[i]; var M := PackedByteArray(); M.resize(NL * NL); var c0 := cur_o; cur_o = null
	for cy in range(floori((A[2] - AR_R) / CS), floori((A[2] + AR_R) / CS) + 1): for cx in range(floori((A[1] - AR_R) / CS), floori((A[1] + AR_R) / CS) + 1): alberi_ora(cx, cy)
	for j in NL:
		for k in NL:
			var x: float = A[1] + (k - NM) * NP; var y: float = A[2] + (j - NM) * NP
			if Vector2(k - NM, j - NM).length() * NP < AR_R + 40 and _nav_ok(x, y, 8) and not trunk_hit(x, y, 7): M[j * NL + k] = 1
	for j in NL:
		for k in NL:
			var q := j * NL + k
			if not M[q] & 1: continue
			var x: float = A[1] + (k - NM) * NP; var y: float = A[2] + (j - NM) * NP
			for d in 4:
				var dx: int = [1, 0, 1, -1][d]; var dy: int = [0, 1, 1, 1][d]
				if k + dx < 0 or k + dx >= NL or j + dy >= NL or not M[q + dy * NL + dx] & 1: continue
				var ok := true
				for u in range(1, 10): if not _nav_ok(x + dx * NP * u * .1, y + dy * NP * u * .1, 7): ok = false; break
				if ok: M[q] |= 2 << d
	cur_o = c0; return M

class Nav:
	var as_ := AStar2D.new()
	var c := Vector2.ZERO
	var pos := {}        # id -> punto
	var buoni: Array = [] # id dei punti collegati tra loro
	var su := {}         # id sopra la terrazza -> Terrazza
	func id_di(p: Vector2) -> int: return (roundi((p.y - c.y) / NP) + NM) * NL + roundi((p.x - c.x) / NP) + NM
	func vicino(p: Vector2, sopra := false) -> int:
		if sopra:
			var b := -1; var bd := INF
			for i in su: var d: float = pos[i].distance_squared_to(p); if d < bd: bd = d; b = i
			return b
		var k0 := roundi((p.x - c.x) / NP) + NM; var j0 := roundi((p.y - c.y) / NP) + NM
		for r in 14:
			var b := -1; var bd := INF
			for j in range(j0 - r, j0 + r + 1):
				for k in (range(k0 - r, k0 + r + 1) if absi(j - j0) == r else [k0 - r, k0 + r]):
					if j < 0 or k < 0 or j >= NL or k >= NL: continue
					var i: int = j * NL + k
					if pos.has(i): var d: float = pos[i].distance_squared_to(p); if d < bd: bd = d; b = i
			if b >= 0: return b
		return -1
	func strada(da: int, a: int) -> PackedVector2Array:
		if da < 0 or a < 0: return PackedVector2Array()
		var chiuso := as_.is_point_disabled(da); if chiuso: as_.set_point_disabled(da, false)  # chi parte a ridosso di un Muru
		var v := as_.get_point_path(da, a); if chiuso: as_.set_point_disabled(da, true)
		return v
	## posto largo: un Muru qui non tappa il passaggio
	func largo(p: Vector2) -> bool:
		var n := 0
		for k in 8: n += int(pos.has(id_di(p + Vector2.from_angle(k * PI / 4) * 60)))
		return n >= 7
	## primo punto della strada S dentro il cerchio
	func entra(S: PackedVector2Array, c0: Vector2, r: float) -> int:
		for p in S: if p.distance_to(c0) < r: return id_di(p)
		return id_di(S[-1]) if S.size() else -1
func nav_fai(i: int) -> Nav:
	if _nav_m[i] == null: _nav_m[i] = nav_maschera(i)
	var M: PackedByteArray = _nav_m[i]; var N := Nav.new(); N.c = Vector2(ARENE[i][1], ARENE[i][2]); var gr := {}  # id -> vicini
	for q in M.size(): if M[q] & 1: N.pos[q] = N.c + Vector2(q % NL - NM, q / NL - NM) * NP; gr[q] = []
	for te in TERRAZZE:  # ai piedi della scala si sale: lì valgono solo i punti della terrazza
		if te.scala: for q in N.pos.keys(): var s: Vector2 = te.sv(N.pos[q].x, N.pos[q].y); if s.x > te.scala.s0 - .7 and s.x < te.scala.s2 and s.y > te.scala.v0 - .1 and s.y < te.scala.v1 + .1: N.pos.erase(q); gr.erase(q)
	for q in gr: for d in 4: if M[q] & (2 << d): var w: int = q + [1, NL, NL + 1, NL - 1][d]; if gr.has(w): gr[q].append(w); gr[w].append(q)
	# la terrazza sopra i portici: punti suoi, attaccati alla strada in fondo alla scala
	var nid := NL * NL
	for te in TERRAZZE:
		if te.scala.is_empty() or Vector2(te.cx, te.cy).distance_to(N.c) > AR_R: continue
		var qui := {}; var S: Dictionary = te.scala
		for s in int(te.L):
			for v in ceili(S.v1):
				var sv := Vector2(s + .5, v + .6); var p: Vector2 = te.xy(sv.x, sv.y)
				if te.libera(p.x, p.y, .35) and p.distance_to(N.c) < AR_R: qui[Vector2i(s, v)] = nid; N.pos[nid] = p; N.su[nid] = te; gr[nid] = []; nid += 1
		for k: Vector2i in qui:
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				var a: Vector2 = N.pos[qui[k]]
				if qui.has(k + d) and te.libera((a.x + N.pos[qui[k + d]].x) / 2, (a.y + N.pos[qui[k + d]].y) / 2, .35): gr[qui[k]].append(qui[k + d]); gr[qui[k + d]].append(qui[k])
		var giu: Vector2 = te.xy(S.s0 - 1.1, (S.v0 + S.v1) / 2); var g := N.vicino(giu); var primo := -1; var bd := INF
		for k in qui: var d: float = N.pos[qui[k]].distance_to(giu); if d < bd: bd = d; primo = qui[k]
		if g >= 0 and primo >= 0 and N.pos[g].distance_to(giu) < 30: gr[g].append(primo); gr[primo].append(g)
	# resta solo il pezzo più grande: da ogni punto si arriva ovunque
	var visto := {}; var migliore: Array = []
	for q in gr:
		if visto.has(q): continue
		var L := [q]; visto[q] = true; var i2 := 0
		while i2 < L.size():
			for w in gr[L[i2]]: if not visto.has(w): visto[w] = true; L.append(w)
			i2 += 1
		if L.size() > migliore.size(): migliore = L
	N.buoni = migliore; var tieni := {}; N.as_.reserve_space(maxi(64, migliore.size() * 2))
	for q in migliore: tieni[q] = true; N.as_.add_point(q, N.pos[q])
	for q in migliore: for w in gr[q]: if w > q: N.as_.connect_points(q, w)
	for q in N.pos.keys(): if not tieni.has(q): N.pos.erase(q); N.su.erase(q)
	return N

# ------------------------------------------------------------------ la zona
## il centro del cerchio dopo: tutto dentro quello di adesso, in un punto dove si cammina e con abbastanza spazio collegato attorno
func zona_centro(N: Nav, c: Vector2, r: float, nr: float, tempo := 60.0, chi: Array = []) -> Vector2:
	var b := [-INF, c]
	for k in 14:
		var q := zona_prova(N, c, r, nr, tempo, chi); if q[0] > b[0]: b = q
		if b[0] > .85: break
	if b[0] == -INF:  # non è mai successo nelle prove: si resta sul posto, sul punto buono più vicino
		var i := N.vicino(c); if i >= 0 and N.pos[i].distance_to(c) <= r - nr: return N.pos[i]
	return b[1]
## un centro a caso e quanto è buono: spazio libero attorno, e strada vera da sei punti del cerchio di prima (o da dove stanno quelli in gara): che stia nel tempo e non passi fuori zona
func zona_prova(N: Nav, c: Vector2, r: float, nr: float, tempo: float, chi: Array = []) -> Array:
	var p := c + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * (r - nr); var i := N.vicino(p); if i < 0: return [-INF, c]
	p = N.pos[i]; if p.distance_to(c) > r - nr: return [-INF, c]
	var v := minf(.45, _spazio(N, i, p, maxf(nr, 40)) / (PI * maxf(nr, 40) * maxf(nr, 40) / (NP * NP))) * 2; var fatti := 0
	for k in 60:
		var q: Vector2 = N.pos[pick(N.buoni)] if chi.is_empty() else Vector2.ZERO
		if chi.size(): var o: E = pick(chi); q = Vector2(o.x, o.y)
		elif q.distance_to(c) > r: continue
		var S := N.strada(N.vicino(q), i); var l := 0.0; var fuori_l := 0.0
		for j in range(1, S.size()):
			var m := S[j].distance_to(S[j - 1]); l += m; if S[j].distance_to(c) > r: fuori_l += m
			if S[j].distance_to(p) < nr: break
		v -= (maxf(0, l / (VEL * tempo) - .35) * 1.5 + minf(.5, fuori_l / 1200)) * .7; fatti += 1; if fatti == 6: break
	return [v, p]
## quanti punti si raggiungono da i senza uscire dal cerchio (per i cerchi grandi basta contarne un po')
func _spazio(N: Nav, i: int, p: Vector2, r: float) -> float:
	var L := [i]; var v := {i: true}; var k := 0
	while k < L.size() and k < 1600:
		for w in N.as_.get_point_connections(L[k]): if not v.has(w) and N.pos[w].distance_to(p) < r: v[w] = true; L.append(w)
		k += 1
	return L.size() * (1.0 if k < 1600 else 9.0)
func _zona_prossima() -> void:
	var Z: Dictionary = torneo.z; var f: Array = ZONE[Z.f]; Z.nr = f[0]; Z.n = Z.poi[1] if Z.get("poi") != null and Z.poi[0] > -INF else zona_centro(torneo.nav, Z.c, Z.r, Z.nr, f[1] + f[2], torneo.g.filter(func(o) -> bool: return not o.x_.g.out)); Z.poi = [-INF, Z.n]; Z.cerca = 0; Z.st = "attesa"; Z.t = f[1]; Z.dmg = f[3]
	if Z.f == 1 or Z.f == 2: _airdrop()
func _zona_tick(dt: float) -> void:
	var Z: Dictionary = torneo.z; Z.t -= dt
	if Z.st == "stringe" and Z.f < ZONE.size() - 1 and Z.cerca < 20 and torneo.turno % 6 == 0 and Z.poi[0] < .85:  # il cerchio dopo si sceglie con calma, una prova ogni tanto
		var g: Array = ZONE[Z.f + 1]; var q := zona_prova(torneo.nav, Z.n, Z.nr, g[0], g[1] + g[2], torneo.g.filter(func(o) -> bool: return not o.x_.g.out)); Z.cerca += 1; if q[0] > Z.poi[0]: Z.poi = q
	if Z.st == "stringe":
		var k: float = clampf(1 - Z.t / ZONE[Z.f][2], 0, 1); Z.r = lerpf(Z.r0, Z.nr, k); Z.c = (Z.c0 as Vector2).lerp(Z.n, k)
		if Z.t <= 0:
			if Z.f < ZONE.size() - 1: Z.f += 1; _zona_prossima()
	elif Z.t <= 0:
		Z.st = "stringe"; Z.t = ZONE[Z.f][2]; Z.r0 = Z.r; Z.c0 = Z.c; _annuncio("La zona si stringe", "Seguila: fuori si perde resistenza"); sfx("t_zona")
	for o: E in torneo.g:
		if o.x_.g.out: continue
		var fuori_: bool = Vector2(o.x, o.y).distance_to(Z.c) > Z.r; o.x_.g.fz = fuori_
		if not fuori_: o.x_.g.dentro += dt; continue
		o.hp -= Z.dmg * dt; o.x_.g.ultimo = null; o.x_.g.zona_d += Z.dmg * dt
		if o == player and not torneo_sim: o.last_hurt = time; if fmod(time, 1.0) < dt: sfx("hurt"); flash_hurt()
## annunci piccoli in alto: il centro dello schermo resta libero
func _annuncio(a: String, b := "") -> void: if not torneo_sim: torneo.detto = {a = a, b = b, t = torneo.t}

# ------------------------------------------------------------------ inizio
func torneo_oggi() -> int: return int(torneo_st.o) if torneo_st.giorno == oggi() else 0
func torneo_premio(p: int) -> int: return 0 if p < 1 or p > 3 else roundi(PREMI[p - 1] * (1.0 if torneo_oggi() < PIENI_AL_GIORNO else .3))
func torneo_parti(arena := -1) -> void:
	if torneo != null or fade_txt != "" or gioco_no() != "": return
	var gratis: bool = player.money < QUOTA_T and int(torneo_st.n) == 0
	if player.money < QUOTA_T and not gratis: banner("Grodde", "L'iscrizione costa %d €" % QUOTA_T, 2400); return
	write_save()  # prima di pagare: se il gioco si chiude, l'iscrizione torna indietro da sola
	fade_txt = "Si va all'arena…"; paused = true; sfx("door"); await get_tree().create_timer(.4).timeout
	torneo_arriva(arena if arena >= 0 else int(torneo_st.n) % 3, 0 if gratis else QUOTA_T); paused = true
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 9000:
		await get_tree().process_frame
		if torneo == null: break
		if Time.get_ticks_msec() - t0 > 1500 and (not c3d or c3d.blocchi_pronti()): break
	fade_txt = ""; paused = false
func torneo_arriva(arena: int, pagati := 0, N: Nav = null) -> void:
	var torna := modo_mette(); torna.quota = pagati
	modo_sgombra(); if pagati: player.money -= pagati
	if N == null: N = nav_fai(arena)
	torneo = {arena = arena, nav = N, t = 0.0, fase = "via", conta = 5.0, torna = torna, g = [], casse = [], terra = [], drop = [], fumo = [], muri = [], cupole = [], piogge = [], gav = [], scie = [], spruzzi = [], pubblico = [], avvisi = [], turno = 0, vista = null, schermo = "", classifica = [], premio = 0, bloccati = 0, via_zona = 0,
		z = {f = 0, st = "attesa", t = ZONE[0][1], c = N.c, r = AR_R, n = N.c, nr = ZONE[0][0], dmg = ZONE[0][3], r0 = AR_R, c0 = N.c}}
	var posti := torneo_partenze(N); posti.shuffle(); var nomi := NOMI_T.duplicate(); nomi.shuffle(); var col := COLORI.duplicate()
	var liv := [0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2]; liv.shuffle()
	for i in 12:
		var o: E = player if i == 0 else E.new()
		if i: o.type = "gioc"; o.look = random_look(pick(HAIR), col[i]); o.seed = 100 + i; o.a = randf() * TAU
		o.x = posti[i].p.x; o.y = posti[i].p.y; o.lv = -1; o.br = null; o.hp = 100.0; o.salto = null; o.z = 0.0; o.pausa = 0.0; o.atk_cd = 0.0
		o.inv = {g_pistola = 1, g_v0 = 99999}; o.weapon = arma_i("g_pistola"); o.x_.carico = {g_pistola = 12}; o.x_.ric = 0.0
		o.x_.g = {i = i, n = "Tu" if i == 0 else nomi[i], col = col[i], liv = 1 if i == 0 else liv[i - 1], posto = posti[i].i, scudo = 0.0, arma2 = "", chip = [null, null, null], out = false, out_t = 0.0, fuori = 0, dentro = 0.0, fz = false, zona_d = 0.0, ultimo = null, ult_t = -99.0, pos = 0,
			umbra = 0.0, ogu = 0.0, scat = 0.0, spinta = null, brincu = null, via = PackedVector2Array(), vi = 0, chi = null, visto = 0.0, chi_t = -99.0, chi_p = Vector2.ZERO, err = 0.0, fa = "", pensa = randf() * .25, lato = 1.0, lato_t = 0.0, blk = 0.0, fermo = 0.0, meta = -1, lont = 0.0, riposo = 0.0}
		upd_lv(o); torneo.g.append(o)
	player.a = (N.c - Vector2(player.x, player.y)).angle(); cam_x = player.x; cam_y = player.y
	_zona_prossima(); _casse_metti(N)
	for k in 14:  # un po' di gente fuori dal bordo
		var p := N.c + Vector2.from_angle(k * TAU / 14 + randf() * .2) * (AR_R + 35); var q := debug_libero(p.x, p.y) if not free_circle(p.x, p.y, 8) else p
		if q.distance_to(N.c) > AR_R + 12: torneo.pubblico.append({x = q.x, y = q.y, a = (N.c - q).angle(), look = random_look(pick(HAIR), pick(SHIRTS))})
	main_obj = ""; MISS.clear(); mira = null
	if c3d and not torneo_sim: c3d.azzera_camera()
## dodici punti lontani almeno 25 m l'uno dall'altro, in cerchio attorno al centro: [{p, i}]
func torneo_partenze(N: Nav) -> Array:
	var out: Array = []; var g0 := randf() * TAU; var terra: Array = N.buoni.filter(func(i) -> bool: return not N.su.has(i))
	for giro in 3:
		for k in 12:
			if out.any(func(q) -> bool: return q.i == k): continue
			var b := -1; var bd := INF; var v := N.c + Vector2.from_angle(g0 + k * TAU / 12) * 880.0
			for i in terra:
				var p: Vector2 = N.pos[i]; var l := p.distance_to(N.c)
				if l < 480 - giro * 200 or l > 1010: continue
				var d := p.distance_to(v) + absf(l - 880) * .5
				if d < bd and out.all(func(q) -> bool: return p.distance_to(q.p) >= 250): bd = d; b = i
			if b >= 0: out.append({p = N.pos[b], i = k})
		if out.size() == 12: break
	return out
func _casse_metti(N: Nav) -> void:
	var P: Array = []; var prove := 0  # lontane tra loro almeno 15 m: nessun mucchio in centro
	while P.size() < 26 and prove < 900:
		prove += 1; var p: Vector2 = N.pos[pick(N.buoni)]
		if p.distance_to(N.c) < AR_R - 50 and P.all(func(q) -> bool: return p.distance_to(q) > (150 if prove < 600 else 110)): P.append(p)
	for i in P.size(): torneo.casse.append({x = P[i].x, y = P[i].y, a = randf() * PI, su = N.su.has(N.id_di(P[i])), q = _q_di(N, P[i]), aperta = false, dentro = _bottino(i)})
func _q_di(N: Nav, p: Vector2) -> float:  # quota del pavimento, anche sopra la terrazza
	for i in N.su: if N.pos[i] == p: return N.su[i].quota(p.x, p.y)
	return quota(p.x, p.y)
func _bottino(i: int) -> Array:
	var L: Array = [{k = "arma", v = ARMI_T[[0, 1, 0, 2, 1, 3][randi() % 6]]}] if i % 2 == 0 else [{k = "chip", v = pick(TATTICHE)}]
	L.append({k = "scudo", v = 25.0} if randf() < .55 else ({k = "vita", v = 40.0} if randf() < .5 else {k = "chip", v = pick(TATTICHE)})); return L
func _airdrop() -> void:
	var Z: Dictionary = torneo.z; var N: Nav = torneo.nav; var p := Vector2.INF
	for k in 60: var q: Vector2 = N.pos[pick(N.buoni)]; if q.distance_to(Z.n) < Z.nr * .8 and not N.su.has(N.id_di(q)): p = q; break
	if p == Vector2.INF: p = N.pos[N.vicino(Z.n)]
	torneo.drop.append({x = p.x, y = p.y, a = 0.0, q = quota(p.x, p.y), t = 0.0, aperta = false, su = false, dentro = [{k = "speciale", v = pick(SPECIALI)}, {k = "arma", v = pick(["g_preciso", "g_rosa", "g_gavettoni"])}, {k = "scudo", v = 50.0}]})
	_annuncio("Airdrop in arrivo", "Segui la colonna di luce: dentro c'è una speciale"); sfx("t_drop")
const DROP_S := 6.0

# ------------------------------------------------------------------ un passo della partita
func update(dt: float) -> void:
	if torneo == null: super(dt); return
	time += dt; var K: Dictionary = torneo
	if K.fase == "via":
		var p := ceili(K.conta); K.conta -= dt
		if ceili(K.conta) != p and K.conta > 0: sfx("tick")
		if K.conta <= 0: K.fase = "gioco"; _annuncio("Via!", "Cerca le casse e resta nella zona"); sfx("t_via")
	elif K.fase == "gioco" or K.fase == "fine": _partita(dt)
	_camera_t(dt)
func _camera_t(dt: float) -> void:
	var K: Dictionary = torneo
	if K.vista != null:  # "Guarda la fine": il giocatore invisibile sta addosso a chi si guarda, così città e camera lo seguono da sole
		if K.vista.x_.g.out: K.vista = _da_guardare()
		if K.vista != null: player.x = K.vista.x; player.y = K.vista.y; player.a = K.vista.a; player.br = K.vista.br; player.lv = K.vista.lv; player.z = K.vista.z
	cam_x = player.x; cam_y = player.y; cam_z += (base_z * user_zoom * 1.45 - cam_z) * minf(1, dt * 1.8); player.run = 0
	spawn_t = 2.0
func _da_guardare():
	var u = player.x_.g.ultimo
	if u != null and not u.x_.g.out: return u
	for o in torneo.g: if not o.x_.g.out: return o
	return null
func torneo_vivi() -> int: return torneo.g.reduce(func(n, o) -> int: return n + int(not o.x_.g.out), 0)
func _partita(dt: float) -> void:
	var K: Dictionary = torneo; K.t += dt; K.turno += 1
	_zona_tick(dt)
	for d in K.drop: if d.t < DROP_S: d.t += dt; if d.t >= DROP_S: sfx("t_botta")
	for m in K.muri: if K.t - m.t >= 8.0: for i in m.chiusi: K.nav.as_.set_point_disabled(i, false)
	for q in [["fumo", 7.0], ["muri", 8.0], ["cupole", 7.0]]: K[q[0]] = K[q[0]].filter(func(e) -> bool: return K.t - e.t < q[1])
	for o: E in K.g:
		var X: Dictionary = o.x_.g
		if X.out: X.out_t += dt; continue
		for c in X.chip: if c != null: c.cd = maxf(0, c.cd - dt)
		o.atk_cd = maxf(0, o.atk_cd - dt); o.hurt = maxf(0, o.hurt - dt)
		if o.atk > 0: o.atk += dt * 4; if o.atk >= 1: o.atk = 0
		arma_tick(o, dt); if o.hp > 0 and o.hp < 60 and K.t - X.ult_t > 7 and not X.fz: o.hp = minf(60, o.hp + 4 * dt)  # si riprende fiato, non tutto
		if _mosso(o, dt): continue
		if o == player and not torneo_sim: step_foot(dt)
		elif o.salto: salto_avanza(o, dt); upd_lv(o)
		elif o.pausa > 0: o.pausa -= dt
		else: _gioca(o, dt)
		_raccogli_t(o, dt)
	_gavettoni(dt); _pioggia(dt)
	var via_: Array = K.g.filter(func(o) -> bool: return not o.x_.g.out and o.hp <= 0)
	if via_.size():
		# se escono insieme: prima chi ha fatto meno fuori, poi chi è stato meno nella zona. L'ultimo della fila prende il posto migliore
		via_.sort_custom(func(a, b) -> bool: return a.x_.g.fuori < b.x_.g.fuori if a.x_.g.fuori != b.x_.g.fuori else a.x_.g.dentro < b.x_.g.dentro)
		for o in via_: if torneo_vivi() > 1: _fuori(o)
	if K.fase == "gioco" and torneo_vivi() <= 1: _finita()
func _fuori(o: E) -> void:
	var K: Dictionary = torneo; var X: Dictionary = o.x_.g; X.pos = torneo_vivi(); X.out = true; o.hp = 0.0; o.salto = null; o.z = 0.0; var chi = X.ultimo
	if chi != null and chi != o: chi.x_.g.fuori += 1
	else:
		K.via_zona += 1
	K.avvisi.append({t = K.t, x = ("Hai preso " + X.n) if chi == player and o != player else ("Sei fuori" if o == player else X.n + " è fuori") + ((" (" + chi.x_.g.n + ")") if chi != null and chi != o else " (zona)")}); if K.avvisi.size() > 4: K.avvisi.pop_front()
	if X.arma2 != "": K.terra.append({k = "arma", v = X.arma2, x = o.x + 9, y = o.y, q = piedi(o)})
	for c in X.chip: if c != null: K.terra.append({k = "speciale" if c.k in SPECIALI else "chip", v = c.k, x = o.x - 9 + randf() * 12, y = o.y + 9, q = piedi(o)})
	if not K.has("fuori_t"): K.fuori_t = {}
	K.fuori_t[X.i] = K.t; sfx("t_fuori")
	if chi == player and o != player: _annuncio("Fuori! " + X.n); scossa(.25)
	if o == player and not torneo_sim: mira = null; K.schermo = "fuori"
func _finita() -> void:
	var K: Dictionary = torneo; K.fase = "fine"
	for o in K.g: if not o.x_.g.out: o.x_.g.pos = 1; K.vince = o
	K.classifica = K.g.duplicate(); K.classifica.sort_custom(func(a, b) -> bool: return a.x_.g.pos < b.x_.g.pos)
	if not torneo_sim: K.schermo = "fine"; mira = null; sfx("win" if player.x_.g.pos == 1 else "t_zona")
func guarda_fine() -> void: torneo.schermo = ""; torneo.vista = _da_guardare()
## si torna all'Hangar o dov'eri, col premio. Se sei già fuori il posto in classifica è quello
func torneo_chiudi() -> void:
	if torneo == null or fade_txt != "": return
	var X: Dictionary = player.x_.g; var p := int(X.pos); var fu := int(X.fuori); torneo.schermo = ""; fade_txt = "Si torna in paese…"; paused = true
	await get_tree().create_timer(.7).timeout
	if torneo != null: torneo_paga(p, fu)
	await get_tree().create_timer(.4).timeout
	fade_txt = ""; paused = false
func torneo_paga(p: int, fu: int) -> void:
	var q: int = torneo.torna.quota; var premio := torneo_premio(p); var nuova := int(torneo_st.n) == 0; torneo_annulla(); player.money -= q
	torneo_st = {giorno = oggi(), o = torneo_oggi() + 1, n = int(torneo_st.n) + 1, rec = torneo_st.rec + [[p, fu]]}
	torneo_st.rec.sort_custom(func(a, b) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] > b[1]); torneo_st.rec = torneo_st.rec.slice(0, 3)
	if premio > 0: give_money(premio, "Torneo"); sfx("win")
	write_save(); banner("%d° POSTO" % p, "%d fuori%s" % [fu, " · %d €" % premio if premio else ""], 4600)
	if nuova: messaggio("grodde", "{nome}, bella partita. Quando vuoi rifarla la trovi nell'app Giochi del telefono, oppure passa all'Hangar.", [], "torneo_prima")
## interruzione (menu, arresto, prove): tutto com'era prima, iscrizione compresa
func torneo_annulla() -> void:
	if torneo == null: return
	var K: Dictionary = torneo; torneo = null; player.x_.erase("g"); player.salto = null; modo_rimette(K.torna); modo_posto(K.torna)
func in_modo() -> bool: return torneo != null or super()
func modo_annulla() -> void: torneo_annulla(); super()
func game_over(t: String) -> void:
	if torneo == null: super(t); return
	player.hp = 0.0  # una caduta troppo alta: fuori dalla partita, non all'ospedale
func salva_extra(d: Dictionary) -> void: super(d); d.torneo = torneo_st.duplicate(true)
func tel_carica(s: Dictionary) -> void:
	torneo = null; player.x_.erase("g"); super(s); torneo_st = {giorno = "", o = 0, n = 0, rec = []}; var c = s.get("torneo")
	if c is Dictionary: torneo_st = {giorno = str(c.get("giorno", "")), o = int(c.get("o", 0)), n = int(c.get("n", 0)), rec = (c.get("rec", []) as Array).map(func(r) -> Array: return [int(r[0]), int(r[1])])}

# ------------------------------------------------------------------ cose da raccogliere
func _dai(o: E, c: Dictionary) -> bool:  # true = presa
	var X: Dictionary = o.x_.g
	match c.k:
		"scudo":
			if X.scudo >= SCUDO_MAX: return false
			X.scudo = minf(SCUDO_MAX, X.scudo + c.v)
		"vita":
			if o.hp >= 95: return false
			o.hp = minf(100, o.hp + c.v)
		"arma":
			if X.arma2 != "" and X.arma2 != c.v: return false
			if X.arma2 == c.v and int(o.inv.get(c.v + "_v", 0)) >= SCORTA_T[c.v]: return false
			_arma2(o, c.v)
		"chip":
			if X.chip[0] != null and X.chip[0].k == c.v or X.chip[1] != null and X.chip[1].k == c.v: return false
			var s: int = 0 if X.chip[0] == null else (1 if X.chip[1] == null else -1)
			if s < 0: return false
			X.chip[s] = {k = c.v, cd = 0.0}
		"speciale":
			if X.chip[2] != null: return false
			X.chip[2] = {k = c.v, cd = 0.0}
	if o == player and not torneo_sim:
		sfx("pick"); var n: String = WEAPONS[arma_i(c.v)].n if c.k == "arma" else (ABIL[c.v][0] if c.k in ["chip", "speciale"] else ("Scudo" if c.k == "scudo" else "Acqua fresca"))
		torneo.avvisi.append({t = torneo.t, x = "+ " + n + (": " + ABIL[c.v][2] if c.k in ["chip", "speciale"] else "")}); if torneo.avvisi.size() > 4: torneo.avvisi.pop_front()
	return true
func _arma2(o: E, k: String) -> void:
	var X: Dictionary = o.x_.g; if X.arma2 != "" and X.arma2 != k: o.inv.erase(X.arma2); o.inv.erase(X.arma2 + "_v")
	X.arma2 = k; o.inv[k] = 1; o.inv[k + "_v"] = int(o.inv.get(k + "_v", 0)) + SCORTA_T[k]; if carico_di(o, k) <= 0: metti_carico(o, k, int(WEAPONS[arma_i(k)].fuoco.cap))
	o.weapon = arma_i(k); o.x_.ric = 0.0
func carico_di(o: E, k: String) -> int: return int((o.x_.get("carico", {}) as Dictionary).get(k, 0))
func _stesso_piano(o: E, c: Dictionary) -> bool: return absf(piedi(o) - c.q) < 1.6
func _raccogli_t(o: E, _dt: float) -> void:
	var K: Dictionary = torneo; var me := Vector2(o.x, o.y)
	for c in K.casse + K.drop:
		if c.aperta or c.get("t", 99.0) < DROP_S or absf(c.x - o.x) > 17 or absf(c.y - o.y) > 17 or not _stesso_piano(o, c): continue
		c.aperta = true; if o == player: sfx("t_cassa")
		for i in c.dentro.size():
			if not _dai(o, c.dentro[i]): var d := Vector2.from_angle(i * 2.2 + c.a) * 13; K.terra.append({k = c.dentro[i].k, v = c.dentro[i].v, x = c.x + d.x, y = c.y + d.y, q = c.q})
	for i in range(K.terra.size() - 1, -1, -1):
		var c: Dictionary = K.terra[i]
		if me.distance_squared_to(Vector2(c.x, c.y)) < 200 and _stesso_piano(o, c) and _dai(o, c): K.terra.remove_at(i)
## quello che si può scambiare da qui (AZIONE), o null
func scambio(o: E):
	if torneo == null or o.x_.g.out: return null
	var b = null; var bd := 18.0
	for c in torneo.terra:
		if not c.k in ["arma", "chip", "speciale"] or not _stesso_piano(o, c): continue
		if c.k == "arma" and c.v == o.x_.g.arma2 or c.k != "arma" and o.x_.g.chip.any(func(q) -> bool: return q != null and q.k == c.v): continue
		var d := Vector2(c.x - o.x, c.y - o.y).length(); if d < bd: bd = d; b = c
	return b
func scambia(o: E) -> void:
	var c = scambio(o); if c == null: return
	var X: Dictionary = o.x_.g; var v: String = c.v
	match c.k:
		"arma": c.v = X.arma2; _arma2(o, v)
		"chip": c.v = X.chip[0].k; X.chip[0] = X.chip[1]; X.chip[1] = {k = v, cd = 0.0}  # va via la più vecchia
		"speciale": c.v = X.chip[2].k; X.chip[2] = {k = v, cd = 0.0}
	if o == player: sfx("pick")

# ------------------------------------------------------------------ colpi
func bersagli(chi: E) -> Array:
	if torneo == null: return super(chi)
	var L: Array = []
	for o: E in torneo.g:
		if o == chi or o.x_.g.out: continue
		if _vede and not si_vede(chi, o): continue
		L.append([o, "gioc", 7.0, 1.1])
	return L
## fumo in mezzo e Umbra: il colpo passa lo stesso, ma nessuno può mirare
func si_vede(chi: E, o: E) -> bool:
	var a := Vector2(chi.x, chi.y); var b := Vector2(o.x, o.y)
	if o.x_.g.umbra > torneo.t and a.distance_squared_to(b) > 3600: return false
	for f in torneo.fumo:
		var p := Vector2(f.x, f.y); if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < 42: return false
	return true
func mira_auto(chi: E, a: float, cono := AVANTI) -> Variant: _vede = torneo != null; var b: Variant = super(chi, a, cono); _vede = false; return b
func vola(chi: E, x: float, y: float, z0: float, a: float, pend: float, L: float) -> Dictionary:
	var R := super(chi, x, y, z0, a, pend, L)
	if torneo == null or (torneo.muri.is_empty() and torneo.cupole.is_empty()): return R
	var A := Vector2(x, y); var d := Vector2.from_angle(a)
	for m in torneo.muri:
		var q: Variant = Geometry2D.segment_intersects_segment(A, A + d * R.d, m.a, m.b)
		if q != null: R.d = A.distance_to(q); R.cosa = "muro"
	for c in torneo.cupole:  # si ferma sulla cupola, da dentro e da fuori
		var v := A - Vector2(c.x, c.y); var b := v.dot(d); var k := v.length_squared() - CUPOLA * CUPOLA; var disc := b * b - k
		if disc <= 0: continue
		var t := -b - sqrt(disc); if t < 0: t = -b + sqrt(disc)
		if t > 0 and t < R.d: R.d = t; R.cosa = "cupola"
	return R
const CUPOLA := 42.0
func free_circle(x: float, y: float, r: float) -> bool:
	if torneo != null and r > 4:
		for m in torneo.muri: if Geometry2D.get_closest_point_to_segment(Vector2(x, y), m.a, m.b).distance_to(Vector2(x, y)) < r + 2: return false
	return super(x, y, r)
func colpito(chi: E, o, tipo: String, danno: float, W: Dictionary) -> void:
	if torneo == null: super(chi, o, tipo, danno, W); return
	danneggia(chi, o, danno)
## un Muru chiude i passaggi sotto di lui: chi cammina gli gira attorno
func _muro_nav(m: Dictionary) -> void:
	var N: Nav = torneo.nav; m.chiusi = []; torneo.muri.append(m); var c: Vector2 = (m.a + m.b) / 2
	for j in range(-4, 5):
		for k in range(-4, 5):
			var i := roundi((c.y - N.c.y) / NP + NM + j) * NL + roundi((c.x - N.c.x) / NP + NM + k)
			if N.as_.has_point(i) and not N.as_.is_point_disabled(i) and Geometry2D.get_closest_point_to_segment(N.pos[i], m.a, m.b).distance_to(N.pos[i]) < 15: N.as_.set_point_disabled(i); m.chiusi.append(i)
	for o: E in torneo.g: if o.x_.g.via.size() and Vector2(o.x, o.y).distance_to(c) < 250: o.x_.g.rifai = true
const TRA_LORO := .16  # tra avversari i colpi valgono meno: la partita dura abbastanza da arrivare agli ultimi cerchi
func danneggia(chi: E, o: E, danno: float) -> void:
	var X: Dictionary = o.x_.g; if X.out or torneo.fase != "gioco" or (torneo.get("dio", false) and o == player): return
	if chi != null and chi != o and (torneo_sim or (chi != player and o != player)): danno *= TRA_LORO * clampf(pow(torneo_vivi() / lerpf(12, 2.2, minf(1, torneo.t / 250)), 2), .25, 1.4)  # se ne sono usciti troppi presto, gli altri vanno più piano
	var s := minf(X.scudo, danno); X.scudo -= s; o.hp -= danno - s; o.hurt = .25
	if chi != null and chi != o: X.ultimo = chi; X.ult_t = torneo.t; if X.chi == null: X.chi = chi; X.visto = 0.0; X.chi_t = torneo.t; X.chi_p = Vector2(chi.x, chi.y); X.err = BRAVURA[X.liv][1]
	torneo.spruzzi.append({x = o.x, y = o.y, z = piedi(o) + 1.6, c = chi.x_.g.col if chi != null else "#ffffff", t = torneo.t})
	if o == player and not torneo_sim: o.last_hurt = time; sfx("hurt"); flash_hurt()
func sparo_sentito(chi: E, R: Dictionary) -> void:
	if torneo == null: super(chi, R); return
	chi.x_.g.umbra = 0.0; var p := Vector2(chi.x, chi.y)
	for o: E in torneo.g:  # chi è vicino e non ha altro da fare va a vedere, qualche volta
		var X: Dictionary = o.x_.g
		if o != chi and not X.out and X.chi == null and p.distance_to(Vector2(o.x, o.y)) < 380 and randf() < .04: X.chi_p = p; X.fa = "rumore"
func spara(chi: E, a: float) -> Dictionary:
	if torneo == null: return super(chi, a)
	if torneo.fase != "gioco" or chi.x_.g.out: return {}
	var W: Dictionary = WEAPONS[chi.weapon]
	if not W.has("area"): return super(chi, a)
	if chi.atk_cd > 0 or chi.x_.get("ric", 0.0) > 0: return {}
	if carico(chi) <= 0: ricarica(chi); return {}
	metti_carico(chi, W.k, carico(chi) - 1); chi.atk_cd = W.cd; chi.atk = .001; chi.a = a
	var b: Variant = mira_auto(chi, a, .2); var l: float = clampf(Vector2(b[0].x - chi.x, b[0].y - chi.y).length(), 30, W.range) if b != null else W.range * .6
	var v := vola(chi, chi.x, chi.y, piedi(chi) + 5.0, a, 0.0, l); var p := Vector2(chi.x, chi.y) + Vector2.from_angle(a) * maxf(8, v.d - 6)  # ad arco: passa sopra i ripari, non sopra i palazzi
	torneo.gav.append({a = Vector2(chi.x, chi.y), b = p, z0 = piedi(chi) + 2.0, z1 = quota(p.x, p.y), t = 0.0, dur = .35 + l / 420.0, chi = chi, W = W}); sfx("t_lancio"); sparo_sentito(chi, {presi = []})
	if carico(chi) <= 0: ricarica(chi)
	return {punti = [], presi = []}
func _area(chi: E, p: Vector2, r: float, danno: float, col: String) -> void:
	for o: E in torneo.g:
		var d := p.distance_to(Vector2(o.x, o.y)); if d > r or o.x_.g.out: continue
		if cupola_tra(p, Vector2(o.x, o.y)): continue
		danneggia(chi, o, danno * lerpf(1.0, .45, d / r) * (.4 if o == chi else 1.0))
	torneo.scie.append({x = p.x, y = p.y, r = r, c = col, t = torneo.t})
func cupola_tra(a: Vector2, b: Vector2) -> bool: return torneo.cupole.any(func(c) -> bool: return (a.distance_to(Vector2(c.x, c.y)) < CUPOLA) != (b.distance_to(Vector2(c.x, c.y)) < CUPOLA))
func _gavettoni(dt: float) -> void:
	for i in range(torneo.gav.size() - 1, -1, -1):
		var q: Dictionary = torneo.gav[i]; q.t += dt
		if q.t >= q.dur: torneo.gav.remove_at(i); _area(q.chi, q.b, q.W.area, q.W.dmg, q.chi.x_.g.col); sfx("t_splash")
func _pioggia(dt: float) -> void:
	for i in range(torneo.piogge.size() - 1, -1, -1):
		var q: Dictionary = torneo.piogge[i]; q.t += dt
		if q.t > 1.6 and fmod(q.t, .5) < dt: _area(q.chi, Vector2(q.x, q.y), 55.0, 15.0, q.chi.x_.g.col); sfx("t_splash")
		if q.t > 4.7: torneo.piogge.remove_at(i)
func attack() -> void:
	if torneo != null and (torneo.fase != "gioco" or player.x_.g.out): return
	super()
func _pronto_a_sparare() -> bool: return super() and (torneo == null or (torneo.fase == "gioco" and not player.x_.g.out))

# ------------------------------------------------------------------ abilità (le stesse per tutti)
func abilita(o: E, s: int, verso := NAN) -> bool:
	if torneo == null or torneo.fase != "gioco" or o.x_.g.out or o.salto: return false
	var X: Dictionary = o.x_.g; var c = X.chip[s]
	if c == null or c.cd > 0: return false
	var a: float = o.a if is_nan(verso) else verso; var d := Vector2.from_angle(a); var me := Vector2(o.x, o.y); var t: float = torneo.t
	match c.k:
		"scatto": X.scat = .2; X.scat_d = d
		"ogu": X.ogu = t + 3.0
		"fumera": var p := me + d * 25; torneo.fumo.append({x = p.x, y = p.y, t = t, q = piedi(o)})
		"maestrale":
			torneo.scie.append({x = o.x, y = o.y, r = 120.0, c = "vento", a = a, t = t})
			for q: E in torneo.g:
				var v := Vector2(q.x, q.y) - me
				if q != o and not q.x_.g.out and v.length() < 120 and absf(v.angle_to(d)) < .75 and not q.salto: q.x_.g.spinta = {d = v.normalized(), t = .3}; danneggia(o, q, 6.0)
		"muru": var p := me + d * 20; var w := d.orthogonal() * 24; _muro_nav({a = p - w, b = p + w, t = t, q = piedi(o)})
		"umbra": X.umbra = t + 4.0
		"nuraghe": torneo.cupole.append({x = o.x, y = o.y, t = t, q = piedi(o)})
		"pioggia":
			var b: Variant = mira_auto(o, a, .5); var p := Vector2(b[0].x, b[0].y) if b != null else me + d * 160
			torneo.piogge.append({x = p.x, y = p.y, t = 0.0, chi = o, q = quota(p.x, p.y)})
		"brincu": if not _brincu(o, d): return false
	c.cd = ABIL[c.k][1]; if o == player or me.distance_to(Vector2(player.x, player.y)) < 400: sfx("t_" + c.k)
	return true
## il salto lungo: il punto libero più lontano davanti (fino a 24 m), anche in cima a un muraglione o sulla terrazza
func _brincu(o: E, d: Vector2) -> bool:
	var q0 := piedi(o)
	for l in range(240, 70, -10):
		var p := Vector2(o.x, o.y) + d * l
		if p.distance_to(torneo.z.c) > maxf(torneo.z.r, 100): continue
		for te in TERRAZZE:
			if te.sopra(p.x, p.y) and te.libera(p.x, p.y, .4) and te.quota(p.x, p.y) - q0 < 9: return _brincu_via(o, p, te, te.quota(p.x, p.y), l)
		var c0 := cur_o; cur_o = null; var ok := free_circle(p.x, p.y, 8) and not trunk_hit(p.x, p.y, 7); cur_o = c0
		if ok and quota(p.x, p.y) - q0 < 9 and torneo.nav.pos.has(torneo.nav.id_di(p)): return _brincu_via(o, p, null, quota(p.x, p.y), l)
	return false
func _brincu_via(o: E, p: Vector2, te, q1: float, l: float) -> bool:
	o.a = (p - Vector2(o.x, o.y)).angle(); o.salto = {k = 0, x0 = o.x, y0 = o.y, x1 = p.x, y1 = p.y, q0 = piedi(o), q1 = q1, h = 4.0 + maxf(0, q1 - piedi(o)), b = 0.0, t = 0.0, dur = .7 + l / 300.0, u = 0.0, lungo = true, su = te}
	return true
func salto_avanza(o: E, dt: float) -> void:
	if o.salto == null or not o.salto.has("lungo"): super(o, dt); return
	var S: Dictionary = o.salto; S.t += dt; var u := minf(1, S.t / S.dur); S.u = u; o.x = lerpf(S.x0, S.x1, u); o.y = lerpf(S.y0, S.y1, u); o.br = null; o.lv = -1
	o.z = maxf(0, lerpf(S.q0, S.q1, u) + S.h * 4 * u * (1 - u) - quota(o.x, o.y))
	if u < 1: return
	o.salto = null; o.z = 0.0
	if S.su != null: o.br = S.su; o.lv = 1; o.br_set = true
	else: upd_lv(o)
	if c3d and not torneo_sim: c3d.polvere(o.x, o.y, "pietra")
## scatto e spinta del Maestrale: true = per questo passo si muove solo così
func _mosso(o: E, dt: float) -> bool:
	var X: Dictionary = o.x_.g; var v := Vector2.ZERO
	if o.salto: return false
	if X.spinta != null:
		v = X.spinta.d * 210; X.spinta.t -= dt
		if X.spinta.t <= 0: X.spinta = null
	elif X.scat > 0: v = X.scat_d * 430; X.scat -= dt
	else: return false
	var n := ceili(v.length() * dt / 3); cur_o = o
	for i in n:
		var nx := o.x + v.x * dt / n; var ny := o.y + v.y * dt / n
		if free_circle(nx, o.y, 7) and not trunk_hit(nx, o.y, 6): o.x = nx
		if free_circle(o.x, ny, 7) and not trunk_hit(o.x, ny, 6): o.y = ny
	cur_o = null; upd_lv(o); return true

# ------------------------------------------------------------------ chi è guidato dal gioco
## un passo verso p; segna quanto resta bloccato
func _verso_t(o: E, p: Vector2, v: float, dt: float) -> void:
	var d := p - Vector2(o.x, o.y); var l := d.length(); if l < .5: return
	var s := minf(l, v * dt); d *= s / l; var x0 := o.x; var y0 := o.y; cur_o = o
	if free_circle(o.x + d.x, o.y + d.y, 7): o.x += d.x; o.y += d.y
	else:
		if free_circle(o.x + d.x, o.y, 7): o.x += d.x
		if free_circle(o.x, o.y + d.y, 7): o.y += d.y
	cur_o = null; upd_lv(o); if o.lv == 0 and o.br != null and not o.br is Terrazza: o.lv = 1  # sui ponti si cammina solo sopra (_nav_ok)
	var fatto := Vector2(o.x - x0, o.y - y0).length(); o.moving = true; o.walk += fatto * .25; var X: Dictionary = o.x_.g
	X.blk = X.blk + dt if fatto < s * .3 else maxf(0, X.blk - dt * 2)
func _vai_a(o: E, i: int) -> void:
	var X: Dictionary = o.x_.g; var N: Nav = torneo.nav; if i < 0: return
	X.meta = i; X.via = N.strada(N.vicino(Vector2(o.x, o.y), su_terrazza(o)), i); X.vi = 0; X.blk = 0.0
	# non si torna indietro sul primo punto se il secondo è già davanti
	if X.via.size() > 1 and Vector2(o.x, o.y).distance_to(X.via[1]) < X.via[0].distance_to(X.via[1]): X.vi = 1
func _segui(o: E, v: float, dt: float) -> bool:  # false = arrivato (o niente strada)
	var X: Dictionary = o.x_.g
	if X.get("rifai", false): X.rifai = false; _vai_a(o, X.meta)
	while X.vi < X.via.size() and Vector2(o.x, o.y).distance_to(X.via[X.vi]) < 4: X.vi += 1
	if X.vi >= X.via.size(): X.via = PackedVector2Array(); return false
	_verso_t(o, X.via[X.vi], v, dt)
	if X.blk > .7:  # incastrato: si prende un'altra strada; se dura troppo si va sul punto buono più vicino
		X.blk = 0.0; X.fermo += .7
		if X.fermo > 2.0: var N: Nav = torneo.nav; var p: Vector2 = N.pos[N.vicino(Vector2(o.x, o.y), su_terrazza(o))]; o.x = p.x; o.y = p.y; X.fermo = 0.0; torneo.bloccati += 1
		_vai_a(o, X.meta)
	elif X.blk == 0: X.fermo = maxf(0, X.fermo - dt * .2)
	return true
func _nodo_in(c: Vector2, r: float, giri := 40) -> int:
	var N: Nav = torneo.nav; var b := -1; var bd := INF
	for k in giri:
		var i: int = pick(N.buoni); var d: float = N.pos[i].distance_to(c); if d < r: return i
		if d < bd: bd = d; b = i
	var v := N.vicino(c); return v if v >= 0 else b
func _gioca(o: E, dt: float) -> void:
	var X: Dictionary = o.x_.g; var K: Dictionary = torneo; var me := Vector2(o.x, o.y); var B: Array = BRAVURA[X.liv]; o.moving = false
	X.pensa -= dt; if X.pensa <= 0: X.pensa = .22 + randf() * .08; _pensa(o)
	var chi = X.chi; var lott: bool = chi != null and K.t - X.chi_t < .5 and not X.fa in ["zona", "riparo"]
	if chi != null and K.t - X.chi_t < .5: X.visto += dt; X.err = maxf(B[3], X.err * exp(-B[2] * dt))
	var v := VEL * (1.0 if X.fa in ["zona", "riparo"] else .82)
	if not lott:
		if X.via.size():
			var d0 := Vector2(o.x, o.y); _segui(o, v, dt); var m := Vector2(o.x, o.y) - d0
			if m.length() > .1 and not (chi != null and K.t - X.chi_t < .5): o.a = lerp_angle(o.a, m.angle(), minf(1, dt * 9))
		elif X.riposo > 0: X.riposo -= dt
	else:
		# di lato rispetto a lui, tenendo la distanza giusta per l'arma; ogni tanto si cambia verso o ci si ferma a mirare
		X.lato_t -= dt; if X.lato_t <= 0: X.lato_t = .5 + randf() * 1.1; X.lato = [1.0, -1.0, 0.0, 1.0, -1.0][randi() % 5]
		var w: Vector2 = Vector2(chi.x, chi.y) - me; var l := w.length(); var buona: float = {g_rosa = 70.0, g_mitra = 110.0, g_preciso = 300.0, g_gavettoni = 150.0}.get(WEAPONS[o.weapon].k, 150.0); var u := w / maxf(l, 1)
		var m: Vector2 = u.orthogonal() * X.lato * .8 + u * (.9 if l > buona * 1.25 else (-.7 if l < buona * .6 else 0.0))
		if m.length() > .1: _verso_t(o, me + m * 30, v * .8, dt); if X.blk > .3: X.blk = 0.0; X.lato = -X.lato if X.lato != 0 else 1.0
		X.via = PackedVector2Array()
	if chi == null or chi.x_.g.out or K.t - X.chi_t > .5: return
	var z: Vector2 = Vector2(chi.x - o.x, chi.y - o.y); var a := z.angle(); o.a = lerp_angle(o.a, a, minf(1, dt * 12))
	var W: Dictionary = WEAPONS[o.weapon]
	if X.visto > B[0] and o.atk_cd <= 0 and o.x_.get("ric", 0.0) <= 0 and z.length() < W.range * .97 and not o.salto:
		spara(o, a + randfn(0, X.err)); o.atk_cd += randf() * (.08 if W.k == "g_mitra" else .5); X.err = minf(B[1], X.err + .012)
## a turno, quattro volte al secondo: chi vede, dove va, cosa usa
func _pensa(o: E) -> void:
	var X: Dictionary = o.x_.g; var K: Dictionary = torneo; var N: Nav = K.nav; var Z: Dictionary = K.z; var me := Vector2(o.x, o.y); var B: Array = BRAVURA[X.liv]
	# vista: davanti in un cono largo, vicino anche dietro; niente attraverso muri e fumo. Al massimo tre prove a testa
	if X.chi != null and (X.chi.x_.g.out or K.t - X.chi_t > 3.0): X.chi = null; X.visto = 0.0
	# nessuno si ammazza di colpi al primo incontro: all'inizio si vede meno lontano, e dopo un po' che non si conclude ci si stacca
	var occhi: float = B[4] * [.6, .75, .9, 1.0, 1.0][Z.f]
	if X.fa == "lotta": X.lotta_t = X.get("lotta_t", 0.0) + .26
	else: X.lotta_t = maxf(0, X.get("lotta_t", 0.0) - .1)
	if Z.f < 4 and X.lotta_t > 5.0 + X.liv: X.lotta_t = 0.0; X.via_da = X.chi; X.via_t = K.t + 9.0; X.chi = null; X.visto = 0.0; X.fa = "stacca"; _vai_a(o, _nodo_in(Z.n, maxf(Z.nr * .9, 12)))
	_vede = true; var L: Array = bersagli(o).filter(func(b) -> bool: var d := Vector2(b[0].x - o.x, b[0].y - o.y); var l := d.length(); return l < occhi and not (b[0] == X.get("via_da") and K.t < X.via_t and l > 60) and (l < 70 or absf(d.angle_to(Vector2.from_angle(o.a))) < 1.15 or b[0] == X.chi)); _vede = false
	L.sort_custom(func(a, b) -> bool: return me.distance_squared_to(Vector2(a[0].x, a[0].y)) * (.6 if a[0] == X.chi else 1.0) < me.distance_squared_to(Vector2(b[0].x, b[0].y)) * (.6 if b[0] == X.chi else 1.0))
	for i in mini(3, L.size()):
		if not in_vista(o, L[i]): continue
		if X.chi != L[i][0]: X.chi = L[i][0]; X.visto = 0.0; X.err = B[1]
		X.chi_t = K.t; X.chi_p = Vector2(X.chi.x, X.chi.y); break
	var vede: bool = X.chi != null and K.t - X.chi_t < .3; var dist := me.distance_to(X.chi_p) if vede else INF
	# arma: quella trovata finché ha vernice e la distanza va bene, sennò la pistola
	var vuole := "g_pistola"
	if X.arma2 != "" and (carico_di(o, X.arma2) > 0 or int(o.inv.get(X.arma2 + "_v", 0)) > 0) and (not vede or dist < WEAPONS[arma_i(X.arma2)].range * .95) and not (X.arma2 == "g_gavettoni" and dist < 55): vuole = X.arma2
	if WEAPONS[o.weapon].k != vuole: o.weapon = arma_i(vuole)
	elif not vede and carico(o) < int(WEAPONS[o.weapon].fuoco.cap) / 2: ricarica(o)
	_usa(o, vede, dist)
	# 1. la zona: si parte in tempo, contando la strada vera un terzo più lunga della linea dritta
	var fuori_n: float = me.distance_to(Z.n) - Z.nr * .85; var resta: float = Z.t + (ZONE[Z.f][2] if Z.st == "attesa" else 0.0)
	if fuori_n > 0 and X.get("lunga_z") != Z.n or K.t - X.get("lunga_t", -9.0) > 6.0:  # quanto è lunga la strada vera fin dentro il cerchio nuovo
		var d := 0.0
		if fuori_n > 0:
			var S := N.strada(N.vicino(me, su_terrazza(o)), N.vicino(Z.n))
			for i in range(1, S.size()):
				d += S[i].distance_to(S[i - 1]); if S[i].distance_to(Z.n) < Z.nr * .8: break
		X.lunga = d; X.lunga_z = Z.n; X.lunga_t = K.t
	if X.fz or (fuori_n > 0 and maxf(fuori_n, X.lunga) / VEL * 1.4 + 9.0 + X.liv * 2 > resta):
		if X.fa != "zona" or X.via.is_empty() or N.pos[X.meta].distance_to(Z.n) > maxf(Z.nr, 15): X.fa = "zona"; _vai_a(o, N.entra(N.strada(N.vicino(me, su_terrazza(o)), N.vicino(Z.n)), Z.n, maxf(Z.nr * randf_range(.45, .8), 12)))
		return
	if X.fa == "zona": X.fa = ""; X.via = PackedVector2Array()
	# 2. messo male: un riparo che lui non vede
	if X.chi != null and K.t - X.ult_t < 2.5 and o.hp + X.scudo < [25, 35, 45][X.liv] and X.fa != "riparo":
		var b := -1; var bd := INF; var nem := [X.chi, "gioc", 7.0, 1.1]
		for k in 7:
			var i := N.vicino(me + Vector2.from_angle(randf() * TAU) * randf_range(35, 130)); if i < 0: continue
			var p: Vector2 = N.pos[i]; if p.distance_to(Z.c) > Z.r - 15: continue
			var v: Vector2 = p - Vector2(nem[0].x, nem[0].y); var r := vola(nem[0], nem[0].x, nem[0].y, piedi(nem[0]) + CANNA, v.angle(), 0.0, v.length())
			if r.cosa != "" and p.distance_to(me) < bd: bd = p.distance_to(me); b = i
		if b >= 0: X.fa = "riparo"; X.rip_t = K.t; _vai_a(o, b); return
	if X.fa == "riparo":
		if X.via.size() or K.t - X.rip_t < 4.0: return
		X.fa = ""
	if vede: X.fa = "lotta"; return
	if X.fa == "stacca":
		if X.via.size(): return
		X.fa = ""
	if X.fa == "lotta": X.fa = ""; if X.chi != null: _vai_a(o, N.vicino(X.chi_p))  # dov'era l'ultima volta
	# 3. cose da prendere, le più vicine e dentro la zona
	if X.fa == "cassa" and X.via.size() and not X.cassa.get("aperta", false): return
	var vuoto := int(X.arma2 == "") + int(X.chip[0] == null) + int(X.chip[1] == null) + int(X.scudo < 20)
	if vuoto > 0 or K.drop.any(func(d) -> bool: return not d.aperta):
		var b = null; var bd := 420.0 if vuoto > 1 else 260.0
		for c in K.casse + K.drop + K.terra:
			if c.get("aperta", false) or c.get("t", 99.0) < DROP_S * .5: continue
			var p := Vector2(c.x, c.y); if p.distance_to(Z.n) > Z.nr + 60 and Z.st == "stringe" or p.distance_to(Z.c) > Z.r - 20: continue
			if c.has("k") and (c.k == "arma" and X.arma2 != "" or c.k == "chip" and X.chip[1] != null or c.k == "speciale" and X.chip[2] != null or c.k == "vita" and o.hp > 70 or c.k == "scudo" and X.scudo > 25): continue
			if is_same(X.get("no"), c): continue
			var d := p.distance_to(me) * (.5 if c.has("t") else 1.0); if d < bd: bd = d; b = c
		if b != null: X.fa = "cassa"; X.no = X.get("cassa") if is_same(X.get("cassa"), b) else null; X.cassa = b; _vai_a(o, N.vicino(Vector2(b.x, b.y), b.q - quota(b.x, b.y) > 2)); return
	# 4. un rumore da controllare, oppure un giro: chi è bravo cerca gli altri, chi non lo è gira largo
	if X.via.size(): return
	if X.riposo > 0: return
	if X.fa == "rumore": X.fa = ""; _vai_a(o, N.vicino(X.chi_p)); return
	X.fa = "giro"; X.riposo = randf() * [3.0, 1.8, .8][X.liv]; _vai_a(o, _nodo_in(Z.n, maxf(Z.nr * .9, 12)) if randf() < .25 else _nodo_in(me, 300))
func _usa(o: E, vede: bool, dist: float) -> void:
	var X: Dictionary = o.x_.g; if randf() > [.25, .4, .6][X.liv]: return
	var male: bool = torneo.t - X.ult_t < 1.2; var a: float = (X.chi_p - Vector2(o.x, o.y)).angle() if X.chi != null else o.a; var poco: bool = o.hp + X.scudo < 50
	for s in 3:
		var c = X.chip[s]; if c == null or c.cd > 0: continue
		var ok := false; var v := a
		match c.k:
			"scatto":
				if male and poco: ok = true; v = a + PI / 2 * X.lato if X.lato != 0 else a + PI
				elif X.fa == "zona" and X.via.size() > X.vi + 3: ok = true; v = (X.via[X.vi + 2] - Vector2(o.x, o.y)).angle()
			"ogu": ok = not vede and torneo.t > 20 and randf() < .3
			"fumera": ok = male and poco
			"maestrale": ok = vede and dist < 90
			"muru": ok = vede and male and dist > 60 and X.fa != "zona" and torneo.nav.largo(Vector2(o.x, o.y))
			"umbra": ok = (male and poco) or (X.fa == "zona" and vede)
			"nuraghe": ok = male and poco and vede
			"pioggia": ok = vede and dist > 70
			"brincu":
				if X.fa == "zona" and X.fz: ok = true; v = (torneo.z.n - Vector2(o.x, o.y)).angle()
				elif male and poco: ok = true; v = a + PI
		if ok and abilita(o, s, v):
			if c.k == "ogu":
				var b = null; var bd := 400.0
				for q: E in torneo.g: if q != o and not q.x_.g.out: var d := Vector2(q.x - o.x, q.y - o.y).length(); if d < bd: bd = d; b = q
				if b != null: X.chi_p = Vector2(b.x, b.y); X.fa = "rumore"; X.via = PackedVector2Array(); X.riposo = 0.0
			elif c.k in ["brincu", "scatto"]: X.via = PackedVector2Array(); X.fa = "" if c.k == "scatto" else X.fa
			return

# ------------------------------------------------------------------ comandi, porte, disegno
func near_door(): return null if torneo != null else super()
func near_service(): return null if torneo != null else super()
func toggle_car() -> void: if torneo == null: super()
func bag_apri() -> void: if torneo == null: super()
func wheel_apri() -> void:
	if torneo == null: super(); return
	arma_cambia()
func arma_cambia() -> void:
	var k: String = player.x_.g.arma2; if k == "": return
	player.weapon = arma_i("g_pistola" if WEAPONS[player.weapon].k == k else k); player.x_.ric = 0.0; sfx("tick")
func btn_visibile(n: String) -> bool:
	if n in ["t1", "t2", "t3"]: return torneo != null and torneo.schermo == "" and not player.x_.g.out and player.x_.g.chip[int(n[1]) - 1] != null
	if torneo == null: return super(n)
	if torneo.schermo != "" or player.x_.g.out or torneo.fase == "fine": return false
	match n:
		"atk": return true
		"wpn": return player.x_.g.arma2 != ""
		"act": return scambio(player) != null
		"jump", "ric": return super(n)
	return false
func btn_testo(n: String) -> Array:
	if torneo != null:
		if n in ["t1", "t2", "t3"]: var c = player.x_.g.chip[int(n[1]) - 1]; return [c.k, "", "", ceilf(c.cd / ABIL[c.k][1] * 40) / 40, ceili(c.cd)] if c != null else ["", "", "", 0.0, 0]
		if n == "act": return ["SCAMBIA", "", ""]
	return super(n)
func premi(n: String) -> void:
	if torneo != null:
		if n in ["t1", "t2", "t3"]:
			if not abilita(player, int(n[1]) - 1): sfx("scatto")
		elif n == "wpn": arma_cambia()
		elif n == "act": scambia(player)
		elif n in ["jump", "ric", "atk"]: super(n)
		return
	super(n)
func joy_attivo() -> bool: return super() and (torneo == null or not player.x_.g.out)
func tasto(e: InputEvent) -> void:
	if torneo != null and e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_1, KEY_2, KEY_3: premi("t" + str(e.physical_keycode - KEY_0)); return
			KEY_Q: arma_cambia(); return
			KEY_E: scambia(player); return
			KEY_F, KEY_B, KEY_T, KEY_M, KEY_TAB: return
	super(e)
var _mio := false
func paint_knife(c: Ctx, k: String) -> void:
	if not ABIL.has(k) and not k.begins_with("g_"): super(c, k); return
	var P := func(col: String, pts: Array, chiudi := true) -> void:
		c.begin_path(); c.move_to(pts[0], pts[1])
		for i in range(2, pts.size(), 2): c.line_to(pts[i], pts[i + 1])
		if chiudi: c.close_path(); c.fill_style = col; c.fill()
		else: c.stroke_style = col; c.stroke()
	var F := "#fff4dc"; var S := "#ffb52e"; c.join("round"); c.line_width = 1.0
	match k:
		"g_pistola": P.call(S, [-7, -1, -4, -1, -3.4, 4.6, -6.6, 5.6]); P.call("#f4f1e6", [-5, -2.4, 7, -2.4, 7, .4, -5, .8]); P.call("#ff3d7f", [-2, -4.4, 2, -4.4, 2, -2.4, -2, -2.4])
		"g_mitra": P.call("#f4f1e6", [-9, -2, 8, -2, 8, .2, -9, .6]); P.call(S, [-5, .6, -2.6, .6, -2.4, 4.8, -5, 4.8]); P.call("#2fb7ff", [0, .4, 2.6, .4, 3.4, 5.6, .8, 5.6])
		"g_rosa": P.call(S, [-11, -.6, -3, -1.4, -3, 1, -6, 1.2, -11, 3]); P.call("#f4f1e6", [-3, -1.8, 9, -1.8, 10.5, -3, 10.5, 1.8, 9, .6, -3, .6]); P.call("#4fe06a", [0, .8, 5, .8, 5, 2, 0, 2])
		"g_preciso": P.call(S, [-11, -.4, -4, -1, -4, 1, -6, 1, -11, 3]); P.call("#f4f1e6", [-4, -1, 11.5, -1, 11.5, .2, -4, .8]); P.call("#a96bff", [-2, -3.6, 4, -3.6, 4, -1.9, -2, -1.9])
		"g_gavettoni": P.call("#f4f1e6", [-9, -2.2, 7, -2.8, 7, 2, -9, 1.6]); P.call(S, [-4, 1.6, -1.6, 1.6, -1.8, 5.2, -4.4, 5.2]); c.fill_style = "#2fb7ff"; c.circle(8.2, -.4, 3)
		"scatto": for x in [-6.0, 0.0]: P.call(F, [x, -6, x + 3, -6, x + 7, 0, x + 3, 6, x, 6, x + 4, 0])
		"ogu": P.call(F, [-9, 0, -5, -4, 0, -5.4, 5, -4, 9, 0, 5, 4, 0, 5.4, -5, 4]); c.fill_style = "#2c3350"; c.circle(0, 0, 3.4); c.fill_style = F; c.circle(1, -1, 1.1)
		"fumera": c.fill_style = F; c.circle(-4, 2, 3.6); c.circle(0, -2, 4.4); c.circle(4.6, 1.6, 3.8); c.circle(0, 3, 3)
		"maestrale": c.line_width = 1.6; P.call(F, [-8, -4, 4, -4, 6.4, -5.6, 5, -7.4], false); P.call(F, [-8, 0, 8, 0], false); P.call(F, [-8, 4, 3, 4, 5.4, 5.8, 4, 7.4], false)
		"muru": for j in 3: for i in 2 + j % 2: var x := (i - (1 + j % 2) / 2.0) * 6.2; P.call(F, [x - 2.7, j * 4.2 - 6, x + 2.7, j * 4.2 - 6, x + 2.7, j * 4.2 - 2.6, x - 2.7, j * 4.2 - 2.6])
		"umbra": c.fill_style = F; c.circle(0, 0, 7); c.fill_style = "#2c3350"; c.circle(3.2, -2, 6)
		"nuraghe": for j in 4: P.call(F, [-4.4 - j * .9, j * 3.3 - 6.4, 4.4 + j * .9, j * 3.3 - 6.4, 5.1 + j * .9, j * 3.3 - 3.8, -5.1 - j * .9, j * 3.3 - 3.8]); if j == 3: P.call("#5a2450", [-1.5, 2, 1.5, 2, 1.8, 6.4, -1.8, 6.4])
		"pioggia":
			var col := ["#ff3d7f", "#ffd21f", "#2fb7ff", "#4fe06a"]
			for i in 4: var x := (i - 1.5) * 4.4; var y := (i % 2) * 5.0 - 3; c.fill_style = col[i]; c.circle(x, y + 1.6, 2.1); P.call(col[i], [x - 1.9, y + .8, x, y - 4, x + 1.9, y + .8])
		"brincu": c.line_width = 2; c.stroke_style = F; c.begin_path(); c.arc(-1, 5, 7.4, PI, PI * 1.85); c.stroke(); P.call(F, [2.6, 1.6, 9.4, .4, 7, 6.8])
func draw_person(c: Ctx, L, o: Dictionary) -> void: if torneo == null or _mio: super(c, L, o)  # personaggi fissi e gente della piazza: via durante la partita
func osp_draw(x: Ctx) -> void:
	super(x)
	if torneo == null: return
	var me := Vector2(player.x, player.y); _mio = true; var L: Array = []
	for o: E in torneo.g: if o != player and o != torneo.vista and (not o.x_.g.out or o.x_.g.out_t < 3.0) and not (o.x_.g.umbra > torneo.t and me.distance_to(Vector2(o.x, o.y)) > 60): L.append([me.distance_squared_to(Vector2(o.x, o.y)), o])
	if torneo.vista != null: L.append([-1.0, torneo.vista])
	L.sort_custom(func(a, b) -> bool: return a[0] < b[0])
	for i in mini(8, L.size()):
		var o: E = L[i][1]; if L[i][0] > 640000: break
		x.save(); x.translate(o.x, o.y); x.rotate(o.a); draw_person(x, o.look if o != player else player.look, {walk = o.walk if o.moving else 0.0, atk = o.atk, hurt = o.hurt, weapon = o.weapon, a = o.a, chi = o, arma = 1, ko = false, resa = o.x_.g.out}); x.restore()
		if o.x_.g.out: testo3d("Fuori!", o.x, o.y, "fumetto", o.x_.g.col)
	var n := 0
	for p in torneo.pubblico:
		if n >= 3 or L.size() > 5 or me.distance_to(Vector2(p.x, p.y)) > 420: continue
		n += 1; x.save(); x.translate(p.x, p.y); x.rotate(p.a); draw_person(x, p.look, {walk = 0.0, atk = 0.0, weapon = 0, a = p.a}); x.restore()
	_mio = false
func notifica_ferma() -> bool: return torneo != null or super()

# ------------------------------------------------------------------ minimappa: cerchio di adesso, prossimo, casse vicine no (si cercano)
func mini_raggio() -> float: return 1350.0 if torneo != null else super()
func demo_mini(c: Ctx, ox: float, oy: float, sc: float, w: float) -> void:
	if torneo == null: super(c, ox, oy, sc, w); return
	var Z: Dictionary = torneo.z; c.line_width = 5; c.stroke_style = "#ff3d7f"; c.begin_path(); c.arc((Z.c.x - ox) * sc, (Z.c.y - oy) * sc, maxf(1, Z.r * sc), 0, TAU); c.stroke()
	if Z.nr > 0: c.line_width = 4; c.stroke_style = "#ffffff"; c.begin_path(); c.arc((Z.n.x - ox) * sc, (Z.n.y - oy) * sc, Z.nr * sc, 0, TAU); c.stroke()
	for d in torneo.drop: if not d.aperta: c.fill_style = "#ffd21f"; c.circle((d.x - ox) * sc, (d.y - oy) * sc, 9)
	if player.x_.g.ogu > torneo.t: for o in torneo.g: if o != player and not o.x_.g.out and Vector2(o.x - player.x, o.y - player.y).length() < 450: c.fill_style = o.x_.g.col; c.circle((o.x - ox) * sc, (o.y - oy) * sc, 8)
func chiave_mini(lato: float) -> Array:
	var k := super(lato)
	if torneo != null: var Z: Dictionary = torneo.z; k.append_array([roundi(Z.r / 12), Vector2i(Z.c / 12), Vector2i(Z.n / 12), torneo.drop.map(func(d) -> bool: return d.aperta), int(time * 5) if player.x_.g.ogu > torneo.t else 0])
	return k

# ------------------------------------------------------------------ Grodde all'Hangar, messaggio di Gem, app Giochi
var GRODDE_LOOK := {sex = "m", skin = 1, hairHex = "#2a211c", hs = "ricci", beard = true, top = "maglietta", shirtHex = "#ff8a1f", pantsHex = "#3a4150", cap = "", capHex = "#ff8a1f", glasses = 0}
func make_hangar(p: Dictionary) -> Dictionary:
	var I := super(p); I.npcs.append({x = 52, y = 206, a = -PI / 2, look = GRODDE_LOOK, name = "Grodde", walk = 0.0}); I.svc.append({x = 52, y = 190, label = "GRODDE", grodde = 1}); return I
func use_service(s) -> void:
	if s is Dictionary and s.has("grodde"): talk_grodde(); return
	super(s)
## chi è al verde entra lo stesso finché non ha giocato la prima volta: la prima la offre Grodde, ma bisogna poterci arrivare
func enter_door(d) -> void:
	if d and d.get("kind") == "poi" and d.get("p") and d.p.get("custom") == "hangar" and not hang_vip() and player.money < HANG_PREZZO and sq_open() and int(torneo_st.n) == 0:
		player.money += HANG_PREZZO; var m: int = player.money; super(d); player.money = m - HANG_PREZZO; banner("Hangar 07014", "Sei nella lista di Grodde: entri gratis", 1800); return
	super(d)
func talk_grodde() -> void:
	var no := gioco_no()
	if no != "": say([["grodde", "Il torneo è pronto, ma tu no: %s." % (no[0].to_lower() + no.substr(1))]]); return
	var R := func() -> void: torneo_chiedi()
	if int(torneo_st.n) > 0: say([["grodde", "Eccolo! Un'altra? Oggi %s." % ("il premio è pieno" if torneo_oggi() < PIENI_AL_GIORNO else "il premio è ridotto, ma si gioca lo stesso")]], R); return
	say([["grodde", "Ajò, {nome}! Dodici persone, fucili a vernice, un pezzo di paese chiuso apposta: resta in piedi solo uno."], ["grodde", "Armi e chip si trovano nelle casse, la zona si stringe, e chi finisce colorato alza le mani ed esce. Nessuno si fa male, al massimo la maglietta."],
		["grodde", "L'iscrizione costa %d euro, il primo ne porta a casa %d. %s" % [QUOTA_T, PREMI[0], "Ci stai?" if player.money >= QUOTA_T else "Non li hai? La prima la offro io."]]], R)
## la domanda sta in HudTorneo (schermo "iscrizione")
var iscrizione := false
func torneo_chiedi() -> void: iscrizione = true
func _invito() -> void: if sq_open() and int(torneo_st.n) == 0: messaggio("gem", "All'Hangar c'è uno che organizza una cosa. Vacci.", [], "torneo_invito")
func osp_tick(dt: float) -> void:
	super(dt)
	if _passo % 600 == 0: _invito()
func gioco_no() -> String:
	if torneo != null: return "Sei già in partita"
	if ed_on or dlg_open or not started: return "Non adesso"
	return super()
func giochi() -> Array:
	var L := super()
	if int(torneo_st.n) > 0:
		var rec: PackedStringArray = []; for r in torneo_st.rec: rec.append("%d° posto, %d fuori" % [r[0], r[1]])
		L.push_front({n = "Torneo di Grodde", x = "Dodici in piazza coi fucili a vernice, circa cinque minuti. Iscrizione %d €, premi %d, %d e %d €.\nI tuoi migliori: %s." % [QUOTA_T, torneo_premio(1), torneo_premio(2), torneo_premio(3), " · ".join(rec)], no = gioco_no() if player.money >= QUOTA_T or gioco_no() != "" else "Servono %d €" % QUOTA_T, fn = torneo_parti})
	return L
func sfx(k: String) -> void:
	match k:
		"sparo_g_pistola": noise(.05, .10, 2600); tone(520, .05, "sine", .10, 260)
		"sparo_g_mitra": noise(.035, .07, 3200); tone(640, .035, "sine", .06, 380)
		"sparo_g_rosa": noise(.11, .16, 1500); tone(260, .10, "sine", .16, 110)
		"sparo_g_preciso": noise(.07, .12, 4200); tone(900, .12, "sine", .10, 220)
		"t_lancio": tone(200, .16, "sine", .14, 420)
		"t_splash": noise(.16, .14, 900)
		"t_botta": noise(.2, .2, 500)
		"t_cassa": tone(420, .06, "triangle", .12, 640); noise(.05, .06, 2400)
		"t_fuori": tone(700, .12, "triangle", .14, 320)
		"t_zona": tone(330, .22, "triangle", .16, 220)
		"t_via": tone(520, .1, "triangle", .18, 1040)
		"t_drop": tone(880, .3, "sine", .12, 440)
		"t_scatto": noise(.14, .12, 2200)
		"t_ogu": tone(660, .18, "sine", .14, 1320)
		"t_fumera": noise(.4, .12, 700)
		"t_maestrale": noise(.5, .18, 1100)
		"t_muru": tone(110, .14, "triangle", .2, 70); noise(.1, .12, 600)
		"t_umbra": tone(980, .25, "sine", .10, 240)
		"t_nuraghe": tone(150, .4, "triangle", .18, 300)
		"t_pioggia": tone(1200, .4, "sine", .10, 300)
		"t_brincu": tone(240, .3, "sine", .18, 900)
		_: super(k)
## prove e foto (--fai=torneo, pannello di debug, Prova prestazioni): si parte subito, senza pagare
func torneo_prova(a := {}) -> void:
	if torneo != null or not started: return
	if a.get("schermo", "") == "iscrizione": iscrizione = true; return
	while c3d and not (c3d.attiva and _t3d): await get_tree().process_frame  # da --fai si parte prima che la città sia accesa
	seed(int(a.get("seme", "5"))); torneo_arriva(int(a.get("arena", "0"))); torneo.conta = float(a.get("conta", "0.1")); torneo.dio = a.has("dio"); var X: Dictionary = player.x_.g
	if a.has("arma2"): _arma2(player, a.arma2)
	if a.has("chip"): var L: PackedStringArray = str(a.chip).split(","); for i in mini(3, L.size()): if L[i] != "": X.chip[i] = {k = L[i], cd = 0.0}
	if a.has("salta"):  # avanti veloce: gli altri giocano, il giocatore sta fermo e non si fa male
		var d := 1 / 30.0; torneo_sim = true; X.out = true; torneo.fase = "gioco"; for i in int(float(a.salta) / d): time += d; _partita(d)
		X.out = false; torneo_sim = false; player.hp = 100.0; var p: Vector2 = torneo.nav.pos[_nodo_in(torneo.z.c, torneo.z.r * .6)]; player.x = p.x; player.y = p.y; player.a = (torneo.z.c - p).angle()
	if a.has("usa"): dopo_timer(float(a.get("usa_dopo", "3")), func() -> void: for s in str(a.usa).split(","): abilita(player, int(s)))
	if a.has("vicini"):  # N avversari davanti, per le foto e la Prova prestazioni
		for i in mini(int(a.vicini), 11): var o: E = torneo.g[i + 1]; var q: Vector2 = torneo.nav.pos[torneo.nav.vicino(Vector2(player.x, player.y) + Vector2.from_angle(player.a + (i % 4 - 1.5) * .3) * (70 + 22 * i))]; o.x = q.x; o.y = q.y; o.a = (Vector2(player.x, player.y) - q).angle(); upd_lv(o); o.x_.g.via = PackedVector2Array()
	if a.has("butta"): dopo_timer(3, func() -> void: for i in range(1, 4): torneo.g[i].x_.g.ultimo = player; torneo.g[i].hp = 0.0)
	match a.get("schermo", ""):
		"fuori": dopo_timer(3, func() -> void: player.x_.g.ultimo = torneo.g[3]; player.hp = 0.0)
		"fine": dopo_timer(3, func() -> void: for i in range(1, 12): torneo.g[i].x_.g.ultimo = player if i < 5 else torneo.g[(i + 3) % 12]; torneo.g[i].hp = 0.0)
