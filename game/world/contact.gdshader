shader_type spatial;
render_mode unshaded, depth_draw_never;
void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float shade = (1.0 - smoothstep(0.5, 1.0, p.x)) * (1.0 - smoothstep(0.56, 1.0, p.y));
	ALBEDO = vec3(0.021, 0.018, 0.014);
	ALPHA = 0.58 * shade;
}
