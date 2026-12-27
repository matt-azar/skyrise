shader_type spatial;
render_mode depth_prepass_alpha, cull_back, diffuse_burley, specular_schlick_ggx;
// The foam of the model volcano, and the stain it leaves. Where it runs, how thick and
// when is in the points of the mesh, which tools/school/eruption.gd works out.
// CUSTOM0: thickness, arrival, how much it is crater, how much it is tray.

/// Seconds since the foam started to rise.
uniform float age = 100.0;
/// From 0, clean, to 1: how much an earlier eruption has stained the paint.
uniform float stain : hint_range(0.0, 1.0) = 0.0;

const float RUNS = 4.4; // Seconds until the last of it reaches the tray.
const float FEEDS = 4.6; // Seconds that the crater goes on foaming.

varying vec3 at;
varying vec3 face;
varying float deep; // How thick the foam is now, against its thickest.
varying float full; // How thick it gets.
varying float tray;
varying float reached; // Seconds since the foam came here.

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p + 0.0001);
	vec3 f = clamp(p - i, 0.0, 1.0);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(floor(i + vec3(0, 0, 0) + 0.5)), hash(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 0) + 0.5)), hash(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y),
		mix(mix(hash(floor(i + vec3(0, 0, 1) + 0.5)), hash(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 1) + 0.5)), hash(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y), f.z);
}

// Bubbles packed in space. xyz is the way out of the nearest one's middle, and w how
// far inside its skin this is, from 0 at the rim to 1.
vec4 bubbles(vec3 p, float clock) {
	vec3 cell = floor(p - 0.5);
	vec4 best = vec4(0.0, 0.0, 0.0, 0.0);
	for (int k = 0; k < 8; k++) {
		vec3 c = floor(cell + vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1)) + 0.5);
		float a = hash(c);
		float b = hash(floor(c + vec3(17.0, 5.0, 9.0) + 0.5));
		vec3 middle = c + 0.5 + (vec3(a, b, fract(a * 7.0 + b * 5.0)) - 0.5) * 0.6;
		float life = fract(a * 13.0 + clock * (0.35 + b * 0.5)); // It swells and bursts.
		float wide = 0.34 + 0.42 * b * sqrt(life);
		vec3 out_ = p - middle;
		float inside = 1.0 - dot(out_, out_) / (wide * wide);
		if (inside > best.w) {
			best = vec4(out_ / wide, inside);
		}
	}
	return best;
}

void vertex() {
	at = VERTEX;
	face = CUSTOM1.xyz;
	full = CUSTOM0.x;
	tray = CUSTOM0.w;
	float crater = CUSTOM0.z;
	reached = age - CUSTOM0.y * RUNS - 0.25 * (1.0 - crater);
	float rise = smoothstep(0.0, mix(0.55, 1.1, max(tray, crater)), reached);
	// The front of a stream stands up before it, and lumps ride down behind.
	float front = 0.45 * exp(-pow((reached - 0.35) / 0.3, 2.0)) * (1.0 - crater);
	float lumps = noise(vec3(at.x * 62.0, at.y * 62.0 + min(age, 7.0) * 5.0 * (1.0 - tray), at.z * 62.0)) - 0.5;
	float fall = smoothstep(0.0, mix(4.2, 5.8, tray), age - FEEDS - CUSTOM0.y * 1.6);
	deep = rise * (1.0 + front + lumps * 0.75) * mix(1.0, 0.07, fall);
	vec3 out_ = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), crater * 0.8) + vec3(0.0, 0.0001, 0.0));
	vec3 moved = VERTEX + out_ * (deep * full - 0.0004) + NORMAL * 0.0009;
	// A head of foam that heaves over the rim and sinks back in.
	float r = length(at.xz) / 0.06;
	float heave = noise(vec3(at.x * 38.0, age * 1.7, at.z * 38.0)) - 0.4;
	float head = 0.334 + 0.036 * sqrt(max(1.0 - r * r, 0.0)) + heave * 0.017;
	float risen = crater * rise * (1.0 - smoothstep(0.0, 0.8, fall));
	moved = mix(moved, vec3(at.x * 1.06, max(head, moved.y - 0.012), at.z * 1.06), risen);
	at = mix(at, moved, crater); // So that its bubbles aren't stretched.
	VERTEX = moved;
	NORMAL = mix(NORMAL, vec3(at.x * 9.0, 0.6, at.z * 9.0), risen);
	NORMAL = normalize(mix(NORMAL, CUSTOM1.xyz, clamp(deep, 0.0, 1.0) * (1.0 - crater)) + vec3(0.0, 0.0001, 0.0));
	face = NORMAL;
}

void fragment() {
	float thick = deep * full * 1000.0; // Millimeters.
	float ragged = noise(at * 230.0) + 0.5 * noise(at * 520.0);
	float going = smoothstep(FEEDS + 3.2, FEEDS + 8.2, age); // The last film breaks into patches.
	float foam = smoothstep(0.9, 1.7, thick * (1.0 + 3.5 * step(FEEDS, age)) + ragged * 0.7 - 0.5 - going * 9.0);
	// What is left on the paint: a tide line, and drips inside it.
	float been = smoothstep(0.8, 3.2, full * 1000.0 + ragged * 1.6 - 1.2) * max(stain, smoothstep(0.1, 0.6, reached));
	float line = been * (1.0 - smoothstep(0.55, 1.0, been)) * 4.0;
	float dry = max(smoothstep(FEEDS + 6.0, FEEDS + 26.0, age), 0.0);

	float flow = min(age, 7.5) * (1.0 - tray);
	vec4 big = bubbles(vec3(at.x, at.y + flow * 0.034, at.z) * 105.0, age * 1.1);
	vec4 small = bubbles(vec3(at.x, at.y + flow * 0.034, at.z) * 290.0, age * 1.7);
	float pick = smoothstep(0.35, 0.75, noise(at * 70.0 + vec3(0.0, flow * 2.4, 0.0)) + 0.18);
	float skin = max(big.w * pick, small.w * 0.55);
	vec3 bump = big.xyz * big.w * pick * 1.5 + small.xyz * small.w * 0.6;
	float near = clamp(1.6 - length(VERTEX) * 0.45, 0.0, 1.0); // Too fine to see from across the room.
	vec3 n = normalize(face + clamp(bump * near, vec3(-0.75), vec3(0.75)));

	// Dyed foam is pale where it is full of air, and deep where the liquid shows between.
	float air = clamp(0.25 + 0.6 * sqrt(clamp(skin, 0.0, 1.0)) + 0.15 * ragged, 0.0, 1.0) * smoothstep(0.6, 4.5, thick);
	vec3 wet = mix(vec3(0.5, 0.03, 0.004), vec3(0.86, 0.10, 0.012), smoothstep(0.0, 0.55, air));
	wet = mix(wet, vec3(1.0, 0.36, 0.075), smoothstep(0.55, 1.0, air));
	vec3 mark = mix(vec3(0.36, 0.045, 0.012), vec3(0.47, 0.12, 0.035), dry) * mix(1.0, 0.62, clamp(line, 0.0, 1.0));

	ALBEDO = mix(mark, wet, foam);
	ALPHA = clamp(max(foam, been * mix(0.6, 0.3, dry) + line * 0.12), 0.0, 1.0);
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(mix(face, n, foam), 0.0)).xyz);
	ROUGHNESS = mix(mix(0.16, 0.75, dry), mix(0.12, 0.3, air), foam);
	SPECULAR = mix(0.4, 0.6, foam);
	EMISSION = wet * foam * 0.05; // Light that comes through it.
	AO = mix(1.0, 0.45 + 0.55 * smoothstep(0.0, 0.35, skin), foam * near);
	AO_LIGHT_AFFECT = 0.5;
}
