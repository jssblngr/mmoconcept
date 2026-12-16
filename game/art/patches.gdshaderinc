// Broad light and shade across open ground: sunlit gold patches and cooler,
// darker hollows a few metres across. Ground and the plants on it share
// this so a tuft always matches the soil beneath it. World XZ in metres.
float patch_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float patch_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3. - 2. * f);
	return mix(mix(patch_hash(i), patch_hash(i + vec2(1., 0.)), u.x),
		mix(patch_hash(i + vec2(0., 1.)), patch_hash(i + vec2(1., 1.)), u.x), u.y);
}

vec3 patch_tint(vec2 xz) {
	float n = patch_noise(xz / 7.1) * .6 + patch_noise(xz / 2.7 + 17.) * .4;
	float sunlit = smoothstep(.3, .7, n);
	return mix(vec3(.72, .80, .74), vec3(1.10, 1.04, .86), sunlit);
}
