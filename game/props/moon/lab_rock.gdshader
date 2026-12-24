shader_type spatial;
// A rock whose pattern goes all the way through, so that a sawn face shows its inside.

uniform vec3 base : source_color = vec3(0.4);
uniform vec3 second : source_color = vec3(0.6);
uniform float clasts = 0.3; // How much of it is the second color,
uniform float size = 16.0;  // in how many pieces to a meter and a half.
uniform float holes = 0.0;
uniform float gloss = 0.0;
uniform float metal = 0.0;
uniform float iron = 0.0;   // The crossed bands of a slowly cooled meteorite, on the sawn face.
uniform float mark = 0.0;   // Something stepped on it.
uniform float sawn = 9.0;   // Where along x the flat face is.
uniform float dusty = 0.0;

varying vec3 p;
varying vec3 way;

float hash(vec3 q) {
	q = fract(q * 0.3183099 + vec3(0.71, 0.113, 0.419));
	q *= 17.0;
	return fract(q.x * q.y * q.z * (q.x + q.y + q.z));
}

float noise(vec3 q) {
	vec3 i = floor(q);
	vec3 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// The nearest grain: how far, which, and how far the next one is.
vec3 grains(vec3 q) {
	vec3 i = floor(q);
	vec3 f = fract(q);
	vec3 best = vec3(9.0, 0.0, 9.0);
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 g = vec3(float(x), float(y), float(z));
		float id = hash(i + g + 7.0);
		vec3 o = g + vec3(id, fract(id * 57.3), fract(id * 131.7)) - f;
		float d = dot(o, o);
		if (d < best.x) best = vec3(d, fract(id * 911.3), best.x);
		else if (d < best.z) best.z = d;
	}
	return vec3(sqrt(best.x), best.y, sqrt(best.z));
}

// The sole of something, seen from above. Below zero inside.
float sole(vec2 q) {
	float ball = length((q - vec2(0.0, -0.045)) / vec2(0.036, 0.052)) - 1.0;
	float heel = length((q - vec2(-0.004, 0.058)) / vec2(0.027, 0.034)) - 1.0;
	float arch = max(abs(q.x + 0.006) / 0.02 - 1.0, abs(q.y - 0.012) / 0.05 - 1.0);
	return min(min(ball, heel), arch);
}

void vertex() {
	p = VERTEX;
	way = NORMAL;
}

void fragment() {
	bool flat_face = p.x > sawn - 0.0015;
	vec3 g = grains(p * size * 1.5);
	float mottle = noise(p * 38.0) * 0.6 + noise(p * 90.0) * 0.4;
	float other = step(1.0 - clasts, g.y);
	vec3 color = mix(base, second, other * (0.75 + 0.25 * mottle));
	color *= 0.72 + 0.5 * mottle;
	color *= mix(1.0, smoothstep(0.0, 0.16, g.z - g.x) * 0.35 + 0.65, 0.8);
	float rough = mix(0.95, 0.35, gloss * (0.4 + 0.6 * other));
	float shine = metal;
	vec3 n = normalize(way);
	n += (vec3(noise(p * 70.0), noise(p * 70.0 + 9.0), noise(p * 70.0 + 21.0)) - 0.5) * (flat_face ? 0.0 : 0.9);
	if (holes > 0.0) {
		vec3 h = grains(p * 34.0);
		float hole = step(h.y, holes) * smoothstep(0.42, 0.34, h.x);
		color *= 1.0 - 0.75 * hole;
	}
	if (mark > 0.0 && way.y > 0.3) {
		float d = sole(p.xz * 0.93);
		float bars = smoothstep(0.25, 0.6, abs(fract(p.z * 62.0) - 0.5) * 2.0);
		color *= 1.0 - 0.55 * smoothstep(0.05, -0.05, d) * (0.45 + 0.55 * bars);
		color *= 1.0 + 0.35 * smoothstep(0.16, 0.02, abs(d - 0.08));
	}
	if (flat_face) {
		rough = mix(0.3, 0.18, gloss);
		color *= 1.12;
		if (iron > 0.5) {
			vec2 q = p.zy * 95.0;
			float bands = 0.0;
			for (int i = 0; i < 3; i++) {
				float a = float(i) * 1.047 + 0.3;
				float along = dot(q, vec2(cos(a), sin(a)));
				float across = dot(q, vec2(-sin(a), cos(a)));
				float row = floor(along);
				bands = max(bands, smoothstep(0.28, 0.2, abs(fract(along) - 0.5)) * step(0.45, hash(vec3(row, floor(across * 0.13 + hash(vec3(row)) * 5.0), a))));
			}
			color = mix(vec3(0.34, 0.33, 0.32), vec3(0.74, 0.73, 0.70), bands);
			rough = mix(0.42, 0.16, bands);
			shine = 0.95;
		}
	} else {
		float cover = dusty * (0.3 + 0.5 * smoothstep(0.1, 0.9, n.y)) * (0.6 + 0.6 * mottle);
		color = mix(color, vec3(0.42, 0.41, 0.385), clamp(cover, 0.0, 0.8));
		rough = mix(rough, 1.0, clamp(cover, 0.0, 1.0));
		shine *= 1.0 - 0.7 * clamp(cover, 0.0, 1.0);
	}
	float spark = step(0.992, hash(floor(p * 260.0))) * gloss;
	ALBEDO = color + spark * 0.5;
	ROUGHNESS = mix(rough, 0.1, spark);
	METALLIC = shine;
	SPECULAR = 0.4;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(n), 0.0)).xyz);
}
