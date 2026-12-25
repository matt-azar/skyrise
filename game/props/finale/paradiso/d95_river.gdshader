shader_type spatial;
// Light in the shape of a river, that falls out of the height, bends round and becomes a ring.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "d95.gdshaderinc"

uniform float flow = 0.0; // How far it has come, from 0 to 1.
uniform float day = 0.0;

varying vec3 at;

void vertex() {
	float s = UV.y;
	at = river_at(s) + river_side(s) * (UV.x - 0.5) * mix(11.0 + 16.0 * (1.0 - s), 7.4, bend);
	at.y += 0.04 + 0.12 * sin(UV.x * 9.0 + s * 160.0 - TIME * 3.0) * (1.0 - bend * 0.8);
	VERTEX = at;
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	if (is_through(at, eye)) {
		discard;
	}
	float s = UV.y * 60.0;
	float x = UV.x - 0.5;
	float run = TIME * mix(2.6, 0.5, bend);
	float stream = cloud(vec2(x * 16.0 + cloud(vec2(s * 0.7 - run * 0.4, x * 3.0)) * 2.0, s * 0.9 - run));
	float fine = cloud(vec2(x * 60.0, s * 2.2 - run * 1.6));
	float edge = smoothstep(0.5, 0.36, abs(x));
	float l = 0.46 + 0.4 * stream + 0.22 * fine + 0.18 * exp(-x * x * 30.0);
	vec3 color = heaven(l) * mix(vec3(1.25, 0.92, 0.5), vec3(1.0), 0.45 + 0.4 * l); // Fulvid: tawny gold.
	color += vec3(1.4, 0.7, 0.2) * smoothstep(0.12, 0.0, abs(abs(x) - 0.42)) * 0.5;
	float come = smoothstep(0.0, 0.05, flow * 1.06 - UV.y - 0.02 * stream);
	ALBEDO = mix(LAPIS * 0.3, color, smoothstep(0.0, 0.4, glory));
	ALPHA = edge * come * mix(smoothstep(1.0, 0.94, UV.y), 1.0, bend) * mix(1.0, 0.72, bend) * smoothstep(0.0, 0.25, glory);
}
