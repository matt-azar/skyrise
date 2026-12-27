shader_type spatial;
// The ordinary underwater surface: rocks, sand, plants and animals.
render_mode unshaded, shadows_disabled, fog_disabled;

#include "water.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0);
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform float picture_scale = 0.0; // Repeats for each meter. 0 leaves the picture out.
uniform vec3 shine_color : source_color = vec3(0.0); // Always shines.
uniform vec3 glow_color : source_color = vec3(0.0); // Shines under black light and in the dark.
uniform float sway = 0.0; // Meters the top moves, for plants. Vertex color alpha says how loose.
uniform float speckle = 0.0; // Uneven color, for rock and sand.

varying vec3 world;
varying vec3 normal_out;

float grain(vec3 p) {
	return fract(sin(dot(floor(p), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

float cloud(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(0.0, 1.0, fract(p));
	vec2 e = vec2(0.0, 1.0);
	return mix(
		mix(mix(grain(i), grain(floor(i + e.yxx + 0.5)), f.x), mix(grain(floor(i + e.xyx + 0.5)), grain(floor(i + e.yyx + 0.5)), f.x), f.y),
		mix(mix(grain(floor(i + e.xxy + 0.5)), grain(floor(i + e.yxy + 0.5)), f.x), mix(grain(floor(i + e.xyy + 0.5)), grain(floor(i + e.yyy + 0.5)), f.x), f.y), f.z);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (sway > 0.0) {
		float loose = COLOR.a * sway;
		world.x += sin(TIME * 0.7 + world.z * 1.3 + world.y * 0.9) * loose;
		world.z += cos(TIME * 0.55 + world.x * 1.1 + world.y * 0.8) * loose * 0.7;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	}
	normal_out = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 base = color * COLOR.rgb;
	vec3 normal = normalize(normal_out);
	if (picture_scale > 0.0) {
		vec3 w = pow(abs(normal), vec3(4.0));
		w /= w.x + w.y + w.z;
		vec3 p = world * picture_scale;
		base *= texture(picture, p.zy).rgb * w.x + texture(picture, p.xz).rgb * w.y + texture(picture, p.xy).rgb * w.z;
	}
	if (speckle > 0.0) {
		base *= mix(1.0, cloud(world * 5.0) * 0.8 + cloud(world * 21.0) * 0.7 + 0.25, speckle);
	}
	ALBEDO = underwater(base, normal, world, CAMERA_POSITION_WORLD, shine_color + glow_color * COLOR.rgb * glow);
}
