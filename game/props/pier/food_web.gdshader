shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled, cull_disabled;
// Floss that has settled around the inside of the bowl, in rings of layers.
uniform vec3 color : source_color = vec3(0.95, 0.6, 0.7);
uniform float amounts[32]; // How much lies in each part of the bowl, going round.
varying vec3 spot;
varying float layer;
varying float up;

float chance(vec3 p) { return fract(sin(dot(p, vec3(41.3, 289.1, 117.7))) * 43758.5); }

float cloud(vec3 p) {
	vec3 i = floor(p), f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(mix(chance(i), chance(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(chance(floor(i + vec3(0, 1, 0) + 0.5)), chance(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y),
		mix(mix(chance(floor(i + vec3(0, 0, 1) + 0.5)), chance(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(chance(floor(i + vec3(0, 1, 1) + 0.5)), chance(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y), f.z);
}

void vertex() {
	layer = INSTANCE_CUSTOM.x;
	up = UV.y;
	float angle = UV.x * TAU;
	float bulge = sin(PI * UV.y);
	float wave = 0.012 * sin(angle * 4.0 + layer * 3.0) + 0.008 * sin(angle * 9.0 + 2.0);
	float far = mix(0.255, 0.302, UV.y) - layer * (0.02 + 0.1 * bulge) + wave * layer;
	VERTEX = vec3(sin(angle) * far, 0.02 + 0.175 * UV.y + 0.012 * sin(angle * 5.0 + layer * 7.0) * UV.y, cos(angle) * far);
	NORMAL = normalize(vec3(-sin(angle), 0.5, -cos(angle)));
	spot = VERTEX;
}

void fragment() {
	float place = fract(atan(spot.x, spot.z) / TAU + 1.0) * 32.0;
	int from = int(place) % 32;
	float here = mix(amounts[from], amounts[(from + 1) % 32], fract(place));
	float turn = atan(spot.x, spot.z);
	float drift = 0.006 * sin(turn * 5.0 + spot.y * 30.0);
	float fiber = max(cloud(vec3(spot.x * 26.0, (spot.y + drift) * 420.0, spot.z * 26.0)), cloud(vec3(spot.x * 34.0, (spot.y - drift * 2.0) * 300.0 + 9.0, spot.z * 34.0)));
	float thick = here * (1.15 - layer * 0.6) * smoothstep(0.0, 0.2, up) * smoothstep(1.0, 0.7, up);
	if (fiber < 1.02 - thick * 0.75) {
		discard;
	}
	ALBEDO = mix(color, vec3(1.0, 0.97, 0.94), 0.25 + 0.3 * layer) * (0.6 + 0.45 * fiber);
	EMISSION = color * 0.05;
	ROUGHNESS = 1.0;
}
