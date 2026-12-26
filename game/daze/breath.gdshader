// One breath in the cold, seen from any side (daze/daze.gd).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
uniform float age = 1.;          // 0 as it leaves the mouth, 1 when it has gone
uniform float light = 1.;
uniform float seed = 0.;

float spot(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3. - 2. * f);
	return mix(mix(spot(i), spot(i + vec2(1., 0.)), f.x), mix(spot(i + vec2(0., 1.)), spot(i + 1.), f.x), f.y);
}

void vertex() {
	vec3 at = (MODELVIEW_MATRIX * vec4(0., 0., 0., 1.)).xyz;
	float size = mix(.14, .62, sqrt(age));
	POSITION = PROJECTION_MATRIX * vec4(at + vec3(VERTEX.xy * vec2(1.25, .85) * size, .1), 1.);
}

void fragment() {
	float far = length(UV * 2. - 1.);
	float body = smoothstep(1., .25, far + .75 * (cloud(UV * 4. + seed - age) - .5));
	ALBEDO = vec3(.90, .95, 1.) * light;
	ALPHA = body * smoothstep(0., .10, age) * (1. - age * age) * .95;
	TONE_LAID
}
