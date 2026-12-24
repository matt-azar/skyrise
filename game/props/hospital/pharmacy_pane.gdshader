shader_type spatial;
render_mode unshaded;
// The lit backs of the great wall. The instance's color is the tint, and its custom
// data is: how bright, and 0 for an opal back or 1 for a leaded fan in an arch.

varying flat vec4 tint;
varying flat vec4 about;

float lead(float along, float wide) {
	float soft = fwidth(along) + 0.0001;
	return smoothstep(wide - soft, wide + soft, abs(along));
}

void vertex() {
	tint = COLOR;
	about = INSTANCE_CUSTOM;
}

void fragment() {
	vec3 color;
	if (about.y < 0.5) {
		vec2 off = (UV - vec2(0.5, 0.62)) * vec2(1.0, 1.1);
		float glow = exp(-dot(off, off) * 3.6);
		color = mix(tint.rgb, vec3(1.0, 0.86, 0.62), 0.45 * about.x) * (0.035 + about.x * (0.12 + 0.75 * glow));
	} else {
		vec2 spot = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
		float away = length(spot);
		float turn = atan(spot.y, spot.x) / PI * 9.0;
		float petal = mod(floor(turn), 2.0);
		float ring = away < 0.3 ? 0.0 : away < 0.68 ? 1.0 : 2.0;
		vec3 pale = mix(tint.rgb, vec3(1.0, 0.9, 0.68), 0.62);
		vec3 piece = ring < 0.5 ? pale : mod(petal + ring, 2.0) < 0.5 ? tint.rgb : mix(tint.rgb, pale, 0.45);
		float grain = 0.86 + 0.14 * sin(spot.x * 41.0 + sin(spot.y * 23.0) * 2.0);
		float leads = lead(away - 0.3, 0.012) * lead(away - 0.68, 0.012) * lead(away - 0.985, 0.02);
		if (away > 0.3) {
			leads *= lead((turn - round(turn)) * away / 9.0 * PI, 0.011);
		}
		color = piece * grain * leads * (0.055 + about.x * mix(1.15, 0.75, away));
	}
	ALBEDO = color;
}
