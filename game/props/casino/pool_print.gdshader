shader_type spatial;
// The mark of a wet foot, which dries. The first prints from the water stay wet longest.
render_mode blend_mix, depth_draw_never, shadows_disabled;

uniform float dried = 0.0; // 0 to 1

varying float side;
varying float place; // Along the walk, 0 to 1

void vertex() {
	side = INSTANCE_CUSTOM.x;
	place = INSTANCE_CUSTOM.y;
}

float round_part(vec2 at, vec2 middle, vec2 size) {
	return 1.0 - smoothstep(0.8, 1.05, length((at - middle) / size));
}

void fragment() {
	vec2 at = vec2((UV.x - 0.5) * side, 0.5 - UV.y);
	float foot = max(round_part(at, vec2(0.0, -0.33), vec2(0.27, 0.14)), round_part(at, vec2(0.02, 0.16), vec2(0.38, 0.15)));
	foot = max(foot, round_part(at, vec2(-0.12, -0.08), vec2(0.17, 0.24)));
	for (int i = 0; i < 5; i++) {
		float f = float(i);
		foot = max(foot, round_part(at, vec2(0.28 - f * 0.15, 0.37 - f * f * 0.008), vec2(0.085, 0.045 - f * 0.003)));
	}
	ALBEDO = vec3(0.02, 0.05, 0.08);
	ROUGHNESS = 0.05;
	ALPHA = foot * 0.55 * (1.0 - smoothstep(0.55 - 0.45 * place, 1.0 - 0.45 * place, dried));
}
