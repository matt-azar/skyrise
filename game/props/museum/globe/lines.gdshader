shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The constellation figures, thrown onto the room like the stars.
// NORMAL holds each point's place in the sky.

uniform mat3 sky;
uniform vec3 low;
uniform vec3 high;
uniform float strength = 1.0;

varying float shown;

void vertex() {
	vec3 way = sky * NORMAL;
	vec3 reach = mix(low, high, step(0.0, way)) / (way + vec3(0.000001));
	shown = smoothstep(0.0, 0.06, way.y);
	VERTEX = way * min(reach.x, min(reach.y, reach.z)) * 0.995;
}

void fragment() {
	ALBEDO = vec3(0.1, 0.17, 0.32) * shown * strength;
}
