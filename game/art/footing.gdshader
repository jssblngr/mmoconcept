// Soft contact shade under a character or creature. Multiplies whatever lies
// beneath, so it darkens grass, stone and water alike without its own colour.
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
uniform float depth = .5;

void fragment() {
	float r = length(UV * 2. - 1.);
	float shade = 1. - smoothstep(.12, 1., r);
	ALBEDO = mix(vec3(1.), vec3(.42, .46, .52), shade * shade * depth);
	TONE_SHADED
}
