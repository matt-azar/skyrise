shader_type spatial;
// Short carpet for the putting green, with its white marks printed on.

uniform vec3 color : source_color = vec3(0.115, 0.27, 0.125);
uniform vec2 cup = vec2(0.045, -1.55);
uniform float tee = 1.5;

varying vec3 place;

float dice(vec2 p) {
	p = round(p * 64.0) / 64.0; // Or some cards round one corner two ways, and edges show.
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float blur(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dice(i), dice(floor(i + vec2(1, 0) + 0.5)), f.x), mix(dice(floor(i + vec2(0, 1) + 0.5)), dice(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

float stripe(float d, float half_width) {
	float soft = max(fwidth(d), 0.0004);
	return 1.0 - smoothstep(half_width - soft * 0.5, half_width + soft * 0.5, abs(d));
}

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec2 p = place.xz;
	float near = 1.0 - smoothstep(0.4, 2.4, length(VERTEX));
	float tufts = mix(0.5, blur(p * 720.0) * 0.6 + blur(p * 330.0) * 0.4, near);
	float worn = blur(p * vec2(7.0, 2.2)) * 0.5 + blur(p * 19.0) * 0.5;
	// Years of balls have flattened a path to the cup.
	float path = exp(-pow((p.x - cup.x) / 0.07, 2.0)) * step(p.y, tee);
	vec3 shade = color * (0.55 + 0.75 * tufts) * (0.86 + 0.28 * worn) * (1.0 + 0.16 * path);
	float marks = stripe(p.y - tee - 0.03, 0.004) * step(abs(p.x - cup.x), 0.2);
	for (int i = 1; i < 9; i++) {
		float reach = i % 2 == 0 ? 0.035 : 0.022;
		marks = max(marks, stripe(p.y - tee - 0.03 - float(i) * 0.05, 0.0022) * step(abs(abs(p.x - cup.x) - 0.2 + reach), reach));
	}
	float ring = length(p - cup);
	marks = max(marks, stripe(ring - 0.16, 0.0025));
	marks *= 0.55 + 0.35 * tufts;
	ALBEDO = mix(shade, vec3(0.72, 0.70, 0.60), marks * 0.8);
	ROUGHNESS = 1.0;
	SPECULAR = 0.08;
	NORMAL = normalize(NORMAL + vec3(tufts - 0.5, 0.0, blur(p * 700.0 + 9.0) - 0.5) * 0.35 * near);
}
