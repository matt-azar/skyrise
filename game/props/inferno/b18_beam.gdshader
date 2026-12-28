shader_type spatial;
// The cold light in the snow under the shaft, as a soft column.
render_mode unshaded, blend_add, cull_front, depth_draw_never, shadows_disabled;

uniform vec3 color : source_color = vec3(0.24, 0.36, 0.46);
uniform float strength = 0.10;
uniform float low = -89.0;
uniform float high = -58.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 look = normalize(at - CAMERA_POSITION_WORLD);
	// How near the look passes to the middle of the column.
	vec2 flat_look = look.xz / max(length(look.xz), 0.001);
	vec2 from = vec2(0.0, 15.0) - CAMERA_POSITION_WORLD.xz;
	float off = abs(from.x * flat_look.y - from.y * flat_look.x);
	float inside = 1.0 - smoothstep(0.0, 6.6, off);
	float middle = dot(from, flat_look);
	float height = CAMERA_POSITION_WORLD.y + look.y / max(length(look.xz), 0.12) * max(middle, 0.0);
	float share = smoothstep(low - 1.0, low + 4.0, height) * smoothstep(high, low + 8.0, height);
	ALBEDO = color * strength * inside * inside * share * smoothstep(0.0, 5.0, middle);
}
