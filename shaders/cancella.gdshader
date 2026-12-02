// scrive pixel trasparenti (per liberare una cella di un atlante)
shader_type canvas_item;
render_mode unshaded, blend_disabled;
void fragment() { COLOR = vec4(0.0); }
