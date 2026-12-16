shader_type spatial;
render_mode cull_back;

// Half track, hub height and the front/rear axle positions in model space.
uniform vec4 axles;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform mat3 tilt = mat3(1.0);
uniform float roll;
uniform float steer;
uniform float lift;
uniform vec3 front_lens;
uniform vec3 rear_lens;
uniform vec2 signals;
varying vec3 glow;
varying vec3 shell;
varying vec3 faces;
varying float glass;
varying float side;


void vertex() {
	shell = VERTEX;
	vec3 axis = abs(NORMAL);
	faces = axis;
	side = step(.82, axis.x);
	glass = 1.0 - step(.018, distance(COLOR.rgb,vec3(.035,.076,.098)));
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
		VERTEX.y += lift * axles.y * 1.7 - axles.y;
		VERTEX = tilt * VERTEX;
		VERTEX.y += axles.y;
		NORMAL = tilt * NORMAL;
	}
}

void fragment() {
	vec2 panel = faces.y > .72 ? shell.xz : vec2(faces.x > faces.z ? shell.z : shell.x, shell.y);
	float dirt = texture(grain, panel * .19).r;
	float chip = texture(grain, panel * 1.56).r;
	float scratch = texture(grain, panel * vec2(.21, 3.1)).r;
	float mud = smoothstep(.34,.87,.77 - shell.y + dirt * .66 + chip * .29);
	float lower = 1.0 - smoothstep(.32,1.48,shell.y);
	float pits = .56 * chip + .44 * dirt + lower * .054;
	float wheel = step(.5,UV.x);
	vec3 finish = COLOR.rgb * (.76 + .35 * dirt + .13 * chip);
	// Broken cream coachline and orange primer showing through the paint.
	float stripe = side * step(abs(shell.y - axles.y - .55), .037) * step(.385, scratch);
	finish = mix(finish,vec3(.64,.52,.32), stripe * .73 * (1. - wheel));
	finish = mix(finish, vec3(.19,.061,.021), smoothstep(.688,.761,pits) * (1. - wheel));
	finish = mix(finish, vec3(.082,.059,.039) * (.5 + chip), mud * (.76 - .52 * wheel));
	finish *= .84 + .28 * scratch;
	vec3 abs_pos = vec3(abs(shell.x),shell.yz);
	vec3 lens = abs(abs_pos - front_lens);
	if (lens.x < .155 && lens.y < .099 && lens.z < .073) {
		float bars = step(.40,fract(lens.x*45.));
		finish = mix(vec3(.43,.395,.31),vec3(.68,.62,.49),bars);
		if (abs_pos.x > front_lens.x + .104) {
			finish = vec3(.79,.312,.041);
		}
	} else if (abs_pos.z > front_lens.z - .065 && abs_pos.x < .42 && lens.y < .116) {
		finish *= .52 + .69 * step(.62,fract(shell.y * 22.));
	}
	float band = smoothstep(.57,.604, (.51 * shell.y - .23 * shell.x - .08 * shell.z) + .013 * dirt);
	float rim = pow(1. - max(0.,dot(NORMAL,VIEW)), 2.);
	ALBEDO = mix(finish, vec3(.019,.035,.045) + vec3(.081,.125,.157) * (band + rim), glass);
	EMISSION = glow;
	ROUGHNESS = mix(.54 + .28 * mud + .12 * wheel, .18, glass);
}
