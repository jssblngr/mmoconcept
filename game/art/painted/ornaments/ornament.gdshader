shader_type spatial;
// What is worn in the hair (game/ornament.gd): one sheet of small pictures, one
// material. Vertex colour: red is shade, alpha is how freely the point swings with
// the hair it hangs on.
render_mode cull_disabled;

uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
instance uniform vec3 swing = vec3(0.0);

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
	ROUGHNESS = .9;
	SPECULAR = .1;
}
