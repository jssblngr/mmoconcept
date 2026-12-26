// A thread as thin as a hair that runs away to the east (grafted.gd). The mesh
// is only a strip: UV.x is how far along it a point is, UV.y which edge. It
// is as wide as a hair, so from the play camera only glints of it show.
shader_type spatial;
render_mode world_vertex_coords, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://art/tone.gdshaderinc"

// How slack it lies, and how much of it shows.
uniform vec2 state = vec2(0.0, 1.0);
const float LONG = 15.0;
const float HAIR = 0.0022;        // metres to either side

varying float faint;

vec3 along(vec3 from, float t) {
	float n = from.x * 1.7 + from.z * 2.3;
	float sag = -0.55 * 4.0 * t * (1.0 - t) + 2.3 * t * t;
	vec3 taut = vec3(t * LONG, sag + 0.05 * sin(TIME * 1.3 + t * 9.0 + n) * t, 0.35 * sin(n) * t + 0.06 * sin(TIME * 0.9 + t * 7.0 + n) * t);
	float lie = min(1.0, t * 7.0);
	vec3 loose = vec3(t * LONG * 0.86, -0.14 * lie, 0.30 * sin(t * 23.0 + n) * lie + 0.12 * sin(t * 61.0));
	return from + mix(taut, loose, state.x);
}

void vertex() {
	vec3 from = NODE_POSITION_WORLD;
	float t = UV.x;
	vec3 at = along(from, t);
	vec3 way = normalize(along(from, t + 0.02) - at);
	vec3 look = CAMERA_POSITION_WORLD - at;
	float far = length(look);
	float wide = HAIR;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	// Metal makes a row of beads of what is thinner than a pixel. So never thinner, and as
	// much fainter as it is wider.
	wide = max(HAIR, 1.2 * far / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y));
#endif
	faint = HAIR / wide;
	VERTEX = at + normalize(cross(way, look)) * wide * UV.y;
	NORMAL = normalize(look + vec3(0.0, far * 0.6, 0.0));
}

void fragment() {
	ALBEDO = vec3(0.80, 0.84, 0.86);
	ROUGHNESS = 0.6;
	EMISSION = vec3(0.030, 0.036, 0.042);
	ALPHA = 0.55 * faint * state.y * (1.0 - smoothstep(0.35, 1.0, UV.x));
	TONE_SHONE
	TONE_LAID_LIT
}
