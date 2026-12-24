shader_type spatial;
render_mode unshaded;
// Paint, plastic, metal and wood in the thirteenth floor's own light.

#include "res://game/props/yellow/light.gdshaderinc"

uniform sampler2D stains : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D face : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec4 color : source_color = vec4(1.0);
uniform float gloss = 0.1; // How much of the ceiling it shows.
uniform float grain = 0.0; // Wood, along the longest side.
uniform float dirt = 0.12;
uniform float glow = 0.0;

varying vec3 world;
varying vec3 out_of;
varying vec3 own;

void vertex() {
	own = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_of = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 normal = normalize(out_of);
	vec3 paint = color.rgb * texture(face, UV).rgb;
	vec2 flat_at = abs(normal.y) > 0.6 ? own.xz : vec2(own.x + own.z, own.y);
	vec3 marks = texture(stains, flat_at * 0.9 + 0.3).rgb;
	paint *= 1.0 - dirt * marks.g * 0.8;
	if (grain > 0.0) {
		vec2 way = abs(normal.y) > 0.6 ? flat_at : flat_at.yx;
		float rings = texture(stains, vec2(way.x * 0.3, way.y * 5.0)).g * 0.6 + texture(stains, vec2(way.x * 1.0, way.y * 19.0)).b * 0.4;
		paint *= mix(1.0, 0.72 + 0.5 * rings, grain);
	}
	vec3 light = room_light(world, normal);
	vec3 eye = normalize(world - CAMERA_POSITION_WORLD);
	vec3 seen = reflect(eye, normal);
	float rim = pow(1.0 - clamp(-dot(eye, normal), 0.0, 1.0), 4.0);
	float up = smoothstep(0.15, 0.95, seen.y);
	vec3 shine = light * mix(0.30, 1.5, up) * gloss * (0.22 + 0.78 * rim);
	ALBEDO = paint * light * (1.0 - gloss * 0.5) + mix(shine, shine * paint * 2.0, step(0.6, gloss)) + paint * glow;
}
