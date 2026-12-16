shader_type spatial;
render_mode cull_disabled, vertex_lighting, shadows_disabled;
varying vec3 tint;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float sway=sin(p.x*1.6+p.z*1.1+TIME*2.0);
	VERTEX.x+=max(0.,VERTEX.y)*.145*sway;
	NORMAL=normalize(vec3(NORMAL.x*.31,1.,NORMAL.z*.31));
	tint=COLOR.rgb*COLOR.rgb*mix(.59,1.6,smoothstep(.0,.47,VERTEX.y));
}
void fragment(){
	ALBEDO=tint;
	ROUGHNESS=1.;
}
