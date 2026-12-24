shader_type spatial;
// Boxes and discs whose fronts show a picture from a sheet. See stock.gd.

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float roughness : hint_range(0.0, 1.0) = 0.65;
uniform float glow = 0.06;

varying flat vec4 place;
varying flat vec4 edge;
varying float front;

void vertex() {
	place = INSTANCE_CUSTOM;
	edge = COLOR;
	front = step(0.9, NORMAL.z);
}

void fragment() {
	// Edges take the picture's color at its top, unless they have their own.
	vec2 at = mix(vec2(0.5, 0.05), UV, front);
	vec3 picture = texture(sheet, place.xy + at * place.zw).rgb;
	ALBEDO = mix(mix(edge.rgb, picture, edge.a), picture, front);
	EMISSION = ALBEDO * glow;
	ROUGHNESS = roughness;
}
