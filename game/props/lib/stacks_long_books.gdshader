shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "res://game/props/lib/stacks_long.gdshaderinc"

// library_spines.gdshader in the long range's own light.

uniform sampler2D spines : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 gilt : source_color = vec3(0.78, 0.6, 0.28);
uniform vec3 paper : source_color = vec3(0.72, 0.64, 0.46);

varying flat vec3 cloth;
varying flat vec2 cell;
varying flat float worn;
varying vec3 at;
varying vec3 facing;
varying vec3 along;

void vertex() {
	cloth = COLOR.rgb;
	float number = floor(INSTANCE_CUSTOM.x * 32.0);
	cell = vec2(mod(number, 8.0), floor(number / 8.0));
	worn = INSTANCE_CUSTOM.y;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - mouth;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	along = normalize((MODEL_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
}

void fragment() {
	vec3 color = cloth;
	vec3 n = facing;
	if (UV.x < 1.5) {
		vec4 back = texture(spines, (cell + vec2(clamp(UV.x, 0.04, 0.96), clamp(1.0 - UV.y, 0.01, 0.99))) / vec2(8.0, 4.0));
		color *= back.rgb * 1.3;
		color = mix(color, gilt, back.a * (1.0 - worn * 0.7));
		n = normalize(n + along * (UV.x - 0.5) * 1.3);
		color *= 1.0 - 0.45 * pow(abs(UV.x - 0.5) * 2.0, 6.0);
	} else if (UV.x > 2.5) {
		color = paper;
	}
	ALBEDO = color * light_at(at, n) * 1.15;
}
