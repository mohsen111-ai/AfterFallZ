shader_type spatial;
render_mode cull_disabled, vertex_lighting, shadows_disabled;

uniform sampler2D foliage : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D bark : source_color, filter_linear_mipmap, repeat_enable;
uniform float gust = 1.;
uniform float mip_bias;
// XYZ points from the lens to the car, W is the length of that segment.
uniform vec4 chase = vec4(0.);
varying vec3 tint;
varying flat float clip_level;
varying vec2 bark_uv;

void vertex() {
	// The skyline mesh stores UV.x + 3, including the -1 bark marker.
	bool distant = UV.x > 1.5;
	if (distant) {
		UV.x -= 3.;
		float bottom = mod(INSTANCE_CUSTOM.a, 10.);
		if (UV.x >= 0.) {
			if (VERTEX.y < .5) VERTEX.y = bottom;
			UV.x += .5 * step(10., INSTANCE_CUSTOM.a);
			COLOR.rgb *= INSTANCE_CUSTOM.rgb;
		} else if (VERTEX.y > .5) {
			VERTEX.y = bottom + 1.6;
		}
		vec2 right = normalize(vec2(MODELVIEW_MATRIX[0].x, MODELVIEW_MATRIX[2].x));
		VERTEX.xz = right * VERTEX.x;
		NORMAL = vec3(.0, 1., .0);
	}
	// World-stable asymmetry. Keep the base centered on its collision trunk.
	vec2 lean = fract(MODEL_MATRIX[3].xz * vec2(.713,.473)) - .5;
	float leader = max(0., VERTEX.y - .54);
	VERTEX.xz += lean * (.018 * leader * leader);
	tint = COLOR.rgb * COLOR.rgb;
	bark_uv = vec2(VERTEX.y*.67,(VERTEX.x+.74*VERTEX.z)*1.73);
	clip_level = distant ? .29 : .43;
	if (UV.x >= 0.) {
		if (chase.w > .0 && !distant && (UV.x < .5 || UV.y < .5) && CUSTOM0.w > .0) {
			vec3 center = (MODEL_MATRIX * vec4(CUSTOM0.xyz,1.)).xyz - CAMERA_POSITION_WORLD;
			float along = clamp(dot(center, chase.xyz), 0., chase.w);
			float lateral = length(center - along * chase.xyz);
			float radius = CUSTOM0.w * length(MODEL_MATRIX[0].xyz);
			float clearance = .42 + .68 * min(radius, 1.75) + .07 * along;
			float exposed = smoothstep(clearance, clearance + .75, lateral);
			if (UV.x < .5 && UV.y < .5) {
				// Keep the tip of the tall central crown above the vehicle.
				float gap = length(center.xz - along * chase.xz);
				float lift = 1. - smoothstep(clearance, clearance + 1., gap);
				VERTEX.y += max(0., CUSTOM0.y - VERTEX.y) * lift;
			} else {
				// Fold pine sprays back toward the trunk, leaving no detached tips.
				vec3 pivot = UV.x < .5 ? vec3(0., CUSTOM0.y, 0.) : CUSTOM0.xyz;
				VERTEX = mix(pivot, VERTEX, exposed);
			}
		}
		vec3 world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
		float sway = sin(world.z*.49+world.x*.3+TIME*1.38);
		VERTEX.x += max(0.,VERTEX.y) * .011 * gust * sway;
		if (distant) {
			// Vary the outline and keep the canopy in front of its trunk.
			if (lean.x > 0.) UV.x = floor(UV.x*2.) + .5 - UV.x;
			vec2 front = vec2(MODELVIEW_MATRIX[0].z, MODELVIEW_MATRIX[2].z);
			VERTEX.xz += front * (.15 / max(.01, length(MODEL_MATRIX[0].xyz)));
		}
		if (!distant) {
			NORMAL = normalize(vec3(VERTEX.x*.39,1.,VERTEX.z*.39));
			tint *= mix(.62,1.19,clamp(dot(VERTEX.xz,VERTEX.xz)*.34,0.,1.));
		}
	}
}

void fragment() {
	if(UV.x<0.) {
		vec3 grain = textureGrad(bark,.005+.49*fract(bark_uv),dFdx(bark_uv)*.49,dFdy(bark_uv)*.49).rgb;
		ALBEDO = tint * (.36+2.95*grain);
		ALPHA = 1.;
	} else {
		vec4 leaf = texture(foliage,UV,mip_bias);
		ALBEDO = tint*(.21+leaf.rgb*1.72);
		ALPHA = leaf.a;
	}
	ALPHA_SCISSOR_THRESHOLD = clip_level;
	ROUGHNESS = .91;
}
