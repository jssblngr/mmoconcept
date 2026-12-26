// Every character draws with this one material: skin from its painted atlas,
// and cloth, leather, metal and hair from one tiling detail texture.
// character.gd writes each vertex's surface kind into UV2.y. For the painted
// kinds UV is the atlas. For the rest, UV and UV2.x hold the bind-pose
// position, so weave and grain stay fixed on the cloth while it moves.
shader_type spatial;
render_mode cull_disabled;
#include "res://art/tone.gdshaderinc"

uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
// R wool twill, G linen weave, B leather grain, A wear (tools/fabric.py).
uniform sampler2D detail : hint_default_white, filter_linear_mipmap, repeat_enable;
// Development dye: multiplies everything.
uniform vec4 tint = vec4(1.0);

const float PAINTED = 0.0;
const float WOOL = 1.0;
const float HOMESPUN = 2.0;
const float TWILL = 3.0;
const float LEATHER = 4.0;
const float METAL = 5.0;
const float HAIR = 6.0;
const float LINEN = 7.0;
const float EYES = 8.0;

varying vec3 rest;
varying vec3 rest_normal;
varying float kind;

#include "res://art/mantle_motion.gdshaderinc"

void vertex() {
	VERTEX += cloth_offset(COLOR.a);
	kind = UV2.y;
	rest = vec3(UV.x, UV.y, UV2.x);
	rest_normal = NORMAL;
}

vec3 linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(0.04045)));
}

// Three projections of the bind pose, blended by the surface's facing.
vec4 sample3(vec3 p, vec3 scale) {
	vec3 w = pow(abs(normalize(rest_normal)), vec3(4.0));
	w /= w.x + w.y + w.z;
	return texture(detail, p.zy * scale.zy, 0.8) * w.x
		+ texture(detail, p.xz * scale.xz, 0.8) * w.y
		+ texture(detail, p.xy * scale.xy, 0.8) * w.z;
}

// Bend the view-space normal by the slope of a height (metres) across the
// screen. Mipmaps flatten the height with distance, so play zoom stays calm.
vec3 bump(vec3 n, vec3 p, float h) {
	vec3 dpdx = dFdx(p);
	vec3 dpdy = dFdy(p);
	vec3 r1 = cross(dpdy, n);
	vec3 r2 = cross(n, dpdx);
	float det = dot(dpdx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * n - g);
}

// How visible a pattern of this period (metres) is: threads finer than about
// half a pixel would only shimmer, so they fade to their average.
float resolved(float period, float pixel) {
	return 1.0 - smoothstep(0.3, 0.7, pixel / period);
}

void fragment() {
	float k = floor(kind + 0.5);
	// Metres of cloth under one pixel.
	float pixel = max(length(dFdx(rest)), length(dFdy(rest)));
	vec3 base = COLOR.rgb * tint.rgb;
	float rough = 0.86;
	float spec = 0.4;
	float metal = 0.0;
	float rim = 0.0;
	float height = 0.0;
	if (k == PAINTED || k == EYES) {
		base *= texture(atlas, UV).rgb;
		rough = k == EYES ? 0.22 : 0.68;
		spec = k == EYES ? 0.6 : 0.35;
	} else {
		vec4 wear = sample3(rest, vec3(0.9));
		if (k == HAIR) {
			// Strands run down the locks: stretch the wool fibres along height.
			float strand = sample3(rest, vec3(60.0, 1.5, 60.0)).a;
			base *= 0.8 + 0.4 * strand;
			rough = 0.5;
			spec = 0.42;
			height = (strand - 0.5) * 0.0006;
		} else if (k == METAL) {
			base *= 0.85 + 0.3 * wear.a;
			metal = 0.85;
			rough = 0.32 + 0.25 * wear.a;
			spec = 0.6;
		} else if (k == LEATHER) {
			float grain = mix(0.5, sample3(rest, vec3(11.0)).b, resolved(0.004, pixel));
			base *= (0.74 + 0.36 * wear.a) * (0.93 + 0.1 * grain);
			// Polished where it rubs, dull in the creases.
			rough = 0.5 - 0.08 * grain + 0.18 * (1.0 - wear.a);
			spec = 0.45;
			height = (grain - 0.5) * 0.0004;
		} else {
			// Woven cloth: no gloss, a soft fuzzy sheen at grazing light.
			float weave;
			float period;
			if (k == WOOL) {
				period = 1.0 / (3.0 * 32.0);
				weave = sample3(rest, vec3(3.0)).r;
				rough = 1.0;
				spec = 0.22;
				rim = 0.25;
			} else if (k == TWILL) {
				period = 1.0 / (4.5 * 32.0);
				weave = sample3(rest, vec3(4.5)).r;
				rough = 0.96;
				spec = 0.25;
				rim = 0.2;
			} else if (k == LINEN) {
				period = 1.0 / (4.0 * 64.0);
				weave = 0.5 + 0.6 * (sample3(rest, vec3(4.0)).g - 0.5);
				rough = 0.9;
				spec = 0.3;
				rim = 0.15;
			} else {
				period = 1.0 / (3.0 * 64.0);
				weave = sample3(rest, vec3(3.0)).g;
				rough = 0.95;
				spec = 0.26;
				rim = 0.22;
			}
			weave = mix(0.5, weave, resolved(period, pixel));
			base *= (0.8 + 0.3 * wear.a) * (0.84 + 0.24 * weave);
			height = (weave - 0.5) * (k == LINEN ? 0.0005 : 0.0008);
		}
	}
	vec3 n = bump(normalize(NORMAL), VERTEX, height);
	// Inside a hood or cloak: a shadowed lining.
	if (!FRONT_FACING) {
		base *= 0.55;
	}
	ALBEDO = base;
	NORMAL = n;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	RIM = rim;
	RIM_TINT = 0.7;
	TONE_PAINTED
}
