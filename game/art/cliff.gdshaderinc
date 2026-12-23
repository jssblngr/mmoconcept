// Bedded sea-cliff rock, shared by steep ground and by the crags that stand
// against it (0.44): pale beds and dark partings that dip a little, upright
// joints that split them into blocks, turf on the ledges, rust where water
// runs down, and a dark weedy band along the tide. It is laid along the face
// rather than from above, so nothing stretches on a drop.
//   at    where, in the world      out   which way the face looks
//   span  how much of the world one pixel covers, in metres
//   turf  how thickly grass takes on what is level
// Returns the colour, and in w how proud it stands beside other ground.
float cliff_noise(sampler2D rough, vec2 at, vec2 often, float span) {
	return textureLod(rough, at * often, log2(max(span * max(often.x, often.y) * float(textureSize(rough, 0).x), .001))).r;
}

float cliff_hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 4758.5);
}

vec4 cliff_face(sampler2D rough, vec3 at, vec3 out_, float span, float turf) {
	// Which way the face runs, to the nearest eighth of a turn.
	float turn = round(atan(out_.z, out_.x) * 1.27324) * .785398;
	float along = dot(at.xz, vec2(-sin(turn), cos(turn)));
	// Down the face; on ledges and flat rock, across it instead.
	bool level = out_.y > .74;
	float down = level ? dot(at.xz, vec2(cos(turn), sin(turn))) : at.y;
	float sway = cliff_noise(rough, vec2(along, at.y), vec2(.011, .007), span) - .5;
	float chip = cliff_noise(rough, vec2(along, down), vec2(.17, .30), span);
	float grit = cliff_noise(rough, vec2(along, down) + 9.3, vec2(.55, .80), span);
	float stain = cliff_noise(rough, vec2(along, down), vec2(.09, .012), span);
	float broad = cliff_noise(rough, vec2(along, down) + 31., vec2(.016, .05), span);
	// Beds of uneven thickness, dipping gently along the coast.
	float up = down * (level ? .55 : 1.) + along * .055 + sway * 5. + (chip - .5) * .34;
	float layer = up * .62 + .28 * sin(up * .9) + .16 * sin(up * 2.3 + 1.);
	float bed = floor(layer);
	float within = layer - bed;
	float tone = cliff_hash(vec2(bed, 3.));
	// Joints split each bed into blocks, offset from the bed below.
	float wide = mix(1.7, 4.2, cliff_hash(vec2(bed, 8.)));
	float run = along / wide + cliff_hash(vec2(bed, 5.)) * 9. + (chip - .5) * .22;
	float block = floor(run);
	float beside = run - block;
	float stone = cliff_hash(vec2(block, bed));
	vec3 rock = mix(vec3(.47, .43, .37), vec3(.70, .63, .51), .22 + .50 * tone + .28 * stone);
	rock = mix(rock, vec3(.60, .47, .33), .38 * smoothstep(.52, .66, broad));
	rock *= .74 + .30 * chip + .22 * grit;
	// Shadowed gaps, thinning out where one pixel would cover them.
	float near = 1. - smoothstep(.12, .60, span);
	float gap = 1. - smoothstep(.0, .16, within) * smoothstep(1., .93, within);
	float split = 1. - smoothstep(.0, .07, beside) * smoothstep(1., .95, beside);
	split *= step(.35, cliff_hash(vec2(block + 7., bed)));
	rock *= 1. - max(gap * (.30 + .30 * tone), split * .38) * mix(.35, 1., near);
	rock *= 1. + .13 * near * smoothstep(.62, .90, within) * (1. - gap);
	// Dark weeps down from the turf.
	rock *= 1. - (level ? 0. : .30) * smoothstep(.55, .68, stain);
	// Turf keeps to what is level enough to hold soil, clear of the spray.
	float hold = smoothstep(.66, .86, out_.y + (chip - .5) * .7) * smoothstep(2.5, 7., at.y + (chip - .5) * 5.);
	rock = mix(rock, mix(vec3(.20, .29, .10), vec3(.36, .42, .17), .5 * grit + .5 * chip), hold * turf);
	float tide = 1. - smoothstep(.4, 2.2, at.y + (chip - .5) * 2.);
	rock = mix(rock, vec3(.16, .17, .12) * (.7 + .6 * grit), tide * (level ? .45 : .8));
	return vec4(rock, .72 + .3 * chip);
}
