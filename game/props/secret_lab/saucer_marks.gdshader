shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Grass that has lain down. INSTANCE_CUSTOM holds which figure it is, how far that has
// opened, how fresh it is, and one over its radius in meters.

varying vec4 state;
varying vec2 at;
varying vec3 world;

float ring(float r, float middle, float half_width) {
	return half_width - abs(r - middle);
}

// Above 0 inside the figure, in shares of its radius.
float figure(int kind, vec2 p) {
	float r = length(p);
	float a = atan(p.y, p.x);
	if (kind == 0) {
		return 1.0 - r;
	}
	float d = 0.13 - r;
	if (kind == 1) { // Rings
		d = max(d, max(ring(r, 0.42, 0.07), ring(r, 0.86, 0.11)));
	} else if (kind == 2) { // A sun with twelve planets
		d = max(0.42 - r, ring(r, 0.62, 0.03));
		float s = PI / 6.0;
		float b = mod(a + s * 0.5, s) - s * 0.5;
		d = max(d, 0.09 - length(vec2(cos(b), sin(b)) * r - vec2(0.86, 0.0)));
	} else if (kind == 3) { // Three arms
		float f = abs(fract(a / TAU * 3.0 + r * 1.25) - 0.5) * 2.0;
		d = max(d, min((f - 0.52) * r * 0.9, min(0.93 - r, r - 0.16)));
		d = max(d, ring(r, 0.97, 0.03));
	} else if (kind == 4) { // Six leaves
		for (int i = 0; i < 6; i++) {
			float t = float(i) * PI / 3.0;
			vec2 c = vec2(cos(t), sin(t)) * 0.5;
			d = max(d, 0.035 - abs(length(p - c) - 0.46));
		}
		d = max(d, ring(r, 0.97, 0.03));
	} else if (kind == 5) { // A chain of circles that shrink
		d = max(0.3 - length(p - vec2(-0.6, 0.0)), 0.22 - length(p - vec2(0.0, 0.0)));
		d = max(d, max(0.15 - length(p - vec2(0.44, 0.0)), 0.09 - length(p - vec2(0.75, 0.0))));
		d = max(d, min(0.028 - abs(p.y), 0.75 - abs(p.x)));
		d = max(d, 0.025 - abs(length(p - vec2(-0.6, 0.0)) - 0.37));
		d = max(d, 0.05 - length(p - vec2(0.95, 0.0)));
	} else { // A web of beads
		for (int i = 1; i < 5; i++) {
			float rr = 0.22 * float(i) + 0.02;
			float n = 6.0 * float(i);
			float s = TAU / n;
			float b = mod(a + s * 0.5 * float(i % 2), s) - s * 0.5;
			d = max(d, 0.075 - length(vec2(cos(b), sin(b)) * r - vec2(rr, 0.0)));
		}
	}
	return d;
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	state = INSTANCE_CUSTOM;
	at = VERTEX.xz;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float d = figure(int(state.x + 0.5), at);
	float ragged = (noise(world.xz * 1.7) - 0.5) * 0.5 * state.w;
	float front = state.y * 1.15 - length(at);
	if (d + ragged < 0.0 || front < 0.0) {
		discard;
	}
	// The same in every press, so that where two overlap nothing shows.
	float lay = noise(world.xz * vec2(0.9, 0.35)) * 0.6 + noise(world.xz * 3.1) * 0.4;
	ALBEDO = mix(vec3(0.28, 0.27, 0.10), vec3(0.42, 0.40, 0.17), lay);
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	EMISSION = vec3(0.55, 0.42, 1.0) * (state.z * (0.10 + 0.5 * exp(-max(d, 0.0) / 0.02) + 1.2 * exp(-front / 0.05)) + 0.012);
}
