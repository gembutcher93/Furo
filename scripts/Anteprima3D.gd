## G0.11: anteprima 3D della creazione del personaggio (con la città 3D accesa): il personaggio di fronte, luce pulita,
## fondo semplice; si gira trascinando col dito. Hud la disegna con get_texture(); si aggiorna solo mentre è aperta.
extends SubViewport
const P3D := preload("res://scripts/Personaggio3D.gd")
var p: Node3D
var giro := 0.0
var _k := 0
var usata := false  # Hud la mette a true a ogni disegno; se nessuno la usa per un fotogramma, si ferma
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--giro="): giro = float(a.split("=")[1])  # prove: personaggio girato (radianti)
	own_world_3d = true; transparent_bg = false; msaa_3d = Viewport.MSAA_4X
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lod="): mesh_lod_threshold = float(a.split("=")[1])  # prove: dettaglio più basso
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("#5a606b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("#c8ccd4"); env.ambient_light_energy = .55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var sole := DirectionalLight3D.new(); sole.rotation_degrees = Vector3(-35, 30, 0); sole.light_energy = 1.25; sole.shadow_enabled = true; add_child(sole)
	var retro := DirectionalLight3D.new(); retro.rotation_degrees = Vector3(-20, 200, 0); retro.light_energy = .45; retro.light_color = Color("#bcd2ff"); add_child(retro)
	var cam := Camera3D.new(); cam.fov = 26; add_child(cam); cam.look_at_from_position(Vector3(0, 1.1, 4.6), Vector3(0, .98, 0))
	var pav := MeshInstance3D.new(); var cil := CylinderMesh.new(); cil.top_radius = .7; cil.bottom_radius = .7; cil.height = .02; pav.mesh = cil
	var m := StandardMaterial3D.new(); m.albedo_color = Color("#737a86"); pav.material_override = m; pav.position.y = -.01; add_child(pav)
func _process(_dt: float) -> void:
	if not usata:
		render_target_update_mode = SubViewport.UPDATE_DISABLED; return
	usata = false
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var L: Dictionary = G.player.look
	var k := P3D.chiave_look(L)
	if not p:
		if G.c3d: G.c3d.pronti_personaggi()
		p = P3D.new(); p.dettaglio = 1.0; add_child(p)
	if k != _k: _k = k; p.imposta(P3D.da_creatore(L, G.SKINS, G.HAIRCOLS, G.CLOTHES, G.PANTS))
	p.rotation.y = giro
