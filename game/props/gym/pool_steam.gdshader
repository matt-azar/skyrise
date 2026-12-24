shader_type spatial;
// Mist over warm water: a few thin sheets, thickest in slow curling patches.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D wave_picture : filter_linear_mipmap, repeat_enable;
uniform float thickness = 0.0;
instance uniform float layer = 0.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world.xz * 0.055 + vec2(layer * 0.37, layer * 0.21);
	float curl = texture(wave_picture, at * 1.9 + vec2(0.0, TIME * 0.012)).b;
	float cloud = texture(wave_picture, at + (curl - 0.5) * 0.22 + vec2(TIME * 0.006, TIME * -0.009)).b;
	float wisp = texture(wave_picture, at * 5.3 + (curl - 0.5) * 0.3 + vec2(TIME * -0.02, TIME * 0.013)).b;
	cloud = smoothstep(0.30 + layer * 0.07, 1.0, cloud + (wisp - 0.5) * 0.45);
	vec2 rim = smoothstep(0.0, 0.12, UV) * smoothstep(0.0, 0.12, 1.0 - UV);
	float near = smoothstep(0.3, 1.6, length(CAMERA_POSITION_WORLD - world));
	float flat_view = clamp(abs(normalize(CAMERA_POSITION_WORLD - world).y) * 4.0, 0.15, 1.0);
	ALBEDO = vec3(0.80, 0.85, 0.88);
	ALPHA = cloud * rim.x * rim.y * near * thickness * 0.46 * flat_view;
}
