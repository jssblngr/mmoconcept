shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, cull_disabled;
// Indoors nobody sees the street (0.58, walk_in.gd). Drawn last over the whole
// view: whatever stands outside the walls goes, but for a few steps of ground
// round each doorway. Not black, as a cave's is (art/cave_curtain.gdshader): a
// warm dark, a little lighter close to the walls.
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform mat4 to_house;
uniform vec2 inside;       // half the room, in the house's own metres
uniform float unit = 1.;   // the world's metres to one of those
uniform vec4 doors[4];     // both ends
uniform int door_count = 0;
uniform vec2 street = vec2(1.3, 3.2);
uniform float level = 0.;  // of the ground outside
uniform float amount : hint_range(0., 1.) = 0.;
uniform vec3 close_by : source_color = vec3(.165, .112, .076);
uniform vec3 far_off : source_color = vec3(.052, .036, .028);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1., 1.);
}

// Metres to the nearest doorway, counting more along the wall than out from it.
float to_door(vec2 at) {
	float near = 1000.;
	for (int i = 0; i < door_count; i++) {
		vec2 a = doors[i].xy;
		vec2 b = doors[i].zw - a;
		vec2 off = at - a - b * clamp(dot(at - a, b) / dot(b, b), 0., 1.);
		vec2 along = normalize(b);
		near = min(near, length(off + along * dot(off, along) * .7));
	}
	return near * unit;
}

void fragment() {
	float depth = texture(depth_map, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, depth) * 2. - 1.;
#else
	vec3 ndc = vec3(SCREEN_UV * 2. - 1., depth);
#endif
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.);
	vec4 drawn = INV_VIEW_MATRIX * vec4(view.xyz / view.w, 1.);
	vec2 at = (to_house * drawn).xz;
	vec2 past = abs(at) - inside;
	float out_by = length(max(past, vec2(0.))) * unit;
	// By the ground behind it as well, or the grass in front of a lit doorstep
	// would stand there cut out of the dark.
	vec3 eye = (to_house * vec4(CAMERA_POSITION_WORLD, 1.)).xyz;
	vec3 there = (to_house * drawn).xyz;
	vec2 floor_ = eye.xz + (there - eye).xz * (eye.y - level) / max(eye.y - there.y, .001);
	float door = min(to_door(at), to_door(floor_));
	// The street draws in toward the doors as the traveller comes in from them.
	float keep = mix(9., 0., amount);
	float beyond = smoothstep(.06, .13, out_by) * smoothstep(street.x + keep, street.y + keep, door);
	ALBEDO = mix(close_by, far_off, smoothstep(0., 7., out_by));
	ALPHA = beyond * min(amount * 1.08, 1.);
}
