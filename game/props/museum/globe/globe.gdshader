shader_type spatial;
render_mode unshaded, shadows_disabled;
// The hanging globe: one world fading into another, lit from inside.

uniform sampler2D map_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D map_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D city_lights : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D clouds : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float blend = 0.0;
// How much each is Earth by day with clouds (x), and Earth by night (y).
uniform vec2 kind_a = vec2(0.0);
uniform vec2 kind_b = vec2(0.0);
uniform vec3 sun = vec3(1.0, 0.0, 0.0); // In the globe's own space.
uniform float sunlit = 1.0; // 0 lights every side the same.
uniform float drift = 0.0;
uniform float out_part = 0.0; // How many of the city lights have gone out.
uniform vec3 home = vec3(0.0); // The one that stays.
uniform vec3 air : source_color = vec3(0.3, 0.5, 0.9);
uniform float glow = 1.0;

varying vec3 way;

void vertex() {
	way = normalize(VERTEX);
}

float chance(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

vec3 world(vec3 map, vec2 kind, vec2 at, vec3 lamps, float day) {
	vec3 lit = map * mix(1.0, mix(0.025, 1.0, day), sunlit);
	float cover = texture(clouds, at + vec2(drift, 0.0)).r * smoothstep(0.0, 0.12, at.y) * smoothstep(1.0, 0.85, at.y);
	vec3 cloudy = mix(map, vec3(0.92), cover * 0.72) * mix(1.0, mix(0.02, 1.0, day), sunlit);
	cloudy += lamps * (1.0 - day) * sunlit * (1.0 - cover * 0.6);
	vec3 moonlit = texture(earth, at).rgb;
	moonlit = (dot(moonlit, vec3(0.3, 0.5, 0.2)) * vec3(0.05, 0.08, 0.15) + vec3(0.001, 0.002, 0.005)) * (1.0 - out_part * 0.9);
	return mix(mix(lit, cloudy, kind.x), moonlit + lamps * 1.5, kind.y);
}

void fragment() {
	vec3 normal = normalize(way);
	float turn_off = chance(floor(UV * vec2(1500.0, 750.0))) * 0.96;
	float gone = smoothstep(turn_off, turn_off + 0.03, out_part);
	float lamp = texture(city_lights, UV).r * (1.0 - gone);
	float near = distance(normal, home);
	lamp = max(lamp, smoothstep(0.0, 0.05, out_part) * smoothstep(0.0042, 0.0018, near));
	vec3 lamps = lamp * vec3(1.0, 0.72, 0.36);
	float day = smoothstep(-0.12, 0.2, dot(normal, normalize(sun)));
	vec3 color = mix(world(texture(map_a, UV).rgb, kind_a, UV, lamps, day),
			world(texture(map_b, UV).rgb, kind_b, UV, lamps, day), blend);
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	color *= 1.0 - 0.45 * edge * edge;
	color += air * pow(edge, 3.5) * 0.35 * mix(1.0, 0.15 + 0.85 * day, sunlit) * (1.0 - out_part);
	ALBEDO = color * glow;
}
