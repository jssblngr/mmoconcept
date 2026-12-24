shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled;
uniform float strength = 1.0;
uniform float water = 0.0;    // as in healing.gdshader

void fragment() {
	float beat = 0.5 + 0.5 * sin(TIME * 5.6);
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// Faded in the colour, as in healing.gdshader.
	vec3 inner = mix(vec3(0.42, 0.22, 0.02), vec3(0.0, 0.17, 0.48), water);
	vec3 outer = mix(vec3(1.0, 0.82, 0.42), vec3(0.14, 0.74, 1.0), water);
	ALBEDO = mix(inner, outer, edge * edge) * strength * (0.55 + 0.4 * beat);
	ALPHA = 1.0;
}
