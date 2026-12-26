shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://art/tone.gdshaderinc"

uniform sampler2D cloth : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D face : filter_linear_mipmap_anisotropic, repeat_disable;

#include "res://art/mantle_motion.gdshaderinc"

instance uniform vec3 left_ear : instance_index(3) = vec3(0.0);
instance uniform vec3 left_collar : instance_index(4) = vec3(0.0);
instance uniform vec3 left_tie : instance_index(5) = vec3(0.0);
instance uniform vec3 left_tip : instance_index(6) = vec3(0.0);
instance uniform vec3 right_ear : instance_index(7) = vec3(0.0);
instance uniform vec3 right_collar : instance_index(8) = vec3(0.0);
instance uniform vec3 right_tie : instance_index(9) = vec3(0.0);
instance uniform vec3 right_tip : instance_index(10) = vec3(0.0);
instance uniform vec3 nape : instance_index(11) = vec3(0.0);
instance uniform vec3 back_collar : instance_index(12) = vec3(0.0);
instance uniform vec3 back_plait : instance_index(13) = vec3(0.0);
instance uniform vec3 back_tie : instance_index(14) = vec3(0.0);
instance uniform vec3 back_tip : instance_index(15) = vec3(0.0);

// Piecewise interpolation along each braid, with a pinned scalp.
vec3 plait(float t, vec3 a, vec3 b, vec3 c, vec3 d) {
	if (t < 1.0) return a * t;
	if (t < 2.0) return mix(a,b,t-1.0);
	if (t < 3.0) return mix(b,c,t-2.0);
	return mix(c,d,t-3.0);
}

void vertex() {
	if (UV2.x < -2.5) {
		// Fern's short locks share the nape slot with the mutually exclusive plaits.
		VERTEX += nape * UV.y * UV.y;
	} else if (UV2.x < -1.5) {
		VERTEX += cloth_back * UV.y;
		VERTEX += UV.x > 4.0 ? mix(back_tie,back_tip,UV.x-4.0)
			: plait(UV.x,nape,back_collar,back_plait,back_tie);
	} else if (UV2.x < -0.5) {
		VERTEX += UV.y < 0.5 ? plait(UV.x,left_ear,left_collar,left_tie,left_tip)
			: plait(UV.x,right_ear,right_collar,right_tie,right_tip);
	} else if (UV2.x < 2.5) VERTEX += cloth_offset(COLOR.a);
}

// Thoom rest coordinates keep the markings attached as limbs bend.
vec3 thoom_skin(vec3 p, vec3 tone, float kind) {
	vec3 q = p * 62.0;
	float detail = 1.0 - smoothstep(0.26, 1.4, length(fwidth(q)));
	float grain = sin(q.x*4.1 + q.z*3.7 + sin(q.y*3.2)) * sin(q.y*4.2 - q.z*3.3 + sin(q.x*3.4));
	tone *= 1.0 + detail * grain * (abs(kind-.15)<.01 ? .011 : .045);
	if (kind > 0.25) {
		// Amber translucent-looking web, with a lighter scalloped edge.
		return tone * vec3(1.26,1.13,1.14);
	}
	q = q * .41 + .085 * sin(q.yzx * 1.27);
	vec3 cell = floor(q);
	vec3 offset = fract(sin(vec3(dot(cell,vec3(13,7,43)),dot(cell,vec3(31,3,19)),dot(cell,vec3(17,11,5)))) * 439.0);
	float radius = .04 + .23 * offset.x;
	float dist = length(fract(q) - .3 - .4 * offset);
	float spot = (1.0 - smoothstep(radius*.68,radius,dist)) * smoothstep(.19,.60,offset.y);
	if (abs(kind-.15)<.01) {
		float crown = smoothstep(1.620,1.69,p.y);
		float throat = (1.0-smoothstep(1.46,1.54,p.y))*smoothstep(.029,.073,abs(p.x-.5));
		// Larger broken clusters on the crown and neck, finer flecks on cheeks.
		float field = max(crown, throat * smoothstep(.28,.39,p.z));
		float cloud = sin(q.x*2.7 + sin(q.y*4.3)) * cos(q.z*3.1 + q.y*2.5);
		float patch = smoothstep(.40,.78,cloud + .21*grain);
		spot = max(spot * (.25 + field),patch * field * .81);
		tone *= 1.0 + detail*(.048*cloud+.022*grain);
	}
	return tone * (1.0 - spot * detail * vec3(.51,.51,.68));
}

vec3 thoom_eye(vec2 p) {
	float r = length(p);
	float aa = clamp(fwidth(r),.012,.18);
	float angle = atan(p.y,p.x + .0001);
	float fibers = sin(39.0*angle+4.0*r) * cos(21.0*angle-6.0*r);
	vec3 iris = mix(vec3(.17,.24,.016),vec3(.52,.52,.043),smoothstep(.15,.72,r));
	iris *= 1.0 + .23 * fibers * (1.0-smoothstep(.016,.08,aa));
	iris = mix(iris,vec3(.037,.033,.008),smoothstep(.54-aa,.63+aa,r));
	vec3 eye = mix(iris,vec3(.79,.61,.46) * (1.0 - .59*smoothstep(.75,1.0,r)),smoothstep(.69-aa,.69+aa,r));
	float pupil = length(p * vec2(7.6,2.04));
	eye = mix(vec3(.004,.003,.001),eye,smoothstep(.84-aa,1.0+aa,pupil));
	float glint = length(p-vec2(.10,.29));
	return mix(eye,vec3(1.0),1.0-smoothstep(.083-aa,.12+aa,glint));
}

void fragment() {
	vec3 base = pow(max(COLOR.rgb, vec3(0.0)), vec3(0.455));
	if (UV2.x > 2.5) {
		// A fine twill aligned with the hood. Fade threads out at play distance.
		vec2 yarn = UV * 1200.0;
		float near_view = 1.0 - smoothstep(1.4, 4.0, length(fwidth(yarn)));
		float weave = sin(yarn.x * 1.8 + yarn.y) * cos(yarn.y * 1.4);
		base *= 0.88 + 0.14 * weave * near_view;
		if (!FRONT_FACING) base *= 0.33;
	} else if (UV2.x > 2.05) {
		// Fern's second projection spans the portrait, jaw and neck islands.
		// UV2 stores depth and height. Blue tracks distance across the face.
		float z = (UV2.x - 2.25) / 1.64;
		float y = 1.75 - UV2.y / 3.25;
		float x = (COLOR.b - 0.5) / 4.4;
		float front = 1.0 - smoothstep(-0.07, -0.018, z);
		float under = 1.0 - smoothstep(1.545, 1.597, y);
		vec2 side_uv = vec2(0.287 + z * 1.17, 0.826 - (y - 1.55) * 0.89);
		vec2 neck_uv = vec2(0.5 - x * 3.4, 0.786 - (y - 1.56) * 1.38);
		vec3 skin = texture(face, side_uv, 1.0).rgb;
		skin = mix(skin, texture(face, neck_uv).rgb, under * front);
		float shade = 1.0 - 0.28 * under * smoothstep(1.48, 1.555, y);
		skin *= shade * vec3(0.90, 0.84, 0.80);
		float ear = smoothstep(0.056, 0.069, abs(x)) * smoothstep(1.607, 1.635, y);
		vec2 ear_uv = vec2(0.073 - z * 1.7, 0.486 - (y - 1.634) * 3.55);
		skin = mix(skin, texture(face, ear_uv).rgb, ear);
		base = base.ggg * mix(texture(face, UV).rgb, skin, smoothstep(0.0, 0.97, COLOR.r));
	} else if (UV2.x > 1.56 && UV2.x < 1.94) {
		// Tide's portrait and neck share a continuous side projection.
		float z = (UV2.x - 1.77) / 1.6;
		float y = 1.74 - UV2.y / 2.9;
		float x = (COLOR.b - 0.5) * 0.25;
		vec2 side = vec2(0.343 + 0.89 * z, 0.55 - (y - 1.55) * 0.63);
		vec3 skin = texture(face, side, 0.8).rgb;
		float neck = (1.0 - smoothstep(1.53, 1.568, y)) * (1.0 - smoothstep(-0.05, 0.0, z));
		skin = mix(skin, texture(face, vec2(0.50 - x * 1.3, 0.867 - (y - 1.50) * 0.97)).rgb, neck);
		skin *= 1.0 - 0.22 * smoothstep(1.465, 1.536, y) * (1.0 - smoothstep(1.54, 1.581, y));
		base = mix(texture(face, UV).rgb, skin, smoothstep(0.0, 0.96, COLOR.r));
	} else if (UV2.x > 1.5) {
		base *= texture(face, UV).rgb;
	} else if (abs(UV2.x - 1.38) < 0.02) {
		// Tide's collar and shoulder share a continuous wool projection.
		vec2 fold = abs(fract(COLOR.rg * vec2(1.53, 1.21) + vec2(0.49, 0.21)) - 0.5);
		vec3 wool = texture(cloth, vec2(0.68, 0.216) + fold * vec2(0.085, 0.10)).rgb;
		float clasp = length((UV - vec2(0.191, 0.1755)) * vec2(1.0, 1.25));
		float blend = max(smoothstep(0.0, 0.95, COLOR.b), 1.0 - smoothstep(0.023, 0.035, clasp));
		base = mix(texture(cloth, UV).rgb, wool, blend);
	} else if (UV2.x > 0.5) {
		base *= texture(cloth, UV).rgb;
	}
	int dye = int(floor((UV2.y + 0.01) * 0.5));
	float polish = UV2.x > 1.5 && UV2.x < 2.5 ? 0.0 : UV2.y - float(dye) * 2.0;
	float embroidery = 0.0;
	if (abs(UV2.x - 0.2) < 0.01) {
		base = thoom_eye((UV - vec2(.5)) / .45);
		embroidery = .22;
	} else if (UV2.x > .08 && UV2.x < .32) {
		base = thoom_skin(vec3(UV.x, UV.y*2.0, UV2.y),base,UV2.x);
		polish = .14;
	} else if (abs(UV2.x - 1.25) < 0.02) {
		// Fern's front panels store distance from the hem. Filter stitches into
		// a single band at game zoom and lift the gold fern on the back.
		// Wrap a common wool sample around the shoulder, feathering into
		// the front hem and the embroidered back on their original islands.
		vec2 fold = abs(fract(COLOR.rg * vec2(1.53, 1.21) + vec2(0.49, 0.21)) - 0.5);
		vec2 wool_uv = vec2(0.644, 0.215) + fold * vec2(0.092, 0.155);
		vec3 wool = texture(cloth, wool_uv).rgb;
		float weave = 1.0 - smoothstep(0.6, 2.0, length(fwidth(COLOR.rg * 540.0)));
		wool *= 1.0 + weave * 0.09 * sin(COLOR.r * 1670.0) * cos(COLOR.g * 2030.0);
		base = vec3(0.87, 0.99, 0.86) * mix(texture(cloth, UV).rgb, wool, smoothstep(0.0, 0.95, COLOR.b));
		float edge = UV2.y;
		float aa = clamp(fwidth(edge), 0.006, 0.18);
		float braid = 0.5 + 0.5 * sin(UV.x * 1390.0) * (1.0 - smoothstep(1.0, 3.0, fwidth(UV.x) * 1390.0));
		float band = 1.0 - smoothstep(0.037 - aa, 0.037 + aa, abs(edge - 0.104));
		float gold = smoothstep(0.065, 0.24, base.r) * smoothstep(1.2, 2.0, base.r / max(base.g, 0.001));
		embroidery = gold * 0.33 + band * 0.25;
		base *= vec3(1.0, 1.07, 1.02) + gold * vec3(0.6, 0.55, 0.36);
		base = mix(base, vec3(0.59, 0.268, 0.047), band * (0.28 + 0.56 * braid));
		polish = 0.0;
	} else if (UV2.x < -2.5) {
		float grain = UV.x * 5.0 + UV.y * 2.0;
		base *= 1.0 + 0.13 * cos(grain) * (1.0 - smoothstep(0.6, 3.0, fwidth(grain)));
	} else if (UV2.x < -0.5) {
		// Strand coordinates follow the weaving locks. Filter fine grain at distance.
		float fiber = UV2.y * 41.0;
		float detail = 1.0 - smoothstep(1.0, 3.0, fwidth(fiber));
		base *= 1.0 + detail * (0.17 * sin(fiber) + 0.08 * sin(1.7 * fiber));
		polish = 0.0;
	}
	float value = dot(base, vec3(0.30, 0.59, 0.11));
	if (dye == 1) base = value * vec3(1.3, 0.16, 0.06);
	if (dye == 2) base = value * vec3(1.9, 1.85, 1.68);
	if (dye == 3) base = value * vec3(0.08, 0.55, 0.58);
	if (dye == 4) base = value * vec3(3.2, 1.85, 0.62);
	if (dye == 5) base = value * vec3(0.86, 0.82, 1.05);
	if (dye == 6) base = value * vec3(0.31, 1.12, 2.8);
	if (dye == 7) base = value * vec3(1.6, 0.85, 0.52);
	// Fitted mantles share painted folds and embroidery.
	if (dye >= 8 && dye <= 11) {
		float thread = smoothstep(0.30, 0.62, value);
		vec3 wool = vec3(0.81, 0.36, 0.15);
		vec3 trim = vec3(1.0, 0.76, 0.36);
		if (dye == 9) {
			wool = vec3(0.37, 0.23, 0.50);
			trim = vec3(1.0, 0.86, 0.62);
		}
		if (dye == 10) wool = vec3(0.22, 0.33, 0.19);
		if (dye == 11) wool = vec3(0.15, 0.49, 0.53);
		base = min(1.0, value * 3.55) * mix(wool, trim, thread);
	}
	// Vesper's four-point stars follow the split hem in the tail's local UVs.
	if (dye == 12) {
		vec2 star = abs(vec2(fract(UV.x * 5.0) - 0.5, (UV.y - 0.917) * 11.0));
		float edge = max(star.x, star.y) + 2.75 * min(star.x, star.y);
		float aa = clamp(fwidth(edge), 0.025, 0.46);
		base = mix(base, vec3(1.0, 0.88, 0.64), 1.0 - smoothstep(0.34 - aa, 0.34 + aa, edge));
	}
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = pow(base, vec3(0.92));
	ROUGHNESS = 0.86 - polish * 0.5;
	SPECULAR = 0.17 + polish * 0.2;
	EMISSION = ALBEDO * (vec3(0.18, 0.15, 0.12) + embroidery + rim * vec3(0.10, 0.07, 0.024));
	TONE_PAINTED
	TONE_SHONE
}
