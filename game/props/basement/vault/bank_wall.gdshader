shader_type spatial;
// The bank's walls: a black skirting, green marble, a bronze line, then cream slabs.

uniform sampler2D cream : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float ground = -24.0;
uniform float dado = 1.12;
uniform vec2 slab = vec2(1.6, 0.92);

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec2 uv = abs(facing.y) > 0.6 ? at.xz : vec2(abs(facing.x) > abs(facing.z) ? at.z : at.x, at.y - ground);
	float up = at.y - ground;
	float row = floor((up - dado) / slab.y);
	vec2 cell = vec2(uv.x + mod(row, 2.0) * slab.x * 0.5, up - dado) / slab;
	vec2 id = floor(cell);
	vec2 edge = min(fract(cell), 1.0 - fract(cell)) * slab;
	float wide = max(fwidth(uv.x), 0.0005);
	float joint = 1.0 - smoothstep(0.002, 0.004 + wide, min(edge.x, edge.y));
	vec3 stone = texture(cream, uv * 0.55 + fract(id * vec2(0.37, 0.61))).rgb * (0.86 + 0.1 * fract(sin(dot(id, vec2(12.9, 78.2))) * 437.5));
	stone = mix(stone * vec3(1.0, 0.95, 0.86), vec3(0.32, 0.26, 0.19), joint * 0.7);
	vec3 green = texture(dark, uv * 0.6).rgb * vec3(0.5, 1.25, 0.85);
	vec3 black = texture(dark, uv * 0.6).rgb * 0.6;
	float line = step(dado - 0.035, up) * step(up, dado);
	float low = 1.0 - step(dado - 0.035, up);
	float skirt = 1.0 - step(0.16, up);
	ALBEDO = mix(mix(mix(stone, vec3(0.42, 0.27, 0.13), line), green, low), black, skirt);
	METALLIC = line * 0.85;
	ROUGHNESS = mix(0.34, 0.2, low) + joint * 0.3;
	SPECULAR = 0.5;
}
