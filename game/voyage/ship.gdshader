shader_type spatial;
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"
// The Marigold's timber (voyage/ship.gd): art/timber.gdshader's look, for
// parts that must make way for the traveller. cut fades a wall that stands
// between the eye and the room; peep opens a ragged hole in whatever hangs in
// front of the traveller, as world/pieces/interior.gdshader does.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float cut : hint_range(0, 1) = 0.;
uniform float peep = 0.;
uniform vec3 feet;
varying vec3 focus;
varying float above_feet;

void vertex() {
	focus = (VIEW_MATRIX * vec4(feet + vec3(0., 1., 0.), 1.)).xyz;
	above_feet = (MODEL_MATRIX * vec4(VERTEX, 1.)).y - feet.y;
}

void fragment() {
	float noise = fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(.06711, .00584))));
	if (cut > noise) discard;
	if (peep > 0. && above_feet > .3 && VERTEX.z > focus.z + .3) {
		vec2 delta = VERTEX.xy * (focus.z / VERTEX.z) - focus.xy;
		if (smoothstep(peep * .7, peep, length(delta)) <= noise) discard;
	}
	vec2 at = UV + COLOR.a * vec2(37., 11.);
	float broad = texture(grain, at * vec2(.035, .30)).r;
	float fine = texture(grain, at * vec2(.055, 1.1) + .37).r;
	vec3 wood = pow(COLOR.rgb, vec3(2.2));
	wood = mix(wood, vec3(dot(wood, vec3(.36, .42, .22))) * vec3(1.10, 1.06, 1.0), smoothstep(.40, .65, broad) * .28);
	wood *= .92 + .34 * broad;
	wood *= mix(.80, 1.04, smoothstep(.26, .46, fine));
	ALBEDO = wood;
	ROUGHNESS = .88;
	SPECULAR = .25;
	TONE_PAINTED
}
