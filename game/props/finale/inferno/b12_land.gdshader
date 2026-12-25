shader_type spatial;
// Rock and mud in the rain: finale_rock.gdshader, but wet. Where the paint is 0 lies dirty snow and hail.
#include "b12_wet.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D second_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 second_tint : source_color = vec4(1.0);
uniform float bright = 1.0;
uniform float meters = 3.0;
uniform float second_meters = 2.0;
uniform float depth = 1.0;
uniform float wet = 1.0;
uniform float pits = 0.0; // Rain falling on it, for level ground.
uniform float water = -100.0; // How high the puddles stand, in the world. It is darkest and smoothest just above them.

varying vec3 place;
varying vec3 facing;

vec3 three(sampler2D from, vec3 p, vec3 w) {
	return texture(from, p.zy).rgb * w.x + texture(from, p.xz).rgb * w.y + texture(from, p.xy).rgb * w.z;
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 p = place / meters;
	float far = distance(CAMERA_POSITION_WORLD, place);
	vec3 near = three(rock_color, p, w);
	vec3 wide = three(rock_color, p.zxy * 0.23 + 0.37, w.zxy);
	vec3 color = near * mix(vec3(0.6), vec3(1.4), dot(wide, vec3(0.333)) * 1.6) * tint.rgb * bright;
	vec2 bump_x = texture(rock_normal, p.zy).xy * 2.0 - 1.0;
	vec2 bump_y = texture(rock_normal, p.xz).xy * 2.0 - 1.0;
	vec2 bump_z = texture(rock_normal, p.xy).xy * 2.0 - 1.0;
	vec3 bump = vec3(0.0, bump_x.y, bump_x.x) * w.x + vec3(bump_y.x, 0.0, bump_y.y) * w.y + vec3(bump_z.x, bump_z.y, 0.0) * w.z;
	float level = smoothstep(0.75, 0.97, n.y);
	// How much water stands or runs on it.
	float low = smoothstep(0.32, 0.0, place.y - water) * level;
	float runs = b12_cloud(vec2(dot(place.xz, vec2(0.7, 0.7)) * 5.0, place.y * 0.55 - TIME * 0.35)) * (1.0 - level);
	float gloss = clamp(max(low, 0.35 + 0.65 * smoothstep(0.35, 0.75, b12_cloud(place.xz * 1.3) + runs * 0.5)), 0.0, 1.0) * wet;
	float snow = 1.0 - smoothstep(0.35, 0.65, COLOR.a + (dot(near, vec3(0.333)) - 0.25) * 0.9);
	float crust = b12_cloud(place.xz * 9.0) * 0.5 + b12_cloud(place.xz * 27.0) * 0.5;
	vec3 white = mix(three(second_color, place / second_meters, w) * second_tint.rgb, color * 1.6, 0.2 + 0.45 * smoothstep(0.45, 0.8, b12_cloud(place.xz * 0.8 + 9.0)));
	color = mix(color * mix(1.0, 0.55, low), white * mix(0.7, 1.05, crust), snow);
	gloss *= 1.0 - 0.75 * snow;
	vec3 bent = n + depth * bump * (1.0 - 0.6 * low);
	bent.xz += b12_rings(place.xz * 5.5, TIME) * pits * level * gloss * 0.55 * exp(-far * 0.13) * (1.0 - snow);
	bent = normalize(bent);
	vec3 light = finale_light(place, bent, COLOR.r, COLOR.gb, 0.12);
	// In the last hall the eye is used to the light, and the hollows go black again.
	float used = b12_used(CAMERA_POSITION_WORLD);
	light *= mix(1.0, 0.42 * mix(0.3, 1.25, smoothstep(0.25, 0.85, COLOR.r)) * mix(0.55, 1.2, b12_cloud3(place * 0.55)), used);
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	vec3 film = normalize(mix(n, bent, 0.75)); // The water smooths what is under it.
	float edge = 0.035 + 0.6 * pow(1.0 - clamp(dot(film, view), 0.0, 1.0), 4.0);
	vec3 shine = b12_air(place, reflect(-view, film)) * edge * gloss * COLOR.r * mix(0.25, 1.0, COLOR.g) * mix(1.0, 1.7, used);
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = mix(0.85, 0.22, gloss);
	SPECULAR = 0.4;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.5;
	EMISSION = color * light + shine + b12_haze(CAMERA_POSITION_WORLD, place);
}
