shader_type spatial;
render_mode cull_disabled, vertex_lighting, shadows_disabled;

uniform sampler2D foliage : source_color, filter_linear_mipmap, repeat_disable;
uniform float gust = 1.;
uniform float mip_bias;
varying vec3 tint;
varying float clip_level;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	float d = distance(world, CAMERA_POSITION_WORLD);
	clip_level = mix(.33,.16,smoothstep(21.,101.,d));
	tint = COLOR.rgb * COLOR.rgb;
	if (UV.x >= 0.) {
		float envelope = max(0.,VERTEX.y);
		float sway = .65*sin(world.z*.49+world.x*.3+TIME*1.38)+.35*sin(world.x*1.46+TIME*2.53);
		VERTEX.x += envelope * .011 * gust * sway;
		NORMAL = normalize(vec3(NORMAL.x*.52,1.,NORMAL.z*.52));
	}
}

void fragment() {
	vec4 leaf = texture(foliage,UV,mip_bias);
	bool wood = UV.x < 0.;
	ALBEDO = wood ? tint : tint*(.31+leaf.rgb*1.29);
	ALPHA = wood ? 1. : leaf.a;
	ALPHA_SCISSOR_THRESHOLD = clip_level;
	ROUGHNESS = .91;
}
