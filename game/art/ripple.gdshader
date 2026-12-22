shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// One ripple spreading from a wading foot (sea.gd).
uniform float age = 0.;

void fragment() {
	float r = length(UV - .5) * 2.;
	float front = mix(.16, .92, sqrt(age));
	float ring = smoothstep(.13, .0, abs(r - front)) + .45 * smoothstep(.10, .0, abs(r - front * .62));
	ALBEDO = vec3(.80, .90, .88);
	ALPHA = ring * (1. - age) * (1. - age) * .5;
}
