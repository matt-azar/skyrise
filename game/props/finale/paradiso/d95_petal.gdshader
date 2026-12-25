shader_type spatial;
// A petal of the white rose, with its rows of seats. All are one flat grid that is bent here.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "d95.gdshaderinc"

varying vec3 at;
varying vec3 facing;
varying flat vec4 mine; // Where it is on the spiral, its turn, how many rows, seed.
varying flat float lit;

void vertex() {
	mine = INSTANCE_CUSTOM;
	float u = UV.x * 2.0 - 1.0;
	float v = UV.y;
	at = petal_at(mine.x, mine.y, u, v);
	vec3 along = petal_at(mine.x, mine.y, u + 0.03, v) - petal_at(mine.x, mine.y, u - 0.03, v);
	vec3 up = petal_at(mine.x, mine.y, u, min(v + 0.03, 1.0)) - petal_at(mine.x, mine.y, u, max(v - 0.03, 0.0));
	facing = normalize(cross(up, along) + vec3(1e-12));
	facing *= sign(dot(facing, MIDDLE + vec3(0.0, at.y * 0.4 + 20.0, 0.0) - at));
	lit = petal_light(mine.x);
	VERTEX = at;
	NORMAL = facing;
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	if (is_through(at, eye)) {
		discard;
	}
	float u = UV.x * 2.0 - 1.0;
	float v = UV.y;
	float h = height_on(u, v);
	float far = distance(eye, at);
	float fine = clamp(1.7 - far / 80.0, 0.0, 1.0);
	float turned = max(dot(normalize(facing), normalize(HEART - at)), 0.0);
	float edge = max(smoothstep(0.84, 1.0, v), smoothstep(0.84, 1.0, abs(u)) * smoothstep(0.3, 0.55, h));
	vec3 color = petal_color(mine.x, u, h, turned, edge * edge, beams(at), far);
	// The curled lip throws a thin soft shade on its own petal.
	color *= 1.0 - vec3(0.42, 0.36, 0.2) * smoothstep(0.72, 0.83, v) * smoothstep(0.93, 0.85, v) * (1.0 - dissolved(mine.x, far));
	// Veins that spread toward the lip, as fine as in silk.
	float fan = u * (15.0 - 4.0 * v) + 0.5 * cloud(vec2(u * 7.0, v * 4.0 + mine.w * 9.0));
	float vein = smoothstep(0.0, 0.22, abs(fract(fan) - 0.5));
	float silk = cloud(vec2(u * 150.0, v * 5.0 + mine.w * 31.0));
	color *= 1.0 + ((vein - 1.0) * 0.07 + (silk - 0.5) * 0.09) * fine;
	// The rows: a clean bright step for each, with a soft shade under it, that follow the petal round.
	float rows = mine.z;
	float row = (v - 0.50) / (0.29 / rows);
	float seats = smoothstep(-0.5, 0.0, row) * smoothstep(rows + 0.1, rows - 0.1, row) * smoothstep(0.86, 0.76, abs(u)) * (1.0 - dissolved(mine.x, far)) * seated(mine.x);
	float part = fract(row);
	color *= mix(vec3(1.0), mix(vec3(0.62, 0.62, 0.78), vec3(1.05), smoothstep(0.0, 0.6, part)), seats * 0.8);
	color += vec3(0.5, 0.38, 0.22) * smoothstep(0.80, 0.90, part) * smoothstep(1.0, 0.95, part) * seats * 0.7 * fine;
	// The light withdraws: it warms, sinks, and leaves a petal to the night.
	vec3 night = LAPIS * (0.05 + 0.13 * h * turned + (0.28 + 0.5 * h * turned) * glory);
	vec3 ember = color * mix(vec3(0.5, 0.2, 0.06), vec3(1.0), smoothstep(0.25, 0.9, lit));
	ALBEDO = mix(night, ember, lit * lit);
}
