shader_type spatial;
// The dark above the desert: smoke, red from under, out of which the fire comes. Below the horizon there is nothing.
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec3 smoke : source_color = vec3(0.040, 0.027, 0.021);
uniform vec3 glow : source_color = vec3(0.62, 0.27, 0.10);
uniform vec3 haze : source_color = vec3(0.2, 0.08, 0.03);
uniform float haze_bright = 1.0;
uniform float deep = 0.0; // Seen from inside the abyss.

varying vec3 way;

float grain(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float cloud(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 i = floor(p);
	return mix(mix(grain(i), grain(floor(i + vec2(1, 0) + 0.5)), f.x), mix(grain(floor(i + vec2(0, 1) + 0.5)), grain(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	way = normalize(VERTEX);
}

void fragment() {
	vec3 w = normalize(way);
	vec2 p = w.xz / (abs(w.y) + 0.16) * 1.6;
	float t = TIME * 0.008;
	float bent = cloud(p * 1.3 - t);
	float thick = cloud(p + t + bent * 1.4) * 0.5 + cloud(p * 2.6 - t * 2.0 + bent) * 0.27 + cloud(p * 5.7 + t) * 0.15 + cloud(p * 12.0) * 0.08;
	float up = smoothstep(-0.03, 0.55, w.y);
	float north = max(dot(normalize(vec3(w.x, 0.0, w.z)), vec3(0.0, 0.0, -1.0)), 0.0);
	float lit = pow(smoothstep(0.35, 0.75, thick), 1.5) * (0.12 + 0.9 * pow(abs(north), 2.0)) * exp(-abs(w.y - 0.16) * 3.2);
	vec3 color = smoke * (0.35 + thick) + glow * lit * 0.5;
	color = mix(haze * haze_bright, color, smoothstep(-0.02, 0.20, w.y));
	ALBEDO = mix(color, haze * haze_bright, deep * (1.0 - 0.7 * up)) * mix(1.0, 0.15, smoothstep(0.0, -0.5, w.y));
}
