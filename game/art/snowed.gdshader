shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
#include "res://art/tone.gdshaderinc"
// Snow on whatever has a plain painted material of its own: roofs, fences,
// carts and barrels (skies.gd lays it over them as a second pass, only while
// snow lies in sight).
varying vec3 world;
varying float up;
varying float lying;
#include "res://art/weather.gdshaderinc"
#include "res://art/roofed.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	up = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
	lying = snow_lying(world);
	VERTEX += NORMAL * .012;
}

void fragment() {
	if (lying < .2 || roofed(world, .02) > .5) discard;
	float rough = cloud_noise(world.xz * 3.1 + world.y * 1.7) * .65 + cloud_noise(world.xz * 11. + 7.) * .35;
	// A roof holds snow well past the slope the ground would.
	float cover = smoothstep(0., .5, lying * .16 - rough * .8 + .05) * smoothstep(.30, .62, up + (rough - .5) * .2);
	ALBEDO = snow_color(.55 + .4 * rough);
	ROUGHNESS = .9;
	SPECULAR = .2;
	ALPHA = cover;
	TONE_LAID_LIT
}
