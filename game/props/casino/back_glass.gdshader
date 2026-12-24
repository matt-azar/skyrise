shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
// Looking down through a smoked one-way mirror. `shut` closes it, for the moment when the
// eye goes through the floor.

uniform float shut : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	vec2 p = (SCREEN_UV - 0.5) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0) * 2.0;
	// The mirror's beveled frame, dark outside of it.
	vec2 q = abs(p) - vec2(1.58, 0.84);
	float edge = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.08;
	float dark = smoothstep(-0.02, 0.03, edge);
	float bevel = smoothstep(0.01, 0.0, abs(edge + 0.045)) * 0.12;
	float smoke = 0.03 + 0.42 * smoothstep(0.5, 1.8, length(p));
	// A sheen where the loft's lamp catches the glass.
	float sheen = smoothstep(0.4, 0.0, abs(p.x + p.y * 0.6 + 1.35)) * 0.03;
	ALBEDO = mix(vec3(0.045, 0.028, 0.016), vec3(0.9, 0.68, 0.42), clamp((bevel + sheen) * 3.0, 0.0, 1.0)) * (1.0 - dark) * (1.0 - shut);
	ALPHA = max(max(smoke + bevel + sheen, dark), shut);
}
