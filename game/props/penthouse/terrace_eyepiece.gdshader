shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
// Covers the picture with the dark inside of the viewer, all but two round holes.

uniform float shut : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	vec2 p = (SCREEN_UV - 0.5) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0) * 2.0;
	float eye = min(length(p - vec2(0.42, 0.0)), length(p + vec2(0.42, 0.0)));
	float dark = smoothstep(0.8, 0.88, eye);
	// The shutter falls from the top, with a bright edge of brass.
	float fall = 1.0 - shut * 2.0;
	float cover = step(fall, p.y);
	float rim = smoothstep(0.02, 0.0, abs(p.y - fall)) * (1.0 - dark) * step(0.01, shut);
	ALBEDO = vec3(0.35, 0.24, 0.1) * rim * 0.3;
	ALPHA = max(max(dark, cover), rim);
}
