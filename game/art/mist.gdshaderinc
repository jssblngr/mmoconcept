// The haze, for whatever adds its light to what is behind it: flames, sparks and
// the skin of the water (0.59). The renderer lays the same haze over a whole
// card, clear parts and all, and what is behind has had its own already. Once
// driving snow brings it close, a campfire was a white square. Here a surface
// takes the haze only as far as it hides. Write it to FOG.
//
// What includes this has air_haze already (daylight.gd sets both).
global uniform vec3 air_reach;   // metres from the camera where haze begins, and where it is whole

vec4 misted(vec3 seen, float hides) {
	float thick = smoothstep(air_reach.x, air_reach.y, length(seen));
	return vec4(pow(air_haze, vec3(2.2)) * hides, thick);
}
