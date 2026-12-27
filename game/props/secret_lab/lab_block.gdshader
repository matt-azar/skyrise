shader_type spatial;
// Cinder block under many coats of paint: tan to the elbow, a magenta line, ivory above.

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 low : source_color = vec3(0.66, 0.565, 0.42);
uniform vec3 high : source_color = vec3(0.88, 0.86, 0.79);
uniform vec3 stripe : source_color = vec3(0.5, 0.11, 0.33);
uniform float ground = 204.0;
uniform float band = 1.25;
const vec2 BLOCK = vec2(0.4, 0.2);

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	bool sideways = abs(facing.x) > abs(facing.z);
	bool flat_top = abs(facing.y) > 0.6;
	float up = at.y - ground;
	vec2 uv = flat_top ? at.xz : vec2(sideways ? at.z : at.x, up);
	vec2 cell = vec2(uv.x / BLOCK.x + mod(floor(uv.y / BLOCK.y), 2.0) * 0.5, uv.y / BLOCK.y);
	vec2 part = fract(cell);
	vec2 edge = min(part, 1.0 - part) * BLOCK;
	float wide = max(fwidth(uv.x) + fwidth(uv.y), 0.0004);
	float near = clamp(0.006 / wide, 0.0, 1.0);
	// The joints are rounded over by paint, so they shade softly and are hardly darker.
	vec2 dip = (1.0 - smoothstep(vec2(0.0), vec2(0.009 + wide), edge)) * near;
	float joint = max(dip.x, dip.y);
	float dirt = dot(texture(paint, uv * 0.42).rgb, vec3(0.33));
	float grain = dot(texture(paint, uv * 2.3).rgb, vec3(0.33));
	float broad = dot(texture(paint, uv * 0.07).rgb, vec3(0.33));
	vec3 color = up < band ? low : high;
	color = mix(color, stripe, step(band, up) * step(up, band + 0.06) * smoothstep(0.1, 0.24, dirt + 0.2));
	color *= (0.74 + 0.3 * dirt + 0.14 * grain) * (0.92 + 0.16 * broad);
	color *= 0.985 + 0.03 * fract(sin(dot(floor(cell + 0.001), vec2(12.9, 78.2))) * 437.5);
	color *= mix(1.0, 0.78, (1.0 - smoothstep(0.08, 0.34, up)) * (0.5 + 0.7 * dirt)); // Mops and boots
	ALBEDO = clamp(color * (1.0 - joint * 0.13), 0.0, 1.0);
	vec2 lean = vec2(part.x < 0.5 ? -dip.x : dip.x, part.y < 0.5 ? -dip.y : dip.y) * (flat_top ? 0.0 : 0.3);
	vec3 across = sideways ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	float rough = (grain - dirt) * 0.05 * near;
	vec3 bent = normalize(facing + across * (lean.x + rough) + vec3(0.0, lean.y + rough, 0.0) * (flat_top ? 0.0 : 1.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = 0.5 + 0.18 * grain;
	SPECULAR = 0.4;
}
