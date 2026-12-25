// Città 3D (0.13.2): alberi e cespugli a carte di foglie (prova di Gem): poche carte con le normali sferiche, un nucleo scuro
// dentro la chioma, colore a zone. Colore del vertice: R = tronco, G = nucleo, B = zona della chioma, A = altezza nella chioma.
// INSTANCE_CUSTOM: R = specie (0 leccio, 1 verde acido, 2 olivo, 3 sughera, 4 giallo secco, 5 macchia) / 8, G = variazione.
// Due mesh: la chioma piena e opaca (PIENA, sempre; lontano dal giocatore anche senza discard) e le carte di foglie, che compaiono
// a puntini entro r0..r1 metri (in pianta) dal bersaglio della camera.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
#include "res://shaders/c3d_comune.gdshaderinc"
uniform sampler2D foglie : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 centro;             // bersaglio della camera (m del 3D)
uniform float r0 = 16.0;
uniform float r1 = 26.0;
uniform float lontano = 0.0;     // carte: 0 alberi (a puntini lontano), -1 sempre (cespugli)
varying vec3 wpos;
varying vec3 NW;
varying vec3 scuro;
varying vec3 chiaro;
const vec3 S_SCURO[6] = vec3[6](vec3(0.118, 0.2, 0.071), vec3(0.184, 0.302, 0.078), vec3(0.29, 0.353, 0.235), vec3(0.2, 0.286, 0.11), vec3(0.353, 0.353, 0.11), vec3(0.17, 0.25, 0.094));
const vec3 S_CHIARO[6] = vec3[6](vec3(0.31, 0.435, 0.165), vec3(0.561, 0.71, 0.18), vec3(0.604, 0.663, 0.514), vec3(0.478, 0.561, 0.227), vec3(0.725, 0.631, 0.227), vec3(0.42, 0.54, 0.21));
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NW = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	bid = CUSTOM0.r;
	int sp = clamp(int(INSTANCE_CUSTOM.r * 8.0 + 0.5), 0, 5);
	float v = INSTANCE_CUSTOM.g;
	scuro = S_SCURO[sp] * (0.88 + 0.24 * v);
	chiaro = S_CHIARO[sp] * (0.9 + 0.2 * fract(v * 7.31));
}
void fragment() {
#ifndef PIENO
	if (scarta(wpos, FRAGCOORD.xy)) discard;
#endif
	if (COLOR.r > 0.5) {
		ALBEDO = lin(vec3(0.33, 0.25, 0.19) * (0.8 + 0.4 * COLOR.a));
		ROUGHNESS = 1.0;
	} else {
#ifdef PIENA
		// chioma piena (sempre, vicino e lontano): niente ritaglio, la texture fa solo chiari e scuri; vicino ci stanno sopra le carte
		vec3 c = texture(foglie, UV).rgb;
		vec3 k = mix(scuro, chiaro, clamp(COLOR.a * 0.75 + (COLOR.b - 0.5) * 0.7, 0.0, 1.0));
		ALBEDO = lin(k * (0.74 + 0.55 * dot(c, vec3(0.33))));
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(NW), 0.0)).xyz);
		ROUGHNESS = 1.0;
	}
#else
		if (lontano > -0.5) {  // carte: compaiono a puntini entro r1 dal bersaglio
			float f = smoothstep(r0, r1, length(wpos.xz - centro.xz));
			if (bayer4(FRAGCOORD.xy + vec2(2.0, 1.0)) < f) discard;
		}
		vec4 c = texture(foglie, UV);
		if (COLOR.g > 0.5) c = vec4(vec3(0.25), 1.0);
		if (c.a < 0.4) discard;
		vec3 k = mix(scuro, chiaro, clamp(COLOR.a * 0.75 + (COLOR.b - 0.5) * 0.7, 0.0, 1.0));
		ALBEDO = lin(k * (0.8 + 0.55 * dot(c.rgb, vec3(0.33))));
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(NW), 0.0)).xyz);
		ROUGHNESS = 1.0;
	}
#endif
	SPECULAR = 0.15;
}
