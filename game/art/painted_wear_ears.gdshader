shader_type spatial;
// painted_wear.gdshader with holes for a Minou's ears (headgear.gd holed()).
// Hats and helms. One grey sheet of four stuffs, and
// the colour from the mesh, at half strength so that it can be lighter than itself.
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"

uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
// An apron's own colour. Hats have theirs in the mesh.
instance uniform vec3 dye = vec3(1.0);

// How far every place is from an ear: half is none, and nothing and one are reach inside and outside.
uniform sampler2D holes : filter_linear, repeat_disable;
uniform float reach;
const float ROOM = .004;
const float HEM = .006;

void fragment() {
	float off = (texture(holes,UV2).r*2.0-1.0)*reach-ROOM;
	if (off<0.0) {
		discard;
	}
	float light = texture(sheet,UV).r*mix(.45,1.0,smoothstep(HEM*.8,HEM,off));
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
