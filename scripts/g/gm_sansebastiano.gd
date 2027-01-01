extends "res://scripts/g/gl_audio.gd"
## sansebastiano.js (0.32): piazza San Sebastiano, la fermata dei pullman (docs/riferimenti/san-sebastiano-*.jpg, solo per capire dove).
## Il palazzo che nei dati OSM stava qui non esiste: lo toglie data/correzioni.json ("sseb-palazzo"), al suo posto il piazzale
## asfaltato ("sseb-piazzale"). Qui: i pullman di linea blu fermi (senza scritte né loghi, fanno da ostacolo) e la pensilina
## della fermata a fianco del supermercato (neutra, senza nome). Posizioni in data/oggetti.json.

var SSEB_BUS: Array = []  # {x, y, a, hl, hw} in px; 12 m × 2,55 m
var SSEB_SCUOLA: Array = []  # 0.14.3: scuolabus gialli nel cortile sotto la piazza
var SSEB_PENS := {}

func dopo_core() -> void:
	super()
	for b in P("sseb.pullman"): SSEB_BUS.append({x = b[0] * PXM, y = b[1] * PXM, a = deg_to_rad(b[2]), hl = 60.0, hw = 12.8, solo2d = true})
	var s: Array = P("sseb.pensilina"); SSEB_PENS = {x = s[0] * PXM, y = s[1] * PXM, a = deg_to_rad(s[2]), hl = s[3] * PXM / 2, hw = s[4] * PXM / 2 if s.size() > 4 else 14.0}  # 0.14.3: 20 × 6 m
	for b in P("sseb.scuolabus"): SSEB_SCUOLA.append({x = b[0] * PXM, y = b[1] * PXM, a = deg_to_rad(b[2]), hl = 33.0, hw = 10.8, solo2d = true, c = "#f0b81c"}); add_solid(box_poly(SSEB_SCUOLA[-1].x, SSEB_SCUOLA[-1].y, SSEB_SCUOLA[-1].a, 33.0, 10.8))
	for b in SSEB_BUS: add_solid(box_poly(b.x, b.y, b.a, b.hl, b.hw))
	# i pali della pensilina (sotto si passa)
	for p in sseb_pali(): add_solid(box_poly(p.x, p.y, SSEB_PENS.a, 2, 2))
## pali della pensilina (px): due file, uno ogni 4-5 m
func sseb_pali() -> Array[Vector2]:
	var S := SSEB_PENS; var out: Array[Vector2] = []; var n := maxi(1, roundi(S.hl * 2 / 46))
	for i in n + 1: for sg: float in [-1.0, 1.0]: out.append(Vector2(S.x, S.y) + Vector2(lerpf(-S.hl + 6, S.hl - 6, float(i) / n), sg * (S.hw - 5)).rotated(S.a))
	return out

## pullman visto dall'alto: blu, tetto chiaro con le botole e il condizionatore, parabrezza scuro davanti
func draw_pullman(g: Ctx, b: Dictionary) -> void:
	g.save(); g.translate(b.x, b.y); g.rotate(b.a); var L: float = b.hl; var W: float = b.hw
	g.fill_style = "rgba(0,0,0,.3)"; g.fill_rect(-L + 6, -W + 7, 2 * L, 2 * W)
	g.fill_style = b.get("c", "#1f4f9c"); g.begin_path(); g.round_rect(-L, -W, 2 * L, 2 * W, 5); g.fill(); g.stroke_style = "#0e2b5a"; g.line_width = 1.2; g.stroke()
	g.fill_style = "#e4e8ee"; g.begin_path(); g.round_rect(-L + 10, -W + 3, 2 * L - 18, 2 * W - 6, 4); g.fill()
	g.fill_style = "#c3c9d2"; g.fill_rect(-14, -7, 26, 14); g.fill_style = "#9aa2ad"
	for u in [-40, 26]: g.fill_rect(u, -5, 10, 10)
	g.fill_style = "#1b2430"; g.fill_rect(L - 8, -W + 2, 6, 2 * W - 4); g.fill_style = "rgba(160,200,230,.35)"; g.fill_rect(L - 7, -W + 3, 2, 2 * W - 6)
	g.fill_style = "#1b2430"
	for sg in [-1, 1]: g.fill_rect(L - 4, sg * (W + 2) - 1.5, 4, 3)  # specchietti
	g.fill_style = "#14335f"; g.fill_rect(-L, -W, 4, 2 * W); g.restore()
## la pensilina: tetto in vetro fumé con la struttura grigia, panca sotto; quando ci sei sotto diventa trasparente
var _sseb3 := [{solo2d = true}, {solo2d = true}]
func _sotto_pensilina() -> bool:
	var s := SSEB_PENS; var u: float = player.x - s.x; var v: float = player.y - s.y
	return not player.in_car and absf(u * cos(s.a) + v * sin(s.a)) < s.hl + 4 and absf(-u * sin(s.a) + v * cos(s.a)) < s.hw + 4
func draw_pensilina(g: Ctx, top: bool) -> void:
	var s := SSEB_PENS; g.save(); g.translate(s.x, s.y); g.rotate(s.a)
	if not top: g.fill_style = "#6e5b45"; g.fill_rect(-s.hl + 10, -s.hw + 5, 2 * s.hl - 20, 6); g.restore(); return
	var under := _sotto_pensilina()
	g.global_alpha = .35 if under else 1.0; g.fill_style = "rgba(0,0,0,.22)"; g.fill_rect(-s.hl + 5, -s.hw + 6, 2 * s.hl, 2 * s.hw)
	g.fill_style = "rgba(70,90,100,.75)"; g.fill_rect(-s.hl, -s.hw, 2 * s.hl, 2 * s.hw); g.stroke_style = "#8d949a"; g.line_width = 2.5; g.stroke_rect(-s.hl, -s.hw, 2 * s.hl, 2 * s.hw)
	g.line_width = 1.2; var x: float = -s.hl + 18
	while x < s.hl: g.begin_path(); g.move_to(x, -s.hw); g.line_to(x, s.hw); g.stroke(); x += 18
	g.fill_style = "#2a6fd0"; g.fill_rect(s.hl - 12, -s.hw - 7, 10, 7); g.fill_style = "#fff"; g.font("900 6px sans-serif"); g.text_align = 1; g.text_baseline = 1; g.fill_text("BUS", s.hl - 7, -s.hw - 3.5)
	g.global_alpha = 1; g.restore()
func _sseb_vicino() -> bool: return not INT and not SSEB_PENS.is_empty() and absf(SSEB_PENS.x - cam_x) <= 2500 and absf(SSEB_PENS.y - cam_y) <= 2500
func osp_draw(x: Ctx) -> void:
	super(x)
	if not _sseb_vicino(): return
	statico(x, _sseb3[0], Z_MEZZO, _quadro(SSEB_PENS.x, SSEB_PENS.y, 150), draw_pensilina.bind(false))
	for b in SSEB_BUS + SSEB_SCUOLA: statico(x, b, Z_MEZZO, _quadro(b.x, b.y, 75), draw_pullman.bind(b))
func osp_draw_top(x: Ctx) -> void:
	super(x)
	if _sseb_vicino(): statico(x, _sseb3[1], Z_MEZZO, _quadro(SSEB_PENS.x, SSEB_PENS.y, 150), draw_pensilina.bind(true), _sotto_pensilina())
