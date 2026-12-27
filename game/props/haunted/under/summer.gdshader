shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// A square of summer sky with clouds going over, and now and then a pigeon.

varying vec2 spot;
varying vec3 eye;

float grain(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float drift(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(i), grain(floor(i + vec2(1, 0) + 0.5)), f.x), mix(grain(floor(i + vec2(0, 1) + 0.5)), grain(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	spot = VERTEX.xz;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec3 way = vec3(spot.x, 0.0, spot.y) - eye;
	vec2 high = way.xz / max(abs(way.y), 0.05) * 2.2 + vec2(TIME * 0.045, TIME * 0.02); // Far above, so it slides as you walk.
	float cloud = 0.0;
	float size = 1.0;
	for (int i = 0; i < 5; i++) {
		cloud += drift(high * size + float(i) * 7.3) / size * 0.52;
		size *= 2.1;
	}
	vec3 color = mix(vec3(0.16, 0.4, 0.85), vec3(1.0, 0.98, 0.94), smoothstep(0.5, 0.78, cloud));
	float t = fract(TIME / 9.0) * 9.0 - 1.0;
	vec2 bird = way.xz / max(abs(way.y), 0.05) - vec2(t * 1.3 - 1.0, sin(t) * 0.12);
	float wing = abs(bird.y - abs(bird.x) * (0.5 * sin(TIME * 17.0))) - 0.012 * (1.0 - abs(bird.x) * 12.0);
	color = mix(color, vec3(0.12), step(wing, 0.0) * step(abs(bird.x), 0.075));
	ALBEDO = color * 1.5;
}
