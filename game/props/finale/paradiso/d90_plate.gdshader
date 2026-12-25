shader_type spatial;
render_mode unshaded;
// The plate of a sundial: twelve hours round a point, and the shadow of its blade, thrown by the taper's flame or the clock's sun.
#include "d90_light.gdshaderinc"

uniform sampler2D rows : hint_default_black, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 flame; // Where the light is, seen from the plate.
uniform float strength = 1.0;

varying vec3 place;
varying vec3 at;

float line(float d, float w, float e) {
	return 1.0 - smoothstep(w - e, w + e, abs(d));
}

// Whether the blade, a triangle in the plane x = 0, stands between here and the light.
float shadow(vec2 p) {
	float t = p.x / (p.x - flame.x);
	if (t <= 0.0 || t >= 1.0) {
		return 0.0;
	}
	float z = mix(p.y, flame.z, t);
	float y = flame.y * t;
	float soft = 0.004 + t * 0.05;
	float inside = min(min(z + 0.18, 0.30 - z), (z + 0.18) * 0.77 - y);
	inside = min(inside, 0.36 - y);
	return smoothstep(-soft, soft, inside);
}

void vertex() {
	place = VERTEX;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = place.xz;
	float r = length(p);
	float a = atan(p.x, -p.y);
	float e = length(fwidth(p));
	float ink = max(line(r - 0.36, 0.003, e), max(line(r - 0.505, 0.003, e), line(r - 0.525, 0.0015, e)));
	float s = a / TAU * 24.0;
	ink = max(ink, line((fract(s) - 0.5) * TAU * r / 24.0, 0.0015, e) * step(0.12, r) * step(r, 0.36));
	float v = (0.495 - r) / 0.12;
	if (v > 0.0 && v < 1.0) {
		ink = max(ink, smoothstep(0.46, 0.54, textureLod(rows, vec2(a / TAU + 0.5 / 24.0, clamp(v, 0.02, 0.98) * 0.15625), 2.0).r));
	}
	vec3 color = mix(vec3(0.93, 0.89, 0.80), vec3(0.05, 0.05, 0.14), ink * 0.9);
	vec3 n = vec3(0.0, 1.0, 0.0);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float dark = shadow(p) * strength;
	ALBEDO = d90_shade(at, n, view, color, 0.0, 0.3, 1.0) * (1.0 - dark * 0.72);
}
