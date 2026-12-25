shader_type spatial;
// Lethe and Eunoe: "All waters that on earth most limpid are would seem to have within themselves some
// mixture compared with that which nothing doth conceal, although it moves on with a brown, brown current."
render_mode unshaded, blend_mix, cull_disabled, world_vertex_coords, shadows_disabled, depth_draw_never;
#include "p86_day.gdshaderinc"
#include "purgatorio_sky.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec4 brown : source_color = vec4(0.13, 0.075, 0.032, 1.0);
uniform float silver_at = -10.0; // Where the light that wakes when someone drinks has come to, in meters.
uniform vec4 silver : source_color = vec4(0.8, 0.9, 1.0, 1.0);

varying vec3 at;
varying vec2 along; // Across from -1 to 1, and meters down the stream.

void vertex() {
	at = VERTEX;
	along = UV;
}

float lump(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(floor(i + vec2(1, 0) + 0.5), vec2(127.1, 311.7)), dot(floor(i + vec2(0, 1) + 0.5), vec2(127.1, 311.7)), dot(floor(i + vec2(1, 1) + 0.5), vec2(127.1, 311.7)))) * 43758.55);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

// Long smooth folds that bend round the stones, with small ones only near the eye.
float ripple(vec2 p, float fine) {
	p.x += 0.12 * sin(p.y * 0.9 + 1.0);
	return lump(vec2(p.x * 2.2, p.y * 0.55 - TIME * 0.35)) * 0.6 + lump(vec2(p.x * 4.2 + 3.0, p.y * 1.4 - TIME * 0.7)) * 0.28 + lump(vec2(p.x * 9.0, p.y * 3.6 - TIME * 1.3)) * 0.12 * fine;
}

void fragment() {
	float far = distance(CAMERA_POSITION_WORLD, at);
	float fine = exp(-far * 0.10);
	float step_ = 0.03 + far * 0.004;
	float h = ripple(along, fine);
	vec2 slope = vec2(ripple(along + vec2(step_, 0.0), fine) - h, ripple(along + vec2(0.0, step_), fine) - h) / step_;
	slope *= 0.075 / (1.0 + far * 0.07);
	vec3 n = normalize(vec3(-slope.y, 1.0, -slope.x));
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float mirrors = mix(0.05, 0.96, pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 2.6));
	vec3 r = reflect(-view, n);
	r.y = max(r.y, 0.02);
	vec4 ground = ground_at(at.xz);
	vec3 sky = sky_air(r);
	// Trees stand in the water upside down, and where they do it is as dark as they are.
	float leafy = smoothstep(0.22, 0.58, lump(r.xz / max(r.y, 0.10) * 0.55 + at.xz * 0.12)) * smoothstep(0.70, 0.15, r.y) * mix(1.0, 0.55, ground.b);
	sky = mix(sky, vec3(0.035, 0.05, 0.016) * (finale_sky.rgb + finale_key_b_color.rgb * 0.45), leafy * 0.85);
	vec3 sun = normalize(sun_way);
	float glint = max(dot(r, sun), 0.0);
	float glitter = (pow(abs(glint), 420.0) * 1.8 * fine + pow(abs(glint), 40.0) * 0.10) * sun_bright * ground.r;
	float shade = 1.0 - smoothstep(0.25, 0.8, ground.r * 0.65 + ground.b * 0.35);
	float middle_ = 1.0 - smoothstep(0.35, 1.0, abs(along.x));
	float body = mix(0.50, 0.78, shade) * middle_ + 0.10;
	vec3 deep = mix(vec3(0.012, 0.135, 0.125), brown.rgb, shade) * (finale_sky.rgb * 0.9 + finale_key_b_color.rgb * (0.10 + ground.r * 0.25));
	float woke = exp(-pow(abs((along.y - silver_at) / 2.2), 2.0)) + 0.35 * smoothstep(silver_at, silver_at - 3.0, along.y) * smoothstep(silver_at - 40.0, silver_at - 5.0, along.y);
	float edge = 1.0 - smoothstep(0.86, 1.0, abs(along.x) + (h - 0.5) * 0.1);
	float covers = clamp(1.0 - (1.0 - mirrors) * (1.0 - body), 0.0, 1.0);
	vec3 color = (sky * mirrors + deep * body * (1.0 - mirrors)) / max(covers, 0.02);
	vec3 lamp = sun_color * glitter + silver.rgb * woke * (0.25 + 2.0 * pow(abs(h), 3.0));
	float more = clamp(max(lamp.r, max(lamp.g, lamp.b)), 0.0, 1.0);
	ALPHA = max(covers, more) * edge;
	ALBEDO = color + lamp / max(more, 0.2) * more;
}
