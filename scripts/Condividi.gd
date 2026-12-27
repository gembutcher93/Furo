extends RefCounted
## 0.13.6: "Condividi" di Android per un file di user://, senza plugin né permessi: il file passa dal FileProvider che Godot ha già dentro.
## In JavaClassWrapper il costruttore di una classe interna ha il $ nel nome e non si può chiamare: si usa from()
static func file(nome: String) -> bool:
	if not Engine.has_singleton("AndroidRuntime"): return false
	var act = Engine.get_singleton("AndroidRuntime").getActivity(); var F = JavaClassWrapper.wrap("java.io.File")
	var P = JavaClassWrapper.wrap("androidx.core.content.FileProvider"); var S = JavaClassWrapper.wrap("androidx.core.app.ShareCompat$IntentBuilder")
	if not act or not F or not P or not S: return false
	var uri = P.getUriForFile(act, act.getPackageName() + ".fileprovider", F.File(ProjectSettings.globalize_path(nome)))
	if not uri: return false
	var b = S.from(act); b.setType("text/plain"); b.setStream(uri); b.startChooser()
	return JavaClassWrapper.get_exception() == null
