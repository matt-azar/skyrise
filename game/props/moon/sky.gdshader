shader_type sky;
// Black sky, stars, a hard sun, and the Earth.

#include "res://game/props/moon/moon.gdshaderinc"

uniform sampler2D earth_day : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 sun_at = vec3(-0.9487, 0.1908, -0.2520);
uniform vec3 earth_at = vec3(0.10, 0.17, 0.98);
uniform float earth_size = 0.065; // Radians from its middle to its edge. Larger than life.
uniform float earth_turn = 0.0;
uniform float star_turn = 0.0;
uniform float stars = 0.35; // Few can be seen by day.
uniform float moon_sun = 1.0; // 1 by day, 0 at night.

vec3 hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float starfield(vec3 way, float scale, float chance) {
	vec3 cell = floor(way * scale);
	vec3 luck = hash3(cell);
	if (luck.x > chance) return 0.0;
	vec3 star = normalize(cell + 0.25 + 0.5 * hash3(cell + 7.0));
	float near_it = 1.0 - smoothstep(0.0004, 0.0021, length(way - star));
	return near_it * (0.25 + 1.6 * luck.y * luck.y * luck.y);
}

void sky() {
	vec3 way = EYEDIR;
	vec3 color = vec3(0.0);
	float c = cos(star_turn), s = sin(star_turn);
	vec3 turned = vec3(way.x, c * way.y - s * way.z, s * way.y + c * way.z);
	color += (starfield(turned, 62.0, 0.05) + starfield(turned.zxy, 38.0, 0.04)) * stars * vec3(0.95, 0.97, 1.0);
	// The Earth
	vec3 to = normalize(earth_at);
	float off = acos(clamp(dot(way, to), -1.0, 1.0)) / earth_size;
	if (off < 1.25) {
		vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), to));
		vec3 up = cross(to, right);
		vec2 disc = vec2(dot(way, right), dot(way, up)) / earth_size;
		// Leaning, as it does seen from the Moon's edge.
		disc = mat2(vec2(0.92, 0.39), vec2(-0.39, 0.92)) * disc;
		float r = length(disc);
		vec3 sun = vec3(dot(sun_at, right), dot(sun_at, up), dot(sun_at, -to));
		sun.xy = mat2(vec2(0.92, 0.39), vec2(-0.39, 0.92)) * sun.xy;
		if (r < 1.0) {
			vec3 ball = vec3(disc, sqrt(1.0 - r * r));
			vec2 uv = vec2(atan(-ball.x, ball.z) / TAU + earth_turn, acos(ball.y) / PI);
			vec3 land = textureLod(earth_day, uv, 0.0).rgb;
			float day = smoothstep(-0.05, 0.25, dot(ball, normalize(sun)));
			float rim = pow(1.0 - ball.z, 3.0);
			color = land * day * 1.5 + vec3(0.18, 0.36, 0.75) * rim * day * 0.9;
			color *= smoothstep(1.0, 0.985, r);
		} else {
			float day = smoothstep(-0.3, 0.4, dot(vec3(disc / r, 0.0), normalize(sun)));
			color += vec3(0.10, 0.22, 0.5) * exp(-(r - 1.0) * 26.0) * day;
		}
	}
	float from_sun = acos(clamp(dot(way, normalize(sun_at)), -1.0, 1.0));
	color += moon_sun * (vec3(1.0, 0.97, 0.92) * (1.0 - smoothstep(0.0075, 0.0095, from_sun)) * 40.0 + vec3(1.0, 0.95, 0.85) * 0.10 * exp(-from_sun * 16.0));
	COLOR = color;
	if (AT_CUBEMAP_PASS) COLOR = min(COLOR, vec3(1.0));
}
