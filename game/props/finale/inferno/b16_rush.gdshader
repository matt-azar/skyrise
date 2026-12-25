shader_type spatial;
// Ash and sparks in the air of the abyss. They hang where they are, and the flight draws them out into lines.
render_mode unshaded, world_vertex_coords, cull_disabled, depth_draw_never, blend_add, shadows_disabled, fog_disabled;

uniform vec3 going = vec3(0.0); // Meters a second.
uniform float strength = 0.0;

const vec3 ROOM = vec3(34.0, 26.0, 34.0);

varying float bright;

void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 p = INSTANCE_CUSTOM.xyz * ROOM + vec3(0.0, TIME * (0.4 + INSTANCE_CUSTOM.w), 0.0);
	p = mod(p - eye + ROOM * 0.5, ROOM) - ROOM * 0.5;
	float far = length(p);
	vec3 way = p / max(far, 0.01);
	float speed = length(going);
	vec3 along = normalize(going + vec3(0.0, 0.01, 0.0));
	vec3 side = normalize(cross(along, way) + vec3(0.0001));
	VERTEX = eye + p + along * (UV.y - 0.5) * (0.03 + speed * 0.045) + side * (UV.x - 0.5) * (0.012 + far * 0.0016);
	bright = strength * (0.25 + 0.75 * INSTANCE_CUSTOM.w) * smoothstep(1.2, 3.5, far) * smoothstep(15.0, 8.0, far);
}

void fragment() {
	float shape = (1.0 - abs(UV.x * 2.0 - 1.0)) * smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.7, UV.y);
	ALBEDO = vec3(1.0, 0.45, 0.18) * bright * shape * 1.4;
}
