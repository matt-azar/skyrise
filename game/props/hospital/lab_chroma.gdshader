shader_type spatial;
render_mode cull_disabled;
// A strip of paper that drinks, and sorts an ink into what it was made of.
// UV.y is 1 at the wet foot.

uniform float climb = 0.0; // 0 dry, 1 done.
uniform vec4 colors[4] : source_color;
uniform float heights[4];
uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1.0, 0.0) + 0.5)), f.x), mix(hash(floor(i + vec2(0.0, 1.0) + 0.5)), hash(floor(i + vec2(1.0) + 0.5)), f.x), f.y);
}

void fragment() {
	float x = UV.x * 2.0 - 1.0, y = 1.0 - UV.y;
	vec3 c = vec3(0.95, 0.93, 0.87) * (0.96 + 0.06 * noise(UV * vec2(40.0, 160.0)));
	float front = 0.08 + 0.84 * climb + 0.025 * (noise(vec2(x * 3.0 + seed, 2.0)) - 0.5) * climb;
	float wet = smoothstep(front + 0.012, front - 0.01, y) * step(0.001, climb);
	c *= 1.0 - 0.13 * wet;
	c *= 1.0 - 0.1 * smoothstep(0.02, 0.0, abs(y - front)) * step(0.001, climb);
	float start = 0.14;
	float moved = smoothstep(0.08, 1.0, climb);
	for (int i = 0; i < 4; i++) {
		float at = start + (heights[i] - start) * moved;
		float tall = mix(0.018, 0.038 + 0.03 * heights[i], moved);
		float sag = 0.035 * x * x * moved + 0.02 * (noise(vec2(x * 4.0 + seed + float(i) * 5.0, 1.0)) - 0.5) * moved;
		float d = (y - at + sag) / tall;
		float shape = d > 0.0 ? smoothstep(1.0, 0.1, d) : smoothstep(-2.6 * moved - 0.7, 0.0, d); // A tail behind it.
		float wide = smoothstep(mix(0.36, 0.86, moved), mix(0.2, 0.62, moved), abs(x));
		c = mix(c, c * colors[i].rgb * 1.05, clamp(shape * wide, 0.0, 1.0) * colors[i].a);
	}
	c = mix(c, vec3(0.45, 0.43, 0.4), smoothstep(0.003, 0.0015, abs(y - start + 0.035)) * 0.6);
	ALBEDO = c;
	EMISSION = c * 0.1;
	ROUGHNESS = mix(0.9, 0.35, wet * (1.0 - smoothstep(0.95, 1.0, climb)));
}
