// shadeCv di core.js: ombreggiatura delle colline, un pixel per cella dell'altimetria (50 m)
shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D hgb : filter_nearest, repeat_disable;  // HG.b
uniform sampler2D hgv : filter_nearest, repeat_disable;  // HG.v (bit di validità), largo 1024
uniform vec2 hsize;
uniform float mn;
uniform float st;
uniform float hc;  // HG.c (metri)
float hv(int a, int b) { return mn + st * round(texelFetch(hgb, ivec2(clamp(a, 0, int(hsize.x) - 1), clamp(b, 0, int(hsize.y) - 1)), 0).r * 255.0); }
void fragment() {
	ivec2 ij = ivec2(floor(FRAGCOORD.xy));
	int i = ij.x, j = ij.y;
	float Lx = -0.5, Ly = -0.5, Lz = 0.7071, EX = 3.4;
	float dx = (hv(i + 1, j) - hv(i - 1, j)) / (2.0 * hc) * EX, dy = (hv(i, j + 1) - hv(i, j - 1)) / (2.0 * hc) * EX, n = length(vec3(dx, dy, 1.0));
	int k = j * int(hsize.x) + i;
	int byte = int(round(texelFetch(hgv, ivec2((k >> 3) % 1024, (k >> 3) / 1024), 0).r * 255.0));
	float valid = float((byte >> (7 - (k & 7))) & 1);
	float v = ((-dx * Lx - dy * Ly + Lz) / n - Lz) * (valid > 0.5 ? 1.0 : 0.35);
	if (v < 0.0) COLOR = vec4(0.0, 0.0, 0.0, round(min(95.0, -v * 300.0)) / 255.0);
	else COLOR = vec4(1.0, 1.0, 1.0, round(min(70.0, v * 240.0)) / 255.0);
}
