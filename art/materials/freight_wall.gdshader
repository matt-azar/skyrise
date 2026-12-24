shader_type spatial;
// Two-tone institutional paint: gloss green to shoulder height, cream above.

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float ground = -12.0; // The floor's height in the world.
uniform float dado = 1.45;
uniform vec3 low : source_color = vec3(0.17, 0.29, 0.21);
uniform vec3 high : source_color = vec3(0.72, 0.71, 0.58);
varying vec3 at;
varying vec3 way;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec2 uv = abs(way.x) > abs(way.z) ? at.zy : at.xy;
	if (abs(way.y) > 0.7) {
		uv = at.xz;
	}
	float grain = dot(texture(paint, uv * 0.45).rgb, vec3(0.45, 0.45, 0.1)) * 1.25;
	float stain = texture(paint, uv * vec2(0.31, 0.05)).g;
	float y = at.y - ground;
	float up = smoothstep(dado - 0.003, dado + 0.003, y);
	float line = smoothstep(0.034, 0.031, abs(y - dado));
	vec3 color = mix(low, high, up) * mix(0.72, 1.08, grain);
	color = mix(color, vec3(0.055, 0.05, 0.045), line * 0.85);
	color *= mix(1.0, 0.45, smoothstep(0.16, 0.0, y) * 0.9);
	color *= mix(1.0, 0.72, smoothstep(0.5, 0.75, stain) * smoothstep(1.2, 4.0, y));
	ALBEDO = color;
	ROUGHNESS = mix(0.32, 0.75, up) + (1.0 - grain) * 0.15;
	SPECULAR = 0.45;
}
