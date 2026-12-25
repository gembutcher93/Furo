// Città 3D (G0.13): ciuffi d'erba vicino al giocatore (qualità media e alta). Ogni ciuffo guarda il colore del 2D
// sotto di sé (lo stesso riquadro `vista` del suolo): se non è erba sparisce, se lo è prende quel colore
// (più scuro alla base, più chiaro in punta). Posizioni fisse nel mondo: niente sfarfallio.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D vista : source_color, filter_linear, repeat_disable;
uniform vec4 vista_rect;
uniform float tempo = 0.0;
uniform vec2 centro;  // 0.13.1: giocatore (xz): fitti vicino, la metà oltre 18 m
varying vec3 col;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec2 uv = (o.xz - vista_rect.xy) / vista_rect.zw;
	vec3 c = textureLod(vista, clamp(uv, vec2(0.0), vec2(1.0)), 0.0).rgb;
	// come materiale() in c3d_suolo: verde (anche salvia) e non beige
	float erba = smoothstep(0.04, 0.09, c.g - c.b) * smoothstep(-0.03, 0.0, c.g - c.r);
	float dens = mix(1.0, 0.45, smoothstep(6.0, 18.0, distance(o.xz, centro)));
	if (fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 43758.5453) > dens) erba = 0.0;
	if (erba < 0.6 || uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) VERTEX = vec3(0.0);
	float h = COLOR.r;  // 0 alla base, 1 in punta
	VERTEX.xz += vec2(sin(tempo * 1.7 + o.x * 0.9), cos(tempo * 1.3 + o.z * 0.8)) * 0.06 * h * h;
	// 0.13.1: come il prato (prima la punta 1,18 volte più chiara: ciuffi grigiastri), un filo più verdi
	c = mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, 1.3);
	col = max(c, 0.0) * mix(0.62, 0.98, h);
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
