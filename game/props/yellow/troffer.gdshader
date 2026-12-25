shader_type spatial;
render_mode unshaded;
// A ceiling light: a painted frame, and two tubes behind a prismatic lens that has yellowed.
// The lens is black in the points' color of the model.
// INSTANCE_CUSTOM: how bright, whether it is the failing one, and a seed.

#include "res://game/props/yellow/light.gdshaderinc"

uniform sampler2D stains : filter_linear_mipmap, repeat_enable;

const float DEEP = 0.055; // From the lens up to the tubes.

varying vec3 own;
varying vec3 kind;
varying vec3 way; // From the eye, in the light's own directions.
varying vec3 world;
varying vec3 out_of;

void vertex() {
	own = VERTEX;
	kind = INSTANCE_CUSTOM.xyz;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_of = normalize(mat3(MODEL_MATRIX) * NORMAL);
	way = (world - CAMERA_POSITION_WORLD) * mat3(MODEL_MATRIX);
}

// The two tubes and the white pan behind them, seen at a point of their own height.
float tubes(vec2 at, float soft) {
	float across = (abs(at.y) - 0.135) / soft;
	return exp(-across * across) * smoothstep(0.585, 0.55, abs(at.x));
}

void fragment() {
	float on = kind.x * mix(1.0, failing, kind.y);
	vec3 below = room_light(world, vec3(0.0, -1.0, 0.0));
	if (COLOR.r > 0.25) { // The painted frame, its latches and hinges.
		vec3 light = room_light(world, out_of) + 0.10 * on;
		ALBEDO = vec3(0.80, 0.76, 0.60) * COLOR.rgb * light * mix(0.92, 1.0, texture(stains, own.xz * 1.3).r);
	} else {
		vec2 at = own.xz; // The lens is 1.14 by 0.54 m.
		vec2 inward = way.xz / max(way.y, 0.12) * DEEP; // Things behind it shift as one walks past.
		float px = length(fwidth(at));
		// Rows of small pyramids, each side of which looks another way.
		vec2 grid = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * at / 0.0095;
		vec2 part = fract(grid) - 0.5;
		vec2 side = abs(part.x) > abs(part.y) ? vec2(sign(part.x), 0.0) : vec2(0.0, sign(part.y));
		float near = 1.0 - smoothstep(0.0022, 0.0060, px);
		vec2 bent = at + inward + mat2(vec2(0.7071, -0.7071), vec2(0.7071, 0.7071)) * side * 0.042 * near;
		float tube = mix(tubes(at + inward, 0.090), tubes(bent, 0.050), near);
		float ends = smoothstep(0.60, 0.40, abs(at.x + inward.x)); // Old tubes darken at the ends.
		float dust = texture(stains, at * vec2(0.6, 0.9) + kind.z * 5.0).g;
		float edge = min(0.571 - abs(at.x), 0.271 - abs(at.y));
		float ridge = 1.0 - 0.16 * near * smoothstep(0.38, 0.5, max(abs(part.x), abs(part.y)));
		vec3 lit = mix(vec3(1.0, 0.93, 0.70), vec3(1.0, 0.985, 0.90), tube) * (0.78 + 0.80 * tube) * mix(0.62, 1.0, ends);
		vec3 dark = vec3(0.72, 0.68, 0.50) * (0.72 + 0.30 * tube + 0.10 * near * (side.x + side.y)) * below;
		vec3 color = mix(dark, lit * 1.75, clamp(on, 0.0, 1.2));
		// Dust gathers along the edge of the lens.
		color *= ridge * mix(0.86, 1.0, dust) * mix(0.70, 1.0, smoothstep(0.0, 0.055, edge));
		ALBEDO = color;
	}
}
