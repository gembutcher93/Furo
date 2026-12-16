extends RefCounted
## Interfaccia personalizzabile (G0.13): 4 stili di base e le varianti che ognuno regola nelle Impostazioni.
## "Classica" è quella della web app (predefinita: in 2D il gioco resta identico al web finché non si sceglie altro).
## La scelta si salva in furo_tema: {stile, accento, opac, angoli, icone, dim, mappa, disp}.

const STILI := ["Classica", "Stemma", "Cartolina", "Vetro scuro"]
const DESCR := ["Quella della web app", "Nero e ocra, come il logo", "Carta crema e rosso mattone", "Scuro e trasparente, sottile"]
const ACCENTI := [["Oro", "#f2b632"], ["Ocra", "#f1b75b"], ["Mattone", "#d0553a"], ["Azzurro Ape", "#8fb3c9"], ["Verde", "#7be38f"], ["Viola", "#b48cf0"], ["Crema", "#efe2c4"]]
const DIM := [["piccoli", 0.85], ["normali", 1.0], ["grandi", 1.15]]

## varianti di partenza di ogni stile
static func base(stile: int) -> Dictionary:
	match stile:
		1: return {stile = 1, accento = 1, opac = 0.92, angoli = 0, icone = false, dim = 1, mappa = 1, disp = 1}
		2: return {stile = 2, accento = 2, opac = 1.0, angoli = 0, icone = false, dim = 1, mappa = 0, disp = 1}
		3: return {stile = 3, accento = 1, opac = 0.55, angoli = 0, icone = true, dim = 1, mappa = 1, disp = 1}
	return {stile = 0, accento = 0, opac = 0.74, angoli = 0, icone = false, dim = 1, mappa = 0, disp = 0}

## completa una configurazione letta dal salvataggio (chiavi mancanti o valori fuori misura)
static func pulisci(c) -> Dictionary:
	var s := 0
	if c is Dictionary: s = clampi(int(c.get("stile", 0)), 0, STILI.size() - 1)
	var b := base(s)
	if c is Dictionary:
		for k in b: if c.has(k): b[k] = c[k]
	b.accento = clampi(int(b.accento), 0, ACCENTI.size() - 1); b.opac = clampf(float(b.opac), 0.35, 1.0)
	b.dim = clampi(int(b.dim), 0, DIM.size() - 1); b.angoli = clampi(int(b.angoli), 0, 1); b.mappa = clampi(int(b.mappa), 0, 1); b.disp = clampi(int(b.disp), 0, 1)
	b.icone = bool(b.icone)
	return b

static func _rgba(c: Color, a: float) -> String: return "rgba(%d,%d,%d,%.2f)" % [roundi(c.r8), roundi(c.g8), roundi(c.b8), a]

## colori e misure che l'HUD usa al posto delle costanti della web app
static func colori(c: Dictionary) -> Dictionary:
	var acc: String = ACCENTI[c.accento][1]
	var o: float = c.opac
	var k := {
		SUN = acc, FG = "#f6f1e4", MUTED = "#b9b2a2", OK = "#7be38f", TENUE = "rgba(255,255,255,.65)",
		PANEL = "rgba(16,19,24,%.2f)" % o, LINE = "rgba(255,255,255,.16)", CARTA = "#16181b", CELLA = "#22252a", CELLA2 = "#0e0f11",
		TESTO_SU_ACC = "#111", TITOLO = "Bungee", RAGGIO = 1.0 if c.angoli == 0 else 0.3,
	}
	match int(c.stile):
		1:  # Stemma
			k.PANEL = _rgba(Color("#18151d"), o); k.LINE = _rgba(Color(acc), 0.9); k.CARTA = _rgba(Color("#18151d"), maxf(o, 0.96))
			k.CELLA = "#221e27"; k.CELLA2 = "#120f15"; k.FG = "#efe2c4"; k.MUTED = "#cdbf9f"; k.OK = "#f3d078"
		2:  # Cartolina
			k.PANEL = _rgba(Color("#efe2c4"), o); k.LINE = "#2b1d12"; k.CARTA = _rgba(Color("#efe2c4"), maxf(o, 0.97))
			k.CELLA = "#f7eed8"; k.CELLA2 = "#e6d6b2"; k.FG = "#2b1d12"; k.MUTED = "#6b5a44"; k.OK = "#3e6b2c"; k.TENUE = "rgba(43,29,18,.7)"
			k.TESTO_SU_ACC = "#fff8e6" if Color(acc).get_luminance() < 0.55 else "#2b1d12"
		3:  # Vetro scuro
			k.PANEL = _rgba(Color("#141319"), o); k.LINE = "rgba(255,255,255,.13)"; k.CARTA = _rgba(Color("#141319"), maxf(o, 0.9))
			k.CELLA = "rgba(255,255,255,.07)"; k.CELLA2 = "rgba(255,255,255,.05)"; k.TITOLO = "Rubik"
	if int(c.stile) != 2: k.TESTO_SU_ACC = "#111" if Color(acc).get_luminance() > 0.45 else "#fff8e6"
	return k
