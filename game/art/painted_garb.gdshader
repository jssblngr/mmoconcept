shader_type spatial;
// A resident (garb.gd): a painted traveller in colours of their own, as
// painted_guise.gdshader has it, in cloth of their own as well.
render_mode cull_disabled;

#define GARB
#include "res://art/painted_guise.gdshaderinc"

void fragment() {
	vec3 now = guised(texture(picture,UV).rgb,UV,OUTPUT_IS_SRGB);
	ALBEDO = OUTPUT_IS_SRGB ? now : pow(now,vec3(2.2));
	NORMAL_MAP = texture(relief,UV).rgb;
	ROUGHNESS = .85;
	SPECULAR = sheen;
}
