// drawCanopy di core.js: a piedi le chiome degli alberi hanno un buco sfumato intorno al giocatore (destination-out)
// Gradiente della web app: 0 → toglie 0,82; 0,55 → 0,6; 1 → 0 (R = 230 px del mondo).
shader_type canvas_item;
uniform vec2 centro;
uniform float raggio = 230.0;
uniform float attivo = 0.0;
varying vec2 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	float d = distance(wp, centro) / raggio;
	float tolto = d < 0.55 ? mix(0.82, 0.6, d / 0.55) : (d < 1.0 ? mix(0.6, 0.0, (d - 0.55) / 0.45) : 0.0);
	COLOR.a *= 1.0 - tolto * attivo;
}
