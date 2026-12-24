shader_type spatial;
// Model tower blocks. Every window is painted on, and some are lit from behind.
// The instance's color is its stone, and its custom data is a seed and how many
// windows are lit.

uniform float power = 1.0;

varying vec3 at;
varying vec3 way;
varying flat vec3 size;
varying flat vec4 kind;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	at = (VERTEX + 0.5) * size;
	way = abs(NORMAL);
	kind = INSTANCE_CUSTOM;
}

void fragment() {
	const vec2 CELL = vec2(0.0235, 0.034);
	vec3 stone = COLOR.rgb;
	float side = step(0.5, way.x);
	float across = mix(at.x, at.z, side);
	float wide = mix(size.x, size.z, side);
	float columns = max(floor((wide - 0.012) / CELL.x), 1.0);
	float rows = max(floor((size.y - 0.02) / CELL.y), 1.0);
	vec2 spot = vec2((across - (wide - columns * CELL.x) * 0.5) / CELL.x, (at.y - 0.008) / CELL.y);
	vec2 cell = floor(spot);
	vec2 in_cell = fract(spot);
	float inside = step(0.0, cell.x) * step(cell.x, columns - 1.0) * step(0.0, cell.y) * step(cell.y, rows - 1.0) * step(way.y, 0.5);
	vec2 soft = fwidth(spot) * 0.7;
	vec2 pane = smoothstep(vec2(0.24, 0.2) - soft, vec2(0.24, 0.2) + soft, in_cell) * smoothstep(vec2(0.24, 0.24) - soft, vec2(0.24, 0.24) + soft, 1.0 - in_cell);
	float window = pane.x * pane.y * inside;
	float luck = hash(cell + kind.r * 91.0 + side * 17.0 + step(0.0, NORMAL.x + NORMAL.z) * 5.0);
	float lit = step(luck, kind.g) * power;
	float sash = 1.0 - smoothstep(0.03, 0.05, abs(in_cell.y - 0.5));
	vec3 warm = mix(vec3(1.0, 0.55, 0.2), vec3(1.0, 0.8, 0.48), hash(cell.yx + kind.r * 13.0));
	// Brush marks, soot low down and pale piers between the windows.
	float brush = hash(floor(vec2(across * 260.0, at.y * 22.0)) + kind.r) * 0.12;
	float pier = smoothstep(0.36, 0.5, abs(in_cell.x - 0.5)) * inside * 0.14;
	stone *= 0.86 + brush + pier;
	ALBEDO = mix(stone, vec3(0.018, 0.024, 0.032), window * (1.0 - lit * 0.5));
	EMISSION = warm * window * lit * (1.0 - sash * 0.6) * (0.55 + 0.9 * luck / max(kind.g, 0.01));
	ROUGHNESS = mix(0.88, 0.25, window);
	SPECULAR = 0.35;
}
