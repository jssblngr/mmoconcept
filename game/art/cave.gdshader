shader_type spatial;
render_mode ambient_light_disabled;
// Inside a cave (0.46, world/pieces/cave.gd). The rock of the sea cliffs with
// nothing growing on it, and a damp earth floor where the vertex says so (no
// alpha). What light there is outside falls in through the mouth, widening and
// failing over the first several steps: daylight by day, the moon as full as
// it is by night, and with no moon a hint of where the way out lies (creator,
// 0.46). Torches light it as they light anything.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 mouth = vec3(0., -1000., 0.);
uniform vec2 way_out = vec2(0., 1.);
uniform float gain = 8.5;
uniform float clay = 0.; // the hive's mouth (0.49) is dug in red earth
uniform vec3 hint = vec3(.42, .49, .62);
global uniform vec3 air_fill;
varying vec3 world;
varying vec3 facing;
varying float day;
#include "res://art/cliff.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float span = max(length(dFdx(world)), length(dFdy(world)));
	vec3 tone;
	if (COLOR.a < .5) {
		float broad = texture(grain, world.xz * .021).r;
		float fine = texture(grain, world.xz * .19 + 3.).r;
		float grit = texture(grain, world.xz * .61 + 7.).r;
		tone = mix(vec3(.23, .19, .15), vec3(.38, .33, .27), broad * .6 + fine * .4);
		// Loose stones, and the damp between them.
		tone = mix(tone, vec3(.47, .44, .39), smoothstep(.60, .70, grit) * smoothstep(.42, .62, fine));
		tone *= .72 + .5 * grit;
		ROUGHNESS = mix(.55, 1., smoothstep(.35, .55, fine));
		SPECULAR = .25;
	} else {
		// Kept clear of the tide marks the shared rock paints near the sea.
		tone = cliff_face(grain, world + vec3(0., 40., 0.), facing, span, 0.).rgb;
		tone *= vec3(.80, .80, .84);
		ROUGHNESS = .92;
		SPECULAR = .15;
	}
	if (clay > .5) {
		float worked = texture(grain, vec2(dot(world.xz, vec2(-facing.z, facing.x)) * .2, world.y * .33)).r;
		vec3 earth = mix(vec3(.11, .052, .032), vec3(.42, .25, .15), .3 + .6 * worked);
		tone = mix(tone * vec3(1.15, .80, .60), earth, COLOR.a < .5 ? .35 : .8);
	}
	ALBEDO = tone * COLOR.rgb;
	vec2 from = world.xz - mouth.xz;
	float deep = max(-dot(from, way_out), 0.);
	float aside = abs(dot(from, vec2(-way_out.y, way_out.x)));
	float wide = 1.5 + deep * .28;
	float spill = exp(-deep / 3.6) * (1. - smoothstep(6., 12., deep));
	spill *= 1. - smoothstep(wide, wide + 1.3 + deep * .2, aside);
	// The floor takes it all, a wall by how far it looks toward the mouth,
	// and the cut top of the rock next to none.
	float takes = COLOR.a < .5 ? 1. : (.30 + .70 * max(dot(facing.xz, way_out), 0.)) * (1. - .85 * smoothstep(.55, .85, facing.y));
	vec3 sky = mix(air_fill, vec3(dot(air_fill, vec3(.3, .5, .2))), .4) * gain;
	EMISSION = ALBEDO * (min(sky, vec3(3.2)) + hint) * spill * takes;
	// The sun itself stops at the arch.
	day = .6 * (1. - smoothstep(-.5, 3.5, deep)) * takes;
}

void light() {
	float share = LIGHT_IS_DIRECTIONAL ? day : 1.;
	DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.) * ATTENUATION * LIGHT_COLOR / PI * share;
}
