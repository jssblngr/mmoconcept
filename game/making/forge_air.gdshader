shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://art/tone.gdshaderinc"
// Sparks, the shine round hot iron, and steam, in one draw (forge_view.gd).
// UV.x is 0 for a streak and 1 for something soft and round. COLOR.a is how
// much it hides: nothing for light, a little for steam.
global uniform vec3 air_haze;
#include "res://art/mist.gdshaderinc"

void fragment() {
	vec2 from = UV2 * 2. - 1.;
	float soft = mix(1. - abs(from.x), pow(max(0., 1. - dot(from, from)), 1.6), UV.x);
	float much = COLOR.a > 0. ? COLOR.a : 1.;
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * soft * much;
	ALPHA = COLOR.a * soft;
	FOG = misted(VERTEX, COLOR.a * soft);
	TONE_MELTED
}
