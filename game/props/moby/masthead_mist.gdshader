shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// A whale's spout, foam or a flame, from one place on the sheet. It turns to the viewer about the upright.

uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform vec4 region;
uniform vec4 tint : source_color = vec4(0.72, 0.79, 0.88, 1.0);
// From 0 to 1: how much of it has gone up, and how much has blown away.
uniform float risen = 1.0;
uniform float gone = 0.0;
uniform float flip = 1.0;
uniform bool upright = true;
uniform float drift = 0.0;
instance uniform float seed = 0.0;

void vertex() {
	if (upright) {
		vec3 way = CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		vec3 front = normalize(vec3(way.x, 0.0, way.z));
		vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), front));
		float wide = length(MODEL_MATRIX[0].xyz);
		float high = length(MODEL_MATRIX[1].xyz);
		vec3 world = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + side * VERTEX.x * wide + vec3(0.0, VERTEX.y * high, 0.0);
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
	}
}

void fragment() {
	vec2 uv = UV;
	float up = 1.0 - uv.y;
	uv.x += drift * up * up;
	uv.x += 0.02 * sin(up * 9.0 - TIME * 2.2 + seed) * up;
	uv.x = (uv.x - 0.5) * flip + 0.5;
	uv.y = 1.0 - clamp(up / max(0.02, risen), 0.0, 1.0);
	uv = clamp(uv, vec2(0.012), vec2(0.988));
	float a = texture(sheet, region.xy + uv * region.zw).a;
	float thin = texture(sheet, region.xy + clamp(uv + vec2(0.05 * sin(seed), 0.07), vec2(0.02), vec2(0.98)) * region.zw).a;
	a *= mix(1.0, thin * (0.35 + 0.65 * up), gone) * (1.0 - gone * gone);
	ALBEDO = tint.rgb;
	ALPHA = clamp(a * tint.a * 1.25, 0.0, 1.0);
}
