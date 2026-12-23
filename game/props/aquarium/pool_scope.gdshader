shader_type spatial;
// The two round tubes and the waterfall of the listening set. `kind` picks one.
render_mode unshaded, shadows_disabled;

uniform int kind = 0; // 0 bearing, 1 the wave, 2 the waterfall, 3 the band scale.
uniform float power = 1.0;
uniform float beam = 0.0; // Radians, clockwise from north.
uniform vec4 marks[10]; // Bearing, distance from the middle, strength.
uniform float under = 0.0; // Something straight below.
uniform float level = 0.0;
uniform float pitch = 6.0;
uniform float rough_wave = 0.5;
uniform float band = 0.5; // 0 to 1 along the scale.
uniform sampler2D fall : filter_linear, repeat_enable, hint_default_black;
uniform float newest = 0.0;

const vec3 GREEN = vec3(0.32, 1.0, 0.52);

float line(float d, float wide) {
	return exp(-d * d / (wide * wide));
}

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float r = length(p);
	vec3 light = vec3(0.0);
	if (kind == 0) {
		float a = atan(p.x, p.y);
		float grid = line(r - 0.33, 0.006) + line(r - 0.63, 0.006) + line(r - 0.93, 0.008);
		grid += (line(p.x, 0.005) + line(p.y, 0.005)) * step(r, 0.93) * 0.6;
		float tick = abs(fract(a / TAU * 36.0 + 0.5) - 0.5) / 36.0 * TAU * r;
		grid += line(tick, 0.005) * step(0.86, r) * step(r, 0.93);
		light += GREEN * grid * 0.16;
		// The sweep, and what it has just passed.
		float sweep = mod(TIME * 1.1, TAU);
		float behind = mod(sweep - a, TAU);
		light += GREEN * exp(-behind * 2.4) * 0.16 * step(r, 0.93);
		light += GREEN * line(behind * r, 0.012) * 0.5 * step(r, 0.93);
		for (int i = 0; i < 10; i++) {
			if (marks[i].z > 0.0) {
				vec2 at = vec2(sin(marks[i].x), cos(marks[i].x)) * marks[i].y;
				float passed = mod(sweep - marks[i].x, TAU);
				float d = length((p - at) * vec2(1.0, 1.0));
				light += vec3(0.7, 1.0, 0.75) * line(d, 0.045) * marks[i].z * (0.25 + 1.6 * exp(-passed * 0.8));
			}
		}
		// Where the microphones point.
		float off = abs(mod(a - beam + PI, TAU) - PI);
		light += vec3(1.0, 0.72, 0.3) * line(off * r, 0.009) * 0.85 * step(r, 0.96);
		light += vec3(1.0, 0.72, 0.3) * smoothstep(0.16, 0.0, off) * 0.09 * step(r, 0.93);
		light += vec3(0.8, 1.0, 0.8) * line(r, 0.10 + 0.05 * under) * under * 1.4;
		light += vec3(0.6, 1.0, 0.7) * line(r - fract(TIME * 0.31) * 0.5, 0.02) * under * 0.35 * (1.0 - fract(TIME * 0.31));
	} else if (kind == 1) {
		float grid = line(fract(p.x * 4.0 + 0.5) - 0.5, 0.025) + line(fract(p.y * 4.0 + 0.5) - 0.5, 0.025);
		light += GREEN * grid * 0.09;
		float x = p.x * pitch;
		float t = TIME * 5.0;
		float wave = sin(x * 3.0 + t) * 0.6 + sin(x * 5.3 - t * 1.4) * 0.3 * rough_wave + sin(x * 11.0 + t * 2.1) * 0.25 * rough_wave;
		float hiss = (grain(vec2(floor(p.x * 90.0), floor(TIME * 24.0))) - 0.5) * 0.09;
		float y = wave * level * 0.62 * (1.0 - p.x * p.x * 0.5) + hiss;
		float slope = abs(dFdx(y)) / max(abs(dFdx(p.x)), 0.0001);
		float d = abs(p.y - y) / sqrt(1.0 + slope * slope);
		light += GREEN * (line(d, 0.013) * 1.5 + line(d, 0.06) * 0.25);
	} else if (kind == 2) {
		float v = fract(newest - UV.y);
		float s = texture(fall, vec2(UV.x, v)).r;
		light = mix(vec3(0.0, 0.05, 0.035), vec3(0.05, 0.55, 0.3), smoothstep(0.02, 0.4, s));
		light = mix(light, vec3(1.0, 0.85, 0.35), smoothstep(0.35, 0.8, s));
		light = mix(light, vec3(1.0, 0.98, 0.9), smoothstep(0.8, 1.0, s));
		light *= 0.95 - 0.35 * UV.y;
		light += vec3(1.0, 0.6, 0.2) * line(UV.x - band, 0.0022) * 0.7;
		light += vec3(1.0, 0.6, 0.2) * smoothstep(0.055, 0.0, abs(UV.x - band)) * 0.05;
		r = max(abs(p.x), abs(p.y)) * 0.97;
	} else {
		float decade = UV.x * 9.64; // Octaves from 20 hertz.
		float tick = abs(fract(decade * 2.0 + 0.5) - 0.5) / 19.3;
		float tall = abs(fract(decade + 0.5) - 0.5) * 2.0 < 0.26 ? 0.5 : 0.3;
		light = vec3(1.0, 0.78, 0.45) * 0.42;
		light = mix(light, vec3(0.08, 0.05, 0.03), line(tick, 0.0011) * step(UV.y, tall));
		light = mix(light, vec3(0.75, 0.05, 0.03), smoothstep(0.004, 0.0025, abs(UV.x - band)));
		r = 0.0;
	}
	if (kind < 2 && r > 1.0) {
		discard;
	}
	light *= power;
	// Curved glass: a dull face, a soft window in it, dark at the edge.
	vec3 glass = vec3(0.012, 0.022, 0.018);
	glass += vec3(0.05, 0.07, 0.075) * smoothstep(0.35, 0.0, abs(p.x + p.y * 0.3 + 0.45)) * smoothstep(0.1, 0.9, p.y + 0.2) * step(float(kind), 2.5);
	light *= 0.93 + 0.07 * sin(FRAGCOORD.y * 1.6);
	ALBEDO = (light + glass) * (1.0 - smoothstep(0.96, 1.0, r));
}
