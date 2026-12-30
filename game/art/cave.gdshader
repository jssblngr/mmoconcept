shader_type spatial;
render_mode ambient_light_disabled;
#include "res://art/tone.gdshaderinc"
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
uniform float loam = 0.; // the Fallow (0.105) is dug in brown field soil
uniform sampler2D trodden : repeat_enable, filter_linear_mipmap; // the hive's own (art/hive.gdshader)
uniform sampler2D chewed : repeat_enable, filter_linear_mipmap;
global uniform vec3 air_fill;
#ifdef DOORWAY
#include "res://art/doorway.gdshaderinc"
#endif
varying vec3 world;
varying vec3 drawn;
varying vec3 facing;
varying float day;
#include "res://art/cliff.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	if (COLOR.a > .55 && COLOR.a < .65) {
		// Under a blanket somebody breathes, in their own time.
		VERTEX.y += max(VERTEX.y - .5, 0.) * .07 * sin(TIME * 1.15 + floor(MODEL_MATRIX[3].x * 2.) * 1.7);
	}
	drawn = world;
#ifdef DOORWAY
	world += moved;
#endif
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float there = 1.;
#ifdef DOORWAY
	there = through_door(drawn);
	if (there <= 0.) {
		discard;
	}
#endif
	float span = max(length(dFdx(world)), length(dFdy(world)));
	vec3 tone;
	vec3 hang = vec3(0.);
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
	float share = 0.;
#ifdef DOORWAY
	share = mingled(drawn);
#endif
	if (clay > .5) {
		// Red earth, and worked as it is further down.
		vec3 bent = facing;
		float beds = texture(grain, vec2((world.y + texture(grain, world.xz * .035).r * 2.2) * .43, .37)).r;
		if (COLOR.a < .5 && loam > .5) {
			// The floor of a field: the damp earth above, trodden smooth.
			tone = mix(vec3(.27, .18, .12) * (.62 + .76 * texture(grain, world.xz * .045).r), tone * vec3(1.02, .90, .76), .30);
		} else if (COLOR.a < .5) {
			vec4 mud = texture(trodden, world.xz * .135);
			float broad = texture(grain, world.xz * .023).r;
			tone = mix(vec3(.17, .085, .052), vec3(.46, .27, .16), .25 + .7 * broad) * (.50 + mud.b);
			tone *= 1. - .40 * (1. - share) * (1. - smoothstep(.22, .42, mud.b));
			bent = normalize(vec3((mud.r - .5) * 1.3, 1., (.5 - mud.g) * 1.3));
		} else {
			vec3 side = pow(abs(facing), vec3(4.));
			side /= side.x + side.y + side.z;
			vec4 near = texture(chewed, vec2(world.z, -world.y) * .5) * side.x + texture(chewed, world.xz * .5) * side.y + texture(chewed, vec2(world.x, -world.y) * .5) * side.z;
			vec4 far = texture(chewed, vec2(world.z, -world.y * 1.5) * .155) * side.x + texture(chewed, world.xz * .155) * side.y + texture(chewed, vec2(world.x, -world.y * 1.5) * .155) * side.z;
			tone = mix(vec3(.15, .070, .045), vec3(.48, .27, .155), clamp(.12 + .8 * beds + .3 * (far.b - .5), 0., 1.));
			tone *= (.55 + near.b) * (.66 + .76 * far.b) * (.60 + .40 * smoothstep(.1, .45, far.a));
			vec2 lean = (near.rg - .5) * .95 + (far.rg - .5) * 1.7;
			bent = normalize(facing + normalize(vec3(facing.z, 0., -facing.x) + vec3(0., 0., 1e-4)) * lean.x + vec3(0., 1., 0.) * lean.y);
		}
		NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.)).xyz);
		// Enough glows in here to tell a wall from a way on.
		hang = vec3(.20, .17, .10) * (.45 + .55 * clamp(bent.y * .6 + bent.z * .5, 0., 1.)) * (1. - .8 * smoothstep(.6, .9, facing.y) * step(.5, COLOR.a));
#ifdef DOORWAY
		// Toward the clay and the light of the first floor down.
		tone = mix(tone, meets_clay * (.30 + .75 * dot(tone, vec3(1.1))), share);
		hang = mix(hang, meets_about * (.30 + .70 * max(bent.y, 0.)), share);
#endif
	}
	if (loam > .5) {
		tone = mix(vec3(dot(tone, vec3(.34))), tone, .45) * vec3(1.05, .98, .86);
		if (COLOR.a > .55 && COLOR.a < .9) {
			// Straw, wood and wool have a colour of their own.
			tone = vec3(.78 + .44 * texture(grain, (world.xz + world.y) * .9).r);
			NORMAL = normalize((VIEW_MATRIX * vec4(facing, 0.)).xyz);
			hang = vec3(.16, .15, .12) * (.5 + .5 * clamp(facing.y, 0., 1.));
		}
	}
	ALBEDO = tone * COLOR.rgb * there;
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
	EMISSION = ALBEDO * ((min(sky, vec3(3.2)) + hint) * spill * takes + hang);
	// The sun itself stops at the arch.
	day = .6 * (1. - smoothstep(-.5, 3.5, deep)) * takes;
	TONE_PAINTED
	TONE_SHONE
}

void light() {
	float share = LIGHT_IS_DIRECTIONAL ? day : 1.;
	DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.) * ATTENUATION * LIGHT_COLOR / PI * share;
}
