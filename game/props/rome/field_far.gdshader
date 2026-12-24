shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Riders a mile off, seen from Pindarus's hill by failing light. `riders` holds where each
// is, how large, and whether he has lit down from his horse. The first is Titinius.

uniform vec4 riders[9];
uniform float blur : hint_range(0.0, 1.0) = 1.0;
uniform float cheer = 0.0;
uniform float wreath = 0.0;
uniform vec2 size = vec2(3.0, 0.9);

float seg(vec2 p, vec2 a, vec2 b, float r) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)) - r;
}

// A man, 1 unit tall, with his arms at his sides or thrown up.
float man(vec2 p, float arms) {
	float d = min(seg(p, vec2(0.0, 0.38), vec2(0.0, 0.72), 0.11), length(p - vec2(0.0, 0.93)) - 0.085);
	d = min(d, min(seg(p, vec2(-0.05, 0.38), vec2(-0.09, 0.0), 0.05), seg(p, vec2(0.05, 0.38), vec2(0.09, 0.0), 0.05)));
	float lift = mix(-0.3, 0.36, arms);
	return min(d, min(seg(p, vec2(-0.09, 0.74), vec2(-0.2, 0.74 + lift), 0.035), seg(p, vec2(0.09, 0.74), vec2(0.2, 0.74 + lift), 0.035)));
}

float horse(vec2 p, float gait) {
	float d = length((p - vec2(0.0, 0.62)) * vec2(0.55, 1.0)) - 0.2;
	d = min(d, seg(p, vec2(0.3, 0.7), vec2(0.5, 1.02), 0.085));
	d = min(d, seg(p, vec2(0.5, 1.02), vec2(0.68, 0.92), 0.055));
	for (float i = 0.0; i < 4.0; i++) {
		float x = i < 2.0 ? 0.27 : -0.27;
		d = min(d, seg(p, vec2(x, 0.5), vec2(x + 0.2 * sin(gait + i * 1.9), 0.02), 0.035));
	}
	return min(d, seg(p, vec2(-0.36, 0.68), vec2(-0.55, 0.42), 0.035));
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y) * size;
	p += blur * 0.012 * vec2(sin(p.y * 60.0 + TIME * 1.1), cos(p.x * 50.0 - TIME * 0.9));
	float soft = mix(0.03, 1.1, blur * blur);
	float dark = 0.0;
	float green = 0.0;
	float light = 0.0;
	for (int i = 0; i < 9; i++) {
		vec4 r = riders[i];
		if (abs(p.x - r.x) > r.z * 1.6) {
			continue;
		}
		vec2 q = (p - r.xy) / r.z;
		float facing = i == 0 ? 1.0 : sign(riders[0].x - r.x + 0.0001);
		vec2 h = vec2(q.x * facing, q.y);
		float jump = cheer * abs(sin(TIME * 5.0 + float(i) * 1.7)) * 0.12;
		float d;
		if (r.w > 0.5) {
			d = man(q - vec2(0.0, jump * (i == 0 ? 0.0 : 1.0)), i == 0 ? 0.0 : cheer);
			d = min(d, horse(h + vec2(0.95, 0.0), 0.4));
		} else {
			d = min(horse(h, TIME * 9.0 * (1.0 - cheer) + float(i)), man((q - vec2(0.0, 0.62)) * 1.25, cheer * 0.9));
		}
		dark = max(dark, smoothstep(soft, -soft * 0.4, d));
		if (i == 0) {
			green = smoothstep(0.05 + soft * 0.4, 0.0, abs(length((q - vec2(0.0, 1.03)) * vec2(1.0, 1.8)) - 0.11) - 0.02) * wreath;
		} else if (i % 3 == 1) { // Some carry torches.
			light += exp(-length(q - vec2(0.24, 1.5 + jump)) * mix(16.0, 4.5, blur)) * (0.8 + 0.2 * sin(TIME * 11.0 + float(i)));
		}
	}
	float edge = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
	vec3 color = mix(vec3(0.004, 0.005, 0.008), vec3(0.3, 0.42, 0.13), green);
	float dust = smoothstep(0.5, 0.0, abs(p.x - riders[0].x) - 0.25) * smoothstep(0.3, 0.04, p.y) * smoothstep(0.0, 0.12, p.y) * 0.8;
	color = mix(color, vec3(0.2, 0.15, 0.12), dust * (1.0 - dark));
	color += light * vec3(1.6, 0.75, 0.25);
	ALBEDO = color;
	ALPHA = clamp(max(max(dark * mix(1.0, 0.6, blur), green), dust) + light, 0.0, 1.0) * edge;
}
