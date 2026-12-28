shader_type spatial;
// Flakes of gold leaf that come down slowly, turning, and shine when they face the lamps.
render_mode unshaded, world_vertex_coords, cull_disabled, shadows_disabled;

uniform vec3 middle = vec3(0.0, -76.85, 12.0);
uniform vec3 room = vec3(35.0, 4.2, 33.0);

varying float shine;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float t = TIME * (0.6 + 0.5 * own.w);
	vec3 p = own.xyz * room;
	p.y -= TIME * (0.07 + 0.06 * own.w);
	p.x += sin(t * 0.7 + own.w * 40.0) * 0.35;
	p.z += cos(t * 0.6 + own.x * 50.0) * 0.35;
	p = mod(p, room) - room * 0.5 + middle;
	float a = t * 2.1 + own.x * 60.0;
	float b = t * 1.3 + own.z * 60.0;
	vec3 side = vec3(cos(a), sin(b) * 0.6, sin(a));
	vec3 up = normalize(cross(side, vec3(sin(b), 0.4, cos(b))) + 0.001);
	side = normalize(side);
	float size = 0.006 + 0.014 * own.w * own.w;
	VERTEX = p + (side * (UV.x - 0.5) + up * (UV.y - 0.5)) * size;
	vec3 look = normalize(p - CAMERA_POSITION_WORLD);
	vec3 n = normalize(cross(side, up) + 0.001);
	shine = 0.10 + 1.5 * pow(abs(dot(reflect(look, n), vec3(0.0, 1.0, 0.0))), 8.0);
}

void fragment() {
	if (abs(UV.x - 0.5) + abs(UV.y - 0.45) > 0.55) {
		discard;
	}
	ALBEDO = vec3(0.90, 0.74, 0.42) * shine;
}
