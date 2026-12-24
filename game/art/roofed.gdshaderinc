// What is under a roof, where neither rain nor snow comes (world/roofs.gd).
// A material is told only of the roofs in its own tile, or near the traveller,
// and most tiles have none.
uniform int roof_count = 0;
uniform vec4 roof_at[24];    // world x and z of the middle, half width, half length
uniform vec4 roof_way[24];   // xy its width axis, z the height it is dry below

// 0 under the sky, 1 under a roof. soft_ is how far the edge is spread, metres.
float roofed(vec3 at_, float soft_) {
	float dry = 0.;
	for (int i = 0; i < roof_count; i++) {
		if (at_.y > roof_way[i].z) continue;
		vec2 by = at_.xz - roof_at[i].xy;
		vec2 way = roof_way[i].xy;
		vec2 left = roof_at[i].zw - abs(vec2(dot(by, way), dot(by, vec2(-way.y, way.x))));
		dry = max(dry, smoothstep(-soft_, soft_, min(left.x, left.y)));
	}
	return dry;
}
