shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled, diffuse_lambert_wrap;
// Everything that stands in the forest: bark, needles, ferns, rocks, the bed.

#include "elsewhere.gdshaderinc"
#include "forest_air.gdshaderinc"

uniform sampler2D picture : source_color, repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;
uniform bool bumpy = false; // Only then are the tangents read, because plain shapes have none.
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 glow : source_color = vec3(0.0);
uniform float glow_power = 0.0;
uniform float around = 0.0; // Above 0, lays the picture on from three sides at this scale.
uniform float cut = 0.0; // Alpha below this is a hole.
uniform float sway = 0.0; // Metres at 10 m up, or at the tip of a leaf.
uniform bool leaf = false; // Thin, so light shines through and it moves in the wind.
uniform float moss = 0.0; // How much grows on upward faces.
uniform float ground = 0.0;

varying vec3 world;
varying vec3 upward;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	upward = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	if (sway > 0.0) {
		float high = max(world.y - ground, 0.0);
		float share = leaf ? 1.0 - UV.y : min(high * high * 0.01, 2.0);
		float wind = sin(TIME * 0.7 + world.x * 0.35 + world.z * 0.21) + 0.5 * sin(TIME * 1.9 + world.x + world.z * 1.3);
		vec3 push = vec3(0.8, 0.25, 0.5) * wind * sway * share;
		world += push;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	}
}

void fragment() {
	float depth = FRAGCOORD.z;
	if (!elsewhere(world, CAMERA_POSITION_WORLD, VIEW_MATRIX, PROJECTION_MATRIX, depth)) {
		discard;
	}
	DEPTH = depth;
	vec4 color;
	vec3 facing = normalize(upward);
	if (around > 0.0) {
		vec3 share = pow(abs(facing), vec3(6.0));
		share /= share.x + share.y + share.z;
		color = texture(picture, world.zy * around) * share.x + texture(picture, world.xz * around) * share.y + texture(picture, world.xy * around) * share.z;
	} else {
		color = texture(picture, UV);
		if (bumpy && !leaf) {
			vec2 bump = texture(bumps, UV).xy * 2.0 - 1.0;
			vec3 push = TANGENT * bump.x + BINORMAL * bump.y;
			NORMAL = normalize(NORMAL + push);
			facing = normalize(facing + push * mat3(VIEW_MATRIX) * 0.8);
		}
	}
	if (color.a < cut) {
		discard;
	}
	color.rgb *= tint.rgb * COLOR.rgb;
	if (moss > 0.0) {
		float grown = smoothstep(0.35, 0.75, facing.y * 0.6 + cloud(world.xz * 2.0 + world.y) * 0.6 + moss - 0.5);
		color.rgb = mix(color.rgb, vec3(0.07, 0.11, 0.03) * (0.6 + cloud(world.xz * 40.0)), grown);
	}
	float away = mist_share(world, CAMERA_POSITION_WORLD, ground);
	vec3 seen = leaf ? night_light(vec3(facing.x * 0.5, 0.6, facing.z * 0.5)) : night_light(facing * (FRONT_FACING ? 1.0 : -1.0));
	ALBEDO = color.rgb * (1.0 - away);
	ROUGHNESS = 1.0;
	if (leaf) {
		BACKLIGHT = color.rgb * 0.5 * (1.0 - away);
	}
	EMISSION = (color.rgb * seen + glow * glow_power) * (1.0 - away) + mist(world - CAMERA_POSITION_WORLD) * away;
}
