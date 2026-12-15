shader_type canvas_item;

float grain(vec2 v) {
	vec3 p = fract(v.xyx * vec3(.1031, .11369, .13787));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	vec2 xy = FRAGCOORD.xy;
	float g = grain(floor(xy));
	float flakes = grain(floor(xy/vec2(4.,1.7)));
	float stripe = grain(floor(vec2((xy.x+xy.y*.3)/33., (xy.y+xy.x*.07)/.95)));
	COLOR.rgb *= .91 + .09*g;
	COLOR.a *= 1. - .87*step(1.73,flakes+g) - .75*step(.984,stripe);
}
