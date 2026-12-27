shader_type spatial;
// Clear water: the pool, whose rings run inward to where it rises, the rills, and what stands in the basins.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p85_sun.gdshaderinc"

// It mirrors the sky that PurgatorioHeavens gives it. Both files know the sun's way, so one of them goes by another name.
#define sun_way sky_sun_way
#include "purgatorio_sky.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"
#undef sun_way

uniform vec3 center = vec3(0.0); // From the floor.
uniform float rings = 0.0;
uniform float flows = 0.0; // Along V, for the rills.
uniform vec3 deep : source_color = vec3(0.10, 0.17, 0.13);
uniform float stirred = 0.0; // Rings outward from a touch.
uniform vec3 touch = vec3(0.0);
uniform float amount = 1.0;

varying vec3 at;

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.99, 78.23))) * 43758.55);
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

float height(vec2 p, vec2 uv) {
	float h = cloud(p * 2.3 + TIME * 0.12) * 0.5 + cloud(p * 5.1 - TIME * 0.21) * 0.25;
	h = mix(h, cloud(vec2(uv.x * 4.0, uv.y * 2.6 - TIME * 1.1)) * 0.8 + cloud(vec2(uv.x * 9.0, uv.y * 6.0 - TIME * 1.9)) * 0.4, flows);
	float far = length(p);
	h += rings * sin(far * 17.0 + TIME * 3.4) * 0.16 * smoothstep(2.9, 0.6, far) * (0.6 + 0.4 * sin(TIME * 0.7 + far));
	float near = length(p + center.xz - touch.xz);
	h += stirred * sin(near * 40.0 - TIME * 11.0) * 0.35 * exp(-near * 3.5);
	return h;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (at - sun_origin - center).xz;
	float e = 0.025;
	float h = height(p, UV);
	vec2 slope = flows > 0.5 ? vec2(height(p, UV + vec2(e, 0.0)) - h, height(p, UV + vec2(0.0, e)) - h) : vec2(height(p + vec2(e, 0.0), UV) - h, height(p + vec2(0.0, e), UV) - h);
	vec3 n = normalize(vec3(-slope.x * 2.2, 1.0, -slope.y * 2.2));
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 back = reflect(-view, n);
	float facing = clamp(dot(n, view), 0.0, 1.0);
	float fresnel = 0.05 + 0.95 * pow(abs(1.0 - facing), 4.0);
	float seen = sunlight(at, 0.06, 1);
	back.y = abs(back.y) + 0.02;
	vec3 sky = purgatorio_sky(normalize(back), 0.0) * 0.9;
	// Under the leaves it mirrors leaves.
	sky = mix(sky, vec3(0.16, 0.17, 0.05), rings * 0.55 * smoothstep(0.1, 0.7, back.y));
	float glint = pow(max(dot(back, sun_way), 0.0), 260.0) * 4.0 + pow(max(dot(back, sun_way), 0.0), 30.0) * 0.10;
	vec3 body = deep * (finale_sky.rgb * 0.9 + finale_key_a_color.rgb * seen * 0.35);
	// Light gathered on the bottom.
	float net = pow(abs(1.0 - abs(cloud(p * 4.0 + slope * 2.0 + TIME * 0.3) - 0.5) * 2.0), 13.0);
	body += finale_key_a_color.rgb * seen * net * vec3(0.075, 0.066, 0.036);
	ALBEDO = vec3(0.0);
	EMISSION = body + sky * fresnel + finale_key_a_color.rgb * glint * seen;
	float bank = flows > 0.5 ? smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x) : 1.0;
	ALPHA = clamp(mix(0.80, 0.97, fresnel) + glint * 0.3, 0.0, 1.0) * bank * amount;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.05;
	SPECULAR = 0.2;
}
