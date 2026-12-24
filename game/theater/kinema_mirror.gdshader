shader_type spatial;
render_mode unshaded, shadows_disabled;
// A mirror that only knows about one thing: the disc spinning in front of it.
// Looks that pass through the disc's own slots see it step. Others see a blur.

#include "res://game/theater/kinema_spin.gdshaderinc"
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;
uniform vec2 middle = vec2(0.0); // The disc's middle, from the mirror's.
uniform float gap = 0.29;
uniform float radius = 0.17;
uniform float light = 0.7;
varying vec3 spot;
varying flat vec3 eye;

void vertex() {
	spot = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

vec3 disc(vec2 place, float at) {
	float away = at * TAU;
	vec2 turned = mat2(vec2(cos(away), sin(away)), vec2(-sin(away), cos(away))) * place;
	return textureLod(sheet, vec2(0.5 - turned.x * 0.5, 0.5 - turned.y * 0.5), 0.0).rgb;
}

void fragment() {
	vec3 way = spot - eye;
	vec2 back = spot.xy + way.xy / max(-way.z, 0.001) * gap;
	vec2 place = (back - middle) / radius;
	float far = length(place);
	vec3 color = vec3(0.055, 0.032, 0.022) * (1.2 + back.y * 1.6 + 0.4 * sin(back.x * 9.0));
	color += vec3(0.30, 0.18, 0.08) * exp(-pow(length((back - middle - vec2(-0.34, 0.20)) * vec2(1.0, 0.7)) * 9.0, 2.0)); // A lamp across the room.
	if (far < 0.985) {
		vec3 blur = vec3(0.0);
		for (int i = 0; i < SMEARS; i++) {
			blur += disc(place, turn - smear * float(i) / float(SMEARS));
		}
		vec2 crossed = (eye.xy + way.xy * ((eye.z - gap) / max(-way.z, 0.001)) - middle) / radius;
		float through = eye.z > gap ? smoothstep(1.0, 0.96, length(crossed)) : 0.0;
		vec3 picture = mix(blur / float(SMEARS), disc(place, shown), alive * through);
		color = picture * vec3(1.0, 0.94, 0.82) * light;
		color *= 1.0 - 0.75 * smoothstep(0.05, 0.035, far) * step(far, 0.05); // The nut that holds it.
	}
	vec2 side = abs(UV - 0.5) * 2.0;
	color *= 1.0 - 0.35 * pow(max(side.x, side.y), 8.0); // Old silver, darker at its edge.
	ALBEDO = color * vec3(0.93, 0.97, 0.94);
}
