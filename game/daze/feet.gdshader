// The same threads round the feet of somebody who does not move (daze/daze.gd).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
uniform float held = 0.;         // how far they have closed in, 0 to 1
uniform float beat = 0.;
uniform float light = 1.;
varying float across;
varying float shows;

vec3 along(float t, vec4 seed) {
	// Over the ground from all round, then up the legs.
	float reach = mix(1.9, .13, smoothstep(0., .62, t));
	float climb = smoothstep(.55, 1., t);
	float turn = seed.r * TAU + (seed.g - .5) * 1.6 * t + climb * (seed.g > .5 ? 3.4 : -3.4) + .16 * sin(t * 9. + seed.a * 20. + beat * .9) * (1. - climb);
	return vec3(cos(turn) * reach * (1. + .35 * climb), .05 + climb * (.35 + .45 * seed.b), sin(turn) * reach * (1. + .35 * climb));
}

void vertex() {
	float t = VERTEX.x * held;
	vec3 here = (MODELVIEW_MATRIX * vec4(along(t, COLOR), 1.)).xyz;
	vec3 next = (MODELVIEW_MATRIX * vec4(along(t + .02, COLOR), 1.)).xyz;
	vec2 way = normalize((next - here).xy + vec2(1e-5, 0.));
	across = VERTEX.y;
	here.xy += vec2(-way.y, way.x) * across * .036;
	POSITION = PROJECTION_MATRIX * vec4(here + vec3(0., 0., .05), 1.);
	shows = smoothstep(0., .25, held) * smoothstep(0., .18, VERTEX.x) * (.65 + .35 * COLOR.b);
}

void fragment() {
	ALBEDO = vec3(.86, .92, .94) * light;
	ALPHA = (1. - smoothstep(.2, 1., abs(across))) * shows * .9;
	TONE_LAID
}
