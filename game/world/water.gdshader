shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
// XY holds the last stroke in district coordinates. Z is its age in seconds.
uniform vec3 wake0 = vec3(0.0, 0.0, 2.0);
uniform vec3 wake1 = vec3(0.0, 0.0, 2.0);
uniform vec3 wake2 = vec3(0.0, 0.0, 2.0);
varying vec3 world;
varying float depth;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// The farmhouse is a shallow puddle with a separate, level surface.
	depth = world.y > 0.0 ? 0.16 : UV.x;
	float swell = sin(dot(world.xz, vec2(0.48, 0.34)) - TIME * 1.7);
	VERTEX.y += swell * 0.044 * smoothstep(0.0, 1.4, depth);
}

float ring(vec3 ripple) {
	float age = ripple.z;
	if (age >= 1.55) { return 0.0; }
	float d = length(world.xz - ripple.xy) - age * 1.45;
	float line = 1.0 - smoothstep(0.0, 0.073, abs(d));
	float inner = 1.0 - smoothstep(0.0, 0.10, abs(d + 0.24));
	return (line + inner * 0.47) * (1.0 - smoothstep(0.12, 1.55, age));
}

void fragment() {
	vec2 p = world.xz;
	float flow = world.x < -100.0 ? 1.0 : 0.0;
	p.y -= flow * TIME * 0.62;
	vec2 drift = TIME * vec2(0.014, -0.024);
	float a = texture(grain, p * vec2(0.056, 0.155) + drift).r;
	float b = texture(grain, p * vec2(0.127, 0.29) - drift + vec2(a * 0.063)).r;
	float crest = sin(dot(p, vec2(0.57, 4.5)) + a * 6.3 + TIME * 1.35);
	float wake = ring(wake0) + ring(wake1) + ring(wake2);
	vec3 tilt = vec3((a - 0.5) * 0.32, 0.0, (b - 0.5) * 0.34 + crest * 0.041 + wake * 0.12);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(tilt, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	float bank = smoothstep(0.0, 0.64, depth);
	vec3 shallows = mix(vec3(0.235, 0.206, 0.128), vec3(0.047, 0.186, 0.157), bank);
	vec3 lake = mix(shallows, vec3(0.012, 0.056, 0.08), smoothstep(0.58, 2.3, depth));
	float foam = (1.0 - smoothstep(0.015, 0.088, depth + 0.05 * crest)) * smoothstep(0.31, 0.72, a);
	float glint = smoothstep(0.68, 0.83, a * 0.35 + b * 0.65 + crest * 0.06);
	vec3 surface = mix(lake, vec3(0.32, 0.435, 0.495), fres);
	ALBEDO = surface * (0.77 + 0.46 * a) + vec3(0.55, 0.72, 0.72) * (wake * 0.63 + foam * 0.68 + glint * 0.15);
	ROUGHNESS = 0.41;
	SPECULAR = 0.14;
}
