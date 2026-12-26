// 0.13.3: il suolo a piastrelle (Suolo3D.gd): due texture ad anello in metri del mondo; *_rett = riquadro valido (x0, z0, x1, z1)
uniform sampler2D anello0 : source_color, filter_linear, repeat_enable;
uniform sampler2D anello1 : source_color, filter_linear, repeat_enable;
uniform vec3 anello0_off;  // spostamento xz e periodo (m)
uniform vec3 anello1_off;
uniform vec4 anello0_rett = vec4(1e6);
uniform vec4 anello1_rett = vec4(1e6);
uniform float px_m = 16.0;  // pixel per metro del livello 0
float dentro_rett(vec4 r, vec2 p, float bordo) {
	vec2 a = min(p - r.xy, r.zw - p);
	return clamp(min(a.x, a.y) / bordo, 0.0, 1.0);
}
