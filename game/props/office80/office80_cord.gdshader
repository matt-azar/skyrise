shader_type spatial;
// A coiled cord between two moving ends. The mesh is one straight coil: UV.y is
// how far along a point is, and VERTEX its offset from the middle of the coil.
render_mode cull_back;

uniform vec3 color : source_color = vec3(0.7, 0.66, 0.54);
uniform vec3 a;
uniform vec3 b;
uniform vec3 c;
uniform vec3 d;

void vertex() {
	float t = UV.y;
	float s = 1.0 - t;
	vec3 at = s * s * s * a + 3.0 * s * s * t * b + 3.0 * s * t * t * c + t * t * t * d;
	vec3 along = normalize(3.0 * s * s * (b - a) + 6.0 * s * t * (c - b) + 3.0 * t * t * (d - c));
	vec3 side = normalize(cross(along, vec3(0.13, 0.25, 0.96)));
	vec3 up = cross(side, along);
	mat3 frame = mat3(side, along, up);
	VERTEX = at + frame * VERTEX;
	NORMAL = frame * NORMAL;
}

void fragment() {
	ALBEDO = color;
	ROUGHNESS = 0.5;
}
