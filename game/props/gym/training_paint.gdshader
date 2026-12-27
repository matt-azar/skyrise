shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
// Paint on the running track, worn where people run.

uniform sampler2D stencil : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;

varying vec3 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 part = fract(p);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(hash(cell), hash(floor(cell + vec2(1.0, 0.0) + 0.5)), part.x), mix(hash(floor(cell + vec2(0.0, 1.0) + 0.5)), hash(floor(cell + 1.0 + 0.5)), part.x), part.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float grain = noise(at.xz * 95.0);
	float broad = noise(at.xz * 2.3) * 0.6 + noise(at.xz * 9.0) * 0.4;
	float near = 1.0 - smoothstep(4.0, 12.0, length(VERTEX));
	float left = 1.0 - smoothstep(0.62, 0.95, broad * 0.75 + mix(0.5, grain, near) * 0.45) * 0.55;
	ALBEDO = COLOR.rgb * mix(0.94, 1.04, grain);
	ALPHA = texture(stencil, UV).r * left * COLOR.a;
	ROUGHNESS = 0.78;
}
