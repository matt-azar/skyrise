shader_type spatial;
// The number plates of a bank of lockers. INSTANCE_CUSTOM.r is the number / 255.

uniform sampler2D digits : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 plate : source_color = vec3(0.945, 0.925, 0.878);
uniform vec3 ink : source_color = vec3(0.11, 0.169, 0.29);

varying flat float number;

void vertex() {
	number = floor(INSTANCE_CUSTOM.r * 255.0 + 0.5);
}

void fragment() {
	vec2 at = vec2((UV.x - 0.5) * 2.0 + 0.5, UV.y);
	float wide = 0.62;
	float side = at.x < 0.5 ? 0.0 : 1.0;
	vec2 cell = vec2((at.x - 0.5 - (side - 0.5) * wide) / 1.0 + 0.5, at.y);
	float digit = side < 0.5 ? floor(number / 10.0) : mod(number, 10.0);
	float mark = 0.0;
	if (abs(cell.x - 0.5) < 0.31 && cell.y > 0.0 && cell.y < 1.0) {
		mark = textureLod(digits, vec2((digit + cell.x) / 10.0, cell.y), 1.0 + log2(max(fwidth(UV.y) * 128.0, 1.0)) * 0.6).r;
	}
	ALBEDO = mix(plate, ink, smoothstep(0.3, 0.7, mark));
	ROUGHNESS = 0.4;
}
