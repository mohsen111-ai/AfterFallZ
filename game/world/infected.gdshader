shader_type spatial;

// Palette markers are baked per face. Keep one shared mesh and material
// while changing the clothing and cropped hair between encounters.
instance uniform vec4 shirt : source_color;
instance uniform vec4 trousers : source_color;
instance uniform vec4 hair : source_color;

void vertex() {
	if (COLOR.b > 0.55 && COLOR.g < 0.1) {
		COLOR.rgb = COLOR.r < 0.1 ? hair.rgb : shirt.rgb * vec3(0.61, 0.38, 0.35);
	} else if (COLOR.r > 0.95) {
		COLOR.rgb = shirt.rgb;
	} else if (COLOR.r < 0.01) {
		COLOR.rgb = trousers.rgb;
	}
}

void fragment() {
	vec3 pigment = COLOR.rgb;
	if (UV.x > 0.0) {
		// The face is projected in bind space. Use angular shadows along
		// the sockets and jaw to match the flat planes in the mesh.
		float x = abs(UV.x - 0.5);
		float y = 0.36 - UV.y;
		float socket = abs(x - 0.135) + 1.44 * abs(y + 0.08 * (x - 0.135));
		float cheek = abs(x - 0.174) + abs(y + 0.102);
		pigment *= 0.64 + 0.36 * smoothstep(0.025, 0.16, cheek);
		if (socket < 0.114) {
			pigment *= vec3(0.23, 0.16, 0.19);
			if (socket < 0.045) {
				pigment = vec3(0.60, 0.55, 0.34);
			}
		} else if (y < -0.218 && y > -0.4 && x + abs(y + 0.307) < 0.20) {
			pigment *= vec3(0.48, 0.18, 0.15);
		}
	}
	ALBEDO = pigment;
	ROUGHNESS = 0.94;
}
