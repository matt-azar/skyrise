shader_type spatial;
// Polished lapis lazuli: deep blue in clouds, white calcite in thin drifts and specks of gold.
#include "finale_light.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.012, 0.035, 0.2);
uniform vec3 pale : source_color = vec3(0.04, 0.13, 0.52);
uniform vec3 gold : source_color = vec3(0.95, 0.72, 0.3);
uniform float fine = 1.0; // Larger makes everything in the stone smaller.
uniform float specks : hint_range(0.0, 1.0) = 0.5;
uniform float shine = 0.5;
uniform vec2 seen = vec2(1.0);

const mat3 turned = mat3(vec3(0.36, 0.48, -0.8), vec3(-0.8, 0.6, 0.0), vec3(0.48, 0.64, 0.6));

varying vec3 place;
varying vec3 at;
varying vec3 facing;

vec3 grain(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}

float cloud(vec3 p) {
	if (grain_is_read()) {
		return grain_read_3(p);
	}
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(grain(i).x, grain(floor(i + vec3(1, 0, 0) + 0.5)).x, f.x), mix(grain(floor(i + vec3(0, 1, 0) + 0.5)).x, grain(floor(i + vec3(1, 1, 0) + 0.5)).x, f.x), f.y);
	float high = mix(mix(grain(floor(i + vec3(0, 0, 1) + 0.5)).x, grain(floor(i + vec3(1, 0, 1) + 0.5)).x, f.x), mix(grain(floor(i + vec3(0, 1, 1) + 0.5)).x, grain(floor(i + vec3(1, 1, 1) + 0.5)).x, f.x), f.y);
	return mix(low, high, f.z);
}

void vertex() {
	place = VERTEX + mod(MODEL_MATRIX[3].xyz * 0.37, 3.0);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 p = place * fine;
	// Each finer layer is turned, so that no grid shows.
	vec3 q = turned * p;
	vec3 r = turned * q;
	float wide = cloud(q * 2.6 + cloud(r * 5.0) * 0.6);
	float soft = wide * 0.38 + cloud(r * 7.0 + wide * 1.5) * 0.27 + cloud(q * 17.0) * 0.2 + cloud(r * 43.0) * 0.15;
	vec3 color = mix(deep, pale, smoothstep(0.34, 0.68, soft));
	float lie = p.y * 0.8 + p.x * 0.45 + p.z * 0.4 + cloud(q * 1.9) * 0.5 + cloud(r * 8.0) * 0.12 + cloud(q * 33.0) * 0.05; // Drifts lie one way.
	float drift = smoothstep(0.05, 0.0, abs(fract(lie * 1.7) - 0.5)) * smoothstep(0.45, 0.8, cloud(r * 3.4 + 9.0)) * (0.35 + 0.65 * cloud(q * 27.0));
	color = mix(color, vec3(0.42, 0.5, 0.7), drift * 0.6);
	// Specks lie in swarms.
	vec3 cell = p * 95.0;
	vec3 one = grain(floor(cell));
	float far = length(fract(cell) - 0.5 - (one - 0.5) * 0.4);
	float swarm = smoothstep(0.48, 0.8, cloud(p * 4.1 + 31.0));
	float speck = step(1.0 - 0.3 * specks * swarm, one.x) * smoothstep(0.34, 0.2, far) * clamp(1.6 - fwidth(cell.x) - fwidth(cell.y), 0.0, 1.0);
	color = mix(color, gold, speck);
	vec3 normal = normalize(facing);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 way = normalize(finale_key_a.w < 0.0 ? finale_key_a.xyz : finale_key_a.xyz - at);
	float glint = pow(max(dot(normal, normalize(view + way)), 0.0), 60.0) * shine * seen.x;
	float edge = pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 4.0);
	ALBEDO = color;
	ROUGHNESS = 0.4;
	SPECULAR = 0.03; // The room around has nothing worth a mirror. `shine` gives its polish.
	METALLIC = speck * 0.6;
	EMISSION = color * finale_light(at, normal, COLOR.r, seen, 0.2) + finale_key_a_color.rgb * glint * 0.25 + finale_sky.rgb * edge * 0.3 * shine;
}
