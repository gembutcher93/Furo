// Città 3D (G0.8): facciate generate. UV.x in campate (la parte intera è la campata), UV.y metri sopra il marciapiede
// più alto della casa; UV2 = (seme della casa, piani); COLOR = intonaco. Zoccolo di pietra, finestre con persiane,
// balconi in ferro, portoni e vetrine al piano terra, cornicione. Tutto dipende dal seme: ogni casa è diversa e resta uguale.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
#include "res://shaders/c3d_comune.gdshaderinc"
varying vec3 wpos;
varying vec2 par;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; par = UV2; bid = CUSTOM0.r; }

const float HP = 3.1;
vec3 intonaco(float s) {
	float k = h1(s * 9.31) * 9.0;
	if (k < 1.0) return vec3(0.91, 0.78, 0.48);   // giallo
	if (k < 2.0) return vec3(0.85, 0.65, 0.36);   // ocra
	if (k < 3.0) return vec3(0.89, 0.66, 0.60);   // rosa
	if (k < 4.0) return vec3(0.94, 0.89, 0.77);   // crema
	if (k < 5.0) return vec3(0.91, 0.89, 0.85);   // bianco sporco
	if (k < 6.0) return vec3(0.93, 0.75, 0.60);   // pesca
	if (k < 7.0) return vec3(0.85, 0.60, 0.49);   // salmone
	if (k < 8.0) return vec3(0.94, 0.85, 0.63);   // giallo chiaro
	return vec3(0.80, 0.72, 0.62);                // grigio caldo
}
// G0.12 (editor): seme + 10·k sceglie le persiane della casa (1 verdi, 2 marroni, 3 rosse, 4 grigie, 5 azzurre); 0 = a caso
vec3 persiana(float s, float PK) {
	if (PK > 0.5) {
		if (PK < 1.5) return vec3(0.20, 0.33, 0.21);
		if (PK < 2.5) return vec3(0.34, 0.22, 0.13);
		if (PK < 3.5) return vec3(0.52, 0.16, 0.12);
		if (PK < 4.5) return vec3(0.45, 0.46, 0.44);
		return vec3(0.27, 0.44, 0.55);
	}
	float k = h1(s * 5.7);
	if (k < 0.45) return vec3(0.20, 0.33, 0.21);   // verdi
	if (k < 0.80) return vec3(0.34, 0.22, 0.13);   // marroni
	return vec3(0.52, 0.16, 0.12);                  // rosse
}
void fragment() {
#ifndef PIENO
	if (scarta(wpos, FRAGCOORD.xy)) discard;
#endif
	float PK = floor(par.x / 10.0);
	bool libera = par.y > 50.0;  // 0.13.2: parete della porta 3D (piani + 100): al piano terra niente finestre, portoni o vetrine
	float seed = par.x - PK * 10.0, piani = libera ? par.y - 100.0 : par.y;
	float y = UV.y, bx = floor(UV.x), cx = fract(UV.x) - 0.5;
	float top = piani * HP;
	bool moderno = piani >= 4.5;
	vec3 c = COLOR.rgb;
	// case vecchie (COLOR.a = 1): un isolato di OpenStreetMap è spesso una fila di case; ogni 2–4 campate cambia l'intonaco
	float casa = floor(UV.x / (2.0 + floor(h1(seed * 3.1) * 3.0)));
	float sc = seed + casa * 0.137;
	if (COLOR.a > 0.75) c = intonaco(sc);
	float f = floor(y / HP), fy = y - f * HP;
	c *= 0.94 + 0.06 * h1(bx * 3.1 + f * 7.7 + seed * 19.0);
	float rough = 0.92, spec = 0.2;
	vec3 em = vec3(0.0);
	if (y < 0.75) {
		float bk = h1(floor(UV.x * 5.0 + floor(y / 0.25) * 0.5) + floor(y / 0.25) * 31.0 + seed);
		c = vec3(0.50, 0.47, 0.42) * (0.78 + 0.32 * bk);
		if (fract(y / 0.25) < 0.1) c *= 0.7;
	} else if (y > top - 0.4 && y < top + 0.02) {
		c = mix(c, vec3(0.92, 0.89, 0.82), 0.6);
		if (y < top - 0.28) c *= 0.72;
	} else if (y < top - 0.4 && abs(cx) < 0.49 && !(libera && y < HP)) {
		float r = h1(bx * 1.7 + f * 5.3 + seed * 11.0);
		float hw = moderno ? 0.22 : 0.16;
		vec3 vetro = vec3(0.10, 0.12, 0.15);
		bool acceso = sera > 0.5 && h1(bx * 9.1 + f * 3.3 + seed) < 0.35;
		if (f < 0.5) {
			float rp = h1(bx * 2.3 + seed * 7.0);
			if (rp < 0.3) {  // portone di legno con l'arco
				float ac = abs(cx) / 0.2;
				if (ac < 1.0 && fy > 0.0 && fy < 2.1 + 0.3 * sqrt(max(0.0, 1.0 - ac * ac))) {
					c = vec3(0.30, 0.19, 0.11) * (0.85 + 0.15 * step(0.5, fract(cx * 18.0)));
					if (abs(cx) < 0.012) c *= 0.6;
				} else if (ac < 1.15 && fy < 2.5) c = vec3(0.86, 0.83, 0.76);
			} else if (rp < 0.62 && !moderno) {  // vetrina
				if (abs(cx) < 0.36 && fy > 0.35 && fy < 2.55) {
					c = vetro; rough = 0.15; spec = 0.6;
					if (abs(cx) > 0.34 || fy < 0.45 || fy > 2.45 || abs(cx) < 0.008) c = vec3(0.18, 0.18, 0.19);
					if (sera > 0.5) em = vec3(1.0, 0.75, 0.45) * 0.5;
				} else if (abs(cx) < 0.4 && fy > 2.55 && fy < 2.95) c = mix(vec3(0.55, 0.12, 0.10), vec3(0.15, 0.28, 0.20), step(0.5, h1(bx + seed * 3.0)));  // insegna/tenda
			} else if (abs(cx) < hw && fy > 0.9 && fy < 2.2) {  // finestra con inferriata
				c = vetro; rough = 0.2; spec = 0.5;
				if (fract(cx * 30.0) < 0.15 || fract(fy * 6.0) < 0.1) c = vec3(0.08);
			}
		} else {
			bool balcone = h1(seed * 3.0 + f * 1.3) < 0.4 && h1(bx * 0.9 + seed + f) < 0.75 && !moderno;
			float hb = moderno ? 2.2 : 2.35;
			if (abs(cx) < hw && fy > 0.75 && fy < hb) {
				bool chiusa = h1(bx * 4.1 + f * 2.9 + seed * 5.0) < 0.3;
				if (moderno) {
					c = vetro; rough = 0.15; spec = 0.6;
					if (fy > hb - 0.55 - 0.6 * h1(bx + f + seed)) c = vec3(0.62, 0.60, 0.56) * (0.9 + 0.1 * step(0.5, fract(fy * 14.0)));  // tapparella
				} else if (chiusa) c = persiana(sc, PK) * (0.8 + 0.3 * step(0.4, fract(fy * 9.0)));
				else { c = vetro; rough = 0.15; spec = 0.6; if (abs(cx) < 0.01) c = vec3(0.85); if (acceso) em = vec3(1.0, 0.78, 0.5) * 0.7; }
			} else if (!moderno && abs(cx) < 2.0 * hw + 0.01 && fy > 0.75 && fy < hb) {  // persiane aperte ai lati
				c = persiana(sc, PK) * (0.8 + 0.3 * step(0.4, fract(fy * 9.0)));
			} else if (abs(cx) < hw + 0.03 && fy > 0.68 && fy < 0.75) c = vec3(0.88, 0.86, 0.8);  // davanzale
			if (balcone && abs(cx) < 2.0 * hw + 0.08 && fy > 0.62 && fy < 1.75) {
				if (fy < 0.75) c = vec3(0.55, 0.53, 0.5);
				else if (fract(cx * 26.0) < 0.22 || fy > 1.66) c = vec3(0.08, 0.08, 0.09);
			}
		}
	}
	c *= mix(0.7, 1.0, smoothstep(-0.6, 2.2, y));  // aria più scura vicino a terra
	ALBEDO = lin(c);
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = em;
}
