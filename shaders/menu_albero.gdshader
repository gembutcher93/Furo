// Sfondo del menu (0.13.1): alberi in MultiMesh. Il colore viaggia nei dati personalizzati dell'istanza (sRGB):
// col colore dell'istanza e StandardMaterial3D restavano bianchi (beige sotto il sole del tramonto, uguali al prato)
shader_type spatial;
render_mode specular_disabled;
varying vec3 col;
// 0.13.2: COLOR.r = luce (scuro sotto la chioma), COLOR.g = 0 sul tronco
void vertex() { col = COLOR.g > 0.5 ? pow(INSTANCE_CUSTOM.rgb, vec3(2.2)) * COLOR.r * 1.15 : vec3(0.1, 0.07, 0.05); }
void fragment() { ALBEDO = col; ROUGHNESS = 1.0; }
