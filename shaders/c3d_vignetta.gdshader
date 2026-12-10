// Città 3D (G0.8): angoli più scuri, disegnata nel passo 3D (sotto l'HUD).
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform float forza = 0.45;
uniform vec3 tinta = vec3(0.05, 0.03, 0.02);
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 0.0, 1.0); }
void fragment() {
	vec2 d = (SCREEN_UV - 0.5) * vec2(1.0, 1.15);
	ALBEDO = tinta;
	ALPHA = forza * smoothstep(0.32, 0.85, length(d) * 1.25);
}
