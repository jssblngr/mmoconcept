shader_type spatial;
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"
// Fish (0.54, fish.gd), seen through the water over them. The nose points along
// -z. Instance colour: the back, and in alpha how silver the sides are.
// Custom data: where the tail is in its beat, how hard it beats, how far the
// fish leans to one side, and how much of it is there at all.
varying vec3 world;
varying float level;
varying float side;
varying float shown;
varying vec4 coat;
#include "res://art/water.gdshaderinc"

void vertex() {
	coat = COLOR;
	shown = INSTANCE_CUSTOM.w;
	// The wave that drives it grows toward the tail.
	float along = VERTEX.z + .5;
	float beat = sin(INSTANCE_CUSTOM.x * TAU - along * 4.2) * INSTANCE_CUSTOM.y;
	VERTEX.x += beat * (.015 + .16 * along * along);
	NORMAL = normalize(NORMAL + vec3(0., 0., beat * .5 * along));
	side = UV.x;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	vec4 here = water_at(world.xz);
	level = water_level(tidal(here.w) > 0. ? LOW : -.45, here, world.xz, 1.);
	// The moving surface makes it waver.
	vec2 slope = (textureLod(waves, world.xz / SHORT_TILE, 0.).ba - .5);
	vec3 bend = vec3(slope.x, 0., slope.y) * clamp(level - world.y, 0., 1.) * .35;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(bend, 0.)).xyz;
}

void fragment() {
	float under = max(level - world.y, .02);
	vec4 here = water_at(world.xz);
	vec3 clear = through(under * 1.5);
	// Dark above, pale below, and a bright flank between that catches the light
	// as the fish turns.
	float belly = smoothstep(.45, .95, side);
	float flank = smoothstep(.18, .5, side) * (1. - smoothstep(.62, .9, side));
	float scales = .82 + .36 * texture(foam, UV * vec2(.35, .55)).g;
	vec3 skin = mix(coat.rgb, vec3(.78, .80, .72), belly * .8) * scales;
	vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz);
	vec3 from = normalize(world - CAMERA_POSITION_WORLD);
	float flash = pow(max(dot(reflect(from, up), normalize(air_toward + vec3(0., .4, 0.))), 0.), 6.);
	skin += vec3(.75, .84, .82) * flank * coat.a * (.22 + flash * 1.5);
	vec3 body = water_body(bed_drop(here), here);
	ALBEDO = mix(body, skin * clear + body * (1. - clear), shown);
	ROUGHNESS = 1.;
	SPECULAR = 0.;
	TONE_PAINTED
}
