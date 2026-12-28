shader_type spatial;
// Fine snow that falls the whole height of the shaft and drifts a little with the wind.
render_mode unshaded, world_vertex_coords, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 middle = vec3(0.0, -66.0, 15.0);
uniform vec3 room = vec3(15.0, 46.0, 15.0);
uniform float speed = 0.55;

varying float bright;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float down = TIME * speed * (0.7 + 0.6 * own.w);
	vec3 p = own.xyz * room;
	p.y -= down;
	p.x += sin(TIME * 0.21 + own.w * 40.0) * 0.8 + TIME * 0.09;
	p.z += cos(TIME * 0.17 + own.x * 50.0) * 0.8;
	p = mod(p, room) - room * 0.5;
	float low = p.y / room.y + 0.5; // It spreads over the lake.
	p.xz *= 1.0 + 1.1 * smoothstep(0.24, 0.0, low);
	p += middle;
	vec3 look = p - CAMERA_POSITION_WORLD;
	float far = max(length(look), 0.01);
	look /= far;
	vec3 side = normalize(cross(look, vec3(0.02, 1.0, 0.01)));
	vec3 up = cross(side, look);
	float size = 0.006 + 0.008 * own.w + far * 0.0007;
	VERTEX = p + (side * (UV.x - 0.5) + up * (UV.y - 0.5)) * size;
	bright = smoothstep(0.4, 1.6, far) * (0.35 + 0.65 * own.x) * smoothstep(0.0, 0.03, low) * smoothstep(1.0, 0.7, low);
}

void fragment() {
	ALBEDO = vec3(0.55, 0.66, 0.76);
	ALPHA = smoothstep(0.5, 0.15, length(UV - 0.5)) * bright * 0.7;
}
