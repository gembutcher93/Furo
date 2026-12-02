// tint() dell'intro (globalCompositeOperation 'source-atop'): il colore con l'alpha dei pixel già dipinti
shader_type canvas_item;
uniform vec4 tinta;
void fragment() {
	COLOR = vec4(tinta.rgb, texture(TEXTURE, UV).a * tinta.a);
}
