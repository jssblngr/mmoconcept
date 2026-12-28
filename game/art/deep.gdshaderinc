// SPOILERS. How far a place is into the deep Blackspruce: the same sums as deep.gd.
// xz is the world's own: east, and south.
// x how much of the grass is gone, y how dead and frosted it is.
vec2 deep_in(vec2 xz) {
	if (xz.x < 5960. || xz.x > 7680. || xz.y > -3250. || xz.y < -5100.) return vec2(0.);
	float far = distance(xz, vec2(5566., -4197.));
	float gone = smoothstep(430., 540., far) * smoothstep(5960., 6040., xz.x);
	// Grass for once, under the one hole in the roof.
	gone *= smoothstep(9., 15., distance(xz, vec2(6446., -4486.)));
	return vec2(gone, smoothstep(6850., 6990., xz.x));
}
