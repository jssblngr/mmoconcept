shader_type canvas_item;

// The painted map under its fog (atlas.gd). cleared holds, for each part of
// the painting, whether it showed when the map was last open (red) and
// whether it does now (green); lift runs from 0 to 1 as a new part comes out.
uniform sampler2D cleared : filter_linear, repeat_disable;
uniform sampler2D mist : filter_linear, repeat_enable;
uniform float lift = 1.0;
uniform float strength = 1.0;    // less, and the world shows through
const vec2 SHEET = vec2(832.0, 1248.0);
varying float left;              // of the whole window, which is glass on the run (satchel.gd)

void vertex() {
	left = COLOR.a;
}

void fragment() {
	vec2 p = UV * SHEET;
	float t = TIME;
	float broad = texture(mist, (p + vec2(t * 1.6, t * 0.5)) / 420.0).r;
	float fine = texture(mist, (p + vec2(-t * 1.1, t * 0.9) + broad * 40.0) / 190.0).r;
	float cloud = mix(broad, fine, 0.42);
	// A torn edge rather than a ruled one.
	vec2 torn = vec2(texture(mist, p / 230.0).r, texture(mist, p.yx / 230.0 + 0.37).r) - 0.5;
	vec2 open = texture(cleared, UV + torn * 46.0 / SHEET).rg;
	float part = clamp(cloud * 0.6 + (1.0 - open.g) * 0.4, 0.0, 1.0);
	float seen = max(open.r * open.g, open.g * smoothstep(part - 0.2, part + 0.12, lift * 1.25));
	float fog = smoothstep(0.32, 0.68, 1.0 - seen + (cloud - 0.5) * 0.36);

	vec3 land = texture(TEXTURE, UV).rgb;
	vec3 vapour = mix(vec3(0.80, 0.735, 0.60), vec3(0.965, 0.925, 0.82), smoothstep(0.22, 0.74, cloud));
	// Thin brown contours, as the painting draws its clouds.
	float level = cloud * 5.0;
	float line = 1.0 - smoothstep(0.0, 1.5, abs(fract(level + 0.5) - 0.5) / max(fwidth(level), 0.0001));
	vapour = mix(vapour, vec3(0.45, 0.36, 0.25), line * 0.17);
	// The fog casts a little shade on what it is about to cover.
	land *= 1.0 - 0.22 * smoothstep(0.0, 0.5, fog);
	COLOR = vec4(mix(land, vapour, fog), strength * left);
}
