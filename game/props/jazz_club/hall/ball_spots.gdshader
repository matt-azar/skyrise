shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, cull_disabled, depth_draw_never;
// Spots of light from the mirror ball. Each copy's custom data is the way its mirror throws
// the light, and the card works out where that lands, so nothing has to be moved by script.
// Places are measured from the ball.

uniform float turn = 0.0;
uniform float level = 0.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 low;  // The room's corners.
uniform vec3 high;
uniform vec4 stage; // x where it starts, its floor, the top of the opening, and the wall over it.
uniform vec4 tier;  // z where it starts, its floor, and its two ends in x.
varying vec3 shade;

void vertex() {
	vec3 ray = INSTANCE_CUSTOM.xyz;
	float c = cos(turn), s = sin(turn);
	ray = vec3(ray.x * c + ray.z * s, ray.y, ray.z * c - ray.x * s);
	vec3 wall = mix(low, high, step(0.0, ray)) / (ray + vec3(equal(ray, vec3(0.0))) * 0.0001);
	float far = min(wall.x, min(wall.y, wall.z));
	vec3 normal = far == wall.y ? vec3(0.0, -sign(ray.y), 0.0) : far == wall.x ? vec3(-sign(ray.x), 0.0, 0.0) : vec3(0.0, 0.0, -sign(ray.z));
	vec3 hit = ray * far;
	if (ray.y < 0.0 && hit.x > stage.x && hit.y < stage.y) { // Onto the stage.
		far = stage.y / ray.y;
		hit = ray * far;
		normal = vec3(0.0, 1.0, 0.0);
	}
	if (ray.y < 0.0 && hit.z > tier.x && hit.y < tier.y && hit.x > tier.z && hit.x < tier.w) {
		far = tier.y / ray.y;
		hit = ray * far;
		normal = vec3(0.0, 1.0, 0.0);
	}
	if (hit.x > stage.w && ray.y * stage.w / ray.x > stage.z) { // The wall over the stage.
		far = stage.w / ray.x;
		hit = ray * far;
		normal = vec3(-1.0, 0.0, 0.0);
	}
	vec3 up = abs(normal.y) > 0.5 ? normalize(vec3(ray.x, 0.0, ray.z)) : vec3(0.0, 1.0, 0.0);
	vec3 side = cross(up, normal);
	float size = 0.10 + far * 0.02;
	float slant = abs(normal.y) > 0.5 ? min(1.0 / max(abs(dot(ray, normal)), 0.3), 2.4) : 1.0;
	VERTEX = hit + (side * VERTEX.x + up * VERTEX.y * slant) * size + normal * 0.012;
	NORMAL = normal;
	shade = COLOR.rgb / (1.0 + far * 0.08);
}

void fragment() {
	float out_there = length(UV - 0.5) * 2.0;
	ALBEDO = shade * tint * level * smoothstep(1.0, 0.45, out_there);
}
