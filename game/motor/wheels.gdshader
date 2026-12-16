shader_type spatial;
render_mode cull_back;

// Half track, hub height and the front/rear axle positions in model space.
uniform vec4 axles;
uniform float roll;
uniform float steer;
uniform float lift;
uniform vec3 front_lens;
uniform vec3 rear_lens;
uniform vec2 signals;
varying vec3 glow;

void vertex() {
	vec3 p = vec3(abs(VERTEX.x), VERTEX.yz);
	glow = vec3(0.0);
	if (all(lessThan(abs(p - front_lens), vec3(0.157, 0.105, 0.066)))) {
		glow = vec3(1.0, 0.89, 0.67) * signals.x;
	}
	if (all(lessThan(abs(p - rear_lens), vec3(0.092, 0.088, 0.047)))) {
		glow = vec3(1.0, 0.023, 0.006) * signals.y;
	}
	float z = VERTEX.z > 0.0 ? axles.z : axles.w;
	vec3 hub = vec3(sign(VERTEX.x) * axles.x, axles.y, z);
	vec3 rel = VERTEX - hub;
	if (UV.x > 0.5) {
		float a = VERTEX.z > 0.0 ? steer : 0.0;
		mat2 spin = mat2(vec2(cos(roll),sin(roll)), vec2(-sin(roll),cos(roll)));
		mat2 turn = mat2(vec2(cos(a),-sin(a)), vec2(sin(a),cos(a)));
		rel.yz = spin * rel.yz;
		rel.xz = turn * rel.xz;
		VERTEX = hub + rel * (1.0 + lift);
		VERTEX.y += lift * axles.y;
		NORMAL.yz = spin * NORMAL.yz;
		NORMAL.xz = turn * NORMAL.xz;
	} else {
		VERTEX.y += lift * axles.y * 1.7;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	EMISSION = glow;
	ROUGHNESS = 0.86;
}
