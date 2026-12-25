shader_type spatial;
// What is carved in the Empyrean: the empty seat of white stone, and the lapis leaf that shelters the
// elevator. The points' colors have how open a place is, how much light reaches it, and the gilding.
render_mode unshaded, shadows_disabled, fog_disabled;
#include "d95.gdshaderinc"

uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float blue = 0.0; // 0 white stone, 1 lapis.
uniform float day = 0.0;
uniform float lamp = 0.0; // Warm light from the elevator and the room.
uniform float own = 0.0; // Light of its own: the seat that waits.

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(0.0, ground, 0.0);
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	vec3 n = normalize(facing);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 stone = texture(grain, at.zy * 0.4).rgb * w.x + texture(grain, at.xz * 0.4).rgb * w.y + texture(grain, at.xy * 0.4).rgb * w.z;
	float gray = dot(stone, vec3(0.333));
	float gilt = smoothstep(0.45, 0.6, COLOR.a + (gray - 0.6) * 0.5);
	vec3 to_heart = normalize(HEART - at);
	float turned = clamp(dot(n, to_heart) * 0.75 + 0.25, 0.0, 1.0) * mix(0.45, 1.0, COLOR.g);
	float l = COLOR.r * (0.16 + 0.95 * turned) * (0.7 + 0.45 * gray) + own * COLOR.r * 0.18;
	vec3 white = heaven(l);
	vec3 deep = mix(vec3(0.012, 0.03, 0.16), vec3(0.05, 0.13, 0.45), smoothstep(0.3, 0.8, gray + cloud(at.xy * 3.0 + at.z) * 0.4 - 0.2)) * (0.2 + 1.7 * l);
	// Small gold stars on the lapis.
	vec2 cell = vec2(atan(at.x, at.z - 4.0) * 9.0, at.y * 2.2);
	vec2 off = fract(cell) - 0.5 - (vec2(dice(floor(cell)), dice(floor(cell) + 5.0)) - 0.5) * 0.4;
	float star = smoothstep(0.02, 0.0, length(off) - 0.09 * (0.35 + 0.65 * pow(abs(cos(atan(off.y, off.x) * 4.0)), 4.0))) * step(0.3, dice(floor(cell) + 9.0)) * blue;
	vec3 color = mix(white, deep, blue);
	vec3 view = normalize(eye - at);
	vec3 half_ = normalize(view + to_heart);
	float glint = pow(max(dot(n, half_), 0.0), 40.0);
	float mirrored = 0.35 + 0.65 * smoothstep(-0.3, 0.6, reflect(-view, n).y);
	vec3 gold = vec3(1.25, 0.74, 0.24) * (0.15 + 0.9 * l) * mirrored + vec3(2.0, 1.4, 0.7) * glint * COLOR.g;
	color = mix(color, gold, max(gilt, star * 0.9)) + vec3(0.9, 0.85, 0.75) * glint * 0.12 * COLOR.g;
	// By night the warm light of the elevator's door lies on it.
	vec3 from = vec3(0.0, 1.6, 2.2) - at;
	float warm = lamp * COLOR.r * clamp(dot(n, normalize(from)) * 0.6 + 0.4, 0.0, 1.0) / (1.0 + dot(from, from) * 0.35);
	vec3 body = mix(vec3(0.6, 0.58, 0.55), vec3(0.03, 0.07, 0.24), blue);
	body = mix(body, vec3(0.9, 0.55, 0.18), max(gilt, star));
	vec3 night = body * (vec3(0.012, 0.016, 0.03) + vec3(1.0, 0.72, 0.42) * warm);
	ALBEDO = mix(night, color, day) + body * vec3(1.0, 0.72, 0.42) * warm * day * 0.2;
}
