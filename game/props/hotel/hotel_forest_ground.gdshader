shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, diffuse_lambert_wrap;
// The forest floor: leaf litter and moss, a stream bed, and a hotel carpet that
// runs in from the door and slowly stops being one.

#include "elsewhere.gdshaderinc"
#include "forest_air.gdshaderinc"

uniform sampler2D litter : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D litter_bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D moss : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D carpet : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float ground = 0.0;

varying vec3 world;
varying vec3 upward;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	upward = NORMAL;
}

void fragment() {
	float depth = FRAGCOORD.z;
	if (!elsewhere(world, CAMERA_POSITION_WORLD, VIEW_MATRIX, PROJECTION_MATRIX, depth)) {
		discard;
	}
	DEPTH = depth;
	// COLOR: r is metres from the middle of the path over 2, g how far along it, b wet.
	vec2 at = world.xz;
	float patches = cloud(at * 0.7);
	float grain = cloud(at * 9.0);
	vec3 color = texture(litter, at * 0.42).rgb * vec3(0.62, 0.55, 0.45);
	vec3 green = texture(moss, at * 0.9).rgb * vec3(0.55, 0.62, 0.42) * (0.55 + 0.7 * grain);
	float from_path = COLOR.r * 2.0;
	float along = COLOR.g;
	float mossy = smoothstep(0.42, 0.6, patches + 0.12 * grain) * 0.85;
	mossy = max(mossy, smoothstep(1.3, 0.5, from_path + patches * 0.5) * 0.9);
	color = mix(color, green, mossy);
	float edge = 0.62 - along * 0.5 + (grain - 0.5) * (0.12 + along * 0.9) + (patches - 0.5) * along * 1.2;
	float woven = smoothstep(0.02, -0.03, from_path - edge) * smoothstep(0.92, 0.5, along + (grain - 0.5) * 0.7);
	vec3 rug = texture(carpet, at * 0.5).rgb * vec3(0.55, 0.52, 0.5) * 1.5;
	color = mix(color, rug * mix(vec3(1.0), vec3(0.6, 0.85, 0.5), along), woven);
	color *= mix(1.0, 0.35, COLOR.b);
	vec3 bump = texture(litter_bumps, at * 0.42).xyz * 2.0 - 1.0;
	vec3 facing = normalize(upward + vec3(bump.x, 0.0, -bump.y) * 0.7 * (1.0 - woven));
	float away = mist_share(world, CAMERA_POSITION_WORLD, ground);
	NORMAL = normalize(mat3(VIEW_MATRIX) * facing);
	ALBEDO = color * (1.0 - away);
	ROUGHNESS = 1.0;
	EMISSION = color * night_light(facing) * (1.0 - away) + mist(world - CAMERA_POSITION_WORLD) * away;
}
