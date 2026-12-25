shader_type spatial;
// The toys of the children's ward. Each point's color says what it looks like, its alpha
// what it is made of, and UV.x how open it is to the light. Written by
// tools/hospital/children_toys.py. The grain is seen from three sides, so it needs no UVs.

uniform sampler2D plush : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wool : repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 at;
varying vec3 way;

void vertex() {
	at = VERTEX;
	way = NORMAL;
}

vec3 slope(sampler2D grain, float size, float depth, out float shade) {
	vec3 w = pow(abs(normalize(way)), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 x = texture(grain, at.zy * vec2(1.0, -1.0) * size).rgb;
	vec3 y = texture(grain, at.xz * size).rgb;
	vec3 z = texture(grain, at.xy * vec2(1.0, -1.0) * size).rgb;
	shade = x.b * w.x + y.b * w.y + z.b * w.z;
	vec2 a = (x.rg - 0.5) * w.x;
	vec2 b = (y.rg - 0.5) * w.y;
	vec2 c = (z.rg - 0.5) * w.z;
	return (vec3(0.0, a.y, a.x) + vec3(b.x, 0.0, -b.y) + vec3(c, 0.0)) * depth;
}

void fragment() {
	vec3 paint = pow(COLOR.rgb, vec3(2.2));
	float kind = COLOR.a;
	float shade = 0.5;
	vec3 lean = vec3(0.0);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	if (kind < 0.1) { // Plush
		lean = slope(plush, 11.0, 1.7, shade);
		paint *= 0.62 + 0.76 * shade;
		RIM = 0.55;
		RIM_TINT = 0.7;
	} else if (kind < 0.3) { // Wool
		lean = slope(wool, 13.0, 1.5, shade);
		paint *= 0.45 + 0.75 * shade;
		RIM = 0.3;
		RIM_TINT = 0.7;
	} else if (kind < 0.5) { // Felt
		lean = slope(plush, 30.0, 0.5, shade);
		paint *= 0.85 + 0.3 * shade;
	} else if (kind < 0.7) { // Painted wood
		ROUGHNESS = 0.42;
		SPECULAR = 0.4;
	} else if (kind < 0.9) { // Metal
		ROUGHNESS = 0.3;
		METALLIC = 0.85;
		SPECULAR = 0.5;
	} else { // Glass eyes, printed tin, enamel
		ROUGHNESS = 0.14;
		SPECULAR = 0.5;
	}
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(lean, 0.0)).xyz);
	ALBEDO = paint * mix(0.55, 1.0, UV.x);
}
