shader_type spatial;
render_mode unshaded;
// The hole in the observatory's ceiling. The dome above it is worked out here: its ribs, its
// slit with the sky in it, and the rest of the telescope.

uniform vec3 tube_way = vec3(0.0, 0.64, 0.77); // Where the telescope points.
uniform vec3 mount = vec3(0.0, -1.1, 0.0); // What it turns about, from the hole's middle.
uniform float glow = 1.0;

const float DOME = 2.0;
varying vec3 at;
varying vec3 eye;

void vertex() {
	at = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec3 way = normalize(at - eye);
	// Straight wall for a little, then the dome.
	float b = dot(at, way);
	float c = dot(at, at) - DOME * DOME;
	float t = -b + sqrt(max(b * b - c, 0.0));
	vec3 hit = at + way * t;
	vec3 normal = -normalize(hit);
	float around = atan(hit.x, hit.z);
	vec3 color = vec3(0.42, 0.45, 0.43) * (0.30 + 0.30 * normal.y * -1.0) + vec3(0.05);
	float rib = abs(fract(around / TAU * 16.0) - 0.5);
	color *= 1.0 - 0.55 * smoothstep(0.45, 0.49, rib);
	color *= 1.0 - 0.4 * smoothstep(0.03, 0.0, abs(fract(hit.y * 1.6) - 0.5));
	if (abs(hit.x) < 0.42 && hit.z > -0.25) { // The slit, open to the south.
		vec2 cell = floor(way.xy * 90.0 + way.z * 31.0);
		float star = step(0.975, hash(cell)) * smoothstep(0.4, 0.1, length(fract(way.xy * 90.0 + way.z * 31.0) - 0.5));
		color = vec3(star * 0.8);
	} else if (abs(hit.x) < 0.5 && hit.z > -0.3) {
		color = vec3(0.62, 0.26, 0.09);
	}
	// The tube goes on up.
	vec3 axis = normalize(tube_way);
	vec3 from = eye - mount;
	vec3 d = way - axis * dot(way, axis);
	vec3 o = from - axis * dot(from, axis);
	float qa = dot(d, d), qb = dot(d, o), qc = dot(o, o) - 0.03;
	float under = qb * qb - qa * qc;
	if (under > 0.0) {
		float s = (-qb - sqrt(under)) / qa;
		vec3 spot = eye + way * s;
		float along = dot(spot - mount, axis);
		if (spot.y > 0.0 && along < 2.7 && s > 0.0) {
			vec3 out_way = normalize(spot - mount - axis * along);
			color = vec3(0.80, 0.82, 0.79) * (0.35 + 0.35 * max(dot(out_way, normalize(vec3(-0.4, -0.8, -0.3))), 0.0));
			if (along > 2.45) { color = vec3(0.62, 0.26, 0.09) * 0.8; }
		}
	}
	ALBEDO = color * glow;
}
