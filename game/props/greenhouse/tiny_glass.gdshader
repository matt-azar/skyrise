shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_schlick_ggx;
// The panes of the glass case. Damp air clouds them from inside, drops gather,
// and in the rain they run. UV is in meters.

uniform float dew = 0.0;
uniform float rain = 0.0;
uniform float frost = 0.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1.0, 0.0) + 0.5)), f.x), mix(hash(floor(i + vec2(0.0, 1.0) + 0.5)), hash(floor(i + vec2(1.0, 1.0) + 0.5)), f.x), f.y);
}

// Drops sitting still: slope across a bead in xy, and its cover in z.
vec3 beads(vec2 p, float size, float amount) {
	vec2 cell = floor(p / size);
	vec2 s = fract(p / size) - 0.5;
	float own = hash(cell);
	s -= (vec2(hash(cell + 7.0), hash(cell + 19.0)) - 0.5) * 0.45;
	float radius = 0.26 * smoothstep(1.0 - amount, 1.25 - amount, own);
	float far = length(s);
	float on = smoothstep(radius, radius * 0.8, far) * step(0.01, radius);
	return vec3(s / max(radius, 0.01), on);
}

// Drops running down, each with a clear track above it.
vec4 runs(vec2 p, float wide, float amount) {
	float column = floor(p.x / wide);
	float own = hash(vec2(column, 3.0));
	float sway = 0.28 * sin(p.y * 60.0 + own * 30.0) * noise(vec2(p.y * 25.0, column));
	float x = fract(p.x / wide) - 0.5 + sway;
	float tall = 0.16 + 0.12 * own;
	float speed = 0.05 + 0.11 * own;
	float y = fract((p.y + TIME * speed) / tall + own);
	float on = step(1.0 - amount * 0.8, hash(vec2(column, floor((p.y + TIME * speed) / tall + own) + 5.0)));
	vec2 s = vec2(x * wide, (y - 0.12) * tall) / 0.0042;
	float head = smoothstep(1.0, 0.75, length(s * vec2(1.0, 0.75))) * on;
	float track = smoothstep(0.13, 0.05, abs(x)) * step(0.12, y) * smoothstep(1.0, 0.3, y) * on;
	return vec4(s, head, track);
}

void fragment() {
	vec2 p = UV;
	float detail = 1.0 - smoothstep(0.0012, 0.004, max(length(dFdx(p)), length(dFdy(p))));
	float film = dew * (0.45 + 0.5 * noise(p * 26.0)) * (0.8 + 0.3 * noise(p * 700.0));
	vec3 small = beads(p, 0.0045, dew * 0.75);
	vec3 large = beads(p + 0.31, 0.013, max(dew * 0.6, rain * 0.75));
	vec4 run_a = runs(p, 0.019, rain);
	vec4 run_b = runs(p * vec2(-1.0, 1.0) + 0.4, 0.031, max(rain * 0.8, dew * 0.22));
	float drop = max(max(small.z * 0.7, large.z), max(run_a.z, run_b.z)) * detail;
	vec2 slope = small.xy * small.z * 0.6;
	slope = mix(slope, large.xy, large.z);
	slope = mix(slope, run_a.xy, run_a.z);
	slope = mix(slope, run_b.xy, run_b.z);
	film *= 1.0 - max(max(run_a.w, run_b.w), max(large.z, run_a.z)) * 0.85;
	// Frost ferns creep in from the edges.
	float fern = noise(p * 38.0 + 6.0 * noise(p * 17.0)) * 0.6 + noise(p * 170.0) * 0.4;
	float ice = smoothstep(1.02 - frost * 0.34, 1.42 - frost * 0.34, fern + COLOR.r * 0.75) * smoothstep(0.0, 0.2, frost);
	float facing = abs(dot(NORMAL, VIEW));
	float shine = 0.05 + 0.22 * pow(1.0 - facing, 4.0);
	ALBEDO = mix(vec3(0.72, 0.8, 0.78), vec3(0.9, 0.95, 1.0), max(ice, drop));
	// A bead shows the world upside down: light below and dark above.
	float lens = clamp(0.35 - slope.y * 0.65, 0.0, 1.0);
	ALBEDO = mix(ALBEDO, vec3(0.25, 0.33, 0.33) + 0.8 * lens, drop);
	EMISSION = vec3(0.75, 0.85, 0.9) * drop * pow(clamp(1.0 - length(slope - vec2(-0.35, 0.4)) * 1.8, 0.0, 1.0), 2.0) * 0.16;
	ALPHA = clamp(shine + film * 0.32 + drop * (0.16 + 0.35 * abs(lens - 0.35)) + ice * 0.55, 0.0, 0.92);
	ROUGHNESS = mix(0.06, 0.6, clamp(film + ice, 0.0, 1.0));
	SPECULAR = 0.5;
	METALLIC = 0.0;
}
