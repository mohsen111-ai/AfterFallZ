shader_type spatial;
// The playable terrain fades to the local haze color. Distant ridges
// would otherwise all be clamped to exactly the same depth-fog value.
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 haze : source_color;
uniform vec3 sun_direction;
uniform float daylight;
uniform float warmth;
uniform float mist;
uniform sampler2D stone_noise : filter_linear_mipmap, repeat_enable;
varying vec3 rock;
varying vec2 ridge;
varying float clarity;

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
	ridge = vec2((VERTEX.x+VERTEX.z)*.013, VERTEX.y*.006);
	clarity = smoothstep(.008,.12,direction.y) * (1.-.55*layer);
	rock = mix(haze*.84, stone, clarity*(1.-mist));
}

void fragment() {
	float fold = texture(stone_noise,ridge*vec2(3.8,.96)).r;
	float rim = texture(stone_noise,ridge*vec2(1.3,1.6)).r;
	vec3 far_color = rock * (.92 + fold*.16 + smoothstep(.58,.76,rim)*.12);
	ALBEDO = mix(rock, far_color, clarity*(1.-mist));
}
