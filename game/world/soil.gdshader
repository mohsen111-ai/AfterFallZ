shader_type spatial;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec2 ground;
varying vec3 soil;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	soil = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	float patches = texture(grain, ground * 0.021).r;
	float moss = texture(grain, ground * 0.007).r;
	float speckle = texture(grain, ground * 0.46).r;
	vec3 stain = mix(vec3(0.56, 0.59, 0.46), vec3(1.14, 1.13, 1.07), patches);
	float slope = 1.0 - clamp((INV_VIEW_MATRIX * vec4(NORMAL,0.0)).y,0.0,1.0);
	vec3 brush = mix(soil, vec3(0.073,0.084,0.032), smoothstep(0.41,0.84,moss+patches*0.13)*0.71);
	vec3 trail = mix(brush, vec3(.14,.113,.089), smoothstep(.026,.124,slope));
	ALBEDO = trail * stain * (0.69 + 0.68 * speckle);
	ROUGHNESS = 1.0;
}
