class_name Studio
extends Node2D
## Interno dello studio Podere 173, dalla planimetria di interior.js (STUDIO_INT).
## Coordinate della planimetria: 1 unità = 0,0388 m. In alto a sinistra il laboratorio con il bagno accessibile,
## in basso la sala d'attesa con la reception di Aldo; la doppia porta è sul muro in fondo.

const K := 0.388 * 0.1 * Furo.M  # unità della planimetria -> pixel

# [x0, y0, x1, y1] nella planimetria della web app
const PAVIMENTI := [[[178, 275, 460, 852], "#c9c6bf"], [[178, 862, 460, 1162], "#6b4a33"], [[178, 275, 332, 462], "#e4e7ea"]]
const MURI := [[178, 456, 332, 464], [326, 275, 334, 400], [178, 384, 250, 390], [178, 848, 332, 862], [402, 848, 460, 862]]
const ARREDI := [
	[[202, 303, 228, 339], "#f4f4f2", "WC"], [[275, 300, 311, 323], "#f4f4f2", "WC accessibile"],
	[[428, 318, 460, 428], "#8a6a48", "Madia"], [[434, 436, 460, 474], "#dfe3e6", "Lavandino"],
	[[178, 508, 296, 552], "#2b2b30", "Postazione Gem"], [[424, 546, 460, 670], "#2b2b30", "Postazione Vicky"],
	[[178, 810, 292, 852], "#2b2b30", "Postazione Luca"],
	[[440, 498, 462, 542], "#7c7f86", ""], [[178, 573, 200, 612], "#7c7f86", ""], [[178, 740, 200, 786], "#7c7f86", ""],
	[[410, 866, 456, 910], "#d9dde2", "Frigo"], [[214, 900, 300, 990], "#a07a52", "Reception"],
	[[178, 1003, 210, 1078], "#5a4030", "Libri"], [[178, 1085, 220, 1158], "#7c7f86", "Dispensa"],
	[[412, 925, 462, 1078], "#2b2b30", "Divano"], [[428, 1118, 460, 1158], "#9fd3e6", "Teca"]]
# colleghi (persone vere, solo in positivo): segnaposto finché non arrivano i loro disegni
const COLLEGHI := [["Vicky", 405, 600, "#121212"], ["Luca", 237, 790, "#161616"], ["Aldo", 257, 1005, "#2b2b30"]]
const PORTA_X := 337.0

var larghezza := (460 - 178) * K
var altezza := (1162 - 275) * K
var ingresso := _p(366, 1120)

static func _p(x: float, y: float) -> Vector2:
	return Vector2(x - 178, y - 275) * K

static func _r(q: Array) -> Rect2:
	var a := _p(q[0], q[1])
	return Rect2(a, _p(q[2], q[3]) - a)

func _ready() -> void:
	z_index = -10  # pavimento: Gem e i colleghi ci camminano sopra
	var corpo := StaticBody2D.new()
	add_child(corpo)
	var solido := func(r: Rect2) -> void:
		var c := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = r.size
		c.shape = sh
		c.position = r.get_center()
		corpo.add_child(c)
	for q in MURI: solido.call(_r(q))
	for a in ARREDI: solido.call(_r(a[0]))
	var t := 0.3 * Furo.M
	var porta := _porta()
	solido.call(Rect2(-t, -t, t, altezza + 2 * t))
	solido.call(Rect2(larghezza, -t, t, altezza + 2 * t))
	solido.call(Rect2(0, -t, larghezza, t))
	solido.call(Rect2(0, altezza, porta.x, t))
	solido.call(Rect2(porta.y, altezza, larghezza - porta.y, t))
	for c in COLLEGHI:
		var n := Node2D.new()
		n.position = _p(c[1], c[2])
		n.draw.connect(func():
			n.draw_circle(Vector2(0.05, 0.05) * Furo.M, 0.3 * Furo.M, Color(0, 0, 0, 0.3))
			n.draw_circle(Vector2.ZERO, 0.28 * Furo.M, Color(c[3]))
			n.draw_circle(Vector2.ZERO, 0.13 * Furo.M, Color("#c99c7a"))
			n.draw_string(ThemeDB.fallback_font, Vector2(-0.6 * Furo.M, -0.45 * Furo.M), c[0], HORIZONTAL_ALIGNMENT_CENTER, 1.2 * Furo.M, 16, Color.WHITE))
		add_child(n)

## estremi x della doppia porta sul muro in fondo
func _porta() -> Vector2:
	var cx := _p(PORTA_X, 0).x
	return Vector2(cx - 2.2 * Furo.M, cx + 2.2 * Furo.M)

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2(-100, -100) * Furo.M, Vector2(200, 200) * Furo.M), Color("#1b1714"))  # buio intorno
	draw_rect(Rect2(-0.3 * Furo.M, -0.3 * Furo.M, larghezza + 0.6 * Furo.M, altezza + 0.6 * Furo.M), Color("#e7e2d6"))
	for f in PAVIMENTI: draw_rect(_r(f[0]), Color(f[1]))
	for q in MURI: draw_rect(_r(q), Color("#e7e2d6"))
	for a in ARREDI:
		var r := _r(a[0])
		draw_rect(Rect2(r.position + Vector2(0.08, 0.1) * Furo.M, r.size), Color(0, 0, 0, 0.25))
		draw_rect(r, Color(a[1]))
		if a[2] != "":
			draw_string(font, r.get_center() + Vector2(-r.size.x / 2, 6), a[2], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14,
				Color.WHITE if Color(a[1]).get_luminance() < 0.5 else Color("#2a2118"))
	var porta := _porta()
	draw_rect(Rect2(porta.x, altezza - 0.1 * Furo.M, porta.y - porta.x, 0.4 * Furo.M), Color("#3a2a20"))
	draw_line(Vector2((porta.x + porta.y) / 2, altezza - 0.1 * Furo.M), Vector2((porta.x + porta.y) / 2, altezza + 0.3 * Furo.M), Color("#c9a26a"), 3)
	draw_string(font, Vector2(0, -0.6 * Furo.M), "Studio Podere 173", HORIZONTAL_ALIGNMENT_CENTER, larghezza, 22, Color("#f2b632"))

## il giocatore è uscito dalla porta?
func fuori(p: Vector2) -> bool:
	return p.y > altezza + 0.2 * Furo.M
