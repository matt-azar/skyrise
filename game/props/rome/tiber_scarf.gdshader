shader_type spatial;
render_mode cull_disabled;
// Caesar's scarf on an image. `fall` pulls it off, forward and down into a heap at `heap`.
uniform float fall : hint_range(0.0, 1.0) = 0.0;
uniform vec3 heap = vec3(0.1, -0.5, 0.95);
uniform float size = 1.0;
varying float shade;

float jag(float x) {
	return abs(fract(x) * 2.0 - 1.0);
}

void vertex() {
	vec3 at = VERTEX;
	float late = clamp(fall * 1.6 - (UV.y > 0.5 ? 0.0 : at.y * 0.35), 0.0, 1.0);
	float part = smoothstep(0.0, 1.0, late);
	float around = UV.x * TAU * 2.0 + at.y * 5.0 + UV.y * 2.0;
	float far = 0.10 + 0.13 * jag(UV.x * 5.0 + at.y * 3.1);
	vec3 low = heap + size * vec3(cos(around) * far * 1.35, 0.012 + 0.085 * jag(UV.x * 23.0 + at.y * 9.0) * (1.0 - far * 2.6), sin(around) * far);
	VERTEX = mix(at, low, part) + vec3(0.0, 0.16, 0.30) * size * sin(part * PI);
	shade = mix(1.0, 0.75 + 0.35 * jag(UV.x * 23.0 + at.y * 9.0), part);
}

void fragment() {
	vec3 flat_way = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)) + VIEW * 1e-12);
	flat_way *= sign(dot(flat_way, VIEW));
	NORMAL = normalize(mix(FRONT_FACING ? NORMAL : -NORMAL, flat_way, smoothstep(0.0, 0.3, fall)));
	ALBEDO = vec3(0.30, 0.016, 0.022) * shade * (0.75 + 0.45 * pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0));
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
