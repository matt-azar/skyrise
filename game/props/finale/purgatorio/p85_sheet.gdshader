shader_type spatial;
// Thin bright water that climbs: ribbons round the trunk and through the leaves. UV.x runs across a ribbon and
// UV.y up it from 0 to 1. UV2 is how far round it starts and how far out it goes.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p85_sun.gdshaderinc"
#include "p85_rise.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

varying vec3 at;
varying vec3 facing;
varying float width;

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

void vertex() {
	float around = UV2.x * 6.28318;
	vec3 here = rising(UV.y, around, UV2.y);
	vec3 way = normalize(rising(UV.y + 0.008, around, UV2.y) - here);
	vec3 out_ = normalize(vec3(here.x, 0.35, here.z) + 0.001);
	vec3 side = normalize(cross(way, out_) + vec3(1e-12));
	width = mix(0.34, 0.10, smoothstep(0.02, 0.22, UV.y)) + 0.16 * smoothstep(0.25, 0.5, UV.y) * smoothstep(0.85, 0.6, UV.y);
	width *= 0.75 + 0.35 * sin(UV.y * 26.0 + UV2.x * 40.0 - TIME * 0.8);
	here += side * (UV.x - 0.5) * 2.0 * width + out_ * 0.05 * sin(UV.y * 40.0 - TIME * 2.6 + UV2.x * 9.0) * smoothstep(0.1, 0.4, UV.y);
	at = (MODEL_MATRIX * vec4(here, 1.0)).xyz;
	facing = normalize(cross(side, way) + vec3(1e-12));
	VERTEX = here;
}

void fragment() {
	float up = UV.y * 15.0;
	float x = UV.x * width * 2.0;
	// Long threads that slide up over one another, and gaps where the sheet has torn.
	float threads = cloud(vec2(x * 46.0 + UV2.x * 90.0, up * 1.4 - TIME * 2.1)) * 0.6 + cloud(vec2(x * 110.0, up * 2.6 - TIME * 3.4)) * 0.4;
	float torn = cloud(vec2(x * 9.0 + UV2.x * 50.0, up * 0.9 - TIME * 1.2));
	float edge = smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x);
	float veil = edge * smoothstep(0.30, 0.62, torn + 0.22 * smoothstep(0.3, 0.0, UV.y));
	if (veil < 0.02) {
		discard;
	}
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float seen = sunlight(at, 0.12, 0);
	float into = pow(clamp(dot(-view, sun_way), 0.0, 1.0), 2.0);
	vec3 n = normalize(facing + vec3(threads - 0.5, 0.0, torn - 0.5) * 0.9);
	n *= sign(dot(n, view));
	float glint = pow(max(dot(reflect(-view, n), sun_way), 0.0), 18.0) * 1.6;
	float rim = pow(abs(1.0 - abs(dot(n, view))), 2.0);
	float bright = pow(abs(threads), 2.5);
	vec3 light = finale_key_a_color.rgb * seen * (bright * (0.55 + 1.7 * into) + glint * 0.8) + finale_sky.rgb * (0.12 + 0.5 * rim + 0.4 * bright);
	ALBEDO = light * veil * 0.62 * smoothstep(0.0, 0.03, UV.y) * smoothstep(1.0, 0.97, UV.y);
}
