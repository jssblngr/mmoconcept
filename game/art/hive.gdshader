shader_type spatial;
render_mode ambient_light_disabled;
// The inside of the Redjaw Hive (0.49, world/hollow.gd): clay that a thousand
// small jaws have worked smooth, trodden floors, and the raw cut of the earth
// above. COLOR is what glows on it, worked out once, and its alpha how near it
// is to black. UV.x: 0 floor, 1 wall, 2 cut top; UV.y: how far up the wall, or
// how near a wall the floor is. UV2: fungus, then wax (above 0) or water.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 clay : source_color = vec3(.66, .40, .24);
uniform vec3 dark : source_color = vec3(.29, .16, .10);
uniform vec3 about : source_color = vec3(.3); // what light there is everywhere
varying vec3 world;
varying vec3 facing;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 at = vec3(world.x - 12288., world.y, world.z);
	float broad = texture(grain, at.xz * .023).r;
	float fine = texture(grain, at.xz * .17 + 3.).r;
	vec3 tone;
	ROUGHNESS = .95;
	SPECULAR = .12;
	if (UV.x < .5) {
		float grit = texture(grain, at.xz * .57 + 7.).r;
		tone = mix(dark * 1.25, clay * .82, .25 + .45 * broad + .35 * fine);
		tone *= .74 + .46 * grit;
		// Swept up against the walls, and dark where it meets them.
		tone *= 1. - .42 * UV.y;
		vec3 bed = mix(vec3(.10, .17, .14), vec3(.34, .46, .34), smoothstep(.42, .66, fine)) * (.7 + .5 * grit);
		tone = mix(tone, bed, clamp(UV2.x, 0., 1.) * smoothstep(.30, .55, broad * .6 + fine * .5));
		vec3 comb = mix(vec3(.46, .27, .12), vec3(.80, .56, .27), .5 * fine + .5 * grit);
		tone = mix(tone, comb, clamp(UV2.y, 0., 1.) * .85);
		float wet = clamp(-UV2.y, 0., 1.);
		// Still water, black but for a rim where it takes the light.
		tone = mix(tone, vec3(.10, .34, .36) * (.35 + 1.6 * UV.y + .9 * broad), wet);
		ROUGHNESS = mix(ROUGHNESS, .12, wet);
		SPECULAR = mix(SPECULAR, .6, wet);
	} else if (UV.x < 1.5) {
		// Courses of worked clay: a lip every hand's breadth, bitten unevenly.
		float along = dot(at.xz, vec2(-facing.z, facing.x));
		float chew = texture(grain, vec2(along * .21, at.y * .33)).r;
		float pick = texture(grain, vec2(along * .63, at.y * .9) + 5.).r;
		float lip = fract(at.y * 2.6 + chew * 1.3 + .12 * sin(along * 2.1));
		tone = mix(dark, clay, .35 + .5 * chew + .25 * (pick - .5));
		tone *= .70 + .40 * smoothstep(.0, .55, lip) * smoothstep(1., .86, lip);
		tone *= mix(.62, 1.08, smoothstep(.0, .5, UV.y));
		tone = mix(tone, vec3(.78, .52, .24) * (.6 + .6 * chew), clamp(UV2.y, 0., 1.) * .55 * smoothstep(.9, .2, UV.y));
		tone = mix(tone, vec3(.22, .36, .28) * (.5 + chew), clamp(UV2.x, 0., 1.) * .6 * smoothstep(.7, .1, UV.y));
	} else {
		tone = mix(dark * .55, dark * 1.1, .3 + .5 * fine) * (.8 + .4 * broad);
	}
	ALBEDO = tone * COLOR.a;
	float takes = UV.x > 1.5 ? .22 : UV.x > .5 ? 1.25 : 1.;
	// The three views all look north, so that is the side it is brighter on.
	float shade = UV.x > .5 && UV.x < 1.5 ? .62 + .38 * max(facing.z, 0.) : 1.;
	EMISSION = tone * (COLOR.rgb + about * shade) * COLOR.a * takes;
}

void light() {
	DIFFUSE_LIGHT += LIGHT_IS_DIRECTIONAL ? vec3(0.) : max(dot(NORMAL, LIGHT), 0.) * ATTENUATION * LIGHT_COLOR / PI;
}
