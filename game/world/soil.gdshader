shader_type spatial;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D canopy : hint_default_black, filter_linear, repeat_disable;
varying vec2 ground;
varying vec2 cell;
varying vec3 soil;

void vertex() {
	cell = VERTEX.xz * .01;
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	soil = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	float patches = texture(grain, ground * 0.021).r;
	float moss = texture(grain, ground * 0.007).r;
	float speckle = texture(grain, ground * 0.46).r;
	vec3 stain = mix(vec3(0.56, 0.59, 0.46), vec3(1.14, 1.13, 1.07), patches);
	float slope = 1.0 - clamp((INV_VIEW_MATRIX * vec4(NORMAL,0.0)).y,0.0,1.0);
	float shade = texture(canopy,cell).r;
	float chips = texture(grain, ground * .94).r;
	vec3 brush = mix(soil, vec3(0.073,0.084,0.032), smoothstep(.422,.643,moss+patches*.21)*.82);
	vec3 trail = mix(brush, vec3(.14,.113,.089), smoothstep(.026,.124,slope));
	float flecks = .53 * chips + .47 * speckle;
	trail = mix(trail,vec3(.21,.163,.094),smoothstep(.594,.72, flecks + shade*.087) * .74);
	trail *= .73 + .54 * speckle - .24 * (1.0 - smoothstep(.24,.36,flecks));
	ALBEDO = trail * stain * (1.0 - .57 * shade);
	ROUGHNESS = 1.0;
}
