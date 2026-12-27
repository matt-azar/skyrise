shader_type spatial;
// An initial being made: ink on parchment, size, gold leaf, paint and white lines. Gold answers the eye's movements.

uniform sampler2D design : filter_linear_mipmap_anisotropic, repeat_disable; // Ink, white lines, height of the gesso
uniform sampler2D work : filter_linear_mipmap, repeat_disable; // Size, leaf, burnish, white brushed on
uniform sampler2D paint : filter_linear_mipmap, repeat_disable; // Color, and how thick
uniform sampler2D parchment : source_color, filter_linear_mipmap, repeat_enable;
uniform float moist = 0.0;
uniform float glow = 0.12;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void fragment() {
	vec4 lines = texture(design, UV);
	vec4 done = texture(work, UV);
	vec4 color = texture(paint, UV);
	vec3 skin = texture(parchment, UV * 0.8).rgb * vec3(1.0, 0.97, 0.88);
	float size_on = smoothstep(0.2, 0.8, done.r);
	float leaf = smoothstep(0.18, 0.34, done.g);
	float stuck = smoothstep(0.55, 0.72, done.g);
	float shine = done.b;
	float crumple = noise(UV * 90.0) * 0.6 + noise(UV * 37.0 + 5.0) * 0.4;
	leaf *= mix(smoothstep(0.24, 0.34, crumple), 1.0, stuck); // Loose leaf is full of cracks
	// Slopes of the raised gold
	float step_ = 1.0 / 1024.0;
	float across = texture(design, UV + vec2(step_, 0.0)).b - texture(design, UV - vec2(step_, 0.0)).b;
	float down = texture(design, UV + vec2(0.0, step_)).b - texture(design, UV - vec2(0.0, step_)).b;
	vec2 bump = -vec2(across, down) * 1.6 * max(size_on, stuck);
	vec2 rough = vec2(noise(UV * 120.0) - 0.5, noise(UV * 120.0 + 31.0) - 0.5) * mix(1.3, 0.12, shine);
	vec2 tilt = bump + rough * leaf;
	vec3 normal = normalize(NORMAL + TANGENT * tilt.x + BINORMAL * tilt.y);
	NORMAL = mix(NORMAL, normal, max(leaf, size_on * 0.6));

	vec3 seen = mix(skin, color.rgb * (0.88 + 0.24 * noise(UV * 60.0)), color.a * 0.96);
	seen = mix(seen, vec3(0.74, 0.47, 0.39), size_on * 0.62 * (1.0 - leaf));
	seen = mix(seen, vec3(0.96, 0.95, 0.9), lines.g * done.a);
	seen = mix(seen, vec3(0.13, 0.1, 0.08), lines.r * 0.88 * (1.0 - leaf * (1.0 - stuck)));
	vec3 gold = mix(vec3(0.95, 0.72, 0.32), vec3(1.0, 0.74, 0.29), shine);
	float metal = leaf * (1.0 - lines.r * stuck);
	ALBEDO = mix(seen, gold, metal);
	METALLIC = metal * 0.9;
	ROUGHNESS = mix(mix(0.85, 0.3, size_on * moist), mix(0.5, 0.17, shine), metal);
	SPECULAR = 0.3;
	// What a dark room with a few small lamps would show in it
	vec3 mirrored = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float room = pow(0.5 + 0.5 * sin(mirrored.x * 6.3 + mirrored.z * 4.1 + 0.7), 5.0) * 0.75 + pow(0.5 + 0.5 * sin(mirrored.z * 9.7 - mirrored.x * 3.3), 14.0) * 0.8;
	vec2 cell = floor(UV * 300.0);
	vec3 facet = normalize(vec3(hash(cell) - 0.5, 1.6, hash(cell + 9.0) - 0.5));
	float glint = pow(max(dot(facet, normalize(mirrored * vec3(0.55, 1.0, 0.55))), 0.0), 420.0) * step(0.55, hash(cell + 3.0));
	EMISSION = seen * glow * (1.0 - metal) + gold * metal * (0.1 + room * mix(0.12, 0.55, shine) + glint * mix(0.5, 1.9, shine));
}
