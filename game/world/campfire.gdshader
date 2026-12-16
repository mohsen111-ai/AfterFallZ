shader_type spatial;
render_mode unshaded, cull_disabled;

varying vec3 glow;

void vertex() {
	float time = TIME + MODEL_MATRIX[3].x * 0.59 + MODEL_MATRIX[3].z * 0.43;
	float phase = VERTEX.x * 19.0 + VERTEX.z * 17.0;
	if (COLOR.a < 0.5) {
		// Vertices of a spark stay together as it rises and cools.
		float cycle = fract(time * 0.91 + floor((VERTEX.y - 0.34) / 0.13) * 0.38197);
		VERTEX.y = 0.32 + mod(VERTEX.y - 0.35 + 0.01, 0.13) + cycle * 0.97;
		VERTEX.x += cycle * 0.21 + sin(time * 4.0 + phase) * 0.036;
		glow = vec3(1.0, 0.73, 0.16) * (1.0 - cycle * cycle);
	} else {
		float top = smoothstep(0.21, 0.68, VERTEX.y);
		VERTEX.x += top * (0.08 * sin(time * 6.2 + phase) + 0.06);
		VERTEX.y += top * 0.12 * sin(time * 9.3 + phase);
		glow = mix(COLOR.rgb * COLOR.rgb, vec3(1.0, 0.064, 0.009), top * 0.9);
	}
}

void fragment() {
	ALBEDO = glow;
}
