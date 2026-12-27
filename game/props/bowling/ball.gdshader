shader_type spatial;
// Swirled two-color resin with three finger holes at the top of the ball.

uniform vec3 base : source_color = vec3(0.1, 0.4, 0.42);
uniform vec3 swirl : source_color = vec3(0.6, 0.8, 0.75);
uniform float cosmic : hint_range(0.0, 1.0) = 0.0;

varying vec3 spot;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 0) + 0.5)), hash(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y),
			mix(mix(hash(floor(i + vec3(0, 0, 1) + 0.5)), hash(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 1) + 0.5)), hash(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y), f.z);
}

void vertex() {
	spot = normalize(NORMAL);
}

void fragment() {
	vec3 p = normalize(spot);
	vec3 q = p * 2.2 + base * 9.0;
	q += 1.6 * vec3(noise(q * 1.3), noise(q * 1.3 + 7.0), noise(q * 1.3 + 13.0));
	float veins = noise(q * 1.7);
	veins = smoothstep(0.42, 0.72, veins) * 0.75 + 0.25 * noise(q * 5.0);
	vec3 color = mix(base, swirl, veins * 0.8);
	float hole = min(min(distance(p, normalize(vec3(-0.13, 1.0, -0.1))), distance(p, normalize(vec3(0.13, 1.0, -0.1)))),
			distance(p, normalize(vec3(0.0, 1.0, 0.34))) * 0.85);
	float open = 1.0 - smoothstep(0.1, 0.112, hole);
	ALBEDO = mix(color, vec3(0.004), open);
	ROUGHNESS = mix(0.09, 0.9, open);
	SPECULAR = mix(0.6, 0.0, open);
	EMISSION = cosmic * color * 0.7 * (1.0 - open);
}
