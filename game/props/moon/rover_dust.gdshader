shader_type spatial;
// Dust in no air: every grain flies its own clean arc and is gone when it lands. Each instance's matrix
// holds its speed, then its size, how long it flies and a number of its own, then where it began.
// INSTANCE_CUSTOM.x is when. Nothing is worked out on the processor while it flies.
render_mode unshaded, skip_vertex_transform, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://game/props/moon/moon.gdshaderinc"

uniform vec3 middle;
uniform float now = 0.0;
uniform float daylight = 1.0;

varying float strength;
varying float lit;

void vertex() {
	float age = now - INSTANCE_CUSTOM.x;
	vec3 speed = MODEL_MATRIX[0].xyz;
	float size = MODEL_MATRIX[1].x;
	float life = MODEL_MATRIX[1].y;
	vec3 at = MODEL_MATRIX[3].xyz + speed * age;
	at.y -= 0.81 * age * age;
	strength = age < 0.0 || age > life ? 0.0 : smoothstep(0.0, 0.05, age) * (1.0 - smoothstep(life * 0.75, life, age));
	lit = textureLod(near_map, near_uv(at.xz - middle.xz), 0.0).b;
	vec3 seen = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	// A little drawn out along its way.
	vec3 going = (VIEW_MATRIX * vec4(speed - vec3(0.0, 1.62 * age, 0.0), 0.0)).xyz;
	vec2 way = going.xy / max(length(going.xy), 0.01);
	float drawn = 1.0 + min(length(going.xy) * 0.22, 1.2);
	float wide = size * (0.7 + age * 0.55);
	vec2 corner = way * VERTEX.y * drawn + vec2(-way.y, way.x) * VERTEX.x;
	VERTEX = strength <= 0.0 ? vec3(0.0, 0.0, 10.0) : seen + vec3(corner * wide, 0.0);
	strength *= smoothstep(0.35, 1.3, -seen.z); // Never a gray sheet over the eyes.
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float soft = max(1.0 - dot(p, p), 0.0);
	ALBEDO = vec3(0.47, 0.455, 0.43) * (0.045 + lit * daylight);
	ALPHA = soft * soft * strength * 0.34;
}
