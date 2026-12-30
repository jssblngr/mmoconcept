shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;
#include "res://art/tone.gdshaderinc"
// Grass on a turf roof (world/pieces/turf_house.gd): the meadow's own cards
// (meadow.gdshader), standing on a roof, where nobody walks through them.
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
// The Fallow's hump (world/pieces/cave.gd): open where somebody stands behind it, and gone
// for whoever is under it. On a roof neither ever happens.
uniform vec3 feet = vec3(0., -1000., 0.);
uniform float reveal = 0.;
uniform vec4 mound = vec4(0.); // where its middle is and how far it reaches, so that light falls on its sides
varying vec2 world_xz;
varying vec3 focus;
varying float height;
varying float light;
varying float lying;
#include "res://art/patches.gdshaderinc"
#include "res://art/weather.gdshaderinc"

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float wide = length(MODEL_MATRIX[0].xyz);
	float tall = length(MODEL_MATRIX[1].xyz);
	float own = patch_hash(root.xz * 3.7 + UV2.x * 5.3);
	float a = (UV2.x + own * .6) * 2.094 + root.x * 7.;
	root.xz += vec2(cos(a), sin(a)) * INSTANCE_CUSTOM.w * mix(.6, 1.2, own);
	tall *= mix(.80, 1.12, own);
	world_xz = root.xz;
	height = VERTEX.y;
	light = cloud_light(root.xz);
	lying = snow_lying(root);
	bool bloom = (INSTANCE_CUSTOM.y < .5 && INSTANCE_CUSTOM.x > 3.5) || INSTANCE_CUSTOM.y > .5;
	if (bloom) tall *= 1. - smoothstep(own * .6, own * .6 + .3, year_state.z);
	root.y -= lying * mix(.011, .020, own);
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0., INV_VIEW_MATRIX[0].z));
	vec3 up = normalize(vec3(0., 1., 0.) + INV_VIEW_MATRIX[1].xyz * .7);
	vec3 p = root + right * VERTEX.x * wide + up * VERTEX.y * tall;
	float gust = sin(TIME * 1.3 + root.x * .21 + root.z * .16) * .5 + .5;
	p.x += VERTEX.y * VERTEX.y * tall * (.05 + .16 * gust) * sin(TIME * 2.6 + root.x * 1.7 + root.z * 1.3);
	if (own < .5) UV.x = 1. - UV.x;
	UV = (UV * .97 + .015 + INSTANCE_CUSTOM.xy) / vec2(8., 4.);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.)).xyz;
	vec3 stands = vec3(0., 1., 0.);
	if (mound.z > 0.) {
		vec2 q = (root.xz - mound.xy) / mound.zw;
		float side = length(q);
		stands.xz = q / max(side, .01) * smoothstep(.40, .76, side) * (1. - smoothstep(.98, 1.04, side)) * 1.15;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(stands, 0.)).xyz);
	if (mound.z > 0.) light *= 1.16 - .30 * length(stands.xz) + .16 * stands.z;
	focus = (VIEW_MATRIX * vec4(feet + vec3(0., .9, 0.), 1.)).xyz;
}

void fragment() {
	if (feet.y > -900.) {
		float noise = fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(.06711, .00584))));
		if (reveal > noise) discard;
		if (VERTEX.z > focus.z + .4) {
			vec2 delta = VERTEX.xy * (focus.z / VERTEX.z) - focus.xy;
			if (smoothstep(.97, 1.4, length(delta)) <= noise) discard;
		}
	}
	vec4 ink = texture(atlas, UV, -.2);
	vec2 px = UV * vec2(2048., 1024.);
	float level = max(0., .5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	vec3 color = ink.rgb * COLOR.rgb;
	color = mix(color, vec3(dot(color, vec3(.40, .52, .08))) * vec3(1.32, 1.06, .60), smoothstep(.0, .10, color.g - color.b) * year_state.z * .68);
	color *= patch_tint(world_xz) * mix(.66, .98, height);
	ALBEDO = mix(color, snow_color(.8), smoothstep(.35, .9, height) * smoothstep(1., 12., lying) * .62) * light;
	ALPHA = ink.a * (1. + level * .28);
	ALPHA_SCISSOR_THRESHOLD = .4;
	ROUGHNESS = 1.;
	SPECULAR = .1;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	TONE_PAINTED
}
