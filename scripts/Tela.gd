class_name Tela
extends SubViewport
## Un canvas fuori schermo (document.createElement('canvas') della web app): si dipinge una volta con Ctx e si usa come texture.
## Con `atlante` diventa un foglio a celle che conserva quello che c'è già e ridipinge solo le celle nuove (cache degli sprite).

var ctx: Ctx
var _item: RID
var _clear_item: RID
var _clear_mat: ShaderMaterial
var cell := Vector2i.ZERO
var cols := 0
var rows := 0
var _keys := {}       # chiave -> indice cella
var _lru: Array = []  # chiavi in ordine d'uso
var _free: Array = []
var _dirty := false
var _nato := 0

static func nuova(parent: Node, w: int, h: int, trasparente := true) -> Tela:
	var t := Tela.new()
	t.size = Vector2i(w, h)
	t.transparent_bg = trasparente
	t.disable_3d = true
	t.render_target_update_mode = SubViewport.UPDATE_ONCE
	t.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	t.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	if w * h <= 4096 * 4096: t.msaa_2d = Viewport.MSAA_4X
	parent.add_child(t)
	t._item = RenderingServer.canvas_item_create()
	var cv := RenderingServer.canvas_create()
	RenderingServer.viewport_attach_canvas(t.get_viewport_rid(), cv)
	RenderingServer.canvas_item_set_parent(t._item, cv)
	t.ctx = Ctx.new(t._item)
	return t

## ridipinge tutto (svuota i comandi precedenti)
func dipingi(fn: Callable) -> void:
	RenderingServer.canvas_item_clear(_item)
	ctx.reset()
	fn.call(ctx)
	ctx.flush()
	render_target_update_mode = SubViewport.UPDATE_ONCE

## materiale con un shader che copre tutta la tela (terreno, rilievo)
var _mat: Material
func shader_pieno(mat: ShaderMaterial) -> void:
	_mat = mat
	RenderingServer.canvas_item_clear(_item)
	RenderingServer.canvas_item_set_material(_item, mat.get_rid())
	RenderingServer.canvas_item_add_rect(_item, Rect2(Vector2.ZERO, size), Color.WHITE)
	render_target_update_mode = SubViewport.UPDATE_ONCE

## tint() dell'intro: una tela nuova con questa ridisegnata e il colore sopra solo dove è già dipinta (source-atop)
var _src: Tela
func tinta(col: Color, a: float) -> Tela:
	var t := Tela.nuova(get_parent(), size.x, size.y)
	t._src = self
	RenderingServer.canvas_item_add_texture_rect(t._item, Rect2(Vector2.ZERO, size), get_texture().get_rid())
	var it := RenderingServer.canvas_item_create(); RenderingServer.canvas_item_set_parent(it, t._item)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/tinta.gdshader"); m.set_shader_parameter("tinta", Color(col.r, col.g, col.b, a))
	RenderingServer.canvas_item_set_material(it, m.get_rid())
	RenderingServer.canvas_item_add_texture_rect(it, Rect2(Vector2.ZERO, size), get_texture().get_rid())
	t._mat = m
	return t
func _exit_tree() -> void:
	if is_instance_valid(_src): _src.queue_free()

# ------------------------------------------------------------------ atlante
func come_atlante(cw: int, ch: int) -> void:
	_nato = Engine.get_frames_drawn()
	cell = Vector2i(cw, ch)
	cols = size.x / cw; rows = size.y / ch
	for i in cols * rows: _free.append(i)
	render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	render_target_update_mode = SubViewport.UPDATE_ONCE
	msaa_2d = Viewport.MSAA_DISABLED  # con l'MSAA le celle dipinte nei fotogrammi prima si perdono
	_clear_item = RenderingServer.canvas_item_create()
	_clear_mat = ShaderMaterial.new(); _clear_mat.shader = load("res://shaders/cancella.gdshader")
	_mat = _clear_mat
	RenderingServer.canvas_item_set_material(_clear_item, _clear_mat.get_rid())
	RenderingServer.canvas_item_set_parent(_clear_item, _item)
	RenderingServer.canvas_item_set_draw_behind_parent(_clear_item, true)

func rect_di(i: int) -> Rect2:
	return Rect2((i % cols) * cell.x, (i / cols) * cell.y, cell.x, cell.y)

## indice della cella per la chiave, o -1 se non c'è (e non la crea)
func trova(key: String) -> int:
	var i: int = _keys.get(key, -1)
	if i >= 0:
		_lru.erase(key); _lru.append(key)
	return i

## prepara una cella nuova per la chiave e la dipinge con fn(ctx) nel sistema della cella (origine in alto a sinistra)
func aggiungi(key: String, fn: Callable) -> int:
	# i comandi del fotogramma prima si tolgono solo quando la tela ha già disegnato almeno una volta
	if not _dirty and Engine.get_frames_drawn() > _nato + 2:
		RenderingServer.canvas_item_clear(_item)
		RenderingServer.canvas_item_clear(_clear_item)
	_dirty = true
	var i: int
	if _free.size(): i = _free.pop_back()
	else:
		var old: String = _lru.pop_front()
		i = _keys[old]; _keys.erase(old)
	_keys[key] = i; _lru.append(key)
	var r := rect_di(i)
	RenderingServer.canvas_item_add_rect(_clear_item, r, Color(0, 0, 0, 0))
	ctx.reset()
	ctx.t = Transform2D(0, r.position)
	fn.call(ctx)
	ctx.flush()
	ctx.t = Transform2D.IDENTITY
	render_target_update_mode = SubViewport.UPDATE_ONCE
	return i

## da chiamare una volta per fotogramma, dopo il disegno: le celle nuove sono già nella texture
func fine_fotogramma() -> void:
	_dirty = false
