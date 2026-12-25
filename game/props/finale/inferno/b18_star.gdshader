shader_type spatial;
// The stars, from their real places and brightness. Each is one square; its custom data are color and brightness.
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled;

uniform float shown = 1.0;

varying vec4 star;

void vertex() {
	star = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float core = exp(-r * r * 60.0) * 3.0 + exp(-r * 7.0) * 0.35;
	float cross_ = (exp(-abs(p.x) * 60.0) * exp(-abs(p.y) * 5.0) + exp(-abs(p.y) * 60.0) * exp(-abs(p.x) * 5.0)) * 0.5 * smoothstep(0.55, 1.0, star.a);
	float shimmer = 0.88 + 0.12 * sin(TIME * (3.0 + star.a * 4.0) + star.r * 90.0 + star.b * 70.0);
	ALBEDO = star.rgb * (core + cross_) * (0.35 + 1.7 * star.a) * shimmer * shown * smoothstep(1.0, 0.8, r);
	ALPHA = 1.0;
}
