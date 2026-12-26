shader_type spatial;
// What is worn in the hair (game/ornament.gd): one sheet of small pictures, one
// material. Vertex colour: red is shade, green marks bone, which takes the light from
// above on either side, alpha is how freely the point swings with the hair it hangs on.
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"

uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform vec3 swing = vec3(0.0);

void vertex() {
	VERTEX += swing*COLOR.a;
	VERTEX.y += dot(swing,swing)*COLOR.a*1.2;
}

void fragment() {
	// In the world a flower is two or three dots. Its smallest pictures would have its
	// neighbours on the sheet mixed in, so they are never used: a poppy stays red.
	vec2 span = fwidth(UV)*512.0;
	vec4 paint = max(span.x,span.y)>5.6 ? textureLod(sheet,UV,2.5) : texture(sheet,UV);
	ALBEDO = paint.rgb*COLOR.r*1.5;
	ALPHA = paint.a;
	ALPHA_SCISSOR_THRESHOLD = .42;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	// Thin and pale, it is never dark for being lit from behind.
	NORMAL = normalize(mix(NORMAL,(VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz,.75*COLOR.g));
	ROUGHNESS = .9;
	SPECULAR = .1;
	TONE_PAINTED
}
