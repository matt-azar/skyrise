shader_type spatial;
render_mode unshaded, shadows_disabled;
// Black-green water under an open port, by lantern light. Sharks pass beneath the surface.
// What else may lie there is `white`.
uniform float clock = 0.0;
uniform float stir : hint_range(0.0, 1.0) = 0.3; // How lively the sharks are.
uniform float lantern : hint_range(0.0, 1.0) = 0.25;
uniform float white : hint_range(0.0, 1.0) = 0.0;
varying vec2 at;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

float height(vec2 p) {
	return noise(p * 3.5 + vec2(TIME * 0.35, TIME * 0.2)) * 0.6 + noise(p * 9.0 - vec2(TIME * 0.6, -TIME * 0.25)) * 0.28 + noise(p * 24.0 + TIME * 0.9) * 0.12 * (0.6 + stir);
}

// Where a shark of its own number is, how it heads, and how much of a point it covers.
float shark(vec2 p, float own) {
	float lane = mod(own, 3.0) * 0.26 - 0.26;
	float way = mod(own, 2.0) < 0.5 ? 1.0 : -1.0;
	float along = mod(clock * (0.26 + 0.07 * own) + own * 1.37, 3.8) - 1.9;
	vec2 q = p - vec2(along * way, lane + 0.07 * sin(clock * 0.7 + own * 2.0));
	q.x *= way; // Now it swims toward +x
	q.y += 0.045 * sin(q.x * 5.0 + clock * 4.0) * smoothstep(0.15, -0.55, q.x); // The tail sways
	float body = mix(0.0, 0.092, smoothstep(0.52, 0.2, q.x)) * smoothstep(-0.62, 0.1, q.x);
	float shape = smoothstep(0.02, -0.015, abs(q.y) - max(body, 0.006)) * step(-0.62, q.x) * step(q.x, 0.52);
	vec2 f = vec2(q.x - 0.12, abs(q.y)); // Side fins, swept back
	shape = max(shape, smoothstep(0.02, -0.01, abs(f.x + f.y * 0.75) - 0.075 + f.y * 0.24) * step(f.y, 0.27));
	vec2 t = vec2(q.x + 0.58, abs(q.y));
	return max(shape, smoothstep(0.02, -0.01, abs(t.x + t.y * 0.9) - 0.035) * step(t.y, 0.14));
}

void vertex() { at = VERTEX.xz; }

void fragment() {
	float step = 0.012;
	float here = height(at);
	vec2 slope = vec2(height(at + vec2(step, 0.0)) - here, height(at + vec2(0.0, step)) - here) / step;
	vec2 under = at + slope * 0.025;
	float cover = 0.0;
	float pale = 0.0;
	for (int i = 0; i < 5; i++) {
		float one = shark(under, float(i));
		cover = max(cover, one * (0.55 + 0.1 * float(i)));
	}
	float glow = exp(-dot(at - vec2(-0.35, 0.1), at - vec2(-0.35, 0.1)) * 2.2) * lantern;
	vec3 deep = mix(vec3(0.004, 0.013, 0.014), vec3(0.03, 0.085, 0.07), glow * 1.6 + 0.12 * here);
	vec3 skin = mix(vec3(0.012, 0.022, 0.024), vec3(0.1, 0.125, 0.115), glow * 1.8 + 0.1);
	vec3 color = mix(deep, skin, cover * (1.0 - white));
	// Broad, still and wrinkled, wider than the port
	float broad = smoothstep(0.42, 0.18, abs(under.y + 0.05 + 0.16 * under.x * under.x + 0.03 * sin(TIME * 0.12)));
	float wrinkles = 0.8 + 0.2 * noise(vec2(under.x * 4.0 + under.y * 6.0, under.y * 26.0 + under.x * 3.0));
	color = mix(color, vec3(0.29, 0.31, 0.27) * wrinkles * (0.55 + 0.45 * lantern), broad * white * 0.85);
	// The lantern on the ripples, and foam where tails slap
	vec3 normal = normalize(vec3(-slope.x, 5.5, -slope.y));
	float glint = pow(max(1.0 - length((normal.xz * 5.5 + (at - vec2(-0.2, -0.05)) * vec2(1.5, 1.0)) * vec2(1.6, 0.9)), 0.0), 7.0);
	color += vec3(1.0, 0.6, 0.27) * glint * (0.1 + lantern * 1.1);
	float foam = smoothstep(0.62, 0.8, noise(at * 11.0 + vec2(clock * 0.8, 0.0)) * noise(at * 4.0 - clock * 0.5) * 1.7) * stir * stir;
	ALBEDO = mix(color, vec3(0.32, 0.33, 0.28) * (0.3 + glow), foam * 0.6);
}
