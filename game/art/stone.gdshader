shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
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
	float moss = smoothstep(.55,.86,stain*.72+chips*.28+.11*up);
	vec3 shade = COLOR.rgb * (.64+.35*stain+.32*chips);
	ALBEDO = mix(shade, vec3(.33,.36,.17), moss*.77) * mix(.63,1.,smoothstep(.0,.6,world.y));
	ROUGHNESS = .96;
}
