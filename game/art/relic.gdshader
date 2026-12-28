shader_type spatial;
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"
// Armour that has lain in the deep Blackspruce for years, with nobody in it
// (world/pieces/remains.gd). The sheet is tools/penobay/deep_atlas.py's. Look at
// it from inside, through a visor or a sleeve, and it is black.
uniform sampler2D picture : filter_linear_mipmap, repeat_disable;
uniform sampler2D look : filter_linear_mipmap, repeat_disable;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float years = 1.;        // how far moss and needles have come
varying vec3 world;
varying vec3 up;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	up = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 color = texture(picture, UV).rgb;
	float metal = texture(look, UV).g;
	float broad = texture(grain, world.xz * .43 + world.y * .31).r;
	float fine = texture(grain, world.xy * 1.9 + world.z * 1.3).r;
	vec3 back = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.)).xyz;
	color *= mix(vec3(1.), mix(vec3(.72, .70, .68), vec3(1.42, 1.47, 1.54), smoothstep(-.35, .8, back.y)), metal);
	// Dull, and rusted in the hollows; cloth has gone grey.
	color = mix(color, vec3(dot(color, vec3(.33))) * vec3(.80, .80, .78), .45);
	color = mix(color, vec3(.24, .13, .07) * (.7 + fine), smoothstep(.50, .70, broad * .6 + fine * .5) * metal * .75);
	// Needles and moss lie on whatever looks up.
	float lies = smoothstep(.45, .85, up.y + (fine - .5) * .7) * smoothstep(.30, .62, broad + .15) * years;
	vec3 litter = mix(vec3(.17, .11, .06), vec3(.14, .19, .07), smoothstep(.4, .6, broad)) * (.6 + .8 * fine);
	color = mix(color, litter, lies * .85);
	float inside = FRONT_FACING ? 1. : .06;
	ALBEDO = color * inside;
	ROUGHNESS = mix(.9, .46, metal * (1. - lies) * inside);
	SPECULAR = mix(.15, .6, metal * inside);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	TONE_PAINTED
}
