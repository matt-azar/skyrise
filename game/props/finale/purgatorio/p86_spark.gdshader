shader_type spatial;
// Sparks that rise out of the fire and are blown back over the rock.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float strength = 1.0;

varying float life;

void vertex() {
	// INSTANCE_CUSTOM: where it starts along the fire, how fast, how far it strays, its moment.
	life = fract(TIME * INSTANCE_CUSTOM.y * 0.16 + INSTANCE_CUSTOM.w);
	float round_ = floor(TIME * INSTANCE_CUSTOM.y * 0.16 + INSTANCE_CUSTOM.w);
	float other = fract(sin(round_ * 12.9 + INSTANCE_CUSTOM.w * 78.2) * 43758.5);
	vec3 from = vec3((other - 0.5) * 3.0, 0.4 + other * 3.0, INSTANCE_CUSTOM.x + (other - 0.5) * 3.0);
	vec3 way = vec3(sin(TIME * 1.7 + INSTANCE_CUSTOM.w * 30.0) * INSTANCE_CUSTOM.z, 13.0 * life - 3.0 * life * life, -5.5 * life * life + cos(TIME * 2.1 + INSTANCE_CUSTOM.w * 50.0) * INSTANCE_CUSTOM.z * 0.6);
	vec3 middle = (MODEL_MATRIX * vec4(from + way, 1.0)).xyz;
	vec3 view = normalize(CAMERA_POSITION_WORLD - middle);
	vec3 rise = normalize(vec3(way.x * 0.1, 1.0, -life));
	vec3 side = normalize(cross(rise, view) + vec3(1e-12));
	float size = mix(0.022, 0.012, life) * (0.6 + other);
	VERTEX = middle + side * VERTEX.x * size + rise * VERTEX.y * size * (2.0 + 2.5 * (1.0 - life));
	MODELVIEW_MATRIX = VIEW_MATRIX;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float dot_ = smoothstep(1.0, 0.2, length(p));
	ALBEDO = mix(vec3(6.0, 3.0, 0.9), vec3(2.6, 0.45, 0.05), life) * strength;
	ALPHA = dot_ * smoothstep(0.0, 0.05, life) * smoothstep(1.0, 0.6, life);
}
