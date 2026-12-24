shader_type spatial;
// What is in the glass. Colors lie in bands from the bottom up, and the body is drawn only below the level.
render_mode blend_mix, cull_back, depth_draw_never;

uniform vec4 bands[8] : source_color; // Alpha is how much light the liquid stops.
uniform float tops[8];
uniform int count = 1;
uniform float level = 0.0;
uniform float width = 0.03;
uniform float foam = 0.0;
uniform float fizz = 0.0;
uniform bool surface = false;
uniform vec3 up = vec3(0.0, 1.0, 0.0); // Which way is up from inside the glass, so a tipped drink stays level.

varying vec3 spot;

float chance(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

void vertex() {
	spot = VERTEX;
}

void fragment() {
	float rise = level + dot(spot - vec3(0.0, level, 0.0), up);
	float y = surface ? level - 0.001 : rise;
	if (!surface && rise > level + foam) {
		discard;
	}
	vec4 here = vec4(bands[0].rgb * bands[0].a, bands[0].a);
	for (int i = 1; i < count; i++) {
		// Neighbors blur into each other a little.
		here = mix(here, vec4(bands[i].rgb * bands[i].a, bands[i].a), smoothstep(tops[i - 1] - 0.004, tops[i - 1] + 0.004, y));
	}
	here.rgb /= max(here.a, 0.001);
	float facing = abs(dot(normalize(NORMAL), VIEW));
	float thick = surface ? 1.0 : mix(0.35, 1.0, facing);
	float stops = 1.0 - exp(-here.a * 7.0 * thick);
	vec3 color = here.rgb * mix(1.25, 0.6, thick * min(here.a, 1.0));
	if (surface) { // Deep in the middle, with a bright line where it climbs the glass.
		float out_from = length(spot.xz);
		color *= mix(0.72, 1.25, out_from * out_from * out_from) + 0.5 * smoothstep(0.93, 1.0, out_from);
	}
	float around = atan(spot.x, spot.z) * 6.0;
	if (fizz > 0.0 && !surface) {
		vec2 cell = vec2(around * 1.6, (spot.y - TIME * 0.035) * 260.0);
		vec2 id = floor(cell);
		float dot_here = smoothstep(0.3, 0.12, length(fract(cell) - 0.5)) * step(1.0 - 0.16 * fizz, chance(id));
		color += dot_here * 0.5;
		stops = max(stops, dot_here * 0.5);
	}
	if (foam > 0.0) {
		float froth = surface ? 1.0 : smoothstep(level - 0.0025, level + 0.0015, rise + 0.0015 * sin(around * 3.0));
		vec2 cell = surface ? spot.xz * 420.0 : vec2(around * 5.0, spot.y * 420.0);
		vec3 cream = vec3(0.93, 0.87, 0.74) * (0.88 + 0.16 * chance(floor(cell)));
		color = mix(color, cream, froth);
		stops = mix(stops, 1.0, froth);
	}
	ALBEDO = color;
	EMISSION = color * 0.16;
	ALPHA = clamp(stops + (surface ? 0.12 : 0.03), 0.0, 1.0);
	ROUGHNESS = foam > 0.0 ? 0.6 : 0.06;
	SPECULAR = 0.5;
}
