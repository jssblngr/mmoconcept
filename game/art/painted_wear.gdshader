shader_type spatial;
// Hats, helms and aprons (headgear.gd, garb.gd). One grey sheet of four stuffs, and
// the colour from the mesh, at half strength so that it can be lighter than itself.
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"

uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
// An apron's own colour. Hats have theirs in the mesh.
instance uniform vec3 dye = vec3(1.0);

void fragment() {
	float light = texture(sheet,UV).r;
	vec3 tint = COLOR.rgb*dye;
	// Mixed in the picture's own space, as the painted figures are.
	vec3 now = tint*4.0*light;
	now *= mix(vec3(.96,1.0,1.07),vec3(1.05,1.0,.92),smoothstep(.3,.7,light));
	now = clamp(now,0.0,1.0);
	ALBEDO = now;
	ROUGHNESS = .72;
	SPECULAR = .35;
	TONE_PAINTED
}
