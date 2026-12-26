shader_type spatial;
render_mode cull_back;
#include "res://art/tone.gdshaderinc"
// Pebblewick's lighthouse (world/pieces/lighthouse.gd), outside and in. UV2.x
// says what a face is made of: 0 plain, 1 limewash over old stone, 2 bare
// stone, 3 wood with its grain along UV.x, 4 a window or a lamp, 5 metal,
// 6 flagstones. For walls UV is metres along and up, for floors east and south.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float top = 30.0;       // the outside comes down from here as one steps in
uniform float reveal = 0.0;
uniform float inside = 0.0;     // a room keeps some light of its own by day
uniform float lit = 0.0;        // windows and lamps, 0 by day to 1 at night
uniform float shut = 0.0;       // what stands outside goes with the street (house_curtain.gdshader)
uniform float lowered = 0.0;    // the glass and its cage, out of the way of the view
uniform vec3 feet = vec3(0.0, -999.0, 0.0);
varying vec3 focus;
varying float above_floor;
varying float height;
varying vec3 world;
varying vec3 up;
varying vec2 beside;
#include "res://art/weather.gdshaderinc"

void vertex() {
	height = VERTEX.y;
	beside = VERTEX.xz;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = mat3(MODEL_MATRIX) * NORMAL;
	focus = (VIEW_MATRIX * vec4(feet + vec3(0.0, 0.9, 0.0), 1.0)).xyz;
	above_floor = world.y - feet.y;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 4758.5);
}

// Courses of dressed stone. x: this block's own tone, y: how deep in a joint.
vec2 courses(vec2 at, float high, float wide, float near) {
	float row = floor(at.y / high);
	float run = at.x / wide + hash(vec2(row, 3.)) * 7.;
	float col = floor(run);
	vec2 in_ = vec2(run - col, at.y / high - row);
	vec2 edge = min(in_, 1. - in_) * vec2(wide, high);
	float joint = 1. - smoothstep(.012, .05, min(edge.x, edge.y));
	return vec2(hash(vec2(col, row)), joint * near);
}

void fragment() {
	if (height > mix(top, -0.1, reveal)) {
		discard;
	}
	float noise = fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(0.06711, 0.00584))));
	// Whoever is behind it is seen through a soft hole.
	if (above_floor > 0.12 && VERTEX.z > focus.z + 0.1) {
		vec2 delta = VERTEX.xy * (focus.z / VERTEX.z) - focus.xy;
		if (smoothstep(0.97, 1.5, length(delta)) <= noise) {
			discard;
		}
	}
	if (inside > 0.5 && shut > noise && height > 0.05 && length(beside) > 6.45) {
		discard;
	}
	// Seen from the rail, the glass is cut down to its drum.
	if (lowered > 0.01 && above_floor > mix(6., .72, lowered) && length(beside) < 5.0) {
		discard;
	}
	int kind = int(UV2.x + .5);
	vec3 tone = pow(COLOR.rgb, vec3(2.2));
	float span = max(length(dFdx(world)), length(dFdy(world)));
	float near = 1. - smoothstep(.05, .22, span);
	float broad = texture(grain, UV * vec2(.045, .06)).r;
	float stroke = texture(grain, UV * vec2(.11, .43) + .3).r;
	float fine = texture(grain, UV * vec2(.61, .83) + .7).r;
	vec3 colour = tone * (.90 + .22 * fine);
	float shine = .1;
	float rough = .92;
	if (kind == 1) {
		// Limewash, laid on every few years by somebody who missed a bit, and
		// worn off to the stone by the weather, most of all low down.
		vec2 stone = courses(UV, .46, 1.05, near);
		vec3 rock = mix(vec3(.36, .29, .20), vec3(.52, .44, .32), stone.x) * (.80 + .36 * fine);
		rock *= 1. - .38 * stone.y;
		float low = 1. - smoothstep(.0, 6.5, height);
		float patch_ = texture(grain, UV * vec2(.013, .021) + .11).r;
		float bare = patch_ * .74 + broad * .30 + stroke * .10 + low * .10 + (stone.x - .5) * .05;
		float worn = smoothstep(.655, .715, bare);
		float thin = smoothstep(.56, .69, bare);
		vec3 lime = tone * mix(vec3(.86, .87, .90), vec3(1.04, 1.0, .93), smoothstep(.32, .66, stroke));
		lime *= .93 + .13 * fine;
		// The courses show faintly through it, more where it has worn thin.
		lime *= 1. - (.07 + .22 * thin) * stone.y;
		lime *= mix(1., .90 + .16 * stone.x, .35 + .5 * thin);
		lime = mix(lime, lime * vec3(.90, .84, .74), thin * .7);
		// Rain has run down it from the ironwork and the sills.
		float weep = texture(grain, vec2(UV.x * .17, UV.y * .012)).r;
		lime = mix(lime, lime * vec3(.84, .70, .52), smoothstep(.58, .76, weep) * smoothstep(2., 21., height) * .75);
		lime = mix(lime, vec3(.27, .31, .17), smoothstep(.52, .74, broad + low * .22) * low * .5);
		colour = mix(lime, rock, worn * .92);
	} else if (kind == 2) {
		vec2 stone = courses(UV, .36, .92, near);
		colour = tone * mix(.72, 1.12, stone.x) * (.82 + .34 * fine) * (1. - .5 * stone.y);
		colour = mix(colour, vec3(.17, .21, .10), smoothstep(.52, .72, broad) * .5 * clamp(up.y * 1.4 + .35, 0., 1.));
	} else if (kind == 3) {
		float wide = texture(grain, UV * vec2(.035, .30)).r;
		float thin = texture(grain, UV * vec2(.055, 1.1) + .37).r;
		colour = tone * (.88 + .32 * wide);
		colour *= mix(.80, 1.05, smoothstep(.26, .46, thin));
		shine = .2;
	} else if (kind == 4) {
		colour = mix(tone * vec3(.55, .62, .66), vec3(.05), .2);
		if (COLOR.r > .9) colour = tone;
		EMISSION = pow(vec3(1.0, .81, .52), vec3(2.2)) * max(lit, COLOR.r > .9 ? .25 : 0.) * .95;
		shine = .5;
		rough = .3;
	} else if (kind == 5) {
		colour = tone * (.78 + .45 * fine);
		// Bright where it is rubbed: a warm glint that needs no reflections.
		float rim = pow(1. - abs(dot(NORMAL, VIEW)), 2.);
		colour += tone * .35 * rim;
		shine = .6;
		rough = .42;
	} else if (kind == 6) {
		vec2 at = UV * mat2(vec2(.921, .389), vec2(-.389, .921));
		vec2 stone = courses(at, .82, 1.12, near);
		colour = tone * mix(.74, 1.10, stone.x) * (.84 + .30 * fine) * (1. - .55 * stone.y);
		colour = mix(colour, vec3(.16, .20, .09), smoothstep(.54, .70, broad) * .35 * (.4 + stone.y));
	}
	float lying = snow_lying(world);
	if (lying > .05 && kind != 4) colour = mix(colour, snow_color(.75), snow_cover(lying, fine, up.y));
	ALBEDO = colour * cloud_light(world.xz);
	EMISSION += colour * inside * .13 * (1. - .85 * lit);
	ROUGHNESS = rough;
	SPECULAR = shine;
	TONE_PAINTED
	TONE_SHONE
}
