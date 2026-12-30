// Città 3D (G0.8): tetti a coppi. UV in metri: x lungo la gronda, y su per la falda. COLOR = colore delle tegole del gioco.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
#include "res://shaders/c3d_comune.gdshaderinc"
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; bid = CUSTOM0.r; if (bid > 0.5 && ed_case < 0.01) VERTEX = vec3(0.0); }
void fragment() {
#ifndef PIENO
	if (scarta(wpos, FRAGCOORD.xy)) discard;
#endif
	float u = UV.x / 0.27, ci = floor(u), fx = fract(u);
	float v = UV.y / 0.42 + h1(ci) * 0.4, ri = floor(v), fv = fract(v);
	float aa = clamp(1.4 - fwidth(u) * 1.6, 0.0, 1.0);
	float conv = mix(0.88, 0.62 + 0.48 * sin(fx * PI), aa);
	float ov = mix(1.0, 0.72 + 0.28 * smoothstep(0.0, 0.3, fv), aa);
	// 0.13.2: più differenza tra un coppo e l'altro: tono, tinta, qualche coppo scuro (vecchio) o nuovo (più arancione)
	float ht = h1(ci * 7.0 + ri * 13.0), hc = h1(ci * 3.7 + ri * 29.0);
	float va = mix(1.0, 0.8 + 0.4 * ht, aa);
	vec3 tinta = mix(vec3(1.0), vec3(1.0 + 0.14 * (hc - 0.5), 1.0, 1.0 - 0.2 * (hc - 0.5)), aa);
	if (hc < 0.05) tinta *= mix(1.0, 0.68, aa);
	else if (hc > 0.96) tinta = mix(tinta, vec3(1.15, 0.92, 0.75), aa);
	float mac = 0.9 + 0.1 * sin(wpos.x * 0.9 + sin(wpos.z * 0.7) * 2.0);
	mac *= 0.86 + 0.26 * h1(floor(wpos.x / 7.0) + floor(wpos.z / 7.0) * 57.0);  // chiazze: tegole di case diverse
	ALBEDO = lin(COLOR.rgb * tinta * conv * ov * va * mac);
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
}
