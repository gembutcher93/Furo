shader_type spatial;
// Contorno da fumetto dei personaggi 3D (G0.9): il guscio rovesciato, spessore quasi costante in pixel sullo schermo.
render_mode unshaded, cull_front, shadows_disabled;
uniform float spessore = 1.6;
uniform vec4 colore : source_color = vec4(0.05, 0.04, 0.04, 1.0);

void vertex() {
	// distanza dalla camera -> metri per pixel: il guscio si allarga di "spessore" pixel
	vec4 vp = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float mpp = -vp.z * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	if (PROJECTION_MATRIX[3][3] > 0.5) mpp = 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	// G0.13: VERTEX è nello spazio del modello (scalato 1,8): si divide per la scala, se no il guscio veniva 1,8 volte più
	// spesso; e al massimo 6 mm, se no a schermo piccolo (telefono, zoom normale) le mani sparivano in due palle nere
	float sc = length(MODEL_MATRIX[0].xyz);
	VERTEX += NORMAL * min(spessore * mpp, 0.006) / max(sc, 0.001);
	// G0.13: niente contorno sui capelli (posto 1 della tavolozza, colore del vertice R): sono lamine sottili e il guscio
	// rovesciato ne mostrava il retro come fili neri ("doppia parrucca"). Tutti i vertici in un punto: triangoli vuoti, niente discard
	if (int(COLOR.r * 16.0) == 1) VERTEX = vec3(0.0);
	// 0.13.1: stesso per la canotta (B = 0.5 sui vestiti): dalla giromanica si vedeva il guscio del dietro come una macchia nera
	else if (abs(COLOR.b - 0.5) < 0.1) VERTEX = vec3(0.0);
}
void fragment() { ALBEDO = colore.rgb; }
