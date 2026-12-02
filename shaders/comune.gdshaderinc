// Funzioni di core.js della web app (h2, vnoise, vegC, vegF, forestV) in GLSL: stessi numeri.
uniform sampler2D veg_tex : filter_nearest, repeat_disable;  // VG.b: 4 bit alti densità bosco, 4 bassi classe
uniform vec2 veg_size;   // VG.w, VG.h
uniform float vcell;     // VCELL (px)

float h2(float x, float y) {
	int xi = int(x); int yi = int(y);
	uint n = uint(xi) * 374761393u + uint(yi) * 668265263u;
	n = (n ^ (n >> 13u)) * 1274126177u;
	n = n ^ (n >> 16u);
	return float(n) / 4294967296.0;
}
float vnoise(float x, float y) {
	float ix = floor(x), iy = floor(y), fx = x - ix, fy = y - iy;
	float sx = fx * fx * (3.0 - 2.0 * fx), sy = fy * fy * (3.0 - 2.0 * fy);
	float a = h2(ix, iy), b = h2(ix + 1.0, iy), c = h2(ix, iy + 1.0), d = h2(ix + 1.0, iy + 1.0);
	return (a + (b - a) * sx) * (1.0 - sy) + (c + (d - c) * sx) * sy;
}
int veg_at(int i, int j) { return int(round(texelFetch(veg_tex, ivec2(i, j), 0).r * 255.0)); }
float veg_f(float x, float y) {
	float gx = clamp(x / vcell, 0.0, veg_size.x - 1.001), gy = clamp(y / vcell, 0.0, veg_size.y - 1.001);
	int ix = int(gx), iy = int(gy); float fx = gx - float(ix), fy = gy - float(iy);
	float a = float(veg_at(ix, iy) >> 4), b = float(veg_at(ix + 1, iy) >> 4), c = float(veg_at(ix, iy + 1) >> 4), d = float(veg_at(ix + 1, iy + 1) >> 4);
	return ((a * (1.0 - fx) + b * fx) * (1.0 - fy) + (c * (1.0 - fx) + d * fx) * fy) / 15.0;
}
int veg_c(float x, float y) {
	float wx = x + (vnoise(x / 900.0, y / 900.0) - 0.5) * 520.0, wy = y + (vnoise(x / 900.0 + 31.0, y / 900.0 + 17.0) - 0.5) * 520.0;
	int ix = clamp(int(floor(wx / vcell + 0.5)), 0, int(veg_size.x) - 1), iy = clamp(int(floor(wy / vcell + 0.5)), 0, int(veg_size.y) - 1);
	return veg_at(ix, iy) & 15;
}
float forest_v(float x, float y) {
	return veg_f(x, y) + (vnoise(x / 260.0 + 7.0, y / 260.0) - 0.5) * 0.5 + (vnoise(x / 70.0, y / 70.0 + 3.0) - 0.5) * 0.2;
}
