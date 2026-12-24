shader_type canvas_item;
// The round view down a microscope, out of focus by `blur`.

uniform sampler2D seen : filter_linear, repeat_disable;
uniform float blur = 0.0;
uniform float bright = 1.0;
uniform vec2 shape = vec2(1.7778, 1.0); // Width against height of the window.

void fragment() {
	vec2 q = (UV - 0.5) * shape;
	float r = length(q) / 0.46;
	vec2 at = q / 0.92 + 0.5;
	vec3 c = vec3(0.0);
	float total = 0.0;
	for (int i = 0; i < 28; i++) {
		float far = sqrt(float(i) / 28.0) * blur * 0.045;
		float a = float(i) * 2.399963;
		vec2 off = far * vec2(cos(a), sin(a));
		float fringe = 0.0016 * r * r + blur * 0.0022;
		vec2 out_way = normalize(q + 0.0001) * fringe;
		c += vec3(texture(seen, at + off + out_way).r, texture(seen, at + off).g, texture(seen, at + off - out_way).b);
		total += 1.0;
	}
	c /= total;
	c *= bright * (1.06 - 0.42 * r * r);
	float hair = smoothstep(0.0012, 0.0004, min(abs(q.x), abs(q.y))) * step(r, 0.97); // Cross-hairs.
	c *= 1.0 - 0.28 * hair;
	c *= smoothstep(1.0, 0.985, r);
	c += vec3(0.02, 0.022, 0.025) * smoothstep(1.35, 1.0, r) * step(1.0, r);
	COLOR = vec4(c, 1.0);
}
