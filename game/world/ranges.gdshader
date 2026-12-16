shader_type spatial;
// The playable terrain fades to the local haze color. Distant ridges
// would otherwise all be clamped to exactly the same depth-fog value.
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 haze : source_color;
uniform vec3 sun_direction;
uniform float daylight;
uniform float warmth;
uniform float mist;
varying vec3 rock;

void vertex() {
	float layer = COLOR.r;
	float relief = COLOR.g;
	float snow = COLOR.b;
	vec3 direction = normalize(VERTEX);
	float sun = pow(max(0.,dot(direction,sun_direction)),4.);
	float slope = max(0.,dot(NORMAL,sun_direction));
	vec3 slate = mix(vec3(.031,.073,.083),vec3(.156,.219,.297),layer);
	vec3 stone = mix(slate,vec3(.396,.464,.55),snow);
	vec3 light = mix(vec3(.42,.39,.31),vec3(.7,.29,.121),warmth);
	stone *= mix(.83,1.17,relief);
	stone += light * (slope * (.24+.49*snow) + sun * (.22+.59*warmth));
	stone = mix(stone*vec3(.14,.21,.32), stone,daylight);
	float clarity = smoothstep(.008,.12,direction.y) * (1.-.55*layer);
	rock = mix(haze*.84, stone, clarity*(1.-mist));
}

void fragment() {
	ALBEDO = rock;
}
