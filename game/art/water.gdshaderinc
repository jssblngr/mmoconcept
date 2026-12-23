// How the Reach's water moves (0.45), the same for its surface
// (world/water.gdshader), its bed (world/ground.gdshader), whatever stands or
// swims in it (art/sunken.gdshader, art/fish.gdshader) and far away
// (art/vista.gdshader).
//
// water_map is worked out once from the real banks (tools/penobay/water.py):
// the river's current, the distance to the shore and how open the coast is.
// From those, waves here keep the rules of shallow water: they travel at the
// root of g times the depth, so over a shelving beach they slow, close up,
// turn to face the shore, steepen and break, and each one runs up the sand.
// sea.gd repeats the few lines that say how high the water stands (surf_*,
// sea_height) for boats and waders. Change both together.
#include "res://art/sea.gdshaderinc"
uniform sampler2D water_map : filter_linear, repeat_disable;
// The same for the whole region, coarser (0.48): what lies past the old coast.
uniform sampler2D water_far : filter_linear, repeat_disable;

const vec4 REACH_MAP = vec4(384., 1728., 2112., 4800.); // west, south, wide, long
const vec2 REGION = vec2(7680., 10752.);                // from 0, 0
const float SEAM = 24.;                                 // one picture gives way to the other over this far
const float OMEGA = .9666;      // one wave every 6.5 seconds
const float LOW = -.45;         // still water at low tide, as the ground is laid
const float RANGE = .57;        // how far the tide lifts it
const float FLOOD = 6.5;        // how far up the beach it brings the shoreline
const float SHELF = .03;        // the water's own slope over a flooded beach
const float RUNUP = 3.2;        // how far a wave runs up the sand beyond that

// xy the current in metres a second (east, south), z metres to the shore
// (land is negative), w how open to the ocean, or below 0 how broken.
vec4 water_at(vec2 xz) {
	vec2 at = vec2(xz.x, -xz.y) - REACH_MAP.xy;
	vec2 edge = min(at, REACH_MAP.zw - at);
	float near = clamp(min(edge.x, edge.y) / SEAM, 0., 1.);
	vec4 m = vec4(0.);
	if (near > 0.) m = textureLod(water_map, vec2(at.x / REACH_MAP.z, 1. - at.y / REACH_MAP.w), 0.) * near;
	if (near < 1.) {
		vec2 uv = vec2(xz.x / REGION.x, 1. + xz.y / REGION.y);
		if (uv.x < 0. || uv.y < 0. || uv.x > 1. || uv.y > 1.) return vec4(0., 0., 47., uv.x < .3 ? 1. : 0.);
		m += textureLod(water_far, uv, 0.) * (1. - near);
	}
	m *= 255.;
	return vec4((m.r - 128.) * .0315, (128. - m.g) * .0315, m.b * .25 - 16., (m.a - 128.) / 127.);
}

// Ponds, rivers and Moonpool keep one level. The ocean has a tide.
float tidal(float open) {
	return smoothstep(0., .12, open);
}

// How far each wave has to go: seconds from here to the shore on a beach that
// shelves evenly, 2 sqrt(distance / (g slope)).
float surf_phase(float to_shore, vec2 p) {
	float late = 1.5 * sin(p.x * .019 + p.y * .013) + 1.1 * sin(p.y * .031 - p.x * .011 + 2.) + p.y * .02;
	return OMEGA * (sea_state.x + 2.6 * (sqrt(max(to_shore, 0.) + .3) - .548)) + late;
}

// Fronts climb quickly and backs fall slowly. -1 to 1.
float surf_shape(float phase) {
	return sin(phase + .5 * sin(phase));
}

// Waves come in sets.
float surf_sets(vec2 p) {
	return .72 + .28 * sin(sea_state.x * .151 + p.x * .017 - p.y * .012);
}

float sea_swell(vec2 p) {
	return .15 * sin(OMEGA * sea_state.x - p.x * .157 + p.y * .031) + .07 * sin(sea_state.x * 1.57 - p.x * .24 - p.y * .16);
}

// The surface above still water, to_shore measured from where the tide is now.
float sea_height(float to_shore, vec2 p, float open) {
	float shape = surf_shape(surf_phase(to_shore, p));
	float crest = .5 + .5 * shape;
	crest *= crest;
	float steep = smoothstep(26., 9., to_shore) * smoothstep(-.5, 5., to_shore);
	float near = smoothstep(44., 24., to_shore);
	float h = (.13 * shape * smoothstep(1., 12., to_shore) + .46 * steep * (crest - .3)) * surf_sets(p) * near;
	return (h + sea_swell(p) * (1. - near)) * max(open, 0.) * sea_state.z;
}

// Where the water's surface stands at a point of the ground this high.
float water_level(float ground, vec4 w, vec2 p, float lively) {
	float tide = tidal(w.w);
	float shore = w.z + FLOOD * sea_state.y * tide;
	if (tide <= 0. || shore <= 0. || ground > 1.) return ground;
	float still = LOW + RANGE * sea_state.y * tide;
	float y = max(ground, min(still, SHELF * shore));
	return max(y + sea_height(shore, p, w.w) * lively, ground - .3);
}

// How far this wave has run up the sand, past the still shoreline.
float surf_runup(vec2 p, float open, float ragged) {
	float shape = surf_shape(surf_phase(0., p) - .7);
	float tongue = pow(.5 + .5 * shape, 1.3) * surf_sets(p);
	return max(open, 0.) * (.35 + (RUNUP + ragged * 2.4) * tongue);
}

// How much of the surf is white at a point: the breaking crest, then the foam
// it leaves behind thinning to threads before the next one comes.
float surf_foam(float to_shore, vec2 p, float open) {
	float phase = surf_phase(to_shore, p);
	float sets = surf_sets(p);
	float breaking = smoothstep(15., 8.5, to_shore) * smoothstep(-.6, .8, to_shore);
	// 0 as the crest arrives, 1 just before the next.
	float age = fract((phase - .75) / 6.28318);
	float front = smoothstep(0., .05, age) * exp(-age * 8.);
	float left = smoothstep(0., .06, age) * (1. - age) * (1. - age) * smoothstep(14., 3., to_shore);
	return clamp((front * .95 + left * .62) * breaking * sets * smoothstep(.0, .5, open + .1), 0., 1.) * min(sea_state.z, 1.05);
}

// ------------------------------------------------------------ the bed (0.54)

// How far the bed lies under the painted ground, which is where the surface
// of a pond or river is. Drawing only: nobody's feet go by it. Beaches shelve
// gently, river banks fall away.
float bed_drop(vec4 w) {
	float out_ = max(w.z, 0.);
	float sea = min(out_ * .078 + out_ * out_ * .0009, 4.2);
	float river = 1.35 * (1. - exp(-out_ * .22));
	return mix(river, sea, tidal(w.w));
}

// The water's own colour, seen through this much of it: green over the shallows,
// deep teal out to sea, darker where a river runs.
vec3 water_body(float depth, vec4 w) {
	float tide = tidal(w.w);
	return mix(mix(GREEN, BROOK, smoothstep(.15, .6, length(w.xy)) * (1. - tide)), deep_water(), smoothstep(.8, 4.2, depth) * mix(.45, 1., tide));
}

// Where someone has painted a new pond, or filled one in, since the map was
// made, trust the paint. painted: how much of this place is water, by the
// ground pictures; rock: how much of it is cliff, which stands clear.
vec4 trusting(vec4 w, float painted, float rock) {
	if (painted > .8 && w.z < -2.) w.z = 6.;
	if (painted < .2 && w.z > 2.) w.z = -9.;
	w.z -= 14. * rock * (1. - painted);
	return w;
}

// How far inside the water's edge a point is, in metres: negative is dry.
// still is measured from where the tide stands now; torn frays the edge.
float water_edge(float still, vec2 p, float open, vec2 torn) {
	float ragged = (torn.x - .5) * 1.1 + (torn.y - .5) * .5;
	return still + surf_runup(p, open, ragged) + ragged * .8 + .07 * sin(sea_state.x * .9 + p.x * .9 - p.y * .7) * (1. - min(open * 4., 1.));
}
