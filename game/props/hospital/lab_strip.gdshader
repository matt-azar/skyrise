shader_type spatial;
render_mode cull_disabled;
// Cardiogram paper with a trace on it. UV.x is 0 at the pen and 1 at the far end.
// `samples` is a ring of pen heights. Anything under -8 is paper without ink.

uniform sampler2D samples : filter_nearest, repeat_enable;
uniform float count = 2048.0; // Samples in the ring.
uniform float head = 0.0; // The newest sample.
uniform float shown = 1900.0; // Samples along the whole strip.
uniform float long = 0.7; // Meters.
uniform float wide = 0.1;
uniform float ran = 0.0; // Meters of paper so far, for the grid.

float height_at(float i) {
	return texelFetch(samples, ivec2(int(mod(floor(i), count)), 0), 0).r;
}

float lines(float x, float pitch, float thick) {
	float d = abs(fract(x / pitch + 0.5) - 0.5) * pitch;
	float soft = fwidth(x);
	return smoothstep(thick + soft, thick * 0.4, d) * clamp(pitch / (soft * 3.0) - 0.4, 0.0, 1.0);
}

void fragment() {
	vec2 at = vec2(UV.x * long, (0.5 - UV.y) * wide); // Meters. Up the paper is up the page.
	vec3 c = vec3(0.93, 0.89, 0.78);
	float fine = max(lines(at.x - ran, 0.002, 0.00012), lines(at.y, 0.002, 0.00012));
	float coarse = max(lines(at.x - ran, 0.01, 0.0002), lines(at.y, 0.01, 0.0002));
	c = mix(c, vec3(0.80, 0.42, 0.36), fine * 0.28 + coarse * 0.42);
	float each = long / shown;
	float i = head - at.x / each;
	float soft = max(fwidth(at.y), fwidth(at.x));
	float reach = max(0.00055, soft * 0.75);
	float best = 1.0;
	for (int k = -4; k <= 4; k++) {
		float a = floor(i) + float(k);
		if (a + 1.0 > head) {
			continue;
		}
		float ya = height_at(a), yb = height_at(a + 1.0);
		if (ya < -8.0 || yb < -8.0) {
			continue;
		}
		vec2 from = vec2((head - a) * each, ya * wide), to = vec2((head - a - 1.0) * each, yb * wide);
		vec2 way = to - from;
		float t = clamp(dot(at - from, way) / dot(way, way), 0.0, 1.0);
		best = min(best, distance(at, from + way * t));
	}
	c = mix(c, vec3(0.06, 0.09, 0.30), smoothstep(reach + soft * 0.6, reach * 0.5, best) * (UV.x > 0.0 ? 1.0 : 0.0));
	ALBEDO = c * (FRONT_FACING ? 1.0 : 0.85);
	EMISSION = c * 0.1;
	ROUGHNESS = 0.85;
}
