shader_type spatial;
render_mode depth_draw_never;
// One hollow of the typing plate from above: a drop of serum, a drop of blood, and
// what they do to each other. UV runs over a square a little wider than the hollow.

uniform vec4 serum : source_color = vec4(0.5, 0.65, 0.95, 1.0);
uniform float wet = 0.0; // The serum, 0 to 1.
uniform float blood = 0.0;
uniform float stirred = 0.0;
uniform float clump = 0.0; // 0 stays smooth, 1 gathers in grains.
uniform vec2 slosh = vec2(0.0);
uniform float seed = 1.0;
uniform float turned = 0.0; // How far the plate has been rocked in all.
uniform int number = -1; // Ivy's counts instead. 0 to 9.
uniform float gathered = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1.0, 0.0) + 0.5)), f.x), mix(hash(floor(i + vec2(0.0, 1.0) + 0.5)), hash(floor(i + vec2(1.0) + 0.5)), f.x), f.y);
}

float fbm(vec2 p) {
	return 0.55 * noise(p) + 0.3 * noise(p * 2.1 + 5.0) + 0.15 * noise(p * 4.3 + 11.0);
}

// Digits as five rows of three dots, the top row in the highest bits.
int dots_of(int which) {
	int all[10] = {31599, 11415, 29671, 29647, 23497, 31183, 31215, 29257, 31727, 31695};
	return all[which];
}

float digit(vec2 p) {
	float best = 9.0;
	int bits = dots_of(clamp(number, 0, 9));
	for (int row = 0; row < 5; row++) {
		for (int column = 0; column < 3; column++) {
			if (((bits >> (14 - row * 3 - column)) & 1) == 1) {
				vec2 at = vec2(float(column) - 1.0, float(row) - 2.0) * 0.19;
				best = min(best, length(p - at - 0.012 * vec2(sin(TIME + float(row * 3 + column)), cos(TIME * 1.3 + float(column)))));
			}
		}
	}
	return best;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.4 - slosh * 0.14;
	float r = length(p), a = atan(p.y, p.x);
	float wobble = 0.03 * sin(a * 3.0 + seed * 5.0) + 0.02 * sin(a * 5.0 - seed * 9.0);
	float pool = max(sqrt(wet) * 0.72, blood * 0.4) + 0.14 * stirred + wobble;
	float inside = smoothstep(pool, pool - 0.03, r);
	// The blood starts as one drop in the middle and is drawn out in curls.
	float swirl = turned * 1.6 * (1.0 - 0.6 * r);
	mat2 way = mat2(vec2(cos(swirl), sin(swirl)), vec2(-sin(swirl), cos(swirl)));
	vec2 q = way * p;
	float curls = fbm(q * vec2(2.2, 4.4) + seed * 7.0);
	float drop = smoothstep(0.36 * blood + 0.01, 0.3 * blood, r + (curls - 0.5) * stirred * 0.9) * step(0.01, blood);
	float dense = mix(drop, 0.62 + 0.3 * (curls - 0.5) * (1.0 - stirred), smoothstep(0.1, 0.85, stirred) * blood);
	// Fine cells, so smooth blood is never flat.
	dense *= 0.93 + 0.14 * hash(floor(q * 90.0) / 90.0 + seed);
	float grains = smoothstep(0.47, 0.6, fbm(q * 7.5 + seed * 3.0)) + 0.8 * smoothstep(0.62, 0.72, noise(q * 21.0 + seed));
	float grained = clamp(grains, 0.0, 1.0) * (0.8 + 0.5 * noise(q * 30.0));
	dense = mix(dense, grained * blood, clump * smoothstep(0.98, 0.8, r / max(pool, 0.01)));
	if (number >= 0) {
		float d = digit(p * 0.98);
		dense = mix(dense, smoothstep(0.1, 0.06, d) + 0.05, gathered);
	}
	vec3 thin = mix(vec3(0.94, 0.92, 0.86), serum.rgb, 0.75 * wet * (1.0 - 0.5 * stirred * blood));
	vec3 c = mix(thin, vec3(0.55, 0.035, 0.03), clamp(dense, 0.0, 1.0));
	c = mix(c, vec3(0.26, 0.012, 0.018), clamp(dense - 0.75, 0.0, 1.0) * 1.3);
	c *= 1.0 - 0.3 * smoothstep(pool - 0.09, pool, r); // It stands a little deeper at the edge.
	vec2 lit = p - vec2(-0.3, -0.34) + slosh * 0.1;
	c += 0.5 * smoothstep(0.09, 0.03, length(lit * vec2(1.0, 1.7))) * inside;
	ALBEDO = c;
	EMISSION = c * 0.12;
	ROUGHNESS = 0.12;
	ALPHA = inside * smoothstep(0.0, 0.1, wet + blood);
}
