shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// Colored light from the windows, lying on the floor. It drifts a little, as if clouds went by outside.

uniform sampler2D light : source_color, filter_linear_mipmap, repeat_disable;
uniform float blur = 0.0;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 drift = vec2(sin(TIME * 0.13 + place.x * 0.5), cos(TIME * 0.09 + place.z * 0.5)) * 0.0022;
	float cloud = 0.88 + 0.12 * sin(TIME * 0.06 + place.x * 0.35 + place.z * 0.35);
	ALBEDO = textureLod(light, UV + drift, blur).rgb * COLOR.r * cloud;
}
