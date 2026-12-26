shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
#include "res://art/tone.gdshaderinc"
// Laid over whatever stands in the water (piles, hulls, boulders), between the
// thing itself and the surface: the deeper a part of it lies, the more of the
// water's colour is in the way (0.54, sea.gd).
uniform float laid = -.45;  // the painted ground at its foot
varying vec3 world;
varying float level;
#include "res://art/water.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	// A hair nearer the camera than the thing it covers, or the two would
	// flicker. Not along the normals: flat faces would part at their edges.
	vec3 nearer = world + normalize(CAMERA_POSITION_WORLD - world) * .012;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(nearer, 1.)).xyz;
	level = water_level(laid, water_at(world.xz), world.xz, 1.);
}

void fragment() {
	float under = level - world.y;
	if (under <= 0.) discard;
	vec4 here = water_at(world.xz);
	float column = under + .4;
	vec3 body = water_body(column + bed_drop(here) * .5, here);
	ALBEDO = body * daylit(vec3(0., 1., 0.)) * .70;
	ALPHA = 1. - exp(-under * 1.35);
	TONE_LAID
}
