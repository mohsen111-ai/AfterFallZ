shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
varying float opacity;
void vertex(){
	float seed = fract(float(INSTANCE_ID)*.618);
	float phase = fract(seed-TIME*(1.4+.72*seed));
	VERTEX.y *= .52+1.16*seed;
	VERTEX.y += phase*8.-4.;
	VERTEX.x += VERTEX.y*.17 + sin(TIME*2.+seed*6.)*.17;
	opacity = (.13+seed*.23)*smoothstep(0.,.12,phase)*(1.-smoothstep(.9,1.,phase));
}
void fragment(){
	ALBEDO=vec3(.58,.66,.72);
	ALPHA=opacity*(1.-abs(UV.y*2.-1.));
}
