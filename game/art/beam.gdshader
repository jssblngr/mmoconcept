shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
// Light going through the air (lighthouse_view.gd): brightest where one looks
// along most of it, gone at its edges and at its far end.
uniform float strength = 1.0;
uniform vec3 tint = vec3(1.0, .86, .60);

void fragment() {
	float through = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.7);
	float along = pow(1. - UV.y, 1.5);
	ALBEDO = tint * through * along * strength * .42;
	TONE_ADDED
}
