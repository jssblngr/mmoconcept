shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;
#include "res://art/tone.gdshaderinc"
// Low plants on open ground (meadow.gd): tufts of painted cards standing up to
// face the camera, stirred by the wind and parted by whoever walks through.
// INSTANCE_CUSTOM: column and row on the sheet, mirrored or not, and how far
// the tuft's three cards spread. The transform's columns hold the width and
// height, and in the third the slope of the ground.
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform vec3 walker = vec3(0., -1000., 0.);
uniform float reach = 40.;
// Creatures and dropped goods nearby: plants lie down round them so that
// nothing worth seeing is hidden. xy east and south, z how wide.
uniform vec4 low[16];
varying vec2 world_xz;
varying float height;
varying float light;
varying float lying;
varying float heath;
#include "res://art/patches.gdshaderinc"
#include "res://art/weather.gdshaderinc"
#include "res://world/room.gdshaderinc"

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float wide = MODEL_MATRIX[0].x;
	float tall = MODEL_MATRIX[1].y;
	float own = patch_hash(root.xz * 3.7 + UV2.x * 5.3);
	float spread = INSTANCE_CUSTOM.w;
	if (UV2.x > .5 && spread < .01) {
		wide = 0.;
		tall = 0.;
	} else if (spread > .01) {
		float a = (UV2.x + own * .6) * 2.094 + root.x * 7.;
		vec2 out_ = vec2(cos(a), sin(a)) * spread * mix(.6, 1.2, own);
		root += vec3(out_.x, MODEL_MATRIX[2].x * out_.x + MODEL_MATRIX[2].z * out_.y, out_.y);
		tall *= mix(.80, 1.12, own);
	}
	world_xz = root.xz;
	height = VERTEX.y;
	light = cloud_light(root.xz);
	lying = snow_lying(root);
	// Flowers are over by the end of autumn.
	bool bloom = (INSTANCE_CUSTOM.y < .5 && INSTANCE_CUSTOM.x > 3.5) || (INSTANCE_CUSTOM.y > .5 && INSTANCE_CUSTOM.y < 1.5 && INSTANCE_CUSTOM.x < 2.5);
	if (bloom) tall *= 1. - smoothstep(own * .6, own * .6 + .3, year_state.z);
	heath = INSTANCE_CUSTOM.y > 2.5 && INSTANCE_CUSTOM.x < .5 ? 1. : 0.;
	// Snow buries the low ones and leaves the tall ones standing in it.
	root.y -= lying * mix(.011, .020, own);
	if (bloom && tall < .02) wide = 0.;
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0., INV_VIEW_MATRIX[0].z));
	vec3 up = normalize(vec3(0., 1., 0.) + INV_VIEW_MATRIX[1].xyz * .7);
	// Shrink away at the edge of the scattered ground, so nothing pops in.
	// The far ones go first here, later there, so the meadow thins out.
	float ends = reach * mix(.5, 1., patch_hash(floor(root.xz * 9.)));
	float keep = 1. - smoothstep(ends - 5., ends, distance(root.xz, walker.xz));
	// Nothing stands over an open cellar, or on the lip cut away before it.
	if (over_room(root, CAMERA_POSITION_WORLD)) keep = 0.;
	float flat_ = 0.;
	for (int i = 0; i < 16; i++) {
		if (low[i].z > 0.) flat_ = max(flat_, 1. - smoothstep(low[i].z * .7, low[i].z, distance(root.xz, low[i].xy)));
	}
	tall *= 1. - .78 * flat_;
	vec3 p = root + (right * VERTEX.x * wide + up * VERTEX.y * tall) * keep;
	float bend = VERTEX.y * VERTEX.y * tall;
	float gust = sin(TIME * 1.3 + root.x * .21 + root.z * .16) * .5 + .5;
	p.x += bend * (.05 + .16 * gust) * sin(TIME * 2.6 + root.x * 1.7 + root.z * 1.3);
	vec2 away = root.xz - walker.xz;
	float push = (1. - smoothstep(.15, .85, length(away))) * step(abs(root.y - walker.y), 1.5);
	p.xz += normalize(away + vec2(.001)) * push * VERTEX.y * .34;
	p.y -= push * VERTEX.y * tall * .45;
	// Some mirrored, so the same cards do not repeat too plainly.
	if (INSTANCE_CUSTOM.z * (own - .5) < 0.) UV.x = 1. - UV.x;
	UV = (UV * .97 + .015 + INSTANCE_CUSTOM.xy) / vec2(8., 4.);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.)).xyz;
	// Lit like the ground it grows from.
	NORMAL = normalize((VIEW_MATRIX * vec4(0., 1., 0., 0.)).xyz);
}

void fragment() {
	vec4 ink = texture(atlas, UV, -.2);
	vec2 px = UV * vec2(2048., 1024.);
	float level = max(0., .5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	// Dark at the root, where the ground is, and lit toward the tips.
	vec3 color = ink.rgb * COLOR.rgb;
	color = mix(color, vec3(dot(color, vec3(.40, .52, .08))) * vec3(1.32, 1.06, .60), max(smoothstep(.0, .10, color.g - color.b), heath) * year_state.z * mix(.68, .85, heath));
	color *= patch_tint(world_xz) * mix(.66, .98, height);
	ALBEDO = mix(color, snow_color(.8), smoothstep(.35, .9, height) * smoothstep(1., 12., lying) * .62) * light;
	ALPHA = ink.a * (1. + level * .28);
	ALPHA_SCISSOR_THRESHOLD = .4;
	ROUGHNESS = 1.;
	SPECULAR = .1;
	// Both faces of a spray look up. Without this the side toward the camera
	// was lit from below: dark beside a torch, bright once the sun had set.
	if (!FRONT_FACING) NORMAL = -NORMAL;
	TONE_PAINTED
}
