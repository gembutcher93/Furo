extends "res://scripts/g/gj_correzioni.gd"
## codici.js (0.23): i 10 codici dal vero (QR attaccati per Ozieri). Qui ci sono solo le impronte (SHA-256 con il sale) da
## data/codici-vero.json, come nel web: i codici in chiaro non stanno nel gioco. Si scrivono in Pausa → Codici → Dal vero
## (il ?c=CODICE dell'indirizzo è solo del web). Dopo 5 errori di fila si aspetta 30 secondi (anche riaprendo il gioco).
## Ricompense cosmetiche: colori della Panda, tetto a scacchi, neon, maglia di Gem, coppola, adesivo sul furgone di Bachisia,
## graffito FURO vicino allo studio; tutti e 10 = Panda con la livrea FURO.

const SALE_VERO := "furo·othieri·dal-vero·2026"
const LS_CV := "furo_codici_vero"; const LS_CVLOCK := "furo_codici_vero_blocco"; const LS_CVPANDA := "furo_panda_colore"
var CODVERO := {}; var CV: Array = []
var cv_trovati: Array = []
var cv_err := {n = 0, t = 0.0}
var cv_found := {}  # la schermata "Hai trovato un codice dal vero!" ({} = chiusa)
var cv_msg := ""; var cv_msg_ok := false
var cv_paused := false
var PANDA: E = null
var GEM_MAGLIA0 := {}
var GRAFF := {}

func prima_della_mappa(m: Node2D) -> void:
	super(m)
	CODVERO = JSON.parse_string(FileAccess.get_file_as_string("res://data/codici-vero.json")); CV = CODVERO.codici
	var t = ls_get(LS_CV, []); cv_trovati = []
	if t is Array:
		for i in t: cv_trovati.append(int(i))
	var e = ls_get(LS_CVLOCK, {n = 0, t = 0}); cv_err = e if e is Dictionary else {n = 0, t = 0}

func dopo_core() -> void:
	super()
	for c in cars:
		if (c.model == "panda" or c.model == "") and c.color == "#e8c13a": PANDA = c; c.keep = true; c.x_["mine"] = 1; break
	var g: Dictionary = STAFF_LOOK.gem; GEM_MAGLIA0 = {shirtHex = g.get("shirtHex"), print = g.get("print"), jersey = g.get("jersey"), trim = g.get("trim")}
	var v := PXY("studio.graffito", 30455, 25318); GRAFF = {x = v.x * PXM, y = v.y * PXM}
	cv_apply()

static func cv_norm(s: String) -> String:
	var o := ""
	for ch in s.to_upper():
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"): o += ch
	return o
func cv_has(tipo: String) -> bool:
	for i in cv_trovati:
		if i < CV.size() and CV[i].r.tipo == tipo: return true
	return false
func cv_all() -> bool: return cv_trovati.size() >= CV.size()
static func cv_hash(c: String) -> String:
	var h := HashingContext.new(); h.start(HashingContext.HASH_SHA256); h.update((SALE_VERO + c).to_utf8_buffer()); return h.finish().hex_encode()
## controlla un codice: {ok, i, old} oppure {msg}
func cv_try(raw: String) -> Dictionary:
	var now := Time.get_unix_time_from_system() * 1000.0
	if float(cv_err.get("t", 0)) > now: return {msg = "Troppi tentativi sbagliati: riprova tra " + str(ceili((float(cv_err.t) - now) / 1000)) + " secondi."}
	var c := cv_norm(raw); var i := -1
	if c.length() == 8:
		var h := cv_hash(c)
		for k in CV.size():
			if CV[k].h == h: i = k; break
	if i < 0:
		cv_err.n = int(cv_err.get("n", 0)) + 1; var lock: bool = cv_err.n >= 5
		if lock: cv_err = {n = 0, t = now + 30000}
		ls_set(LS_CVLOCK, cv_err)
		return {msg = "Codice non valido. Hai sbagliato 5 volte: aspetta 30 secondi e riprova." if lock else "Codice non valido. Controlla le lettere e riprova."}
	cv_err = {n = 0, t = 0}; ls_set(LS_CVLOCK, cv_err)
	if cv_trovati.has(i): return {ok = 1, i = i, old = 1}
	cv_trovati.append(i); ls_set(LS_CV, cv_trovati)
	if CV[i].r.tipo == "panda" or cv_all(): ls_set(LS_CVPANDA, "furo" if cv_all() else i)
	cv_apply(); return {ok = 1, i = i}
## dal campo di Pausa → Codici → Dal vero
func cv_submit(raw: String) -> bool:
	var r := cv_try(raw); cv_msg_ok = r.has("ok")
	cv_msg = ("Questo codice lo avevi già trovato." if r.get("old") else "Codice sbloccato!") if cv_msg_ok else r.msg
	if cv_msg_ok and not r.get("old"): cv_show(r)
	elif not cv_msg_ok: sfx("hurt")
	return cv_msg_ok

# ------------------------------------------------------------------ ricompense
func cv_apply() -> void:
	if PANDA:
		var s = ls_get(LS_CVPANDA, null); var liv := str(s) == "furo" and cv_all(); PANDA.x_["livery"] = liv
		var col := "#e8c13a"
		if s != null and str(s) != "furo" and cv_trovati.has(int(s)) and CV[int(s)].r.get("colore"): col = CV[int(s)].r.colore
		PANDA.color = "#17181b" if liv else col
		PANDA.x_["scacchi"] = cv_has("scacchi") and not liv; PANDA.x_["neon"] = cv_has("neon")
	var g: Dictionary = STAFF_LOOK.gem
	var m: Dictionary = {shirtHex = "#17181b", print = "#e8762c", jersey = "", trim = "#e8762c"} if cv_has("maglia") else GEM_MAGLIA0
	for k in m:
		if m[k] == null: g.erase(k)
		else: g[k] = m[k]
	look_changed(g)
	if cv_has("coppola") and player.look and not player.look.has("cap"): player.look.cap = 1; player.look.capHex = "#2e2620"; look_changed(player.look)
## la Panda col colore scelto (Usa), la coppola (Indossa)
func cv_usa_panda(v) -> void: sfx("tick"); ls_set(LS_CVPANDA, v); cv_apply()
func cv_coppola() -> void:
	sfx("tick"); player.look.cap = 0 if player.look.get("cap") else 1; player.look.capHex = "#2e2620"; look_changed(player.look); write_save(); cv_apply()
func begin_game(step: int, pos = null) -> void:
	super(step, pos); cv_apply()

## neon sotto, livrea FURO, tetto a scacchi, adesivo del furgone
func draw_car(x: Ctx, c: E) -> void:
	if c.x_.get("neon") and not INT:
		x.save(); x.translate(c.x, c.y); x.rotate(c.a); x.composite("lighter"); x.scale(1, .62)
		var gr := Ctx.radial(0, 0, 2, 0, 0, 26); gr.add_color_stop(0, "rgba(255,140,40,.75)"); gr.add_color_stop(.6, "rgba(255,110,30,.28)"); gr.add_color_stop(1, "rgba(255,110,30,0)")
		x.fill_style = gr; x.circle(0, 0, 26); x.composite("source-over"); x.restore()
	super(x, c)
	var bach: bool = c.x_.get("bach", 0) and cv_has("adesivo")
	if not (c.x_.get("scacchi") or c.x_.get("livery") or bach): return
	x.save(); x.translate(c.x, c.y); x.rotate(c.a)
	if c.x_.get("livery"):
		x.fill_style = "#e8762c"; x.fill_rect(-19, -2.2, 38, 1.4); x.fill_rect(-19, .8, 38, 1.4)
		x.fill_style = "#f2b632"; x.font("900 4.2px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_text("FURO", -4, 0)
	if c.x_.get("scacchi"):
		for i in 6:
			for j in 5: x.fill_style = "#f4f2ec" if (i + j) % 2 else "#111"; x.fill_rect(-11.5 + i * 2.66, -6.5 + j * 2.66, 2.66, 2.66)
	if bach:
		x.fill_style = "#111"; x.fill_rect(-12, -4, 14, 8); x.fill_style = "#e8762c"; x.font("900 4px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 1; x.fill_text("FURO", -5, .3)
	x.restore()
## graffito FURO su un muro vicino allo studio
func osp_draw(x: Ctx) -> void:
	super(x)
	if not cv_has("graffito") or INT: return
	if not GRAFF.has("s"): GRAFF.s = wall_spot(GRAFF.x, GRAFF.y)
	var s: Dictionary = GRAFF.s
	if not vis(s): return
	statico(x, GRAFF, Z_MEZZO, _quadro(s.x, s.y, 50), _graffito)
func _graffito(x: Ctx) -> void:
	var s: Dictionary = GRAFF.s
	x.save(); x.translate(s.x + cos(s.wa) * 5, s.y + sin(s.wa) * 5); x.rotate(s.wa + PI / 2); x.font("900 11px Bungee, Impact, sans-serif"); x.text_align = 1; x.text_baseline = 1
	x.line_width = 3; x.stroke_style = "#111"; x.stroke_text("FURO", 0, 0); x.fill_style = "#e8762c"; x.fill_text("FURO", 0, 0); x.fill_style = "#f2b632"; x.circle(22, -3, 2.4); x.fill_rect(19, 0, 6, 1.5); x.restore()

## la schermata "Hai trovato un codice dal vero!" (ferma il gioco se correva)
func cv_show(r: Dictionary) -> void:
	cv_found = r
	if r.get("ok"): sfx("win")
	if started and not paused: paused = true; cv_paused = true
func cv_close() -> void:
	cv_found = {}
	if cv_paused: paused = false; cv_paused = false
