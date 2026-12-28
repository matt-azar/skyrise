shader_type spatial;
// The great wheel stands half sunk in the ground of B13: whatever turns under the ground is not drawn.
render_mode cull_disabled;
#include "b13_glint.gdshaderinc"

uniform sampler2D picture : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 color : source_color = vec3(1.0);
uniform float rough = 0.5;
uniform float metal = 0.0;
uniform float shine = 0.4;
uniform float bump = 0.6;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (at.y < B13_GROUND - 0.12) {
		discard;
	}
	vec3 paint = texture(picture, UV).rgb * color;
	NORMAL_MAP = texture(bumps, UV).rgb;
	NORMAL_MAP_DEPTH = bump;
	ALBEDO = paint;
	ROUGHNESS = rough;
	METALLIC = metal;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz + vec3(1e-6));
	EMISSION = paint * vec3(1.0, 0.86, 0.62) * b13_glint(at, n, CAMERA_POSITION_WORLD, 22.0) * shine;
}
