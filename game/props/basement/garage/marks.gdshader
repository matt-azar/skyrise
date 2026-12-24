shader_type spatial;
// Paint, stains and shade on concrete. It multiplies what is already there, so it
// takes the floor's own light, baked or not.
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;

uniform sampler2D sheet : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float cover = texture(sheet, UV).r;
	// Color alpha: 1 is fresh paint, 0.5 worn, 0 a stain that doesn't wear.
	if (COLOR.a > 0.1) {
		vec2 flat_at = world.xz + world.yy * 0.7;
		float worn = texture(grain, flat_at * 0.23).r * 0.6 + texture(grain, flat_at * 1.3).g * 0.5;
		cover *= smoothstep(1.0, 0.55, worn + (1.0 - COLOR.a) * 0.55);
	}
	ALBEDO = mix(vec3(1.0), COLOR.rgb * 4.0, cover);
}
