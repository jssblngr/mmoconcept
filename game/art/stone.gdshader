shader_type spatial;
#include "res://art/tone.gdshaderinc"
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
#include "res://art/weather.gdshaderinc"
varying vec3 world;
varying float up;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = (MODEL_NORMAL_MATRIX * NORMAL).y;
}

void fragment() {
	// Oblique projection keeps variation across both the crown and vertical faces.
	vec2 uv = (world.xy + vec2(.48,-.71)*world.z) * vec2(.13,.22);
	float stain = texture(grain, uv).r;
	float chips = texture(grain, uv*4.1).r;
	float pits = texture(grain,uv*12.).r;
	float moss = smoothstep(.51,.72,stain*.48+chips*.32+pits*.20+.11*up);
	vec3 shade = COLOR.rgb * (.42+.43*stain+.47*chips+.35*pits);
	ALBEDO = mix(shade, vec3(.29,.32,.13)*(.43+1.06*pits), moss*.83) * mix(.63,1.,smoothstep(.0,.6,world.y));
	float lying = snow_lying(world);
	if (lying > .05) ALBEDO = mix(ALBEDO, snow_color(.75), snow_cover(lying, chips, up));
	ROUGHNESS = .96;
	TONE_PAINTED
}
