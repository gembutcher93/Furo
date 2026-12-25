shader_type spatial;
// Personaggi 3D (G0.10, corpi Quaternius). Colore del vertice: R = posto della tavolozza / 16, G = 1 dove va la stampa,
// B = texture dei capelli (0.25 T_Hair_1, 0.75 T_Hair_2). Vestiti e pelle hanno le UV del corpo: stampa e tatuaggi
// si dipingono sulla stessa mappa (docs/modelli-uv/). Posti come in tools/genera_vestiti.py:
// 0 pelle, 1 capelli, 2 maglia1, 3 maglia2, 4 pantaloni, 5 scarpe, 6 suola, 7 accessori, 8 calzini, 9 cappello,
// 10 occhi, 11 bianco, 12 cuciture, 13 lenti, 14 metallo.
render_mode diffuse_toon, specular_disabled, cull_disabled;
uniform vec4 tav[16];
uniform sampler2D pelle : source_color, filter_linear_mipmap;
uniform sampler2D occhi : source_color, filter_linear_mipmap;
uniform sampler2D capelli1 : source_color, filter_linear_mipmap;
uniform sampler2D capelli2 : source_color, filter_linear_mipmap;
uniform sampler2D stampa : source_color, filter_linear_mipmap;
uniform sampler2D tatuaggi : source_color, filter_linear_mipmap;
uniform float ha_stampa = 0.0;
uniform float ha_tatuaggi = 0.0;
// 0.13.1: con la canotta il reggiseno dipinto sulla pelle della donna (grigio, la pelle è arancio) prende il colore della canotta:
// dalla giromanica si vedeva come una macchia scura
uniform vec4 reggiseno = vec4(0.0);
// colore medio della pelle nelle texture di Quaternius (167, 115, 80): la pelle prende il colore della ricetta e tiene i dettagli
const vec3 PELLE_MEDIA = vec3(0.384, 0.171, 0.081);

void fragment() {
	int s = int(COLOR.r * 16.0);
	vec3 c = tav[s].rgb;
	float rough = 0.85;
	if (s == 0) {
		vec3 tp = texture(pelle, UV).rgb;
		c = clamp(c * tp / PELLE_MEDIA, 0.0, 1.0);
		if (reggiseno.a > 0.0) {
			float sat = (max(tp.r, max(tp.g, tp.b)) - min(tp.r, min(tp.g, tp.b))) / max(tp.r, 0.001);
			c = mix(c, reggiseno.rgb, reggiseno.a * (1.0 - smoothstep(0.35, 0.6, sat)));  // in lineare: pelle ~0.79, reggiseno ~0.1
		}
		if (ha_tatuaggi > 0.5) { vec4 t = texture(tatuaggi, UV); c = mix(c, t.rgb, t.a); }
	} else if (s == 10) {
		c = texture(occhi, UV).rgb; rough = 0.3;
	} else if (s == 1 && COLOR.b > 0.1) {
		vec3 t = COLOR.b < 0.5 ? texture(capelli1, UV).rgb : texture(capelli2, UV).rgb;
		c *= clamp(dot(t, vec3(0.299, 0.587, 0.114)) / 0.3, 0.4, 1.6);  // 0.3 = luminosità media in lineare
	} else if (s == 13) {
		rough = 0.15;
	} else if (s == 14) {
		rough = 0.3;
	}
	if (COLOR.g > 0.5 && ha_stampa > 0.5) { vec4 t = texture(stampa, UV); c = mix(c, t.rgb, t.a); }
	ALBEDO = c;
	ROUGHNESS = rough;
	if (!FRONT_FACING) EMISSION = c * 0.35;  // 0.13.1: il rovescio dei vestiti (dentro la canotta) non viene nero
}
