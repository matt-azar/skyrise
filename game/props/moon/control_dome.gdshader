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
	float high = asin(clamp(hit.y / DOME, -1.0, 1.0)); // The angle above the dome's edge.
	float wide = DOME * cos(high); // How far it is round at this height.
	// Sixteen ribs. Each has a flange, lit along one side, and stands in its own shadow.
	float turn = around / TAU * 16.0;
	float rib = (fract(turn) - 0.5) * TAU / 16.0 * wide;
	color *= 1.0 - 0.45 * smoothstep(0.16, 0.05, abs(rib + 0.02));
	if (abs(rib) < 0.045) {
		color = vec3(0.56, 0.60, 0.57) * (0.34 + 0.16 * smoothstep(-0.02, 0.045, rib) - 0.12 * smoothstep(0.030, 0.045, abs(rib)));
		float bolt = length(vec2(abs(rib) - 0.028, (fract(high * DOME / 0.16) - 0.5) * 0.16));
		color *= 1.0 + 0.5 * smoothstep(0.010, 0.006, bolt) - 0.35 * smoothstep(0.016, 0.011, bolt) * step(0.010, bolt);
	}
	// Three hoops, and the seams of the skin with a row of rivets on each side.
	float hoop = abs(fract(high * 2.2 + 0.18) - 0.5) / 2.2 * DOME;
	color *= 1.0 - 0.35 * smoothstep(0.07, 0.02, abs(hoop - 0.02));
	if (hoop < 0.022) {
		color = vec3(0.50, 0.54, 0.51) * 0.42;
	}
	float seam = abs(fract(turn + 0.5) - 0.5) * TAU / 16.0 * wide;
	color *= 1.0 - 0.5 * smoothstep(0.008, 0.002, seam);
	color *= 1.0 - 0.3 * smoothstep(0.007, 0.004, length(vec2(seam - 0.025, (fract(high * DOME / 0.07) - 0.5) * 0.07)));
	float side = abs(hit.x);
	if (side < 0.42 && hit.z > -0.25) { // The slit, open to the south.
		vec2 cell = floor(way.xy * 90.0 + way.z * 31.0);
		float star = step(0.975, hash(cell)) * smoothstep(0.4, 0.1, length(fract(way.xy * 90.0 + way.z * 31.0) - 0.5));
		color = vec3(star * 0.8);
	} else if (side < 0.50 && hit.z > -0.33) { // Its frame.
		color = vec3(0.62, 0.22, 0.07) * (0.22 + 0.22 * smoothstep(0.42, 0.46, side)) * (side > 0.485 ? 0.6 : 1.0);
	} else if (side < 0.60 && side > 0.54) { // The rails the shutter runs on, the whole way over, with a rack on each.
		color = vec3(0.60, 0.62, 0.61) * (0.36 + 0.24 * smoothstep(0.55, 0.57, side) - 0.20 * step(0.585, side));
		color *= side < 0.565 ? 0.6 + 0.4 * step(0.5, fract(high * DOME / 0.03)) : 1.0;
	} else if (side < 0.50 && hit.z < -0.33) { // The shutter, pushed back behind the slit.
		float slat = fract(high * DOME / 0.22);
		color = vec3(0.70, 0.72, 0.69) * (0.26 + 0.10 * slat) * (1.0 - 0.5 * smoothstep(0.95, 1.0, slat));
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
