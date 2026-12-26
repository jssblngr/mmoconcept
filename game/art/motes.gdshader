shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://art/tone.gdshaderinc"
// Dust and spores hanging in the air of the hive (0.49, world/motes.gd). Each
// keeps to its own place in the world and drifts there; those left behind come
// round again in front, so a few hundred do for the whole of it.
uniform vec3 middle = vec3(0.);          // where the traveller is
uniform vec3 box = vec3(34., 4.2, 30.);  // how far round they are drawn
uniform vec3 light = vec3(1., .8, .5);
varying float shown;

void vertex() {
	vec3 own = INSTANCE_CUSTOM.xyz;
	float pace = .5 + INSTANCE_CUSTOM.w;
	vec3 at = own * box;
	at += vec3(sin(TIME * .13 * pace + own.y * 40.), 0., cos(TIME * .11 * pace + own.x * 40.)) * 1.6;
	at.y += TIME * .05 * pace;
	vec3 from = middle - vec3(box.x * .5, .1, box.z * .5);
	vec3 place = mod(at - from, box);
	vec3 edge = min(place, box - place) / vec3(4., .8, 4.);
	shown = clamp(min(edge.x, min(edge.y, edge.z)), 0., 1.) * (.35 + .65 * pow(.5 + .5 * sin(TIME * (.5 + pace) + own.z * 60.), 3.));
	float size = .022 + .034 * own.y * own.y;
	vec3 world = from + place + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.);
}

void fragment() {
	float d = clamp(1. - length(UV - .5) * 2., 0., 1.);
	ALBEDO = light * d * d * shown * .85;
	TONE_ADDED
}
