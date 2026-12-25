shader_type spatial;
// Clear ice cut to a shape. See RestLarderIce.
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley, specular_schlick_ggx;

#include "ice.gdshaderinc"

void fragment() {
	if (inner > 0.0 && reach < inner - 0.0004) {
		discard;
	}
	// Every cut is a flat face, so the light catches each by itself.
	vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)) + VIEW * 1e-12);
	facet = dot(facet, VIEW) < 0.0 ? -facet : facet;
	NORMAL = facet;
	float edge = pow(1.0 - clamp(dot(facet, VIEW), 0.0, 1.0), 2.5);
	// What is deep inside shifts against the surface as you walk round it.
	vec3 into = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz;
	vec3 deep = place + into * 0.05;
	float mist = smoothstep(0.45, 0.9, cloud(deep * 26.0)) * smoothstep(0.13, 0.0, length(deep.xz));
	float crack = smoothstep(0.035, 0.0, abs(cloud(deep * 14.0 + 7.0) - 0.5)) * 0.35;
	float bubble = step(0.985, random(floor(deep * 260.0))) * 0.5;
	float white = clamp(mist * 0.4 + crack + bubble, 0.0, 1.0);
	ALBEDO = mix(tint * 0.75, vec3(0.94, 0.98, 1.0), clamp(white + edge * 0.5, 0.0, 1.0));
	ROUGHNESS = 0.07;
	SPECULAR = 0.75;
	RIM = 0.5;
	EMISSION = tint * (0.05 + 0.16 * edge);
	ALPHA = clamp(0.4 + edge * 0.5 + white * 0.35, 0.0, 0.96);
}
