shader_type spatial;
// The whale line between two places: a bar 1 m long, stretched and hung from `from` to `to`.
render_mode cull_disabled;

uniform vec3 from;
uniform vec3 to;
uniform float sag = 0.0;
uniform float hum = 0.0; // How far it shakes, in metres
uniform float clock = 0.0;
uniform float run = 0.0; // Metres that have gone by
uniform vec3 color : source_color = vec3(0.62, 0.50, 0.30);

varying float along;

void vertex() {
	float s = VERTEX.z + 0.5;
	vec3 way = to - from;
	float len = max(length(way), 0.01);
	vec3 w = way / len;
	vec3 side = normalize(cross(w, abs(w.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 up = cross(side, w);
	vec3 p = mix(from, to, s) + side * VERTEX.x + up * VERTEX.y;
	p.y -= sag * 4.0 * s * (1.0 - s);
	p += (side * sin(clock * 91.0 + s * 18.0) + up * sin(clock * 73.0 + s * 25.0)) * hum * sin(s * PI);
	NORMAL = normalize(side * NORMAL.x + up * NORMAL.y);
	along = s * len;
	VERTEX = p;
}

void fragment() {
	float twist = sin((along + run) * 130.0 + UV.x * 12.566);
	ALBEDO = color * (0.78 + 0.22 * twist);
	ROUGHNESS = 0.9;
}
