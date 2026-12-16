shader_type sky;
render_mode use_debanding;
uniform sampler2D cloud_noise : filter_linear, repeat_enable;
uniform vec3 sun_direction=vec3(.8,.2,-.4);
uniform float daylight=1.;
uniform float cloud_cover=0.;
uniform float warmth=0.;
uniform float shift=0.;

float noise(vec2 p){
	vec2 f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return texture(cloud_noise,(floor(p)+f+.5)/64.).r;
}
void sky(){
	vec3 d=normalize(EYEDIR);
	float h=max(0.,d.y);
	float s=distance(d,sun_direction);
	float m=distance(d,-sun_direction);
	vec3 horizon=mix(vec3(.58,.69,.75),vec3(1.14,.574,.275),warmth);
	vec3 zenith=mix(vec3(.046,.176,.31),vec3(.053,.104,.179),warmth);
	vec3 col=mix(mix(vec3(.085,.122,.194),vec3(.007,.014,.048),1.-exp(-4.*h)),
		mix(horizon,zenith,1.-exp(-4.5*h)),daylight);
	vec2 uv=d.xz/(h+.08)*vec2(2.59,4.16)+vec2(shift,0.);
	float n=noise(uv)*.51+noise(uv*2.2)*.28+noise(uv*5.6)*.144+noise(uv*13.7)*.066;
	float clouds=smoothstep(.445,.685,n+cloud_cover*.34)*smoothstep(.04,.23,h);
	col+=daylight*(vec3(1.,.58,.28)*.81*exp(-4.65*s)+vec3(3.,2.1,1.34)*(1.-smoothstep(.041,.044,s)));
	if (daylight<1.){
		vec2 tile=d.xz/(h+.45)*130.;
		float star=step(.983,noise(floor(tile)))*(1.-smoothstep(.015,.17,length(fract(tile)-.5)));
		col+=(1.-daylight)*vec3(.61,.77,.96)*(.21*exp(-6.*m)+1.25*(1.-smoothstep(.043,.046,m))+star*smoothstep(.07,.3,h));
	}
	vec3 shade=mix(vec3(.05,.073,.123),mix(vec3(.38,.43,.49),vec3(.64,.467,.414),warmth),daylight);
	float silver = (1.-smoothstep(.48,.63,n)) * (1.-cloud_cover);
	shade += daylight * silver * vec3(1.,.662,.437) * (.19 + .52 * warmth + .37 * exp(-4.*s));
	COLOR=mix(col,shade*(1.48-n*.87),clouds*.94);
}
