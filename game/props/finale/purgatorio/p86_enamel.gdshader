shader_type spatial;
// Gold and enamel, as on a shrine. The points' red is how open they are, and their alpha chooses the color:
// 0 the first, a half the leaves, 1 the gold. The gold mirrors a sky of its own.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec4 first : source_color = vec4(0.9, 0.87, 0.8, 1.0);
uniform vec4 stain : source_color = vec4(0.9, 0.87, 0.8, 1.0); // Mixed into the first in clouds.
uniform float stained = 0.0;
uniform vec4 leaf : source_color = vec4(0.10, 0.22, 0.05, 1.0);
uniform vec4 gold : source_color = vec4(1.0, 0.70, 0.27, 1.0);
uniform float polish = 0.25; // Of the first color.
uniform float inner = 0.0; // Light of its own in the gold.

varying vec3 at;
varying vec3 facing;
varying vec3 own;

float grain(vec3 p) {
	return fract(sin(dot(p, vec3(12.99, 78.23, 37.72))) * 43758.55);
}

float cloud(vec3 p) {
	if (grain_is_read()) {
		return grain_read_3(p);
	}
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(grain(i), grain(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(grain(floor(i + vec3(0, 1, 0) + 0.5)), grain(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y);
	float high = mix(mix(grain(floor(i + vec3(0, 0, 1) + 0.5)), grain(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(grain(floor(i + vec3(0, 1, 1) + 0.5)), grain(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y);
	return mix(low, high, f.z);
}

void vertex() {
	own = VERTEX;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	vec3 n = normalize(FRONT_FACING ? facing : -facing);
	float open = mix(0.36, 1.0, COLOR.r);
	float soft = cloud(own * 6.0) * 0.6 + cloud(own * 23.0) * 0.4;
	n = normalize(n + (vec3(cloud(own * 14.0), cloud(own * 14.0 + 7.0), cloud(own * 14.0 + 19.0)) - 0.5) * 0.16);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 r = reflect(-view, n);
	vec3 sun = finale_key_b_color.rgb;
	vec3 horizon = finale_sky.rgb * 1.3 + sun * 0.22;
	vec3 mirrored = r.y > 0.0 ? mix(horizon, finale_sky.rgb * 1.1, smoothstep(0.0, 0.6, r.y)) : mix(horizon * 0.6, finale_ground.rgb * 0.5, smoothstep(0.0, -0.35, r.y));
	mirrored += sun * (pow(max(dot(r, finale_key_b.xyz), 0.0), 7.0) * 0.55 + pow(max(dot(r, finale_key_b.xyz), 0.0), 60.0) * 2.2);
	vec3 near = finale_key_a.xyz - at;
	mirrored += finale_key_a_color.rgb * pow(max(dot(r, normalize(near)), 0.0), 10.0) * 0.5 * clamp(1.0 - length(near) / max(finale_key_a.w, 0.01), 0.0, 1.0);
	vec3 light = finale_light(at, n, open, vec2(open, smoothstep(0.1, 0.6, open)), 0.15);
	float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 4.0);
	float is_gold = smoothstep(0.62, 0.86, COLOR.a);
	float is_leaf = (1.0 - is_gold) * smoothstep(0.2, 0.45, COLOR.a);
	vec3 plain = mix(first.rgb, stain.rgb, smoothstep(0.42, 0.62, cloud(own * 2.1) * 0.7 + soft * 0.3) * stained);
	plain = mix(plain, leaf.rgb, is_leaf) * mix(0.8, 1.1, soft) * mix(0.4, 1.0, open);
	vec3 body = plain * light + mirrored * (polish * (0.10 + 0.9 * edge)) * open;
	vec3 worn = gold.rgb * mix(0.72, 1.08, soft) * mix(vec3(0.35, 0.22, 0.12), vec3(1.0), open);
	vec3 metal = worn * (mirrored * 0.95 * open + light * 0.42) + gold.rgb * inner * open;
	ALBEDO = mix(body, metal, is_gold);
}
