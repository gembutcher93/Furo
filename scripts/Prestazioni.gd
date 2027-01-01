extends RefCounted
## 0.14.3: "Prestazioni costanti" (Impostazioni, `furo_costanti`). Si chiede ad Android di tenere il passo, in due modi e solo se il telefono li ha:
##  - PerformanceHintManager (Android 12+): una sessione col thread che fa il fotogramma (logica e disegno stanno sullo stesso: niente thread di
##    disegno separato), l'obiettivo in ns e, a ogni fotogramma, i ns di lavoro veri senza l'attesa dello schermo;
##  - Window.setSustainedPerformanceMode (Android 7+), dal thread dell'interfaccia di Android. Android lo toglie da solo se la finestra perde il fuoco.
## Tutto da GDScript con JavaClassWrapper come Condividi.gd. Sul PC non fa niente.
## https://developer.android.com/reference/android/os/PerformanceHintManager · https://source.android.com/docs/core/power/performance
static var accese := false
static var sessione: Object   # PerformanceHintManager.Session, null = non c'è
static var hint := "spento"   # per il rapporto
static var sost := "spento"
static var _meta := 0         # ns
static var _da := 0           # µs: inizio del fotogramma in corso
static var _pre := 0          # µs: fine degli script, prima del disegno
static var riportati := 0

static func _servizio(n: String) -> Object:
	if not Engine.has_singleton("AndroidRuntime"): return null
	var app = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	return app.getSystemService(n) if app else null
static func _sdk() -> int:
	var V = JavaClassWrapper.wrap("android.os.Build$VERSION") if Engine.has_singleton("AndroidRuntime") else null
	return int(V.SDK_INT) if V else 0
static var _ci := -1
## 0.14.4: il telefono ha almeno una delle due? (il GT2 Pro no: la voce nelle Impostazioni non si vede)
static func disponibili() -> bool:
	if _ci < 0:
		var pm = _servizio("performance_hint") if _sdk() >= 31 else null; var pw = _servizio("power")
		_ci = int((pm != null and pm.getPreferredUpdateRateNanos() > 0) or (pw != null and pw.isSustainedPerformanceModeSupported()))
	return _ci == 1
static func metti(on: bool, fps: int) -> void:
	if on == accese: return
	accese = on
	if not Engine.has_singleton("AndroidRuntime"): hint = "non disponibile"; sost = "non disponibile"; return
	_sostenute(on)
	if not on:
		if sessione: sessione.close()
		sessione = null; hint = "spento"; return
	hint = "il telefono non lo ha"; riportati = 0; _da = 0
	if _sdk() < 31: return
	var pm = _servizio("performance_hint"); var P = JavaClassWrapper.wrap("android.os.Process")
	if pm == null or P == null: return
	_meta = int(1e9 / maxi(30, fps)); sessione = pm.createHintSession(PackedInt32Array([P.myTid()]), _meta)
	var e = JavaClassWrapper.get_exception()
	hint = "acceso" if sessione else ("errore " + str(e) if e else "il telefono non lo ha")
static func _sostenute(on: bool) -> void:
	var pw = _servizio("power")
	if pw == null or not pw.isSustainedPerformanceModeSupported(): sost = "il telefono non lo ha"; return
	var R = Engine.get_singleton("AndroidRuntime"); var act = R.getActivity()
	if act == null: sost = "errore"; return
	act.runOnUiThread(R.createRunnableFromGodotCallable(func() -> void: act.getWindow().setSustainedPerformanceMode(on)))
	sost = "acceso" if on else "spento"
## all'inizio di ogni fotogramma (Main._process): il lavoro di quello prima = script fino al disegno + preparazione + disegno su CPU
static func fotogramma(fps: int, disegno_ms: float) -> void:
	var ora := Time.get_ticks_usec()
	if sessione and _pre > _da and _da > 0:
		var meta := int(1e9 / maxi(30, fps))
		if meta != _meta: _meta = meta; sessione.updateTargetWorkDuration(_meta)
		sessione.reportActualWorkDuration(maxi(1, (_pre - _da) * 1000 + int(disegno_ms * 1e6))); riportati += 1
	_da = ora
static func prima_del_disegno() -> void: _pre = Time.get_ticks_usec()
static func risparmio() -> String:
	var pw = _servizio("power")
	return "non disponibile" if pw == null else ("ACCESO (i numeri vengono più bassi)" if pw.isPowerSaveMode() else "spento")
