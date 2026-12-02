// drawCanopy di core.js: a piedi le chiome degli alberi hanno un buco sfumato intorno al giocatore (destination-out)
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 centro;   // giocatore in pixel dello schermo
uniform float raggio;  // 230 px del mondo in pixel dello schermo
uniform float attivo;
void fragment() {
	vec4 c = textureLod(screen_texture, SCREEN_UV, 0.0);
	if (c.a > 0.0001) c.rgb /= c.a;
	float d = distance(FRAGCOORD.xy, centro) / raggio;
	float tolto = d < 0.55 ? mix(0.82, 0.6, d / 0.55) : (d < 1.0 ? mix(0.6, 0.0, (d - 0.55) / 0.45) : 0.0);
	c.a *= 1.0 - tolto * attivo;
	COLOR *= c;
}
