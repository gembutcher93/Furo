// vegMiniCanvas() di core.js: vegetazione per la minimappa, 3 pixel per cella con un po' di rumore sui bordi
shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://shaders/comune.gdshaderinc"
vec3 M(int cl) {
	if (cl == 1) return vec3(196.0, 176.0, 98.0);
	if (cl == 2) return vec3(104.0, 118.0, 58.0);
	if (cl == 3) return vec3(170.0, 168.0, 150.0);
	if (cl == 4) return vec3(63.0, 127.0, 166.0);
	if (cl == 5) return vec3(124.0, 152.0, 78.0);
	if (cl == 6) return vec3(44.0, 80.0, 38.0);
	return vec3(150.0, 168.0, 90.0);
}
void fragment() {
	ivec2 ij = ivec2(floor(FRAGCOORD.xy));
	float i = float(ij.x), j = float(ij.y), S = 3.0;
	float jx = (h2(i, j) - 0.5) * 1.3 + (h2(float(ij.x >> 2), float(ij.y >> 2)) - 0.5) * 1.6;
	float jy = (h2(j + 7.0, i) - 0.5) * 1.3 + (h2(float(ij.y >> 2), float((ij.x >> 2) + 9)) - 0.5) * 1.6;
	int ix = clamp(int(floor(i / S + jx - 0.5 + 0.5 / S + 0.5)), 0, int(veg_size.x) - 1);
	int iy = clamp(int(floor(j / S + jy - 0.5 + 0.5 / S + 0.5)), 0, int(veg_size.y) - 1);
	int v = veg_at(ix, iy), f = v >> 4, cl = v & 15;
	COLOR = vec4((f >= 8 ? M(6) : M(cl)) / 255.0, 1.0);
}
