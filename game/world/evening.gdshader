shader_type sky;
render_mode use_debanding;

uniform vec3 sun_direction = vec3(0.163, 0.204, -0.97);

float hash(vec2 v) {
	vec3 p = fract(v.xyx * vec3(.1031, .11369, .13787));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

float noise(vec2 v) {
	vec2 f = fract(v);
	f = f * f * (3.0 - 2.0 * f);
	vec2 i = floor(v);
	return mix(mix(hash(i), hash(i + vec2(1,0)), f.x),
		mix(hash(i + vec2(0,1)), hash(i + vec2(1)), f.x), f.y);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = max(0.0, dir.y);
	float d = distance(normalize(sun_direction), dir);
	vec3 horizon = mix(vec3(.72,.64,.54), vec3(1.14,.42,.14), exp(-2.4*d));
	vec3 col = mix(horizon, vec3(.016,.081,.142), 1.0 - exp(-4.5*h));
	vec2 uv = dir.xz / (h + .08) * vec2(1.6, 3.4);
	float n = noise(uv)*.56 + noise(uv*2.2)*.29 + noise(uv*5.6)*.15;
	float streaks = smoothstep(.45,.72,n) * smoothstep(.06,.25,h);
	col = mix(col, mix(vec3(.25,.28,.34), vec3(.98,.59,.38), exp(-1.9*d)), streaks*.84);
	col += vec3(1.0,.51,.16) * (.44*exp(-5.0*d) + .46*exp(-18.0*d));
	col += vec3(3.,1.9,.91) * (1.0-smoothstep(.041,.043,d));
	COLOR = col;
}
