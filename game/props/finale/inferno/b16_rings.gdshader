shader_type spatial;
// Malebolge from above: ten ditches round a well, each with its own fire, and the bridges over them. The land is made by
// tools/finale/land/b16.py. Red is how deep in a ditch a point is, green which ditch, blue 1 on a bridge.
render_mode unshaded, depth_draw_always, shadows_disabled, fog_disabled, cull_disabled;
#include "res://game/finale/finale_grain.gdshaderinc"

uniform float strength = 0.0;
uniform vec3 haze : source_color = vec3(0.10, 0.035, 0.012);

varying vec3 p;
varying vec3 n;

float grain(vec2 q) {
	vec3 a = fract(vec3(q.xyx) * 0.1031);
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float cloud(vec2 q) {
	if (grain_is_read()) {
		return grain_read(q);
	}
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	vec2 i = floor(q);
	return mix(mix(grain(i), grain(floor(i + vec2(1, 0) + 0.5)), f.x), mix(grain(floor(i + vec2(0, 1) + 0.5)), grain(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	p = VERTEX;
	n = NORMAL;
}

void fragment() {
	float which = floor(COLOR.g * 10.0);
	float deep = clamp(COLOR.r * (1.0 - COLOR.b), 0.0, 1.0);
	float a = atan(p.x, p.z);
	float r = length(p.xz);
	// Each ditch burns in its own way: one is choked with fire, one glows like pitch, one is nearly dark.
	float own = grain(vec2(which, 3.0));
	vec2 along = vec2(a * 9.0 + which * 7.0, r * 0.3);
	float many = smoothstep(0.36, 0.68, cloud(along * 0.45) * 0.6 + cloud(along * 1.5) * 0.4) * mix(0.35, 1.25, own);
	float flames = cloud(p.xz * 0.55 + vec2(TIME * 0.15, TIME * 0.22)) * 0.55 + cloud(p.xz * 1.5 - vec2(TIME * 0.1, TIME * 0.6)) * 0.45;
	float floor_ = smoothstep(0.72, 1.0, deep);
	float rock = cloud(p.xz * 0.9 + p.y * 0.7) * 0.5 + cloud(p.xz * 2.7 + p.y * 1.9) * 0.3 + cloud(p.xz * 7.0) * 0.2;
	vec3 fire = mix(vec3(0.90, 0.10, 0.015), vec3(1.0, 0.38, 0.09), clamp(own * 0.6 + flames * 0.4, 0.0, 1.0));
	// The walls take the light of what burns below them, and the ridges only its shine on the smoke.
	float wall = pow(abs(deep), 2.2) * (0.25 + 1.3 * rock * rock * 1.6);
	vec3 color = fire * (floor_ * (0.10 + 1.9 * smoothstep(0.40, 0.80, flames)) + wall * 0.34) * (0.05 + many);
	color += vec3(0.20, 0.085, 0.040) * (0.10 + 0.9 * rock) * (0.35 + 0.65 * clamp(n.y, 0.0, 1.0)) * (0.30 + 0.35 * many) * (1.0 - deep);
	color += vec3(0.10, 0.045, 0.022) * COLOR.b * clamp(n.y, 0.0, 1.0);
	color *= smoothstep(-26.0, -8.5, p.y - 0.22 * max(r - 16.0, 0.0)); // The well has no light.
	float far = distance(CAMERA_POSITION_WORLD, (MODEL_MATRIX * vec4(p, 1.0)).xyz);
	ALBEDO = mix(haze * 0.25, color * 1.5, exp(-far * 0.0055));
	ALPHA = strength * COLOR.a;
}
