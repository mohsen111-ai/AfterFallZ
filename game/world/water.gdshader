shader_type spatial;
render_mode cull_disabled;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Anchor waves in the district so the phase matches across cell seams.
	vec2 p = world.xz;
	float swell = sin(dot(p, vec2(0.49, 0.37)) - TIME * 0.72);
	float a = sin(dot(p, vec2(1.7, 3.6)) + swell * 2.1 + TIME * 1.64);
	float b = sin(dot(p, vec2(-0.93, 8.2)) + a + swell - TIME * 2.19);
	vec3 ripple = (VIEW_MATRIX * vec4(a * 0.026, 0.0, b * 0.036, 0.0)).xyz;
	NORMAL = normalize(NORMAL + ripple);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(vec3(0.021, 0.088, 0.091), vec3(0.23, 0.34, 0.37), fres);
	ALBEDO += vec3(0.009, 0.017, 0.014) * (a * 0.45 + b * 0.3 + swell);
	ROUGHNESS = 0.48;
	SPECULAR = 0.24;
}
