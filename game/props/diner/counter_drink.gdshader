shader_type spatial;
// What is in a soda glass. It is solid to the eye, which draws fast and never sorts wrong:
// clear syrup and soda look deep in the middle and let light through at the edges.
render_mode cull_back;

uniform vec4 bands[6]; // Color in linear light, and how creamy it is: 0 is clear soda, 1 is milk.
uniform float tops[6]; // Height of each band, in meters.
uniform int count = 1;
uniform float level = 0.0;
uniform float foam = 0.0;
uniform float fizz = 0.0;
uniform bool surface = false;

varying vec3 spot;

float chance(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

// Little cells that look like froth.
float cells(vec2 p) {
	vec2 id = floor(p);
	vec2 at = fract(p);
	float near = 1.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 cell = vec2(float(x), float(y));
			near = min(near, length(cell + vec2(chance(id + cell), chance(id + cell + 7.7)) - at));
		}
	}
	return near;
}

void vertex() {
	spot = VERTEX;
}

void fragment() {
	float y = spot.y;
	if (!surface && y > level + foam) {
		discard;
	}
	vec4 here = bands[0];
	for (int i = 1; i < count; i++) {
		here = mix(here, bands[i], smoothstep(tops[i - 1] - 0.005, tops[i - 1] + 0.005, surface ? level : y));
	}
	float facing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float around = atan(spot.x, spot.z);
	vec3 clear = here.rgb * mix(3.4, 0.75, smoothstep(0.0, 0.75, facing));
	vec3 color = mix(clear, here.rgb, here.a);
	float glow = (1.0 - here.a) * 0.35;
	if (!surface && fizz > 0.0) {
		vec2 cell = vec2(around * 11.0, (y - TIME * 0.03) * 300.0);
		float bubble = smoothstep(0.34, 0.1, length(fract(cell) - 0.5)) * step(1.0 - 0.13 * fizz, chance(floor(cell)));
		color += bubble * vec3(0.3, 0.26, 0.2) * (1.0 - here.a);
	}
	float froth = 0.0;
	if (foam > 0.0005) {
		float edge = 0.0016 * sin(around * 9.0) + 0.001 * sin(around * 23.0);
		froth = surface ? 1.0 : smoothstep(level - 0.003, level + 0.002, y + edge);
		vec2 p = surface ? spot.xz * 24.0 : vec2(around * 11.0, y * 330.0);
		vec3 cream = mix(vec3(0.86, 0.71, 0.5), vec3(0.95, 0.9, 0.8), here.a) * (0.72 + 0.4 * smoothstep(0.05, 0.6, cells(p)));
		color = mix(color, cream, froth);
	} else if (surface) {
		color = mix(color, color * 1.7 + 0.02, smoothstep(0.86, 1.0, length(spot.xz)));
	}
	ALBEDO = color;
	EMISSION = color * mix(glow, 0.1, froth);
	ROUGHNESS = mix(mix(0.06, 0.35, here.a), 0.75, froth);
	SPECULAR = 0.5;
}
