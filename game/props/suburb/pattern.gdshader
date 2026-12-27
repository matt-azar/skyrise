shader_type spatial;
// Wallpaper, kitchen floor and beadboard, drawn by place.

uniform int kind = 0; // 0 stripes and sprigs, 1 checkered floor, 2 beadboard, 3 stars, 4 bathroom tile, 5 carpet, 6 plain paint
uniform vec3 ground : source_color = vec3(0.9);
uniform vec3 figure : source_color = vec3(0.6);
uniform vec3 accent : source_color = vec3(0.4);
uniform float roughness = 0.8;

varying vec3 at;
varying vec3 side;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = abs(normalize(mat3(MODEL_MATRIX) * NORMAL));
}

float leaf(vec2 p, vec2 middle, float turn, vec2 size) {
	p -= middle;
	p = vec2(p.x * cos(turn) - p.y * sin(turn), p.x * sin(turn) + p.y * cos(turn)) / size;
	return length(p) - 1.0;
}

void fragment() {
	vec2 p = side.y > 0.5 ? at.xz : vec2(side.x > 0.5 ? at.z : at.x, at.y);
	float soft = fwidth(p.x) + fwidth(p.y);
	float fade = clamp(1.4 - soft * 14.0, 0.0, 1.0);
	vec3 color = ground;
	float gloss = roughness;
	if (kind == 0) {
		float band = abs(fract(p.x / 0.32) - 0.5) * 0.32;
		color = mix(color, figure, 0.32 * fade * (1.0 - smoothstep(0.0, 0.002 + soft, abs(band - 0.12) - 0.006)));
		vec2 cell = vec2(p.x / 0.32 + 0.5, p.y / 0.36);
		cell.y += 0.5 * mod(floor(cell.x), 2.0);
		vec2 q = (fract(cell) - 0.5) * vec2(0.32, 0.36);
		float d = min(leaf(q, vec2(-0.02, -0.03), 0.7, vec2(0.007, 0.026)), leaf(q, vec2(0.02, -0.035), -0.7, vec2(0.007, 0.026)));
		color = mix(color, figure, fade * (1.0 - smoothstep(0.0, 0.25 + soft * 40.0, d)));
		float petals = length(q - vec2(0.0, 0.012)) - 0.017 - 0.006 * sin(atan(q.y - 0.012, q.x) * 5.0);
		color = mix(color, accent, fade * (1.0 - smoothstep(0.0, 0.002 + soft, petals)));
	} else if (kind == 1) {
		vec2 cell = p / 0.3;
		float odd = mod(floor(cell.x) + floor(cell.y), 2.0);
		vec2 edge = 0.5 - abs(fract(cell) - 0.5);
		color = mix(ground, figure, odd);
		color = mix(color, accent, 0.5 * (1.0 - smoothstep(0.006, 0.014 + soft * 3.0, min(edge.x, edge.y))));
	} else if (kind == 2) {
		float groove = abs(fract(p.x / 0.08) - 0.5) * 0.08;
		color *= 1.0 - 0.3 * fade * (1.0 - smoothstep(0.001, 0.004 + soft, groove));
	} else if (kind == 3) {
		vec2 cell = p / 0.24;
		cell.x += 0.5 * mod(floor(cell.y), 2.0);
		vec2 q = fract(cell) - 0.5;
		float a = atan(q.y, q.x);
		float star = length(q) - 0.07 - 0.045 * pow(abs(cos(a * 2.5)), 3.0);
		color = mix(color, figure, fade * (1.0 - smoothstep(0.0, 0.02 + soft * 4.0, star)));
	} else if (kind == 5) {
		// Cut pile, still showing which way the vacuum went.
		float tuft = noise(p * 160.0) * 0.6 + noise(p * 70.0 + 5.0) * 0.4;
		float lane = step(0.5, fract(p.x / 0.68 + 0.05 * noise(p * 2.0)));
		color = mix(figure, ground, 0.35 + 0.65 * mix(0.6, tuft, fade)) * (0.94 + 0.1 * lane);
	} else if (kind == 6) {
		color *= 0.965 + 0.05 * noise(p * 3.0) + 0.02 * fade * noise(p * 90.0); // Roller marks.
	} else {
		vec2 edge = (0.5 - abs(fract(p / 0.11) - 0.5)) * 0.11;
		color = mix(figure, color, smoothstep(0.001, 0.003 + soft, min(edge.x, edge.y)));
	}
	ALBEDO = color;
	ROUGHNESS = gloss;
	SPECULAR = 0.35;
}
