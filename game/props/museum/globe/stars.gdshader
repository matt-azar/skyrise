shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Dots of light thrown from the star projector onto the walls and ceiling.
// Each star's place in the sky is in INSTANCE_CUSTOM, and its size in w.

uniform mat3 sky; // From the stars' own directions to the room's.
uniform vec3 low; // The room, seen from the projector.
uniform vec3 high;
uniform float strength = 1.0;

varying float shown;

void vertex() {
	vec3 way = sky * INSTANCE_CUSTOM.xyz;
	vec3 reach = mix(low, high, step(0.0, way)) / (way + vec3(0.000001));
	float far = min(reach.x, min(reach.y, reach.z));
	vec3 side = vec3(equal(vec3(far), reach));
	vec3 across = side.x > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 up = side.y > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
	shown = smoothstep(0.0, 0.05, way.y);
	float size = INSTANCE_CUSTOM.w * (0.7 + 0.1 * far) * step(0.001, shown);
	VERTEX = way * far * 0.996 + (across * VERTEX.x + up * VERTEX.y) * size;
}

void fragment() {
	float away = length(UV - vec2(0.5)) * 2.0;
	float dot_light = smoothstep(1.0, 0.1, away);
	ALBEDO = COLOR.rgb * dot_light * dot_light * shown * strength;
}
