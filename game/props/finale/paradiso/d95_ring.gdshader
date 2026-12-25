shader_type spatial;
// The nine circles of fire, made of seraphs who stand wing to wing. Their node lies as the rings do.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "d95.gdshaderinc"

uniform sampler2D pictures : filter_linear_mipmap, repeat_disable;
uniform float spin[9]; // How far each ring has turned.
uniform float fire = 0.2; // How bright they burn.
uniform float wake = 0.0; // 0 still, 1 moving.

varying vec3 at;
varying flat vec4 mine;
varying flat int kind;
varying flat vec2 toward; // The way to the middle, in the picture.

const vec3 HOT = vec3(1.0, 0.8, 0.46);
const vec3 WARM = vec3(1.0, 0.48, 0.1);
const vec3 LOW = vec3(0.78, 0.13, 0.05);

vec3 ember(float ring) {
	float t = ring / 8.0;
	return t < 0.5 ? mix(HOT, WARM, t * 2.0) : mix(WARM, LOW, t * 2.0 - 1.0);
}

void vertex() {
	// INSTANCE_CUSTOM: ring, turn, how far out, size. COLOR: kind / 8, seed, row.
	vec4 where = INSTANCE_CUSTOM;
	mine = vec4(where.x, COLOR.g, COLOR.b, where.w);
	kind = int(COLOR.r * 8.0 + 0.5);
	float a = where.y + spin[int(where.x + 0.5)];
	vec2 out_ = vec2(cos(a), sin(a));
	vec2 along = vec2(-out_.y, out_.x);
	float beat = 1.0 + (0.03 + 0.06 * wake) * sin(TIME * (1.2 + wake * 2.0) + COLOR.g * 60.0);
	vec2 flat_ = out_ * (where.z + (VERTEX.y + 0.1) * where.w) + along * VERTEX.x * where.w * beat;
	VERTEX = vec3(flat_, 0.05 * COLOR.g + COLOR.b * 0.12);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(0.0, ground, 0.0);
	bool turned = fract(COLOR.g * 7.0) >= 0.5;
	UV = (vec2(float(kind % 4), float(kind / 4)) + vec2(turned ? 1.0 - UV.x : UV.x, UV.y)) / vec2(4.0, 2.0);
	toward = vec2(turned ? -1.0 : 1.0, 1.0);
}

void fragment() {
	vec4 seen = texture(pictures, UV);
	if (seen.a < 0.42 || is_through(at, CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0))) {
		discard;
	}
	float wing = step(0.5, seen.b);
	float open_ = clamp((seen.b - wing * 0.5) * 2.05, 0.0, 1.0);
	vec3 n = vec3((seen.rg * 2.0 - 1.0) * toward, 0.0);
	n.z = sqrt(max(1.0 - dot(n.xy, n.xy), 0.0));
	// Lit from the middle, which is below its feet, and glowing by itself.
	float from_point = clamp(dot(n, normalize(vec3(0.0, -0.8, 0.55))) * 0.7 + 0.3, 0.0, 1.0);
	float from_out = clamp(dot(n, normalize(vec3(0.6, 0.7, 0.3))), 0.0, 1.0);
	vec3 own = ember(mine.x);
	float lick = cloud(vec2(mine.y * 90.0 + UV.x * 9.0, UV.y * 5.0 - TIME * (0.5 + wake)));
	vec3 color = mix(own * vec3(1.0, 0.86, 0.72), own * own * 0.8 + own * 0.6, wing * 0.65) * (0.05 + from_point * from_point * 1.5) * mix(0.12, 1.0, open_ * open_);
	color += LAPIS * 1.6 * from_out * open_;
	color += own * (smoothstep(0.4, 1.0, lick) * 0.9 + 0.5 * exp(-(1.0 - UV.y * 2.0 + floor(UV.y * 2.0)) * 3.0)) * open_;
	color *= mix(0.75, 1.25, mine.y) * mix(1.0, 0.45, mine.x / 8.0 * (1.0 - wake));
	ALBEDO = color * fire;
}
