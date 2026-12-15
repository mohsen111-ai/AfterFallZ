shader_type spatial;
render_mode cull_disabled, vertex_lighting, shadows_disabled;
varying vec3 tint;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float sway=sin(p.x*1.6+p.z*1.1+TIME*2.0);
	VERTEX.x+=max(0.,VERTEX.y)*.145*sway;
	tint=COLOR.rgb*COLOR.rgb;
}
void fragment(){
	ALBEDO=tint;
	ROUGHNESS=1.;
}
