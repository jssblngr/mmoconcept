shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
// Light in the air under each window that the sun or the moon looks in at
// (0.58, walk_in.gd). One ribbon a window, laid along the light down to the
// floor or the far wall and turned to the eye.
uniform vec2 inside;       // half the room
uniform float amount = 0.;
uniform float gain = .2;
uniform vec2 sway = vec2(0.);
uniform float bolt = 0.;   // a flash of lightning: it looks in at every window
global uniform vec3 air_toward;
global uniform vec3 air_lamp;
varying vec3 at;
varying float strength;

void vertex() {
	vec3 way = -normalize(inverse(mat3(MODEL_MATRIX)) * air_toward + vec3(sway.x, 0., sway.y));
	bool side = UV2.y > .5;
	vec3 inward = side ? vec3(-sign(VERTEX.x), 0., 0.) : vec3(0., 0., -sign(VERTEX.z));
	float lit = smoothstep(0., .12, bolt);
	way = normalize(mix(way, vec3(inward.x * .72, -.62, inward.z * .72), lit));
	float faces = dot(way, inward);
	strength = smoothstep(.05, .45, faces) * (1. + 2.6 * bolt);
	float run = VERTEX.y / max(-way.y, .05);
	run = min(run, (sign(way.x) * inside.x - VERTEX.x) / (abs(way.x) < .001 ? .001 : way.x));
	run = min(run, (sign(way.z) * inside.y - VERTEX.z) / (abs(way.z) < .001 ? .001 : way.z));
	vec3 eye = normalize(inverse(mat3(MODEL_MATRIX)) * INV_VIEW_MATRIX[2].xyz);
	vec3 wide = normalize(cross(way, eye));
	at = VERTEX + way * max(run, 0.) * UV.y;
	VERTEX = at + wide * UV2.x * 1.5 * UV.x;
}

void fragment() {
	float soft = exp(-UV.x * UV.x * 3.2) * (1. - smoothstep(.7, 1., abs(UV.x)));
	float along = smoothstep(0., .5, UV.y) * (1. - .55 * smoothstep(.75, 1., UV.y));
	ALBEDO = pow(max(air_lamp, vec3(0.)), vec3(2.2)) * gain * strength * soft * along * amount;
	TONE_ADDED
}
