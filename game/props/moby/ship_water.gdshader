shader_type spatial;
render_mode specular_disabled;
// The harbor inside the tower: opaque and black-green. It mirrors the painted sky, the windows,
// the quay and the hull by working out where each ray would land, so it needs no screen texture.
// Things are measured on the floor's plan: x east, z south, y up from the wharf.

#include "res://game/props/moby/ship_swell.gdshaderinc"

uniform sampler2D ripples : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sky : source_color, repeat_disable, filter_linear_mipmap;
uniform vec4 lamps[8]; // Where each burns, and how brightly.
uniform vec4 pale = vec4(0.0); // Something under the surface: x, z, heading and strength.
uniform float way = 0.0; // How fast the water goes by while somebody steers.

const float SEA = -1.2;
const float CLOTH = 9.2;
const vec3 DUSK = vec3(0.085, 0.125, 0.19);

varying vec3 at;

float dice(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

vec3 windows(float along, float up) {
	float bar = step(0.4, abs(fract((along + 19.5) / 3.0) * 3.0 - 1.5) * -1.0 + 1.5 + 0.2);
	float beam = step(0.2, up) * (1.0 - step(3.7, up) * step(up, 4.4)) * (1.0 - step(8.6, up));
	vec2 pane = floor(vec2(along * 3.0, up * 5.0));
	float lit = step(0.93, dice(pane)) * step(up, 2.6) * step(0.4, up);
	return (DUSK * mix(1.25, 0.8, clamp(up / 9.0, 0.0, 1.0)) + vec3(0.5, 0.32, 0.13) * lit) * bar * beam;
}

// What a ray from the water at p, going the way r, would land on.
vec3 mirrored(vec3 p, vec3 r) {
	float reach = (CLOTH - p.y) / max(r.y, 0.02);
	vec3 seen = vec3(0.0);
	vec3 end = p + r * reach;
	float south = r.z > 0.0 ? (15.0 - p.z) / r.z : 1e4;
	float side = abs(r.x) > 1e-4 ? (20.0 * sign(r.x) - p.x) / r.x : 1e4;
	float north = r.z < 0.0 ? (4.4 - p.z) / r.z : 1e4;
	seen = textureLod(sky, vec2(end.x / 40.0 + 0.5, (end.z - 1.3) / 13.7), 2.5).rgb * 0.62;
	if (south < reach) {
		reach = south;
		seen = windows(p.x + r.x * south, p.y + r.y * south);
	}
	if (side < reach) {
		reach = side;
		seen = windows(p.z + r.z * side + 0.7, p.y + r.y * side);
	}
	if (north < reach && p.y + r.y * north < 4.4) {
		reach = north;
		float up = p.y + r.y * north;
		seen = up < 0.0 ? vec3(0.006, 0.006, 0.004) : vec3(0.020, 0.013, 0.007);
	}
	// Her sides, as a wall that curves in at both ends.
	float flank = p.z < 9.4 ? 5.25 : 13.55;
	float hull = (flank - p.z) / r.z;
	if (hull > 0.0 && hull < reach) {
		vec3 hit = p + r * hull;
		float top = 1.15 + 0.4 * smoothstep(6.0, 14.0, hit.x);
		if (hit.x > -16.9 && hit.x < 12.5 && hit.y < top) {
			seen = vec3(0.010, 0.009, 0.008) * (1.0 + 2.0 * step(top - 0.1, hit.y));
		}
	}
	return seen;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += swell(at.xz, TIME);
}

void fragment() {
	vec3 p = vec3(at.x, SEA, at.z);
	vec3 away = CAMERA_POSITION_WORLD - at;
	float far = length(away);
	vec3 eye = away / far;
	vec2 drift = vec2(way * TIME, 0.0);
	vec2 a = texture(ripples, (p.xz + drift) * 0.21 + vec2(TIME * 0.011, TIME * 0.007)).xy - 0.5;
	vec2 b = texture(ripples, (p.zx + drift.yx) * 0.47 - vec2(TIME * 0.016, TIME * 0.009)).xy - 0.5;
	vec2 slope = (a * 0.30 + b * 0.16) * mix(1.0, 0.45, smoothstep(4.0, 26.0, far));
	vec3 up = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 r = reflect(-eye, up);
	r.y = max(abs(r.y), 0.02);
	r = normalize(r);
	float mirror = 0.035 + 0.965 * pow(1.0 - clamp(dot(up, eye), 0.0, 1.0), 5.0);
	vec3 shine = mirrored(p, r) * mirror * 1.7;
	for (int i = 0; i < 8; i++) {
		if (lamps[i].w > 0.0) {
			vec3 to = lamps[i].xyz - p;
			float near = length(to);
			float hit = max(dot(r, to / near), 0.0);
			shine += vec3(1.0, 0.56, 0.22) * (pow(hit, 900.0) * 3.6 + pow(hit, 90.0) * 0.03) * lamps[i].w * (0.25 + mirror * 2.0);
		}
	}
	vec3 body = vec3(0.006, 0.017, 0.015);
	if (pale.w > 0.0) { // Long and white, a good way down for so little water.
		vec2 d = p.xz - pale.xy + slope * 1.6;
		float c = cos(pale.z);
		float s = sin(pale.z);
		d = vec2(d.x * c + d.y * s, d.y * c - d.x * s);
		float wide = mix(1.15, 0.32, smoothstep(-1.2, 4.6, -d.x));
		float fluke = exp(-pow((d.x + 4.7) / 0.35, 2.0)) * exp(-pow(d.y / 1.0, 4.0));
		float form = exp(-pow(max(abs(d.x) - 1.4, 0.0) / 2.6, 2.0) * 2.2) * exp(-pow(d.y / wide, 2.0) * 1.6);
		body = mix(body, vec3(0.50, 0.58, 0.55), clamp(max(form, fluke * 0.6), 0.0, 1.0) * pale.w);
	}
	// Snowflakes land, and are gone.
	if (far < 9.0) {
		vec2 cell = floor(p.xz * 9.0);
		float when = fract(TIME * 0.23 + dice(cell));
		vec2 spot = vec2(dice(cell + 7.0), dice(cell + 19.0)) * 0.7 + 0.15;
		float size = 0.10 * (1.0 - smoothstep(0.0, 0.55, when)) * step(dice(cell + 3.0), 0.4);
		float flake = 1.0 - smoothstep(size * 0.6, size + 0.001, distance(fract(p.xz * 9.0), spot));
		body = mix(body, vec3(0.35, 0.4, 0.46), flake * step(0.005, size) * (1.0 - smoothstep(6.0, 9.0, far)));
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	ALBEDO = body;
	ROUGHNESS = 1.0;
	EMISSION = shine + body * 0.28;
}
