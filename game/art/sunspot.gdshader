shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
// Sunlight thrown on the floor by the glass, and the gleam on the brass ring
// (lighthouse_view.gd). With a soft edge, and the rings of the lens in it.
uniform float strength = 0.0;
uniform float heat = 0.0;
uniform float rings = 1.0;

void fragment() {
	float d = length(UV);
	float body = smoothstep(1., .55, d);
	float ring = .5 + .5 * sin(d * 26. - TIME * .6);
	float core = exp(-d * d * 5.);
	vec3 tint = mix(vec3(1., .80, .46), vec3(1., .93, .78), core);
	tint = mix(tint, vec3(1., .62, .26), heat * .35);
	ALBEDO = tint * (body * (.42 + .16 * ring * rings) + core * .55) * strength;
	TONE_ADDED
}
