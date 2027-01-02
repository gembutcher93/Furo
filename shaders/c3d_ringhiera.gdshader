// 0.13.5: ringhiera di ferro su un rettangolo solo: UV = metri lungo, altezza 0..1. COLOR.r = ruggine.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
#include "res://shaders/c3d_comune.gdshaderinc"
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; bid = CUSTOM0.r; }
void fragment() {
	float f = fwidth(UV.x);
	float palo = abs(fract(UV.x / 1.6) - 0.5) * 1.6, sb = abs(fract(UV.x / 0.14) - 0.5) * 0.14;
	bool ferro = UV.y > 0.93 || (UV.y > 0.08 && UV.y < 0.13) || palo < 0.035;
	// da lontano le sbarre sottili sfumano in puntini fermi: niente sfarfallio
	if (!ferro) { if (f < 0.05) ferro = sb < 0.012 + f * 0.25; else ferro = bayer4(FRAGCOORD.xy) < 0.2; }
	if (COLOR.g > 0.5) {  // 0.14.3: rete metallica (UV in metri)
		vec2 r = abs(fract(vec2(UV.x + UV.y, UV.x - UV.y) / 0.12) - 0.5);
		ferro = f < 0.03 ? max(r.x, r.y) > 0.46 : bayer4(FRAGCOORD.xy) < 0.16;
		if (COLOR.b > 0.25 && COLOR.b < 0.75 && abs(fract(UV.x / 3.0) - 0.5) * 3.0 > 1.46) ferro = true;  // 0.16.1: recinto dei campi, un palo ogni 3 m
	}
	if (!ferro || scarta(wpos, FRAGCOORD.xy)) discard;
	ALBEDO = lin(mix(vec3(0.16, 0.17, 0.17), vec3(0.42, 0.24, 0.15) * (0.8 + 0.4 * h1(floor(UV.x / 0.14))), COLOR.r));
	if (COLOR.g > 0.5 && COLOR.b > 0.25) ALBEDO = COLOR.b > 0.75 ? vec3(0.82) : vec3(0.02, 0.11, 0.05);  // rete bianca (porte) o verde (recinti)
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
}
