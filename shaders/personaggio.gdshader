shader_type spatial;
// Personaggi 3D (G0.9): ogni faccia porta nel colore del vertice il suo posto della tavolozza (R = posto/16),
// G = 1 dove va la stampa della maglia. UV = proiezione frontale (vedi tools/genera_personaggi.py).
// Posti: 0 pelle, 1 capelli, 2 maglia1, 3 maglia2, 4 pantaloni, 5 scarpe, 6 suola, 7 accessori, 8 calzini,
// 9 occhi, 10 labbra, 11 rasati (capelli mescolati alla pelle), 12 cappello, 13 barba.
render_mode diffuse_toon, specular_disabled;
uniform vec4 tav[16];
uniform sampler2D stampa : source_color, filter_linear_mipmap;
uniform sampler2D tatuaggi : source_color, filter_linear_mipmap;
uniform float ha_stampa = 0.0;
uniform float ha_tatuaggi = 0.0;

void fragment() {
	int s = int(COLOR.r * 16.0);
	vec3 c = tav[s].rgb;
	if (s == 11) c = mix(tav[1].rgb, tav[0].rgb, 0.55);
	if (COLOR.g > 0.5 && ha_stampa > 0.5) { vec4 t = texture(stampa, UV); c = mix(c, t.rgb, t.a); }
	if (s == 0 && ha_tatuaggi > 0.5) { vec4 t = texture(tatuaggi, UV); c = mix(c, t.rgb, min(1.0, t.a * 1.3)); }
	ALBEDO = c;
	ROUGHNESS = 0.85;
}
