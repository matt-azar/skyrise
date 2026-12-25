shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A window being put together on plate glass before the daylight. Pieces that aren't on yet show the sky.

uniform sampler2D painting : source_color, filter_linear_mipmap;
uniform sampler2D kept : filter_nearest; // Which piece a place belongs to, in steps of 20
uniform float on = 0.0;

void fragment() {
	vec3 color = texture(painting, UV).rgb;
	float piece = floor(texture(kept, UV).r * 255.0 / 20.0 + 0.5);
	vec3 sky = mix(vec3(0.17, 0.25, 0.42), vec3(0.30, 0.40, 0.60), 1.0 - UV.y);
	ALBEDO = piece > on + 0.5 ? sky : color * 1.15;
}
