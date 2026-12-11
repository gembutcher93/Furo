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
	VERTEX += NORMAL * spessore * mpp;
}
void fragment() { ALBEDO = colore.rgb; }
