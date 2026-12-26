shader_type spatial;
// A resident (garb.gd): a painted traveller in colours of their own, as
// painted_guise.gdshader has it, in cloth of their own as well.
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"

#define GARB
#include "res://art/painted_guise.gdshaderinc"

void fragment() {
	vec3 now = guised(texture(picture,UV).rgb,UV);
	ALBEDO = now;
	NORMAL_MAP = texture(relief,UV).rgb;
	ROUGHNESS = .85;
	SPECULAR = sheen;
	TONE_PAINTED
}
