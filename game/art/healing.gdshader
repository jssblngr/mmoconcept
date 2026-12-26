shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
uniform float strength = 1.0;
// What does the healing: an ember is gold, with a white heart (0.62), and the
// water of the font is blue as it always was.
uniform float water = 0.0;
// Somebody giving their own Health (0.68): red, and it beats like a heart
// instead of breathing.
uniform float own = 0.0;
uniform float pulse = 0.0;
#include "res://art/healing.gdshaderinc"
varying float above;    // the feet, in metres

// Camera-facing pool of light around the torso. Keep normal depth testing
// so the glow disappears behind scenery along with the traveler.
void vertex() {
	above = VERTEX.y + 0.86 * length(MODEL_MATRIX[1].xyz);
	vec3 center = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.), vec4(0.,1.,0.,0.),
			vec4(0.,0.,1.,0.), vec4(center,1.));
}

void fragment() {
	float beat = mix(0.5 + 0.5 * sin(TIME * 5.6), pulse, own);
	float r = length(UV * 2.0 - 1.0);
	float haze = 1.0 - smoothstep(0.1, 0.82 + 0.18 * beat, r);
	float core = 1.0 - smoothstep(0.0, 0.48, r);
	// Faded in the colour: beside a fire the renderer drops the alpha (firefly.gdshader).
	vec3 far = mix(vec3(0.94, 0.50, 0.13), vec3(0.02, 0.32, 1.0), water);
	vec3 near = mix(vec3(0.62, 0.52, 0.30), vec3(0.07, 0.42, 0.65), water);
	far = mix(far, vec3(0.95, 0.03, 0.02), own);
	near = mix(near, vec3(0.75, 0.07, 0.05), own);
	ALBEDO = (far * haze + near * core) * strength * mix(0.64 + 0.32 * beat, 0.30 + 0.55 * beat, own);
	// In the dark the ground would cut it off in a straight line.
	ALBEDO *= in_the_dark(0.24) * mix(smoothstep(-0.1, 0.9, above), 1.0, light_about());
	ALPHA = 1.0;
	TONE_ADDED
}
