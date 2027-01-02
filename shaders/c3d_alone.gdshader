// 0.16.1: alone dei pali faro a terra, solo la sera (di giorno la mesh si chiude in un punto: non costa niente)
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform float sera = 0.0;
void vertex() { if (sera < 0.5) VERTEX = vec3(0.0); }
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(1.0, 0.85, 0.58) * 0.5 * pow(clamp(1.0 - r, 0.0, 1.0), 1.4);
}
