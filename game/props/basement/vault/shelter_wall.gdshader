shader_type spatial;
// Painted cinder block: a dark band to the elbow, a yellow line, pale paint above.

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 low : source_color = vec3(0.36, 0.41, 0.37);
uniform vec3 high : source_color = vec3(0.66, 0.68, 0.6);
uniform vec3 stripe : source_color = vec3(0.86, 0.66, 0.12);
uniform float ground = -24.0;
uniform float band = 1.2;
uniform vec2 block = vec2(0.4, 0.2);

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	bool sideways = abs(facing.x) > abs(facing.z);
	vec2 uv = abs(facing.y) > 0.6 ? at.xz : vec2(sideways ? at.z : at.x, at.y - ground);
	float up = at.y - ground;
	vec2 cell = vec2(uv.x + mod(floor(uv.y / block.y), 2.0) * block.x * 0.5, uv.y) / block;
	vec2 id = floor(cell);
	vec2 part = fract(cell);
	vec2 edge = min(part, 1.0 - part) * block;
	float wide = max(fwidth(uv.x) + fwidth(uv.y), 0.0005);
	float near = clamp(0.012 / wide, 0.0, 1.0);
	float joint = (1.0 - smoothstep(0.003, 0.011 + wide, min(edge.x, edge.y))) * near;
	vec3 worn = texture(paint, uv * 0.42).rgb;
	float dirt = dot(worn, vec3(0.33));
	vec3 color = up < band ? low : high;
	color = mix(color, stripe, step(band, up) * step(up, band + 0.075));
	color *= (0.72 + 0.5 * dirt) * (0.96 + 0.06 * fract(sin(dot(id, vec2(12.9, 78.2))) * 437.5));
	color *= mix(1.0, 0.7, 1.0 - smoothstep(0.0, 0.16, up)); // Scuffed along the floor.
	ALBEDO = color * (1.0 - joint * 0.3);
	vec2 lean = vec2(part.x < 0.5 ? -1.0 : 1.0, part.y < 0.5 ? -1.0 : 1.0) * joint * 0.5 * vec2(step(edge.x, edge.y), step(edge.y, edge.x));
	vec3 across = sideways ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 bent = normalize(facing + across * lean.x + vec3(0.0, lean.y, 0.0) * step(abs(facing.y), 0.6));
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = 0.55 + joint * 0.2;
	SPECULAR = 0.4;
}
