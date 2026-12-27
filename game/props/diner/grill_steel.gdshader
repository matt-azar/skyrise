shader_type spatial;
// The griddle: seasoned steel, with grease on it that bubbles while it is hot.
uniform sampler2D grease : filter_linear, repeat_disable;
uniform float heat = 1.0;

varying vec3 spot;

float chance(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

float cloud(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(chance(i), chance(floor(i + vec2(1, 0) + 0.5)), f.x), mix(chance(floor(i + vec2(0, 1) + 0.5)), chance(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() { spot = VERTEX; }

void fragment() {
	float film = texture(grease, UV).r;
	float broad = cloud(spot.xz * 9.0) * 0.6 + cloud(spot.xz * 31.0) * 0.4;
	float scratch = cloud(vec2(spot.x * 14.0, spot.z * 700.0)) * 0.5 + cloud(vec2(spot.x * 5.0 + 9.0, spot.z * 320.0)) * 0.5;
	vec3 steel = mix(vec3(0.2, 0.19, 0.18), vec3(0.4, 0.385, 0.37), broad * 0.55 + scratch * 0.45);
	float seasoned = smoothstep(0.55, 0.15, length((UV - 0.5) * vec2(0.9, 1.0)));
	steel = mix(steel, steel * vec3(0.5, 0.42, 0.35), seasoned * 0.7);
	float lumps = cloud(spot.xz * 160.0);
	float crust = smoothstep(0.35, 0.95, film + (lumps - 0.5) * 0.5);
	vec3 amber = mix(steel * vec3(0.62, 0.4, 0.2), vec3(0.035, 0.018, 0.008), crust);
	float wet = smoothstep(0.04, 0.22, film);
	vec2 cell = floor(spot.xz * 170.0);
	float pop = step(0.86, chance(cell + floor(TIME * 7.0 + chance(cell) * 7.0))) * wet * heat * (1.0 - crust * 0.7);
	float dome = 1.0 - smoothstep(0.15, 0.5, length(fract(spot.xz * 170.0) - 0.5));
	ALBEDO = mix(steel, amber, wet * 0.85) + pop * dome * 0.25;
	METALLIC = mix(0.75, 0.05, wet);
	ROUGHNESS = mix(0.3 + scratch * 0.18, mix(0.12, 0.6, crust), wet);
}
