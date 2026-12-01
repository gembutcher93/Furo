extends Node2D
## Mappa di Ozieri da data/mappa.json (generato da tools/converti_mappa.mjs).
## Aree, acque e ferrovie si costruiscono subito (sono poche); strade ed edifici a blocchi da 250 m,
## caricati solo intorno a chi si segue (`segui`).

const K := 20.0  # mezzi metri -> pixel (40 px/m)
const RAGGIO := 1  # blocchi caricati intorno: 3x3 = 750 m

# palette della web app (core.js: AREA_COL, ROADCOL, ROOFS)
const AREA_COL := {10: "#6f7a3c", 11: "#a39e92", 12: "#9fae5c", 0: "#3f7fa6", 1: "#86aa55", 2: "#3d6a33", 3: "#b8a660",
	4: "#a39d92", 5: "#5f9e48", 6: "#7d7d7a", 7: "#8d9c6e", 8: "#55b9da", 9: "#b3ad9a", 13: "#c4b9a4"}
const AREA_Z := {9: 0, 13: 1, 12: 2, 3: 2, 10: 3, 11: 3, 1: 4, 2: 5, 7: 6, 4: 7, 6: 8, 5: 9, 0: 10, 8: 11}
const PRIO := {"motorway": 7, "trunk": 7, "footway": 0, "path": 0, "cycleway": 0, "steps": 0, "track": 1, "service": 2,
	"pedestrian": 3, "living_street": 4, "residential": 4, "unclassified": 4, "tertiary_link": 5, "tertiary": 5,
	"secondary_link": 6, "secondary": 6, "primary_link": 7, "primary": 7}
const ROAD_COL := ["#d4c6a4", "#ad8f60", "#4a4c51", "#c9b795", "#3f4146", "#3c3e43", "#393b40", "#36383d"]
const ROOFS := ["#b5583a", "#a24c33", "#c06a43", "#9c5a3e", "#b8714e", "#a8452f", "#b9633f", "#97503a"]

var segui: Node2D
var _dati: Dictionary
var _blocco: float
var _caricati := {}       # "cx,cy" -> Node2D
var _coda: Array[String] = []
var _centro := Vector2i(1 << 30, 0)

func _ready() -> void:
	_dati = JSON.parse_string(FileAccess.get_file_as_string("res://data/mappa.json"))
	_blocco = _dati.blocco * K
	_costruisci_fissi()

func _process(_dt: float) -> void:
	if not segui:
		return
	var c := Vector2i(floori(segui.global_position.x / _blocco), floori(segui.global_position.y / _blocco))
	if c != _centro:
		var primo := _centro.x == 1 << 30
		_centro = c
		_aggiorna_blocchi(primo)
	if not _coda.is_empty():  # un blocco nuovo per fotogramma, così non scatta
		_crea_blocco(_coda.pop_back())

## carica subito i blocchi intorno a `pos` (dopo un teletrasporto)
func carica_intorno(pos: Vector2) -> void:
	_centro = Vector2i(floori(pos.x / _blocco), floori(pos.y / _blocco))
	_aggiorna_blocchi(true)

func _aggiorna_blocchi(subito: bool) -> void:
	var voluti := {}
	for dy in range(-RAGGIO, RAGGIO + 1):
		for dx in range(-RAGGIO, RAGGIO + 1):
			voluti["%d,%d" % [_centro.x + dx, _centro.y + dy]] = true
	for k in _caricati.keys():
		if not voluti.has(k):
			_caricati[k].queue_free()
			_caricati.erase(k)
	_coda.clear()
	for k in voluti:
		if not _caricati.has(k):
			if subito: _crea_blocco(k)
			else: _coda.append(k)

static func _punti(a: Array, da: int) -> PackedVector2Array:
	var p := PackedVector2Array()
	p.resize((a.size() - da) >> 1)
	for i in p.size():
		p[i] = Vector2(a[da + 2 * i], a[da + 2 * i + 1]) * K
	return p

# ---------- geometria accumulata: un solo array di triangoli (una draw call) per strato e per gruppo ----------
class Mesh2:
	var z: int
	var pts := PackedVector2Array()
	var idx := PackedInt32Array()
	var col := PackedColorArray()

	func poligono(p: PackedVector2Array, c: Color) -> void:
		var tri := Geometry2D.triangulate_polygon(p)
		if tri.is_empty():
			return
		var base := pts.size()
		pts.append_array(p)
		for i in tri: idx.append(base + i)
		for i in p.size(): col.append(c)

	## linea larga `w` con giunti ed estremi tondi
	func linea(p: PackedVector2Array, c: Color, w: float) -> void:
		if p.size() < 2:
			return
		var polys := Geometry2D.offset_polyline(p, w * 0.5, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND)
		# il contorno esterno è il primo; i buchi (strade ad anello) hanno il verso opposto
		var verso := Geometry2D.is_polygon_clockwise(polys[0]) if polys.size() else false
		for q in polys:
			if Geometry2D.is_polygon_clockwise(q) == verso:
				poligono(q, c)

	func nodo(spost := Vector2.ZERO, tinta := Color(0, 0, 0, 0)) -> Node2D:
		var n := Node2D.new()
		n.z_index = z
		var a := pts
		var i := idx
		var c := col if tinta.a == 0 else PackedColorArray([tinta])
		n.draw.connect(func():
			n.draw_set_transform(spost)
			RenderingServer.canvas_item_add_triangle_array(n.get_canvas_item(), i, a, c))
		return n

static func _mesh(gruppi: Dictionary, k: Variant, z: int) -> Mesh2:
	if not gruppi.has(k):
		gruppi[k] = Mesh2.new()
		gruppi[k].z = z
	return gruppi[k]

# ---------- aree, acque, ferrovie: sempre caricate, a gruppi da 1 km (Godot scarta da solo quelli fuori schermo) ----------
func _costruisci_fissi() -> void:
	var g := {}
	var cella := func(p: PackedVector2Array) -> String: return "%d,%d" % [floori(p[0].x / 40000.0), floori(p[0].y / 40000.0)]
	for a in _dati.aree:
		var p := _punti(a, 1)
		var t := int(a[0])
		_mesh(g, "a%d|%s" % [t, cella.call(p)], -60 + AREA_Z[t]).poligono(p, Color(AREA_COL[t]))
	for w in _dati.acque:
		var p := _punti(w, 1)
		if p.size() < 2: continue
		var t := int(w[0])
		var m := _mesh(g, "w|" + cella.call(p), -45)
		if t == 2: m.linea(p, Color("#2f5e2a"), 4.8 * Furo.M)  # filari e siepi
		else: m.linea(p, Color("#4a86ad"), (8.0 if t == 1 else 2.4) * Furo.M)
	for r in _dati.ferrovie:
		var p := _punti(r, 1)
		if p.size() < 2: continue
		var c: String = cella.call(p)
		_mesh(g, "r1|" + c, -32).linea(p, Color("#6c6158"), 3.4 * Furo.M)
		_mesh(g, "r2|" + c, -31).linea(p, Color("#c3c6cc"), 1.8 * Furo.M)
		_mesh(g, "r3|" + c, -30).linea(p, Color("#6c6158"), 1.3 * Furo.M)
	for m in g.values():
		if m.idx.size(): add_child(m.nodo())

# ---------- blocchi: strade ed edifici con collisioni ----------
func _crea_blocco(k: String) -> void:
	var root := Node2D.new()
	root.name = k
	_caricati[k] = root
	add_child(root)
	var b: Dictionary = _dati.blocchi.get(k, {})
	if b.is_empty():
		return
	var g := {}
	var marc := _mesh(g, "m", -29)
	var cord := _mesh(g, "c", -28)
	var righe := PackedVector2Array()
	for s in b.s:
		var cls: String = _dati.classi[int(s[0])]
		var pr: int = PRIO.get(cls, 2)
		var w: float = _dati.larghezze_m[int(s[0])] * Furo.M
		var p := _punti(s, 2)
		# marciapiede (+2,2 m) e cordolo (+0,6 m) come nella web app
		if int(s[1]) and pr >= 2 and cls != "pedestrian":
			marc.linea(p, Color("#aaa69c"), w + 2.2 * Furo.M)
			cord.linea(p, Color("#8d897f"), w + 0.6 * Furo.M)
		_mesh(g, pr, -27 + pr).linea(p, Color(ROAD_COL[pr]), w)
		if pr >= 4 and w >= 6.0 * Furo.M:
			_tratteggio(righe, p)
	for m in g.values():
		if m.idx.size(): root.add_child(m.nodo())
	if righe.size():
		var n := Node2D.new()
		n.z_index = -18
		n.draw.connect(func(): n.draw_multiline(righe, Color(0.94, 0.91, 0.78, 0.75), 0.25 * Furo.M))
		root.add_child(n)
	# edifici: ombra spostata in basso a destra (luce da in alto a sinistra), tetto, bordo
	var tetti := Mesh2.new()
	tetti.z = 5
	var seg := PackedVector2Array()
	var n_ed := 0
	for e in b.e:
		var p := _punti(e, 1)
		var prima := tetti.pts.size()
		tetti.poligono(p, Color(ROOFS[(hash(k) + n_ed) % ROOFS.size()] if int(e[0]) != 1 else "#8f8a80"))
		if tetti.pts.size() == prima:
			continue
		for i in p.size():
			seg.append(p[i]); seg.append(p[(i + 1) % p.size()])
		n_ed += 1
	if n_ed == 0:
		return
	var ombra := tetti.nodo(Vector2(1.2, 1.6) * Furo.M, Color(0, 0, 0, 0.28))
	ombra.z_index = 4
	root.add_child(ombra)
	var t := tetti.nodo()
	t.draw.connect(func(): t.draw_multiline(seg, Color(0.2, 0.09, 0.05, 0.6), 0.3 * Furo.M))
	root.add_child(t)
	var corpo := StaticBody2D.new()
	var forma := CollisionShape2D.new()
	var sh := ConcavePolygonShape2D.new()
	sh.segments = seg
	forma.shape = sh
	corpo.add_child(forma)
	root.add_child(corpo)

## mezzeria tratteggiata: aggiunge i segmenti a `out`
static func _tratteggio(out: PackedVector2Array, p: PackedVector2Array) -> void:
	var pieno := 2.8 * Furo.M
	var passo := 6.4 * Furo.M
	var d := 0.0
	for i in range(1, p.size()):
		var a := p[i - 1]
		var l := a.distance_to(p[i])
		var dir := (p[i] - a) / maxf(l, 0.001)
		var t := fposmod(-d, passo)
		while t < l:
			out.append(a + dir * t)
			out.append(a + dir * minf(t + pieno, l))
			t += passo
		d += l
