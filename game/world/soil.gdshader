shader_type spatial;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D canopy : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D surface_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief_map : filter_linear_mipmap, repeat_enable;
uniform float wet;
uniform float mip_bias;
varying vec2 ground;
varying vec2 cell;
varying float height;
varying vec3 soil;

void vertex() {
	cell = VERTEX.xz * .01;
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	height = VERTEX.y;
	soil = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	float shade = texture(canopy,cell).r;
	vec2 patches = vec2(texture(grain,ground*.022).r,texture(grain,ground*.009).r);
	vec2 uv = ground*.196 + .18*patches;
	vec4 paint = texture(surface_color,uv,mip_bias);
	vec2 grit = texture(relief_map,uv,mip_bias).rg*2.-1.;
	float slope = 1.-clamp((INV_VIEW_MATRIX*vec4(NORMAL,0.)).y,0.,1.);
	float cover = smoothstep(.44,.65,patches.x*.59+patches.y*.41+.15*(paint.r-.32)-shade*.19);
	float bank = 1.-smoothstep(-.64,.25,height+patches.y*.43);
	float lane = abs(mod(ground.x+150.,300.)-150.);
	float side = min(min(abs(ground.y+350.),abs(ground.y+100.)), min(abs(ground.y-175.),abs(ground.y-400.)));
	float verge = 1.-smoothstep(4.9,7.6,min(lane,side)+1.7*(patches.y-.5));
	vec3 grass = mix(vec3(.071,.096,.037),vec3(.161,.173,.064),patches.y);
	vec3 dirt = mix(soil,vec3(.155,.105,.064),.61);
	vec3 earth = mix(dirt,grass,cover);
	earth = mix(earth,vec3(.089,.071,.053),bank);
	earth = mix(earth,vec3(.205,.181,.149),max(verge,smoothstep(.038,.114,slope+grit.x*.02)));
	float rain = wet*(.53+.47*smoothstep(.39,.7,patches.y));
	ALBEDO = earth*(.26+2.08*paint.rgb)*(.73+.56*patches.x)*(1.-.59*shade)*(1.-.31*rain);
	NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(grit.x,.0,-grit.y)*.57);
	ROUGHNESS = clamp(paint.a+.055-bank*.29-.47*rain,.21,1.);
}
