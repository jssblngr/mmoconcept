shader_type spatial;
render_mode blend_mix, depth_draw_never;
#include "res://art/tone.gdshaderinc"
// Over a friend who walks along in their sleep (server/lucid.gd): their colours are
// those of a dream, a little faded and a little blue, and more so at the edges. Lit
// like themselves, so that nobody takes them for a light at night.
//
// faint: 0, and up to 1 as the friend wakes up and the dream comes to its end. Only
// whoever dreams them sees that (client orders.gd).
uniform float faint = 0.0;

void fragment() {
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(vec3(0.60, 0.68, 0.84), vec3(0.80, 0.88, 1.0), edge);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = mix(0.25 + 0.45 * edge * edge, 0.80 + 0.15 * edge, faint);
	TONE_LAID_LIT
}
