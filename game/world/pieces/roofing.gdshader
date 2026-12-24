shader_type spatial;
render_mode cull_disabled, unshaded;
// A roof lifted for the eye still keeps the sun out (0.58, walk_in.gd). This is
// drawn into the shadow map only: the whole house, less whatever stands between
// the light and a window or a doorway. Everything a ray would have to pass on
// its way in from the glass is left out, so the attic floor and the slope of
// the roof under a dormer do not have to be cut by hand.
uniform vec4 window_at[12];   // middle, and 1 where it faces east or west
uniform vec4 window_size[12]; // half its width, how far down and up, 1 if round
uniform int windows = 0;
uniform vec4 doors[4];        // both ends
uniform int door_count = 0;
uniform float low = 3.;
uniform vec2 inside;          // half the room
const float BAR = .035;       // half the thickness of a glazing bar
const float LINTEL = 1.62;
global uniform vec3 air_toward;
varying vec3 at;
varying flat vec3 toward;

void vertex() {
	at = VERTEX;
	// The model's walls run down the middle of the room's thicker ones.
	if (VERTEX.y < low + .6) {
		vec2 off = abs(abs(VERTEX.xz) - inside);
		VERTEX.x += off.x < .25 ? sign(VERTEX.x) * .22 : 0.;
		VERTEX.z += off.y < .16 ? sign(VERTEX.z) * .14 : 0.;
	}
	toward = normalize(inverse(mat3(MODEL_MATRIX)) * air_toward);
}

void fragment() {
	bool open = false;
	for (int i = 0; i < windows; i++) {
		vec3 middle = window_at[i].xyz;
		bool side = window_at[i].w > .5;
		float across = side ? toward.x : toward.z;
		float outward = side ? sign(middle.x) : sign(middle.z);
		if (across * outward < .02) continue;
		float t = (side ? middle.x - at.x : middle.z - at.z) / across;
		if (t < -.12) continue;
		vec3 q = at + toward * t - middle;
		vec2 p = vec2(side ? q.z : q.x, q.y);
		vec4 size = window_size[i];
		bool within = size.w > .5 ? length(p) < size.x : abs(p.x) < size.x && p.y > -size.y && p.y < size.z;
		if (within && min(abs(p.x), abs(p.y)) > BAR) open = true;
	}
	for (int i = 0; i < door_count; i++) {
		vec4 d = doors[i];
		float outward = sign(d.y);
		// The awning in front would leave every doorway in the dark, and the
		// model's own door stands shut in it.
		float ahead = at.z * outward - d.y * outward;
		if (ahead > .18 && at.y < low) open = true;
		if (ahead > -.16 && at.x > min(d.x, d.z) && at.x < max(d.x, d.z) && at.y < LINTEL) open = true;
		if (toward.z * outward < .02) continue;
		float t = (d.y - at.z) / toward.z;
		if (t < -.12) continue;
		vec3 q = at + toward * t;
		if (q.x > min(d.x, d.z) && q.x < max(d.x, d.z) && q.y < LINTEL) open = true;
	}
	if (open) {
		discard;
	}
	ALBEDO = vec3(0.);
}
