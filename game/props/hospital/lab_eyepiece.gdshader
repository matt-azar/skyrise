shader_type canvas_item;
// The round view down Miss Vale's microscope: soft when out of focus, dim at the rim,
// with a pointer in the eyepiece.

uniform sampler2D seen : filter_linear, repeat_disable;
uniform float aspect = 1.7778;
uniform float blur = 0.0; // As a part of the view.
uniform float bright = 1.0;
uniform float shown = 1.0;

void fragment() {
	vec2 q = (UV - 0.5) * vec2(aspect, 1.0) / 0.93;
	float r = length(q) * 2.0;
	vec3 c = vec3(0.0);
	if (r < 1.03) {
		vec2 at = q * 0.98 + 0.5;
		float turn = 6.283 * fract(52.9829 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711, 0.00584))));
		float total = 0.0;
		int taps = blur < 0.0006 ? 1 : 32;
		for (int i = 0; i < taps; i++) {
			turn += 2.39996;
			float reach = sqrt((float(i) + 0.5) / 32.0);
			vec2 tap = vec2(cos(turn), sin(turn)) * reach * blur * (taps == 1 ? 0.0 : 1.0);
			vec2 fringe = q * r * r * 0.0045;
			c += vec3(texture(seen, at + tap - fringe).r, texture(seen, at + tap).g, texture(seen, at + tap + fringe).b);
			total += 1.0;
		}
		c /= total;
		c *= bright * (1.06 - 0.4 * pow(r, 2.8));
		vec2 way = normalize(vec2(1.0, -0.72));
		float along = dot(q, way), off = abs(dot(q, vec2(-way.y, way.x)));
		float needle = smoothstep(0.0015, 0.0006, off - 0.0022 * smoothstep(0.02, 0.4, along)) * smoothstep(0.03, 0.04, along);
		c *= 1.0 - 0.85 * needle;
		c *= smoothstep(1.0, 0.988, r);
	}
	float ring = smoothstep(1.09, 1.0, r) * smoothstep(0.985, 1.01, r);
	c += vec3(0.07, 0.055, 0.035) * ring * bright * (0.6 + 0.8 * q.y);
	COLOR = vec4(c, shown);
}
