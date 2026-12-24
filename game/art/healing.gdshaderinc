// The light of mending is for showing who mends whom, never for finding the way
// (the creator, 24 December): torches, and whatever else is made to give light,
// have to stay worth carrying. It is laid over the picture and lights nothing,
// so in the dark it has far less to stand against. By day it is all there, under
// a full moon about half, and with no moon or under rock only this least part.
global uniform vec3 air_dim;     // what the sky gives, and the sun or moon
global uniform vec3 air_lamp;    // (daylight.gd)

float light_about() {
	return smoothstep(0.1, 1.3, dot(air_dim + air_lamp, vec3(0.2126, 0.7152, 0.0722)));
}

float in_the_dark(float least) {
	return mix(least, 1.0, light_about());
}
