shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_always;
// The Tiber at the quay, by night. It looks for its reflections in the picture itself, and where
// there are none it shows the painted sky.

#include "rome_weather.gdshaderinc"

uniform sampler2D seen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D deep : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 rings[6]; // x, z, when, size. For pebbles, floats and wet feet.
uniform float now = 0.0;
varying vec3 world;

float lap(vec2 p) {
	return 0.018 * sin(p.x * 1.7 + TIME * 1.1 + sin(p.y * 1.3)) + 0.012 * sin(p.y * 3.1 - TIME * 1.6 + p.x * 0.8);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += lap(world.xz);
}

vec2 ripples(vec2 p) {
	vec2 slope = vec2(0.0);
	vec2 way = vec2(1.0, 0.3);
	float close = 3.4;
	p.x -= TIME * 0.22; // It flows east.
	for (int i = 0; i < 6; i++) {
		way = mat2(vec2(-0.45, 0.89), vec2(-0.89, -0.45)) * way;
		float phase = dot(p, way) * close + TIME * (0.8 + 0.3 * float(i)) + sin(p.x * 2.1 + p.y * 1.7 + TIME * 0.4) * 1.3;
		slope += way * cos(phase) * (0.7 + 0.3 * sin(phase * 0.31 + float(i)));
		close *= 1.6;
	}
	return slope * 0.034;
}

void fragment() {
	vec2 slope = ripples(world.xz);
	float shine = 0.0;
	for (int i = 0; i < 6; i++) {
		vec2 off = world.xz - rings[i].xy;
		float age = now - rings[i].z;
		float far = length(off);
		float edge = far - age * 0.55;
		float left = rings[i].w * exp(-age * 1.3) * exp(-edge * edge * 60.0) * step(0.0, age);
		slope += off / max(far, 0.01) * sin(edge * 34.0) * left * 0.8;
		shine += left * 0.05;
	}
	vec3 up = normalize((VIEW_MATRIX * vec4(normalize(vec3(-slope.x, 1.0, -slope.y)), 0.0)).xyz);
	vec3 way = normalize(VERTEX);
	vec3 ray = reflect(way, up);
	vec3 open = (INV_VIEW_MATRIX * vec4(ray, 0.0)).xyz;
	vec3 found = sky(world.xz + open.xz / max(open.y, 0.12) * 3.9);
	vec3 p = VERTEX;
	float stride = 0.09;
	for (int i = 0; i < 18; i++) {
		p += ray * stride;
		vec4 clip = PROJECTION_MATRIX * vec4(p, 1.0);
		vec2 uv = clip.xy / clip.w * 0.5 + 0.5;
		if (clip.w <= 0.0 || uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
			break;
		}
		vec4 there = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, textureLod(deep, uv, 0.0).r, 1.0);
		float behind = there.z / there.w - p.z;
		if (behind > 0.0 && behind < stride * 1.6 + 0.15) {
			vec2 to_edge = min(uv, 1.0 - uv);
			found = mix(found, textureLod(seen, uv, 1.6).rgb, smoothstep(0.0, 0.1, min(to_edge.x, to_edge.y)));
			break;
		}
		stride *= 1.25;
	}
	float glance = 0.10 + 0.90 * pow(1.0 - clamp(dot(-way, up), 0.0, 1.0), 3.0);
	// Shallow water by the slipway shows its stones.
	vec4 floor_at = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(deep, SCREEN_UV, 0.0).r, 1.0);
	float through = max(VERTEX.z - floor_at.z / floor_at.w, 0.0);
	vec3 below = textureLod(seen, SCREEN_UV + slope * 0.12, 0.0).rgb * vec3(0.42, 0.55, 0.50) * exp(-through * vec3(5.0, 3.6, 3.9));
	vec3 murk = vec3(0.006, 0.016, 0.018) * (1.0 - exp(-through * 5.0));
	vec3 color = mix(below + murk, found * vec3(0.90, 0.97, 1.0), glance);
	float scum = smoothstep(0.80, 0.97, value(world.xz * vec2(1.4, 5.0) - vec2(TIME * 0.3, 0.0)) * 0.6 + value(world.xz * vec2(5.0, 14.0) - vec2(TIME * 0.9, 0.0)) * 0.5);
	float shore = smoothstep(0.10, 0.0, through) * smoothstep(0.3, 0.7, value(world.xz * 9.0 + TIME * 0.4));
	ALBEDO = color + vec3(0.10, 0.12, 0.13) * (scum * 0.35 + shore * 0.5 + shine);
}
