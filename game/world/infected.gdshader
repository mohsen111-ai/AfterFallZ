shader_type spatial;

instance uniform vec4 shirt : source_color;
instance uniform vec4 trousers : source_color;
instance uniform vec4 hair : source_color;
instance uniform float outfit;
uniform sampler2D features : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying flat float fabric;

void vertex() {
	fabric = 0.0;
	if (COLOR.b > 0.55 && COLOR.g < 0.1) {
		if (COLOR.r < 0.1) {
			COLOR.rgb = hair.rgb;
		} else {
			fabric = 1.0;
			COLOR.rgb = shirt.rgb * vec3(0.61, 0.38, 0.35);
		}
	} else if (COLOR.r > 0.95) {
		fabric = 1.0;
		COLOR.rgb = shirt.rgb;
	} else if (COLOR.r < 0.01) {
		fabric = 2.0;
		COLOR.rgb = trousers.rgb;
	}
}

vec3 jacket(vec3 dye, vec2 p, bool front) {
	float w = abs(p.x);
	// Reflective road crew vest, lumber check or faded field jacket.
	if (outfit < .5) {
		if (abs(p.y-4.74)<.099 || abs(w-.39)<.084 && p.y>4.83) {
			dye = vec3(.51,.46,.26);
		} else if (w>.72) {
			dye = vec3(.049,.059,.056);
		}
	} else if (outfit < 1.5) {
		vec2 grid = abs(fract(p * 2.63) - .5);
		dye *= .35 + .35 * step(.158,grid.x) + .35 * step(.16,grid.y);
		dye += vec3(.052,.042,.032) * (1.-step(.022,min(grid.x,grid.y)));
	} else {
		if (abs(w-.48)<.133 && p.y>6.07) { dye *= .38; }
		if (abs(p.y-5.81)<.062 && w>.69) { dye = vec3(.32,.14,.062); }
	}
	if (front) {
		float collar = (p.y-5.5)*.355;
		if (w < max(.041,collar)) {
			dye = w<collar-.046 ? vec3(.203,.188,.146) : vec3(.024,.022,.018);
		} else if (w < collar+.14 && p.y>5.81) {
			dye *= .45;
		}
		if (w<.021 && p.y<5.52 && fract(4.*p.y)<.19) { dye = vec3(.43,.32,.19); }
		if (abs(w-.285)<.143 && abs(p.y-5.353)<.171 && outfit>.5) {
			dye *= p.y>5.43 ? 1.45 : .54;
		}
	}
	return dye;
}

void fragment() {
	vec2 p = vec2(fract(UV2.x)-.5,1.-UV2.y)*8.;
	float dirt = texture(grain,p*.238+outfit*.4).r;
	float grainy = texture(grain,p*.96).r;
	vec3 pigment = COLOR.rgb;
	if (UV.x > 0.0) {
		vec2 uv = vec2(outfit<1.5 ? UV.x : 1.-UV.x,UV.y);
		vec4 feature = texture(features, uv);
		pigment = mix(pigment, feature.rgb,feature.a);
		if (outfit > 1.5 && uv.y > .79-abs(uv.x-.5)*.83+dirt*.078) {
			pigment = mix(pigment,hair.rgb,.69);
		}
	} else if (fabric == 1.) {
		pigment = jacket(pigment,p,UV2.x<1.);
	} else if (fabric == 2.) {
		if (p.y>3.87) { pigment = vec3(.034,.025,.018); }
		if (abs(p.y-2.18)<.285 && UV2.x<1.) { pigment *= .45; }
		if (abs(p.x)<.14 && p.y>3.88 && UV2.x<1.) { pigment = vec3(.31,.235,.148); }
	}
	if (p.y<.89) {
		pigment = p.y<.12 ? vec3(.015,.014,.013) : vec3(.059,.037,.022);
		if (abs(p.y-.79)<.056) { pigment *= 2.; }
	}
	float wear = dirt*.68+grainy*.32;
	pigment *= .57+.76*wear;
	pigment = mix(pigment,vec3(.062,.018,.012),smoothstep(.62,.732,wear)*.86);
	ALBEDO = pigment;
	ROUGHNESS = 0.94;
}
