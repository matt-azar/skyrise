shader_type spatial;
// A block of rock with a fossil in it. `work` holds what is left to clear:
// rock in red, dust in green, scratches in blue and loose chips in alpha.

uniform sampler2D fossil_color : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D fossil_normal : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : filter_linear, repeat_disable;
uniform sampler2D work : filter_linear, repeat_disable;
uniform vec2 size = vec2(0.36, 0.27);
uniform float depth = 0.035;
uniform vec3 rock : source_color = vec3(0.5);
uniform float shift = 0.0;

varying float side;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

float rough(vec2 uv) {
	vec2 p = (uv + shift) * vec2(4.0, 3.0);
	return noise(p * 2.0) * 0.5 + noise(p * 5.3) * 0.28 + noise(p * 13.0) * 0.15 + noise(p * 31.0) * 0.07;
}

float rock_top(vec2 uv) {
	float left = textureLod(work, uv, 0.0).r;
	return left * 1.12 + (rough(uv) - 0.5) * 0.3 * smoothstep(0.02, 0.5, left);
}

void vertex() {
	side = COLOR.r;
	if (side < 0.5) {
		VERTEX.y = max(textureLod(relief, UV, 0.0).r, rock_top(UV)) * depth + 0.006;
	}
}

void fragment() {
	vec2 step_uv = vec2(1.0 / 300.0, 1.0 / 225.0);
	float bone = texture(relief, UV).r;
	float top = rock_top(UV);
	vec4 left = texture(work, UV);
	float shown = smoothstep(-0.015, 0.015, bone - top);
	float right_of = rock_top(UV + vec2(step_uv.x, 0));
	float below = rock_top(UV + vec2(0, step_uv.y));
	vec3 rock_normal = normalize(vec3((top - right_of) * depth / (step_uv.x * size.x), 1.0, (top - below) * depth / (step_uv.y * size.y)));
	vec3 n = texture(fossil_normal, UV).xyz * 2.0 - 1.0;
	n.xy *= 1.7;
	vec3 bone_normal = normalize(vec3(n.x, n.z, -n.y));
	float grain = noise((UV + shift) * vec2(220.0, 165.0));
	vec3 rock_look = rock * (0.42 + 0.62 * rough(UV * 1.7 + 0.3) + 0.24 * grain);
	vec2 near = step_uv * 3.0;
	float rim = (textureLod(relief, UV + near, 0.0).r + textureLod(relief, UV - near, 0.0).r + texture(relief, UV + vec2(near.x, -near.y)).r + texture(relief, UV + vec2(-near.x, near.y)).r) * 0.25;
	vec3 bone_look = texture(fossil_color, UV).rgb * (0.8 - clamp((rim - bone) * 7.0, -0.25, 0.55));
	// Walls of rock around a cleared spot keep the light out.
	vec2 far = step_uv * 5.0;
	float around = (rock_top(UV + vec2(far.x, 0)) + rock_top(UV - vec2(far.x, 0)) + rock_top(UV + vec2(0, far.y)) + rock_top(UV - vec2(0, far.y))) * 0.25;
	float shade = 1.0 - clamp((around - max(top, bone)) * 1.6, 0.0, 0.6);
	vec3 look = mix(rock_look, bone_look, shown);
	look = mix(look, vec3(0.78, 0.73, 0.64), left.b * 0.75 * shown);
	float dust = left.g * (0.55 + 0.45 * grain);
	vec3 pale = mix(rock * 1.35, vec3(0.72, 0.67, 0.58), 0.4);
	look = mix(look, pale, dust * 0.85);
	float chip = smoothstep(0.55, 0.62, noise((UV + shift) * vec2(120.0, 90.0)) * 0.55 + left.a * 0.62);
	look = mix(look, rock * (0.7 + grain * 0.8), chip);
	vec3 normal = normalize(mix(rock_normal, bone_normal, shown * (1.0 - dust * 0.6)));
	normal = normalize(normal + vec3(grain - 0.5, 0.0, noise(UV * 190.0) - 0.5) * chip * 1.4);
	ALBEDO = look * shade;
	ROUGHNESS = mix(0.95, 0.55, shown * (1.0 - dust));
	SPECULAR = 0.35;
	if (side > 0.004) {
		// Seen edge on the steps can be nothing, and one invalid dot blackens a whole room's reflection.
		vec3 face = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)) + VIEW * 1e-12);
		NORMAL = dot(face, VIEW) < 0.0 ? -face : face;
		ALBEDO = rock * (0.5 + 0.7 * noise(UV * 40.0 + side * 9.0));
		ROUGHNESS = 0.95;
	} else {
		NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normal, 0.0)).xyz);
	}
}
