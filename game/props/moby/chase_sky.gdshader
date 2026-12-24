shader_type spatial;
// A dome around the player during the chase.
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never;

#include "chase_air.gdshaderinc"

uniform sampler2D noise : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform vec3 cloud_light : source_color = vec3(1.0);
uniform vec3 cloud_dark : source_color = vec3(0.6, 0.65, 0.7);
uniform float cover = 0.3;
uniform float stars = 0.0;
uniform float moon = 0.0;
uniform float clock = 0.0;

varying vec3 way;

void vertex() {
	way = VERTEX;
}

float speck(vec3 d) {
	vec3 a = abs(d);
	vec2 uv = a.x > a.y && a.x > a.z ? d.yz / a.x : (a.y > a.z ? d.xz / a.y : d.xy / a.z);
	uv = uv * 46.0 + d.xy * 0.0 + floor(a.x > a.y ? 7.0 : 31.0);
	vec2 cell = floor(uv);
	vec2 q = fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5);
	float bright = pow(fract(q.x * 17.3 + q.y * 5.1), 9.0);
	return bright * smoothstep(0.075, 0.0, length(fract(uv) - 0.2 - q * 0.6));
}

void fragment() {
	vec3 d = normalize(way);
	vec3 c = sky_at(d);
	float toward = dot(d, sun_way);
	if (d.y > 0.0) {
		// Low flat clouds far off, higher ones as torn fleece.
		vec2 uv = d.xz / (d.y + 0.16);
		float a = texture(noise, uv * 0.055 + clock * 0.0006).g;
		float b = texture(noise, uv * vec2(0.17, 0.21) + 0.3 + clock * 0.0010).g;
		float e = texture(noise, uv * 0.62 - clock * 0.0014).g;
		float mass = a * 0.55 + b * 0.32 + e * 0.13;
		float t = 1.0 - cover;
		float cloud = smoothstep(t * 0.62 + 0.18, t * 0.62 + 0.36, mass) * smoothstep(0.0, 0.07, d.y);
		float thick = smoothstep(t * 0.62 + 0.24, t * 0.62 + 0.52, mass);
		vec3 lit = mix(cloud_light, cloud_dark, thick * (0.75 - 0.4 * max(toward, 0.0)));
		lit += sun_color * sun_glow * pow(max(toward, 0.0), 14.0) * (1.0 - thick) * 0.5;
		c = mix(c, lit, cloud * 0.92);
		if (stars > 0.0) {
			c += stars * (1.0 - cloud) * speck(d) * 1.6 * smoothstep(0.0, 0.25, d.y);
		}
		c += sun_color * sun_glow * smoothstep(0.99965, 0.9999, toward) * 6.0 * (1.0 - cloud * 0.92) * (1.0 - moon);
		c += vec3(0.95, 0.95, 0.88) * moon * smoothstep(0.99985, 0.99992, toward) * 1.3 * (1.0 - cloud * 0.8);
	}
	ALBEDO = c;
}
