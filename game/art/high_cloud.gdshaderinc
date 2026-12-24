// The painted clouds of the sky itself, for the sky (sky.gdshader) and for the
// stars behind them (stars.gdshader). speck() can come out differently on
// different graphics chips. That does no harm to a cloud or the moon's face,
// but nothing that has to look the same to everybody may use it.
float speck(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float drift(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3. - 2. * f);
	return mix(mix(speck(vec3(i, 1.)), speck(vec3(i + vec2(1., 0.), 1.)), f.x),
		mix(speck(vec3(i + vec2(0., 1.), 1.)), speck(vec3(i + vec2(1., 1.), 1.)), f.x), f.y);
}

// Long thin clouds low over the horizon: how thick toward d, 1 and over whole.
// lid is the cover, squared. The angle starts over due south, where the camera
// never looks.
float wisps(vec3 d, float lid, float time) {
	vec2 c = vec2(atan(d.x, -d.z) * 9. + time * .004, d.y * 95.);
	float cloud = drift(c) * .5 + drift(c * vec2(2.3, 1.9) + 11.) * .3 + drift(c * vec2(5.1, 3.7) + 5.) * .2;
	cloud = smoothstep(.50 - .55 * lid, .78 - .42 * lid, cloud) * mix(smoothstep(.004, .03, d.y), 1., lid) * (1. - smoothstep(.16, .40, d.y) * (1. - lid));
	return cloud * mix(1., 1.5, lid);
}
