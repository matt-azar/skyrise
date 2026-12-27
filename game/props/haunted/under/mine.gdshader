shader_type spatial;
render_mode unshaded, shadows_disabled;
// A timbered tunnel going away behind a flat wall. With `truth` at 0 it is a
// painting of one, right from a single spot. At 1 it is there.

uniform float truth = 0.0;
varying vec3 eye;
varying vec3 spot;

float grain(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5453); }

float rough(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(i), grain(floor(i + vec2(1, 0) + 0.5)), f.x), mix(grain(floor(i + vec2(0, 1) + 0.5)), grain(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	spot = VERTEX;
}

void fragment() {
	vec3 from = mix(vec3(0.0, 0.62, 2.6), eye, truth);
	vec3 way = normalize(spot - from);
	vec2 wall = vec2(0.85, 1.025);
	vec2 reach = (sign(way.xy) * wall - spot.xy) / (way.xy + sign(way.xy) * 1e-5);
	float far = min(reach.x, reach.y);
	float deep = min(-way.z * far, 46.0);
	vec3 at = spot + way * far;
	vec2 skin = reach.x < reach.y ? vec2(at.y, deep) : vec2(at.x, deep);
	bool is_floor = reach.y <= reach.x && way.y < 0.0;
	float stone = 0.35 + 0.4 * rough(skin * 5.0) + 0.25 * rough(skin * 17.0);
	vec3 color = vec3(0.3, 0.24, 0.19) * stone;
	float frame = step(abs(mod(deep, 2.0) - 0.2), 0.12);
	color = mix(color, vec3(0.42, 0.28, 0.15) * (0.7 + 0.5 * rough(skin * vec2(2.0, 40.0))), is_floor ? frame * 0.8 : frame);
	if (is_floor) { // Rails.
		float rail = step(abs(abs(at.x) - 0.24), 0.022);
		color = mix(color, vec3(0.3, 0.32, 0.36), rail);
	}
	float hang = mod(deep, 6.0) - 3.0; // A lamp on every third frame.
	float glow = 1.1 / (0.7 + hang * hang) * (0.7 + 0.3 * at.y);
	vec3 lit = color * (vec3(0.1, 0.12, 0.17) + vec3(1.0, 0.66, 0.34) * glow * 1.4);
	lit = mix(lit, vec3(0.012, 0.014, 0.02), 1.0 - exp(-deep / 11.0));
	// Somebody with a light, a long way in, only when it is there.
	float walk = 30.0 + 9.0 * sin(TIME * 0.11);
	vec2 seen = (from + way * ((walk + from.z) / max(-way.z, 0.01))).xy - vec2(0.18 * sin(TIME * 1.9) * 0.3, -0.25 + 0.03 * abs(sin(TIME * 2.4)));
	lit += vec3(1.0, 0.8, 0.5) * truth * 0.02 / (0.01 + dot(seen, seen));
	// Brush marks and cracks.
	float strokes = rough(spot.xy * vec2(55.0, 9.0)) * 0.35 + 0.8;
	float crack = smoothstep(0.03, 0.0, abs(rough(spot.xy * 3.1) - 0.5)) * 0.4;
	ALBEDO = lit * mix(strokes - crack, 1.0, truth) * mix(vec3(0.95, 0.9, 0.75), vec3(1.0), truth);
}
