// 0.16.0: parete di luce della zona del torneo (cilindro aperto): righe che salgono, più forte vicino a terra
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform float giro = 690.0;  // metri attorno
void fragment() {
	float x = UV.x * giro / 6.0, y = UV.y * 110.0;
	float righe = smoothstep(0.90, 1.0, abs(fract(x) * 2.0 - 1.0)) + 0.6 * smoothstep(0.94, 1.0, abs(fract(y / 5.0 + TIME * 0.35) * 2.0 - 1.0));
	float su = smoothstep(0.0, 0.55, UV.y);  // UV.y: 0 in alto, 1 in basso
	ALBEDO = mix(vec3(1.0, 0.24, 0.5), vec3(1.0, 0.55, 0.2), 0.5 + 0.5 * sin(x * 0.15));
	ALPHA = (0.26 + 0.45 * righe) * su;
}
