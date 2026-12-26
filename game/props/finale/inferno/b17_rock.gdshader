shader_type spatial;
render_mode fog_disabled;
// The stone of Malebolge, "of an iron color", with gilding where the points' alpha is low.
#include "res://game/finale/finale_light.gdshaderinc"
#include "b17_ditch.gdshaderinc"
#include "res://game/finale/finale_sides.gdshaderinc"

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
// Only on Low, where slow light is worked out at the points.
varying vec3 ditch;
varying vec3 ditch_way;
varying vec4 air;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (finale_detail < 0.25) {
		vec3 way;
		ditch = ditch_near(place, way);
		ditch_way = way;
		air = pit_air(CAMERA_POSITION_WORLD, place);
	}
}

void fragment() {
	bool low_card = finale_detail < 0.25;
	vec3 n = normalize(facing + vec3(0.0, 0.0002, 0.0));
	// The points' normals melt into one another over long triangles. The face's own keep edges sharp and the grain in place.
	vec3 plain = normalize(cross(dFdx(place), dFdy(place)) + vec3(0.0, 0.0000001, 0.0));
	plain *= sign(dot(plain, CAMERA_POSITION_WORLD - place) + 0.0000001);
	vec3 w = pow(abs(normalize(mix(n, plain, 0.85))), vec3(5.0));
	n = normalize(mix(n, plain, mix(0.35, 0.6, cut)) + vec3(0.0, 0.0002, 0.0));
	w = sides_that_count(w);
	vec3 p = place / meters;
	float far = distance(CAMERA_POSITION_WORLD, place);
	float away = smoothstep(14.0, 80.0, far);
	// On Low the grain far away is its middle color, behind the air.
	float grain = low_card ? smoothstep(140.0, 95.0, far) : 1.0;
	vec3 near = vec3(0.121, 0.061, 0.032);
	if (grain + fwidth(grain) > 0.0) {
		near = mix(near, three(rock_color, p, w), grain);
	}
	// These tones are soft, so on Low the side that counts most is nearly always enough.
	vec3 broad = low_card ? max(w - 0.3, vec3(0.0)) : w;
	broad /= broad.x + broad.y + broad.z;
	vec3 wide = three(rock_color, p.zxy * 0.19 + 0.37, broad.zxy);
	near *= 0.55;
	float gray = dot(near, vec3(0.333));
	// Large tones first: the grain is only a little of it, so that the shape of the rock is what is seen.
	float tone = 0.034 * mix(0.5, 1.7, smoothstep(0.03, 0.13, dot(wide, vec3(0.333))));
	vec3 color = mix(vec3(tone), mix(vec3(gray), near, 0.12), mix(0.66, 0.3, away)) * tint.rgb * bright;
	// Leaf holds on in patches, and shows the grain of the stone under it.
	vec3 q = place / second_meters;
	float worn = 0.0;
	float gilt = 0.0;
	if (COLOR.a - fwidth(COLOR.a) < 0.46) { // With these two pictures there is never any leaf above that.
		worn = dot(three(second_color, q, w), vec3(0.333));
		float fine = dot(three(rock_color, p * 2.7 + 0.2, w), vec3(0.333)) * 0.5;
		gilt = 0.8 * smoothstep(0.52, 0.92, (1.0 - COLOR.a) * 0.95 + (worn - 0.13) * 1.6 - (fine - 0.05) * 3.5 - 0.10);
	}
	vec3 bent = n;
	// On Low the grain stops bending the light where it is finer than the dots of the screen.
	float bumps = (1.0 - 0.85 * away) * (low_card ? smoothstep(45.0, 25.0, far) : 1.0);
	if (bumps + fwidth(bumps) > 0.0) {
		bent = normalize(n + depth * bumps * mix(1.0, second_depth, gilt) * three_bump(rock_normal, p, w));
	}
	color = mix(color, second_tint.rgb * mix(0.25, 1.6, clamp(worn * 3.0, 0.0, 1.0)) * 0.26, gilt);
	// Bedding: dark seams that follow the layers, as an engraver would draw them.
	float layer = place.y * 0.62 + dot(wide, vec3(0.333)) * 0.7 + sin(place.x * 0.11 + place.z * 0.08) * 1.3;
	float seam = abs(fract(layer) - 0.5) * 2.0;
	color *= mix(1.0, mix(0.6, 1.03, smoothstep(0.0, 0.10, seam)), (1.0 - cut) * (1.0 - w.y) * exp(-far * 0.012) * (1.0 - gilt * 0.7));
	vec3 low = low_card ? ditch_on(ditch, ditch_way, bent) : ditch_light(place, bent);
	float open = COLOR.r * mix(0.45, 1.0, COLOR.r);
	vec3 light = finale_light(place, bent, open, COLOR.gb * vec2(1.0 / (1.0 + 7.0 * dot(low, vec3(0.4))), 1.0), 0.10) + low * open;
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	vec3 way_a = normalize(finale_key_a.xyz - place);
	float glint = pow(max(dot(bent, normalize(view + way_a)), 0.0), mix(26.0, 22.0, gilt)) * COLOR.g * mix(shine, 0.4, gilt) * exp(-far * 0.02);
	vec3 shines = mix(vec3(0.5), second_tint.rgb * 1.6, gilt) * finale_key_a_color.rgb * glint;
	if (gilt > 0.0) { // Only leaf mirrors the second light and the ditch.
		vec3 way_b = normalize(finale_key_b.xyz - place);
		float glint_b = pow(max(dot(bent, normalize(view + way_b)), 0.0), 18.0) * COLOR.b * gilt * 0.4 * exp(-far * 0.03);
		shines += mix(vec3(0.5), second_tint.rgb * 1.6, gilt) * (finale_key_b_color.rgb * glint_b + low * gilt * open * 0.35 * pow(max(dot(reflect(-view, bent), vec3(0.0, -1.0, 0.0)) + 0.4, 0.0), 2.0));
	}
	vec4 before = low_card ? air : pit_air(CAMERA_POSITION_WORLD, place);
	ALBEDO = color * 0.4 * exp(-far * 0.03);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = mix(roughness, second_roughness, gilt);
	SPECULAR = 0.3;
	AO = open;
	AO_LIGHT_AFFECT = 0.5;
	EMISSION = mix(color * light + shines, before.rgb, before.a);
}
