shader_type spatial;
// A keno ball with its number on six sides. INSTANCE_CUSTOM.x is the number.
uniform sampler2D numbers : filter_linear_mipmap, hint_default_black;
varying flat float number;
varying vec3 way;

void vertex() {
	number = INSTANCE_CUSTOM.x;
	way = NORMAL;
}

void fragment() {
	vec3 size = abs(way);
	vec2 at = size.z >= size.x && size.z >= size.y ? vec2(way.x * sign(way.z), way.y) : size.x >= size.y ? vec2(-way.z * sign(way.x), way.y) : vec2(way.x, -way.z * sign(way.y));
	at = at * 0.72 + 0.5; // The middle of each side.
	float which = floor(number + 0.5) - 1.0;
	vec2 cell = vec2(mod(which, 10.0), floor(which / 10.0));
	float inside = step(0.02, at.x) * step(at.x, 0.98) * step(0.02, at.y) * step(at.y, 0.98);
	float ink = textureLod(numbers, (cell + vec2(at.x, 1.0 - at.y)) / vec2(10.0, 8.0), 0.0).r * inside;
	vec3 paint = which < 40.0 ? vec3(0.42, 0.02, 0.02) : vec3(0.01, 0.03, 0.12);
	ALBEDO = mix(vec3(0.82, 0.77, 0.62), paint, ink);
	EMISSION = ALBEDO * 0.22;
	ROUGHNESS = 0.4;
}
