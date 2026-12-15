shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 world;
void vertex(){ world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz; }
void fragment(){
	float ripple=texture(grain,world*vec2(.05,.21)+vec2(.025*TIME,0.)).r;
	float sun=texture(grain,world*vec2(.13,.66)+vec2(.09*TIME,.01*TIME)).r;
	ALBEDO=mix(vec3(.013,.079,.103),vec3(.084,.34,.32),ripple)+vec3(.37,.54,.51)*smoothstep(1.21,1.5,sun+ripple);
}
