shader_type spatial;
render_mode unshaded, cull_disabled;
// The lapis vault: gold stars in rows, smaller toward the top, thin circles, and light that climbs it.
#include "d90_light.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

varying vec3 at;
varying vec3 facing;
varying vec2 on;

const vec3 METAL = vec3(1.0, 0.42, 0.062);

float grain(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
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
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	on = UV; // Round the hall, and meters up from its foot.
}

void fragment() {
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 n = normalize(facing);
	n = dot(n, view) < 0.0 ? -n : n;
	float r = length(at.xz - home.xz);
	vec2 flat_ = vec2(on.x * 240.0, on.y);
	float soft = cloud(flat_ * 0.35) * 0.5 + cloud(flat_ * 1.3) * 0.3 + (finale_detail > 0.25 ? cloud(flat_ * 5.0) : 0.5) * 0.2;
	vec3 color = mix(vec3(0.012, 0.035, 0.22), vec3(0.04, 0.13, 0.54), smoothstep(0.25, 0.75, soft));
	// Each row has as many stars, so that they shrink as the ribs draw together.
	float row = on.y / 1.45;
	float count = r > 27.0 ? 144.0 : r > 14.0 ? 96.0 : 48.0;
	float s = on.x * count + mod(floor(row), 2.0) * 0.5;
	vec2 c = vec2((fract(s) - 0.5) * TAU * r / count, (fract(row) - 0.5) * 1.45);
	float each = grain(vec2(floor(s), floor(row)));
	float e = length(fwidth(at)) * 0.7;
	float ray = abs(fract(atan(c.x, c.y) / TAU * 8.0 + 0.5) - 0.5) * 2.0;
	float size = mix(0.26, 0.46, each) * clamp(r / 26.0, 0.5, 1.0);
	float d = length(c) - size * mix(0.3, 1.0, pow(abs(1.0 - ray), 1.6));
	float gold = 1.0 - smoothstep(-e * 0.7, e * 0.7, d);
	float spark = length(fract(vec2(on.x * count * 3.0, row * 3.0)) - 0.5);
	gold = max(gold, (1.0 - smoothstep(0.05, 0.05 + e * 3.0, spark)) * 0.6 * clamp(1.5 - e * 8.0, 0.0, 1.0));
	color = mix(color, METAL, gold);
	float crest;
	float day = d90_day(at, crest);
	vec3 sent = finale_detail > 0.25 ? d90_shade(at, n, view, color, gold, 0.6, 1.0) : d90_far(at, n, color, gold);
	// The blue itself holds light, most toward the crown.
	float up = smoothstep(18.0, 50.0, at.y - home.y);
	sent += color * mix(vec3(0.16, 0.17, 0.24), vec3(0.8, 0.85, 1.0) * mix(0.55, 1.15, up), day) * (1.0 - gold * 0.6);
	sent += METAL * gold * (0.05 + 0.25 * sin(TIME * (0.4 + each) + each * 40.0) * day + 0.4 * day);
	ALBEDO = sent;
}
