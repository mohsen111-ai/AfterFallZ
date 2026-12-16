shader_type spatial;

// Identical world coordinates on asphalt, paint and concrete. All noise
// comes from the same mipmapped lookup used by the terrain.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float rain;
uniform float day;
varying vec2 position;
varying vec3 base;
varying float east;

void vertex() {
	position = VERTEX.xz;
	base = pow(COLOR.rgb, vec3(2.2));
	east = step(.001, VERTEX.y) * (1.0 - step(.003, VERTEX.y));
}

void fragment() {
	vec2 p = position;
	float large = texture(grain, p * .017).r;
	float stain = texture(grain, p * .085).r;
	float grit = texture(grain, p * .84).r;
	float damage = stain * .6 + grit * .4;
	float lane = abs(mod(p.x + 150., 300.) - 150.);
	float cross = min(min(abs(p.y + 350.), abs(p.y + 100.)), min(abs(p.y - 175.), abs(p.y - 400.)));
	float across = mix(lane, cross, east);
	float tires = 1.0 - smoothstep(.06, .38, abs(abs(across - 1.99) - .79) + .115 * grit);
	float border = smoothstep(3., 4.6, across + .5 * damage);
	vec3 road = vec3(.063,.065,.072) * (1.04 - tires * .32 - border * .29);
	road = mix(road, vec3(.127,.103,.072), border * smoothstep(.36,.7,stain));
	float apron = step(4.249,p.x) * step(p.x,21.751) * step(-19.51,p.y) * step(p.y,11.51);
	if (base.r > .15 && base.r < .34) {
		road = base * .82;
		if (apron > .5) {
			vec2 seam = abs(fract((p - vec2(.48,1.6)) * .28 + .0018 * grit) - .5);
			float closest = min(seam.x,seam.y);
			road *= .63 + .37 * smoothstep(.0,.009,closest);
			vec2 pumps = vec2(abs(abs(p.x - 11.75) - 3.65), abs(p.y + 5.0));
			float spill = length(max(vec2(0.), pumps - vec2(.48,2.48)));
			road *= .34 + .66 * smoothstep(.0, 1.7, spill + damage - .38);
		}
	} else if (base.r >= .34) {
		road = mix(road, base, smoothstep(.34,.49,damage));
	}
	road *= (.49 + .60 * large + .43 * stain) * (.58 + .8 * grit);
	road *= 1.0 - .38 * smoothstep(.60,.74, damage + large * .07);
	float pool = rain * (1. - smoothstep(.375,.426, stain * .65 + .35 * large + .037 * grit));
	float grazing = pow(1.0 - clamp(dot(NORMAL,VIEW), .0, 1.), 3.);
	ALBEDO = road * (1. - .34 * rain - .19 * pool);
	ROUGHNESS = .95 - .36 * rain - .46 * pool;
	EMISSION = mix(vec3(.048,.078,.13), vec3(.35,.41,.47), day) * (.08 * rain + pool) * (.13 + .68 * grazing);
}
