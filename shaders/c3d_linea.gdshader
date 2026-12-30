// 0.13.7: linee dell'editor (muri, piani, scale) larghe uguali sullo schermo a ogni distanza. Il nastro si allarga qui; TENUE = la seconda
// passata senza prova di profondità: dove un palazzo o il terreno coprono la linea resta questa, più chiara.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, blend_mix;
uniform vec2 dim = vec2(412.0, 915.0);  // misura dello schermo nelle unità dell'HUD
uniform float alfa = 1.0;
uniform float vicino = 60.0;  // m: oltre questa distanza la linea si assottiglia
void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 a = PROJECTION_MATRIX * v;
	vec4 b = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX + NORMAL * 0.5, 1.0));
	vec2 d = (b.xy * a.w - a.xy * b.w) * dim;
	d = length(d) > 1e-6 ? normalize(d) : vec2(1.0, 0.0);
	vec4 c = PROJECTION_MATRIX * vec4(v.xyz * (1.0 - min(0.5, 0.6 / max(length(v.xyz), 0.1))), 1.0);  // mezzo metro più vicina: non sfarfalla col muro
	a.xy += (vec2(-d.y, d.x) * UV.x + d * UV2.x) * UV.y * clamp(vicino / max(a.w, 0.1), 0.3, 1.0) / dim * a.w;
	if (a.w > 0.0 && c.w > 0.0) a.z = c.z / c.w * a.w;
	POSITION = a;
}
void fragment() { ALBEDO = pow(COLOR.rgb, vec3(2.2)); ALPHA = COLOR.a * alfa; }
