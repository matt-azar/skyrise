shader_type canvas_item;
// What lies behind the plankton: lit water, dark water, or a city.
render_mode unshaded;

uniform int slide = 0;
uniform vec2 at = vec2(0.0); // The middle of the view, in half views.
uniform float focus = 0.0; // How far out, 0 to 1.
uniform vec3 color : source_color = vec3(0.9, 0.88, 0.75);
const float TURN = 0.506; // The streets run 29 degrees off north.

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec3 light_dot(vec2 p, vec2 gap, float seed, float s) {
	vec2 cell = round(p / gap);
	vec2 q = p - cell * gap;
	float pick = hash(cell + seed);
	vec3 tint = pick > 0.86 ? vec3(0.8, 0.95, 1.0) : vec3(1.0, 0.62, 0.22);
	return tint * exp(-dot(q, q) / (s * s)) * (0.5 + 0.5 * pick);
}

vec3 city(vec2 p) {
	p = mat2(vec2(cos(TURN), sin(TURN)), vec2(-sin(TURN), cos(TURN))) * p;
	float s = 0.0085 + focus * 0.09;
	float dim = 1.0 / (1.0 + focus * 5.0);
	vec3 sum = vec3(0.0);
	float shore = 2.05 + 0.12 * sin(p.y * 1.7) + 0.05 * sin(p.y * 5.0);
	float land = step(abs(p.x), shore);
	bool park = abs(p.x + 0.2) < 0.4 && abs(p.y - 0.95) < 0.72;
	if (park) {
		// A few lamps along paths that wander.
		vec2 q = p + vec2(0.1 * sin(p.y * 6.0), 0.07 * sin(p.x * 9.0));
		sum += light_dot(q, vec2(0.23, 0.19), 5.0, s * 0.8) * 0.5;
	} else if (land > 0.5) {
		vec2 lamp = vec2(0.4, 0.032); // Along the avenues.
		sum += light_dot(p, lamp, 1.0, s) * 1.1;
		sum += light_dot(p, vec2(0.05, 0.1), 2.0, s * 0.75) * 0.6; // Along the streets.
		// Windows, most of them dark.
		vec2 w = p / 0.0165;
		float lit = step(0.93, hash(floor(w))) * step(0.012, abs(mod(p.x + 0.2, 0.4) - 0.2)) ;
		sum += vec3(0.9, 0.8, 0.55) * lit * smoothstep(0.45, 0.2, length(fract(w) - 0.5)) * 0.35 * (1.0 - min(focus * 2.5, 1.0));
	}
	// The one road that never agreed with the others.
	float slant = p.x + 0.36 * p.y - 0.1;
	float along = p.y;
	if (!park && land > 0.5) {
		sum += light_dot(vec2(slant, along), vec2(9.0, 0.03), 3.0, s * 1.1) * 1.4;
	}
	// Two bridges.
	for (int i = 0; i < 2; i++) {
		float y = i == 0 ? -1.1 : 0.35;
		if (p.x > shore) {
			sum += light_dot(vec2(p.x, p.y - y - 0.06 * cos(p.x * 9.0)), vec2(0.045, 9.0), 4.0, s * 0.8) * vec3(0.7, 0.9, 1.0);
		}
	}
	return sum * dim * (1.0 + focus * 1.2) + vec3(0.012, 0.012, 0.02) * land;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 world = p + at;
	vec3 result = color * (1.05 - 0.25 * dot(p, p));
	if (slide == 4) {
		result = city(world);
	} else {
		float grain = hash(floor(world * 240.0)) - 0.5;
		result *= 1.0 + 0.03 * grain;
		// Fine dust on the glass, always a little out of focus.
		vec2 q = world * 4.0;
		float speck = smoothstep(0.09, 0.0, length(fract(q) - 0.2 - 0.6 * vec2(hash(floor(q)), hash(floor(q) + 9.0))));
		result *= 1.0 - 0.1 * speck * step(0.6, hash(floor(q) + 4.0));
	}
	COLOR = vec4(result, 1.0);
}
