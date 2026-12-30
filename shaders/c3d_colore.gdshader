// Città 3D (G0.8): oggetti a colori di vertice (terrazze, alberi, lampioni, panchine, auto, statua). Nelle MultiMesh
// il colore dell'istanza moltiplica quello del vertice.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
#include "res://shaders/c3d_comune.gdshaderinc"
uniform float lucido = 0.0;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; bid = CUSTOM0.r; if (bid > 0.5 && ed_case < 0.01) VERTEX = vec3(0.0); }
void fragment() {
#ifndef PIENO
	if (scarta(wpos, FRAGCOORD.xy)) discard;
#endif
	ALBEDO = lin(COLOR.rgb);
	ROUGHNESS = mix(0.9, 0.3, lucido);
	SPECULAR = mix(0.25, 0.6, lucido);
	// COLOR.a < 1: lampada (si accende al tramonto)
	if (COLOR.a < 0.99) EMISSION = lin(COLOR.rgb) * sera * 2.0;
}
