shader_type spatial;
// The scallop that a gate stands in. UV.x counts its ribs, UV.y runs from the gate to its lip.
render_mode ambient_light_disabled, cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/props/finale/paradiso/d89_air.gdshaderinc"

uniform float fold = 0.0; // 1 is shut like a fan, small enough for the closed petals to hide it.
uniform vec3 leaf : source_color = vec3(1.0, 0.70, 0.30);

varying vec3 at;
varying vec3 facing;

void vertex() {
	if (fold > 0.0) {
		vec2 out_ = VERTEX.xy - vec2(0.0, 1.55); // From the middle of the gate.
		float far = length(out_);
		float a = atan(out_.x, out_.y) * (1.0 - 0.30 * fold);
		float k = clamp((far - 1.62) / 4.0, 0.0, 1.0);
		far = mix(far, 1.62 + (far - 1.62) * 0.42, fold);
		VERTEX = vec3(sin(a) * far, 1.55 + cos(a) * far, VERTEX.z - 1.35 * fold * k);
	}
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

float line(float x, float half_wide) {
	float s = max(fwidth(x), 0.0005);
	return smoothstep(half_wide + s, half_wide - s, abs(x)) * clamp(half_wide * 2.5 / s, 0.0, 1.0);
}

void fragment() {
	vec3 n = normalize(FRONT_FACING ? facing : -facing);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	float fine = dot(grain3(at / 1.1, w), vec3(0.333));
	float k = UV.y;
	float rib = abs(fract(UV.x) - 0.5) * 2.0; // 0 on a rib's back, 1 in the furrow.
	// Bands of growth, as in a real shell, rose at the hinge and pearl at the lip.
	float bands = 0.5 + 0.5 * sin(k * 46.0 + sin(k * 9.0) * 3.0 - rib * 1.6);
	vec3 color = mix(vec3(0.52, 0.06, 0.12), vec3(0.92, 0.36, 0.32), smoothstep(0.0, 0.45, k));
	color = mix(color, vec3(1.0, 0.80, 0.70), smoothstep(0.4, 1.0, k));
	color *= mix(0.80, 1.06, bands) * mix(0.88, 1.1, fine);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	// Mother of pearl: the color turns with the eye.
	float turn = dot(n, view) * 2.6 + k * 2.0 + fine * 0.5;
	vec3 pearl = 0.5 + 0.5 * cos(6.2831 * (turn + vec3(0.0, 0.22, 0.45)));
	float gilt = max(COLOR.g, max(line(rib, 0.05) * smoothstep(0.08, 0.2, k), line(k - 0.90, 0.006)));
	vec2 bead = vec2((fract(UV.x * 6.0) - 0.5) / 6.0 * 1.6, (k - 0.94) * 3.7);
	gilt = max(gilt, smoothstep(0.075, 0.055, length(bead)));
	float open = COLOR.r;
	vec3 light = finale_light(at, n, sqrt(max(open, 0.0)), vec2(open), 0.35);
	light *= mix(vec3(0.42, 0.26, 0.72), vec3(1.0), smoothstep(0.25, 0.95, open));
	vec3 mirrored = surroundings(reflect(-view, n));
	vec3 body = color * light + color * color * 0.35 * k + mix(vec3(0.6), pearl, 0.75) * (0.05 + 0.10 * k) * open * light;
	vec3 metal = leaf * (mirrored * 0.55 + light * 0.5) * mix(0.45, 1.0, open);
	vec3 sum = mix(body, metal, gilt) + waves_at(length(at.xz)) * (color * 0.5 + gilt) * open;
	ALBEDO = mix(color * 0.4, leaf * 0.3, gilt);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.32;
	METALLIC = gilt * 0.7;
	EMISSION = sum;
}
