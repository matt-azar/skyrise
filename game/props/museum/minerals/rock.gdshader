shader_type spatial;
// Plain rough rock, which may shine by itself under ultraviolet light.

uniform vec3 tone : source_color = vec3(0.3, 0.28, 0.26);
uniform vec3 fleck : source_color = vec3(0.45, 0.43, 0.4);
uniform float grain = 26.0;
uniform float rough = 0.85;
uniform vec3 long_color : source_color = vec3(0.0);
uniform vec3 short_color : source_color = vec3(0.0);
uniform vec3 short_vein : source_color = vec3(0.0);
uniform float long_wave = 0.0; // How much of each light falls on it.
uniform float short_wave = 0.0;

varying vec3 spot;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float mist(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 0) + 0.5)), hash(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y),
		mix(mix(hash(floor(i + vec3(0, 0, 1) + 0.5)), hash(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 1) + 0.5)), hash(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y), f.z);
}

void vertex() {
	spot = VERTEX + (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; // No two alike.
}

void fragment() {
	vec3 p = spot * grain;
	float broad = mist(p) * 0.6 + mist(p * 2.7) * 0.4;
	float fine = mist(p * 11.0);
	ALBEDO = mix(tone, fleck, smoothstep(0.42, 0.62, broad)) * (0.7 + 0.5 * fine);
	ROUGHNESS = rough;
	float vein = smoothstep(0.5, 0.56, broad);
	EMISSION = (long_color * long_wave * (0.35 + broad)
			+ mix(short_color, short_vein, vein) * short_wave * (0.4 + broad))
			* (0.35 + 0.9 * fine) * (0.3 + 0.9 * clamp(dot(NORMAL, VIEW), 0.0, 1.0));
}
