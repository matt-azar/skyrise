shader_type spatial;
// A sperm whale's tooth. `cut` is what the needle scratched, `ink` the cuts that took
// lampblack, `soft` the black still smeared on it (red) and how polished it is (green),
// `pricks` the pattern pricked through a paper.
uniform sampler2D cut_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D ink_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D soft_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D pricks_map : repeat_enable, filter_linear_mipmap;
uniform float texel = 0.0009765;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void fragment() {
	float cut = texture(cut_map, UV).r;
	float ink = texture(ink_map, UV).r;
	vec4 soft = texture(soft_map, UV);
	float right = texture(cut_map, UV + vec2(texel, 0)).r;
	float along = texture(cut_map, UV + vec2(0, texel)).r;
	float root = 1.0 - smoothstep(0.02, 0.2, UV.y);
	// Fine cracks run from root to tip, rings go around, and age has stained it.
	float crack = smoothstep(0.86, 1.0, noise(vec2(UV.x * 90.0, UV.y * 4.0 + noise(UV * 9.0) * 1.5))) * (0.25 + root);
	float rings = noise(vec2(UV.x * 6.0, UV.y * 95.0));
	float stain = noise(UV * vec2(7.0, 4.0) + 3.0);
	vec3 bone = mix(vec3(0.70, 0.60, 0.42), vec3(0.80, 0.735, 0.60), smoothstep(0.1, 0.85, UV.y + stain * 0.35));
	bone *= 0.95 + 0.07 * rings;
	bone = mix(bone, vec3(0.42, 0.29, 0.15), root * (0.45 + 0.3 * stain));
	bone = mix(bone, vec3(0.45, 0.34, 0.2), crack * 0.45);
	float shine = soft.g;
	bone = mix(bone * 0.93, bone * vec3(1.05, 1.04, 1.0), shine);
	float prick = texture(pricks_map, UV).r;
	vec3 color = mix(bone, vec3(0.3, 0.17, 0.08), prick * 0.75);
	color = mix(color, color * 0.74, cut * 0.7); // A dry scratch is hard to see.
	color = mix(color, vec3(0.022, 0.018, 0.015), smoothstep(0.08, 0.7, ink) * 0.96);
	float smear = clamp(soft.r * (0.75 + 0.5 * noise(UV * vec2(60.0, 24.0))), 0.0, 1.0);
	color = mix(color, vec3(0.03, 0.028, 0.026), smear * 0.93);
	ALBEDO = color;
	ROUGHNESS = clamp(mix(0.62, 0.2, shine) + smear * 0.35 + cut * 0.25, 0.1, 1.0);
	SPECULAR = 0.5;
	NORMAL = normalize(NORMAL + (TANGENT * (right - cut) + BINORMAL * (along - cut)) * 0.8 * (1.0 - smear));
	// Light goes a little way into ivory before it comes back.
	EMISSION = vec3(0.10, 0.055, 0.022) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0) * (1.0 - smear) * 0.6;
}
