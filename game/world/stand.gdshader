shader_type spatial;
render_mode cull_disabled, vertex_lighting, shadows_disabled;

uniform sampler2D foliage : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D bark : source_color, filter_linear_mipmap, repeat_enable;
uniform float gust = 1.;
uniform float mip_bias;
varying vec3 tint;
varying float clip_level;
varying vec2 bark_uv;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	float d = distance(world, CAMERA_POSITION_WORLD);
	clip_level = mix(.33,.16,smoothstep(21.,101.,d));
	tint = COLOR.rgb * COLOR.rgb;
	bark_uv = vec2(VERTEX.y*.67,(VERTEX.x+.74*VERTEX.z)*1.73);
	if (UV.x >= 0.) {
		float envelope = max(0.,VERTEX.y);
		float sway = .65*sin(world.z*.49+world.x*.3+TIME*1.38)+.35*sin(world.x*1.46+TIME*2.53);
		VERTEX.x += envelope * .011 * gust * sway;
		NORMAL = normalize(vec3(NORMAL.x*.52,1.,NORMAL.z*.52));
	}
}

void fragment() {
	if(UV.x<0.) {
		vec3 grain = textureGrad(bark,.005+.49*fract(bark_uv),dFdx(bark_uv)*.49,dFdy(bark_uv)*.49).rgb;
		ALBEDO = tint * (.24+2.84*grain);
		ALPHA = 1.;
	} else {
		vec4 leaf = texture(foliage,UV,mip_bias);
		ALBEDO = tint*(.31+leaf.rgb*1.29);
		ALPHA = leaf.a;
	}
	ALPHA_SCISSOR_THRESHOLD = clip_level;
	ROUGHNESS = .91;
}
