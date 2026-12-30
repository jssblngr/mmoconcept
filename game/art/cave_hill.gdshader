shader_type spatial;
#include "res://art/tone.gdshaderinc"
// The outside of a cave's hill (0.46, world/pieces/cave.gd): the sea cliffs'
// rock with turf on its ledges. It sinks away as the traveller goes in, and a
// traveller behind it is seen through a dithered hole (interior.gdshader).
// Where the vertex has no alpha it is the dark of the mouth.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 feet = vec3(0., -1000., 0.);
uniform float reveal = 0.;
uniform float clay = 0.; // the hive's mouth (0.49): a mound of baked red earth
uniform float green = 0.; // the Fallow (0.105): turf all over, and wood where alpha is .75
uniform sampler2D sward : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying vec3 facing;
#include "res://art/patches.gdshaderinc"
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
	if (clay > .5) {
		float along = dot(world.xz, vec2(-facing.z, facing.x));
		float chew = texture(grain, facing.y > .7 ? world.xz * .11 : vec2(along * .17, world.y * .30)).r;
		float pick = texture(grain, facing.y > .7 ? world.xz * .47 : vec2(along * .5, world.y * .8)).r;
		rock = mix(vec3(.16, .080, .050), vec3(.47, .285, .175), .25 + .55 * chew + .30 * pick);
		float lip = fract(world.y * 1.9 + chew * 1.2);
		rock *= facing.y > .7 ? 1. : .72 + .36 * smoothstep(0., .6, lip) * smoothstep(1., .88, lip);
	}
	if (green > .5) {
		float chew = texture(grain, facing.y > .7 ? world.xz * .13 : vec2(dot(world.xz, vec2(-facing.z, facing.x)) * .21, world.y * .34)).r;
		float fine = texture(grain, world.xz * .53 + world.y * .4).r;
		vec3 soil = mix(vec3(.17, .115, .070), vec3(.42, .30, .19), .15 + .55 * chew + .35 * fine);
		vec3 turf = texture(sward, world.xz * .22).rgb * 1.22 * patch_tint(world.xz) * vec3(1., 1.03, .9);
		rock = mix(soil, turf, smoothstep(.30, .52, facing.y + (chew - .5) * .3));
		if (COLOR.a < .9) rock = vec3(.72 + .56 * texture(grain, vec2(world.y * .35, dot(world.xz, vec2(.7)) * 1.9)).r);
	}
	ALBEDO = rock * COLOR.rgb * step(.5, COLOR.a);
	ROUGHNESS = 1.;
	SPECULAR = .1 * step(.5, COLOR.a);
	TONE_PAINTED
}
