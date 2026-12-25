shader_type spatial;
// Colored glass with something in it, solid to draw and lit as if from behind.
// The instance's color is the glass, and its custom data is: how brightly the light
// behind comes through, how full it is, 1 for a printed label or 2 for a blank one, and
// a number to vary the print.

uniform vec2 paper = vec2(0.035, 0.105); // The label's lower and upper edge.
uniform float wraps = 0.75; // How far round it goes to each side, in radians.
uniform float tall = 0.2;
uniform float stopper = 10.0; // Cork from here up.

varying vec3 at;
varying vec3 out_way;
varying flat vec4 tint;
varying flat vec4 about;

void vertex() {
	at = VERTEX;
	out_way = NORMAL;
	tint = COLOR;
	about = INSTANCE_CUSTOM;
}

void fragment() {
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float level = tall * about.y;
	float liquid = 1.0 - smoothstep(level - 0.001, level + 0.001, at.y);
	vec3 glass = mix(tint.rgb * tint.rgb * 0.7 + tint.rgb * 0.1, tint.rgb * 0.8, liquid);
	float through = mix(0.22, 1.0, pow(face, 1.4)); // Dark at the edges, as thick glass is.
	through += 0.55 * smoothstep(0.86, 1.0, face) * liquid;
	float meniscus = 1.0 - smoothstep(0.0, 0.0022, abs(at.y - level));
	vec3 light = glass * through * (0.06 + 1.05 * about.x) + glass * meniscus * 0.35 * (0.3 + about.x);
	ALBEDO = glass * mix(0.3, 0.75, face);
	ROUGHNESS = 0.07;
	SPECULAR = 0.6;
	float round_way = atan(out_way.x, out_way.z);
	if (at.y > stopper) {
		ALBEDO = vec3(0.42, 0.26, 0.13);
		ROUGHNESS = 0.85;
		light = vec3(0.0);
	} else if (about.z > 0.5 && at.y > paper.x && at.y < paper.y && abs(round_way) < wraps && out_way.z > 0.2) {
		vec2 spot = vec2(round_way / wraps, (at.y - paper.x) / (paper.y - paper.x));
		vec3 sheet = vec3(0.80, 0.73, 0.57);
		float rim = max(abs(spot.x) - 0.86, abs(spot.y - 0.5) * 2.0 - 0.8);
		float border = step(0.0, rim) * step(rim, 0.07);
		sheet = mix(sheet, vec3(0.01, 0.03, 0.21), border);
		if (about.z < 1.5) { // Print too small to read.
			float row = floor(spot.y * 7.0);
			float wide = 0.35 + 0.35 * fract(sin(row * 12.9 + about.w * 78.2) * 437.5);
			float ink = step(abs(fract(spot.y * 7.0) - 0.5), row == 4.0 ? 0.36 : 0.2) * step(abs(spot.x), wide) * step(1.0, row) * step(row, 5.0);
			ink *= step(0.25, fract(spot.x * 9.0 + row * 0.37));
			sheet = mix(sheet, vec3(0.05, 0.045, 0.04), ink * 0.85);
		}
		ALBEDO = sheet;
		ROUGHNESS = 0.9;
		SPECULAR = 0.2;
		light = sheet * 0.12 * about.x;
	}
	EMISSION = light;
}
