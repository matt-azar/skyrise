shader_type spatial;
// The mark of a wet foot, drying.
render_mode blend_mix, depth_draw_never, shadows_disabled;

uniform float clock = 0.0;

varying vec2 told; // When it was made, and which foot.

void vertex() {
	told = INSTANCE_CUSTOM.xy;
}

float round_part(vec2 at, vec2 middle, vec2 size) {
	return 1.0 - smoothstep(0.8, 1.05, length((at - middle) / size));
}

void fragment() {
	vec2 at = vec2((UV.x - 0.5) * told.y, 0.5 - UV.y);
	float foot = max(round_part(at, vec2(0.0, -0.33), vec2(0.27, 0.14)), round_part(at, vec2(0.02, 0.16), vec2(0.38, 0.15)));
	foot = max(foot, round_part(at, vec2(-0.12, -0.08), vec2(0.17, 0.24)));
	for (int i = 0; i < 5; i++) {
		float f = float(i);
		foot = max(foot, round_part(at, vec2(0.28 - f * 0.15, 0.37 - f * f * 0.008), vec2(0.085, 0.045 - f * 0.003)));
	}
	float age = clock - told.x;
	float left = 1.0 - smoothstep(8.0, 30.0, age + (1.0 - foot) * 6.0);
	ALBEDO = vec3(0.02, 0.05, 0.07);
	ROUGHNESS = 0.05;
	ALPHA = foot * left * 0.55;
}
