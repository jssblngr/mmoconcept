shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform float strength = 1.0;

// Camera-facing pool of light around the torso. Keep normal depth testing
// so the glow disappears behind scenery along with the traveler.
void vertex() {
	vec3 center = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.), vec4(0.,1.,0.,0.),
			vec4(0.,0.,1.,0.), vec4(center,1.));
}

void fragment() {
	float beat = 0.5 + 0.5 * sin(TIME * 5.6);
	float r = length(UV * 2.0 - 1.0);
	float haze = 1.0 - smoothstep(0.1, 0.82 + 0.18 * beat, r);
	float core = 1.0 - smoothstep(0.0, 0.48, r);
	// Faded in the colour: beside a fire the renderer drops the alpha (firefly.gdshader).
	ALBEDO = (vec3(0.02, 0.32, 1.0) * haze + vec3(0.07, 0.42, 0.65) * core) * strength * (0.64 + 0.32 * beat);
	ALPHA = 1.0;
}
