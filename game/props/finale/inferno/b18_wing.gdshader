shader_type spatial;
// One of Lucifer's six wings. It beats from the shoulder, and the tip comes after. Light shows through the sail.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform float beat = 0.0; // How far through a stroke, in radians.
uniform float strength = 1.0;
uniform float swing = 0.42; // Radians up and down.
uniform vec3 skin : source_color = vec3(0.05, 0.045, 0.06);
uniform vec3 blood : source_color = vec3(0.42, 0.10, 0.08);
uniform float ice = 0.0;
uniform float mirror = 0.0;

varying vec3 at;
varying vec3 facing;
varying vec3 own;

void vertex() {
	own = VERTEX;
	float out_ = max(VERTEX.x, 0.0) / 39.0;
	float a = swing * strength * sin(beat - out_ * 1.15) * (0.55 + 0.75 * out_) + 0.10 * strength * sin(beat * 2.0 - out_ * 2.0) * out_;
	float c = cos(a);
	float s = sin(a);
	VERTEX = vec3(VERTEX.x * c - VERTEX.y * s, VERTEX.x * s + VERTEX.y * c, VERTEX.z);
	NORMAL = vec3(NORMAL.x * c - NORMAL.y * s, NORMAL.x * s + NORMAL.y * c, NORMAL.z);
	// The sail fills on the way down.
	VERTEX.z += COLOR.a * sin(COLOR.g * PI) * COLOR.b * (0.4 + 1.6 * strength * cos(beat - out_ * 1.15));
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (mirror > 0.5) {
		at.y = 2.0 * ice - at.y;
		facing.y = -facing.y;
	}
}

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.55);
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

void fragment() {
	float sail = COLOR.a;
	float rag = cloud(own.xy * 0.9) * 0.6 + cloud(own.xy * 3.1) * 0.4;
	if (sail > 0.5 && COLOR.b > 1.0 - 0.045 * smoothstep(0.55, 0.85, rag)) {
		discard; // The hem is a little worn.
	}
	if (mirror < 0.5 && at.y < ice) {
		discard;
	}
	float fades = 1.0;
	vec3 seen_from = at;
	if (mirror > 0.5) {
		if (at.y < ice) {
			discard;
		}
		seen_from.y = 2.0 * ice - at.y;
		fades = 0.03 + 0.85 * pow(1.0 - clamp(normalize(CAMERA_POSITION_WORLD - seen_from).y, 0.0, 1.0), 4.0);
	}
	vec3 view = normalize(CAMERA_POSITION_WORLD - seen_from);
	vec3 n = normalize(facing);
	n *= dot(n, mirror > 0.5 ? view * vec3(1, -1, 1) : view) < 0.0 ? -1.0 : 1.0; // Three of them are turned inside out.
	// Veins that run out from the fingers and fork.
	float warp = cloud(own.xy * 0.45) * 0.5 + cloud(own.xy * 1.3) * 0.16;
	float vein = smoothstep(0.07, 0.0, abs(fract(COLOR.b * 5.0 + warp + abs(COLOR.g - 0.5) * 3.0) - 0.5)) * smoothstep(0.02, 0.25, abs(COLOR.g - 0.5));
	float crease = mix(1.0, 0.45 + 0.7 * COLOR.r, sail); // The folds are in the mesh.
	vec3 light = finale_light(at, n, 0.85, vec2(1.0), 0.15);
	vec3 way = normalize(finale_key_a.xyz - at);
	float through = max(dot(-n, way), 0.0) * sail;
	float reach = pow(clamp(1.0 - pow(abs(distance(finale_key_a.xyz, at) / max(finale_key_a.w, 0.01)), 2.0), 0.0, 1.0), 2.0);
	vec3 glow = finale_key_a_color.rgb * reach * through * mix(vec3(0.10, 0.10, 0.13), blood * 0.45, 0.6) * (1.0 - 0.45 * vein) * (0.45 + 0.75 * rag) * crease * mix(0.18, 0.8, sin(clamp(COLOR.g, 0.0, 1.0) * PI)) * mix(0.45, 1.1, COLOR.b);
	float edge = pow(abs(1.0 - abs(dot(n, view))), 3.0);
	vec3 body = skin * mix(1.5, 1.0, sail) * (0.6 + 0.8 * rag) * light * (1.0 - 0.4 * vein);
	ALBEDO = (body + glow + finale_key_a_color.rgb * reach * edge * 0.05) * fades;
}
