// Città 3D (G0.8): parti comuni dei materiali.
// buco: quello che sta tra la camera e il giocatore si dirada a puntini (si vede chi cammina dietro un palazzo o sotto un albero);
// opaco < 1: diradato tutto (palazzi dei portici quando ci passi sotto, come la trasparenza del 2D).
uniform vec3 occhio;
uniform vec3 bersaglio;
uniform float buco_on = 0.0;
uniform float opaco = 1.0;
uniform float sera = 0.0;
// G0.13: fino a 4 edifici (numero f.bi + 1) diradati tutti interi, con la loro opacità (dissolvenza fatta dalla CPU)
uniform vec4 dir_id = vec4(-1.0);
uniform vec4 dir_a = vec4(1.0);
varying flat float bid;  // 0 giorno, 1 tramonto (finestre accese, colori più caldi)

// i colori (di vertice e scritti qui) sono scelti in sRGB come nel 2D: la luce lavora in lineare
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
float h1(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
float bayer4(vec2 p) {
	int i = int(mod(p.x, 4.0)) + int(mod(p.y, 4.0)) * 4;
	float m[16] = float[16](0., 8., 2., 10., 12., 4., 14., 6., 3., 11., 1., 9., 15., 7., 13., 5.);
	return (m[i] + 0.5) / 16.0;
}
bool scarta(vec3 w, vec2 fc) {
	float b = bayer4(fc);
	if (opaco < 0.999 && b > opaco) return true;
	if (bid > 0.5) {
		for (int k = 0; k < 4; k++) { if (abs(bid - dir_id[k]) < 0.5 && b > dir_a[k]) return true; }
	}
	if (buco_on < 0.5) return false;
	vec3 d = bersaglio - occhio; float L = length(d); vec3 u = d / L;
	vec3 q = w - occhio; float t = dot(q, u);
	if (t < 0.0 || t > L - 1.2) return false;
	float r = length(q - u * t);
	return (1.0 - smoothstep(1.8, 3.2, r)) * 0.85 > b;
}
