shader_type spatial;
render_mode cull_disabled;
// A banner hung from its top edge, stirring in the wind, with a torn hem.

uniform vec3 color : source_color = vec3(0.42, 0.03, 0.035);
uniform vec3 paint : source_color = vec3(0.62, 0.44, 0.16);
/// 0 for plain, 1 for a wreath, 2 for two daggers and a cap.
uniform int device = 0;
uniform float wind = 1.0;
uniform float torn = 0.12;
uniform vec2 size = vec2(0.7, 1.1);

varying float phase;

float hash(float n) {
	return fract(sin(n * 91.7) * 4375.5);
}

void vertex() {
	phase = dot(MODEL_MATRIX[3].xz, vec2(1.7, 2.9));
	float down = UV.y;
	float t = TIME * 1.7 + phase;
	float wave = sin(t + down * 3.4 + UV.x * 2.2) * 0.6 + sin(t * 1.7 - UV.x * 4.0 + down * 6.0) * 0.4;
	VERTEX.z += wave * down * 0.09 * wind + sin(UV.x * 18.0) * 0.012;
	VERTEX.x += sin(t * 0.8 + down * 2.0) * down * 0.03 * wind;
	NORMAL = normalize(vec3(-cos(t + down * 3.4 + UV.x * 2.2) * down * 0.45 - cos(UV.x * 18.0) * 0.3, 0.1, 1.0));
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

void fragment() {
	float strip = floor(UV.x * 9.0);
	float hem = 1.0 - torn * (0.25 + 0.75 * hash(strip + floor(phase * 10.0))) - 0.02 * sin(UV.x * 70.0) * step(0.001, torn);
	if (UV.y > hem) {
		discard;
	}
	vec2 weave = fract(UV * size * 230.0);
	vec3 cloth = color * (0.86 + 0.14 * step(0.5, fract(weave.x * 0.5 + weave.y * 0.5)));
	cloth *= mix(1.0, 0.62, smoothstep(0.55, 1.0, UV.y) * hash(strip * 3.1 + 1.0));
	vec2 p = (UV - vec2(0.5, 0.42)) * size / size.x;
	float mark = 0.0;
	if (device == 1) {
		float ring = length(p);
		float leaves = 0.035 + 0.022 * abs(sin(atan(p.y, p.x) * 11.0));
		mark = smoothstep(leaves + 0.008, leaves, abs(ring - 0.24)) * step(0.08, abs(p.x) + step(0.0, p.y));
	} else if (device == 2) {
		float cap = max(length((p - vec2(0.0, 0.02)) * vec2(1.0, 0.8)) - 0.095, p.y - 0.02);
		mark = smoothstep(0.008, 0.0, cap);
		for (float s = -1.0; s < 2.0; s += 2.0) {
			vec2 q = p - vec2(0.24 * s, 0.0);
			float blade = seg(q, vec2(0.0, 0.02), vec2(0.0, 0.2)) - 0.022 * smoothstep(0.24, 0.0, q.y);
			float hilt = min(seg(q, vec2(0.0, -0.13), vec2(0.0, 0.0)) - 0.014, seg(q, vec2(-0.05, 0.0), vec2(0.05, 0.0)) - 0.012);
			mark = max(mark, smoothstep(0.008, 0.0, min(blade, hilt)));
		}
	}
	ALBEDO = mix(cloth, paint * (0.8 + 0.2 * hash(floor(UV.y * 90.0))), mark * 0.9);
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	BACKLIGHT = color * 0.25;
}
