shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, fog_disabled;
#include "res://art/tone.gdshaderinc"
// The ordinary stars (star_signs.gd). VERTEX is a direction on the sphere of the
// sky, which the node turns. Each star is a small ball of light cut by that
// sphere: UV is how far from its middle, UV2.y how far off the middle was cut,
// and UV2.x how bright it is, for good. Moonlight, dusk and haze only dim
// them, the faint ones first, and never by a jump.
#include "res://art/high_cloud.gdshaderinc"
uniform float clear = 0.;       // 1 in a dark night, less by dusk and moonlight
uniform float cover = 0.;       // cloud over all of it
uniform vec3 tint = vec3(.78, .86, 1.);
uniform vec3 moon = vec3(0., 1., 0.);
varying vec3 toward;
varying float light;

void vertex() {
	toward = mat3(MODEL_MATRIX) * VERTEX;
	float seen = clear * smoothstep(.004, .06, toward.y);
	float least = (1. - UV2.x) * .75;
	float lid = cover * cover;
	light = UV2.x * smoothstep(0., 1., (seen - least) / (1. - least)) * (1. - lid) * (1. - min(wisps(toward, lid, TIME), 1.));
	// On the dome round the camera, wherever the camera is.
	VERTEX = mat3(VIEW_MATRIX) * (toward * 3700.);
}

void fragment() {
	// Behind the moon, also behind its dark side.
	float bare = smoothstep(.95, 1.03, distance(normalize(toward), moon) / .0205);
	ALBEDO = tint * light * bare * (1. - smoothstep(.1, .5, length(vec3(UV, UV2.y))));
	TONE_ADDED
}
