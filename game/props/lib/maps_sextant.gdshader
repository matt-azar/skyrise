shader_type canvas_item;
// The eyepiece of a sextant: a round view, dark around it. The city shows through the
// glass, and its half mirror lays over it the lights that the arm brings down.

uniform vec2 star = vec2(9.0); // From the middle, in heights of the picture, downward.
uniform vec2 roof = vec2(9.0);
uniform float lined_up = 0.0;

const vec3 STAR = vec3(0.87, 0.91, 1.0);
const vec3 LAMP = vec3(1.0, 0.3, 0.2);

void fragment() {
	float wide = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 at = (UV - 0.5) * vec2(wide, 1.0);
	float r = length(at);
	float shut = smoothstep(0.415, 0.425, r);
	float open = 1.0 - shut;

	vec2 off = at - star;
	float d = length(off);
	float rays = max(exp(-abs(off.x) * 420.0), exp(-abs(off.y) * 420.0));
	float shine = exp(-d * d * 42000.0) + 0.5 * exp(-d * 80.0) * (0.35 + 0.65 * rays);
	vec3 lit = STAR * min(shine, 1.0);
	float cover = min(shine, 1.0);

	// The roof: its lamp, and a pale edge under it that sits on the line when it is measured.
	off = at - roof;
	d = length(off);
	shine = min(exp(-d * d * 60000.0) + 0.4 * exp(-d * 75.0), 1.0);
	float edge = (1.0 - smoothstep(0.0008, 0.0018, abs(off.y - 0.004))) * (1.0 - smoothstep(0.03, 0.05, abs(off.x))) * 0.6;
	lit += LAMP * shine + vec3(0.9, 0.7, 0.6) * edge;
	cover = max(cover, max(shine, edge));

	// The level line, broken at the middle, where the light goes, and a short upright there.
	float gap = smoothstep(0.012, 0.016, abs(at.x));
	float level = (1.0 - smoothstep(0.0007, 0.0016, abs(at.y))) * gap;
	float upright = (1.0 - smoothstep(0.0007, 0.0016, abs(at.x))) * smoothstep(0.018, 0.022, abs(at.y)) * (1.0 - smoothstep(0.05, 0.054, abs(at.y)));
	float marks = max(level, upright) * mix(0.6, 1.0, lined_up);
	lit += mix(vec3(0.95, 0.75, 0.4), vec3(0.5, 1.0, 0.6), lined_up) * marks;
	cover = max(cover, marks);

	float rim = smoothstep(0.413, 0.417, r) * (1.0 - smoothstep(0.423, 0.429, r));
	vec3 brass = vec3(0.62, 0.45, 0.2) * (0.6 + 0.4 * at.y / -0.42);
	// A tinted glass darkens the city a little, so the lights stand out.
	COLOR = vec4(mix(lit * open, brass, rim), clamp(max(max(shut, rim), max(cover * open, 0.3 * open)), 0.0, 1.0));
}
