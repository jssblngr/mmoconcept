shader_type spatial;
render_mode cull_disabled;
uniform sampler2D causeway : source_color, filter_linear_mipmap, repeat_disable;
uniform float south_origin;
varying vec2 field;
varying vec2 world_xz;
#include "res://art/patches.gdshaderinc"

void vertex() {
	field = VERTEX.xz * vec2(1.0,-1.0);
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = field - vec2(50.,28.);
	float weight = (1.-smoothstep(16.,23.,abs(p.x))) * (1.-smoothstep(18.,23.,abs(p.y)));
	weight = max(weight, (1.-smoothstep(2.,3.,abs(p.x))) * smoothstep(4.,5.,field.y));
	// Mirror clean strips of the original painting away from the foundations.
	vec2 meadow = abs(mod(field,vec2(17.,44.))-vec2(8.5,22.))+vec2(12.,0.);
	vec3 turf = texture(causeway,meadow/48.+.5).rgb*(.77+COLOR.rgb*.68);
	float east = field.y-63.-p.x*.155;
	float west = field.y-73.-max(0.,field.x-30.)*.2;
	float trail = p.x>0. ? east*1.52 : west*2.04;
	float lane = abs(p.x)<abs(trail) ? p.x : trail;
	float course = abs(p.x)<abs(trail) ? field.y : field.x;
	vec2 stone = vec2(lane,abs(mod(course,18.)-9.)-15.);
	vec3 road = texture(causeway,stone/48.+.5).rgb;
	vec3 north = mix(turf,road,(1.-smoothstep(1.55,2.68,abs(lane)))*step(58.,field.y));
	ALBEDO = mix(north,texture(causeway,p/48.+.5).rgb,weight * (1.-step(52.,field.y)));
	vec2 local = field-vec2(57.,22.);
	float yard = max(abs(local.x)*.84,abs(local.y));
	vec3 floor_stone = texture(causeway,vec2(abs(mod(local.x+1.2,4.8)-2.4)-1.2,local.y-13.)/48.+.5).rgb;
	ALBEDO = mix(ALBEDO,floor_stone*vec3(.71,.61,.49),1.-smoothstep(2.12,3.22,yard));
	// Crooked west lane, cobbled common and narrow path to the dye beds.
	float crossroad = field.y-21.-sin(field.x*.42);
	float spur = field.x-35.+sin(field.y*.65)*1.2;
	float court = length((field-vec2(31.,21.))*vec2(.64,1.)) - 2.2;
	float street = min(abs(crossroad)*1.24,min(court,abs(spur)*1.85+max(0.,field.y-21.)));
	vec2 setts = vec2(abs(mod(field.x,4.8)-2.4)-1.2,abs(mod(field.y,12.)-6.)-15.);
	vec3 cobble = texture(causeway,setts/48.+.5).rgb;
	ALBEDO = mix(ALBEDO,cobble*vec3(.82,.73,.64),(1.-smoothstep(.86,2.44,street))*smoothstep(15.,21.,field.x)*(1.-smoothstep(45.,50.,field.x))*smoothstep(9.,13.,field.y));
	if (field.y < 12.) {
		float x = field.x;
		float n = field.y - south_origin;
		float join = abs(x-35.+sin(n*.65)*.55);
		float fork = smoothstep(83.,108.,x);
		float jitter = sin(x*.19)*sin(x*.082);
		float bend = 6.*(1.-smoothstep(2.,10.,abs(x-105.)));
		float track = min(abs(n+26.-15.*fork-jitter),abs(n+26.+19.*fork-bend-jitter));
		float square = length((vec2(x,n)-vec2(35.,-26.))*vec2(.85,1.))-4.;
		float lane_east = min(track,square);
		float path = min(lane_east,join);
		float stone_end = smoothstep(60.,90.,x);
		vec3 dust = mix(cobble*vec3(.92,.8,.71),mix(turf,cobble,.46)*vec3(1.09,.86,.66)+vec3(.048,.024,.012),stone_end);
		vec3 grass = turf*mix(vec3(1.),vec3(.65,.79,.69),smoothstep(188.,212.,x));
		float wear = (1.-smoothstep(.78,2.8,path+.26*sin(x*2.+n*3.)))*(1.-smoothstep(188.,211.,x));
		vec3 south = mix(grass,dust,wear);
		if (n>0.) {
			float t = -field.y;
			float split = smoothstep(12.,52.,t)*smoothstep(12.,52.,n);
			float sea = abs(x-35.+14.*split+sin(t*.24)*.72);
			float hill = abs(x-35.-16.*split+sin(t*.19)*.68);
			float trail_width = min(sea,hill*1.22)+.22*sin(x*2.+t*2.6);
			vec3 sand = mix(turf,cobble,.45)*vec3(1.28,1.03,.74);
			vec3 path_color = mix(cobble*vec3(.92,.8,.71),sand,smoothstep(4.,18.,min(t,n)));
			south = mix(turf,path_color,1.-smoothstep(.61,2.46,trail_width));
		}
		ALBEDO = mix(ALBEDO,south,1.-smoothstep(3.,11.,field.y));
	}
	ALBEDO *= patch_tint(world_xz);
	ROUGHNESS = 1.;
}
