shader_type spatial;
#include "res://art/tone.gdshaderinc"
// The Earth's statue (tools/earth_statue.py): the colours are painted on the
// model, and the stone's own grain and roughness are laid over them here. Snow
// lies on him as on any other stone.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D rough : hint_normal, repeat_enable, filter_linear_mipmap;
#include "res://art/weather.gdshaderinc"
varying vec3 world;
varying vec3 here;
varying vec3 way;
varying float up;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	here = VERTEX;
	way = NORMAL;
	up = (MODEL_NORMAL_MATRIX * NORMAL).y;
	TANGENT = normalize(cross(NORMAL, abs(NORMAL.y) > .9 ? vec3(1., 0., 0.) : vec3(0., 1., 0.)));
	BINORMAL = cross(NORMAL, TANGENT);
}

vec3 three(sampler2D from, float size) {
	vec3 w = pow(abs(way), vec3(4.));
	w /= w.x + w.y + w.z;
	return texture(from, here.zy * size).rgb * w.x + texture(from, here.xz * size).rgb * w.y + texture(from, here.xy * size).rgb * w.z;
}

void fragment() {
	float speck = three(grain, .9).r;
	float fine = three(grain, 3.1).r;
	vec3 paint = pow(COLOR.rgb, vec3(1.25));
	ALBEDO = paint * (.74 + .34 * speck + .36 * fine) * 1.15;
	float lying = snow_lying(world);
	if (lying > .05) {
		ALBEDO = mix(ALBEDO, snow_color(.75), snow_cover(lying, fine, up));
	}
	NORMAL_MAP = three(rough, .5);
	NORMAL_MAP_DEPTH = .9;
	ROUGHNESS = .95;
	SPECULAR = .25;
	TONE_PAINTED
}
