shader_type spatial;
// Water that something soft left on the floor. UV is across, and meters along.
render_mode depth_draw_never, shadows_disabled;

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(grain(i), grain(floor(i + vec2(1.0, 0.0) + 0.5)), f.x), mix(grain(floor(i + vec2(0.0, 1.0) + 0.5)), grain(floor(i + vec2(1.0, 1.0) + 0.5)), f.x), f.y);
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 0.6, UV.y);
	float wander = (cloud(vec2(p.y * 1.7, 3.0)) - 0.5) * 0.2;
	float half_wide = 0.07 + 0.1 * cloud(vec2(p.y * 2.6, 9.0));
	float body = smoothstep(half_wide, half_wide - 0.035, abs(p.x - wander) + (cloud(p * 26.0) - 0.5) * 0.05);
	body *= smoothstep(0.22, 0.42, cloud(p * vec2(9.0, 3.0) + 20.0) + 0.16);
	// Rings where suckers pressed, to one side and then the other.
	float number = floor(p.y / 0.055);
	vec2 cup = vec2(p.x - wander - (0.14 + 0.03 * sin(number * 0.7)) * (mod(floor(number / 7.0), 2.0) * 2.0 - 1.0), fract(p.y / 0.055) * 0.055 - 0.0275);
	float size = 0.016 + 0.006 * sin(number * 0.45);
	float ring = smoothstep(0.005, 0.002, abs(length(cup) - size)) * step(0.3, grain(vec2(floor(number / 7.0), 4.0)));
	float wet = max(body, ring * 0.8) * smoothstep(0.0, 0.05, UV2.x + (cloud(p * 18.0) - 0.5) * 0.06);
	ALBEDO = vec3(0.01, 0.014, 0.016);
	ROUGHNESS = 0.04;
	SPECULAR = 0.7;
	NORMAL = normalize(NORMAL + 0.06 * vec3(cloud(p * 40.0) - 0.5, 0.0, cloud(p * 40.0 + 7.0) - 0.5) * wet);
	ALPHA = wet * 0.55;
}
