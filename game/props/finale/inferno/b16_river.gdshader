shader_type spatial;
// Phlegethon: thick, dark, boiling. The brook beside the dike is the same water, and runs.
#include "b16_fire.gdshaderinc"

uniform float brook = 0.0;

varying vec3 at;
varying vec2 along; // Meters across, and with the stream.

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	along = UV;
}

float height(vec2 p, float time) {
	float slow = mix(0.35, 1.9, brook);
	float h = f_cloud(p * vec2(0.55, 0.30) - vec2(0.0, time * slow * 0.30)) * 1.2 + f_cloud(p * vec2(1.7, 0.9) - vec2(-time * 0.12, time * slow * 0.9)) * 0.55 + f_cloud(p * vec2(4.6, 2.6) - vec2(time * 0.3, time * slow * 2.6)) * 0.2;
	return h;
}

// Bubbles that swell and burst. x is the height, y how much light comes out of one as it opens.
vec2 boil(vec2 p, float time) {
	vec2 sum = vec2(0.0);
	for (int k = 0; k < 2; k++) {
		vec2 q = p * (k == 0 ? 1.15 : 2.6) + float(k) * 13.7;
		vec2 cell = floor(q);
		float beat = time * (k == 0 ? 0.45 : 0.8) + f_hash(cell + float(k) * 5.0) * 9.0;
		float n = floor(beat);
		float life = fract(beat);
		vec2 seed = cell + n * vec2(3.7, 1.9);
		if (f_hash(seed + 2.0) < (k == 0 ? 0.7 : 0.55)) {
			continue;
		}
		vec2 d = fract(q) - 0.5 - (vec2(f_hash(seed), f_hash(seed + 8.0)) - 0.5) * 0.24; // A ring at its widest stays inside its cell.
		float r = length(d);
		float size = 0.24 * sqrt(max(life, 0.0)) * step(life, 0.72);
		sum.x += sqrt(max(size * size - r * r, 0.0)) * (k == 0 ? 2.6 : 1.4);
		float after = max(life - 0.72, 0.0) / 0.28;
		float ring = exp(-pow(abs((r - 0.24 - after * 0.1) * 22.0), 2.0)) * step(0.001, after) * (1.0 - after);
		sum.x += ring * 0.05;
		sum.y += (ring * 0.12 + exp(-r * r * 90.0) * step(0.001, after) * (1.0 - after) * 2.2) * (k == 0 ? 1.0 : 0.6);
	}
	return sum;
}

void fragment() {
	vec2 p = along;
	float far = distance(CAMERA_POSITION_WORLD, at);
	float e = 0.03 + far * 0.004;
	float near = smoothstep(55.0, 20.0, far);
	vec2 b = near > 0.0 ? boil(p, TIME) * near : vec2(0.0);
	float h = height(p, TIME) * 0.55 + b.x;
	float hx = height(p + vec2(e, 0.0), TIME) * 0.55 + (near > 0.0 ? boil(p + vec2(e, 0.0), TIME).x * near : 0.0);
	float hz = height(p + vec2(0.0, e), TIME) * 0.55 + (near > 0.0 ? boil(p + vec2(0.0, e), TIME).x * near : 0.0);
	vec3 normal = normalize(vec3((h - hx) * 1.0, e * (2.6 + far * 0.12), (h - hz) * 1.0));
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float edge = pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 4.0);
	vec3 back = reflect(-view, normal);
	// Skin on the slow parts, and heat under it.
	float skin = smoothstep(0.42, 0.62, f_cloud(p * vec2(0.8, 0.45) - vec2(0.0, TIME * mix(0.1, 0.6, brook))) * 0.6 + f_cloud(p * vec2(2.3, 1.3) - vec2(0.0, TIME * mix(0.22, 1.4, brook))) * 0.4);
	float veins = smoothstep(0.10, 0.0, abs(f_cloud(p * vec2(1.3, 0.7) - vec2(0.0, TIME * mix(0.13, 0.8, brook))) - 0.5)) * (1.0 - skin * 0.6);
	vec3 color = mix(vec3(0.040, 0.003, 0.002), vec3(0.012, 0.002, 0.002), skin);
	color += vec3(1.0, 0.075, 0.012) * (veins * 0.07 + b.y * 0.34 + 0.010);
	color += (finale_sky.rgb * 0.5 + finale_key_a_color.rgb * 0.022 * smoothstep(-0.1, 0.6, back.y)) * (0.05 + 0.95 * edge) * vec3(1.0, 0.75, 0.65);
	vec3 way = normalize(finale_key_a.xyz - at);
	color += finale_key_a_color.rgb * vec3(1.0, 0.6, 0.45) * (pow(max(dot(way, back), 0.0), 26.0) * 0.08 + pow(max(dot(way, back), 0.0), 160.0) * 0.22);
	ALBEDO = vec3(0.02, 0.002, 0.002);
	EMISSION = color;
	ROUGHNESS = 0.12;
	SPECULAR = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
}
