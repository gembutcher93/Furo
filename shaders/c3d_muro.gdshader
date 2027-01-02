// 0.13.5: muri delle terrazze. UV = metri lungo il muro e quota (m). COLOR.r * 4 = aspetto: 0 pietra irregolare ambra (centro storico),
// 1 pietra grigia a secco, 2 cemento, 3 intonaco vecchio; COLOR.g > 0 = pietra della copertina (g = chiarezza). Texture nostre (assets/facciate).
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
#include "res://shaders/c3d_comune.gdshaderinc"
uniform sampler2D t_intonaco : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_murale : filter_linear_mipmap_anisotropic, repeat_disable;  // assets/murali: aspetto 4, UV 0..1
uniform sampler2D t_murale2 : filter_linear_mipmap_anisotropic, repeat_disable;  // 0.16.1: scuola Deledda, COLOR.b = 1
uniform sampler2D t_sassi : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; bid = CUSTOM0.r; }
void fragment() {
#ifndef PIENO
	if (scarta(wpos, FRAGCOORD.xy)) discard;
#endif
	vec2 m = UV;
	float gr = texture(t_intonaco, m / 2.6).r - 0.5, ma = texture(t_intonaco, m / 11.0 + 0.3).r - 0.5;
	vec3 c;
	if (COLOR.g > 0.001) {
		c = vec3(COLOR.g) * vec3(1.0, 0.98, 0.93) * (1.0 + gr * 0.35 + ma * 0.3);
		float j = abs(fract(m.x / 0.9) - 0.5);  // giunti tra le lastre
		c *= mix(1.0, 0.72, smoothstep(0.485, 0.495, j) * (1.0 - smoothstep(0.02, 0.06, fwidth(m.x))));
	} else {
		float a = COLOR.r * 4.0;
		if (a < 0.5) {
			vec4 s = texture(t_sassi, m / 2.6 + vec2(0.0, 0.03 * sin(m.x)));
			float ton = h1(floor(m.x / 3.1) + floor(m.y / 1.7) * 13.0);
			c = mix(vec3(0.70, 0.53, 0.35), vec3(0.60, 0.50, 0.39), smoothstep(0.35, 0.65, s.r + 0.2 * (ton - 0.5))) * (0.55 + 0.9 * s.r);
			c = mix(c, vec3(0.70, 0.63, 0.52), s.a * 0.75);
		} else if (a < 1.5) {
			vec4 s = texture(t_sassi, m / 2.1);
			c = vec3(0.58, 0.565, 0.53) * (0.5 + 1.0 * s.r);
			c = mix(c, vec3(0.24, 0.23, 0.21), s.a * 0.8);  // a secco: tra le pietre c'è buio
		} else if (a < 2.5) {
			c = vec3(0.60, 0.59, 0.56) * (1.0 + gr * 0.2 + ma * 0.35);
			float v = fract(m.x / 2.4); float w = 1.0 - smoothstep(0.02, 0.08, fwidth(m.x));
			c *= 1.0 - 0.22 * w * (1.0 - smoothstep(0.0, 0.012, min(v, 1.0 - v)));      // casseforme
			c *= 1.0 - 0.18 * smoothstep(0.1, 0.4, texture(t_intonaco, vec2(m.x / 1.3, 0.2)).r - 0.42);  // colature
		} else if (a > 3.5) {
			c = (COLOR.b > 0.5 ? texture(t_murale2, m).rgb : texture(t_murale, m).rgb) * (1.0 + 0.18 * (texture(t_intonaco, m * vec2(7.0, 1.0)).r - 0.5));
		} else {
			// 0.13.6: macchie e scrostature a scale diverse, spostate da un rumore largo: niente righe verticali che si ripetono
			vec2 sp = vec2(texture(t_intonaco, m / 19.0).r, texture(t_intonaco, m / 23.0 + 0.4).r) * 1.7;
			float m1 = texture(t_intonaco, m.yx / 8.3 + sp).r - 0.5, m2 = texture(t_intonaco, m / 5.1 + sp.yx + 0.6).r - 0.5;
			c = vec3(0.77, 0.70, 0.58) * (1.0 + gr * 0.22 + m1 * 0.55);
			c = mix(c, vec3(0.60, 0.565, 0.49), 0.55 * smoothstep(0.02, 0.16, m2 + 0.4 * m1));  // chiazze d'umido
			float via = smoothstep(0.10, 0.15, m2 * 0.7 + m1 * 0.6 + 0.3 * gr);  // intonaco caduto: sotto c'è la pietra
			vec4 s = texture(t_sassi, m / 2.4);
			c = mix(c, mix(vec3(0.56, 0.49, 0.40) * (0.6 + 0.8 * s.r), vec3(0.62, 0.57, 0.48), s.a), via);
		}
	}
	ALBEDO = lin(c);
	ROUGHNESS = 0.93;
	SPECULAR = 0.2;
}
