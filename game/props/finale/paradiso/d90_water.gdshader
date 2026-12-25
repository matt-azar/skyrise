shader_type spatial;
render_mode unshaded;
// Water in a round vase. Touched, it moves from the middle to the rim, and back.
#include "d90_light.gdshaderinc"

uniform float since = 100.0; // Seconds since it was touched.
uniform vec2 where_ = vec2(0.0);

varying vec3 at;
varying vec3 place;

float wave_at(vec2 p) {
	float high = 0.0;
	// The ring itself, and the ones that the rim sends back.
	for (int k = 0; k < 3; k++) {
		float far = k == 0 ? length(p - where_) : k == 1 ? 1.72 - length(p + where_ * 0.7) : 1.72 + length(p - where_);
		float d = far - since * 0.42;
		high += sin(d * 46.0) * exp(-d * d * 60.0) * exp(-since * 0.32) * (k == 0 ? 1.0 : 0.7);
	}
	return high + sin(p.x * 9.0 + TIME) * sin(p.y * 11.0 - TIME * 0.8) * 0.03;
}

void vertex() {
	place = VERTEX;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = place.xz;
	float h = wave_at(p);
	vec3 n = normalize(vec3(h - wave_at(p + vec2(0.01, 0.0)), 0.14, h - wave_at(p + vec2(0.0, 0.01))));
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float r = length(p) / 0.84;
	float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	vec3 deep = mix(vec3(0.02, 0.07, 0.30), vec3(0.10, 0.28, 0.55), r * r);
	vec3 sent = d90_shade(at, n, view, deep, 0.0, 0.05, 1.0);
	vec3 shine;
	d90_lamps(at, n, reflect(-view, n), 120.0, shine);
	sent += shine * 0.8 + d90_mirror(reflect(-view, n), 0.1) * (0.10 + edge * 0.7) * mix(0.35, 1.0, d90_day(at, r));
	sent += vec3(1.0, 0.75, 0.35) * max(h, 0.0) * 0.35;
	ALBEDO = sent;
}
