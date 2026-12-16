shader_type spatial;
render_mode cull_disabled, unshaded;

// The red channel is a per-bird seed. Each bird banks around a common
// thermal and alternates a short series of wing beats with a long glide.
void vertex() {
	float seed = COLOR.r;
	float orbit = TIME * (.32 + seed * .091) + seed * 6.28;
	float beat = TIME * 12.4 + seed * 21.;
	float lift = smoothstep(.45, .83, cos(orbit * 4.3));
	float span = VERTEX.x;
	VERTEX.y += abs(span) * (.13 + sin(beat) * .53 * lift) - span * .19;
	VERTEX.x *= 1.0 - .09 * lift * abs(sin(beat));
	VERTEX.x += 11.0 + seed * 6.;
	VERTEX.xz = mat2(vec2(cos(orbit),sin(orbit)),vec2(-sin(orbit),cos(orbit))) * VERTEX.xz;
	VERTEX.y += seed * 5. + sin(orbit * 2.4);
}

void fragment() {
	ALBEDO = vec3(.008,.01,.013);
}
