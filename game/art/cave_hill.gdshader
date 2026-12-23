shader_type spatial;
// The outside of a cave's hill (0.46, world/pieces/cave.gd): the sea cliffs'
// rock with turf on its ledges. It sinks away as the traveller goes in, and a
// traveller behind it is seen through a dithered hole (interior.gdshader).
// Where the vertex has no alpha it is the dark of the mouth.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 feet = vec3(0., -1000., 0.);
uniform float reveal = 0.;
varying vec3 world;
varying vec3 facing;
varying vec3 focus;
#include "res://art/cliff.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	focus = (VIEW_MATRIX * vec4(feet + vec3(0., .9, 0.), 1.)).xyz;
}

void fragment() {
	float noise = fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(.06711, .00584))));
	if (reveal > noise) discard;
	if (world.y - feet.y > .12 && VERTEX.z > focus.z + .1) {
		vec2 delta = VERTEX.xy * (focus.z / VERTEX.z) - focus.xy;
		if (smoothstep(.97, 1.4, length(delta)) <= noise) discard;
	}
	float span = max(length(dFdx(world)), length(dFdy(world)));
	// Raised clear of the weed and tide marks the shared rock has by the sea.
	vec3 rock = cliff_face(grain, world + vec3(0., 40., 0.), facing, span, .9).rgb;
	ALBEDO = rock * COLOR.rgb * step(.5, COLOR.a);
	ROUGHNESS = 1.;
	SPECULAR = .1 * step(.5, COLOR.a);
}
