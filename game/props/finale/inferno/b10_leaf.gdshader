shader_type spatial;
// "As in the autumn-time the leaves fall off, first one and then another": gray leaves that come down over
// the river, turning, and lie on it for a while.
render_mode cull_disabled, unshaded, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

uniform vec3 color : source_color = vec3(0.3, 0.31, 0.25);
uniform float high = 11.0;

varying vec3 at;
varying float shown;
varying float one;

void vertex() {
	vec4 dice = INSTANCE_CUSTOM;
	float lasts = mix(13.0, 21.0, dice.x);
	float t = fract(TIME / lasts + dice.y);
	float fall = min(t / 0.72, 1.0);
	float afloat = smoothstep(0.97, 1.0, fall);
	float swing = (TIME * 1.7 + dice.z * 40.0);
	vec3 tilt = vec3(sin(swing) * 1.1, dice.w * 6.28 + TIME * 0.7 * (1.0 - afloat), cos(swing * 0.8) * 0.9) * vec3(1.0 - afloat, 1.0, 1.0 - afloat);
	vec3 v = VERTEX;
	v.y += v.x * v.x * 3.0 * (1.0 - 0.7 * afloat);
	v.yz = mat2(vec2(cos(tilt.x), sin(tilt.x)), vec2(-sin(tilt.x), cos(tilt.x))) * v.yz;
	v.xy = mat2(vec2(cos(tilt.z), sin(tilt.z)), vec2(-sin(tilt.z), cos(tilt.z))) * v.xy;
	v.xz = mat2(vec2(cos(tilt.y), sin(tilt.y)), vec2(-sin(tilt.y), cos(tilt.y))) * v.xz;
	v += vec3(sin(swing) * 0.5 * (1.0 - fall), high * (1.0 - fall), cos(swing * 0.8) * 0.4 * (1.0 - fall));
	v.y += 0.03 + 0.03 * sin(TIME * 1.1 + dice.z * 9.0) * afloat;
	VERTEX = v;
	shown = smoothstep(0.0, 0.05, t) * smoothstep(1.0, 0.94, t);
	one = dice.w;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float leaf = abs(q.y) - 0.62 * (1.0 - q.x * q.x) * (0.8 + 0.2 * sin(q.x * 14.0));
	if (leaf > 0.0 || shown < 0.5) {
		discard;
	}
	float vein = smoothstep(0.1, 0.0, abs(q.y)) * 0.5;
	vec3 lit = finale_light(at, vec3(0.0, 1.0, 0.0), 1.0, vec2(0.6, 1.0), 0.9);
	ALBEDO = color * mix(0.5, 1.2, one) * (1.0 - vein) * lit;
}
