shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, depth_draw_never, shadows_disabled;
// A plain late-afternoon sky round the camera (vista.gd): haze at the
// horizon, clearing upward. Only seen when the camera lifts on high ground.
uniform vec3 haze : source_color = vec3(.76, .83, .85);
uniform vec3 zenith : source_color = vec3(.44, .61, .78);
varying vec3 direction;

void vertex() {
	direction = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz;
}

void fragment() {
	float up = normalize(direction).y;
	ALBEDO = mix(haze, zenith, smoothstep(0.0, .45, up));
}
