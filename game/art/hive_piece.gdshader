shader_type spatial;
#include "res://art/tone.gdshaderinc"
// Everything that stands in the Redjaw Hive (tools/hive_art.py says how a
// corner is written). One skin for clay, wax, honey, eggs, fungus, shell and
// root, so whatever a piece is made of it is a single draw.
//
// COLOR: paint as seen, and how open to the light. UV.x: what it is made of,
// a sixteenth each; UV.y: how thin. UV2.x: how much it glows, 1 = a quarter;
// UV2.y: a number of its own. INSTANCE_CUSTOM: what glows on it where it
// stands, for pieces laid by the hundred (world/hollow.gd).
uniform sampler2D relief : repeat_enable, filter_linear_mipmap; // lean, shade, height
uniform vec3 earth = vec3(.62, .40, .25);        // the clay of this deck
uniform vec3 shine = vec3(1., .66, .27);         // what its light is like
uniform float life = 1.; // how much it stirs
uniform vec4 held = vec4(0.); // amber with something in it: where, and how big
uniform vec4 flash = vec4(1., .76, .51, 0.); // struck
#ifdef DOORWAY
#include "res://art/doorway.gdshaderinc"
#endif
varying vec3 spot;
#ifdef DOORWAY
varying vec3 drawn;
#endif
varying vec3 out_from;
varying flat vec3 near_glow;
varying float made;
varying flat mat3 stands; // how it is turned: a piece laid by the hundred is turned on its own

// How far a line of sight passes from a point.
float past(vec3 p, vec3 from, vec3 toward) {
	return length(cross(p - from, toward));
}

vec3 seen(vec3 c) {
	return mix(pow((c + .055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(.04045)));
}

void vertex() {
#ifdef DOORWAY
	drawn = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
#endif
	spot = VERTEX;
	out_from = NORMAL;
	near_glow = INSTANCE_CUSTOM.rgb;
	made = floor(UV.x * 16.);
	stands = MODEL_NORMAL_MATRIX;
}

void fragment() {
	float there = 1.;
#ifdef DOORWAY
	there = through_door(drawn);
	if (there <= 0.) {
		discard;
	}
#endif
	vec3 paint = seen(COLOR.rgb);
	float open = COLOR.a;
	float thin = UV.y;
	float glow = UV2.x * 4.;
	float own = UV2.y;
	vec3 n = normalize(out_from);
	int kind = int(made + .5);

	// The grain of the thing, laid on from its own three sides.
	float fine = kind == 0 ? 1.1 : kind == 7 ? 2.2 : 1.7;
	vec3 w = pow(abs(n), vec3(4.));
	w /= w.x + w.y + w.z;
	vec4 a = texture(relief, spot.zy * fine);
	vec4 b = texture(relief, spot.xz * fine + .37);
	vec4 c = texture(relief, spot.xy * fine + .71);
	vec4 grit = a * w.x + b * w.y + c * w.z;
	float depth = kind == 0 ? 1.15 : kind == 1 ? .9 : kind == 7 ? .9 : kind == 6 ? .35 : kind == 3 ? .30 : kind == 4 ? .10 : kind == 5 ? .16 : .55;
	vec3 lean = vec3(0., a.g - .5, a.r - .5) * w.x + vec3(b.r - .5, 0., .5 - b.g) * w.y + vec3(c.r - .5, c.g - .5, 0.) * w.z;
	vec3 bent = normalize(n + lean * 2. * depth);
	mat3 seen_as = mat3(VIEW_MATRIX) * stands;
	bent = normalize(seen_as * bent);
	NORMAL = bent;
	float edge = 1. - clamp(dot(bent, VIEW), 0., 1.);

	vec3 tone = paint * mix(1., .55 + .9 * grit.b, min(depth, 1.));
	vec3 lit = shine * glow;
	ROUGHNESS = .92;
	SPECULAR = .2;
	float through = 0.;
	if (kind == 0) {
		tone *= earth * 1.55;
		tone *= .55 + .6 * smoothstep(.1, .6, grit.a);
	} else if (kind == 2) {
		// Wax: soft, a little light in it wherever it is thin.
		ROUGHNESS = .58;
		SPECULAR = .30;
		through = thin * .8;
		lit = lit * (.35 + paint) + shine * paint * (.05 + thin * .20);
	} else if (kind == 3) {
		// Honey, resin and amber: light comes up from inside, cloudy, and the
		// skin is wet.
		vec3 into = normalize(spot + n * .02 - normalize(VIEW * seen_as) * .10 * (1.2 - thin));
		float cloud = texture(relief, (spot.xy + spot.zz * .5) * 1.7 + into.xy * .35 + own).b;
		lit = mix(paint, shine, .30) * glow * (.55 + .75 * cloud) * (1. - .35 * edge);
		tone *= .55;
		if (held.w > 0.) {
			// Some small thing with too many legs, turning over as slowly as
			// anything can.
			vec3 toward = normalize(VIEW * seen_as);
			float a1 = TIME * .5;
			vec3 long = normalize(vec3(cos(a1) * .55, .8, sin(a1) * .55));
			vec3 side = normalize(cross(long, vec3(sin(a1), .2, cos(a1))));
			float body = min(past(held.xyz - long * .60 * held.w, spot, toward) - .40 * held.w, min(past(held.xyz, spot, toward) - .22 * held.w, past(held.xyz + long * .45 * held.w, spot, toward) - .28 * held.w));
			for (int i = 0; i < 6; i++) {
				float s = i < 3 ? 1. : -1.;
				vec3 hip = held.xyz + long * (float(i % 3) - 1.) * .22 * held.w;
				for (int k = 1; k < 5; k++) {
					body = min(body, past(hip + (side * s * float(k) * .20 + long * (float(i % 3) - 1.) * .09 * float(k)) * held.w, spot, toward) - .065 * held.w);
				}
			}
			float dark = 1. - smoothstep(-.006, .022, body);
			lit *= 1. - .90 * dark;
			tone *= 1. - .85 * dark;
		}
		ROUGHNESS = .13;
		SPECULAR = .75;
		through = thin;
	} else if (kind == 4) {
		// An egg. Seen from any side its skin is a disc, and what lies curled
		// in it is drawn there, a little behind the skin.
		vec2 disc = normalize(seen_as * n).xy;
		float turn = own * 6.283 + life * .25 * sin(TIME * (.45 + own * .4) + own * 40.);
		vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * (disc + vec2(0., .06));
		q += life * .025 * vec2(sin(TIME * 1.3 + own * 30.), cos(TIME * .9 + own * 17.));
		// A pale thing curled up: a head, a bent back, and a tail that thins.
		float t = clamp((atan(q.y, q.x) + 2.3) / 3.9, 0., 1.);
		vec2 back = .33 * vec2(cos(t * 3.9 - 2.3), sin(t * 3.9 - 2.3));
		float body = min(length(q - back) - mix(.17, .05, t), length(q - .33 * vec2(cos(-2.3), sin(-2.3))) - .20);
		float grub = 1. - smoothstep(-.10, .15, body);
		float heart = pow(max(0., 1. - dot(disc, disc)), 1.2);
		float veins = smoothstep(.07, .0, abs(texture(relief, spot.xy * .8 + spot.zz * .6 + own).a - .46)) * smoothstep(.15, .7, edge);
		float beat = 1. + life * .10 * sin(TIME * 1.7 + own * 50.);
		vec3 deep = mix(vec3(.55, .12, .02), vec3(1., .60, .22), clamp(heart * 1.1 + .15 * thin, 0., 1.));
		lit = deep * glow * beat * (.30 + .80 * heart) * mix(vec3(1.), vec3(.62, .36, .24), grub);
		lit += vec3(1., .46, .16) * .22 * pow(edge, 2.2) * glow;
		tone = paint * (.40 + .25 * grit.b) * (1. - .5 * veins) * mix(vec3(1.), vec3(.80, .58, .46), grub * heart);
		ROUGHNESS = .20;
		SPECULAR = .60;
		through = .55;
	} else if (kind == 5) {
		lit = lit * (.25 + paint) * (.85 + .15 * sin(TIME * .8 + own * 30.));
		ROUGHNESS = .5;
		SPECULAR = .35;
		through = .8 * thin;
	} else if (kind == 6) {
		// Shell: hard and polished, with a colder edge.
		ROUGHNESS = .30;
		SPECULAR = .55;
		tone += vec3(.30, .16, .20) * pow(edge, 3.) * open * .35;
		through = thin * .5;
	}
	ALBEDO = tone * (.35 + .65 * open) * there;
	AO = open;
	AO_LIGHT_AFFECT = .55;
	BACKLIGHT = vec3(through);
	vec3 up = normalize((VIEW_MATRIX * vec4(0., 1., 0., 0.)).xyz);
	ALBEDO = mix(ALBEDO, flash.rgb, flash.a);
	EMISSION = (lit * (.4 + .6 * open) + tone * near_glow * open * (.45 + .55 * clamp(dot(bent, normalize(up + vec3(0., 0., .8))), 0., 1.))) * there;
	TONE_PAINTED
	TONE_SHONE
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float soft = BACKLIGHT.r;
	// Light wraps round what it can get into, and comes out the far side.
	float wrap = max(0., (facing + .45 * soft) / (1. + .45 * soft));
	float far = soft * .35 * pow(clamp(dot(-LIGHT, VIEW) * .5 + .5, 0., 1.), 2.) * (1. - wrap);
	DIFFUSE_LIGHT += (wrap + far) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float hard = mix(260., 8., sqrt(ROUGHNESS));
	SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.), hard) * pow(1. - ROUGHNESS, 2.) * .16 * ATTENUATION * LIGHT_COLOR * step(0., facing);
}
