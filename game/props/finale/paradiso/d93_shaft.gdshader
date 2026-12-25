shader_type spatial;
// The light that stands round the ladder: one soft sheet from the dome up, turned to the player.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

const float HIGH = 240.0;
const float WIDE = 6.5;

varying float up;
varying float shown;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec3 to = CAMERA_POSITION_WORLD - foot;
	vec3 flat_ = normalize(vec3(to.x, 0.0, to.z) + vec3(0.0001, 0.0, 0.0));
	vec3 aside = vec3(flat_.z, 0.0, -flat_.x);
	up = (VERTEX.y + 0.5) * HIGH;
	shown = smoothstep(2.5, 11.0, length(to.xz)); // From close by there is nothing to see.
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(foot + vec3(0.0, up + 0.2, 0.0) + aside * VERTEX.x * WIDE * 2.0, 1.0));
}

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float soft = exp(-x * x * 9.0) * 0.6 + exp(-x * 9.0) * 0.6;
	float fine = 0.85 + 0.15 * sin(UV.x * 90.0 + sin(TIME * 0.13 + UV.x * 14.0) * 2.0) * sin(UV.x * 37.0 - TIME * 0.05);
	float grows = smoothstep(-2.0, 60.0, up) * 0.75 + 0.10;
	ALBEDO = vec3(1.0, 0.86, 0.58) * soft * fine * grows * 0.42 * smoothstep(1.0, 0.7, x) * smoothstep(0.0, 3.0, up + 0.4) * smoothstep(HIGH, HIGH * 0.6, up);
	ALPHA = shown;
}
