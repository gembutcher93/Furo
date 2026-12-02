// groundPixels() di core.js: un pezzo di terreno da 500 m, 1 pixel = 1 m (10 px del mondo)
shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://shaders/comune.gdshaderinc"
uniform vec2 origine;  // x0, y0 del pezzo (px del mondo)

vec3 gcol(int cl) {
	if (cl == 2) return vec3(108.0, 118.0, 60.0);
	if (cl == 3) return vec3(150.0, 154.0, 122.0);
	if (cl == 4) return vec3(63.0, 127.0, 166.0);
	if (cl == 5) return vec3(126.0, 152.0, 78.0);
	if (cl == 6) return vec3(88.0, 92.0, 56.0);
	return vec3(136.0, 158.0, 80.0);
}
vec3 crop(int i) {
	if (i == 0) return vec3(206.0, 182.0, 108.0);
	if (i == 1) return vec3(194.0, 172.0, 122.0);
	if (i == 2) return vec3(146.0, 114.0, 82.0);
	if (i == 3) return vec3(118.0, 150.0, 70.0);
	if (i == 4) return vec3(160.0, 176.0, 92.0);
	return vec3(214.0, 196.0, 128.0);
}
void fragment() {
	vec2 ij = floor(FRAGCOORD.xy);
	float x = origine.x + ij.x * 10.0, y = origine.y + ij.y * 10.0;
	int cl = veg_c(x, y);
	float grain = (h2(x, y) - 0.5) * 16.0;
	vec3 col = vec3(-1.0);
	if (cl == 6 || cl == 2) col = forest_v(x, y) > 0.5 ? gcol(6) : gcol(2);
	if (cl == 1) {
		float P = 1700.0, gx = floor(x / P), gy = floor(y / P);
		float b1 = 1e18, b2 = 1e18, bx = 0.0, by = 0.0;
		for (int oy = -1; oy <= 1; oy++) for (int ox = -1; ox <= 1; ox++) {
			float cx = gx + float(ox), cy = gy + float(oy);
			float px = (cx + h2(cx, cy)) * P, py = (cy + h2(cy + 9.0, cx)) * P, dd = (px - x) * (px - x) + (py - y) * (py - y);
			if (dd < b1) { b2 = b1; b1 = dd; bx = cx; by = cy; } else if (dd < b2) b2 = dd;
		}
		vec3 t = crop(int(h2(bx * 3.0, by * 5.0) * 6.0));
		float an = h2(bx, by + 77.0) * 3.14, u = x * cos(an) + y * sin(an), st = sin(u / 5.0) * 0.07;
		if (sqrt(b2) - sqrt(b1) < 22.0) col = vec3(96.0, 112.0, 60.0); else col = t * (1.0 + st);
	}
	if (col.x < 0.0) {
		col = gcol(cl);
		if (cl == 0 || cl == 5) { float v = (vnoise(x / 600.0, y / 600.0) - 0.5) * 30.0; col = vec3(col.x + v * 0.6, col.y + v, col.z + v * 0.3); }
	}
	col = col + vec3(grain, grain, grain * 0.6);
	COLOR = vec4(clamp(floor(col + 0.5), 0.0, 255.0) / 255.0, 1.0);
}
