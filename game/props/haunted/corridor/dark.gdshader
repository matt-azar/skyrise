shader_type spatial;
// Darkness a few meters from the eye, over everything already drawn. It covers
// the whole screen, wherever its mesh is.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform float near = 2.4;
uniform float far = 6.6;
// How much of the fog there is, and then darkness everywhere.
uniform float fog : hint_range(0.0, 1.0) = 0.0;
uniform float black : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, min(depth, 0.99999)) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, max(depth, 0.00001));
#endif
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	// Along the corridor only, so the edge is the same whichever way you look.
	vec3 there = (INV_VIEW_MATRIX * vec4(view.xyz / view.w, 1.0)).xyz;
	float away = abs(there.x - CAMERA_POSITION_WORLD.x);
	float amount = smoothstep(near, far, away);
	ALBEDO = vec3(0.0015, 0.002, 0.0025);
	ALPHA = clamp(max(amount * fog, black), 0.0, 1.0);
}
