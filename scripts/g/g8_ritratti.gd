extends "res://scripts/g/g7_ospedale.gd"
## ritratti.js della web app: ritratti dei dialoghi disegnati in vettoriale da data/ritratti.json, quattro espressioni
## (normale, ride, arrabbiato, sorpreso). Chi parla a sinistra con nome e soprannome, l'altro a destra scurito.
## Se c'è assets/ritratti/<id>_<espressione>.png (512×512) si usa quello al posto del disegno.

var RIT: Dictionary
const ESPR := ["normale", "ride", "arrabbiato", "sorpreso"]
const RSZ := 256
var rit_atlas: Tela
var rpng := {}
var por_cur = null
var por_last = null

func dopo_core() -> void:
	super()
	RIT = JSON.parse_string(FileAccess.get_file_as_string("res://data/ritratti.json"))
func attach_moduli() -> void:
	super()
	rit_atlas = Tela.nuova(tele, 2048, 2048); rit_atlas.come_atlante(RSZ, RSZ)
func fine_render_moduli() -> void:
	super()
	rit_atlas.fine_fotogramma()

static func hex6(c) -> String:
	if c == null or c == "": return "#888888"
	var s: String = c
	if s.length() == 4: return "#" + s[1] + s[1] + s[2] + s[2] + s[3] + s[3]
	return s
func shc(c, k: float) -> Color: return Ctx.shade(hex6(c), k)
func rit_desc(id: String):
	if id == "tu": return player_desc()
	var d = RIT.personaggi.get(id)
	if d == null: return null
	if not d.has("base"): return d
	var b: Dictionary = rit_desc(d.base); var o: Dictionary = b.duplicate(true)
	for k in d:
		if k == "base": continue
		if d[k] is Dictionary and b.get(k) is Dictionary: var m: Dictionary = b[k].duplicate(); m.merge(d[k], true); o[k] = m
		else: o[k] = d[k]
	return o
func player_desc() -> Dictionary:
	var L: Dictionary = player.look
	var hs: String = jv(L, "hs", _arr(L, "style", HAIRSTYLES, "corti")); var hair: String = jv(L, "hairHex", _arr(L, "hair", HAIRCOLS, "#1a1410")); var top: String = jv(L, "top", "maglietta")
	var seg: Array = []
	if L.get("septum"): seg.append("setto")
	if L.get("nose"): seg.append("naso")
	if L.get("lip"): seg.append("labbro")
	if L.get("plugs"): seg.append("dilatatori")
	if L.get("forehead"): seg.append("fronteTattoo")
	return {nome = player.name if player.name != "" else "Tu", sfondo = ["#1f3a44", "#0b161a"], sesso = L.get("sex", "m"), viso = "ovale", pelle = jv(L, "skinHex", _arr(L, "skin", SKINS, SKINS[1])),
		capelli = {stile = hs, colore = hair}, barba = {tipo = L.beard, colore = hair} if L.get("beard") else null, occhiali = {tipo = "sottili", colore = "#111"} if L.get("glasses") else null, segni = seg, maschera = bool(L.get("mask", false)),
		vestiti = {tipo = {felpa = "felpa", giubbotto = "giubbotto", cappotto = "giubbotto", canotta = "canotta"}.get(top, "maglietta"), colore = jv(L, "shirtHex", _arr(L, "shirt", CLOTHES, "#444"))}, spalle = jv(L, "width", 1.0)}
func rit_id(k: String): return RIT.parlanti.get(k)
func rit_name(k: String) -> String:
	var id = rit_id(k); var d = rit_desc(id) if id else null; var nm := speaker_name(k)
	return nm + " · " + d.soprannome if d and d.get("soprannome") else nm

# ------------------------------------------------------------------ immagine del ritratto: [texture, regione]
func rit_image(id: String, ex: String) -> Array:
	if id != "tu":
		for e in (["normale"] if ex == "normale" else [ex, "normale"]):
			var k: String = id + "_" + e
			if not rpng.has(k):
				var path := "res://assets/ritratti/" + k + ".png"
				rpng[k] = load(path) if ResourceLoader.exists(path) else null
			if rpng[k]: return [rpng[k], Rect2(Vector2.ZERO, rpng[k].get_size())]
	var d = rit_desc(id)
	if d == null: return []
	var key: String = id + "|" + ex + ("|" + look_key(player.look) if id == "tu" else "")
	var i := rit_atlas.trova(key)
	if i < 0: i = rit_atlas.aggiungi(key, func(g: Ctx) -> void: g.scale(RSZ / 128.0, RSZ / 128.0); paint_rit(g, d, ex))
	return [rit_atlas.get_texture(), rit_atlas.rect_di(i)]

func paint_rit(g: Ctx, d: Dictionary, ex: String) -> void:
	var E := func(x: float, y: float, rx: float, ry: float, col, r := 0.0) -> void: g.begin_path(); g.ellipse(x, y, rx, ry, r, 0, 6.2832); g.fill_style = col; g.fill()
	var S: float = d.get("spalle", 1.0); var fem: bool = d.get("sesso") == "f"; var sk := hex6(d.get("pelle", "#e2b48f")); var skD := shc(sk, -.2); var skL := shc(sk, .14)
	var seg := {}
	for s in d.get("segni", []): seg[s] = true
	var hair: Dictionary = d.get("capelli") if d.get("capelli") else {stile = "corti", colore = "#222"}; var hc := hex6(hair.colore); var hs: String = hair.stile
	var browC = hex6(d.sopracciglia.colore) if d.get("sopracciglia") and d.sopracciglia.get("colore") else ("#5a3a26" if hs == "pelato" or hs == "rasato" else shc(hc, -.1))
	var fw: Array = {ovale = [25, 31], tondo = [27, 29], squadrato = [27, 30], lungo = [23, 33], magro = [22, 31]}.get(d.get("viso", "ovale"), [25, 31])
	var cx := 64.0; var cy := 58.0; var rx: float = fw[0] * (.93 if fem else 1.0); var ry: float = fw[1] * (.95 if fem else 1.0); var ey := cy - 1; var exo := rx * .44; var my := cy + ry * .6
	var bg: Array = d.get("sfondo", ["#333", "#111"]); var gr := Ctx.linear(0, 0, 0, 128); gr.add_color_stop(0, hex6(bg[0])); gr.add_color_stop(1, hex6(bg[1])); g.fill_style = gr; g.fill_rect(0, 0, 128, 128)
	var rg := Ctx.radial(30, 20, 4, 30, 20, 90); rg.add_color_stop(0, "rgba(255,240,215,.16)"); rg.add_color_stop(1, "rgba(255,240,215,0)"); g.fill_style = rg; g.fill_rect(0, 0, 128, 128)
	if not d.get("maschera"):
		if hs == "lunghiLisci" or hs == "lunghiMossi":
			g.fill_style = shc(hc, -.08); g.begin_path(); g.move_to(cx - rx - 5, cy - 8); g.quadratic_curve_to(cx - rx - 10, cy + 40, cx - rx - 2, cy + 64); g.line_to(cx + rx + 2, cy + 64); g.quadratic_curve_to(cx + rx + 10, cy + 40, cx + rx + 5, cy - 8); g.fill()
		if hs == "ricci" or hs == "afro":
			var R := rx + 10 if hs == "afro" else rx + 4
			for k in 18:
				var a := PI * .92 + k / 17.0 * PI * 1.16; E.call(cx + cos(a) * R, cy - 4 + sin(a) * (ry * .9) + 8, 6.5, 6.5, hc if k % 2 else shc(hc, .08))
		if hs == "caschetto": E.call(cx, cy - 2, rx + 7, ry + 3, shc(hc, -.06))
	var v: Dictionary = d.get("vestiti") if d.get("vestiti") else {tipo = "maglietta", colore = "#444"}; var vc := hex6(v.colore); var va = hex6(v.accento) if v.get("accento") else shc(vc, .25)
	var L0 := cx - 56 * S; var R0 := cx + 56 * S
	E.call(cx, cy + ry + 2, 9, 10, skD); g.fill_style = skD; g.fill_rect(cx - 9, cy + ry - 8, 18, 18)
	var bust := func(col) -> void:
		g.begin_path(); g.move_to(L0, 128); g.quadratic_curve_to(cx - 50 * S, cy + ry + 4, cx, cy + ry + 1); g.quadratic_curve_to(cx + 50 * S, cy + ry + 4, R0, 128); g.close_path(); g.fill_style = col; g.fill()
	var t: String = v.tipo; var nY := cy + ry + 2
	if t == "canotta":
		bust.call(sk); g.fill_style = vc; g.begin_path(); g.move_to(cx - 24 * S, 128); g.line_to(cx - 18 * S, nY + 4); g.line_to(cx - 12, nY + 6); g.quadratic_curve_to(cx, nY + 16, cx + 12, nY + 6); g.line_to(cx + 18 * S, nY + 4); g.line_to(cx + 24 * S, 128); g.fill()
	elif t == "scialle":
		bust.call(va); g.fill_style = vc; g.begin_path(); g.move_to(L0 - 4, 128); g.quadratic_curve_to(cx - 52 * S, nY, cx, nY - 2); g.quadratic_curve_to(cx + 52 * S, nY, R0 + 4, 128); g.line_to(cx + 20, 128); g.line_to(cx, nY + 20); g.line_to(cx - 20, 128); g.fill()
		g.stroke_style = shc(vc, .2); g.line_width = 1
		var xx := cx - 18
		while xx < cx + 20: g.begin_path(); g.move_to(xx, nY + 20 + absf(xx - cx) * .9); g.line_to(xx, nY + 26 + absf(xx - cx) * .9); g.stroke(); xx += 4
	else:
		bust.call(vc)
		if t == "maglietta" or t == "jersey" or t == "maglione" or t == "felpa":
			E.call(cx, nY + 1, 12, 5, skD)
			if t == "jersey":
				g.stroke_style = va; g.line_width = 3; g.begin_path(); g.ellipse(cx, nY + 1, 13, 6, 0, 0, PI); g.stroke()
				g.line_width = 4
				for s: int in [-1, 1]: g.begin_path(); g.move_to(cx + s * 44 * S, 108); g.line_to(cx + s * 50 * S, 124); g.stroke()
			if t == "maglione":
				g.stroke_style = shc(vc, .12); g.line_width = 2
				for k in 5: g.begin_path(); g.move_to(cx - 34 + k * 17, nY + 12); g.line_to(cx - 36 + k * 17, 128); g.stroke()
				g.stroke_style = shc(vc, .18); g.line_width = 3; g.begin_path(); g.ellipse(cx, nY + 1, 13, 6, 0, 0, PI); g.stroke()
			if t == "felpa":
				g.stroke_style = shc(vc, .15); g.line_width = 4; g.begin_path(); g.ellipse(cx, nY + 3, 20 * S, 9, 0, PI * .05, PI * .95); g.stroke(); g.stroke_style = "#ddd"; g.line_width = 1.2
				for s: int in [-1, 1]: g.begin_path(); g.move_to(cx + s * 6, nY + 8); g.line_to(cx + s * 7, nY + 24); g.stroke()
			if t == "maglietta" and v.get("accento"): g.fill_style = va; g.fill_rect(cx - 9, nY + 18, 18, 12); g.fill_style = shc(va, -.3); g.fill_rect(cx - 5, nY + 21, 10, 3)
		elif t == "divisa":
			g.fill_style = shc(vc, .1); g.begin_path(); g.move_to(cx - 12, nY); g.line_to(cx, nY + 22); g.line_to(cx + 12, nY); g.fill(); E.call(cx, nY + 1, 10, 5, skD)
			g.fill_style = va; g.fill_rect(cx + 20 * S, nY + 12, 24, 14); g.fill_style = vc; g.font("800 4.6px sans-serif"); g.text_align = 1; g.text_baseline = 1; g.fill_text(v.get("scritta", ""), cx + 20 * S + 12, nY + 19.5)
		elif t == "racing":
			g.fill_style = "#111"; g.begin_path(); g.move_to(cx - 14, nY); g.line_to(cx, nY + 34); g.line_to(cx + 14, nY); g.fill(); E.call(cx, nY + 1, 10, 5, skD)
			g.fill_style = va
			for s: int in [-1, 1]: g.begin_path(); g.move_to(cx + s * 30 * S, 128); g.line_to(cx + s * 44 * S, 104); g.line_to(cx + s * 56 * S, 128); g.close_path(); g.fill()
			g.fill_style = "#f3f1ec"
			for s: int in [-1, 1]: g.begin_path(); g.move_to(cx + s * 14, nY); g.line_to(cx + s * 18, nY); g.line_to(cx + s * 8, 128); g.line_to(cx + s * 4, 128); g.close_path(); g.fill()
			g.fill_style = shc(vc, .14)
			for s: int in [-1, 1]: g.begin_path(); g.move_to(cx + s * 12, nY - 1); g.line_to(cx + s * 22, nY + 3); g.line_to(cx + s * 10, nY + 20); g.close_path(); g.fill()
			if v.get("scritta"): g.fill_style = "#f3f1ec"; g.font("900 9px sans-serif"); g.text_align = 1; g.text_baseline = 1; g.fill_text(str(v.scritta), cx - 30 * S, 116)
			g.stroke_style = "#2a221c"; g.line_width = 3.2; g.begin_path(); g.move_to(cx + 30 * S, nY + 4); g.line_to(cx - 26 * S, 128); g.stroke(); g.stroke_style = "rgba(255,255,255,.18)"; g.line_width = 1; g.stroke()
		elif t == "camice":
			g.fill_style = va; g.begin_path(); g.move_to(cx - 20, nY); g.line_to(cx, nY + 36); g.line_to(cx + 20, nY); g.fill(); g.fill_style = shc(va, -.15); g.begin_path(); g.move_to(cx - 10, nY); g.line_to(cx, nY + 14); g.line_to(cx + 10, nY); g.fill()
			g.stroke_style = shc(vc, -.18); g.line_width = 1.2; g.begin_path(); g.move_to(cx - 20, nY); g.line_to(cx - 6, 128); g.move_to(cx + 20, nY); g.line_to(cx + 6, 128); g.stroke(); g.fill_style = "#2c5aa0"; g.fill_rect(cx + 22, nY + 16, 3, 12); g.fill_style = "#c0392b"; g.fill_rect(cx + 27, nY + 16, 3, 10)
		elif t == "giubbotto" or t == "giacca":
			g.fill_style = "#efece4" if t == "giacca" else shc(vc, -.25); g.begin_path(); g.move_to(cx - 11, nY); g.line_to(cx, nY + 30); g.line_to(cx + 11, nY); g.fill()
			if t == "giacca": g.fill_style = va; g.begin_path(); g.move_to(cx - 3, nY + 3); g.line_to(cx + 3, nY + 3); g.line_to(cx + 4, nY + 28); g.line_to(cx, nY + 33); g.line_to(cx - 4, nY + 28); g.fill()
			g.fill_style = shc(vc, .14)
			for s: int in [-1, 1]: g.begin_path(); g.move_to(cx + s * 11, nY - 1); g.line_to(cx + s * 24, nY + 4); g.line_to(cx + s * 8, nY + 34); g.close_path(); g.fill()
			if t == "giubbotto": g.stroke_style = "rgba(255,255,255,.25)"; g.line_width = 1.5; g.begin_path(); g.move_to(cx - 40 * S, 104); g.quadratic_curve_to(cx - 30 * S, 98, cx - 22 * S, 100); g.stroke()
		elif t == "camicia" or t == "polo":
			E.call(cx, nY + 1, 10, 5, skD); g.fill_style = shc(vc, .16)
			for s: int in [-1, 1]: g.begin_path(); g.move_to(cx + s * 2, nY + 2); g.line_to(cx + s * 15, nY - 2); g.line_to(cx + s * 9, nY + 10); g.close_path(); g.fill()
			for k in (2 if t == "polo" else 4): E.call(cx, nY + 12 + k * 7, 1.3, 1.3, shc(vc, -.3))
	var bs := Ctx.linear(L0, 0, R0, 0); bs.add_color_stop(0, "rgba(255,240,220,.08)"); bs.add_color_stop(.55, "rgba(0,0,0,0)"); bs.add_color_stop(1, "rgba(0,0,0,.28)"); g.fill_style = bs
	g.begin_path(); g.move_to(L0, 128); g.quadratic_curve_to(cx - 50 * S, cy + ry + 4, cx, cy + ry + 1); g.quadratic_curve_to(cx + 50 * S, cy + ry + 4, R0, 128); g.fill()
	if seg.has("collotattoo") and t != "canotta":
		g.stroke_style = "rgba(20,20,26,.7)"; g.line_width = 1.3
		for s: int in [-1, 1]: g.begin_path(); g.move_to(cx + s * 4, cy + ry - 4); g.quadratic_curve_to(cx + s * 9, cy + ry + 2, cx + s * 6, cy + ry + 8); g.stroke()
	if seg.has("piume"):
		for k in range(-3, 4): g.save(); g.translate(cx + k * 6, nY + 8 + absf(k) * -1.2); g.rotate(k * .12); E.call(0, 4, 1.8, 5, "#0c0c10"); g.restore()
		g.stroke_style = "#8a7a5a"; g.line_width = .8; g.begin_path(); g.ellipse(cx, nY + 4, 20, 8, 0, .15, PI - .15); g.stroke()
	for s: int in [-1, 1]: E.call(cx + s * (rx + .5), cy + 2, 4.5, 8, skD); E.call(cx + s * (rx + .5), cy + 2, 2.2, 4.5, Ctx.shade(skD, -.1))
	if seg.has("dilatatori"):
		for s: int in [-1, 1]: E.call(cx + s * (rx + 1), cy + 9, 2.4, 2.4, "#08080a")
	if seg.has("orecchino"): g.stroke_style = "#e0b84a"; g.line_width = 1.2; g.begin_path(); g.arc(cx - rx - 1, cy + 11, 2.2, 0, 6.283); g.stroke()
	var fg := Ctx.radial(cx - 9, cy - 14, 3, cx, cy, ry + 6); fg.add_color_stop(0, skL); fg.add_color_stop(.55, sk); fg.add_color_stop(1, skD)
	g.begin_path()
	if d.get("viso") == "squadrato":
		g.move_to(cx - rx, cy - 4); g.ellipse(cx, cy - 4, rx, ry - 3, 0, PI, 2 * PI); g.line_to(cx + rx, cy + 8); g.quadratic_curve_to(cx + rx - 2, cy + ry, cx, cy + ry); g.quadratic_curve_to(cx - rx + 2, cy + ry, cx - rx, cy + 8); g.close_path()
	else: g.ellipse(cx, cy, rx, ry, 0, 0, 6.2832)
	g.fill_style = fg; g.fill()
	var face_clip := func() -> void: g.begin_path(); g.ellipse(cx, cy, rx + 1, ry + 1, 0, 0, 6.2832); g.clip()
	if d.get("maschera"): paint_mask_rit(g, cx, cy, rx, ry, ex, E); return
	if seg.has("rughe"):
		g.stroke_style = shc(sk, -.3); g.global_alpha = .55; g.line_width = .9
		for k in 3: g.begin_path(); g.move_to(cx - 10, cy - ry * .5 + k * 3.4); g.quadratic_curve_to(cx, cy - ry * .5 - 1 + k * 3.4, cx + 10, cy - ry * .5 + k * 3.4); g.stroke()
		for s: int in [-1, 1]: g.begin_path(); g.move_to(cx + s * (exo + 6), ey); g.line_to(cx + s * (exo + 9), ey - 2); g.move_to(cx + s * (exo + 6), ey + 2); g.line_to(cx + s * (exo + 9), ey + 3); g.stroke()
		g.global_alpha = 1
	if seg.has("occhiaie"):
		for s: int in [-1, 1]: E.call(cx + s * exo, ey + 4, 5, 2.2, "rgba(90,40,60,.28)")
	if seg.has("lentiggini"):
		for k in 12:
			var s := 1 if k % 2 else -1; E.call(cx + s * (6 + fmod(k * 3.7, 9)), ey + 6 + fmod(k * 1.9, 5), .7, .7, "rgba(150,80,40,.45)")
	if seg.has("fronteTattoo"):
		g.stroke_style = "#2a2028"; g.line_width = 1.1; g.begin_path(); g.move_to(cx - 3, cy - ry * .48 - 3); g.line_to(cx + 2, cy - ry * .48); g.line_to(cx - 3, cy - ry * .48 + 3); g.move_to(cx + 1.5, cy - ry * .48); g.line_to(cx - 5, cy - ry * .48); g.stroke()
	var b = d.get("barba"); var bc := hex6(b.colore) if b else ""
	if b:
		var tp: String = b.tipo
		g.save(); face_clip.call()
		if tp == "corta" or tp == "curata" or tp == "pizzettoLungo":
			g.global_alpha = .85 if tp == "curata" else (.55 if tp == "corta" else .45); g.fill_style = bc; g.begin_path(); g.move_to(cx - rx - 2, cy - 2); g.quadratic_curve_to(cx - rx + 2, cy + ry + 4, cx, cy + ry + 3); g.quadratic_curve_to(cx + rx - 2, cy + ry + 4, cx + rx + 2, cy - 2)
			g.line_to(cx + rx - 4, cy + 4); g.quadratic_curve_to(cx + rx * .5, my - 6, cx, my - 5); g.quadratic_curve_to(cx - rx * .5, my - 6, cx - rx + 4, cy + 4); g.close_path(); g.fill(); g.global_alpha = 1
		g.restore()
		if tp == "piena":
			g.fill_style = bc; g.begin_path(); g.move_to(cx - rx - 1, cy); g.quadratic_curve_to(cx - rx, cy + ry + 14, cx, cy + ry + 16); g.quadratic_curve_to(cx + rx, cy + ry + 14, cx + rx + 1, cy); g.quadratic_curve_to(cx + rx - 4, my - 2, cx + 10, my - 5); g.quadratic_curve_to(cx, my - 9, cx - 10, my - 5); g.quadratic_curve_to(cx - rx + 4, my - 2, cx - rx - 1, cy); g.fill()
			g.stroke_style = shc(bc, -.12); g.line_width = .8
			for k in range(-3, 4): g.begin_path(); g.move_to(cx + k * 6, my + 2); g.quadratic_curve_to(cx + k * 7, my + 10, cx + k * 5.5, cy + ry + 10 - absf(k)); g.stroke()
		if tp == "pizzettoLungo": g.fill_style = bc; g.begin_path(); g.move_to(cx - 9, my + 3); g.quadratic_curve_to(cx - 7, cy + ry + 10, cx, cy + ry + 15); g.quadratic_curve_to(cx + 7, cy + ry + 10, cx + 9, my + 3); g.quadratic_curve_to(cx, my + 6, cx - 9, my + 3); g.fill()
		if tp != "corta":
			g.fill_style = shc(bc, -.06) if tp == "piena" else bc; g.begin_path(); g.move_to(cx - 13, my - 1); g.quadratic_curve_to(cx - 7, my - 8, cx, my - 5); g.quadratic_curve_to(cx + 7, my - 8, cx + 13, my - 1); g.quadratic_curve_to(cx, my - 4, cx - 13, my - 1); g.fill()
	var cap := func(line: float, grow: float, col, top := 0.0) -> void:
		g.begin_path(); g.move_to(cx - rx - grow, cy - 2); g.ellipse(cx, cy - 2, rx + grow, ry + grow + top, 0, PI, 2 * PI); g.quadratic_curve_to(cx + rx * .6, line + 2, cx, line); g.quadratic_curve_to(cx - rx * .6, line + 2, cx - rx - grow, cy - 2); g.fill_style = col; g.fill()
	var hl := func(x: float, y: float, w: float, h: float, a := .3) -> void: g.fill_style = Color(1, 1, 1, a); g.begin_path(); g.ellipse(x, y, w, h, -.4, 0, 6.2832); g.fill()
	match hs:
		"pelato": hl.call(cx - 9, cy - ry * .72, 10, 5.5, .34)
		"calvizie":
			for s: int in [-1, 1]: g.fill_style = hc; g.begin_path(); g.ellipse(cx + s * (rx - 1), cy - 5, 6, 15, s * .12, 0, 6.2832); g.fill()
			hl.call(cx - 8, cy - ry * .72, 9, 5, .32)
		"rasato": g.global_alpha = .5; cap.call(cy - ry * .6, .5, hc); g.global_alpha = 1; hl.call(cx - 9, cy - ry * .72, 8, 4, .15)
		"tirati":
			cap.call(cy - ry * .6, 3, hc, 5); g.stroke_style = shc(hc, .3); g.line_width = 1.1
			for k in range(-2, 3): g.begin_path(); g.move_to(cx + k * 7, cy - ry * .58); g.quadratic_curve_to(cx + k * 8, cy - ry * .9, cx + k * 9.5, cy - ry - 4); g.stroke()
			hl.call(cx - 8, cy - ry * .82, 8, 3, .22)
		"sfumati", "undercut":
			g.global_alpha = .45; cap.call(cy - ry * .55, 1, hc); g.global_alpha = 1; g.fill_style = hc; g.begin_path(); g.ellipse(cx + 1, cy - ry * .72, rx * .8, 9, 0, 0, 6.2832); g.fill()
			g.stroke_style = shc(hc, .22); g.line_width = 1
			for k in range(-2, 3): g.begin_path(); g.move_to(cx + k * 6, cy - ry * .62); g.line_to(cx + k * 6 + 4, cy - ry * .85); g.stroke()
		"lunghiLisci", "lunghiMossi":
			cap.call(cy - ry * .5, 3, hc, 2)
			for s: int in [-1, 1]: g.fill_style = hc; g.begin_path(); g.move_to(cx + s * (rx + 3), cy - 6); g.quadratic_curve_to(cx + s * (rx - 3), cy + 10, cx + s * (rx - 1), cy + ry); g.line_to(cx + s * (rx + 6), cy + ry); g.quadratic_curve_to(cx + s * (rx + 7), cy, cx + s * (rx + 3), cy - 6); g.fill()
			g.stroke_style = shc(hc, -.35); g.line_width = 1; g.begin_path(); g.move_to(cx + 2, cy - ry * .5); g.line_to(cx + 3, cy - ry - 2); g.stroke(); hl.call(cx - 9, cy - ry * .78, 7, 3, .18)
		"ricci", "afro":
			for k in 9:
				var a := PI * 1.1 + k / 8.0 * PI * .8; E.call(cx + cos(a) * (rx - 1), cy - 6 + sin(a) * (ry - 2), 6, 6, hc if k % 2 else shc(hc, .1))
		"chignon", "raccolti", "coda":
			cap.call(cy - ry * .55, 2, hc, 1); E.call(cx, cy - ry - 5, 10.0 if hs == "chignon" else 7.0, 8.0 if hs == "chignon" else 6.0, shc(hc, -.05)); g.stroke_style = shc(hc, .25); g.line_width = .9
			for k in range(-2, 3): g.begin_path(); g.move_to(cx + k * 7, cy - ry * .55); g.quadratic_curve_to(cx + k * 4, cy - ry * .9, cx, cy - ry - 2); g.stroke()
		"caschetto":
			cap.call(cy - ry * .32, 6, hc, 2)
			for s: int in [-1, 1]: g.fill_style = hc; g.begin_path(); g.move_to(cx + s * (rx + 6), cy - 4); g.line_to(cx + s * (rx + 6), cy + ry * .55); g.line_to(cx + s * (rx - 2), cy + ry * .55); g.quadratic_curve_to(cx + s * (rx - 4), cy, cx + s * (rx - 2), cy - 8); g.fill()
			hl.call(cx - 9, cy - ry * .72, 8, 3, .2)
		"cresta": g.global_alpha = .4; cap.call(cy - ry * .6, .5, hc); g.global_alpha = 1; E.call(cx, cy - ry * .8, 6, 12, hc)
		_: cap.call(cy - ry * .55, 2, hc, 2); hl.call(cx - 9, cy - ry * .8, 7, 3, .18)
	var bw := 2.8 if d.get("sopracciglia") and d.sopracciglia.get("spesse") else 2.0; g.stroke_style = browC; g.cap("round"); g.line_width = bw
	for s: int in [-1, 1]:
		var x0 := cx + s * (exo - 6); var x1 := cx + s * (exo + 6); var yi := ey - 9; var yo := ey - 10; var ym := ey - 12
		if ex == "arrabbiato": yi = ey - 6; yo = ey - 12; ym = ey - 10
		elif ex == "sorpreso": yi = ey - 14; yo = ey - 13; ym = ey - 17
		elif ex == "ride": yi = ey - 11; yo = ey - 11; ym = ey - 13
		g.begin_path(); g.move_to(x0, yi); g.quadratic_curve_to(cx + s * exo, ym, x1, yo); g.stroke()
	for s: int in [-1, 1]:
		var x := cx + s * exo
		if ex == "ride": g.stroke_style = "#2a1a10"; g.line_width = 2.2; g.begin_path(); g.arc(x, ey + 1.5, 3.2, PI * 1.1, PI * 1.9); g.stroke()
		elif ex == "sorpreso": E.call(x, ey, 4.2, 4.6, "#fbf8f2"); E.call(x, ey, 2.2, 2.4, "#2a1a10"); E.call(x + .8, ey - 1, .8, .8, "#fff")
		else:
			E.call(x, ey, 3.4, 2.6, "#f6f1e8"); E.call(x, ey + .2, 2.4, 2.3, "#2a1a10"); E.call(x + .8, ey - .7, .8, .8, "#fff"); g.stroke_style = shc(sk, -.35); g.line_width = 1.1; g.begin_path()
			if ex == "arrabbiato": g.move_to(x - s * 4, ey - 3.8); g.line_to(x + s * 4, ey - 1.2)
			else: g.ellipse(x, ey, 3.6, 2.8, 0, PI * 1.08, PI * 1.92)
			g.stroke()
	if seg.has("cicatrice"):
		g.stroke_style = "#b06a5a"; g.line_width = 1.4; g.begin_path(); g.move_to(cx - exo - 3, ey - 14); g.line_to(cx - exo + 4, ey + 7); g.stroke(); g.line_width = .8
		for k in 4:
			var yy := ey - 11 + k * 5; var xx := cx - exo - 2 + k * 1.6; g.begin_path(); g.move_to(xx - 2, yy); g.line_to(xx + 2, yy + .8); g.stroke()
	g.stroke_style = skD; g.line_width = 1.6; g.cap("round"); g.begin_path()
	if seg.has("nasoRotto"): g.move_to(cx, ey + 1); g.line_to(cx - 2, ey + 5); g.line_to(cx + 1, ey + 8); g.line_to(cx - 2, ey + 11)
	else: g.move_to(cx + 1, ey + 1); g.line_to(cx - 1.5, ey + 11)
	g.line_to(cx + 3, ey + 12); g.stroke()
	E.call(cx - 7, my - 4, 4, 2.2, "rgba(220,110,100,.12)"); E.call(cx + 7, my - 4, 4, 2.2, "rgba(220,110,100,.12)")
	if seg.has("setto"): g.stroke_style = "#d8dde2"; g.line_width = 1.2; g.begin_path(); g.arc(cx + .5, ey + 13.5, 2, .2, PI - .2); g.stroke()
	if seg.has("naso"): E.call(cx + 4, ey + 10, 1.1, 1.1, "#d8dde2")
	var mood: String = d.get("bocca", "sorriso") if ex == "normale" else ex; var lip := "#a04a40"; g.cap("round")
	if mood == "ride" or mood == "sorrisone":
		var w := 16.0 if mood == "sorrisone" else 12.0; g.fill_style = "#6a1f24"; g.begin_path(); g.move_to(cx - w, my - 3); g.quadratic_curve_to(cx, my + 16, cx + w, my - 3); g.close_path(); g.fill()
		g.fill_style = "#fbf8f2"; g.begin_path(); g.move_to(cx - w + 2, my - 2); g.quadratic_curve_to(cx, my + 4, cx + w - 2, my - 2); g.close_path(); g.fill()
		if seg.has("denteOro"): g.fill_style = "#e0b84a"; g.fill_rect(cx + 3, my - 1.5, 3, 3)
		if mood == "sorrisone":
			for s: int in [-1, 1]: E.call(cx + s * 18, my - 4, 4, 2.5, "rgba(230,120,120,.3)")
	elif mood == "sorpreso": E.call(cx, my, 4, 5.5, "#5a1a1e"); E.call(cx, my + 2, 2.4, 2, "#a04a50")
	elif mood == "arrabbiato":
		g.fill_style = "#5a1a1e"; g.begin_path(); g.move_to(cx - 9, my + 1); g.quadratic_curve_to(cx, my - 5, cx + 9, my + 1); g.quadratic_curve_to(cx, my + 3, cx - 9, my + 1); g.fill(); g.fill_style = "#f4f0e6"; g.fill_rect(cx - 6, my - 2, 12, 2)
	else:
		g.stroke_style = lip; g.line_width = 2.2; g.begin_path()
		if mood == "ghigno": g.move_to(cx - 8, my); g.quadratic_curve_to(cx, my + 2, cx + 9, my - 3)
		elif mood == "seria": g.move_to(cx - 7, my); g.line_to(cx + 7, my)
		else: g.move_to(cx - 9, my - 1); g.quadratic_curve_to(cx, my + 5, cx + 9, my - 1)
		g.stroke()
		if seg.has("denteOro") and mood == "ghigno": g.fill_style = "#e0b84a"; g.fill_rect(cx + 4, my - 2, 2.6, 2.4)
	if seg.has("labbro"): E.call(cx - 5, my + 3, 1, 1, "#d8dde2"); E.call(cx + 5, my + 3, 1, 1, "#d8dde2")
	var o = d.get("occhiali")
	if o:
		var oc := hex6(o.get("colore", "#111"))
		if o.tipo == "scuri":
			g.fill_style = "rgba(12,12,16,.9)"; g.stroke_style = oc; g.line_width = 1.2
			for s: int in [-1, 1]:
				var x := cx + s * exo; g.begin_path(); g.rect(x - 9, ey - 4.5, 18, 9); g.fill(); g.stroke(); g.fill_style = "rgba(255,255,255,.28)"; g.fill_rect(x - 6, ey - 3, 5, 1.2); g.fill_style = "rgba(12,12,16,.9)"
			g.begin_path(); g.move_to(cx - exo + 9, ey - 1); g.line_to(cx + exo - 9, ey - 1); g.move_to(cx - exo - 9, ey - 2); g.line_to(cx - rx, ey - 3); g.move_to(cx + exo + 9, ey - 2); g.line_to(cx + rx, ey - 3); g.stroke()
		elif o.tipo == "fronte":
			g.stroke_style = "rgba(255,255,255,.9)"; g.line_width = 1; g.fill_style = "rgba(200,230,245,.4)"
			for s: int in [-1, 1]: g.begin_path(); g.ellipse(cx + s * 11, cy - ry * .62, 9, 6, 0, 0, 6.2832); g.fill(); g.stroke()
			g.stroke_style = "#d0d3d8"; g.begin_path(); g.move_to(cx - 4, cy - ry * .62); g.line_to(cx + 4, cy - ry * .62); g.stroke()
		else:
			g.stroke_style = oc; g.line_width = 3.0 if o.tipo == "tondi" else (2.6 if o.tipo == "squadrati" else (1.6 if o.tipo == "goccia" else 1.8))
			var lens := "rgba(210,190,130,.22)" if o.tipo == "goccia" else "rgba(150,180,200,.2)"
			for s: int in [-1, 1]:
				var x := cx + s * exo; g.fill_style = lens; g.begin_path()
				if o.tipo == "tondi": g.arc(x, ey, 8.5, 0, 6.2832)
				elif o.tipo == "goccia": g.move_to(cx + s * 3, ey - 6); g.bezier_curve_to(cx + s * (exo + 11), ey - 12, cx + s * (exo + 13), ey - 2, cx + s * (exo + 9), ey + 6); g.bezier_curve_to(cx + s * (exo + 5), ey + 12, cx + s * (exo - 5), ey + 8, cx + s * 3, ey - 2); g.close_path()
				else: g.round_rect(x - 8, ey - 5.5, 16, 11, 2.0 if o.tipo == "squadrati" else 4.0)
				g.fill(); g.stroke()
				g.fill_style = "rgba(255,255,255,.55)"; g.begin_path(); g.ellipse(x - 3, ey - 2.5, 2.2, 1, -.5, 0, 6.2832); g.fill()
			g.begin_path(); g.move_to(cx - 3.5, ey - 2); g.quadratic_curve_to(cx, ey - 4, cx + 3.5, ey - 2); g.stroke(); g.begin_path(); g.move_to(cx - exo - 8, ey - 2); g.line_to(cx - rx, ey - 3); g.move_to(cx + exo + 8, ey - 2); g.line_to(cx + rx, ey - 3); g.stroke()
	var cp = d.get("copricapo")
	if cp:
		var cc := hex6(cp.get("colore", "#333"))
		if cp.tipo == "berretto":
			g.fill_style = cc; g.begin_path(); g.move_to(cx - rx - 3, cy - ry * .38); g.quadratic_curve_to(cx - rx, cy - ry - 16, cx, cy - ry - 15); g.quadratic_curve_to(cx + rx, cy - ry - 16, cx + rx + 3, cy - ry * .38); g.close_path(); g.fill()
			g.fill_style = shc(cc, .1); g.fill_rect(cx - rx - 4, cy - ry * .5, 2 * rx + 8, 9); g.stroke_style = shc(cc, -.3); g.line_width = 1.3
			var xx := cx - rx
			while xx < cx + rx + 3: g.begin_path(); g.move_to(xx, cy - ry * .5 + 1); g.line_to(xx, cy - ry * .5 + 8); g.stroke(); xx += 5
		elif cp.tipo == "coppola":
			g.fill_style = cc; g.begin_path(); g.ellipse(cx, cy - ry * .62, rx + 4, 10, 0, PI, 2 * PI); g.fill(); g.begin_path(); g.ellipse(cx + 2, cy - ry * .6, rx + 2, 5, 0, 0, PI); g.fill_style = shc(cc, -.2); g.fill()
			g.stroke_style = shc(cc, .15); g.line_width = .8
			for k in range(-2, 3): g.begin_path(); g.move_to(cx + k * 7, cy - ry * .62); g.line_to(cx + k * 5, cy - ry * .62 - 9); g.stroke()
	g.save(); face_clip.call(); var sd := Ctx.linear(cx - rx, 0, cx + rx, 0); sd.add_color_stop(0, "rgba(255,240,220,.06)"); sd.add_color_stop(.6, "rgba(0,0,0,0)"); sd.add_color_stop(1, "rgba(40,15,5,.22)"); g.fill_style = sd; g.fill_rect(cx - rx - 2, cy - ry - 2, 2 * rx + 4, 2 * ry + 4); g.restore()
	g.stroke_style = "rgba(255,255,255,.16)"; g.line_width = 3; g.join("miter"); g.stroke_rect(1.5, 1.5, 125, 125)
func paint_mask_rit(g: Ctx, cx: float, cy: float, rx: float, ry: float, ex: String, E: Callable) -> void:
	E.call(cx, cy - 3, rx + 5, ry + 6, "#17161d"); g.fill_style = "#17161d"; g.fill_rect(cx - 13, cy + ry - 4, 26, 16)
	var hl := Ctx.radial(cx - 10, cy - ry * .6, 2, cx, cy, ry + 6); hl.add_color_stop(0, "rgba(255,255,255,.18)"); hl.add_color_stop(1, "rgba(0,0,0,0)"); g.fill_style = hl; g.begin_path(); g.ellipse(cx, cy - 3, rx + 5, ry + 6, 0, 0, 6.2832); g.fill()
	var vg := Ctx.linear(cx - rx, 0, cx + rx, 0); vg.add_color_stop(0, "#ff3fb4"); vg.add_color_stop(.45, "#3a1a5a"); vg.add_color_stop(.55, "#123a3a"); vg.add_color_stop(1, "#39ff9a")
	g.fill_style = vg; g.begin_path(); g.move_to(cx - rx - 3, cy - 10); g.quadratic_curve_to(cx, cy - 16, cx + rx + 3, cy - 10); g.line_to(cx + rx + 1, cy + 6); g.quadratic_curve_to(cx, cy + 12, cx - rx - 1, cy + 6); g.close_path(); g.fill()
	g.stroke_style = "rgba(255,255,255,.5)"; g.line_width = 1; g.begin_path(); g.move_to(cx - rx + 2, cy - 9); g.quadratic_curve_to(cx - 6, cy - 12, cx + 4, cy - 11); g.stroke()
	g.cap("round")
	for pass_ in 2:  # il bagliore (shadowBlur) si fa con una passata larga e trasparente sotto
		g.stroke_style = "rgba(57,255,154,.25)" if pass_ == 0 else "#39ff9a"; g.line_width = 6.0 if pass_ == 0 else 2.4
		for s: int in [-1, 1]:
			var x := cx + s * rx * .44; g.begin_path()
			if ex == "arrabbiato": g.move_to(x - s * 5, cy - 4); g.line_to(x + s * 5, cy - 1)
			elif ex == "ride": g.arc(x, cy, 4, PI * 1.15, PI * 1.85)
			elif ex == "sorpreso": g.arc(x, cy - 2, 3.2, 0, 6.2832)
			else: g.move_to(x - 5, cy - 2); g.line_to(x + 5, cy - 2)
			g.stroke()
	g.stroke_style = "rgba(57,255,154,.5)"; g.line_width = 1; g.begin_path(); g.move_to(cx - 6, cy + ry * .6); g.line_to(cx + 6, cy + ry * .6); g.stroke()
	g.stroke_style = "rgba(255,255,255,.16)"; g.line_width = 3; g.join("miter"); g.stroke_rect(1.5, 1.5, 125, 125)

# ------------------------------------------------------------------ nel dialogo
func por_reset() -> void: por_cur = null; por_last = null
func next_line() -> void:
	super()
	if not dlg_open or dlg_full == "": return
	var k := dlg_who; var id = rit_id(k)
	if not id: por_cur = null; return
	if por_cur and por_cur.k != k: por_last = por_cur
	por_cur = {k = k, id = id, ex = dlg_expr if ESPR.has(dlg_expr) else "normale", t0 = Time.get_ticks_msec()}
	if not por_last or por_last.k == k or not rit_id(por_last.k):
		por_last = null
		for l in dlg_queue:
			if l[0] != k and rit_id(l[0]): por_last = {k = l[0], id = rit_id(l[0]), ex = "normale"}; break
func por_on() -> bool: return por_cur != null and dlg_open
## ritratti nel riquadro del dialogo (r = riquadro in px CSS)
func draw_portraits(x: Ctx, r: Rect2, hud) -> void:
	var sp: Dictionary = SPEAKERS.get(por_cur.k, SPEAKERS.narr)
	var k := clampf((Time.get_ticks_msec() - por_cur.t0) / 280.0, 0, 1)
	var a := rit_image(por_cur.id, por_cur.ex)
	if a.size():
		var rr := Rect2(r.position.x + 12 - 14 * (1 - k), r.position.y + 12, 78, 78)
		x.global_alpha = k; _ritratto(x, a, rr, 12, Color.WHITE); x.global_alpha = 1
		hud.rr(rr, 12, null, "rgba(255,255,255,.2)", 2)
	var nm := rit_name(por_cur.k)
	var lines: Array = hud.a_capo(nm, "800 10px Rubik", 90)
	for i in lines.size(): hud.t(lines[i], r.position.x + 6 + 45, r.position.y + 94 + 6 + i * 12, "800 10px Rubik", sp.c, 1, 1)
	if por_last:
		var b := rit_image(por_last.id, "normale")
		if b.size():
			var r2 := Rect2(r.end.x - 12 - 56, r.position.y - 50, 56, 56)
			_ritratto(x, b, r2, 10, Color(.42, .42, .45)); hud.rr(r2, 10, null, "rgba(255,255,255,.14)", 2)
func _ritratto(x: Ctx, a: Array, r: Rect2, rad: float, tint: Color) -> void:
	var tex: Texture2D = a[0]; var reg: Rect2 = a[1]
	var k := r.size.x / reg.size.x
	var pat := Ctx.pattern(tex); pat.set_transform(Transform2D(Vector2(k, 0), Vector2(0, k), r.position - reg.position * k))
	x.tint = tint; x.fill_style = pat; x.begin_path(); x.round_rect(r.position.x, r.position.y, r.size.x, r.size.y, rad); x.fill(); x.tint = Color.WHITE
func debug_moduli2(a: Dictionary) -> void:
	super(a)
	debug_moduli3(a)
	if a.get("fai", "") == "dialogo":
		say([["rai", "Ciao {nome}! Qui alla sbarra si passa solo col sorriso.", "ride"], ["gem", "Andiamo, che è tardi."]])
func debug_moduli3(a: Dictionary) -> void:
	if a.get("fai", "") == "ospedale":  # --piano=0..3, 4 = tetto
		var I: Dictionary = [H0, H1, H2, H3, ROOF][clampi(int(a.get("piano", "0")), 0, 4)]
		enter_interior(I, {x = OSP_DOOR.x, y = OSP_DOOR.y + 30}); cam_x = INT.w / 2; cam_z = minf(W / (INT.w + 60), H / 170) * user_zoom
	if a.get("fai", "") == "entra":  # G0.10: entra dalla porta più vicina (con --at davanti a un edificio)
		var d = near_door()
		if d: enter_door(d)
		else: print("DebugShot: nessuna porta vicina")
