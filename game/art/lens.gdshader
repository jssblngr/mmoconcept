shader_type spatial;
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"
// The lighthouse glass (lighthouse_view.gd): thick greenish glass in rings. By
// day it holds the sky, at night the lamp under it.
uniform float lamp = 0.0;       // the lamp at night, 0 to 1
uniform float sun = 0.0;        // sunlight caught in it, 0 to 1
uniform float lowered = 0.0;
global uniform vec3 air_haze;
global uniform vec3 air_zenith;
global uniform vec3 air_toward;

void fragment() {
	float noise = fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(0.06711, 0.00584))));
	if (lowered > noise + .02) {
		discard;
	}
	vec3 n = normalize(NORMAL);
	float face = abs(dot(n, normalize(VIEW)));
	float rim = pow(1. - face, 2.);
	vec3 up = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.)).xyz;
	vec3 sky = mix(pow(air_haze, vec3(2.2)), pow(air_zenith, vec3(2.2)), clamp(up.y, 0., 1.));
	vec3 body = mix(vec3(.10, .24, .22), vec3(.30, .50, .44), face * .6 + .4 * UV.x);
	float glint = pow(max(dot(normalize(up), air_toward), 0.), 40.);
	vec3 colour = mix(body, sky, .25 + .5 * rim);
	vec3 warm = mix(vec3(1., .62, .22), vec3(1., .93, .74), clamp(1.3 - UV.x, 0., 1.));
	ALBEDO = colour * .5;
	EMISSION = (sky * mix(vec3(.55, .78, .74), vec3(1.), rim) * (.42 + .4 * rim)) * (1. - .8 * lamp) + vec3(1., .92, .7) * glint * .8 + warm * (lamp * (1.05 - .45 * UV.x) + sun * (1.2 - .7 * UV.x));
	ROUGHNESS = .15;
	SPECULAR = .6;
	TONE_PAINTED
	TONE_SHONE
}
