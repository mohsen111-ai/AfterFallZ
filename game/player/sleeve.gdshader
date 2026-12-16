shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

instance uniform bool gloved = true;

void fragment() {
	float u = UV.x;
	// UV rows identify the original material. Keep the cuff stitched on
	// the moving arm in bind space.
	vec3 denim = vec3(.066, .122, .144);
	vec3 cuff = vec3(.025, .041, .047);
	vec3 leather = vec3(.254, .118, .049);
	vec3 skin = vec3(.53, .256, .142);
	vec3 color = denim;
	if (UV.y < .5) {
		color = gloved ? leather : skin;
		if (gloved && u < .715) {
			color = cuff;
		}
	} else if (u > .575) {
		color = cuff;
		if (u > .593 && u < .604) {
			color = vec3(.64, .30, .079);
		}
	}
	ALBEDO = color;
	ROUGHNESS = .93;
}
