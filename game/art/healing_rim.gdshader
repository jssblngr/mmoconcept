shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled;
uniform float strength = 1.0;

void fragment() {
	float beat = 0.5 + 0.5 * sin(TIME * 5.6);
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// Faded in the colour, as in healing.gdshader.
	ALBEDO = mix(vec3(0.0, 0.17, 0.48), vec3(0.14, 0.74, 1.0), edge * edge) * strength * (0.55 + 0.4 * beat);
	ALPHA = 1.0;
}
