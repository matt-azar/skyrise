shader_type spatial;
// The parquet of B12 under a film of water, which stands in pools and mirrors the candles.
#include "b12_water.gdshaderinc"

uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_rough : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.74, 0.66, 0.56);
uniform vec4 lamps[16]; // Where the candles stand: x, height over the floor, z and how bright.
uniform vec3 glow : source_color = vec3(1.0, 0.58, 0.22);

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = at.xz;
	float far = distance(CAMERA_POSITION_WORLD, at);
	float low = wet_cloud(p * 0.42 + 3.0) * 0.62 + wet_cloud(p * 1.3 + 11.0) * 0.27 + wet_cloud(p * 4.1) * 0.11;
	float pool = smoothstep(0.47, 0.535, low);
	float rim = smoothstep(0.42, 0.47, low) * (1.0 - pool);
	vec3 color = texture(wood, p * 0.6).rgb * tint;
	vec3 grain = texture(wood_normal, p * 0.6).xyz * 2.0 - 1.0;
	float rough = texture(wood_rough, p * 0.6).g;
	vec2 slope = vec2(0.0);
	if (pool > 0.01 && far < 16.0) {
		slope = wet_rings(p, TIME) * 0.16 * smoothstep(16.0, 6.0, far);
		slope += (vec2(wet_cloud(p * 2.6 + TIME * 0.32), wet_cloud(p * 2.6 + 40.0 - TIME * 0.27)) - 0.5) * 0.035;
	}
	vec3 n = normalize(vec3(mix(grain.x * 0.45, 0.0, pool) - slope.x * pool, 1.0, mix(-grain.y * 0.45, 0.0, pool) - slope.y * pool));
	ALBEDO = color * mix(mix(0.85, 0.5, rim), 0.2, pool);
	ROUGHNESS = mix(mix(rough * 0.75, 0.26, 0.4 + rim * 0.6), 0.045, pool);
	SPECULAR = mix(0.5, 0.3, pool);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// Each candle in the pools: a long streak toward the eye.
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 back = reflect(-view, n);
	float edge = 0.06 + 0.94 * pow(1.0 - clamp(view.y, 0.0, 1.0), 4.0);
	float shine = 0.0;
	for (int i = 0; i < 16; i++) {
		if (lamps[i].w <= 0.0) {
			break;
		}
		vec3 to = lamps[i].xyz - vec3(at.x, mod(at.y - 0.5, 5.0) - 0.5, at.z);
		vec3 miss = to - back * max(dot(to, back), 0.0);
		float side = dot(miss.xz, normalize(vec2(-view.z, view.x) + vec2(1e-5)));
		float up = max(dot(miss, miss) - side * side, 0.0);
		shine += lamps[i].w * exp(-side * side * 16.0 - up * 0.9) + 0.5 * lamps[i].w * exp(-side * side * 160.0 - up * 5.0);
	}
	// The ceiling in the water, dim and broken by the drops.
	vec3 over = vec3(0.21, 0.105, 0.034) * (0.45 + 0.75 * wet_cloud(p * 0.35 - view.xz * 1.4 + slope * 4.0));
	EMISSION = (glow * shine * 1.7 + over) * edge * mix(0.05, 1.0, pool);
}
