shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// The paper strip inside a zoetrope. Seen over the rim it is a blur. Seen through
// the slots it moves.

#include "res://game/theater/kinema_spin.gdshaderinc"
uniform sampler2D sheet : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float radius = 0.165;
uniform float rim = 0.2;
uniform float light = 0.62;
varying vec3 spot;
varying flat vec3 eye;

void vertex() {
	spot = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec2 way = spot.xz - eye.xz;
	float a = dot(way, way);
	float b = dot(eye.xz, way);
	float c = dot(eye.xz, eye.xz) - radius * radius;
	float into = (-b - sqrt(max(b * b - a * c, 0.0))) / a; // Where the look enters the drum.
	float height = eye.y + (spot.y - eye.y) * into;
	float through = c > 0.0 ? smoothstep(rim + 0.003, rim - 0.003, height) : 0.0;
	vec2 along = dFdx(UV);
	vec2 down = dFdy(UV);
	vec3 blur = vec3(0.0);
	for (int i = 0; i < SMEARS; i++) {
		float back = smear * float(i) / float(SMEARS);
		blur += textureGrad(sheet, vec2(UV.x + turn - back, UV.y), along, down).rgb;
	}
	vec3 still = textureGrad(sheet, vec2(UV.x + shown, UV.y), along, down).rgb;
	vec3 color = mix(blur / float(SMEARS), still, alive * through);
	ALBEDO = color * vec3(1.0, 0.93, 0.8) * light * (0.72 + 0.28 * (1.0 - UV.y));
}
