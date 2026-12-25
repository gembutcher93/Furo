// Sfondo del menu (0.13.1): alberi in MultiMesh. Il colore viaggia nei dati personalizzati dell'istanza (sRGB):
// col colore dell'istanza e StandardMaterial3D restavano bianchi (beige sotto il sole del tramonto, uguali al prato)
shader_type spatial;
render_mode specular_disabled;
varying vec3 col;
void vertex() { col = pow(INSTANCE_CUSTOM.rgb, vec3(2.2)); }
void fragment() { ALBEDO = col; ROUGHNESS = 1.0; }
