shader_type spatial;
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"
// Trees, deadwood and standing plants of the wild woods (tools/flora). One
// painted sheet holds bark and leaves, so a tree is a single draw. Vertex
// colour: red sky light, green sway, blue its own shade, alpha moss.
//
// Whatever stands between the camera and the traveller thins out to a fine
// screen of dots, and so does a crown right in front of the camera.
uniform sampler2D atlas : filter_linear_mipmap, repeat_enable;
uniform sampler2D buds : filter_linear_mipmap, repeat_disable;   // what they wear in spring
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 walker = vec3(0., -1000., 0.);    // the traveller (meadow.gd)
uniform vec2 sheet = vec2(2048., 1024.);
uniform float bark_until = .375;               // left of this the sheet is bark
varying vec3 world;
varying float hue;
#include "res://art/patches.gdshaderinc"
#include "res://art/weather.gdshaderinc"
varying float light;
varying float lying;
varying float up;

// Which sprays turn and fall (tools/flora/paint_leaves.py SPRAYS): 1 for
// broad leaves, 0 for needles, bracken and corn.
float falls(vec2 uv) {
	int col = int(floor((uv.x - bark_until) * sheet.x / 256.));
	int row = int(floor(fract(uv.y) * 4.));
	return row == 0 || (row == 1 && col == 4) || (row == 2 && col < 4) || (row == 3 && (col == 2 || col == 3)) ? 1. : 0.;
}

// The same spray in spring (tools/flora/paint_buds.py): twigs in bud, or with
// their first small leaves. Bramble and the rest borrow the alder's.
vec4 spring(vec2 uv, bool open) {
	vec2 cell = vec2((uv.x - bark_until) * sheet.x / 256., fract(uv.y) * 4.);
	vec2 k = floor(cell);
	float kind = k.y == 0. ? floor(k.x * .5) : k.y == 1. ? 3. : k.y == 2. ? k.x : 2.;
	vec2 at = (vec2(kind, (k.y == 2. ? 2. : 0.) + (open ? 1. : 0.)) + clamp(cell - k, .004, .996)) * .25;
	vec2 pace = sheet / 1024. * .84;
	return textureGrad(buds, at, dFdx(uv) * pace, dFdy(uv) * pace);
}

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	// The whole tree leans with a gust, and each spray trembles in it.
	float gust = sin(TIME * .7 + root.x * .11 + root.z * .09) * .5 + .5;
	float lean = COLOR.g * max(world.y - root.y, 0.) * .012 * (.35 + gust);
	float flutter = COLOR.g * .045 * (.4 + gust);
	vec3 push = vec3(lean * sin(TIME * 1.1 + root.x * .3) + flutter * sin(TIME * 2.3 + COLOR.b * 40. + world.x * 1.3),
		flutter * .6 * sin(TIME * 2.9 + COLOR.b * 57.),
		lean * .6 * cos(TIME * .9 + root.z * .3) + flutter * cos(TIME * 1.9 + COLOR.b * 31. + world.z * 1.3));
	// Props turn and scale evenly, so the way back is the transpose.
	mat3 turn = mat3(MODEL_MATRIX);
	VERTEX += transpose(turn) * push / dot(turn[0], turn[0]);
	// Neighbours of one kind differ a little in colour.
	hue = patch_hash(floor(root.xz * 3.1));
	light = cloud_light(root.xz);
	lying = snow_lying(root);
	up = (MODEL_NORMAL_MATRIX * NORMAL).y;
}

float veil(vec3 at, vec3 eye) {
	// A cone from the camera, about as wide as the traveller is tall.
	vec3 goal = walker + vec3(0., .9, 0.);
	vec3 ray = goal - eye;
	float along = dot(at - eye, ray) / dot(ray, ray);
	float off = length(at - eye - ray * along);
	float wide = mix(.8, 2.7, clamp(along, 0., 1.));
	float hole = (1. - smoothstep(wide * .55, wide, off)) * smoothstep(1., .95, along) * .93;
	// Nothing may fill the lens.
	return max(hole, (1. - smoothstep(7., 16., distance(at, eye))) * 1.05);
}

void fragment() {
	bool leaf = UV.x > bark_until;
	vec4 tap = texture(atlas, UV, leaf ? -.25 : .0);
	vec3 color = tap.rgb;
	float alpha = 1.;
	if (leaf) {
		float broad = falls(UV);
		float sky = COLOR.r;
		float gone = broad * smoothstep(0., .22, year_state.y * 1.22 - COLOR.b * .80 - hue * .20);
		if (broad > .5 && year_state.x <= 0. && year_state.y > 0.) {
			// Spring: bare, then only buds, then small bright leaves, then all of
			// them. Each tree in its own time, and each spray a little apart.
			float own = hue * .65 + COLOR.b * .35;
			float grown = 1. - year_state.y;
			bool open = grown > .50 + .18 * own;
			if (grown < .72 + .26 * own) {
				// Few enough that the limbs show, and more as the leaves come.
				float share = open ? mix(.20, .85, smoothstep(.55, .92, grown)) : .10;
				gone = grown < .01 + .08 * own || COLOR.b > share ? 1. : 0.;
				tap = spring(UV, open);
				color = tap.rgb;
				// Light falls into a crown with nothing in it.
				sky = mix(open ? .30 : .62, 1., sky);
			}
		}
		// Each tree turns in its own time, and lets its sprays go one by one.
		if (gone > .5) discard;
		// Leaves keep their cover as the picture shrinks with distance.
		vec2 px = UV * sheet;
		float level = max(0., .5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
		alpha = tap.a * (1. + level * .30);
		// A spray seen edge on would be a smear: let it go.
		vec3 flat_ = normalize(cross(dFdx(world), dFdy(world)));
		alpha *= smoothstep(.10, .34, abs(dot(flat_, normalize(world - CAMERA_POSITION_WORLD))));
		color *= mix(vec3(.90, .94, .94), vec3(1.10, 1.02, .86), hue) * mix(.84, 1.12, COLOR.b);
		float turned = broad * smoothstep(0., .4, year_state.x * 1.4 - hue * .62 - COLOR.b * .38);
		if (turned > .01) {
			// Gold, orange or russet, a tree at a time.
			float bright = dot(color, vec3(.30, .60, .10));
			float kind = fract(hue * 7.31);
			vec3 dye = kind < .45 ? vec3(2.05, 1.42, .30) : kind < .78 ? vec3(2.15, .98, .26) : vec3(1.72, .72, .30);
			color = mix(color, bright * mix(dye, vec3(1.35, .88, .48), year_state.y * .7), turned * .92);
		}
		color *= mix(vec3(.34, .40, .40), vec3(.86, .83, .78), sky);
		BACKLIGHT = color * .25 * sky;
	} else {
		vec2 uv = (world.xy + vec2(.48, -.71) * world.z) * vec2(.31, .37);
		float stain = texture(grain, uv).r;
		float fine = texture(grain, uv * 4.7).r;
		color *= mix(.62, 1.28, stain) * COLOR.r * vec3(1.06, 1., .90);
		float moss = smoothstep(.42, .70, COLOR.a * .85 + (stain - .5) * .7 + (fine - .5) * .35);
		color = mix(color, mix(vec3(.10, .14, .045), vec3(.36, .42, .13), fine * .7 + stain * .3), moss * .92);
	}
	if (lying > .2) {
		// It lies on what looks up and has the sky over it.
		float rests = smoothstep(.10, .62, up * .7 + COLOR.r * .62 - .52 + (dot(tap.rgb, vec3(.33)) - .2) * (leaf ? .9 : .3)) * smoothstep(.2, 9., lying);
		color = mix(color, snow_color(.35 + .6 * COLOR.r), rests * (leaf ? .92 : .85));
		BACKLIGHT *= 1. - rests;
	}
	color *= light;
	if (PROJECTION_MATRIX[3][3] == 0.) {
		float dots = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(.06711056, .00583715))));
		if (veil(world, CAMERA_POSITION_WORLD) > dots) discard;
	}
	ALBEDO = color;
	ALPHA = alpha;
	ALPHA_SCISSOR_THRESHOLD = .42;
	ROUGHNESS = leaf ? .92 : 1.;
	SPECULAR = leaf ? .22 : .1;
	// Both faces of a spray keep the light its crown gives it.
	if (!FRONT_FACING) NORMAL = -NORMAL;
	TONE_PAINTED
}
