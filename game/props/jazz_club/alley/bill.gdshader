shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// A poster pasted on boards: torn edges, wrinkles, rain stains. `peel` takes it off from its top corner.
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float seed = 0.0;
uniform float torn = 0.3;
uniform float peel = 0.0;
uniform vec2 size = vec2(0.6, 0.85);
uniform vec3 wash : source_color = vec3(0.86, 0.80, 0.70);

float lump(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	vec4 h = fract(sin(vec4(dot(i, vec2(12.9, 78.2)), dot(i + vec2(1, 0), vec2(12.9, 78.2)), dot(i + vec2(0, 1), vec2(12.9, 78.2)), dot(i + vec2(1, 1), vec2(12.9, 78.2)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

// How much paper is left at a point: below 0 there is none.
float left(vec2 at) {
	vec2 p = at * size;
	float rough = lump(p * 14.0 + seed) * 0.55 + lump(p * 47.0 + seed * 2.0) * 0.28 + lump(p * 150.0 + seed) * 0.17;
	float side = min(min(at.x * size.x, (1.0 - at.x) * size.x), min(at.y * size.y, (1.0 - at.y) * size.y));
	float edge = side - 0.022 * smoothstep(0.35, 0.75, lump(p * 6.0 + seed * 5.0)) * rough * 2.0;
	vec2 corner = vec2(fract(seed * 0.37) > 0.5 ? 1.0 : 0.0, fract(seed * 0.73) > 0.4 ? 0.0 : 1.0);
	float bite = distance(at * size, corner * size) - torn * (0.35 + 0.5 * rough);
	float way = fract(seed * 0.619) * 3.0 - 1.5, strips = step(0.55, fract(seed * 0.291 + 0.2));
	float across = (at.x - 0.5) * size.x * cos(way) + (at.y - 0.5) * size.y * sin(way) + 0.2 * (fract(seed * 0.83) - 0.5) + 0.05 * (lump(p * 5.0 + seed) - 0.5);
	float strip = mix(1.0, abs(across) - torn * 0.11 * (rough * 2.2 - 0.6) * smoothstep(-0.1, 0.6, lump(p * 3.0 + seed * 4.0)), strips);
	float gone = min(edge, min(bite, strip));
	float away = (at.x + (1.0 - at.y)) * 0.5 + (rough - 0.5) * 0.14;
	return min(gone, (1.1 - peel * 1.25 - away + 0.0) * 0.3);
}

void vertex() {
	float corner = clamp((UV.x + 1.0 - UV.y) * 0.5 - (1.0 - peel * 1.2), 0.0, 1.0) * step(0.001, peel);
	VERTEX.z += corner * 0.5;
	VERTEX.y -= corner * corner * 0.35;
}

void fragment() {
	float here = left(UV);
	if (here < 0.0) discard;
	vec2 p = UV * size;
	vec3 ink = texture(picture, UV).rgb;
	float fold = lump(vec2(p.x * 26.0 + seed, p.y * 5.0)) * 0.6 + lump(p * vec2(9.0, 33.0) + seed) * 0.4;
	float stain = smoothstep(0.42, 0.8, lump(vec2(p.x * 7.0 + seed * 3.0, p.y * 1.4)));
	ink = mix(ink, ink * wash * 0.82, 0.55 + 0.45 * stain);
	ink *= 0.88 + 0.2 * fold;
	float white = smoothstep(0.0015 + 0.011 * lump(p * 19.0 + seed), 0.0, here); // The paper's own white along a tear
	ink = mix(ink, vec3(0.70, 0.65, 0.55), white * 0.62);
	ALBEDO = FRONT_FACING ? ink : vec3(0.62, 0.57, 0.47);
	ROUGHNESS = 0.55 + 0.3 * fold;
	float s = 0.0015;
	float dx = lump(vec2((p.x + s) * 26.0 + seed, p.y * 5.0)) - lump(vec2(p.x * 26.0 + seed, p.y * 5.0));
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(-dx * 1.6, 0.0, 0.0, 0.0)).xyz);
}
