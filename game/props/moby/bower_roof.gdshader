shader_type spatial;
// The leaves overhead, with the sky in the gaps and the sun passing behind them.
render_mode unshaded;

#include "bower_sun.gdshaderinc"

uniform sampler2D roof : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 stir = vec2(sin(TIME * 0.5 + world.z), cos(TIME * 0.43 + world.x * 1.3)) * 0.004;
	vec2 leaf = texture(roof, world.xz * 0.25 + stir).rg;
	float back = texture(roof, world.zx * 0.21 + 0.37 - stir).g;
	float sun = exp(-pow(length(vec2(world.x - shuttle(), (world.z + 10.4) * 0.7)) * 0.42, 2.0));
	vec3 green = mix(vec3(0.030, 0.060, 0.014), vec3(0.15, 0.27, 0.05), leaf.r) * (0.35 + 1.5 * sun);
	vec3 sky = mix(vec3(0.42, 0.50, 0.30), vec3(1.7, 1.35, 0.70), sun) * mix(0.35, 1.0, back);
	ALBEDO = mix(green, sky, smoothstep(0.35, 0.75, leaf.g));
}
