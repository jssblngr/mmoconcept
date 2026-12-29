shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
// Low mist on a lake (canoe/mist.gd). Everything comes from where a point lies.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 unbuilt[2];          // west, south, east, north
uniform vec2 boat;
uniform float lit = 0.;            // whether a torch burns there
global uniform vec3 air_haze;
global uniform vec3 air_lamp;
varying vec3 world;
varying flat float sheet;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	sheet = UV.x;
}

void fragment() {
	vec2 p = vec2(world.x, -world.z);
	float off = 1e6;
	for (int i = 0; i < 2; i++) off = min(off, distance(p, clamp(p, unbuilt[i].xy, unbuilt[i].zw)));
	// Banks of it that drift, each sheet another way, and wisps torn off in front.
	vec2 drift = TIME * vec2(.0035, .0016) * (1. + sheet * .4);
	float broad = texture(grain, p * .0085 + drift + sheet * .31).r;
	float torn = texture(grain, p * vec2(.022, .031) - drift * 1.7 + sheet * .17).r;
	float cloud = broad * .62 + torn * .38 - .5;
	float near = off + cloud * 80. + sheet * 6.;
	float thick = smoothstep(82., 20., near) * .68 + .30 * smoothstep(34., 12., near);
	thick *= mix(1., .30, smoothstep(9., 2.5, distance(p, boat)));
	if (thick < .004) discard;
	// The night's haze is darker than a lake with a sky in it. Mist holds what light there
	// is: the moon's, and that of a torch at the bow.
	float night = 1. - smoothstep(.12, .45, dot(air_haze, vec3(.33)));
	vec3 pale = mix(air_haze, vec3(.13, .17, .23) + air_lamp * vec3(.30, .34, .38), night);
	pale += vec3(.46, .27, .12) * lit * night * exp(-distance(p, boat) * .14);
	ALBEDO = pale * mix(.90, 1.06, clamp(.5 + cloud * 1.6, 0., 1.));
	ALPHA = clamp(thick, 0., .97);
	TONE_LAID
}
