shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
// Over the face of a Healer who is giving their own Health (0.65, traveler.gd):
// the colour goes out of it. Lit like the face itself, so that nobody glows in
// the dark for being pale.
uniform float pale = 0.0;
// Their own colour with the blood out of it, which is another for everybody.
uniform vec3 ashen : source_color = vec3(0.6, 0.6, 0.6);

void fragment() {
	float edge = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = ashen;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	ALPHA = pale * (0.55 + 0.45 * edge);
}
