shader_type spatial;
// Ice and small wreckage that ride the swell.

#include "res://game/props/moby/ship_swell.gdshaderinc"

uniform sampler2D snow : source_color, repeat_enable, filter_linear_mipmap;

void vertex() {
	vec2 middle = MODEL_MATRIX[3].xz;
	vec2 out_by = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - middle;
	float lean_x = (swell(middle + vec2(0.4, 0.0), TIME) - swell(middle - vec2(0.4, 0.0), TIME)) / 0.8;
	float lean_z = (swell(middle + vec2(0.0, 0.4), TIME) - swell(middle - vec2(0.0, 0.4), TIME)) / 0.8;
	VERTEX.y += swell(middle, TIME) + out_by.x * lean_x + out_by.y * lean_z;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	ALBEDO = COLOR.rgb * texture(snow, UV * 0.8).rgb * 1.25;
	ROUGHNESS = 0.7;
	EMISSION = ALBEDO * vec3(0.03, 0.045, 0.06);
}
