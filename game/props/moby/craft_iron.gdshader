shader_type spatial;
// Iron on the anvil. A bundle of rods lies along X: it can be twisted, welded into one
// bar and drawn out, and it glows with its heat.
uniform float heat : hint_range(0.0, 1.0) = 0.0;
uniform float twist = 0.0; // Whole turns from end to end.
uniform float weld : hint_range(0.0, 1.0) = 0.0;
uniform float stretch = 1.0;
uniform float half_long = 0.25;
uniform float thick = 0.017; // The welded bar's radius.
varying vec3 at;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 0) + 0.5)), hash(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y),
			mix(mix(hash(floor(i + vec3(0, 0, 1) + 0.5)), hash(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 1) + 0.5)), hash(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y), f.z);
}

void vertex() {
	float turn = twist * TAU * VERTEX.x / (2.0 * half_long);
	mat2 wind = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	VERTEX.yz = wind * VERTEX.yz;
	NORMAL.yz = wind * NORMAL.yz;
	float far = length(VERTEX.yz);
	vec2 way = far > 0.0001 ? VERTEX.yz / far : vec2(1.0, 0.0);
	float dents = 1.0 + 0.05 * sin(VERTEX.x * 90.0) * (1.0 - weld * 0.6);
	VERTEX.yz = mix(VERTEX.yz, way * min(thick, far + thick * weld) * dents, weld);
	NORMAL = normalize(mix(NORMAL, vec3(0.0, way), weld * 0.8));
	VERTEX.yz /= sqrt(stretch);
	VERTEX.x *= stretch;
	at = VERTEX;
}

void fragment() {
	float scale = noise(at * 120.0) * 0.6 + noise(at * 320.0) * 0.4;
	float end = 1.0 - smoothstep(half_long * stretch * 0.75, half_long * stretch * 1.02, abs(at.x)) * 0.35;
	float hot = heat * end * (0.88 + 0.12 * scale);
	ALBEDO = mix(vec3(0.075, 0.072, 0.07), vec3(0.17, 0.15, 0.14), scale) * (1.0 - hot * 0.7);
	METALLIC = 0.55 * (1.0 - hot);
	ROUGHNESS = 0.55 + 0.3 * scale;
	vec3 glow = mix(vec3(0.35, 0.012, 0.0), vec3(1.0, 0.16, 0.008), smoothstep(0.15, 0.5, hot));
	glow = mix(glow, vec3(1.0, 0.55, 0.12), smoothstep(0.5, 0.8, hot));
	glow = mix(glow, vec3(1.0, 0.86, 0.55), smoothstep(0.8, 1.0, hot));
	EMISSION = glow * smoothstep(0.08, 0.4, hot) * (0.6 + 1.7 * hot) * mix(0.75, 1.0, scale);
}
