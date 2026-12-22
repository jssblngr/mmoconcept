shader_type spatial;
render_mode cull_disabled;
// Ground of one workshop tile. kinds holds one painted pixel per half metre
// (0 grass, 1 earth, 2 cobbles, 3 sand, 4 water, 5 cliff, 6 deck over water,
// stored as 40 × kind).
// Surfaces reuse the meadow's painting so tiles sit beside the old map.
uniform sampler2D kinds : filter_nearest, repeat_disable;
uniform sampler2D causeway : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 room_bounds; // centre xz, half extents
uniform float room_floor;
uniform float dim = 1.0;
uniform float pixel_size = 1.0;
varying vec2 local;
varying vec2 world_xz;
#include "res://art/patches.gdshaderinc"

void vertex() {
	local = UV;
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

int kind_at(ivec2 p) {
	ivec2 sz = textureSize(kinds, 0) - ivec2(1);
	p = clamp(p, ivec2(0), sz);
	return int(texelFetch(kinds, p, 0).r * 255.0 / 40.0 + 0.5);
}

vec3 surface(int k, vec2 field) {
	vec2 meadow = abs(mod(field, vec2(17., 44.)) - vec2(8.5, 22.)) + vec2(12., 0.);
	vec3 turf = texture(causeway, meadow / 48. + .5).rgb;
	vec2 setts = vec2(abs(mod(field.x, 2.4) - 1.2) - .6, abs(mod(field.y, 12.) - 6.) - 15.);
	vec3 cobble = texture(causeway, setts / 48. + .5).rgb;
	float g = texture(grain, field * .09).r;
	if (k == 0) {
		// Break up the mirrored meadow pattern with a second, oblique cut.
		vec2 crossfield = vec2(.67 * field.x + .42 * field.y, .67 * field.y - .42 * field.x);
		vec2 verge = abs(mod(crossfield, vec2(17., 44.)) - vec2(8.5, 22.)) + vec2(12., 0.);
		vec3 blades = texture(causeway, verge / 48. + .5).rgb;
		return mix(mix(turf, blades, .46), vec3(.34, .43, .19), .35) * (.92 + .2 * g);
	} else if (k == 1) {
		float clods = texture(grain, field * .37).r;
		return mix(vec3(.52, .39, .245), turf, .18) * (.72 + .34 * g + .22 * clods);
	} else if (k == 2) {
		return cobble * vec3(.82, .73, .64);
	} else if (k == 3) {
		float fine = texture(grain, field * .6).r;
		return mix(vec3(.74, .63, .43), turf, .1) * (.8 + .26 * g + .12 * fine);
	} else if (k == 4 || k == 6) {
		float ripple = texture(grain, field * .05 + vec2(TIME * .012, TIME * .007)).r;
		return mix(vec3(.07, .27, .30), vec3(.16, .45, .46), ripple);
	}
	float chips = texture(grain, field * .41).r;
	return vec3(.42, .40, .36) * (.55 + .5 * g + .3 * chips);
}

void fragment() {
	if (room_bounds.z > 0.0) {
		// Cut the ground over the well. On lower levels also clear the
		// near lip wherever the camera ray would strike the cellar floor.
		vec3 surface_point = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 ray = surface_point - CAMERA_POSITION_WORLD;
		vec2 below = world_xz + ray.xz * (room_floor - surface_point.y) / min(ray.y, -0.001);
		float rim = min(room_floor + 2.28, surface_point.y);
		vec2 above = world_xz + ray.xz * (rim - surface_point.y) / min(ray.y, -0.001);
		// Segment vs rectangle, including rays that cross two sides at a
		// corner without either endpoint landing inside the room.
		vec2 mid = 0.5 * (below + above) - room_bounds.xy;
		vec2 half_ray = 0.5 * (below - above);
		vec2 normal = vec2(-half_ray.y, half_ray.x);
		if (all(lessThanEqual(abs(mid), room_bounds.zw + abs(half_ray))) &&
			abs(dot(mid, normal)) <= dot(room_bounds.zw, abs(normal))) {
			discard;
		}
	}
	vec2 field = world_xz * vec2(1., -1.);
	// Blend the four nearest painted pixels, so edges are soft at pixel_size.
	vec2 t = local / pixel_size - .5;
	ivec2 i = ivec2(floor(t));
	vec2 f = fract(t);
	int a = kind_at(i);
	int b = kind_at(i + ivec2(1, 0));
	int c = kind_at(i + ivec2(0, 1));
	int d = kind_at(i + ivec2(1, 1));
	vec3 color;
	if (a == b && a == c && a == d) {
		color = surface(a, field);
	} else {
		color = mix(mix(surface(a, field), surface(b, field), f.x), mix(surface(c, field), surface(d, field), f.x), f.y);
	}
	float wet = float(a >= 4 && a != 5) + float(b >= 4 && b != 5) + float(c >= 4 && c != 5) + float(d >= 4 && d != 5);
	ALBEDO = color * patch_tint(world_xz) * dim;
	ROUGHNESS = mix(1., .35, wet * .25);
}
