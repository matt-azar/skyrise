shader_type spatial;
// What hangs over the lawn in place of a sky: a high pale cloud with light in it, and no sun.
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;

uniform vec3 high : source_color = vec3(0.75, 0.95, 0.8);
uniform vec3 low : source_color = vec3(0.1, 0.16, 0.13);
uniform vec3 haze : source_color = vec3(0.3);
uniform float haze_bright = 1.0;
uniform float hazy = 0.0; // Seen from the river, only the fog.
uniform float bright = 1.0;

varying vec3 way;

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.55);
}

float cloud(vec2 p) {
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(p), grain(p + vec2(1, 0)), f.x), mix(grain(p + vec2(0, 1)), grain(p + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	way = normalize(VERTEX);
}

void fragment() {
	vec3 w = normalize(way);
	vec2 p = w.xz / (abs(w.y) + 0.22) * 2.1;
	float t = TIME * 0.012;
	float thick = cloud(p + t + cloud(p * 1.9 - t) * 1.2) * 0.5 + cloud(p * 2.7 - t * 2.0) * 0.28 + cloud(p * 6.1 + t) * 0.14 + cloud(p * 13.0) * 0.08;
	float up = smoothstep(-0.02, 0.75, w.y);
	vec3 color = mix(low, high, clamp(up * 1.05 * (0.45 + 0.9 * thick), 0.0, 1.0));
	color += high * pow(max(up, 0.0), 3.0) * smoothstep(0.45, 0.75, thick) * 0.7;
	ALBEDO = mix(color * bright, haze * haze_bright, hazy);
}
