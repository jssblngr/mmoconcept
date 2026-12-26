shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://art/tone.gdshaderinc"
// White water along the Marigold's sides and behind her while she sails.
// UV.x runs from her side outward, UV.y in metres back from the bow. Colour red
// is how much of it there is.
uniform float way : hint_range(0, 1) = 1.;
#include "res://art/sea.gdshaderinc"
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	vec2 p = world.xz;
	float swell = .15 * sin(.9666 * sea_state.x - p.x * .157 + p.y * .031) + .07 * sin(sea_state.x * 1.57 - p.x * .24 - p.y * .16);
	VERTEX.y += swell * sea_state.z - .45 + .57 * sea_state.y + .035;
}

void fragment() {
	vec2 p = vec2(world.x, world.z - sea_state.w);
	float web = texture(foam, p * vec2(.11, .075)).r * .7 + texture(foam, p * vec2(.26, .17) + .3).r * .3;
	float froth = texture(foam, p * .21).g;
	float much = COLOR.r * way * smoothstep(1., .55, UV.x) * (.72 + .28 * sin(UV.y * .8 - sea_state.x * 2.1));
	float white = smoothstep(1. - much, 1.25 - much * .8, web + .12 * froth);
	ALBEDO = mix(vec3(.42, .58, .59), vec3(.78, .82, .81), clamp(white * .6 + froth * .5, 0., 1.)) * daylit(vec3(0., 1., 0.));
	ALPHA = white * .92;
	TONE_LAID
}
