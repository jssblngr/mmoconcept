shader_type spatial;
render_mode depth_draw_opaque, cull_back;
#include "res://art/tone.gdshaderinc"
// The water of the pool on the hill (moonpool_view.gd). Dark teal with a little
// light of its own. When the eggs in it wake it goes over to the Moon's blue,
// and the ripples show. bright: 0 as always, 1 when it gives.
#include "res://art/moonlight.gdshaderinc"
uniform float bright = 0.;
uniform float night = 1.;
uniform vec4 eggs[7];          // east and south of the middle, how bright each is
uniform vec4 wader = vec4(0.); // where somebody stands in it, how much they stir it
varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	float r = length(at);
	float net = moon_net(at * 2.1, TIME * .8);
	float near = 0.;
	for (int i = 0; i < 7; i++) {
		vec2 d = at - eggs[i].xy;
		near += eggs[i].z * exp(-dot(d, d) * 9.);
	}
	float away = distance(at, wader.xy);
	float ring = wader.z * sin(away * 26. - TIME * 3.2) * exp(-away * 2.6);
	vec3 deep = mix(vec3(.010, .085, .110), vec3(.018, .150, .165), smoothstep(1.4, .5, r));
	vec3 own = mix(vec3(.004, .045, .055), vec3(.012, .115, .125), smoothstep(1.5, .1, r)) * (1. + .6 * net);
	vec3 thrown = mix(MOON_BLUE, MOON_PALE, clamp(near * .9 + net * .55, 0., 1.)) * (.10 + near * .75 + net * .42);
	ALBEDO = deep;
	ROUGHNESS = .16;
	SPECULAR = .6;
	NORMAL = normalize(NORMAL + vec3(ring * .22, 0., ring * .16));
	EMISSION = mix(own * mix(.45, 1., night), thrown, bright * night) + MOON_PALE * max(0., ring) * bright * night * .35;
	TONE_PAINTED
	TONE_SHONE
}
