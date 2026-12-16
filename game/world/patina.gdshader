shader_type spatial;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec2 plane;
varying vec3 tint;
varying float base;
varying float floorboard;

void vertex() {
	// Per-face projection keeps wear anchored in each rotated house.
	vec3 axis = abs(NORMAL);
	plane = axis.y > .7 ? VERTEX.xz : vec2(axis.x > axis.z ? VERTEX.z : VERTEX.x, VERTEX.y);
	tint = pow(COLOR.rgb, vec3(2.2));
	base = 1.0 - smoothstep(.0,.7,VERTEX.y);
	floorboard = step(.021, VERTEX.y) * step(VERTEX.y,.024) * step(.9, NORMAL.y);
}

void fragment() {
	float fade = texture(grain, plane * .061).r;
	float marks = texture(grain, plane * mix(vec2(.48,.094),vec2(1.86,.15),floorboard)).r;
	float speck = texture(grain, plane * .87).r;
	float grime = marks * .50 + speck * .21 + fade * .29 + .087 * base;
	vec3 wall = tint * (.63 + .42 * fade + .27 * speck + .19 * marks);
	wall *= 1.0 - .26 * smoothstep(.617,.752,grime);
	wall *= 1.0 - .15 * base;
	float flakes = smoothstep(.719,.789,grime) * (1.0 - floorboard);
	ALBEDO = mix(wall, vec3(.15,.102,.065), flakes * .66);
	ROUGHNESS = .94;
}
