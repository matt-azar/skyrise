shader_type spatial;
// The ground of the garden: grass and trodden earth, marble where it is steep, and the pebbles of the
// streams. The points' alpha is 1 where grass grows.
render_mode shadows_disabled;
#include "p86_day.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D second_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic; // Grass.
uniform sampler2D second_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D earth : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pebbles : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 second_tint : source_color = vec4(1.0);
uniform float bright = 1.0;
uniform float meters = 3.0;
uniform float second_meters = 2.0;
uniform float depth = 1.0;
uniform float water = 11.76; // In the world.

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

float caustic(vec2 p) {
	float n = sin(p.x * 4.1 + TIME * 0.9 + sin(p.y * 3.3 + TIME * 0.6) * 1.6) + sin(p.y * 4.7 - TIME * 0.8 + sin(p.x * 3.9 - TIME * 0.5) * 1.6);
	return pow(max(1.0 - abs(n) * 0.55, 0.0), 3.0);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 p = place / meters;
	vec3 rock = texture(rock_color, p.zy).rgb * w.x + texture(rock_color, p.xz).rgb * w.y + texture(rock_color, p.xy).rgb * w.z;
	rock = mix(rock, vec3(dot(rock, vec3(0.3, 0.55, 0.15))), 0.55) * tint.rgb * bright;
	vec2 rock_bump = texture(rock_normal, p.xz).xy * 2.0 - 1.0;
	vec2 q = place.xz / second_meters;
	float wide = texture(second_color, q * 0.13).g;
	vec3 grass = texture(second_color, q).rgb * second_tint.rgb * mix(0.7, 1.5, smoothstep(0.15, 0.5, wide));
	vec2 bump = texture(second_normal, q).xy * 2.0 - 1.0;
	vec4 seen = texture(ground_map, (place.xz - vec2(32.0, -52.0)) / 104.0);
	vec3 soil = texture(earth, place.xz / 2.4).rgb;
	float worn = smoothstep(0.35, 0.95, seen.g * 0.8 + (dot(soil, vec3(0.5)) - 0.25));
	vec3 color = mix(grass, soil * vec3(0.85, 0.80, 0.68), worn * 0.85);
	float green = smoothstep(0.35, 0.65, COLOR.a + (wide - 0.3) * 0.5);
	color = mix(rock, color, green);
	float under = smoothstep(water + 0.10, water - 0.05, place.y) * smoothstep(0.2, 0.6, n.y);
	vec3 stones = texture(pebbles, place.xz / 2.1, 0.8).rgb;
	stones = mix(vec3(dot(stones, vec3(0.333))), stones, 0.7) * 0.85 + 0.12; // Wet, and seen through water that hides nothing.
	color = mix(color, stones * vec3(0.92, 0.80, 0.54), under);
	vec3 bent = normalize(n + vec3(mix(rock_bump.x, bump.x, green), 0.0, mix(rock_bump.y, bump.y, green)) * depth);
	float sunny = seen.r * COLOR.b;
	vec3 light = finale_light(place, bent, COLOR.r * mix(0.75, 1.0, seen.b), vec2(COLOR.g, 0.0), 0.2);
	// The sun is low, so the ground takes it from the side: tufts and stones catch more than the slope says.
	light += finale_key_b_color.rgb * sunny * clamp(dot(bent, finale_key_b.xyz) * 0.9 + 0.12, 0.0, 1.0);
	light *= 1.0 + under * sunny * caustic(place.xz * 1.1) * 1.3;
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.5;
	EMISSION = color * light;
}
