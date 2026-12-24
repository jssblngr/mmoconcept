// The room now open below the street (tile.gd cut_ground). The ground over it
// is cut away, and so is whatever grows there (meadow.gdshader).
uniform vec4 room_bounds; // centre xz, half extents
uniform float room_floor;

bool over_room(vec3 surface_point, vec3 eye) {
	if (room_bounds.z <= 0.0) return false;
	// Cut the ground over the well. On lower levels also clear the
	// near lip wherever the camera ray would strike the cellar floor.
	// Nor does any of it show over the top of the far wall.
	if (all(lessThan(abs(surface_point.xz - room_bounds.xy), room_bounds.zw + .15))) return true;
	vec3 ray = surface_point - eye;
	vec2 below = surface_point.xz + ray.xz * (room_floor - surface_point.y) / min(ray.y, -0.001);
	float rim = min(room_floor + 2.28, surface_point.y);
	vec2 above = surface_point.xz + ray.xz * (rim - surface_point.y) / min(ray.y, -0.001);
	// Segment vs rectangle, including rays that cross two sides at a
	// corner without either endpoint landing inside the room.
	vec2 middle = 0.5 * (below + above) - room_bounds.xy;
	vec2 half_ray = 0.5 * (below - above);
	vec2 across = vec2(-half_ray.y, half_ray.x);
	return all(lessThanEqual(abs(middle), room_bounds.zw + abs(half_ray))) &&
		abs(dot(middle, across)) <= dot(room_bounds.zw, abs(across));
}
