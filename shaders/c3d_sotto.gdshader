// 0.13.6: terra scura dietro a tutto. Quando una terrazza alta davanti al giocatore si dirada (c3d_suolo, BUCO) sotto non c'è niente:
// si vedeva il colore del cielo. Rettangolo a tutto schermo sul fondo (profondità quasi zero = lontanissimo), solo per gli sguardi verso il basso.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
void vertex() { POSITION = vec4(VERTEX.xy, 1e-6, 1.0); }
void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV.x * 2.0 - 1.0, SCREEN_UV.y * 2.0 - 1.0, 0.5, 1.0);
	vec3 d = normalize((INV_VIEW_MATRIX * vec4(v.xyz / v.w, 0.0)).xyz);
	if (d.y > -0.35) discard;  // verso l'orizzonte resta la foschia
	float n = fract(sin(dot(floor(FRAGCOORD.xy / 6.0), vec2(12.98, 78.23))) * 43758.5);
	ALBEDO = vec3(0.055, 0.037, 0.024) * (0.85 + 0.3 * n);
}
