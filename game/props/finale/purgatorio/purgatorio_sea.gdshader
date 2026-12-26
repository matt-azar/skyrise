shader_type spatial;
// The open sea round the mountain. It mirrors the same sky, with the road of the sun or moon on it.
render_mode unshaded, fog_disabled, shadows_disabled;
#include "purgatorio_sky.gdshaderinc"

uniform vec3 water : source_color = vec3(0.02, 0.09, 0.14); // Looked into from above.
uniform float wide = 34.0; // Meters across one tile of waves.
uniform float steep = 1.0; // How rough it is.
uniform float speed = 1.0;
uniform float glitter = 1.0;
uniform float haze = 0.00022; // How soon the distance takes it.
uniform sampler2D waves : repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 there = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
	there.z = max(there.z, there.w * 0.0000002); // It goes on past what the camera can see, to a sharp horizon.
	POSITION = there;
}

vec2 slope(vec2 p, vec2 blow) {
	return texture(waves, p + blow * TIME * speed).rg * 2.0 - 1.0;
}

void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD;
	float far = length(to);
	vec3 way = to / far;
	vec2 p = at.xz / wide;
	bool sparing = finale_detail < 0.25;
	vec2 s = slope(p.yx * 0.41 + 0.3, vec2(-0.005, 0.007)) * 0.5 + slope(p, vec2(0.013, 0.017)) * 0.5;
	if (!sparing) {
		s += slope(p * 0.13, vec2(0.002, 0.004)) * 0.55;
	}
	float ripples = exp(-far * 0.012);
	if (!sparing || ripples > 0.1) {
		s += slope(p.yx * 3.3, vec2(-0.05, 0.035)) * 0.35 * (sparing ? max(ripples - 0.1, 0.0) : ripples);
	}
	s *= 0.16 * steep;
	// Far waves are too small to see one by one, and only blur what they mirror.
	float blurred = 1.0 - exp(-far * 0.0011);
	vec3 normal = normalize(vec3(-s.x, 1.0, -s.y) * vec3(1.0 - blurred * 0.75, 1.0, 1.0 - blurred * 0.75));
	vec3 back = reflect(way, normal);
	back.y = abs(back.y) + blurred * 0.05 * steep;
	back = normalize(back);
	float edge = 0.02 + 0.98 * pow(abs(1.0 - max(dot(-way, normal), 0.0)), 5.0);
	edge *= 1.0 - blurred * 0.22;
	vec3 color = mix(water * bright * (0.7 + 0.5 * (s.x + s.y)), purgatorio_sky(back, 0.0), clamp(edge, 0.0, 1.0));
	vec3 sun = normalize(sun_way);
	vec3 moon = normalize(moon_way);
	// The road of light: every wave that leans the right way gives back the lamp.
	vec2 finest = slope(p * 7.0, vec2(0.06, 0.08));
	if (!sparing) {
		finest.y = slope(p.yx * 6.1, vec2(0.07, -0.05)).x;
	}
	vec3 fine = normalize(normal + vec3(finest.x, 0.0, finest.y) * 0.10 * steep);
	vec3 thrown = reflect(way, fine);
	float tight = mix(500.0, 130.0, blurred);
	color += sun_color * sun_bright * glitter * pow(max(dot(thrown, sun), 0.0), tight) * 3.2 * step(0.0, sun.y);
	color += moon_color * moon_bright * glitter * pow(max(dot(thrown, moon), 0.0), tight) * 1.1;
	color = mix(color, sky_air(vec3(way.x, 0.0, way.z)), (1.0 - exp(-far * haze)) * 0.85);
	ALBEDO = color;
}
