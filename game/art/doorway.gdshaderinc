// Near a doorway between two floors of the hive (0.54, world/doorway.gd)
// both are drawn at once: this side as far as the line, and beyond it the
// other floor, moved to where the way goes on. Only the materials right by
// the line are given this; everywhere else DOORWAY is not defined.
uniform vec4 door = vec4(0., 0., 0., 1.); // a place on the line, x and z as drawn, and across it
uniform float leads = 1.;  // whether that is the way on (1) or back (-1)
uniform float beyond = 0.; // 1: this is the far floor
uniform float opened = 0.; // the end of the tunnel gives way to what is there
uniform float dims = 0.;   // 1: nothing is drawn beyond, it goes on into the dark
uniform vec3 moved = vec3(0.); // from where it is drawn to where it is

// How far past the line, which is no more even than the clay is. It must read
// the same from both sides.
float past_door(vec3 drawn) {
	vec2 d = drawn.xz - door.xy;
	float side = d.x * door.w - d.y * door.z;
	return (dot(d, door.zw) + .30 * sin(side * 1.9 + .7) + .16 * sin(side * 4.7)) * leads;
}

// The two clays run into each other for some steps: half and half at the line.
uniform vec3 meets_clay : source_color = vec3(.5);
uniform vec3 meets_dark : source_color = vec3(.3);
uniform vec3 meets_about : source_color = vec3(.3);
float mingled(vec3 drawn) {
	return dims > .5 ? 0. : .5 * opened * smoothstep(5.5, 0., abs(past_door(drawn)));
}

// How much of it is seen: 0 is not there at all.
float through_door(vec3 drawn) {
	float past = past_door(drawn);
	if (beyond > .5) {
		return past < 0. ? 0. : clamp(opened * 2. - 1., 0., 1.);
	}
	if (dims > .5) {
		return 1. - smoothstep(-.5, 6., past);
	}
	return past < 0. ? 1. : clamp(1. - opened * 2., 0., 1.);
}
