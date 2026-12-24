// Città 3D (G0.8): tetti a coppi. UV in metri: x lungo la gronda, y su per la falda. COLOR = colore delle tegole del gioco.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
#include "res://shaders/c3d_comune.gdshaderinc"
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; bid = CUSTOM0.r; }
void fragment() {
#ifndef PIENO
	if (scarta(wpos, FRAGCOORD.xy)) discard;
#endif
	float u = UV.x / 0.27, ci = floor(u), fx = fract(u);
	float v = UV.y / 0.42 + h1(ci) * 0.4, ri = floor(v), fv = fract(v);
	float aa = clamp(1.4 - fwidth(u) * 1.6, 0.0, 1.0);
	float conv = mix(0.88, 0.62 + 0.48 * sin(fx * PI), aa);
	float ov = mix(1.0, 0.72 + 0.28 * smoothstep(0.0, 0.3, fv), aa);
	float va = mix(1.0, 0.86 + 0.28 * h1(ci * 7.0 + ri * 13.0), aa);
	float mac = 0.9 + 0.1 * sin(wpos.x * 0.9 + sin(wpos.z * 0.7) * 2.0);
	mac *= 0.86 + 0.26 * h1(floor(wpos.x / 7.0) + floor(wpos.z / 7.0) * 57.0);  // chiazze: tegole di case diverse
	ALBEDO = lin(COLOR.rgb * conv * ov * va * mac);
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
}
