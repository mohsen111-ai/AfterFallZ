shader_type spatial;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D surface_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief_map : filter_linear_mipmap, repeat_enable;
uniform float mip_bias;
uniform float wet;
uniform bool building = false;
uniform vec3 sun;
uniform float sunlight;
uniform vec2 shutter = vec2(1000.);
varying flat float entrance;
varying vec2 plane;
varying flat vec2 tile;
varying flat vec3 along;
varying flat vec3 bitangent_axis;
varying flat vec3 local_sun;
varying flat float siding;
varying vec3 tint;
varying float base;
varying float floorboard;

void vertex() {
	// Per-face projection keeps wear anchored in each rotated house.
	vec3 axis = abs(NORMAL);
	plane = axis.y > .7 ? VERTEX.xz : vec2(axis.x > axis.z ? VERTEX.z : VERTEX.x, VERTEX.y);
	along = mat3(MODELVIEW_MATRIX) * ((axis.y > .7 || axis.z >= axis.x) ? vec3(1.,0.,0.) : vec3(0.,0.,1.));
	bitangent_axis = mat3(MODELVIEW_MATRIX) * (axis.y > .7 ? vec3(0.,0.,1.) : vec3(0.,1.,0.));
	tile = UV;
	tint = pow(COLOR.rgb, vec3(2.2));
	base = 1.0 - smoothstep(.0,.7,VERTEX.y);
	float floor_delta = min(abs(VERTEX.y-.023),min(abs(VERTEX.y-3.2),abs(VERTEX.y-6.4)));
	floorboard = float(building) * (1.-step(.0006,floor_delta)) * step(.9,NORMAL.y);
	vec2 threshold = (MODEL_MATRIX * vec4(.0,.0,5.,1.)).xz;
	entrance = step(.1,distance(threshold,shutter));
	local_sun = sun * mat3(MODEL_MATRIX);
	// Only shade the exterior wall planes, leaving props and fittings intact.
	float wall = dot(VERTEX,NORMAL);
	siding = float(building) * step(.95,max(axis.x,axis.z)) * (1.-step(.008,abs(wall-5.095)));
}

// Project the two side windows and front entrance along the current sun
// onto the floor. A soft band stands in for warm reflected window light.
float window_light(vec2 p) {
	vec3 ray = local_sun;
	float side = (5.-p.x*sign(ray.x))/max(abs(ray.x),.01);
	float across = abs(p.y+side*ray.z-2.2);
	float sill = abs(side*ray.y-1.91);
	float pane = (1.-smoothstep(1.02,1.25,across)) * (1.-smoothstep(.56,.8,sill));
	pane *= .41 + .59*smoothstep(.034,.11,across);
	float front = (5.-p.y)/max(ray.z,.01);
	float offset = abs(p.x+front*ray.x);
	float door = (1.-smoothstep(.88,1.08,offset)) * (1.-smoothstep(2.16,2.42,front*ray.y));
	return sunlight * max(pane,door*entrance) * smoothstep(-.7,.5,p.y);
}

void fragment() {
	vec2 atlas_uv = plane * .385;
	vec2 uv = tile*.5+.004+.492*fract(atlas_uv);
	vec2 d1 = dFdx(atlas_uv)*(.49*exp2(mip_bias));
	vec2 d2 = dFdy(atlas_uv)*(.49*exp2(mip_bias));
	vec4 pigment = textureGrad(surface_color,uv,d1,d2);
	vec3 relief = textureGrad(relief_map,uv,d1,d2).rgb;
	float fade = texture(grain, plane * .061).r;
	float marks = texture(grain, plane * mix(vec2(.48,.094),vec2(1.86,.15),floorboard)).r;
	float speck = texture(grain, plane * .87).r;
	float grime = marks * .50 + speck * .21 + fade * .29 + .087 * base;
	vec3 wall = tint * (.63 + .42 * fade + .27 * speck + .19 * marks);
	wall *= 1.0 - .26 * smoothstep(.617,.752,grime);
	wall *= 1.0 - .15 * base;
	float flakes = smoothstep(.719,.789,grime) * (1.0 - floorboard);
	ALBEDO = mix(wall, vec3(.15,.102,.065), flakes * .66);
	float board_width = fwidth(plane.y);
	if (siding > .5) {
		float board = fract((plane.y-.19)/.26);
		float gap = 1.-smoothstep(.0,.12,board);
		float level = 1.-smoothstep(.014,.083,board_width);
		ALBEDO *= 1. + level * (.12*board - .59*gap);
		ALBEDO *= .97 - .33*smoothstep(2.77,3.2,plane.y);
	}
	if (floorboard > .995) {
		float rim = smoothstep(3.4,5.,max(abs(plane.x),abs(plane.y)));
		float gap = 1.-smoothstep(.01,.048,fract(plane.x*3.15));
		ALBEDO *= (1.-.48*rim) * (1.-.42*gap*(1.-smoothstep(.01,.082,board_width)));
		EMISSION = ALBEDO * vec3(1.,.63,.32) * 1.9 * window_light(plane);
	}
	float rain = wet * (1.-float(building)*(1.-siding));
	ALBEDO *= (.27+1.31*pigment.rgb)*(1.-.21*rain);
	NORMAL = normalize(NORMAL + .43*((relief.x*2.-1.)*along - (relief.y*2.-1.)*bitangent_axis));
	METALLIC = relief.b;
	ROUGHNESS = clamp(pigment.a-.32*rain,.23,1.);
}
