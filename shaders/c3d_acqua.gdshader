// 0.13.3: fontane di piazza Garibaldi e piazza Cantareddu. Tutto il movimento è qui (niente GDScript): getti ad arco che salgono e
// scendono ognuno col suo tempo, gocce, schizzi dove cadono, velo d'acqua sul fondo. UV2.x = pezzo (0 getto, 1 anello degli schizzi,
// 2 goccia, 3 fondo bagnato), UV2.y = fase del getto; UV = lungo l'arco e di traverso; COLOR.r = altezza massima / 4 m
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_schlick_ggx;
uniform float tempo = 0.0;
uniform float fisso = 0.0;  // 1 = getti sempre accesi (Cantareddu)
varying float forza;
void vertex() {
	float h = mix(clamp(sin(tempo * 1.4 + UV2.y) * 1.4, 0.0, 1.0), 0.86 + 0.14 * sin(tempo * 3.0 + UV2.y), fisso);
	forza = h;
	float alt = COLOR.r * 4.0 * h;
	if (UV2.x < 0.5) {
		VERTEX.y += alt * 4.0 * UV.x * (1.0 - UV.x) + 0.03;
		VERTEX.y += sin(UV.x * 25.0 - tempo * 14.0 + UV2.y) * 0.02 * h;
	} else if (UV2.x > 1.5 && UV2.x < 2.5) {  // goccia: corre lungo l'arco (NORMAL.xz = verso del getto, COLOR.g = posto, COLOR.b = lunghezza / 10 m)
		float t = fract(COLOR.g + tempo * 0.9);
		VERTEX.xz += NORMAL.xz * COLOR.b * 10.0 * t;
		VERTEX.y += alt * 4.0 * t * (1.0 - t) + 0.05 + (COLOR.g - 0.5) * 0.12 * h;
	}
	if (h < 0.05 && UV2.x < 2.5) VERTEX = vec3(0.0);
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	vec3 acqua = vec3(0.80, 0.90, 0.98);
	float a;
	ROUGHNESS = 0.15; SPECULAR = 0.6;
	if (UV2.x < 0.5) {
		float bordo = 1.0 - abs(UV.y * 2.0 - 1.0);
		float scorre = 0.72 + 0.28 * sin(UV.x * 40.0 - tempo * 16.0 + UV2.y * 3.0 + UV.y * 4.0);
		a = smoothstep(0.0, 0.6, bordo) * scorre * (0.45 + 0.4 * forza);
	} else if (UV2.x < 1.5) {  // due anelli che si allargano
		float r = length(UV * 2.0 - 1.0); float f = fract(tempo * 2.2 + UV2.y);
		a = (smoothstep(0.12, 0.0, abs(r - f)) + smoothstep(0.1, 0.0, abs(r - fract(f + 0.5))) * 0.6) * (1.0 - r) * forza;
	} else if (UV2.x < 2.5) a = 0.85 * smoothstep(1.0, 0.5, length(UV * 2.0 - 1.0));
	else {  // fondo: scuro e lucido, con le onde che si allargano dal centro
		float r = length(UV * 2.0 - 1.0);
		float o = sin(r * 34.0 - tempo * 3.6) * 0.5 + 0.5;
		acqua = mix(vec3(0.05, 0.07, 0.09), vec3(0.55, 0.68, 0.78), o * o * o * 0.35);
		a = 0.42 * smoothstep(1.0, 0.72, r); ROUGHNESS = 0.05;
	}
	ALBEDO = acqua; ALPHA = clamp(a, 0.0, 1.0);
}
