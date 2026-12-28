shader_type spatial;
// Drops from the ceiling. Each instance stands where its drops land. Its custom data: how high they start, how long
// one follows another in seconds, a number of its own, and 1 for the splash instead of the drop.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform;

uniform vec3 color : source_color = vec3(0.95, 0.72, 0.45);

varying flat vec4 way;
varying float shown;
varying float age;

void vertex() {
	way = INSTANCE_CUSTOM;
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 to = CAMERA_POSITION_WORLD - at;
	to.y = 0.0;
	float far = max(length(to), 0.01);
	vec3 right = vec3(to.z, 0.0, -to.x) / far;
	float time = mod(TIME + way.z * 40.0, way.y);
	float lands = sqrt(way.x / 4.9);
	if (way.w < 0.5) {
		float y = way.x - 4.9 * time * time;
		float speed = 9.8 * time;
		float wide = max(0.0035, far * 0.0011);
		float tall = clamp(speed * 0.022, 0.02, 0.2);
		shown = (time < lands ? 1.0 : 0.0) * min(0.0035 / wide * 1.7, 1.0);
		float up = max(y + (0.5 - UV.y) * tall, 0.0);
		at += right * (UV.x - 0.5) * wide * 2.0 + vec3(0.0, up, 0.0);
		age = 0.0;
	} else {
		float since = mod(time - lands + way.y, way.y);
		age = since / 0.28;
		shown = age < 1.0 ? smoothstep(26.0, 9.0, far) : 0.0;
		float size = 0.035 + 0.065 * min(age, 1.0);
		at += right * (UV.x - 0.5) * size * 2.0 + vec3(0.0, (1.0 - UV.y) * size * 1.1, 0.0);
	}
	if (shown <= 0.0) {
		at = vec3(0.0, -10000.0, 0.0);
	}
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
}

void fragment() {
	ALBEDO = color;
	if (way.w < 0.5) {
		float x = abs(UV.x - 0.5) * 2.0;
		ALPHA = shown * smoothstep(1.0, 0.2, x) * smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.9, UV.y) * 0.5;
	} else { // A little crown that opens and falls.
		vec2 p = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);
		float crown = 0.0;
		for (int i = 0; i < 5; i++) {
			float a = (float(i) - 2.0) * 0.42;
			float t = age;
			vec2 drop = vec2(a * (0.25 + t), max((1.1 - abs(a) * 0.5) * t * 2.2 - 2.4 * t * t, 0.02) * 0.9);
			crown = max(crown, smoothstep(0.13, 0.03, length(p - drop)));
		}
		float ring = smoothstep(0.12, 0.0, abs(length(p * vec2(1.0, 5.0)) - 0.25 - age * 0.6)) * 0.5;
		ALPHA = shown * max(crown, ring) * (1.0 - age) * 0.6;
	}
}
