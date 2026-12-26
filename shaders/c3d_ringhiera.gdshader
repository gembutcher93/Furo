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
	if (!ferro || scarta(wpos, FRAGCOORD.xy)) discard;
	ALBEDO = lin(mix(vec3(0.16, 0.17, 0.17), vec3(0.42, 0.24, 0.15) * (0.8 + 0.4 * h1(floor(UV.x / 0.14))), COLOR.r));
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
}
