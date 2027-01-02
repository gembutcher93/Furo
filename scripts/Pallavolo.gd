extends RefCounted
## 0.17.0: una partita di pallavolo 6 contro 6, senza schermo: regole, traiettorie, intelligenza. La disegnano gze_pallavolo e Palazzetto3D.
## Metri: x 0..9 (da sinistra a destra visto dal nostro campo), y 0..18 (rete a 9, il nostro campo è y > 9), z = altezza.
## (u, v) = coordinate di squadra: u da sinistra a destra guardando la rete, v metri dalla rete.
## La palla è sempre una parabola calcolata al momento del tocco (pos(t)): cerchio a terra, avversari e arrivo usano la stessa formula.
const GR := 9.81
const RETE := 2.43
const R_PALLA := .11
const PUNTI := 15
const TETTO := 21
const NOI := {ric = .48, dif = .43, vel = 4.7, rea = .29, att = .62, err = .080, mur = .45, bat = .45}  # i compagni di chi gioca
const DIFESA := [.18, .42]  # quante schiacciate si tengono in gioco: base, più quanto è brava la squadra
const RUOLI := ["P", "S", "C", "O", "S", "C"]  # ordine di rotazione: palleggiatore, schiacciatore, centrale, opposto, schiacciatore, centrale

class Gi:
	var t := 0; var n := 0; var ruolo := "S"
	var x := 0.0; var y := 0.0; var z := 0.0; var vx := 0.0; var vy := 0.0; var a := 0.0
	var tx := 0.0; var ty := 0.0; var fretta := 1.0      # dove va e a quale frazione della velocità
	var anim := "attesa"; var at := 0.0; var ad := 1.0    # animazione in corso, da quando, quanto dura
	var salto := -9.0; var sh := 0.0                      # inizio e altezza del salto
	var fermo := 0.0                                      # fino a quando si rialza
	var px := 0.0; var py := 0.0                          # dov'era quando la palla è partita
	func p() -> Vector2: return Vector2(x, y)
	func dur() -> float: return 2.0 * sqrt(2.0 * maxf(sh, .05) / 9.81)

## come gioca una squadra: ric = errore in ricezione, dif = difesa, vel = m/s, rea = s di reazione, att = potenza e mira, err = errori, mur = muro, bat = battuta
const LIVELLI := [
	{ric = .62, dif = .35, vel = 4.4, rea = .33, att = .46, err = .105, mur = .30, bat = .30},   # quarti
	{ric = .46, dif = .44, vel = 4.75, rea = .28, att = .66, err = .074, mur = .45, bat = .45},   # semifinale
	{ric = .41, dif = .458, vel = 4.81, rea = .268, att = .718, err = .068, mur = .53, bat = .53}]   # finale

var rng := RandomNumberGenerator.new()
var sq := [[], []]          # giocatori
var liv := [{}, {}]
var off := [0, 0]           # rotazione: chi è in posto p è il giocatore (p - 1 + off) % 6
var punti := [0, 0]
var batte := 0
var t := 0.0
var fase := "servizio"      # servizio, gioco, punto, fine
var tf := 0.0               # da quando dura la fase
var battitore: Gi
var detto := {}             # {x, t, chi}: ultimo punto e perché
var umano := true           # la squadra 0 ha un giocatore vero
var suoni: Array = []       # quello che è successo da quando si è guardato: [nome, forza]
var conto := {servizio = 0, attacco = 0, muro = 0, errore = 0, tocchi = 0, scambi = 0, fermi = 0, lungo = 0}
var stat := [{}, {}]         # punti di ogni squadra per tipo
# palla
var b0 := Vector3(4.5, 18, 1); var bv := Vector3.ZERO; var ba := Vector3(0, 0, -GR); var bt := 0.0
var volo := false
var t_terra := 0.0          # quando tocca terra
var t_rete := -1.0          # quando passa sopra la rete (-1 = non passa)
var terra := Vector2.ZERO
var tipo := ""              # ultimo tocco: servizio, bagher, alzata, attacco, pallonetto, appoggio, muro, rete
# regole
var ultimo: Gi; var dopo_muro := false; var lato_t := -1; var n_tocchi := 0; var toc_scambio := 0
var prossimo := {}          # {g, tc, p, cosa}: chi tocca, quando, dove
var qual := 2               # ricezione: 2 perfetta, 1 buona, 0 sporca
var scelta := ""            # dove alza chi gioca: sx, ce, dx, se
# chi gioca
var attivo: Gi; var momento := ""   # servizio, ricevi, alza, attacca, mura, copri
var joy := Vector2.ZERO             # x = destra, y = verso di noi
var prem := -9.0; var prem2 := -9.0; var carica := -1.0; var lento := 0.0; var lob := false; var esito := {}  # esito = {x, t}: scritta breve
var ult_dir := Vector2.ZERO

func _init(seme := 0, avv := 0, io := true) -> void:
	rng.seed = seme if seme else randi(); umano = io
	liv = [NOI.duplicate(), LIVELLI[avv].duplicate()]
	for s in 2:
		for i in 6:
			var g := Gi.new(); g.t = s; g.n = i; g.ruolo = RUOLI[i]; sq[s].append(g)
	batte = rng.randi() % 2; off = [rng.randi() % 6, rng.randi() % 6]; _prepara(true)

## la lezione: battono sempre loro, piano e in campo, e gli scambi non finiscono mai
func lezione() -> void:
	liv[1] = {ric = .2, dif = .1, vel = 4.0, rea = .5, att = .2, err = 0.0, mur = 0.0, bat = 0.0}; batte = 1; _prepara(true); facile = true
var facile := false
# ------------------------------------------------------------------ campo e rotazione
static func mondo(s: int, u: float, v: float) -> Vector2: return Vector2(u, 9.0 + v) if s == 0 else Vector2(9.0 - u, 9.0 - v)
static func uv(s: int, x: float, y: float) -> Vector2: return Vector2(x, y - 9.0) if s == 0 else Vector2(9.0 - x, 9.0 - y)
func posto(g: Gi) -> int: return posmod(g.n - off[g.t], 6) + 1
func in_posto(s: int, p: int) -> Gi: return sq[s][(p - 1 + off[s]) % 6]
func prima_linea(g: Gi) -> bool: return posto(g) in [2, 3, 4]
func palleggiatore(s: int) -> Gi: return sq[s][0]
static func dentro(p: Vector2) -> bool: return p.x > -R_PALLA and p.x < 9 + R_PALLA and p.y > -R_PALLA and p.y < 18 + R_PALLA

## dove sta ognuno quando si batte (posto -> Vector2(u, v)), nel rispetto delle posizioni
func schiera(s: int) -> Dictionary:
	if s == batte: return {1 : Vector2(7.2, 9.7), 2 : Vector2(7.4, 1.0), 3 : Vector2(4.5, 1.0), 4 : Vector2(1.6, 1.0), 5 : Vector2(1.7, 6.3), 6 : Vector2(4.6, 7.0)}
	match posto(palleggiatore(s)):  # il palleggiatore di seconda linea si nasconde dietro al suo compagno; riceve chi non alza
		1: return {1 : Vector2(8.3, 2.5), 2 : Vector2(8.2, 1.5), 3 : Vector2(5.4, 1.5), 4 : Vector2(1.6, 5.9), 5 : Vector2(3.9, 6.8), 6 : Vector2(7.1, 6.4)}
		6: return {1 : Vector2(7.5, 6.4), 2 : Vector2(8.0, 1.6), 3 : Vector2(5.4, 1.5), 4 : Vector2(4.5, 5.9), 5 : Vector2(1.6, 6.4), 6 : Vector2(5.5, 2.4)}
		5: return {1 : Vector2(4.8, 6.8), 2 : Vector2(7.5, 5.9), 3 : Vector2(4.5, 1.5), 4 : Vector2(1.0, 1.5), 5 : Vector2(1.2, 2.5), 6 : Vector2(1.9, 6.4)}
	return {1 : Vector2(7.4, 6.4), 2 : Vector2(7.6, 2.0), 3 : Vector2(4.7, 1.5), 4 : Vector2(1.4, 2.4), 5 : Vector2(1.6, 6.4), 6 : Vector2(4.5, 6.9)}
## falli di posizione: ogni prima linea davanti al suo corrispondente, ogni linea in ordine da sinistra a destra
static func posizioni_ok(S: Dictionary) -> bool:
	return S[2].y < S[1].y and S[3].y < S[6].y and S[4].y < S[5].y and S[4].x < S[3].x and S[3].x < S[2].x and S[5].x < S[6].x and S[6].x < S[1].x
## dopo la battuta ognuno va al suo posto di ruolo: u (sinistra, centro, destra)
func corsia(g: Gi) -> int:  # 0 sinistra, 1 centro, 2 destra
	if g.ruolo == "C": return 1
	return 0 if g.ruolo == "S" else 2
func base(g: Gi, attacca: bool) -> Vector2:
	var c := corsia(g)
	if prima_linea(g): return Vector2([1.3, 4.3, 7.9][c], 3.3 if c != 1 else 2.4) if attacca else Vector2([1.9, 4.5, 7.1][c], .75)
	if attacca: return Vector2([2.2, 4.5, 7.2][c], 5.6)
	return Vector2([1.6, 4.5, 7.4][c], [6.3, 7.4, 6.3][c])

# ------------------------------------------------------------------ palla
func pos(q := -1.0) -> Vector3: var d := (t if q < 0 else q) - bt; return b0 + bv * d + ba * (.5 * d * d)
func _lancia(p0: Vector3, p1: Vector3, T: float, k: String, lat := 0.0, giu := 0.0) -> void:
	b0 = p0; bt = t; ba = Vector3(lat, 0, -GR - giu); bv = (p1 - p0) / T - ba * (.5 * T); tipo = k; volo = true; _calcola()
## tempo di volo perché la palla passi alta z sulla rete
static func t_sopra(p0: Vector3, p1: Vector3, z: float, g := GR) -> float:
	var f := (9.0 - p0.y) / (p1.y - p0.y); var m := z - lerpf(p0.z, p1.z, f)
	return sqrt(maxf(0.0, 2 * m / (g * f * (1 - f))))
## tempo di volo di un tiro che sale fino ad H
static func t_alto(z0: float, z1: float, H: float) -> float: H = maxf(H, maxf(z0, z1) + .05); return sqrt(2 * (H - z0) / GR) + sqrt(2 * (H - z1) / GR)
## quando la palla, scendendo, è alta z (-1 = mai)
func scende_a(z: float) -> float:
	var g := -ba.z; var d := bv.z * bv.z + 2 * g * (b0.z - z)
	return -1.0 if d < 0 else bt + (bv.z + sqrt(d)) / g
func _calcola() -> void:
	t_terra = scende_a(R_PALLA); var q := pos(t_terra); terra = Vector2(q.x, q.y); t_rete = -1.0
	if (b0.y - 9) * (q.y - 9) < 0 and absf(bv.y) > .01: t_rete = bt + (9 - b0.y) / bv.y
	for s in 2: for g: Gi in sq[s]: g.px = g.x; g.py = g.y
func _n(s: float) -> float: return rng.randfn(0.0, s)

# ------------------------------------------------------------------ regole
func avv(s: int) -> int: return 1 - s
## un tocco regolare? Dice "" o il fallo
func tocca(g: Gi, muro := false) -> String:
	if muro: ultimo = g; dopo_muro = true; lato_t = g.t; n_tocchi = 0; return "" if prima_linea(g) else "Muro di seconda linea"
	if lato_t != g.t: lato_t = g.t; n_tocchi = 0
	n_tocchi += 1; toc_scambio += 1
	var f := ""
	if g == ultimo and not dopo_muro: f = "Doppio tocco"
	elif n_tocchi > 3: f = "Quattro tocchi"
	ultimo = g; dopo_muro = false; return f
## chi è in seconda linea non attacca sopra il nastro da dentro i tre metri (stacco = metri dalla rete da dove è saltato)
func attacco_ok(g: Gi, z: float, stacco: float) -> bool: return prima_linea(g) or z < RETE or stacco >= 3.0
func finito(a: int, b: int) -> bool: return (maxi(a, b) >= PUNTI and absi(a - b) >= 2) or maxi(a, b) >= TETTO
func punto(s: int, perche: String, k: String) -> void:
	if fase != "gioco" and fase != "servizio": return
	punti[s] += 1; conto[k] += 1; stat[s][k] = stat[s].get(k, 0) + 1; conto.tocchi += toc_scambio; conto.scambi += 1; conto.lungo = maxi(conto.lungo, toc_scambio)
	detto = {x = perche, t = t, chi = s}; suoni.append(["fischio", 1.0]); suoni.append(["punto", float(s == 0)])
	if facile: pass
	elif s != batte: batte = s; off[s] = (off[s] + 1) % 6  # cambio palla: si gira in senso orario
	fase = "punto"; tf = t; prossimo = {}; attivo = null; momento = ""; carica = -1.0; lento = 0.0
	for g: Gi in sq[s]: _anima(g, "esulta", 1.5)
	for g: Gi in sq[1 - s]: if g.anim != "tuffo": _anima(g, "giu", 1.4)
func _fallo(s: int, x: String) -> void: punto(1 - s, x, "errore")

# ------------------------------------------------------------------ inizio dello scambio
func _prepara(subito := false) -> void:
	fase = "servizio"; tf = t; volo = false; ultimo = null; dopo_muro = false; lato_t = -1; n_tocchi = 0; toc_scambio = 0; prossimo = {}; qual = 2; scelta = ""; prem = -9; prem2 = -9; carica = -1; lob = false; esito = {}
	for s in 2:
		var S := schiera(s)
		for p in S:
			var g := in_posto(s, p); var q := mondo(s, S[p].x, S[p].y); g.tx = q.x; g.ty = q.y; g.fretta = .8; _anima(g, "attesa", 1)
			if subito: g.x = q.x; g.y = q.y; g.a = PI / 2 if s else -PI / 2
	battitore = in_posto(batte, 1); attivo = battitore if umano and batte == 0 else null; momento = "servizio" if attivo else ""
func _anima(g: Gi, k: String, d: float) -> void: g.anim = k; g.at = t; g.ad = d

func batti(f: float, dir: float) -> void:
	if fase != "servizio": return
	var g := battitore; var s: int = batte; var salto := f > 1.0; var L: Dictionary = liv[s]
	var z := 2.95 if salto else 2.25; var v := 0.0; var marg := 0.0; var lat := 0.0
	if umano and s == 0:  # barra: 0,7–0,9 profonda e sicura, sotto corta, oltre 1 in salto (1,15–1,35 quella buona)
		var e := absf(f - 1.25) if salto else absf(f - .8)
		v = (7.4 + _n(.35 + e * 3.0)) if salto else lerpf(3.0, 8.3, clampf(f / .88, 0, 1)) + maxf(0, f - .9) * 9 + _n(.3)
		marg = (.28 - e * 1.5 + _n(.10)) if salto else (.55 if f > .45 else .55 - (.45 - f) * 3) + _n(.10)
	else:
		salto = rng.randf() < L.bat * .6; z = 2.95 if salto else 2.25; v = 7.0 + _n(.9); marg = (.30 if salto else .5) + _n(.14)
		if rng.randf() < L.err * (1.3 if salto else .7):
			if rng.randf() < .5: marg = -.3
			else: v = 9.7
		dir = rng.randf_range(-1, 1)
	var p0 := Vector3(g.x, g.y - .4 if s == 0 else g.y + .4, z); var u := clampf(4.5 - (dir if s == 0 else dir) * 3.1, .9, 8.1) + _n(.35)
	var q := mondo(1 - s, u, v); var p1 := Vector3(q.x, q.y, R_PALLA); var giu := 5.5 if salto else 0.0; lat = _n(.5) if salto else rng.randf_range(-1.6, 1.6)
	fase = "gioco"; tf = t; tocca(g); _anima(g, "servizio_salto" if salto else "servizio", .6)
	if salto: g.salto = t - .3; g.sh = .6
	_lancia(p0, p1, maxf(t_sopra(p0, p1, RETE + R_PALLA + marg, GR + giu), .72 if salto else 1.15), "servizio", lat, giu)
	suoni.append(["palla", .9 if salto else .6]); _dopo_lancio()

# ------------------------------------------------------------------ dopo ogni tocco: chi va sulla palla
func _dopo_lancio() -> void:
	prossimo = {}; prem = -9.0; prem2 = -9.0; lob = false
	var s := 1 if terra.y < 9 else 0  # da che parte cade
	var suo: bool = ultimo != null and ultimo.t == s and tipo != "muro"
	if tipo == "attacco" or tipo == "pallonetto" or tipo == "servizio" or tipo == "appoggio":
		if t_rete >= 0: _ricevi(s)
		return
	if tipo == "rete" or tipo == "muro": _ricevi(s); return
	if suo and n_tocchi == 1: _per_alzata(s)
	elif suo and n_tocchi == 2: _per_attacco(s)
	else: _ricevi(s)
func _tempo(g: Gi, p: Vector2, rea: float) -> float: return rea + maxf(0, g.fermo - t) + maxf(0, g.p().distance_to(p) - .35) / float(liv[g.t].vel)
func _ricevi(s: int) -> void:
	var z := .85 if pos(t).z > 1.1 or bv.z > 2 else .35; var tc := scende_a(z)
	if tc < t + .05: tc = lerpf(t, t_terra, .8)
	var p := pos(tc); var q := Vector2(p.x, p.y); var b: Gi = null; var bd := INF
	if (q.y - 9) * (1 if s == 0 else -1) < .15: q.y = 9.15 if s == 0 else 8.85
	for g: Gi in sq[s]:
		if g == ultimo and not dopo_muro: continue
		if n_tocchi >= 3 and lato_t == s: break
		var d := _tempo(g, q, 0) + (.28 if g.n == 0 and tc - t > .8 else 0.0) + (.12 if prima_linea(g) and uv(s, q.x, q.y).y > 4 else 0.0)
		if d < bd: bd = d; b = g
	if b == null: return
	prossimo = {g = b, tc = tc, p = Vector3(q.x, q.y, p.z), cosa = "bagher", volo = tc - t}
	prossimo.fuori = not dentro(terra) and tipo != "muro" and not (ultimo and ultimo.t == s) and terra.distance_to(Vector2(clampf(terra.x, 0, 9), clampf(terra.y, 0, 18))) > lerpf(.9, .25, float(liv[s].dif))  # si vede che esce: non la tocca
	_dai(b, "ricevi")
	for g: Gi in sq[s]:
		if g == b: continue
		var w := base(g, false) if tipo != "servizio" else uv(s, g.x, g.y); var k := .22 if g.n != 0 else 0.0; var c := uv(s, q.x, q.y); w = w.lerp(c, k)  # si avvicinano a coprire, non rubano
		if g.n == 0: w = Vector2(6.0, 1.3)
		_va(g, w, .8)
	for g: Gi in sq[1 - s]: _va(g, base(g, false), .9)
func _per_alzata(s: int) -> void:
	var p: Gi = palleggiatore(s); var b: Gi = null; var bd := INF; var alto := b0.z < pos((bt + t_terra) / 2).z and scende_a(2.05) > t + .25
	var tc := scende_a(2.05 if alto else .95); if tc < t + .1: tc = lerpf(t, t_terra, .75)
	var c := pos(tc); var q := Vector2(c.x, c.y)
	for g: Gi in sq[s]:
		if g == ultimo: continue
		var d := _tempo(g, q, .05) - (.55 if g == p else 0.0) + (.2 if g.ruolo == "C" else 0.0)
		if d < bd: bd = d; b = g
	prossimo = {g = b, tc = tc, p = c, cosa = "alzata", volo = tc - t, alto = alto}
	if b != p: qual = mini(qual, 1)
	if not alto: qual = 0
	scelta = ""; ult_dir = Vector2.ZERO; _dai(b, "alza")
	for g: Gi in sq[s]: if g != b: _va(g, base(g, true), .9)
	for g: Gi in sq[1 - s]: _va(g, base(g, false), .9)
func _per_attacco(s: int) -> void:
	var g: Gi = prossimo.get("att", null); var za := 2.95
	if g == null or g == ultimo:
		g = null; var bd := INF; var c := pos(scende_a(1.9) if scende_a(1.9) > t else t_terra)
		for o: Gi in sq[s]: if o != ultimo and _tempo(o, Vector2(c.x, c.y), .05) < bd: bd = _tempo(o, Vector2(c.x, c.y), .05); g = o
	var tc := scende_a(za); var q := pos(tc) if tc > t + .2 else Vector3.ZERO
	var v := uv(s, q.x, q.y).y; var bene: bool = tc > t + .3 and v > .15 and v < 4.6 and (prima_linea(g) or v > 2.4) and _tempo(g, Vector2(q.x, q.y), .1) < tc - t + .25
	if not bene:  # palla difficile: di là come viene
		tc = scende_a(1.9); var su := tc > t + .2
		if not su: tc = maxf(scende_a(.8), lerpf(t, t_terra, .7))
		q = pos(tc); prossimo = {g = g, tc = tc, p = q, cosa = "appoggio", volo = tc - t, alto = su}
	else: prossimo = {g = g, tc = tc, p = q, cosa = "attacco", volo = tc - t}
	_dai(g, "attacca" if bene else "ricevi")
	var c := uv(s, q.x, q.y)
	for o: Gi in sq[s]: if o != g: _va(o, base(o, not prima_linea(o)).lerp(c + Vector2(0, 2.4), .38), .9)  # copertura
	# muro e difesa dall'altra parte
	var d := 1 - s; var uu := 9.0 - c.x; var front: Array = sq[d].filter(func(o: Gi) -> bool: return prima_linea(o)); front.sort_custom(func(a: Gi, b: Gi) -> bool: return absf(uv(d, a.x, a.y).x - uu) < absf(uv(d, b.x, b.y).x - uu))
	for i in 3:
		var o: Gi = front[i]
		if i < 2 and bene: _va(o, Vector2(clampf(uu + (0.0 if i == 0 else .85 * signf(uv(d, o.x, o.y).x - uu)), .5, 8.5), .45), 1.0)
		else: _va(o, Vector2(clampf(uv(d, o.x, o.y).x, 1.2, 7.8), 3.0), .9)
	for o: Gi in sq[d]: if not prima_linea(o): _va(o, base(o, false).lerp(Vector2(uu, 6.6), .15), .9)
	prossimo.muro = front.slice(0, 2) if bene else []
	if bene and d == 0 and umano: attivo = front[0]; momento = "mura"; prem = -9.0
	elif bene: prossimo.salta_m = [tc - .22 + _n(.10), tc - .18 + _n(.13)]
	if bene and d == 0 and umano: prossimo.salta_m = [INF, tc - .18 + _n(.13)]
func _va(g: Gi, w: Vector2, f: float) -> void: var q := mondo(g.t, w.x, w.y); g.tx = q.x; g.ty = q.y; g.fretta = f
## la palla è di g: se gioca la nostra squadra si passa a comandare lui (sempre a palla appena partita)
func _dai(g: Gi, m: String) -> void:
	if g.t == 0 and umano: attivo = g; momento = m; lento = .4 if m == "alza" else 0.0
	elif umano and m != "attacca": attivo = _centro_muro(); momento = "copri"
	if g.t == 1 or not umano: prossimo.rea = float(liv[g.t].rea) * rng.randf_range(.7, 1.3) + (.10 if tipo == "attacco" else 0.0)
func _centro_muro() -> Gi:
	for g: Gi in sq[0]: if prima_linea(g) and corsia(g) == 1: return g
	return in_posto(0, 3)
## pulsante piccolo: la prende il compagno più vicino
func cambia() -> void:
	if not umano or momento != "ricevi" or prossimo.is_empty() or prossimo.tc - t < .25: return
	var b: Gi = null; var bd := INF; var q := Vector2(prossimo.p.x, prossimo.p.y)
	for g: Gi in sq[0]: if g != attivo and not (g == ultimo and not dopo_muro) and g.p().distance_to(q) < bd: bd = g.p().distance_to(q); b = g
	if b: attivo.tx = attivo.x; attivo.ty = attivo.y; attivo = b; prossimo.g = b; prem = -9.0

# ------------------------------------------------------------------ comandi
func premi() -> void:
	match momento:
		"servizio": if t - tf > .8: carica = 0.0
		"ricevi": if prem < 0 and prossimo.size() and t > prossimo.tc - .6: prem = t; _anima(attivo, "bagher", .6)
		"attacca":
			if prem < 0:
				if prossimo.size() and t > prossimo.tc - 1.1: prem = t; attivo.salto = t; attivo.sh = .72; _anima(attivo, "schiaccia", .75)
			elif prem2 < 0: prem2 = t
		"mura": if prem < 0: prem = t; attivo.salto = t; attivo.sh = .6; _anima(attivo, "muro", .75)
func lascia(durata := 1.0) -> void:
	if momento == "servizio" and carica >= 0: var f := carica; carica = -1.0; batti(f, joy.x)
	elif momento == "attacca" and prem2 > 0 and durata < .07: lob = true
func pallonetto() -> void:
	if momento != "attacca": return
	if prem < 0: premi()
	elif prem2 < 0: lob = true; prem2 = t
func _dillo(x: String) -> void: esito = {x = x, t = t}

# ------------------------------------------------------------------ un passo
func passo(dt: float) -> void:
	if lento > 0: lento -= dt; dt *= .3
	t += dt
	match fase:
		"servizio":
			if carica >= 0:
				carica = minf(carica + dt * .95, 1.6)
				if carica >= 1.6: lascia()
			elif t - tf > (8.0 if momento == "servizio" else 1.0 + (.4 if battitore.p().distance_to(Vector2(battitore.tx, battitore.ty)) > .3 else 0.0)): batti(.75, 0.0)
		"gioco": _gioco()
		"punto":
			if t - tf > 1.45:
				if not facile and finito(punti[0], punti[1]): fase = "fine"; tf = t
				else: _prepara()
	_muovi(dt)
func _gioco() -> void:
	# nastro, aste, muro
	if t_rete >= 0 and t >= t_rete:
		var q := pos(t_rete); t_rete = -1.0
		if q.x < 0 or q.x > 9: _fallo(ultimo.t, "Fuori dalle aste"); return
		if q.z < RETE + R_PALLA * .6:
			suoni.append(["rete", .6]); var s := ultimo.t
			if tipo == "servizio": _fallo(s, "Battuta in rete"); _cade(q, s); return
			_cade(q, s); tipo = "rete"; _dopo_lancio(); return
		if tipo in ["attacco", "pallonetto"] and _muro(q): return
	if t >= t_terra:
		var q := pos(t_terra); suoni.append(["terra", .7]); volo = false; b0 = q; b0.z = R_PALLA; bv = Vector3.ZERO; ba = Vector3.ZERO; bt = t
		var s := 1 if q.y < 9 else 0; var u := ultimo.t
		if dentro(Vector2(q.x, q.y)) and not (s == u and not dopo_muro):
			if u != s and not sq[s].any(func(g: Gi) -> bool: return Vector2(g.x - g.px, g.y - g.py).length() > .25 or g.p().distance_to(Vector2(q.x, q.y)) < .9): conto.fermi += 1
			if s == u: punto(1 - s, "A terra", "attacco")
			else: punto(u, {servizio = "Ace!", muro = "Muro!", pallonetto = "Pallonetto!"}.get(tipo, "Punto!"), {servizio = "servizio", muro = "muro"}.get(tipo, "attacco"))
		elif s == u and dentro(Vector2(q.x, q.y)): punto(1 - u, "A terra", "servizio" if toc_scambio <= 2 else ("attacco" if n_tocchi <= 1 else "errore"))
		else: punto(1 - u, "Mani fuori" if tipo == "muro" else ("Battuta fuori" if tipo == "servizio" else "Fuori"), "attacco" if tipo == "muro" else ("errore" if tipo != "bagher" else ("servizio" if toc_scambio <= 2 else "attacco")))
		return
	if prossimo.is_empty(): return
	var g: Gi = prossimo.g; var io: bool = umano and g.t == 0; var tc: float = prossimo.tc; var cosa: String = prossimo.cosa
	# muri che saltano
	if prossimo.has("salta_m"):
		for i in 2:
			if t >= prossimo.salta_m[i]: prossimo.salta_m[i] = INF; var m: Gi = prossimo.muro[i]; m.salto = t; m.sh = .55; _anima(m, "muro", .75)
	if cosa == "attacco" and not io and g.salto < bt and t > tc - .36: g.salto = t; g.sh = .72; _anima(g, "schiaccia", .75)
	if cosa == "alzata" and t > tc - .3 and g.anim != "palleggio": _anima(g, "palleggio" if prossimo.alto else "bagher", .6)
	if cosa in ["bagher", "appoggio"] and not io and t > tc - .28 and g.anim != "bagher" and g.anim != "palleggio": _anima(g, "palleggio" if prossimo.get("alto", false) else "bagher", .6)
	if io and momento == "alza":
		if joy.length() > .45: ult_dir = joy
		if ult_dir != Vector2.ZERO: scelta = ("dx" if ult_dir.x > 0 else "sx") if absf(ult_dir.x) > absf(ult_dir.y) else ("ce" if ult_dir.y < 0 else "se")
	if io and cosa == "attacco":
		if prem2 > 0 and (lob or t - prem2 >= .07) and prem > 0 and t > tc - .30: _schiaccia(g, tc); return
		if t > tc + .22: _schiaccia(g, tc)
		return
	if io and cosa in ["bagher", "appoggio"]:
		if t >= tc and (prem > 0 or t > minf(tc + .16, t_terra - .03)): _bagher(g)
		return
	if t >= tc:
		match cosa:
			"bagher", "appoggio": _bagher(g)
			"alzata": _alza(g)
			"attacco": _schiaccia(g, tc)
func _cade(q: Vector3, s: int) -> void:
	var y := 9.0 + (.5 + rng.randf() * .5) * (1 if s == 0 else -1); q.y = 9.0 + .12 * (1 if s == 0 else -1); _lancia(q, Vector3(q.x + _n(.3), y, R_PALLA), t_alto(q.z, R_PALLA, q.z + .05), "rete")

# ------------------------------------------------------------------ i tocchi
func _bagher(g: Gi) -> void:
	var b := pos(); var d := g.p().distance_to(Vector2(b.x, b.y)); var io: bool = umano and g.t == 0; var L: Dictionary = liv[g.t]; var q := 0.0; var tuffo := false
	if prossimo.get("fuori", false) and not (io and prem > 0): prossimo = {}; return  # la lascia andare
	var forte: bool = tipo == "attacco"
	if io:
		var e := absf(prem - (prossimo.tc - .10)) if prem > 0 else .5
		if d > .95: tuffo = true; if d > 1.5 or (prem < 0 and d > 1.2): prossimo = {}; return
		q = d / .8 * .55 + maxf(0, e - .05) / .28 * .75 + (3.0 if forte and rng.randf() > .25 - maxf(0, e - .05) * 1.0 else 0.0) + absf(_n(.16)) + (.7 if tuffo else 0.0)
	else:
		if d > .9:
			tuffo = true; if d > 1.0 + L.dif * (.9 if forte else 1.4): prossimo = {}; return
		if forte and rng.randf() > DIFESA[0] + L.dif * DIFESA[1]: q = 3.0  # schiacciata troppo forte: palla che schizza via
		else: q = d / .9 * .5 + absf(_n(L.ric)) + (.25 if forte else 0.0) + (.6 if tuffo else 0.0)
		if tipo == "servizio" and rng.randf() < (.13 if ba.z < -12 else .04) * (1.4 - L.dif): q = 3.2
	if tuffo: _anima(g, "tuffo", 1.1); g.fermo = t + .85; var w := Vector2(b.x, b.y); g.x = lerpf(g.x, w.x, .55); g.y = lerpf(g.y, w.y, .55)
	elif g.anim != "bagher" and g.anim != "palleggio": _anima(g, "bagher", .5)
	var terzo := lato_t == g.t and n_tocchi >= 2; var f := tocca(g)
	suoni.append(["palla", .35 if not forte else .7])
	if f != "": _fallo(g.t, f); return
	var p0 := Vector3(b.x, b.y, maxf(b.z, .35))
	if io: _dillo("Perfetta!" if q < .55 else ("Buona" if q < 1.15 else "Sporca")); if prossimo.cosa == "appoggio": esito = {}
	if terzo:  # di là in qualunque modo
		var k := mondo(1 - g.t, rng.randf_range(1.5, 7.5), rng.randf_range(5, 7.6)); var p1 := Vector3(k.x + _n(q * .6), k.y + _n(q * .8), R_PALLA)
		_lancia(p0, p1, maxf(t_sopra(p0, p1, RETE + .9 + _n(.35 * q)), 1.0), "appoggio"); _dopo_lancio(); return
	qual = 2 if q < .55 else (1 if q < 1.15 else 0)
	var sg: float = [2.3, 1.05, .35][qual]; var tu := 6.0; var tv := 1.2
	if q > 2.2: sg = 6.5
	var m := mondo(g.t, clampf(tu + _n(sg), -2.5, 11.5), tv + (absf(_n(sg * .8)) if qual < 2 else _n(.25)) - (.9 if qual == 0 and rng.randf() < .2 else 0.0))
	var H := maxf([3.4, 4.3, 4.6][qual] + _n(.25), b.z + 1.0); if q > 2.2: H = b.z + .6
	_lancia(p0, Vector3(m.x, m.y, 1.9), t_alto(p0.z, 1.9, H), "bagher"); _dopo_lancio()
## da che parte alza: sx = posto 4, ce = primo tempo, dx = posto 2, se = seconda linea
func _attaccante(s: int, k: String) -> Gi:
	var c: int = {sx = 0, ce = 1, dx = 2, se = 2}[k]; var b: Gi = null
	for g: Gi in sq[s]:
		if g == ultimo or g.n == 0: continue
		if prima_linea(g) == (k != "se") and corsia(g) == c: return g
		if k == "se" and not prima_linea(g) and g.ruolo != "C": b = g
		if k == "dx" and not prima_linea(g) and g.ruolo == "O": b = g
	return b
func _alza(g: Gi) -> void:
	var b := pos(); var d := g.p().distance_to(Vector2(b.x, b.y)); var io: bool = umano and g.t == 0; var L: Dictionary = liv[g.t]; var alto: bool = prossimo.alto
	if d > (1.1 if alto else 1.5): prossimo = {}; return
	var k := scelta if io else ""
	if k == "" and io: k = "sx"
	elif k == "": k = ["sx", "sx", "ce", "ce", "dx", "se"][rng.randi() % 6]
	if qual == 1 and k == "ce" and not io: k = "sx"
	if qual == 0: k = "sx" if (k != "dx" if io else uv(g.t, b.x, b.y).x < 6.5) else "dx"
	var a := _attaccante(g.t, k)
	if a == null or a == g: k = "sx"; a = _attaccante(g.t, k)
	if a == null or a == g: for o: Gi in sq[g.t]: if o != g and prima_linea(o) and (a == null or a == g): a = o
	var f := tocca(g); suoni.append(["palla", .25])
	if f != "": _fallo(g.t, f); return
	var dietro := not prima_linea(a); var e: float = .18 + (2 - qual) * .2 + (.1 if io else L.ric * .2)
	var w := Vector2({sx = .9, ce = 4.5, dx = 8.1, se = 6.2}[k], 3.1 if dietro else .75); w += Vector2(_n(e), maxf(_n(e * .6), -.3)); w.x = clampf(w.x, .3, 8.7)
	var m := mondo(g.t, w.x, w.y); var H: float = {sx = 5.0, ce = 3.75, dx = 4.8, se = 4.6}[k] + (.9 if qual == 0 else 0.0); var p0 := Vector3(b.x, b.y, maxf(b.z, .5))
	prossimo = {att = a}; var at := a; _lancia(p0, Vector3(m.x, m.y, 2.95), t_alto(p0.z, 2.95, maxf(H, 3.4)), "alzata"); scelta = k
	prossimo = {}; lento = 0.0; prossimo.att = at; var pr := prossimo; _per_attacco_con(g.t, pr)
func _per_attacco_con(s: int, pr: Dictionary) -> void: prossimo = pr; prem = -9.0; prem2 = -9.0; lob = false; _per_attacco(s)
func _schiaccia(g: Gi, tc: float) -> void:
	var b := pos(); var io: bool = umano and g.t == 0; var L: Dictionary = liv[g.t]; var s := g.t; var d := g.p().distance_to(Vector2(b.x, b.y)); var forza := .5; var dir := 0.0; var pal := false; var sbaglia := 0.0
	if d > 1.5: prossimo = {}; return
	if io:
		if prem < 0 or prem2 < 0: prossimo.cosa = "appoggio"; prossimo.alto = true; prem = t - .1; _bagher(g); return  # non ha colpito: palla facile di là
		var e1 := absf(prem - (tc - .36)); var e2 := absf(prem2 - tc + .05); forza = clampf(.88 - maxf(0, e1 - .06) * 1.2 - maxf(0, e2 - .04) * 3.0, .1, 1.0); dir = joy.x if absf(joy.x) > .35 else 0.0; pal = lob; sbaglia = clampf((.72 - forza) * .5, 0, .35) + .10
		_dillo("Pallonetto" if pal else ("Bomba!" if forza > .85 else ("Bella" if forza > .6 else "Fuori tempo")))
	else:
		forza = clampf(L.att + _n(.16) - d * .2, .15, 1.0); pal = rng.randf() < .13; dir = [-1.0, 0.0, 1.0][rng.randi() % 3]; sbaglia = L.err
	var stacco := uv(s, g.x, g.y).y; var z := maxf(b.z, 2.5); var f := tocca(g)
	if f == "" and not attacco_ok(g, z, maxf(stacco, 3.1 if uv(s, b.x, b.y).y > 2.2 else 0.0)): f = "Attacco di seconda linea"
	if f != "": _fallo(s, f); return
	# direzione sullo schermo: sinistra, centro, destra del campo di là
	var x := 4.5 + dir * 3.5 + _n(.4); var v := 2.3 + absf(_n(.5)) if pal else lerpf(4.6, 8.2, rng.randf()) + _n(.3); var marg := .16 + absf(_n(.14))
	if io and dir == 0.0: sbaglia += .02
	if rng.randf() < sbaglia:
		if rng.randf() < .45: marg = -.35
		elif rng.randf() < .5: v = 9.6
		else: x = -.6 if x < 4.5 else 9.6
	var y := 9.0 + v * (1 if s == 1 else -1); var p0 := Vector3(b.x, b.y, z); var p1 := Vector3(x, y, R_PALLA); var T: float
	if pal: T = maxf(t_sopra(p0, p1, 3.35), .7)
	else: T = maxf(t_sopra(p0, p1, RETE + R_PALLA + marg, GR + 4), p0.distance_to(p1) / lerpf(10.0, 22.0, forza))
	var mu: Array = prossimo.get("muro", []); suoni.append(["palla", .3 if pal else .55 + forza * .45]); if not pal and forza > .5: suoni.append(["botta", forza])
	_lancia(p0, p1, T, "pallonetto" if pal else "attacco", 0.0, 0.0 if pal else 4.0); _dopo_lancio(); prossimo.mura = mu; prossimo.forza = forza
func _muro(q: Vector3) -> bool:
	for m: Gi in prossimo.get("mura", []):
		var u := (t - m.salto) / m.dur(); if u < 0 or u > 1: continue
		var io: bool = umano and m.t == 0 and m == attivo or (umano and m.t == 0 and m.anim == "muro" and prem > 0); var mani: float = 2.35 + 4 * m.sh * u * (1 - u) + .1
		if absf(m.x - q.x) > .62 or absf(m.y - 9) > 1.1 or mani < q.z - .15: continue
		var L: Dictionary = liv[m.t]; var c: float = (.40 if io else .18 + L.mur * .6) * (.35 if tipo == "pallonetto" else 1.0) * (1.0 - .25 * float(prossimo.get("forza", .5)))
		if rng.randf() > c: continue
		var f := tocca(m, true); suoni.append(["palla", .8])
		if f != "": _fallo(m.t, f); return true
		if absf(m.vx) > 3.6 and rng.randf() < .5: _fallo(m.t, "Invasione a rete"); return true
		var r := rng.randf(); var bene: float = .50 if io else .32 + L.mur * .4; var la := 1.0 if m.t == 0 else -1.0  # la = verso il campo di chi mura
		if r < bene: _lancia(Vector3(q.x, 9 - la * .15, q.z), Vector3(q.x + _n(.8), 9 - la * (1.4 + rng.randf() * 1.6), R_PALLA), .42 + rng.randf() * .2, "muro")
		elif r < bene + .36: _lancia(Vector3(q.x, 9 + la * .15, q.z), Vector3(clampf(q.x + _n(1.6), .5, 8.5), 9 + la * (3.5 + rng.randf() * 3.5), R_PALLA), t_alto(q.z, R_PALLA, q.z + .9 + rng.randf() * .8), "muro")
		else: _lancia(Vector3(q.x, 9 + la * .15, q.z), Vector3(-1.6 if q.x < 4.5 else 10.6, 9 + la * (2 + rng.randf() * 4), R_PALLA), .9, "muro")
		_dopo_lancio(); return true
	return false

# ------------------------------------------------------------------ movimento
func _muovi(dt: float) -> void:
	for s in 2:
		var V: float = liv[s].vel
		for g: Gi in sq[s]:
			var w := Vector2(g.tx, g.ty) - g.p(); var v := V * g.fretta; var su := t - g.salto < g.dur(); var voglio := Vector2.ZERO
			if prossimo.get("g") == g and fase == "gioco": _verso_palla(g); w = Vector2(g.tx, g.ty) - g.p(); v = V * g.fretta
			if g == attivo and umano and momento in ["ricevi", "mura", "copri"] and joy.length() > .2 and not (momento == "ricevi" and prossimo.get("cosa", "") == "attacco"): voglio = joy.limit_length(1) * (V + .5) * Vector2(1, 1.0 if momento == "ricevi" else .25)
			elif w.length() > .06: voglio = w.normalized() * minf(v, w.length() * 7)
			if g == attivo and momento == "servizio": voglio.x = 0.0
			if su: voglio = Vector2(g.vx, g.vy) * .97
			if t < g.fermo: voglio = Vector2.ZERO
			var c := Vector2(g.vx, g.vy).move_toward(voglio, 26 * dt); g.vx = c.x; g.vy = c.y; g.x += c.x * dt; g.y += c.y * dt
			g.y = maxf(g.y, 9.28) if s == 0 else minf(g.y, 8.72); g.x = clampf(g.x, -2.6, 11.6); g.y = clampf(g.y, -2.8, 20.8)
			var u := (t - g.salto) / g.dur(); g.z = 4 * g.sh * u * (1 - u) if u > 0 and u < 1 else 0.0
			if t - g.at > g.ad and g.anim != "attesa": _anima(g, "attesa", 1)
			var b := pos(); var ang := (-PI / 2) if s == 0 else (PI / 2)
			if c.length() > 2.2 and g.anim == "attesa": ang = c.angle()
			elif volo and g.anim in ["bagher", "attesa"] and Vector2(b.x - g.x, b.y - g.y).length() > 1: ang = Vector2(b.x - g.x, b.y - g.y).angle()
			g.a = lerp_angle(g.a, ang, 1 - exp(-12 * dt))
	# i compagni non si stanno addosso
	for s in 2: for i in 6: for j in range(i + 1, 6):
		var A: Gi = sq[s][i]; var B: Gi = sq[s][j]; var d := B.p() - A.p(); var l := d.length()
		if l >= .7 or l < .001: continue
		d *= (.7 - l) / l * .5
		if prossimo.get("g") != A: A.x -= d.x; A.y -= d.y
		if prossimo.get("g") != B: B.x += d.x; B.y += d.y
func _verso_palla(g: Gi) -> void:
	var io: bool = umano and g.t == 0; var P: Dictionary = prossimo; var s := g.t; g.fretta = 1.0
	if P.get("fuori", false) and not io: g.fretta = .4
	if P.cosa == "attacco":  # rincorsa: aspetta fuori dai tre metri e parte per arrivare in tempo
		var c := uv(s, P.p.x, P.p.y); var via := 1.05; var tv := c.y + .35
		if t < P.tc - via: var q := mondo(s, clampf(c.x + (-.9 if c.x < 3 else (.9 if c.x > 6 else 0.0)), -.6, 9.6), maxf(3.6, c.y + 2.6)); g.tx = q.x; g.ty = q.y
		else: var q := mondo(s, c.x, tv); g.tx = q.x; g.ty = q.y
		return
	if t - bt < (float(P.get("rea", 0.0)) if not io else (.26 if P.volo < 1.15 else 0.0)): g.tx = g.x; g.ty = g.y; return
	if io and P.cosa == "bagher": g.fretta = 1.0 if P.volo < 1.15 else .62; if P.get("fuori", false): g.fretta = 0.0
	g.tx = P.p.x; g.ty = P.p.y + (.25 if s == 0 else -.25)

# ------------------------------------------------------------------ giocatore finto per le prove: sbaglia un po' il tempismo
var _f := {}
func finto(sg := .10) -> void:
	joy = Vector2.ZERO
	match momento:
		"servizio":
			if carica < 0 and t - tf > 1.2: _f.forza = .8 + _n(.09); joy.x = rng.randf_range(-1, 1); premi()
			elif carica >= _f.get("forza", .8): joy.x = rng.randf_range(-1, 1); lascia()
		"ricevi":
			if prossimo.is_empty(): return
			if _f.get("bt") != bt: _f = {bt = bt, k = prossimo.tc - .10 + _n(sg), rea = t + .25}
			var d := Vector2(prossimo.p.x, prossimo.p.y) - attivo.p(); if t > _f.rea and d.length() > .3 and not prossimo.get("fuori", false): joy = d.limit_length(1)
			if t > _f.k and prem < 0 and not prossimo.get("fuori", false): premi()
		"alza":
			if _f.get("bt") != bt: _f = {bt = bt, d = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN, Vector2.LEFT][rng.randi() % 5]}
			joy = _f.d
		"attacca":
			if prossimo.is_empty(): return
			if _f.get("bt") != bt: _f = {bt = bt, k = prossimo.tc - .36 + _n(sg), k2 = prossimo.tc - .05 + _n(sg), d = [-1, 0, 1][rng.randi() % 3]}
			joy.x = _f.d
			if prem < 0 and t > _f.k: premi()
			elif prem > 0 and prem2 < 0 and t > _f.k2: premi()
		"mura":
			if prossimo.is_empty() or not prossimo.has("p"): return
			if _f.get("bt") != bt: _f = {bt = bt, k = prossimo.tc - .2 + _n(sg * 1.3)}
			var d: float = prossimo.p.x - attivo.x; if absf(d) > .25 and prem < 0: joy.x = clampf(d * 2, -1, 1)
			if prem < 0 and t > _f.k: premi()
