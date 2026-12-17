shader_type spatial;
// Scale the mineral seams with the actual outcrop. Mapping stays continuous
// over the low-poly stone faces. A dark damp band seats them in the soil.
uniform sampler2D loam : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
varying vec2 uv;
varying float height;
varying vec3 tint;
void vertex() {
	vec3 world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	uv = (world.xz + vec2(.34,.87)*world.y)*.38;
	height = VERTEX.y;
	tint = COLOR.rgb;
}
void fragment() {
	vec4 rock = texture(loam,uv);
	vec3 grit = texture(relief,uv).rgb;
	float slope = (INV_VIEW_MATRIX*vec4(NORMAL,0.)).y;
	float damp = 1.-smoothstep(.0,.31,height+.08*(rock.r-.5));
	float moss = smoothstep(.47,.68,rock.r*.94+.27*damp+.18*slope);
	vec3 dry = mix(vec3(.091,.078,.061),vec3(.27,.259,.232),smoothstep(.13,.49,rock.r));
	ALBEDO = tint*mix(dry,vec3(.082,.095,.036),moss*.82)*(1.-.42*damp);
	NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(grit.x-.5,0.,grit.y-.5)*.42);
	ROUGHNESS = rock.a;
}
