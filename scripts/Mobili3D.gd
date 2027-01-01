extends RefCounted
## 0.14.2: i mobili di negozi e bar con modelli veri al posto della scatola col disegno sopra. Una funzione per tipo (_<tipo>), che riempie la
## misura del mobile (x, y, w, h in px) e non la cambia: collisioni, posti e servizi restano quelli di gf_interni e g4_negozi.
## prepara() gira in un thread (Citta3D._mobili_agg, durante la dissolvenza) e riempie a (colori), v (vetro) e merce (MultiMesh: tipo ->
## posizioni e colori); metti() crea i nodi sul thread principale. Le altezze sono per i personaggi del 3D, che sono grandi 1,8 volte.
## Ogni mobile si costruisce in coordinate sue: u lungo il lato lungo, w da dietro (0) a davanti (D), y in su, in metri.
## I prodotti sono inventati: tinte e forme semplici, niente marche. Un tipo nuovo: una funzione _tipo e il nome in TIPI.

const TIPI := {bancone = 1.75, bottiglie = 2.6, sgabello = 1.2, tavolo = 1.3, sedia = 1.6, frigoGelati = 1.5, slot = 2.6, balilla = 1.4, scaffale = 2.5, gondola = 1.95, frigo = 2.5, cassa = 1.6,
	vetrinaBanco = 1.75, stender = 2.1, manichino = 2.9, camerino = 2.7, tavoloScarpe = 1.1, pouf = .7, specchio = 2.6, poltrona = 1.0, lavatesta = 1.3, croce = 2.6, espositore = 2.2, vasoFiori = 1.6, pianta = 1.9,
	tavolino = .95, scrivania = 1.3, cucina = 1.6, lavello = 1.5, scatole = 1.6, wc = .8, macchinacaffe = 2.0, divano = .9}
## interni scritti a mano (g4_negozi) che usano gli stessi mobili; il resto (studio, ospedale, commissariato, Hangar) non si tocca
const SPECIALI := ["cardinale", "gelateria", "centrale", "pizzeria"]
const NOMI := {banco = "bancone", bottiglie = "bottiglie", macchinacaffe = "macchinacaffe", vetrinaGelati = "frigoGelati", tavolo = "tavolo"}

static func speciale(I: Dictionary) -> bool: return not I.get("gen") and I.get("kind", "") in SPECIALI
## il modello di un mobile di quell'interno ("" = resta la scatola)
static func tipo(I: Dictionary, k: String) -> String:
	if I.get("gen"): return k if TIPI.has(k) else ""
	return NOMI.get(k, "") if speciale(I) else ""
static func elenco(I: Dictionary) -> Array:
	if I.get("gen"): return I.items.filter(func(o) -> bool: return TIPI.has(o.k))
	var out: Array = []
	if not speciale(I): return out
	for o in I.solids:
		var k := tipo(I, o.get("k", "")); var r: Array = o.r
		if k != "": out.append({k = k, x = float(r[0]), y = float(r[1]), w = float(r[2]), h = float(r[3]), seed = int(r[0] * 31 + r[1] * 17) + 5, tondo = not o.get("sq"), tazze = k == "tavolo", spina = true})
	for c in I.chairs:
		var b := Vector2.INF; var q := Vector2(c[0], c[1])
		for t in out: if t.k == "tavolo": var m := Vector2(t.x + t.w / 2, t.y + t.h / 2); if m.distance_to(q) < b.distance_to(q): b = m
		out.append({k = "sedia", x = q.x - 3.6, y = q.y - 3.6, w = 7.2, h = 7.2, a = (b - q).angle() if b != Vector2.INF else 0.0, seed = 1})
	return out

var C: Node3D; var G: Node; var I: Dictionary
var a: Object; var v: Object
var ms := 0.0; var monta := 0.0  # tempi, per la prova
var merce := {}            # tipo -> PackedFloat32Array (12 della trasformazione + 4 del colore)
var R: RefCounted
func rn() -> float: return R.n()
var o0 := Vector3.ZERO; var U := Vector3.RIGHT; var W := Vector3.BACK; var L := 1.0; var D := 1.0
var it: Dictionary

static func prepara(c: Node3D, g: Node, i: Dictionary) -> RefCounted:
	var t0 := Time.get_ticks_usec(); var m: RefCounted = new(); m.C = c; m.G = g; m.I = i; m.a = c.Arr.new(); m.v = c.Arr.new()
	var E := elenco(i); var frutta := false
	for o in E:
		m.it = o; m.R = g.Rnd.new(int(o.get("seed", 3)))
		if o.k == "scaffale" and E.any(func(q) -> bool: return (q.k == "camerino" or q.k == "frigo" and q.w > 30) and Rect2(q.x, q.y, q.w, q.h).intersection(Rect2(o.x, o.y, o.w, o.h)).get_area() > o.w * o.h * .4): continue  # camerino e banco frigo stanno al suo posto
		if o.k == "scaffale" and i.get("kind") == "market" and o.get("merce") == "alimentari" and not frutta and o.h > o.w: frutta = true; m.verso(m.fronte()[0]); m.ceste(""); continue
		m.verso(m.fronte()[0]); m.call("_" + o.k)
	for k in m.merce: campione_a(c, k)
	m.ms = (Time.get_ticks_usec() - t0) / 1000.0; return m

## nodi dell'interno: una mesh per i mobili, una per i vetri, una MultiMesh per tipo di merce (senza ombra: costa e non si vede)
func metti(n: Node3D) -> void:
	C._mesh(n, a.arrays(), C.M.colore); C._mesh(n, v.arrays(), C.M.vetro, false)
	for k in merce:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = campione(C, k); var b: PackedFloat32Array = merce[k]; mm.instance_count = b.size() / 16; mm.buffer = b
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = C.M.colore; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(mi)
## [triangoli, chiamate] della stanza, per la prova
func conto() -> Array:
	var t: int = (a.V.size() + v.V.size()) / 3; var c := 1 + int(v.V.size() > 0) + merce.size()
	for k in merce: t += merce[k].size() / 16 * (campione(C, k).surface_get_array_len(0) / 3)
	return [t, c]

# ------------------------------------------------------------------ orientamento
func _libero(x: float, y: float) -> bool:
	if x < 9 or y < 9 or x > I.w - 9 or y > I.h - 9: return false
	if I.has("polyF") and not G._in_d(I, x, y, 9.0): return false
	for s in I.solids: var r: Array = s.r; if x > r[0] and x < r[0] + r[2] and y > r[1] and y < r[1] + r[3]: return false
	for r in I.walls: if x > r[0] and x < r[0] + r[2] and y > r[1] and y < r[1] + r[3]: return false
	return true
## [verso davanti, libero da tutti e due i lati]. Banchi: dietro sta chi serve; gli altri: davanti è dove si cammina
func fronte() -> Array:
	var c := Vector2(it.x + it.w / 2, it.y + it.h / 2); var n := Vector2.RIGHT if it.h > it.w else Vector2.DOWN; var d: float = minf(it.w, it.h) / 2 + 8; var t := Vector2(n.y, n.x)
	if it.k in ["bancone", "vetrinaBanco", "cassa", "macchinacaffe", "scrivania", "frigoGelati"]:
		var b = null
		for p in I.npcs:
			if p.get("seated") or p.get("route") or p.get("path") or p.get("name"): continue
			var q := Vector2(p.x, p.y)
			if (b == null or q.distance_to(c) < b.distance_to(c)) and q.distance_to(c) < 70: b = q
		if b != null and absf((b - c).dot(n)) > 2: return [n * (-signf((b - c).dot(n))), false]
	var s := [0, 0]
	for i in 2:
		for f in [-.35, 0.0, .35]: var q: Vector2 = c + n * d * (1 if i == 0 else -1) + t * f * maxf(it.w, it.h); s[i] += int(_libero(q.x, q.y))
	var due: bool = s[0] > 1 and s[1] > 1; var F = I.get("front")
	if not due and F and c.x > F.x0 - 8 and c.x < F.x1 + 8 and c.y > F.y0 - 8 and c.y < F.y1 + 8:  # contro un muro del locale: guarda il centro, anche con la cassa davanti
		return [n if (Vector2(F.x0 + F.x1, F.y0 + F.y1) / 2 - c).dot(n) >= 0 else -n, false]
	return [n if s[0] >= s[1] else -n, due]
func verso(n: Vector2) -> void:
	W = Vector3(n.x, 0, n.y); U = Vector3(n.y, 0, -n.x)
	if U.x < -.5 or U.z < -.5: U = -U
	var lat := absf(n.x) > .5; L = (it.h if lat else it.w) / 10.0; D = (it.w if lat else it.h) / 10.0
	o0 = Vector3((it.x + it.w / 2) / 10.0, C.Y_INT, (it.y + it.h / 2) / 10.0) - W * D / 2
## rivolto a chi guarda (giù nello schermo), qualunque sia il lato lungo
func verso_giu() -> void: verso(Vector2.DOWN)

# ------------------------------------------------------------------ pezzi
func P(u: float, w: float, y: float) -> Vector3: return o0 + U * u + W * w + Vector3(0, y, 0)
func box(u0: float, u1: float, w0: float, w1: float, y0: float, y1: float, c: Color, sopra = null, x: Object = null) -> void:
	var z: Object = x if x else a
	var q := [P(u0, w0, y0), P(u1, w0, y0), P(u1, w1, y0), P(u0, w1, y0)]; var s := Vector3(0, y1 - y0, 0); var n := [-W, U, W, -U]
	for i in 4: z.quad(q[i], q[(i + 1) % 4], q[(i + 1) % 4] + s, q[i] + s, n[i], c)
	z.quad(q[0] + s, q[1] + s, q[2] + s, q[3] + s, Vector3.UP, sopra if sopra is Color else c)
func cil(u: float, w: float, y0: float, y1: float, r0: float, c: Color, seg := 8, r1 := -1.0, sopra = null) -> void: _tronco(a, P(u, w, y0), y1 - y0, r0, r0 if r1 < 0 else r1, c, seg, sopra if sopra is Color else c)
static func _tronco(z: Object, b: Vector3, h: float, r0: float, r1: float, c: Color, seg: int, top: Color) -> void:
	var s := Vector3(0, h, 0)
	for i in seg:
		var A := TAU * i / seg; var B := TAU * (i + 1) / seg; var da := Vector3(cos(A), 0, sin(A)); var db := Vector3(cos(B), 0, sin(B)); var n := (da + db).normalized(); n.y = (r0 - r1) / maxf(absf(h), .01); n = n.normalized()
		if r0 > 0: z.tri(b + da * r0, b + db * r0, b + s + db * r1, n, c)
		if r1 > 0: z.tri(b + da * r0, b + s + db * r1, b + s + da * r1, n, c)
		if r1 > .01 and top.a > 0: z.tri(b + s, b + s + da * r1, b + s + db * r1, Vector3.UP, top)
## prodotto: posizione, colore, girato di `ang` rispetto al davanti, scala (x, y, z)
func m(k: String, u: float, w: float, y: float, c: Color, ang := 0.0, s := Vector3.ONE) -> void:
	var b := Basis(Vector3.UP.cross(W), Vector3.UP, W).rotated(Vector3.UP, ang).scaled_local(s); mt(k, Transform3D(b, P(u, w, y)), c)
func mt(k: String, t: Transform3D, c: Color) -> void:
	if not merce.has(k): merce[k] = PackedFloat32Array()
	var b := t.basis; var p := t.origin
	merce[k].append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, p.x, b.x.y, b.y.y, b.z.y, p.y, b.x.z, b.y.z, b.z.z, p.z, c.r, c.g, c.b, 1.0]))
func pk(l: Array) -> Variant: return l[mini(int(rn() * l.size()), l.size() - 1)]
func col(k: String, base: String) -> Color: var x = it.get(k, base); return x if x is Color else Ctx.col(x)

# ------------------------------------------------------------------ campioni della merce (davanti = +z, appoggiati a y = 0); il colore dell'istanza li moltiplica
const NO := Color(0, 0, 0, 0)  # niente coperchio: faccia che non si vede
static var _camp := {}; static var _camp_a := {}  # mesh e triangoli (questi si fanno nel thread)
static func campione(c: Node3D, k: String) -> ArrayMesh:
	if _camp.has(k): return _camp[k]
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, campione_a(c, k)); _camp[k] = am; return am
static func campione_a(c: Node3D, k: String) -> Array:
	if _camp_a.has(k): return _camp_a[k]
	var z: Object = c.Arr.new(); var B := Color.WHITE; var F := func(g: float) -> Color: return Color(g, g, g)
	var bx := func(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, q: Color) -> void:
		var p := [Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1)]; var s := Vector3(0, y1 - y0, 0); var n := [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT]
		for i in 4: z.quad(p[i], p[(i + 1) % 4], p[(i + 1) % 4] + s, p[i] + s, n[i], q)
		z.quad(p[0] + s, p[1] + s, p[2] + s, p[3] + s, Vector3.UP, q)
	match k:
		"lattina": _tronco(z, Vector3.ZERO, .07, .11, .11, F.call(.55), 7, NO); _tronco(z, Vector3(0, .07, 0), .2, .112, .11, B, 7, F.call(.8))
		"bottiglia": _tronco(z, Vector3.ZERO, .3, .085, .088, B, 6, NO); _tronco(z, Vector3(0, .3, 0), .12, .088, .03, F.call(.85), 6, NO); _tronco(z, Vector3(0, .42, 0), .13, .03, .035, F.call(.4), 5, F.call(.35)); z.quad(Vector3(-.05, .08, .085), Vector3(.05, .08, .085), Vector3(.05, .22, .087), Vector3(-.05, .22, .087), Vector3.BACK, Color(1.2, 1.2, 1.1))
		"scatola": bx.call(-.13, .13, 0.0, .4, -.07, .07, B); z.quad(Vector3(-.09, .1, .072), Vector3(.09, .1, .072), Vector3(.09, .24, .072), Vector3(-.09, .24, .072), Vector3.BACK, F.call(.6)); z.quad(Vector3(-.13, .3, .072), Vector3(.13, .3, .072), Vector3(.13, .35, .072), Vector3(-.13, .35, .072), Vector3.BACK, F.call(.75))
		"pacco":  # sacchetto: gonfio in basso, chiuso in alto
			_tronco(z, Vector3.ZERO, .24, .11, .13, B, 6, NO); _tronco(z, Vector3(0, .24, 0), .1, .13, .05, F.call(.88), 6, NO); bx.call(-.1, .1, .33, .4, -.015, .015, F.call(.7)); z.quad(Vector3(-.07, .06, .125), Vector3(.07, .06, .125), Vector3(.07, .2, .13), Vector3(-.07, .2, .13), Vector3.BACK, F.call(.6))
		"flacone": bx.call(-.12, .12, 0.0, .34, -.075, .075, B); bx.call(-.05, .05, .34, .46, -.05, .05, F.call(.45)); bx.call(.07, .13, .34, .4, -.03, .03, B); z.quad(Vector3(-.09, .07, .077), Vector3(.09, .07, .077), Vector3(.09, .24, .077), Vector3(-.09, .24, .077), Vector3.BACK, F.call(.68))
		"frutto": _tronco(z, Vector3.ZERO, .1, .08, .13, F.call(.8), 6, NO); _tronco(z, Vector3(0, .1, 0), .1, .13, .04, B, 6, F.call(.45))
		"pane":  # pagnotta: cupola allungata con tre tagli chiari
			var an := [[.19, .1, 0.0], [.21, .13, .06], [.13, .075, .13]]
			for i in 8:
				var A := TAU * i / 8; var E := TAU * (i + 1) / 8
				for k2 in 2:
					var r0: Array = an[k2]; var r1: Array = an[k2 + 1]; var n := Vector3(cos((A + E) / 2), .25 + k2 * .9, sin((A + E) / 2)).normalized()
					z.quad(Vector3(cos(A) * r0[0], r0[2], sin(A) * r0[1]), Vector3(cos(E) * r0[0], r0[2], sin(E) * r0[1]), Vector3(cos(E) * r1[0], r1[2], sin(E) * r1[1]), Vector3(cos(A) * r1[0], r1[2], sin(A) * r1[1]), n, F.call(.72 + .18 * k2))
				z.tri(Vector3(0, .145, 0), Vector3(cos(A) * .13, .13, sin(A) * .075), Vector3(cos(E) * .13, .13, sin(E) * .075), Vector3.UP, F.call(.95))
			for x in [-.08, 0.0, .08]: z.quad(Vector3(x - .025, .142, -.06), Vector3(x + .005, .142, -.06), Vector3(x + .03, .142, .06), Vector3(x, .142, .06), Vector3.UP, Color(1.25, 1.25, 1.2))
		"maglia":  # maglietta appesa: gruccia, spalle, maniche, busto (si vede davanti e dietro)
			for s: float in [1.0, -1.0]:
				var n := Vector3(0, 0, s); var t := .035 * s
				z.quad(Vector3(-.27, 0, t), Vector3(.27, 0, t), Vector3(.25, .72, t), Vector3(-.25, .72, t), n, B); z.quad(Vector3(-.25, .72, t), Vector3(.25, .72, t), Vector3(.09, .84, t), Vector3(-.09, .84, t), n, B)
				z.quad(Vector3(-.25, .72, t), Vector3(-.25, .5, t), Vector3(-.43, .36, t), Vector3(-.48, .5, t), n, F.call(.85)); z.quad(Vector3(.25, .72, t), Vector3(.25, .5, t), Vector3(.43, .36, t), Vector3(.48, .5, t), n, F.call(.85))
				z.quad(Vector3(-.09, .84, t * 1.1), Vector3(.09, .84, t * 1.1), Vector3(.05, .74, t * 1.1), Vector3(-.05, .74, t * 1.1), n, F.call(.4))
			for x: float in [-1.0, 1.0]: z.quad(Vector3(.09 * x, .84, -.035), Vector3(.09 * x, .84, .035), Vector3(.25 * x, .72, .035), Vector3(.25 * x, .72, -.035), Vector3(.5 * x, 1, 0).normalized(), B); z.quad(Vector3(.25 * x, .72, -.035), Vector3(.25 * x, .72, .035), Vector3(.48 * x, .5, .035), Vector3(.48 * x, .5, -.035), Vector3(x, .8, 0).normalized(), F.call(.9))
			bx.call(-.012, .012, .84, .97, -.012, .012, F.call(.35))
		"piegato": bx.call(-.24, .24, 0.0, .09, -.17, .17, B); bx.call(-.07, .07, .09, .1, .02, .17, F.call(.6)); z.quad(Vector3(-.24, .03, .172), Vector3(.24, .03, .172), Vector3(.24, .055, .172), Vector3(-.24, .055, .172), Vector3.BACK, F.call(.65))
		"scarpa": bx.call(-.085, .085, 0.0, .05, -.25, .25, F.call(.55)); bx.call(-.075, .075, .05, .13, 0.0, .23, B); bx.call(-.075, .075, .05, .25, -.24, 0.0, B); z.quad(Vector3(-.05, .252, -.21), Vector3(.05, .252, -.21), Vector3(.05, .252, -.04), Vector3(-.05, .252, -.04), Vector3.UP, F.call(.25)); z.quad(Vector3(-.04, .25, .002), Vector3(.04, .25, .002), Vector3(.045, .133, .12), Vector3(-.045, .133, .12), Vector3(0, .7, .7), F.call(.6))
		"bicchiere": _tronco(z, Vector3.ZERO, .2, .055, .075, B, 7, F.call(.8))
		"tazza": _tronco(z, Vector3.ZERO, .02, .13, .14, F.call(.92), 8, F.call(.92)); _tronco(z, Vector3(0, .02, 0), .1, .05, .08, B, 8, Color(.28, .17, .1)); bx.call(.07, .12, .05, .09, -.012, .012, B)
		"fiore": bx.call(-.012, .012, 0.0, .42, -.012, .012, Color(.25, .5, .22)); _tronco(z, Vector3(0, .4, 0), .07, .04, .13, B, 6, B); _tronco(z, Vector3(0, .47, 0), .03, .05, .03, Color(1, .85, .3), 5, Color(1, .85, .3))
		"attrezzo": bx.call(-.03, .03, 0.0, .42, -.03, .03, B); bx.call(-.14, .1, .42, .54, -.045, .045, Color(.55, .57, .6)); bx.call(.1, .16, .45, .5, -.03, .03, Color(.45, .47, .5))
	var g := []; g.resize(Mesh.ARRAY_MAX); g[Mesh.ARRAY_VERTEX] = z.V; g[Mesh.ARRAY_NORMAL] = z.N; g[Mesh.ARRAY_COLOR] = z.C
	_camp_a[k] = g; return g

# ------------------------------------------------------------------ scaffali
## reparti: [campione, passo, tinte, scala]
const REPARTI := {
	conserve = ["lattina", .27, ["#d8402f", "#e9b23a", "#4f9a4a", "#e07a35"]], pasta = ["pacco", .31, ["#3f74c4", "#e8c14a", "#5aa7d8", "#d9573f"]], bibite = ["bottiglia", .23, ["#3fa35a", "#e2792e", "#7fc4e6", "#b8312f"]],
	biscotti = ["scatola", .32, ["#e8a13a", "#c2452f", "#7a4fa0", "#f0e2b8"]], detersivi = ["flacone", .31, ["#3f8fd0", "#f0d040", "#e86aa0", "#4fc0a0"]],
	farmaci = ["scatola", .31, ["#f2f6f7", "#cfe8ee", "#8fd0a8", "#f4f1e4", "#9cc4e4"], Vector3(1, .8, 1)], scatole = ["scatola", .36, ["#c9a574", "#a8845a", "#d9c09a", "#8fa6b8"], Vector3(1.2, 1, 1.3)],
	libri = ["scatola", .13, ["#b8312f", "#2c5aa0", "#e0a526", "#2f7d4f", "#dddddd", "#6a4a8a"], Vector3(.42, 1.1, 1.3)], riviste = ["scatola", .34, ["#e8473b", "#2c5aa0", "#f2b632", "#f4f1ea", "#2f9e57"], Vector3(1.2, 1.05, .35)],
	vernici = ["lattina", .36, ["#e9ecef", "#c0392b", "#3f74c4", "#e0a526", "#8f969e"], Vector3(1.4, 1.35, 1.4)], viti = ["scatola", .33, ["#c0392b", "#e0a526", "#5a7a9a", "#8f969e"], Vector3(1.15, .6, 1.2)], attrezzi = ["attrezzo", .32, ["#c0392b", "#e0a526", "#8a5a34", "#2b2b2e"], Vector3(1, .85, 1)]}
func reparti() -> Array:
	match it.get("merce", "alimentari" if it.k in ["gondola", "frigo"] else "scatole"):
		"alimentari": return ["conserve", "pasta", "bibite", "biscotti", "detersivi"]
		"farmaci": return ["farmaci"]
		"riviste": return ["riviste"]
		"libri": return ["libri"]
		"metallo": return ["vernici", "viti", "attrezzi"]
	return ["scatole"]
## una parete di ripiani a gradoni (quelli bassi sporgono di più: dall'alto si vede la merce di tutti). Dal piano w0 in avanti per d metri, verso f (1 o -1)
func ripiani(w0: float, d: float, f: float, H: float, n: int, legno: Color, riempi: Callable) -> void:
	var w := func(x: float) -> float: return w0 + f * x
	var l := L / 2; var hh := (H - .15) / n
	for i in n:
		var di := d * (1 - .2 * i); var y := .15 + hh * i
		box(-l, l, minf(w.call(0), w.call(di)), maxf(w.call(0), w.call(di)), y - .05 if i else 0.0, y, legno.darkened(.12), legno.lightened(.12))
		for s in [-l, l - .05]: box(s, s + .05, minf(w.call(0), w.call(di)), maxf(w.call(0), w.call(di)), y, y + hh, legno)
		riempi.call(i, y, w.call(di - d * .11), f)
		var x := -l + .25  # cartellini dei prezzi sul bordo
		while x < l - .2: var wf: float = w.call(di + .008); a.quad(P(x, wf, y - .05), P(x + .16, wf, y - .05), P(x + .16, wf, y + .045), P(x, wf, y + .045), W * f, Color("#fff6c8") if int(x * 7) % 3 else Color("#ffd23a")); x += .55
## merce in fila: gruppi di prodotti uguali, come nei negozi veri
func fila(rep: String, y: float, w: float, f: float, u0: float, u1: float) -> void:
	var q: Array = REPARTI[rep]; var s: Vector3 = q[3] if q.size() > 3 else Vector3.ONE; var u: float = u0 + q[1] / 2; var k := 0; var c := Color.WHITE
	while u < u1 - q[1] * .4:
		if k <= 0: k = 3 + int(rn() * 4) if rep != "libri" else 1; c = Color(pk(q[2]))
		if rn() > .05: m(q[0], u, w, y, c, (0.0 if f > 0 else PI) + (rn() - .5) * .15, s)
		u += q[1]; k -= 1
func merci(w0: float, d: float, f: float, H: float, n: int, legno: Color) -> void:
	var T := reparti(); var nz := clampi(roundi(L / 2.6), 1, 5); var k0 := int(rn() * T.size()); var z: Array = []
	for i in nz: z.append(T[(k0 + i) % T.size()])
	ripiani(w0, d, f, H, n, legno, func(_i: int, y: float, w: float, ff: float) -> void:
		for j in nz: fila(z[j], y, w, ff, -L / 2 + .08 + (L - .16) * j / nz, -L / 2 + .04 + (L - .16) * (j + 1) / nz))
func _scaffale() -> void:
	var T: String = it.get("merce", "scatole"); var legno := col("legno", "#8a6a48"); var due: bool = fronte()[1]; var H: float = TIPI.gondola if due else TIPI.scaffale
	if T == "pane": ceste("pane"); return
	if T == "fiori": ceste("fiori"); return
	if T == "abiti": _abiti(legno); return
	if T == "scarpe":
		var F := func(_i: int, y: float, w: float, f: float) -> void:
			var u := -L / 2 + .32
			while u < L / 2 - .2:
				var c := Color(pk(["#f2f0ea", "#3a3d44", "#c0392b", "#2c5aa0", "#d9a441", "#8a5a3a"]))
				for s in [-.1, .1]: m("scarpa", u + s, w - .06 * f, y, c, 0.0 if f > 0 else PI)
				u += .52
		ripiani(0, D, 1, H, 4, legno, F); return
	if due: merci(D / 2, D / 2, 1, H, 4, legno); merci(D / 2, D / 2, -1, H, 4, legno)
	else: merci(0, D, 1, H, 4, legno)
func _gondola() -> void:
	var g := Color("#d5d9dd"); merci(D / 2, D / 2, 1, TIPI.gondola, 4, g); merci(D / 2, D / 2, -1, TIPI.gondola, 4, g)
	box(-L / 2, L / 2, D / 2 - .05, D / 2 + .05, 1.9, 2.1, Color(pk(["#c0392b", "#2f7d4f", "#2c5aa0"])))  # insegna del reparto, solo la tinta
## cassette inclinate su tre gradini: frutta e verdura (""), pane, fiori nei secchi
func ceste(T: String) -> void:
	var n := maxi(1, roundi(L / (.95 if T != "fiori" else .7))); var p := L / n; var leg := Color("#a87c4c"); var frutti := [["#d8362a", 1.0], ["#f08a24", 1.0], ["#f4d03a", 1.0], ["#6fae3a", 1.0], ["#4c8a34", 1.5], ["#7a3a7a", .8], ["#c8a468", 1.0], ["#e85a3a", .85], ["#9ccc4a", 1.35]]
	box(-L / 2, L / 2, 0, .08, 0, 2.3, leg.darkened(.35))
	for g in 3:
		var w0 := D * (2 - g) / 3.0; var y := .45 + g * .55; var dd := D / 3.0 + .1 if g < 2 else D / 3.0
		box(-L / 2, L / 2, maxf(0, w0 - .02), w0 + D / 3.0, 0, y - .1, leg.darkened(.3))
		for i in n:
			var u0 := -L / 2 + p * i + .03; var u1 := u0 + p - .06; var um := (u0 + u1) / 2
			if T == "fiori":
				cil(um, w0 + .17, y - .1, y + .28, .17, Color(pk(["#8fa6b8", "#c9b98e", "#6a8a6a"])), 8, .22, Color("#3a5a34")); var c := Color(pk(["#e8473b", "#f2b632", "#f2b8cc", "#ffffff", "#a04ec0"]))
				for j in 6: m("fiore", um + cos(j * 1.05) * .14, w0 + .17 + sin(j * 1.05) * .12, y + .12 + .08 * (j % 2), c)
				continue
			# cassetta: fondo inclinato verso chi guarda, sponde
			var q := [P(u0, w0, y + .12), P(u1, w0, y + .12), P(u1, w0 + dd, y - .04), P(u0, w0 + dd, y - .04)]
			a.quad(q[0], q[1], q[2], q[3], (Vector3.UP + W * .4).normalized(), leg.darkened(.45))
			box(u0, u1, w0 + dd - .04, w0 + dd, y - .12, y + .08, leg); box(u0, u0 + .035, w0, w0 + dd, y - .1, y + .16, leg); box(u1 - .035, u1, w0, w0 + dd, y - .1, y + .16, leg)
			if T == "pane":
				var tondo := rn() < .4; var c := Color(pk(["#d99a41", "#c98238", "#e8bd74", "#b8742e"]))
				for j in 3: m("pane", um + (j - 1) * (u1 - u0) * .29, w0 + dd * .48, y + .05, c.lightened(rn() * .12), 0.0 if tondo else PI / 2 + (rn() - .5) * .4, Vector3(.95, 1.5, 1.5) if tondo else Vector3(.9, 1.2, .9))
				continue
			var fr: Array = frutti[(i * 2 + g * 3 + int(it.get("seed", 1))) % frutti.size()]; var s: float = fr[1]; var nx := maxi(2, int((u1 - u0) / (.25 * s)))
			for jx in nx:
				for jz in 2: m("frutto", lerpf(u0 + .13, u1 - .13, jx / float(nx - 1)) + (rn() - .5) * .04, w0 + dd * (.3 + .42 * jz), y + .07 - .08 * jz + rn() * .03, Color(fr[0]).lightened(rn() * .14), rn() * 3, Vector3.ONE * s)
			a.quad(P(um - .13, w0 + dd + .006, y - .1), P(um + .13, w0 + dd + .006, y - .1), P(um + .13, w0 + dd + .006, y + .04), P(um - .13, w0 + dd + .006, y + .04), W, Color("#fff6c8"))
## banco frigo con le ante di vetro; quello piccolo della cucina è un frigorifero bianco
func _frigo() -> void:
	var b := Color("#eef0f2"); var H: float = TIPI.frigo
	if L < 3: box(-L / 2, L / 2, 0, D, 0, H, b); box(-L / 2, L / 2, D, D + .01, H * .62, H * .64, Color("#8f969e")); box(L / 2 - .16, L / 2 - .1, D, D + .06, H * .68, H * .85, Color("#8f969e")); box(L / 2 - .16, L / 2 - .1, D, D + .06, H * .35, H * .58, Color("#8f969e")); return
	var s := Color("#3a4048"); box(-L / 2, L / 2, 0, .08, 0, H, Color("#dfe8ee")); box(-L / 2, L / 2, 0, D, 0, .3, s); box(-L / 2, L / 2, 0, D * .7, H - .1, H + .12, s, Color("#5a626c")); box(-L / 2, L / 2, D * .7, D * .72, H - .08, H + .1, Color("#9fe0f4"))
	for x in [-L / 2, L / 2 - .07]: box(x, x + .07, 0, D * .8, .3, H, s)
	var lat := ["#f4f6f7", "#8fc4ea", "#f2d98a", "#e88a9a"]
	for i in 4:
		var y := .32 + i * .52; var d := D * (.92 - .14 * i); box(-L / 2, L / 2, 0, d, y - .04, y, Color("#b9c4cc")); var u := -L / 2 + .2; var k := 0; var c := Color.WHITE; var t := "scatola"
		while u < L / 2 - .15:
			if k <= 0: k = 4 + int(rn() * 4); c = Color(pk(lat)); t = pk(["scatola", "bottiglia", "lattina"])
			m(t, u, d - .14, y, c, 0.0, Vector3(1, .95, 1) if t != "lattina" else Vector3(1.2, .9, 1.2)); u += .29; k -= 1
	var n := maxi(2, roundi(L / 1.3))  # ante: telaio, maniglia e vetro inclinato come i ripiani
	for i in n + 1:
		var u := -L / 2 + L * i / n; var q := [P(u - .03, D, .3), P(u + .03, D, .3), P(u + .03, D * .72, H), P(u - .03, D * .72, H)]; a.quad(q[0], q[1], q[2], q[3], (W + Vector3(0, .15, 0)).normalized(), Color("#aab4bc"))
		if i < n: v.quad(P(u + .03, D - .01, .3), P(u + L / n - .03, D - .01, .3), P(u + L / n - .03, D * .72 - .01, H), P(u + .03, D * .72 - .01, H), (W + Vector3(0, .15, 0)).normalized(), Color(.75, .92, 1, .07)); box(u + .1, u + .15, D * .9, D * .9 + .06, 1.0, 1.5, Color("#e8ecef"))

# ------------------------------------------------------------------ banchi
## registratore di cassa: corpo, tastiera, schermo acceso verso chi serve (e uno piccolo verso il cliente)
func registratore(u: float, w: float, y: float) -> void:
	var c := Color("#34373d"); box(u - .32, u + .32, w - .28, w + .28, y, y + .16, c); box(u - .26, u + .26, w - .2, w + .1, y + .16, y + .2, Color("#c9ccd2"), Color("#e6e8ea")); box(u - .28, u + .28, w + .12, w + .2, y + .16, y + .62, c)
	box(u - .23, u + .23, w + .1, w + .12, y + .26, y + .56, Color("#7be38f")); box(u - .16, u + .16, w + .2, w + .22, y + .42, y + .56, Color("#7be38f"))
func _cassa() -> void:
	var l := L / 2; var g := col("legno", "#6b4a33"); var H := 1.4; var mk: bool = I.get("kind") == "market"
	box(-l, l, .06, D - .06, 0, H - .1, Color("#8f969e") if mk else g); box(-l, l, 0, D, H - .1, H, Color("#d5d9dd") if mk else g.lightened(.1), Color("#e6e1d4") if not mk else Color("#d5d9dd")); registratore(l * .62, D * .45, H)
	if mk:  # cassa del supermercato: nastro nero con la spesa sopra, cestini rossi impilati
		box(-l + .55, l * .3, D * .25, D * .8, H, H + .03, Color("#26282c")); box(-l + .55, l * .3, D * .8, D * .85, H, H + .1, Color("#c9ccd2")); box(-l + .55, l * .3, D * .2, D * .25, H, H + .1, Color("#c9ccd2"))
		for q in [["scatola", .15, "#e8a13a"], ["bottiglia", .38, "#3fa35a"], ["pacco", .6, "#3f74c4"], ["lattina", .8, "#d8402f"]]: m(q[0], lerpf(-l + .6, l * .25, q[1]), D * (.45 + .15 * rn()), H + .03, Color(q[2]))
		for i in 4: var y := H + .12 * i; box(-l + .04, -l + .48, D * .22, D * .8, y, y + .1, Color("#c62828"), Color("#7a1414") if i == 3 else Color("#e04a3a"))
		box(-l + .04, -l + .48, D * .48, D * .52, H + .46, H + .68, Color("#2b2b2e"))
	else:
		for i in 3: box(-l + .12 + i * .3, -l + .36 + i * .3, D * .5, D * .8, H, H + .2 + .08 * (i % 2), Color(["#e0a526", "#2c5aa0", "#c0392b"][i]))
		for i in maxi(2, int(L / .8)): var u := -l + L * (i + .5) / maxi(2, int(L / .8)); box(u - .3, u + .3, D - .06, D - .04, .2, H - .3, g.lightened(.12))
## banco del bar: pannelli, poggiapiedi in ottone, piano in marmo; sopra macchina del caffè, spillatori, vetrinetta con le paste, tazzine, cassa
func _bancone() -> void:
	var l := L / 2; var g := col("legno", "#6b4a33"); var H: float = TIPI.bancone; var ma := col("piano", "#e9e4da"); var n := maxi(3, roundi(L / 1.1))
	box(-l, l, .1, D - .14, 0, H - .1, g)
	for i in n: var u := -l + L * (i + .5) / n; box(u - L / n * .4, u + L / n * .4, D - .14, D - .1, .3, H - .25, g.lightened(.13))
	box(-l, l, D - .06, D - .0, .22, .29, Color("#d9a441")); box(-l, l, 0, D, H - .1, H, ma.darkened(.08), ma.lightened(.05))
	for i in int(L * 1.5): var u := -l + .2 + rn() * (L - .4); a.quad(P(u, .1 + rn() * .5, H + .004), P(u + .04, .1, H + .004), P(u + .3, D - .1, H + .004), P(u + .25, D - .1, H + .004), Vector3.UP, ma.darkened(.12))  # venature
	var sg := 1.0 if U.dot(Vector3.BACK) >= 0 or absf(U.x) > .5 else -1.0
	if it.get("tazze") == null or I.get("gen"): caffe(-l * .74 * sg, D * .42, H)
	if it.get("spina"):
		for k in 3: var u := (-l * .3 + k * .26) * sg; cil(u, D * .5, H, H + .55, .055, Color("#d9a441"), 7); box(u - .05, u + .05, D * .5, D * .5 + .2, H + .42, H + .49, Color("#d9a441")); box(u - .035, u + .035, D * .5 + .02, D * .5 + .08, H + .55, H + .85, Color(["#b8312f", "#2f7d4f", "#2c3e66"][k]))
	# vetrinetta con le paste
	var u0 := l * .12 * sg; var u1 := u0 + minf(1.5, L * .24) * sg; if u0 > u1: var t := u0; u0 = u1; u1 = t
	box(u0, u1, .2, D - .12, H, H + .06, Color("#c9ccd2")); box(u0, u1, .2, D - .2, H + .34, H + .37, Color("#dfe8ee")); box(u0, u1, .18, .22, H, H + .7, Color("#c9ccd2"))
	var k := int((u1 - u0) / .34)
	for i in k:
		for j in 2: m("pane", u0 + (i + .5) * (u1 - u0) / k, D * (.62 if j == 0 else .5), H + .06 + .31 * j, Color(pk(["#e0a050", "#c98238", "#f0c890", "#8a5230"])), PI / 2 * j, Vector3(.75, .9, .9))
	box(u0, u1, .2, D - .12, H + .06, H + .7, Color(.75, .92, 1, .07), Color(.8, .94, 1, .08), v)
	registratore(l * .62 * sg, D * .42, H)
	for i in 4: m("tazza", (-l * .5 + i * .2) * sg, D * .78, H, Color.WHITE)
	for i in 3: m("bicchiere", (l * .8 + i * .17) * sg, D * .75, H, Color("#cfe6f0"))
	lavagna()
## lavagna del listino sul capo del banco rivolto a chi guarda, righe di gesso (niente scritte vere)
func lavagna() -> void:
	var s := o0 + W * D / 2 + (U * L / 2 if absf(U.z) > .5 else W * D / 2) + Vector3(0, .25, .03); var x := Vector3.RIGHT
	var q := func(x0: float, x1: float, y0: float, y1: float, z: float, c: Color) -> void: a.quad(s + x * x0 + Vector3(0, y0, z), s + x * x1 + Vector3(0, y0, z), s + x * x1 + Vector3(0, y1, z), s + x * x0 + Vector3(0, y1, z), Vector3.BACK, c)
	q.call(-.56, .56, -.02, 1.32, 0.0, Color("#b07a44")); q.call(-.49, .49, .05, 1.25, .01, Color("#26332d")); q.call(-.25, .25, 1.06, 1.14, .02, Color("#f2b632"))
	for i in 5: var y := .9 - i * .17; q.call(-.4, -.02 + .12 * (i % 3), y, y + .05, .02, Color("#f0ede4")); q.call(.22, .4, y, y + .05, .02, Color("#ffe08a"))
## macchina del caffè: corpo cromato, due gruppi, vaschetta, tazzine in cima
func caffe(u: float, w: float, y: float) -> void:
	var c := Color("#c3c8ce"); box(u - .55, u + .55, w - .3, w + .2, y + .08, y + .2, Color("#3a3d42")); box(u - .55, u + .55, w - .3, w - .02, y + .2, y + .75, c); box(u - .55, u + .55, w - .3, w + .22, y + .6, y + .85, Color("#a82a24"), c.lightened(.2))
	for s in [-.27, .27]: cil(u + s, w + .1, y + .46, y + .6, .08, Color("#5a5d63"), 7); box(u + s - .025, u + s + .025, w + .1, w + .36, y + .47, y + .52, Color("#22252a")); m("tazza", u + s, w + .1, y + .2, Color.WHITE, 0, Vector3.ONE * .8)
	for i in 5: m("tazza", u - .42 + i * .21, w - .08, y + .85, Color.WHITE, 0, Vector3(.8, 1, .8))
func _macchinacaffe() -> void: var g := Color("#6b4a33"); box(-L / 2, L / 2, 0, D, 0, 1.4, g, g.lightened(.2)); caffe(0, D * .5, 1.4)
## parete di bottiglie: specchio dietro, ripiani di vetro, bottiglie di forme e colori diversi, bicchieri in basso
func _bottiglie() -> void:
	var l := L / 2; var g := col("legno", "#5a4636").darkened(.1); var H: float = TIPI.bottiglie
	box(-l, l, 0, .06, 0, H, Color("#b8d4e0")); box(-l, l, 0, D, 0, .7, g, g.lightened(.15))
	for s in [-l, l - .08]: box(s, s + .08, 0, D * .6, .7, H, g)
	box(-l, l, 0, D * .45, H, H + .1, g, g.lightened(.1))
	for i in maxi(2, int(L / 1.4)): var n := maxi(2, int(L / 1.4)); var u := -l + L * (i + .5) / n; box(u - L / n * .42, u + L / n * .42, D, D + .02, .1, .6, g.lightened(.1))
	var C0 := ["#2f8a4f", "#a02a2a", "#e0a526", "#dfe6ea", "#6a3f22", "#8fbf4a", "#3f74c4", "#d9702a"]
	for i in 4:
		var y := .7 + i * .48; var d := D * (.95 - .2 * i)
		if i: box(-l + .08, l - .08, .06, d, y - .03, y, Color("#d8e4ea"))
		var u := -l + .2
		while u < l - .15:
			if i == 0 and fmod(u + l, 2.4) < .8: m("bicchiere", u, d - .13, y, Color("#d6eaf2")); u += .17; continue
			var f: Array = pk([[1, 1, 1], [1.35, .78, 1.35], [.85, 1.15, .85], [1.15, .95, 1.15]]); m("bottiglia", u, d - .14, y, Color(pk(C0)), 0, Vector3(f[0], f[1], f[2])); u += .18 * f[0] + .05
func _frigoGelati() -> void:
	var l := L / 2; box(-l, l, 0, D, 0, 1.0, Color("#eef1f3")); box(-l, l, D, D + .01, .45, .65, Color("#ef8fb0")); box(-l, l, 0, .1, 1.0, 1.5, Color("#eef1f3")); box(-l, l, .1, D, 1.0, 1.02, Color("#aab4bc")); var g := ["#f7c6d4", "#fbe3a1", "#b87a4a", "#b8e0a0", "#f6f2e6", "#5a3826", "#e85a6a", "#9fd4ea"]; var n := maxi(3, int(L / .55))
	for i in n:
		for j in 2: var u := -l + L * (i + .5) / n; var w := .1 + (D - .1) * (.28 + .44 * j); cil(u, w, 1.02, 1.17, L / n * .38, Color(g[(i * 2 + j * 3 + int(it.get("seed", 0))) % 8]), 8, L / n * .2)
	v.quad(P(-l, D, 1.02), P(l, D, 1.02), P(l, .1, 1.5), P(-l, .1, 1.5), (Vector3.UP + W * .5).normalized(), Color(.75, .92, 1, .09))
## banco con la vetrina: pane e dolci (forno), confezioni (farmacia, tabacchi), scatole (armeria)
func _vetrinaBanco() -> void:
	var l := L / 2; var g := col("legno", "#4a3020"); var H: float = TIPI.vetrinaBanco; var me: String = it.get("merce", ""); var k: String = I.get("kind", ""); var ch := Color("#eef1f2") if k == "farmacia" else g
	box(-l, l, 0, D, 0, .7, ch, Color("#f2efe6")); box(-l, l, D, D + .02, .12, .58, Color("#2f9e57") if k == "farmacia" else ch.lightened(.15)); box(-l, l, 0, D * .42, .7, H, ch, Color("#e9e4da")); var fin := D * .42; var dd := D - fin
	box(-l, l, fin, D - .25, 1.18, 1.21, Color("#dfe8ee"))
	for liv in 2:
		var y := .7 if liv == 0 else 1.21; var w := fin + dd * (.72 if liv == 0 else .4); var u := -l + .25
		while u < l - .2:
			if me == "pane": m("pane", u, w, y, Color(pk(["#e0a050", "#c98238", "#f0c890", "#a8622e", "#f2dcb0"])), pk([0.0, PI / 2, .6]), Vector3(1, 1.1, 1.1)); u += .42
			elif k == "farmacia": m("scatola", u, w, y, Color(pk(REPARTI.farmaci[2])), 0, Vector3(1, .75, 1)); u += .32
			elif me == "armeria": m("scatola", u, w, y, Color(pk(["#5a6a4a", "#8a7a5a", "#4a4d53"])), 0, Vector3(1.5, .5, 1.4)); u += .5
			else: m("scatola", u, w, y, Color(pk(["#e8473b", "#2c5aa0", "#f2b632", "#f4f1ea", "#2f9e57"])), 0, Vector3(.9, .6, 1)); u += .3
	box(-l + .03, l - .03, fin, D - .02, .72, H, Color(.75, .92, 1, .06), Color(.8, .94, 1, .07), v); box(-l, l, fin - .02, fin + .04, H, H + .03, Color("#c9ccd2")); box(-l, l, D - .05, D, H - .03, H + .01, Color("#c9ccd2"))
	registratore(l * .72, D * .24, H)
	if me == "pane":  # ceste sul banco
		for i in 2: var u := -l * (.75 - .5 * i); box(u - .4, u + .4, .04, D * .4, H, H + .2, Color("#a87c4c"), Color("#6b4a2a")); for j in 3: m("pane", u - .24 + j * .24, D * .22, H + .14, Color("#d99a41"), PI / 2, Vector3(.9, 1.3, 1))
## la croce della farmacia, sul muro dietro il banco
func _croce() -> void:
	verso_giu(); var c := P(0, .25, 2.75); var q := func(x: float, y: float, z: float, k: Color) -> void: a.quad(c + Vector3(-x, -y, z), c + Vector3(x, -y, z), c + Vector3(x, y, z), c + Vector3(-x, y, z), Vector3.BACK, k)
	q.call(.62, .24, 0.0, Color("#1f7a3a")); q.call(.24, .62, 0.0, Color("#1f7a3a")); q.call(.55, .17, .02, Color("#5cf08a")); q.call(.17, .55, .02, Color("#5cf08a"))
## espositore girevole: quattro piani di confezioni attorno al palo
func _espositore() -> void:
	var r := minf(L, D) / 2; cil(0, D / 2, 0, .08, r * .9, Color("#8f969e"), 10); cil(0, D / 2, 0, TIPI.espositore, .05, Color("#8f969e"), 6)
	for i in 4:
		var y := .3 + i * .48; var rr := r * (.95 - .12 * i); cil(0, D / 2, y - .03, y, rr, Color("#e8ecef"), 10)
		for j in 7: var t := TAU * j / 7 + i * .3; var b := Basis(Vector3.UP, t); mt("scatola", Transform3D(b.scaled_local(Vector3(.9, .8, .9)), P(0, D / 2, y) + b.z * (rr - .12)), Color(pk(["#f4f6f7", "#2f9e57", "#9cd4e4", "#e8473b", "#f2b632", "#6fa8dc"])))

# ------------------------------------------------------------------ tavoli e sedie
func _sgabello() -> void: cil(0, D / 2, 0, .05, .24, Color("#8f969e"), 8); cil(0, D / 2, .05, 1.08, .045, Color("#b9bec6"), 6); cil(0, D / 2, .4, .43, .18, Color("#b9bec6"), 8); cil(0, D / 2, 1.08, 1.2, .27, col("pelle", "#8a2a24"), 9, .25, col("pelle", "#8a2a24").lightened(.18))
func _tavolo() -> void:
	var c := col("col", "#cfc6b4"); var H: float = TIPI.tavolo; var r := minf(L, D) / 2; var cz := D / 2; var t: bool = it.get("tondo", false); var app: bool = it.get("apparecchiato", false)
	cil(0, cz, 0, .05, r * .5, Color("#3a3d42"), 8); cil(0, cz, .05, H - .08, .06, Color("#4a4d53"), 6)
	if app:
		var tv := col("tovaglia", "#f4f1ea")
		if t: cil(0, cz, H - .3, H, r, tv, 12)
		else: box(-L / 2, L / 2, 0, D, H - .3, H, tv.darkened(.05), tv)
		if it.get("quadri"):
			for i in 5:
				for j in 5: if (i + j) % 2 == 0: a.quad(P(-L / 2 + L * i / 5, D * j / 5, H + .004), P(-L / 2 + L * (i + 1) / 5, D * j / 5, H + .004), P(-L / 2 + L * (i + 1) / 5, D * (j + 1) / 5, H + .004), P(-L / 2 + L * i / 5, D * (j + 1) / 5, H + .004), Vector3.UP, Color("#c8574a"))
		for q in [[0, -1], [0, 1], [-1, 0], [1, 0]].slice(0, int(it.get("posti", 4))): var u: float = q[0] * (L / 2 - .32); var w: float = cz + q[1] * (D / 2 - .32); cil(u, w, H + .01, H + .04, .2, Color("#ffffff"), 10, .24, Color("#e6e8ea")); m("bicchiere", u + .26, w + .1 * (1 if q[1] < 0 else -1), H + .01, Color("#cfe6f0"))
		m("bottiglia", 0, cz, H + .01, Color("#5a8a3a")); return
	if t: cil(0, cz, H - .07, H, r, c, 14, -1.0, c.lightened(.12))
	else: box(-L / 2, L / 2, 0, D, H - .07, H, c, c.lightened(.12))
	if it.get("tazze"): m(pk(["tazza", "bicchiere"]), -r * .35, cz, H, Color.WHITE); m("bicchiere", r * .35, cz + r * .2, H, Color(pk(["#e8a13a", "#d8402f", "#cfe6f0"]))); box(-.07, .07, cz - r * .5, cz - r * .5 + .1, H, H + .12, Color("#c0392b"))
func _sedia() -> void:
	var t: float = it.get("a", 0.0); var c := col("col", "#6b4a33"); W = Vector3(cos(t), 0, sin(t)); U = Vector3(-sin(t), 0, cos(t)); o0 = Vector3((it.x + it.w / 2) / 10.0, C.Y_INT, (it.y + it.h / 2) / 10.0)
	box(-.33, .33, -.33, .33, .7, .78, c, c.lightened(.12)); box(-.33, .33, -.36, -.29, 1.15, 1.6, c)
	for x in [-.33, .27]: box(x, x + .06, -.36, -.3, 0, 1.15, c.darkened(.15)); box(x, x + .06, .25, .31, 0, .7, c.darkened(.15))
func _tavolino() -> void:
	var c := col("col", "#5a4030"); var l := L / 2; var H: float = TIPI.tavolino; box(-l, l, 0, D, H - .08, H, c, c.lightened(.1))
	for x in [-l + .04, l - .12]: for w in [.04, D - .12]: box(x, x + .08, w, w + .08, 0, H - .08, c.darkened(.2))
	if it.get("fiori"): _mazzo(0, D / 2, H, .2)
	elif I.get("kind") == "negozio": fila(reparti()[0], H, D * .35, 1, -l + .1, l - .1); fila(reparti()[0], H, D * .75, 1, -l + .1, l - .1)
func _scrivania() -> void:
	var c := col("legno", "#6b4a33"); var l := L / 2; var H: float = TIPI.scrivania; box(-l, l, 0, D, H - .08, H, c, c.lightened(.1)); box(-l, l, D - .1, D - .05, .2, H - .08, c.darkened(.1))
	for x in [-l, l - .5]: box(x, x + .5, .05, D - .1, 0, H - .08, c.darkened(.15))
	if it.get("pc"): box(-.4, .4, D * .6, D * .65, H + .12, H + .65, Color("#2b2b2e")); box(-.35, .35, D * .59, D * .6, H + .17, H + .6, Color("#8fc4ea")); box(-.35, .35, D * .2, D * .4, H, H + .03, Color("#3a3d42"))
	if it.get("catalogo"): box(l * .2, l * .2 + .6, D * .3, D * .7, H, H + .07, Color("#4a2a3a"), Color("#d9c9a8"))
	if it.get("lampada"): cil(l - .35, D * .35, H, H + .5, .03, Color("#d9a441"), 5); cil(l - .35, D * .35, H + .45, H + .75, .24, Color("#ffe2a0"), 8, .13)
	box(-l * .7, -l * .7 + .45, D * .4, D * .75, H, H + .02, Color("#f4f1ea"))
func _poltrona() -> void: _seduta(1)
func _divano() -> void: _seduta(3)
func _seduta(n: int) -> void:
	var c := col("col", "#6b2a2a"); var l := L / 2
	if I.get("kind") == "parrucchiere":  # poltrona da barbiere, girata verso lo specchio (il muro più vicino)
		verso(Vector2.RIGHT if it.x > I.w / 2 else Vector2.LEFT); cil(0, D / 2, 0, .06, .5, Color("#b9bec6"), 12); cil(0, D / 2, .06, .6, .1, Color("#b9bec6"), 8); box(-.5, .5, .35, D - .25, .6, .8, c, c.lightened(.15)); box(-.45, .45, .2, .38, .8, 1.75, c.lightened(.05))
		for s in [-.62, .5]: box(s, s + .12, .4, D - .4, .95, 1.05, Color("#b9bec6"))
		box(-.35, .35, D - .2, D, .2, .26, Color("#8f969e")); return
	box(-l, l, 0, D, 0, .55, c.darkened(.15)); box(-l, l, 0, .3, .55, 1.35, c)
	for s in [-l, l - .22]: box(s, s + .22, .2, D, .55, .95, c)
	for i in n: var u := -l + .24 + (L - .48) * i / n; box(u, u + (L - .48) / n - .04, .3, D, .55, .75, c.lightened(.14))

# ------------------------------------------------------------------ vestiti e scarpe
const TINTE := ["#3f74c4", "#c8402f", "#f2f0ea", "#3a3d44", "#7f9a4a", "#e0923a", "#9a5ab8", "#5ab0b8", "#e8c14a"]
## tubo con i capi appesi rivolti a chi guarda (giù nello schermo), dal punto p0 per `len` metri lungo `d`
func appesi(p0: Vector3, d: Vector3, lun: float, passo: float, s := 1.0) -> void:
	var u := 0.0; var c := Color.WHITE; var k := 0
	while u <= lun:
		if k <= 0: k = 1 + int(rn() * 3); c = Color(pk(TINTE))
		var la := 1.25 if rn() < .25 else 1.0  # felpe e giacche: più larghe e spesse
		mt("maglia", Transform3D(Basis(Vector3.UP, (rn() - .5) * .3).scaled_local(Vector3(s * (1.0 + (la - 1) * .4), s * la * .95, s * la * 1.6)), p0 + d * u - Vector3(0, .95 * s * la * .95, 0)), c); u += passo; k -= 1
func _stender() -> void:
	verso_giu(); var g := Color("#aab0b8"); var H: float = TIPI.stender
	for s in [-L * .25, L * .25]:  # due tubi in profondità: la prima maglia si vede intera, le altre a scalare dietro
		for w in [.1, D - .14]: box(s - .03, s + .03, w, w + .06, 0, H, g); box(s - .3, s + .3, w, w + .06, 0, .06, g)
		box(s - .025, s + .025, .1, D - .08, H - .05, H, g); appesi(P(s, .2, H - .02), W, D - .4, .2, .92)
func _abiti(legno: Color) -> void:
	var n := maxi(1, roundi(L / 2.2)); var p := L / n; var H: float = TIPI.scaffale; var lat := absf(W.x) > .5; box(-L / 2, L / 2, 0, .06, 0, H, legno.darkened(.15))
	for i in n + 1: var u := clampf(-L / 2 + p * i, -L / 2, L / 2 - .06); box(u, u + .06, 0, D * .7, 0, H, legno)
	for i in n:
		var u0 := -L / 2 + p * i + .08; var u1 := u0 + p - .14
		if (i + int(it.seed)) % 2 == 0:  # capi appesi
			box(u0, u1, D * .45, D * .5, H - .12, H - .07, Color("#aab0b8")); box(u0, u1, 0, D, 0, .18, legno, legno.lightened(.12))
			if lat: appesi(P(u0 + .15, D * .48, H - .1), U, u1 - u0 - .3, .2)
			else: appesi(P(u0 + .45, D * .55, H - .1), U, u1 - u0 - .9, .5)
		else:  # capi piegati, pile a gradoni
			for g in 4:
				var y := .2 + g * .55; var d := D * (1 - .2 * g); box(u0, u1, .06, d, y - .05 if g else 0.0, y, legno, legno.lightened(.12)); var u := u0 + .3
				while u < u1 - .2:
					var c := Color(pk(TINTE)); for j in 2 + int(rn() * 2): m("piegato", u, d - .2, y + j * .1, c.lightened(.1 * j))
					u += .55
	box(-L / 2, L / 2, 0, D * .5, H, H + .05, legno, legno.lightened(.1))
## manichino vestito: piedistallo, pantaloni, maglia, testa liscia
func _manichino() -> void:
	verso_giu(); var c := col("col", "#b8312f"); var z := D / 2; var pelle := Color("#e8dcc8"); var pa := Color(pk(["#2c3e66", "#3a3d44", "#c9b98e"])); cil(0, z, 0, .07, .48, Color("#c9ccd2"), 12)
	for s in [-.15, .15]: cil(s, z, .07, .2, .1, Color("#3a2a20"), 7); cil(s, z, .2, 1.35, .11, pa, 8, .17)
	cil(0, z, 1.3, 1.5, .3, pa, 9, .3); cil(0, z, 1.45, 2.2, .29, c, 9, .37); cil(0, z, 2.2, 2.32, .37, c, 9, .12); cil(0, z, 2.3, 2.45, .09, pelle, 7); cil(0, z, 2.42, 2.62, .12, pelle, 8, .18); cil(0, z, 2.62, 2.85, .18, pelle, 8, .07)
	for s: float in [-1.0, 1.0]: cil(s * .44, z, 1.75, 2.24, .1, c, 7, .12); cil(s * .46, z, 1.2, 1.76, .06, pelle, 6, .075)
## camerino: tre pareti, bastone, tenda a pieghe mezza aperta e specchio dentro
func _camerino() -> void:
	verso_giu(); var l := L / 2; var g := Color("#d9d2c3"); var H: float = TIPI.camerino; box(-l, l, 0, .08, 0, H, g); box(-l, -l + .08, 0, D, 0, H, g); box(l - .08, l, 0, D, 0, H, g); box(-.4, .4, .08, .1, .3, 2.3, Color("#c9b98e")); box(-.34, .34, .1, .11, .36, 2.24, Color("#bfe0ee"))
	box(-l, l, D - .1, D - .05, H - .1, H - .05, Color("#d9a441")); var n := 12; var t := Color("#9a2a4a"); var u1 := l * .45
	for i in n:
		var a0 := lerpf(-l + .08, u1, i / float(n)); var a1 := lerpf(-l + .08, u1, (i + 1) / float(n)); var w0 := D - (.14 if i % 2 else .02); var w1 := D - (.02 if i % 2 else .14)
		a.quad(P(a0, w0, .12), P(a1, w1, .12), P(a1, w1, H - .1), P(a0, w0, H - .1), W, t if i % 2 else t.darkened(.22))
func _tavoloScarpe() -> void:
	var l := L / 2; var g := Color("#e8e4da"); box(-l, l, 0, D, .0, .62, g.darkened(.12), g); box(-l, l, D * .0, D * .5, .62, 1.05, g.darkened(.08), g); var n := maxi(2, int(L / .62))
	for i in n:
		for j in 2:
			var c := Color(pk(["#f2f0ea", "#3a3d44", "#c0392b", "#3f74c4", "#d9a441", "#8a5a3a", "#5ab0b8"])); var u := -l + L * (i + .5) / n
			for s in [-.11, .11]: m("scarpa", u + s, D * (.75 if j == 0 else .26), .62 if j == 0 else 1.05, c, .25, Vector3.ONE * 1.1)
func _pouf() -> void: var c := Color("#8a5a3a"); cil(0, D / 2, 0, .6, minf(L, D) / 2, c, 12, -1.0, c.lightened(.15)); cil(0, D / 2, .6, .7, minf(L, D) / 2, c, 12, minf(L, D) / 2 - .1, c.lightened(.2))
func _specchio() -> void:
	var l := L / 2; var H: float = TIPI.specchio; var barb: bool = I.get("kind") == "parrucchiere"; var y0 := 1.15 if barb else .15
	box(-l, l, 0, .1, y0, H, Color("#c9a860")); box(-l + .09, l - .09, .1, .11, y0 + .1, H - .1, Color("#bfe0ee")); a.quad(P(-l * .5, .115, y0 + .2), P(-l * .25, .115, y0 + .2), P(l * .35, .115, H - .2), P(l * .1, .115, H - .2), W, Color("#eef8fc"))
	if barb: box(-l, l, 0, D, .95, 1.05, Color("#6b4a33"), Color("#8a6a48")); for i in 3: m(["flacone", "bottiglia", "lattina"][i], -l * .6 + i * .35, D * .6, 1.05, Color(["#e86aa0", "#3f8fd0", "#f0d040"][i]), 0, Vector3.ONE * .85)
func _lavatesta() -> void:
	verso_giu(); box(-L / 2, L / 2, 0, D * .35, 0, 1.2, Color("#eef0f2")); cil(0, D * .3, 1.0, 1.3, .35, Color("#eef0f2"), 10, .5, Color("#9fc4d4")); box(-.04, .04, .1, .3, 1.3, 1.55, Color("#b9bec6")); box(-.5, .5, D * .4, D * .9, .5, .72, Color("#2b2b2e"), Color("#4a4d53")); box(-.45, .45, D * .36, D * .46, .7, 1.35, Color("#3a3d42")); box(-.3, .3, D * .5, D * .8, 0, .5, Color("#8f969e"))

# ------------------------------------------------------------------ il resto
func _mazzo(u: float, w: float, y: float, r: float, C0: Array = ["#f4f1ea", "#f2b8cc", "#d8a8e0", "#fbe08a"]) -> void:
	cil(u, w, y, y + r * 2.2, r * .65, Color("#c9b98e"), 9, r, Color("#3a5a34"))
	for i in 9: var t := i * 2.4; var q := r * .28 * sqrt(i); m("fiore", u + cos(t) * q * 1.5, w + sin(t) * q * 1.5, y + r * 1.6 + .1 * (i % 3), Color(C0[i % C0.size()]), 0, Vector3(1.15, .9, 1.15))
func _vasoFiori() -> void: _mazzo(0, D / 2, 0, minf(L, D) * .36, it.get("colori", ["#e8473b", "#f2b632", "#f2b8cc", "#ffffff", "#a04ec0"]))
func _pianta() -> void:
	var r := minf(L, D) / 2; cil(0, D / 2, 0, .5, r * .42, Color("#b0603a"), 9, r * .58, Color("#4a3626")); var V0 := ["#3f7a34", "#54963f", "#2f6a2e", "#68a84a"]
	for i in 14:  # foglie piegate: su e poi in fuori, due facce
		var t := i * 2.4; var d := Vector3(cos(t), 0, sin(t)); var s := Vector3(-d.z, 0, d.x) * .13; var h := 1.1 + .55 * (i % 3) / 2.0; var k := r * (.95 if i % 3 == 0 else .7); var b := P(0, D / 2, .5); var q := b + d * k * .5 + Vector3(0, h * .75, 0); var e := b + d * k * 1.15 + Vector3(0, h * (.5 if i % 3 == 0 else .95), 0); var c := Color(V0[i % 4])
		for f: float in [1.0, -1.0]: var nn := Vector3(d.x * .3, .95, d.z * .3) * f; a.quad(b - s * .3, b + s * .3, q + s, q - s, nn, c); a.tri(q - s, q + s, e, nn, c.lightened(.12))
func _slot() -> void:
	var l := L / 2; var c := Color("#3a2f66"); box(-l, l, 0, D * .7, 0, 2.5, c); box(-l, l, 0, D, 0, 1.15, c.darkened(.1), Color("#c9ccd2")); box(-l + .08, l - .08, D * .7, D * .7 + .01, 1.3, 1.95, Color("#8fe8ff")); box(-l, l, D * .7, D * .7 + .06, 2.05, 2.5, Color("#ffcf3a"))
	for i in 3: box(-l + .18 + i * (L - .36) / 3, -l + .1 + (i + 1) * (L - .3) / 3, D * .7 + .01, D * .7 + .02, 1.4, 1.85, Color(["#ff5f6a", "#ffe08a", "#5cf08a"][i])); cil(-l + .25 + i * .3, D * .85, 1.15, 1.2, .07, Color(["#ff5f6a", "#ffcf3a", "#5cf08a"][i]), 7)
func _balilla() -> void:
	var l := L / 2; var g := Color("#7a4a2a"); var H: float = TIPI.balilla; box(-l, l, 0, .1, .8, H, g); box(-l, l, D - .1, D, .8, H, g); box(-l, -l + .1, 0, D, .8, H, g); box(l - .1, l, 0, D, .8, H, g); box(-l, l, 0, D, .8, 1.12, g, Color("#3a9a48")); box(-.02, .02, .1, D - .1, 1.12, 1.13, Color.WHITE)
	for x in [-l + .05, l - .2]: for w in [.05, D - .2]: box(x, x + .15, w, w + .15, 0, .8, g.darkened(.25))
	for i in range(1, 8):
		var u := -l + L * i / 8; box(u - .02, u + .02, -.25 if i % 2 else 0.0, D if i % 2 else D + .25, H - .08, H - .04, Color("#d5d9dd"))
		for j in 3: var w := D * (.25 + j * .25); box(u - .05, u + .05, w - .06, w + .06, 1.15, H + .04, Color("#c8402f") if i % 2 else Color("#3f74c4"))
func _cucina() -> void:
	var l := L / 2; box(-l, l, 0, D, 0, 1.55, Color("#c3c8ce"), Color("#8f969e")); var n := maxi(2, int(L / 1.1))
	for i in n: var u := -l + L * (i + .5) / n; cil(u, D * .5, 1.55, 1.6, .36, Color("#26282c"), 10); box(u - .4, u + .4, D, D + .02, .35, 1.15, Color("#3a3d42")); box(u - .35, u + .35, D, D + .05, 1.22, 1.28, Color("#e8ecef")); if i % 2 == 0: cil(u, D * .5, 1.6, 2.0, .32, Color("#d5d9dd"), 10, -1.0, Color("#c8502f"))
func _lavello() -> void: box(-L / 2, L / 2, 0, D, 0, 1.4, Color("#e6e8ea"), Color("#d5d9dd")); box(-L * .32, L * .32, D * .25, D * .85, 1.4, 1.405, Color("#8fb4c4")); box(-.04, .04, .06, .12, 1.4, 1.75, Color("#8f969e")); box(-.04, .04, .06, D * .45, 1.7, 1.76, Color("#8f969e"))
func _scatole() -> void:
	var nx := maxi(1, int(L / .8)); var nz := maxi(1, int(D / .8))
	for i in nx:
		for j in nz:
			if rn() < .15: continue
			for k in 1 + int(rn() * 2.4) if j == 0 else 1: var u := -L / 2 + .4 + i * .8; var w := .4 + j * .8; var c := Color(pk(["#c9a574", "#b08c5e", "#d9c09a"])); var y := k * .55; box(u - .35, u + .35, w - .35, w + .35, y, y + .54, c, c.lightened(.1)); a.quad(P(u - .06, w - .35, y + .545), P(u + .06, w - .35, y + .545), P(u + .06, w + .35, y + .545), P(u - .06, w + .35, y + .545), Vector3.UP, Color("#e8dcc0"))
func _wc() -> void: verso_giu(); var b := Color("#f4f6f7"); box(-L / 2, L / 2, 0, D * .28, .5, 1.35, b); cil(0, D * .62, 0, .72, L * .28, b, 10, L * .42, Color("#c9dfe6"))
