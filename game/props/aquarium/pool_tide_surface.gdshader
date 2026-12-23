shader_type spatial;
// The body of water in the tide table: its moving top, and its sides against
// the glass. Points with COLOR.r = 1 ride the waves.
render_mode blend_premul_alpha, depth_draw_never, shadows_disabled, cull_disabled;

#include "pool_tide.gdshaderinc"

varying vec3 world;
varying float side;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = COLOR.g;
	if (COLOR.r > 0.5) {
		world.y = tide_height(world.xz);
	}
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	ALBEDO = vec3(0.0);
	float top = tide_height(world.xz);
	if (side > 0.5) {
		float line = exp(-abs(top - world.y) * 260.0);
		ROUGHNESS = 0.4;
		SPECULAR = 0.0;
		EMISSION = vec3(0.03, 0.12, 0.13) * 0.28 + vec3(0.6, 0.9, 0.88) * line * 0.5;
		ALPHA = 0.10 + line * 0.35;
	} else {
		float e = 0.012;
		vec2 slope = vec2(tide_height(world.xz + vec2(e, 0.0)) - top, tide_height(world.xz + vec2(0.0, e)) - top) / e;
		vec2 fine = vec2(cos(world.x * 60.0 + world.z * 21.0 + TIME * 2.6), cos(world.z * 71.0 - world.x * 17.0 - TIME * 2.1)) * 0.022;
		vec3 up = normalize(vec3(-slope.x * 1.3 - fine.x, 1.0, -slope.y * 1.3 - fine.y));
		NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
		float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 4.0);
		vec3 back = reflect(normalize(world - CAMERA_POSITION_WORLD), up);
		// Long lamps hang over the table.
		float lamp = smoothstep(0.10, 0.02, abs(back.z / max(back.y, 0.05) + 0.62)) * step(0.1, back.y);
		ROUGHNESS = 0.05;
		SPECULAR = 0.45;
		float crest = smoothstep(0.006, 0.035, top - tide_from.y);
		EMISSION = vec3(0.75, 0.92, 0.95) * lamp * 0.14 + vec3(0.03, 0.13, 0.14) * edge + vec3(0.35, 0.6, 0.6) * crest * 0.12;
		ALPHA = clamp(0.06 + edge * 0.55 + lamp * 0.08 + crest * 0.06, 0.0, 0.8);
	}
}
