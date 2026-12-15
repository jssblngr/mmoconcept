shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 world;
void vertex(){ world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
	vec2 uv=vec2(world.x*.071+world.z*.04,world.z*.62+world.y*.49);
	float wear=texture(grain,uv).r;
	float cut=texture(grain,uv*5.).r;
	ALBEDO=mix(COLOR.rgb,vec3(.43,.32,.18),smoothstep(.45,.74,wear)*.66)*(.23+.84*wear+.71*cut);
}
