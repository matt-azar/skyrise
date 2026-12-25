shader_type spatial;
// Tongues of fire that stand by themselves. Each has its own beat, and leans as it goes along.
// Their data: a number of its own, how far it is split in two, how it leans, and how bright it is.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec3 core : source_color = vec3(1.0, 0.86, 0.55);
uniform vec3 body : source_color = vec3(1.0, 0.42, 0.10);
uniform float strength = 1.0;
uniform float speaks = 0.0; // The tip moves "as if it were the tongue that spake".
uniform bool many = true;

varying flat vec4 mine;
varying float far;

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.55);
}

float cloud(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(i), grain(floor(i + vec2(1, 0) + 0.5)), f.x), mix(grain(floor(i + vec2(0, 1) + 0.5)), grain(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	mine = many ? INSTANCE_CUSTOM : vec4(0.3, 1.0, 0.0, 1.0);
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec3 to = INV_VIEW_MATRIX[3].xyz - foot;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to) + vec3(1e-12));
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	// Seen from above it leans back, so that it is never a thin line.
	vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), -INV_VIEW_MATRIX[2].xyz * vec3(1.0, 0.0, 1.0) + vec3(0.0, 0.6, 0.0), clamp(normalize(to).y, 0.0, 1.0) * 0.7));
	far = length(to);
	vec3 world = foot + side * VERTEX.x * size.x + up * (VERTEX.y * size.y);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

float tongue(vec2 p, float seed, float t) {
	float sway = (cloud(vec2(p.y * 1.4 - t * 1.1, seed)) - 0.5) * 0.7 * p.y + sin(t * 7.0 + p.y * 6.0) * 0.10 * speaks * p.y * p.y;
	float x = p.x + sway;
	float wide = 0.36 * pow(abs(max(p.y, 0.0) + 0.02), 0.35) * pow(max(1.0 - p.y, 0.0), 0.85) * 1.5;
	float lick = (cloud(vec2(x * 5.0 + seed, p.y * 3.2 - t * 2.4)) - 0.5) * 0.24 * p.y;
	return (wide - abs(x) + lick) / 0.2;
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float seed = mine.x * 40.0;
	float t = TIME * (0.8 + 0.4 * mine.x) + seed;
	float d = tongue(p + vec2(mine.z * p.y * p.y, 0.0), seed, t);
	if (mine.y > 0.01) { // Cleft at the top, one horn greater than the other.
		float open = smoothstep(0.35, 1.0, p.y) * 0.34;
		float left = tongue(vec2(p.x + open, p.y), seed, t);
		float right = tongue(vec2(p.x - open * 1.1, p.y * 1.22), seed + 3.0, t * 1.1);
		d = mix(d, max(left, right), mine.y);
	}
	float shape = smoothstep(0.0, 1.0, d);
	float hot = smoothstep(0.45, 1.7, d + 0.25 * (1.0 - p.y));
	float foot = smoothstep(0.0, 0.10, p.y);
	vec3 fire = mix(body * 0.9, core * 1.5, hot) * shape * mix(0.45, 1.0, foot);
	// A glow round it.
	float halo = exp(-dot(p - vec2(0.0, 0.42), (p - vec2(0.0, 0.42)) * vec2(3.0, 5.0))) * 0.10;
	float edge = smoothstep(1.0, 0.7, abs(p.x)) * smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.93, UV.y);
	ALBEDO = (fire + body * halo * edge) * strength * mine.w * mix(1.0, 0.55, smoothstep(20.0, 160.0, far));
}
