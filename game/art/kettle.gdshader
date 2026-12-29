shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, shadows_disabled;
#include "res://art/tone.gdshaderinc"
// A pool of hot water in the trees (world/pieces/refuge.gd). Milky green, lighter where
// it wells up in the middle, and never quite still.
varying vec3 world;

float bead(vec2 p) {
	return sin(p.x * 3.1 + TIME * .9) * sin(p.y * 2.7 - TIME * .7) + .5 * sin(dot(p, vec2(4.3, 3.7)) + TIME * 1.6);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
	float r = length(UV);
	float move = bead(world.xz) * .5 + bead(world.zx * 1.9 + 3.) * .3;
	float rings = sin(r * 16. - TIME * 1.5) * smoothstep(1., .1, r);
	vec3 color = mix(vec3(.20, .36, .33), vec3(.09, .20, .20), smoothstep(.25, .95, r));
	color += vec3(.08, .11, .10) * smoothstep(.62, 1.1, move + rings * .3);
	// Foam where it laps the stones.
	color = mix(color, vec3(.55, .66, .62), smoothstep(.93, .985, r + move * .012) * .55);
	ALBEDO = color;
	ALPHA = mix(.80, .90, smoothstep(.3, .9, r));
	ROUGHNESS = .12;
	SPECULAR = .55;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(cos(world.x * 3. + TIME) * .06, 0., sin(world.z * 3.3 - TIME * .8) * .06, 0.)).xyz);
	TONE_LAID_LIT
}
