class_name Pronti
## 0.13.3: conti fatti una volta e riusati (mappa già letta, mappe dipinte, menu 3D, porte). Ogni file porta l'impronta dei dati da cui
## nasce: se cambiano i dati o le bozze dell'editor non vale più, si rifà il conto e il risultato resta in user://pronti.
## I file del gioco stanno in data/pronti (non su git) e li fa tools/prepara.sh, che tools/esporta.sh lancia da solo.
const DATI := ["data.json", "correzioni.json", "oggetti.json", "derivati.json", "quote.bin", "ombre.rilievo", "terrazze.bin"]
const FORMATO := 8  # da alzare quando cambia il codice che fa i conti: i file in user:// dei telefoni si rifanno
const RES := "res://data/pronti/"
const USER := "user://pronti/"
static var chiave := ""
static var fatti := 0
static var prepara: bool = OS.get_cmdline_user_args().has("--prepara")  # tools/prepara.sh: rifà tutto e scrive in data/pronti

## all'inizio della lettura della mappa (thread): bozze = correzioni dell'editor non ancora nel gioco
static func inizia(bozze: Array) -> void:
	var h := str(FORMATO)
	for f in DATI: h += FileAccess.get_md5("res://data/" + f)
	chiave = (h + (str(hash(bozze)) if bozze.size() else "")).md5_text()
static func leggi(nome: String) -> Variant:
	if prepara: return null
	for d: String in [RES, USER]:
		if not FileAccess.file_exists(d + nome + ".bin"): continue
		var f := FileAccess.open_compressed(d + nome + ".bin", FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		if f and f.get_var() == chiave: return f.get_var()
	return null
## immagini: WebP senza perdita dentro lo stesso file, tornano con le mipmap
static func immagine(nome: String) -> Image:
	var b = leggi(nome)
	if b == null: return null
	var i := Image.new(); i.load_webp_from_buffer(b); i.generate_mipmaps(); return i
static func scrivi_immagine(nome: String, i: Image) -> void:
	i.convert(Image.FORMAT_RGB8); scrivi(nome, i.save_webp_to_buffer(false))
static func scrivi(nome: String, dati: Variant) -> void:
	var d := RES if prepara else USER
	DirAccess.make_dir_recursive_absolute(d)
	var f := FileAccess.open_compressed(d + nome + ".bin", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f: f.store_var(chiave); f.store_var(dati); f.close(); fatti += 1
