shader_type spatial;
render_mode fog_disabled;
// The stone of Malebolge, "of an iron color", with gilding where the points' alpha is low.
#include "res://game/finale/finale_light.gdshaderinc"
#include "b17_ditch.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D second_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D second_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 second_tint : source_color = vec4(1.0);
uniform float bright = 1.0;
uniform float meters = 3.0;
uniform float second_meters = 2.0;
uniform float depth = 1.0;
uniform float second_depth = 1.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.9;
uniform float second_roughness : hint_range(0.0, 1.0) = 0.9;
uniform float shine = 0.0;
uniform float cut = 0.0; // Stone of a mason: it has no layers, and its edges are worn pale.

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
	vec3 n = normalize(facing + vec3(0.0, 0.0002, 0.0));
	// The points' normals melt into one another over long triangles. The face's own keep edges sharp and the grain in place.
	vec3 plain = normalize(cross(dFdx(place), dFdy(place)) + vec3(0.0, 0.0000001, 0.0));
	plain *= sign(dot(plain, CAMERA_POSITION_WORLD - place) + 0.0000001);
	vec3 w = pow(abs(normalize(mix(n, plain, 0.85))), vec3(5.0));
	n = normalize(mix(n, plain, mix(0.35, 0.6, cut)) + vec3(0.0, 0.0002, 0.0));
	w /= w.x + w.y + w.z;
	vec3 p = place / meters;
	float far = distance(CAMERA_POSITION_WORLD, place);
	float away = smoothstep(14.0, 80.0, far);
	vec3 near = three(rock_color, p, w);
	vec3 wide = three(rock_color, p.zxy * 0.19 + 0.37, w.zxy);
	near *= 0.55;
	float gray = dot(near, vec3(0.333));
	// Large tones first: the grain is only a little of it, so that the shape of the rock is what is seen.
	float tone = 0.034 * mix(0.5, 1.7, smoothstep(0.03, 0.13, dot(wide, vec3(0.333))));
	vec3 color = mix(vec3(tone), mix(vec3(gray), near, 0.12), mix(0.66, 0.3, away)) * tint.rgb * bright;
	vec2 bump_x = texture(rock_normal, p.zy).xy * 2.0 - 1.0;
	vec2 bump_y = texture(rock_normal, p.xz).xy * 2.0 - 1.0;
	vec2 bump_z = texture(rock_normal, p.xy).xy * 2.0 - 1.0;
	// Leaf holds on in patches, and shows the grain of the stone under it.
	vec3 q = place / second_meters;
	vec3 old = three(second_color, q, w);
	float worn = dot(old, vec3(0.333));
	float fine = dot(three(rock_color, p * 2.7 + 0.2, w), vec3(0.333)) * 0.5;
	float gilt = smoothstep(0.52, 0.64, (1.0 - COLOR.a) * 0.95 + (worn - 0.13) * 1.6 - (fine - 0.05) * 3.5 - 0.10);
	vec3 bent = normalize(n + depth * (1.0 - 0.85 * away) * mix(1.0, second_depth, gilt) * (vec3(0.0, bump_x.y, bump_x.x) * w.x + vec3(bump_y.x, 0.0, bump_y.y) * w.y + vec3(bump_z.x, bump_z.y, 0.0) * w.z));
	color = mix(color, second_tint.rgb * mix(0.25, 1.6, clamp(worn * 3.0, 0.0, 1.0)) * 0.45, gilt);
	// Bedding: dark seams that follow the layers, as an engraver would draw them.
	float layer = place.y * 0.62 + dot(wide, vec3(0.333)) * 0.7 + sin(place.x * 0.11 + place.z * 0.08) * 1.3;
	float seam = abs(fract(layer) - 0.5) * 2.0;
	color *= mix(1.0, mix(0.6, 1.03, smoothstep(0.0, 0.10, seam)), (1.0 - cut) * (1.0 - w.y) * exp(-distance(CAMERA_POSITION_WORLD, place) * 0.012) * (1.0 - gilt * 0.7));
	vec3 low = ditch_light(place, bent);
	float open = COLOR.r * mix(0.45, 1.0, COLOR.r);
	vec3 light = finale_light(place, bent, open, COLOR.gb * vec2(1.0 / (1.0 + 7.0 * dot(low, vec3(0.4))), 1.0), 0.10) + low * open;
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	vec3 way_a = normalize(finale_key_a.xyz - place);
	vec3 way_b = normalize(finale_key_b.xyz - place);
	float glint = pow(max(dot(bent, normalize(view + way_a)), 0.0), mix(26.0, 22.0, gilt)) * COLOR.g * mix(shine, 0.9, gilt) * exp(-far * 0.02);
	float glint_b = pow(max(dot(bent, normalize(view + way_b)), 0.0), 18.0) * COLOR.b * gilt * exp(-far * 0.03);
	ALBEDO = color * 0.4 * exp(-far * 0.03);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = mix(roughness, second_roughness, gilt);
	SPECULAR = 0.3;
	AO = open;
	AO_LIGHT_AFFECT = 0.5;
	EMISSION = pit_veil(color * light + mix(vec3(0.5), second_tint.rgb * 1.6, gilt) * (finale_key_a_color.rgb * glint + finale_key_b_color.rgb * glint_b + low * gilt * open * 0.8 * pow(max(dot(reflect(-view, bent), vec3(0.0, -1.0, 0.0)) + 0.4, 0.0), 2.0)), CAMERA_POSITION_WORLD, place);
}
