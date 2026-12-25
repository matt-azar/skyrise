shader_type sky;
// The sky over the rose: lapis laid on with a brush, stars of gold leaf, and the morning star
// with circles round it, as Giovanni di Paolo drew the heavens.

uniform vec3 star_at = vec3(0.0, 0.609, -0.793); // The heart of the figure in the air, seen from the instrument.
uniform float bright = 1.0;

float luck(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(luck(i), luck(i + vec2(1, 0)), f.x), mix(luck(i + vec2(0, 1)), luck(i + vec2(1, 1)), f.x), f.y);
}

float painted(vec2 p, float size, float points, float lean) {
	float a = atan(p.x, p.y) + lean;
	float r = length(p) / size;
	float arm = mix(0.34, 1.0, pow(abs(cos(a * points * 0.5)), 3.5));
	return smoothstep(arm + 0.04, arm - 0.16, r);
}

vec3 stars(vec2 q, float cells, float least) {
	vec2 cell = floor(q * cells);
	float chance = luck(cell);
	if (chance < least) return vec3(0.0);
	vec2 off = vec2(luck(cell + 3.1), luck(cell + 7.7)) - 0.5;
	vec2 p = fract(q * cells) - 0.5 - off * 0.5;
	float size = mix(0.08, 0.27, pow(luck(cell + 11.0), 2.0));
	float one = painted(p, size, chance > 0.86 ? 8.0 : 6.0, off.x);
	return mix(vec3(1.0, 0.48, 0.13), vec3(1.0, 0.72, 0.36), luck(cell + 5.0)) * one * mix(0.55, 1.2, luck(cell + 2.0));
}

void sky() {
	vec3 way = EYEDIR;
	vec2 q = way.xz / (1.0 + max(way.y, -0.5));
	float up = clamp(way.y, 0.0, 1.0);
	vec3 zenith = vec3(0.006, 0.018, 0.105);
	vec3 middle = vec3(0.012, 0.040, 0.235);
	vec3 low = vec3(0.16, 0.075, 0.30);
	vec3 color = mix(low, middle, smoothstep(0.05, 0.42, up));
	color = mix(color, zenith, smoothstep(0.45, 1.0, up));
	float brush = cloud(q * 7.0) * 0.5 + cloud(vec2(atan(q.x, q.y) * 9.0, length(q) * 46.0)) * 0.5; // Strokes go round.
	color *= mix(0.78, 1.24, brush);

	vec3 heart = normalize(star_at);
	float apart = acos(clamp(dot(way, heart), -1.0, 1.0));
	vec3 right = normalize(cross(heart, vec3(0, 1, 0)));
	vec3 above = cross(right, heart);
	float a = atan(dot(way, right), dot(way, above));
	// Circles round the morning star, each with a few small stars that ride on it.
	float hoops = 0.0;
	for (int i = 0; i < 9; i++) {
		float size = 0.115 + 0.085 * float(i) + 0.007 * float(i * i);
		float thick = i % 3 == 0 ? 0.0019 : 0.0009;
		hoops += smoothstep(thick + 0.0012, thick, abs(apart - size)) * (i % 3 == 0 ? 0.75 : 0.5);
		float count = 5.0 + float(i) * 2.0;
		float turn = a / 6.2831853 * count + TIME * (i % 2 == 0 ? 0.004 : -0.003) * count * 0.3 + float(i) * 0.37;
		vec2 p = vec2((fract(turn) - 0.5) / count * 6.2831853 * sin(size), apart - size);
		hoops += painted(p, 0.0125, 8.0, 0.0) * 1.3;
	}
	color += vec3(1.0, 0.52, 0.16) * 0.8 * hoops * smoothstep(0.02, 0.2, up);
	color += stars(q, 13.0, 0.45) + stars(q * 1.0 + 4.3, 29.0, 0.6) * 0.6;

	// The star: a disc, eight long rays and sixteen short, and a glow the color of dawn.
	float turn = a + 0.03 * sin(TIME * 0.2);
	float rays = pow(abs(cos(turn * 4.0)), 60.0) * exp(-apart * 9.0) * 1.3 + pow(abs(cos(turn * 8.0 + 1.5708)), 40.0) * exp(-apart * 22.0) * 1.2;
	color += vec3(1.0, 0.42, 0.40) * exp(-apart * 6.0) * 0.32;
	color += vec3(1.0, 0.78, 0.50) * (rays + exp(-apart * apart * 2600.0) * 5.0 + exp(-apart * 34.0) * 0.9);
	color += vec3(1.0, 0.8, 0.5) * smoothstep(0.0022, 0.0010, abs(apart - 0.052)) * 0.8;
	COLOR = color * bright;
}
