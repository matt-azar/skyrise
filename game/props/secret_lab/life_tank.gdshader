shader_type spatial;
render_mode cull_back;
// A tank of something, painted on the front of a solid block, with a little depth.
// `kind`: 0 green water with bubbles, 1 small lights that gather, 2 slow snow.

uniform int kind = 0;
uniform vec2 size = vec2(0.5, 0.36);
uniform vec2 finger = vec2(0.0);
uniform float gather = 0.0;
uniform float stir = 0.0;
uniform float air = 1.0;
uniform float clock = 0.0;

varying vec3 on;
varying vec3 way;

float dice(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

float cloud(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(dice(cell), dice(floor(cell + vec2(1, 0) + 0.5)), part.x), mix(dice(floor(cell + vec2(0, 1) + 0.5)), dice(floor(cell + vec2(1, 1) + 0.5)), part.x), part.y);
}

void vertex() {
	on = VERTEX;
	way = VERTEX - (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec3 look = normalize(way);
	vec2 lean = look.xy / max(-look.z, 0.3);
	vec2 far = on.xy + lean * 0.2; // On the back wall
	float low = on.y / size.y + 0.5;
	vec3 seen;
	vec3 glow = vec3(0.0);
	if (kind == 0) {
		float weed = smoothstep(0.02, -0.02, far.y + size.y * 0.5 - 0.26 * cloud(vec2(far.x * 34.0 + 0.6 * sin(clock + far.y * 14.0), 1.0)));
		seen = mix(vec3(0.24, 0.42, 0.2), vec3(0.5, 0.66, 0.36), low);
		seen = mix(seen, vec3(0.09, 0.2, 0.08), weed * 0.85);
		for (int i = 0; i < 3; i++) { // Bubbles, in three layers
			vec2 at = on.xy + lean * (0.03 + 0.06 * float(i));
			at.x += 0.006 * sin(at.y * 40.0 + clock * 3.0);
			float lane = floor(at.x * 22.0) + float(i) * 17.0;
			vec2 cell = vec2(fract(at.x * 22.0) - 0.5, fract(at.y * 7.0 - clock * (0.5 + 0.4 * dice(vec2(lane, 2.0))) + dice(vec2(lane, 5.0))) - 0.5);
			float here = step(0.55, dice(vec2(lane, 9.0))) * air;
			float r = length(cell * vec2(1.0, 3.1));
			seen += here * (smoothstep(0.24, 0.2, r) - smoothstep(0.19, 0.12, r) * 0.75) * 0.5;
		}
	} else if (kind == 1) {
		seen = mix(vec3(0.02, 0.03, 0.05), vec3(0.05, 0.08, 0.13), low);
		for (int i = 0; i < 16; i++) {
			float n = float(i);
			vec2 home = vec2(sin(n * 2.4 + clock * (0.15 + 0.05 * dice(vec2(n, 1.0)))), cos(n * 3.7 + clock * 0.21)) * size * vec2(0.42, 0.4);
			vec2 near = finger + 0.055 * vec2(sin(n * 2.4 + clock * 1.6), cos(n * 1.9 + clock * 1.3));
			vec2 at = mix(home, near, gather * (0.55 + 0.45 * dice(vec2(n, 3.0))));
			float deep = 0.14 * dice(vec2(n, 7.0)) * (1.0 - gather);
			float off = length(on.xy + lean * deep - at);
			glow += mix(vec3(0.35, 0.85, 0.8), vec3(0.95, 0.85, 0.5), dice(vec2(n, 4.0))) * (exp(-off * off * 26000.0) * 1.8 + exp(-off * off * 1800.0) * 0.14);
		}
	} else {
		seen = mix(vec3(0.62, 0.68, 0.72), vec3(0.36, 0.43, 0.5), low);
		float hill = -size.y * 0.5 + 0.055 + 0.03 * sin(far.x * 14.0) + 0.015 * sin(far.x * 31.0);
		seen = mix(seen, vec3(0.86, 0.89, 0.9), smoothstep(0.004, -0.004, far.y - hill));
		float house = step(abs(far.x - 0.07), 0.022) * step(abs(far.y - hill - 0.012), 0.016);
		seen = mix(seen, vec3(0.2, 0.17, 0.17), house);
		glow += vec3(1.0, 0.7, 0.3) * step(abs(far.x - 0.075), 0.005) * step(abs(far.y - hill - 0.014), 0.005);
		for (int i = 0; i < 4; i++) {
			float n = float(i);
			vec2 at = on.xy + lean * (0.02 + 0.045 * n);
			at += stir * 0.05 * vec2(sin(at.y * 18.0 + clock * 4.0), cos(at.x * 20.0 + clock * 3.0));
			at.y += clock * (0.022 + 0.005 * n);
			at.x += 0.006 * sin(clock * 0.7 + at.y * 30.0 + n);
			vec2 grid = at * (46.0 - n * 5.0) + n * 13.7;
			vec2 off = fract(grid) - 0.5 - 0.6 * (vec2(dice(floor(grid)), dice(floor(grid) + 4.0)) - 0.5);
			seen = mix(seen, vec3(0.97), smoothstep(0.17, 0.1, length(off)) * step(0.72 - 0.35 * stir, dice(floor(grid) + 8.0)));
		}
	}
	float edge = smoothstep(0.0, 0.012, size.x * 0.5 - abs(on.x)) * smoothstep(0.0, 0.012, size.y * 0.5 - abs(on.y));
	ALBEDO = seen * (0.45 + 0.55 * edge) * 0.7;
	EMISSION = seen * 0.22 + glow;
	ROUGHNESS = 0.06;
	SPECULAR = 0.5;
}
