shader_type spatial;
// A long pennon in the wind on the last stretch: white cloth with a red hem and the moon in gold.
render_mode cull_disabled, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p83_wind.gdshaderinc"

uniform float phase = 1.0; // Of the moon on it.

varying vec3 at;
varying vec3 facing;

vec3 blown(vec2 uv, vec3 base, float t) {
	float x = uv.x * 2.9;
	float gust = p83_gust(base);
	float wave = sin(x * 3.1 - t * 8.5) * 0.15 + sin(x * 5.7 - t * 13.0 + uv.y * 2.0) * 0.06 + sin(x * 1.3 - t * 3.7) * 0.10;
	return vec3(wave * smoothstep(0.0, 0.35, uv.x), (uv.y - 0.5) * mix(0.85, 0.42, uv.x) - x * x * (0.055 - gust * 0.035) + sin(x * 2.4 - t * 6.0) * 0.05 * uv.x, x);
}

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float t = TIME + base.x * 1.7;
	vec3 here = blown(UV, base, t);
	vec3 a = blown(UV + vec2(0.01, 0.0), base, t) - here;
	vec3 b = blown(UV + vec2(0.0, 0.01), base, t) - here;
	VERTEX = here;
	NORMAL = normalize(cross(b, a) + vec3(1e-12));
	at = (MODEL_MATRIX * vec4(here, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	if (UV.x > 0.80 && abs(UV.y - 0.5) < (UV.x - 0.80) * 2.4) { // A swallow's tail.
		discard;
	}
	vec3 normal = normalize(FRONT_FACING ? facing : -facing);
	float weave = 0.94 + 0.06 * sin(UV.x * 1600.0) * sin(UV.y * 500.0);
	vec3 color = vec3(0.86, 0.82, 0.74) * weave;
	float hem = max(smoothstep(0.405, 0.415, abs(UV.y - 0.5)), smoothstep(0.035, 0.03, UV.x));
	color = mix(color, vec3(0.45, 0.08, 0.07), hem);
	vec2 m = vec2((UV.x - 0.24) * 2.9, (UV.y - 0.5) * mix(0.85, 0.42, UV.x)) / 0.21;
	float far = length(m);
	float lit = smoothstep(-0.03, 0.03, m.x - cos(phase * PI) * sqrt(max(1.0 - m.y * m.y, 0.0))) * smoothstep(1.02, 0.98, far);
	color = mix(color, vec3(0.80, 0.52, 0.16), max(lit, smoothstep(0.08, 0.04, abs(far - 1.12))));
	vec3 light = finale_light(at, normal, 1.0, vec2(1.0), 0.15);
	light += finale_light(at, -normal, 1.0, vec2(1.0), 0.0) * 0.45; // Through the cloth.
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	EMISSION = color * light;
	ROUGHNESS = 0.9;
}
