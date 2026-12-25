shader_type spatial;
// The nine circles of fire, made of seraphs who stand wing to wing. Their node lies as the rings do.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "d95.gdshaderinc"

uniform sampler2D pictures : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 heads[8];
uniform float spin[9]; // How far each ring has turned.
uniform float fire = 0.2; // How bright they burn.
uniform float wake = 0.0; // 0 still, 1 moving.

varying vec3 at;
varying vec2 cell;
varying flat vec4 mine;
varying flat int kind;
varying flat float flip;

const vec3 HOT = vec3(1.0, 0.60, 0.22);
const vec3 WARM = vec3(1.0, 0.36, 0.06);
const vec3 LOW = vec3(0.8, 0.12, 0.045);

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
	// The wings beat slowly: their ends come forward, so that the picture is no flat card.
	float beat = sin(TIME * (0.8 + wake * 1.4) + COLOR.g * 60.0);
	vec2 flat_ = out_ * (where.z + (VERTEX.y + 0.1) * where.w) + along * VERTEX.x * where.w * (1.0 + 0.04 * beat);
	VERTEX = vec3(flat_, (0.10 * COLOR.g + COLOR.b * 0.2) * where.w + where.w * 0.05 * beat * VERTEX.y);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(0.0, ground, 0.0);
	bool turned = fract(COLOR.g * 7.0) >= 0.5;
	flip = turned ? -1.0 : 1.0;
	cell = vec2(turned ? 1.0 - UV.x : UV.x, UV.y);
	UV = (vec2(float(kind % 4), float(kind / 4)) + cell) / vec2(4.0, 2.0);
}

void fragment() {
	// Still, the rings go on below the water. Once they move they rise out of it.
	float under = smoothstep(0.02, -0.02, at.y) * wake;
	if (under > 0.98) {
		discard;
	}
	if (is_through(at, CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0))) {
		discard;
	}
	vec4 seen = texture(pictures, UV);
	if (seen.a < 0.42) {
		discard;
	}
	float wing = smoothstep(0.49, 0.53, seen.b);
	float open_ = clamp((seen.b - step(0.51, seen.b) * 0.52) * 2.08, 0.0, 1.0);
	vec3 n = vec3((seen.rg * 2.0 - 1.0) * vec2(flip, 1.0), 0.0);
	n.z = sqrt(max(1.0 - dot(n.xy, n.xy), 0.0));
	vec2 head = heads[kind];
	vec2 off = cell - head;
	float near_head = length(off * vec2(1.0, 0.8));
	// The point is below their feet and before them. Their faces look into it.
	float from_point = clamp(dot(n, normalize(vec3(0.0, -0.45, 0.9))), 0.0, 1.0);
	float relief = clamp(dot(n, normalize(vec3(0.75, 0.35, 0.55))), 0.0, 1.0);
	vec3 own = ember(mine.x);
	// Robes of pale gold, folded deep.
	vec3 robe = mix(own * own * 0.10, mix(own, vec3(1.25, 1.0, 0.68), 0.55), smoothstep(0.1, 1.0, from_point * mix(0.3, 1.0, open_)));
	robe += vec3(0.4, 0.24, 0.1) * relief * open_ * 0.6;
	float face = smoothstep(0.048, 0.036, near_head);
	robe = mix(robe, vec3(1.35, 1.0, 0.72) * (0.12 + 1.1 * from_point * from_point * mix(0.35, 1.0, open_)), face);
	// Feathers: each has its shaded root and lit edge, and what is behind shines through toward the tips.
	float out_ = length((cell - vec2(0.5, 0.33)) * vec2(1.0, 0.9)) * 2.0;
	float feather = clamp(relief * 0.75 + from_point * 0.35, 0.0, 1.0) * mix(0.22, 1.0, open_);
	vec3 plume = mix(own * own * 0.12, own * 1.05, smoothstep(0.12, 0.85, feather));
	float lick = cloud(vec2(mine.y * 90.0 + cell.x * 7.0, cell.y * 5.0 + TIME * (0.4 + wake)));
	plume += (own * vec3(1.0, 0.8, 0.6) + vec3(0.2, 0.06, 0.0)) * smoothstep(0.25, 0.95, out_) * (0.3 + 0.7 * lick) * mix(0.4, 1.0, open_) * 0.85;
	vec3 color = mix(robe, plume, wing);
	float halo = smoothstep(0.014, 0.004, abs(length(off * vec2(1.0, 1.0) + vec2(0.0, 0.004)) - 0.066));
	color = mix(color, vec3(1.9, 1.35, 0.6), halo * 0.85);
	color *= mix(0.8, 1.2, mine.y) * mix(1.0, 0.45, mine.x / 8.0 * (1.0 - wake));
	ALBEDO = color * fire * (1.0 - under);
}
