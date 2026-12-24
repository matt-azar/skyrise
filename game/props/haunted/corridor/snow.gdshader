shader_type spatial;
// Snow falling past a window, with drifts, and one light a long way off.
render_mode unshaded;

float flake(vec2 at, float size, float speed, float seed) {
	at.y += TIME * speed;
	at.x += sin(TIME * 0.4 + at.y * 2.0 + seed) * 0.15;
	vec2 cell = floor(at / size);
	float pick = fract(sin(dot(cell, vec2(12.7, 78.2)) + seed) * 43758.5);
	vec2 spot = fract(at / size) - vec2(0.25 + 0.5 * pick, 0.25 + 0.5 * fract(pick * 17.0));
	return smoothstep(0.16, 0.05, length(spot)) * step(0.45, pick);
}

void fragment() {
	vec2 at = vec2(UV.x * 1.4, (1.0 - UV.y) * 1.1);
	vec3 sky = mix(vec3(0.34, 0.41, 0.54), vec3(0.16, 0.22, 0.36), at.y);
	float hill = 0.33 + 0.06 * sin(at.x * 4.0) + 0.02 * sin(at.x * 11.0);
	vec3 color = mix(vec3(0.62, 0.70, 0.82), sky, smoothstep(hill - 0.02, hill + 0.02, at.y));
	color += vec3(1.0, 0.7, 0.3) * smoothstep(0.012, 0.004, length((at - vec2(1.02, 0.43)) * vec2(1.6, 1.0)));
	float snow = flake(at, 0.09, -0.16, 1.0) * 0.8 + flake(at, 0.055, -0.1, 7.0) * 0.5 + flake(at, 0.16, -0.27, 3.0);
	ALBEDO = mix(color, vec3(0.92, 0.95, 1.0), clamp(snow, 0.0, 1.0)) * 0.55;
}
