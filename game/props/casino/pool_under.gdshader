shader_type spatial;
// The surface from below. Straight up there is a bright round window onto the painted sky.
// Past its edge the water is a mirror of the pool.
render_mode unshaded, cull_front, shadows_disabled;

#include "pool_water.gdshaderinc"

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 at = world - vec3(0.0, ground, 0.0);
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	vec3 look = normalize(at - eye);
	vec2 slope = lean(at.xz) * 1.2;
	vec3 down = normalize(vec3(slope.x, -1.0, slope.y));
	vec3 out_way = refract(look, down, 1.33);
	float facing = clamp(-dot(look, down), 0.0, 1.0);
	float open = dot(out_way, out_way) < 0.01 ? 0.0 : smoothstep(0.66, 0.78, facing);
	vec3 sky = vec3(0.0);
	if (open > 0.0) {
		out_way = normalize(out_way);
		sky = mix(vec3(0.75, 0.32, 0.24), night(at.xz + out_way.xz * 5.2 / max(out_way.y, 0.1), 1.0) * 1.8, smoothstep(0.1, 0.55, out_way.y));
	}
	vec3 back = reflect(look, down);
	vec2 low = at.xz + back.xz * 2.6 / max(-back.y, 0.12);
	vec3 mirrored = mix(vec3(0.03, 0.30, 0.34), vec3(0.10, 0.62, 0.62), clamp(net(low * 1.4, 1.5) - 0.4, 0.0, 1.0)) * (0.4 + 0.6 * lamps) * 0.55;
	ALBEDO = through(mix(mirrored, sky, open), water_between(eye, at));
}
