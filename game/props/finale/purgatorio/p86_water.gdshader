shader_type spatial;
// Lethe and Eunoe: "All waters that on earth most limpid are would seem to have within themselves some
// mixture compared with that which nothing doth conceal, although it moves on with a brown, brown current."
render_mode unshaded, blend_mix, cull_disabled, world_vertex_coords, shadows_disabled, depth_draw_never;
#include "p86_day.gdshaderinc"

uniform vec4 brown : source_color = vec4(0.17, 0.10, 0.045, 1.0);
uniform float silver_at = -10.0; // Where the light that wakes when someone drinks has come to, in meters.
uniform vec4 silver : source_color = vec4(0.8, 0.9, 1.0, 1.0);

varying vec3 at;
varying vec2 along; // Across from -1 to 1, and meters down the stream.

void vertex() {
	at = VERTEX;
	along = UV;
}

float lump(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1, 0), vec2(127.1, 311.7)), dot(i + vec2(0, 1), vec2(127.1, 311.7)), dot(i + vec2(1, 1), vec2(127.1, 311.7)))) * 43758.55);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

float ripple(vec2 p) {
	return lump(vec2(p.x * 3.4, p.y * 1.3 - TIME * 0.9)) * 0.5 + lump(vec2(p.x * 7.0 + 3.0, p.y * 3.1 - TIME * 1.5)) * 0.3 + lump(vec2(p.x * 15.0, p.y * 7.0 - TIME * 2.2)) * 0.2;
}

void fragment() {
	vec2 e = vec2(0.03, 0.0);
	float h = ripple(along);
	vec2 slope = vec2(ripple(along + e.xy) - h, ripple(along + e.yx) - h) / 0.03;
	vec3 n = normalize(vec3(-slope.y * 0.10, 1.0, -slope.x * 0.10));
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float mirrors = mix(0.04, 0.85, pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 4.5));
	vec3 r = reflect(-view, n);
	vec4 ground = ground_at(at.xz);
	vec3 sky = mix(finale_sky.rgb * 1.2 + finale_key_b_color.rgb * 0.10, finale_sky.rgb, smoothstep(0.0, 0.6, r.y));
	// Trees stand in the water upside down.
	float leafy = smoothstep(0.30, 0.65, lump(r.xz / max(r.y, 0.08) * 0.8 + at.xz * 0.3)) * smoothstep(0.75, 0.2, r.y);
	sky = mix(sky, vec3(0.03, 0.055, 0.015) * (finale_sky.rgb + finale_key_b_color.rgb * 0.35), leafy * 0.75);
	float glitter = pow(max(dot(r, finale_key_b.xyz), 0.0), 220.0) * 1.6 + pow(max(dot(r, finale_key_b.xyz), 0.0), 24.0) * 0.10;
	vec3 color = sky * mirrors * 0.8 + finale_key_b_color.rgb * glitter * ground.r;
	float body = 0.50 * (1.0 - smoothstep(0.6, 1.0, abs(along.x)));
	vec3 deep = brown.rgb * (finale_sky.rgb * 0.8 + finale_key_b_color.rgb * ground.r * 0.3);
	float woke = exp(-pow((along.y - silver_at) / 2.2, 2.0)) + 0.35 * smoothstep(silver_at, silver_at - 3.0, along.y) * smoothstep(silver_at - 40.0, silver_at - 5.0, along.y);
	color += silver.rgb * woke * (0.25 + 2.0 * pow(h, 3.0));
	float edge = 1.0 - smoothstep(0.86, 1.0, abs(along.x) + (h - 0.5) * 0.1);
	float foam = smoothstep(0.72, 0.9, h + abs(along.x) * 0.12) * 0.25;
	ALPHA = clamp(mirrors + body + glitter * 0.6 + woke * 0.5 + foam, 0.0, 1.0) * edge;
	ALBEDO = (color + deep * body + foam * finale_sky.rgb) / max(mirrors + body + foam, 0.25);
}
