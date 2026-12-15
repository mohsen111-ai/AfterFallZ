shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
void vertex(){
	float phase=mod(float(INSTANCE_ID)*.618-TIME*1.69,1.);
	VERTEX.y+=phase*8.-4.;
	VERTEX.x+=VERTEX.y*.13;
}
void fragment(){
	ALBEDO=vec3(.53,.64,.72);
	ALPHA=.23;
}
