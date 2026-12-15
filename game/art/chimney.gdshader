shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
void fragment(){
	float h = 1.-UV.y;
	vec2 p = vec2(UV.x,UV.y+TIME*.14);
	float curl = texture(grain,p*.64).r;
	float w = abs(UV.x-.24-h*(.31+curl*.22)-h*.09*sin(TIME*1.8+h*8.)-.32*(curl-.5));
	float plume = 1.-smoothstep(.01,.07+h*.23,w);
	ALBEDO = vec3(.82,.73,.63);
	ALPHA = plume*(1.-smoothstep(.02,.93,h))*.41*curl;
}
