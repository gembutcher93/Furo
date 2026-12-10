// Città 3D (G0.8): il suolo. Il 2D del gioco (strade, piazze, aiuole, persone) disegnato in un SubViewport
// e appoggiato sulle quote vere; fuori dal riquadro la mappa piccola (come lo sfondo del menu).
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D vista : source_color, filter_linear, repeat_disable;
uniform sampler2D mappa : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 vista_rect;   // x0, z0, larghezza, altezza (m del 3D)
uniform vec4 mappa_rect;
uniform float vista_on = 0.0;
varying vec2 wxz;
void vertex() { wxz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec2 uv = (wxz - vista_rect.xy) / vista_rect.zw;
	vec3 c = texture(mappa, (wxz - mappa_rect.xy) / mappa_rect.zw).rgb;
	float e = min(min(uv.x, uv.y), min(1.0 - uv.x, 1.0 - uv.y));
	if (vista_on > 0.5 && e > 0.0) c = mix(c, texture(vista, uv).rgb, smoothstep(0.0, 0.02, e));
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
}
