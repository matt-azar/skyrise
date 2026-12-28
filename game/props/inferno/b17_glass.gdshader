shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque;
// Reeded glass in the partitions. Each desk lamp behind it is a pale glow, broken into threads by the flutes.
#include "b17_plan.gdshaderinc"

varying vec3 at;
varying vec3 face;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(0.0, BASE, 0.0);
	face = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	float along = abs(face.x) > abs(face.z) ? at.z : at.x;
	float flute = fract(along / 0.028) - 0.5;
	float near_ = 1.0 - smoothstep(0.25, 0.9, fwidth(along / 0.028));
	float curve = flute * near_;
	vec2 aside = abs(face.x) > abs(face.z) ? vec2(0.0, 1.0) : vec2(1.0, 0.0);
	float lamp = textureLod(peel_map, plan_uv(at.xz + aside * curve * 0.5), 0.0).b;
	lamp *= lamp;
	float up = (at.y - 1.14) / 0.62;
	float glow = lamp * exp(-up * up) * 2.3 + 0.05 * exp(-(2.42 - at.y) * 2.0);
	ALBEDO = vec3(0.20, 0.215, 0.19) * (0.75 + 0.5 * abs(curve) * 2.0);
	ROUGHNESS = 0.32;
	SPECULAR = 0.5;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(aside.x, 0.0, aside.y, 0.0)).xyz * curve * 0.9);
	EMISSION = mix(vec3(0.62, 0.70, 0.44), vec3(1.0, 0.92, 0.70), clamp(glow * 0.8, 0.0, 1.0)) * glow;
	ALPHA = clamp(0.60 + 0.20 * abs(curve) * 2.0 + glow * 0.2, 0.0, 0.92);
}

void light() {
	float mine = own_lamp(at.y, (INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz, ATTENUATION) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * mine * (0.35 + 0.65 * max(dot(NORMAL, LIGHT), 0.0)) / PI;
	SPECULAR_LIGHT += LIGHT_COLOR * mine * pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 60.0) * 0.4;
}
