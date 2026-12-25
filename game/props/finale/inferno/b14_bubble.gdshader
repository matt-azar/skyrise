shader_type spatial;
// The breath of the sullen: a bubble grows on the water, stands, and breaks into a ring. The same quad draws both.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "b14_air.gdshaderinc"

uniform float calm = 0.0;

varying vec3 at;
varying flat float age;
varying flat float some;

void vertex() {
	float beat = TIME * (0.16 + INSTANCE_CUSTOM.g * 0.14) + INSTANCE_CUSTOM.r * 17.0;
	age = fract(beat);
	some = step(b14_grain(vec2(floor(beat), INSTANCE_CUSTOM.r * 91.0)), 0.35 + 0.65 * calm);
	vec2 jump = (vec2(b14_grain(vec2(floor(beat), 3.0 + INSTANCE_CUSTOM.r * 57.0)), b14_grain(vec2(floor(beat), 8.0 + INSTANCE_CUSTOM.r * 23.0))) - 0.5) * 0.5;
	float size = age < 0.7 ? 1.0 : 1.0 + (age - 0.7) * 16.0;
	VERTEX = VERTEX * size + vec3(jump.x, 0.0, jump.y);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0 || some < 0.5) {
		discard;
	}
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float lit = 0.0;
	vec3 light = b14_air(vec3(0.0, 0.3, -1.0)) * 2.5 + finale_key_a_color.rgb * 0.05 + b14_flames(at, vec3(0.0, 1.0, 0.0), 0.8, 0.5) * 0.25;
	if (age < 0.7) {
		float full = smoothstep(0.0, 0.45, age);
		float q = r / max(full, 0.01);
		if (q > 1.0) {
			discard;
		}
		vec3 n = normalize(vec3(p.x / max(full, 0.01), sqrt(max(1.0 - q * q, 0.0)) * 0.8 + 0.05, p.y / max(full, 0.01)));
		lit = pow(abs(q), 5.0) * 0.55 + 1.6 * pow(max(dot(reflect(-view, n), normalize(vec3(0.3, 0.8, -0.6))), 0.0), 30.0) + 0.6 * pow(max(dot(reflect(-view, n), normalize(vec3(0.0, 0.15, -1.0))), 0.0), 12.0);
	} else {
		float t = (age - 0.7) / 0.3;
		lit = smoothstep(0.12, 0.0, abs(r - 0.86)) * (1.0 - t) * 0.22 + smoothstep(0.1, 0.0, abs(r - 0.6)) * (1.0 - t) * 0.1;
	}
	ALBEDO = b14_veil(light * 1.6, CAMERA_POSITION_WORLD, at);
	ALPHA = clamp(lit, 0.0, 0.9);
}
