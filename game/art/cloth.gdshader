shader_type spatial;
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"
// Lengths of dyed cloth hung out to dry (0.44). UV.y is how far down from the
// line, in metres; UV.x and COLOR.a tell one length from the next.
varying float fold;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float down = UV.y;
	float gust = .45 + .55 * (sin(TIME * .9 + root.x * .06 + root.z * .05) * .5 + .5);
	float ripple = sin(TIME * 2.6 - down * 2.4 + UV.x * 5. + COLOR.a * 40.);
	float slow = sin(TIME * 1.1 + COLOR.a * 23. + UV.x * 1.7);
	VERTEX.z += down * down * (.10 + .10 * slow) * gust + down * .045 * ripple * gust;
	VERTEX.y += down * down * .02 * slow;
	fold = sin(UV.x * 9. + COLOR.a * 30. + .3 * ripple);
	NORMAL = normalize(NORMAL + vec3(.32 * cos(UV.x * 9. + COLOR.a * 30.), .10 * ripple, 0.));
}

void fragment() {
	ALBEDO = COLOR.rgb * (.94 + .10 * fold);
	ROUGHNESS = 1.;
	SPECULAR = .1;
	// Thin enough for the sun to come through a little.
	BACKLIGHT = COLOR.rgb * .35;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	TONE_PAINTED
}
