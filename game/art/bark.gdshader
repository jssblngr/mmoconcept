shader_type spatial;
#include "res://art/tone.gdshaderinc"
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 uv = vec2(world.x+.47*world.z, world.y*.21);
	float furrow = texture(grain,uv*.42).r;
	float grain_light = texture(grain,uv*.91).r;
	float root = 1.-smoothstep(.1,.85,world.y+.38*grain_light);
	vec3 bark = mix(vec3(.135,.084,.059),vec3(.51,.37,.23),furrow);
	ALBEDO = mix(bark,vec3(.21,.24,.11),root)*(.52+.95*grain_light);
	ROUGHNESS = 1.;
	TONE_PAINTED
}
