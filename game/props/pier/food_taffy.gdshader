shader_type spatial;
// A rope of taffy over four hooks: strands that thin as they are pulled, sag when slack, and twist.
// UV is around and along a strand, UV2.x says which strand.
uniform vec3 hooks[4];
uniform float bulk = 0.0; // Cubic centimeters or so, 0 for none.
uniform float pulled = 0.0; // How much air is in it, 0 to 1.
uniform vec3 color : source_color = vec3(0.8, 0.4, 0.45);
varying vec2 at;

vec3 along(float t, float strand) {
	float place = clamp(t, 0.0, 1.0) * 3.0;
	int from = min(int(place), 2);
	float f = place - float(from);
	vec3 a = hooks[from], b = hooks[from + 1];
	float far = distance(a, b);
	float slack = max(0.40 - far, 0.0);
	vec3 p = mix(a, b, f);
	p.y -= slack * (0.34 + 0.16 * strand) * 4.0 * f * (1.0 - f);
	// Strands lie beside each other on a hook and draw together between hooks.
	float turn = strand * TAU + t * 9.0;
	float wide = mix(0.02, 0.009, sin(PI * f)) * (0.6 + 0.4 * strand);
	return p + vec3(cos(turn) * wide * 0.7, sin(turn) * wide * 0.7, (strand - 0.5) * mix(0.05, 0.022, sin(PI * f)));
}

void vertex() {
	float long = distance(hooks[0], hooks[1]) + distance(hooks[1], hooks[2]) + distance(hooks[2], hooks[3]);
	float thick = 0.0155 * sqrt(bulk * 0.62 / max(long, 0.2)) * (0.85 + 0.3 * UV2.x);
	float ends = smoothstep(0.0, 0.03, UV.y) * smoothstep(1.0, 0.97, UV.y);
	vec3 middle = along(UV.y, UV2.x);
	vec3 way = normalize(along(UV.y + 0.006, UV2.x) - along(UV.y - 0.006, UV2.x) + vec3(1e-5, 0.0, 0.0));
	vec3 side = normalize(cross(way, vec3(0.03, 0.02, 1.0)));
	vec3 up = cross(side, way);
	float angle = UV.x * TAU;
	NORMAL = side * cos(angle) + up * sin(angle);
	float ridge = 1.0 + 0.10 * sin(angle * 4.0 + UV.y * 60.0);
	VERTEX = middle + NORMAL * thick * ridge * ends;
	at = vec2(UV.x, UV.y);
}

void fragment() {
	float line = sin(at.x * TAU * 4.0 + at.y * 60.0) * 0.5 + 0.5;
	float fine = sin(at.x * TAU * 11.0 + at.y * 95.0) * 0.5 + 0.5;
	vec3 raw = color * color * vec3(0.8, 0.6, 0.5); // Dark and clear before it is pulled
	vec3 airy = mix(color, vec3(0.96, 0.9, 0.82), 0.45 + 0.25 * line * fine);
	ALBEDO = mix(raw, airy, smoothstep(0.0, 1.0, pulled)) * (0.86 + 0.14 * line);
	ROUGHNESS = mix(0.12, 0.34, pulled);
	SPECULAR = 0.6;
}
