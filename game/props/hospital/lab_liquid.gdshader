shader_type spatial;
render_mode cull_disabled;
// A liquid that fills its glass up to `level`, in meters from the bottom. The far
// side of the glass, seen over the edge, stands for the flat surface.

uniform vec4 color : source_color = vec4(0.4, 0.1, 0.5, 1.0);
uniform float level = 0.05;
uniform float boil = 0.0; // 0 still, 1 a rolling boil.
uniform float foam = 0.0; // Meters of froth on top.
uniform float glow = 0.22;

varying vec3 spot;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

void vertex() {
	spot = VERTEX;
}

void fragment() {
	float wave = boil * 0.0022 * (sin(spot.x * 210.0 + TIME * 13.0) + sin(spot.z * 260.0 - TIME * 17.0));
	if (spot.y > level + foam + wave) {
		discard;
	}
	vec3 c = color.rgb;
	float shine = 0.06;
	float froth = smoothstep(level - 0.002, level + 0.001, spot.y) * step(0.0005, foam);
	if (!FRONT_FACING) {
		NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		c = mix(c * 1.15, vec3(1.0), 0.12);
		froth = step(0.0005, foam);
	} else {
		float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		c *= mix(1.25, 0.72, facing);
		float round_it = atan(spot.x, spot.z) * 7.0;
		vec2 p = vec2(round_it, spot.y * 230.0 - TIME * (3.0 + 16.0 * boil));
		vec2 cell = floor(p);
		float seen = step(1.0 - 0.45 * boil, hash(cell));
		float d = length(fract(p) - 0.5 - (vec2(hash(cell + 7.0), hash(cell + 19.0)) - 0.5) * 0.3);
		c += seen * (smoothstep(0.32, 0.2, d) * 0.35 - smoothstep(0.2, 0.08, d) * 0.15);
		c += 0.25 * smoothstep(0.0025, 0.0, abs(spot.y - level - wave)) * step(foam, 0.0005);
	}
	vec2 bubble = vec2(atan(spot.x, spot.z) * 9.0, spot.y * 260.0);
	vec3 white = mix(c, vec3(0.97, 0.95, 0.93), 0.72) * (0.84 + 0.2 * hash(floor(bubble)));
	c = mix(c, white, froth);
	shine = mix(shine, 0.6, froth);
	ALBEDO = c;
	ROUGHNESS = shine;
	EMISSION = c * glow;
}
