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
// 0.13.7: palazzi nell'editor: 1 = pieni, 0..1 = a puntini, 0 = spariti (resta la pianta disegnata a terra)
global uniform float ed_case;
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
	if (bid > 0.5 && ed_case < 0.999) return b > ed_case;
	if (bid > 0.5) {
		for (int k = 0; k < 4; k++) {
			if (abs(bid - dir_id[k]) < 0.5) {
				// 0.13.1: solo la parte del palazzo vicina alla linea camera-personaggio (8 m, sfumata fino a 11), non tutto il palazzo
				vec3 d0 = bersaglio - occhio; float L0 = length(d0); vec3 u0 = d0 / L0;
				vec3 q0 = w - occhio; float t0 = dot(q0, u0);
				float r0 = length(q0 - u0 * t0);
				// 0.13.2: in pianta solo fino a mezzo metro oltre il personaggio (la porta davanti a lui resta piena)
				vec2 dh = d0.xz; float Lh = max(length(dh), 0.01); float th = dot(q0.xz, dh / Lh);
				float vicino = (t0 > 0.0 && t0 < L0 + 1.0 && th < Lh + 0.5) ? 1.0 - smoothstep(8.0, 11.0, r0) : 0.0;
				if (b > mix(1.0, dir_a[k], vicino)) return true;
			}
		}
	}
	if (buco_on < 0.5) return false;
	vec3 d = bersaglio - occhio; float L = length(d); vec3 u = d / L;
	vec3 q = w - occhio; float t = dot(q, u);
	if (t < 0.0 || t > L - 1.2) return false;
	float r = length(q - u * t);
	return (1.0 - smoothstep(1.8, 3.2, r)) * 0.85 > b;
}
