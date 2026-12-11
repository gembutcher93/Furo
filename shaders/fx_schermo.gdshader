shader_type canvas_item;
// effetti di sbronza e fumo (notte.js, fxApply): sfocatura, saturazione, tinta e luminosità come il filtro CSS della web app.
// G0.10: niente mipmap dello schermo (su vari telefoni Android venivano nere: schermo nero col fumo); lo schermo si copia
// con un BackBufferCopy e la sfocatura è fatta a mano con 8 campioni. "forza" sfuma l'effetto all'inizio e alla fine.
uniform sampler2D scr : hint_screen_texture, filter_linear, repeat_disable;
uniform float sfoca = 0.0;   // px dello schermo
uniform float sat = 1.0;
uniform float tinta = 0.0;   // gradi
uniform float luce = 1.0;
uniform float forza = 1.0;
void fragment() {
	vec3 o = texture(scr, SCREEN_UV).rgb;
	vec3 c = o;
	if (sfoca > 0.3) {
		vec2 px = SCREEN_PIXEL_SIZE * sfoca;
		c = o * 0.2;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398;
			c += texture(scr, SCREEN_UV + vec2(cos(a), sin(a)) * px).rgb * 0.1;
		}
	}
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(vec3(l), c, sat);
	float a = radians(tinta), cs = cos(a), sn = sin(a);
	mat3 m = mat3(
		vec3(0.213 + cs * 0.787 - sn * 0.213, 0.213 - cs * 0.213 + sn * 0.143, 0.213 - cs * 0.213 - sn * 0.787),
		vec3(0.715 - cs * 0.715 - sn * 0.715, 0.715 + cs * 0.285 + sn * 0.140, 0.715 - cs * 0.715 + sn * 0.715),
		vec3(0.072 - cs * 0.072 + sn * 0.928, 0.072 - cs * 0.072 - sn * 0.283, 0.072 + cs * 0.928 + sn * 0.072));
	c = clamp(m * c, 0.0, 1.0) * luce;
	COLOR = vec4(mix(o, clamp(c, 0.0, 1.0), clamp(forza, 0.0, 1.0)), 1.0);
}
