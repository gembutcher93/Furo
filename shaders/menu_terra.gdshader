// Sfondo del menu (G0.13): il terreno con la mappa piccola e, vicino al paese, una mappa più fine (3 km a 2,9 m per pixel).
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D mappa : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D paese : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 paese_rect;  // x0, z0, larghezza, altezza (m della mesh)
uniform float mappa_on = 0.0;
uniform float paese_on = 0.0;
uniform vec3 colore : source_color = vec3(0.56, 0.55, 0.33);
uniform sampler2D grana : filter_linear_mipmap, repeat_enable;  // 0.13.1: assets/terreno/erba.png, solo vicino alla camera
varying vec2 wxz;
varying float dist;
void vertex() { wxz = VERTEX.xz; dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); }
void fragment() {
	vec3 c = mappa_on > 0.5 ? texture(mappa, UV).rgb : colore;
	if (paese_on > 0.5) {
		vec2 u = (wxz - paese_rect.xy) / paese_rect.zw;
		float e = min(min(u.x, u.y), min(1.0 - u.x, 1.0 - u.y));
		if (e > 0.0) c = mix(c, texture(paese, u).rgb, smoothstep(0.0, 0.12, e));
	}
	float g = texture(grana, wxz / 30.0).r * 0.6 + texture(grana, wxz / 9.0).r * 0.4;
	c *= mix(1.0, 0.72 + 0.56 * g, 1.0 - smoothstep(300.0, 1400.0, dist));
	// 0.13.2: campi e prati più vari (macchie larghe più gialle o più verdi, solo dove è verde) e più grana in primo piano
	float verde = smoothstep(0.02, 0.08, c.g - c.b);
	float v = texture(grana, wxz / 420.0 + 0.3).r - 0.5, v2 = texture(grana, wxz / 130.0).r - 0.5;
	c = mix(c, c * vec3(1.0 + 0.5 * v, 1.0 + 0.15 * v2, 1.0 - 0.5 * v), verde);
	c *= mix(1.0, 0.8 + 0.4 * texture(grana, wxz / 2.5).r, 1.0 - smoothstep(60.0, 450.0, dist));
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
