// Città 3D (G0.8): il suolo. Il 2D del gioco (strade, piazze, aiuole, persone) disegnato in un SubViewport
// e appoggiato sulle quote vere; fuori dal riquadro la mappa piccola (come lo sfondo del menu).
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D vista : source_color, filter_linear, repeat_disable;
uniform sampler2D mappa : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 vista_rect;   // x0, z0, larghezza, altezza (m del 3D)
uniform vec4 mappa_rect;
uniform float vista_on = 0.0;
// G0.13: grana dipinta (assets/terreno, LEGGIMI): il materiale si riconosce dal colore del 2D in quel punto
// (verde = erba, caldo e saturo = terra, grigio scuro = asfalto, chiaro poco saturo = pietra); la texture è
// fissata al suolo in metri, con mipmap e anisotropia (niente sfarfallio). Media 0,5: i colori restano quelli del 2D.
uniform sampler2D t_erba : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_terra : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_asfalto : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_pietra : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float grana = 1.0;  // 0 negli interni
// pesi [erba, terra, asfalto, pietra] dal colore (lo stesso conto di Citta3D.materiale())
vec4 materiale(vec3 c) {
	float mx = max(c.r, max(c.g, c.b)), mn = min(c.r, min(c.g, c.b));
	float sat = (mx - mn) / max(mx, 0.001);
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	float erba = smoothstep(0.04, 0.09, c.g - c.b) * smoothstep(-0.03, 0.0, c.g - c.r);  // anche il verde salvia del terreno
	float terra = (1.0 - erba) * smoothstep(0.24, 0.36, sat) * step(c.g, c.r + 0.02);
	float resto = 1.0 - erba - terra;
	float pietra = resto * smoothstep(0.4, 0.52, lum);
	return vec4(erba, terra, resto - pietra, pietra);
}
varying vec2 wxz;
void vertex() { wxz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec2 uv = (wxz - vista_rect.xy) / vista_rect.zw;
	vec3 c = texture(mappa, (wxz - mappa_rect.xy) / mappa_rect.zw).rgb;
	float e = min(min(uv.x, uv.y), min(1.0 - uv.x, 1.0 - uv.y));
	if (vista_on > 0.5 && e > 0.0) c = mix(c, texture(vista, uv).rgb, smoothstep(0.0, 0.02, e));
	if (grana > 0.0) {
		vec4 w = materiale(c);
		vec2 m = wxz;
		float g = 0.0;
		if (w.x > 0.01) g += w.x * ((texture(t_erba, m / 2.2).r - 0.5) * 0.42 + (texture(t_erba, m / 17.0).r - 0.5) * 0.2);
		if (w.y > 0.01) g += w.y * (texture(t_terra, m / 4.0).r - 0.5) * 0.28;
		if (w.z > 0.01) g += w.z * (texture(t_asfalto, m / 2.5).r - 0.5) * 0.24;
		if (w.w > 0.01) g += w.w * (texture(t_pietra, m / 3.0).r - 0.5) * 0.10;
		// 0.13.2: da vicino un'ottava più fine (asfalto, lastre, erba meno piatti), spenta dove un pixel copre più di 9 cm
		float vic = 1.0 - smoothstep(0.03, 0.09, length(fwidth(m)));
		if (vic > 0.0) g += vic * (w.x * (texture(t_erba, m / 0.6).r - 0.5) * 0.4 + w.y * (texture(t_terra, m / 0.9).r - 0.5) * 0.25
			+ w.z * (texture(t_asfalto, m / 0.55).r - 0.5) * 0.45 + w.w * (texture(t_pietra, m / 0.7 + 0.5).r - 0.5) * 0.25);
		c *= 1.0 + g * grana;
	}
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
}
