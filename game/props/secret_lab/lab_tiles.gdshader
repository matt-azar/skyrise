shader_type spatial;
// A ceiling of glued acoustic tiles, a foot square, with rows of small holes.

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 color : source_color = vec3(0.86, 0.85, 0.79);
const float TILE = 0.305;
varying vec3 at;
varying float under;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	under = abs(normalize(mat3(MODEL_MATRIX) * NORMAL).y);
}

void fragment() {
	vec2 uv = at.xz / TILE;
	vec2 cell = floor(uv);
	vec2 part = fract(uv);
	vec2 edge = min(part, 1.0 - part) * TILE;
	float wide = max(fwidth(at.x) + fwidth(at.z), 0.0004);
	float near = clamp(0.008 / wide, 0.0, 1.0);
	float seam = (1.0 - smoothstep(0.001, 0.0035 + wide, min(edge.x, edge.y))) * near;
	// Eleven holes a side. Far off they only make the tile a little darker.
	vec2 pit = (fract(part * 12.0 + 0.5) - 0.5) * TILE / 12.0;
	vec2 row = floor(part * 12.0 + 0.5);
	float inside = step(0.5, min(row.x, row.y)) * step(max(row.x, row.y), 11.5);
	float close = clamp(0.0035 / wide, 0.0, 1.0);
	float hole = mix(0.07, 1.0 - smoothstep(0.0018, 0.0026 + wide * 0.5, length(pit)), close) * inside;
	float dirt = dot(texture(paint, at.xz * 0.21).rgb, vec3(0.33));
	float shade = 0.965 + 0.05 * fract(sin(dot(cell + 0.5, vec2(12.9, 78.2))) * 437.5);
	vec3 made = color * (0.84 + 0.26 * dirt) * shade;
	ALBEDO = clamp(mix(color * 0.95, made * (1.0 - 0.3 * seam) * (1.0 - 0.75 * hole), step(0.6, under)), 0.0, 1.0);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
