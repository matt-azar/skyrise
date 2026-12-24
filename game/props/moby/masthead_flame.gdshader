shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// St. Elmo's fire: pale upright flames that hardly move.

uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform float burning = 0.0;
uniform float tall = 0.0;
varying flat float phase;

void vertex() {
	phase = INSTANCE_CUSTOM.r;
	float flicker = 1.0 + 0.14 * sin(TIME * 11.0 + phase * 40.0) + 0.08 * sin(TIME * 23.0 + phase * 17.0);
	vec3 foot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 way = CAMERA_POSITION_WORLD - foot;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), vec3(way.x, 0.0, way.z)));
	float wide = length(MODEL_MATRIX[0].xyz) * (0.7 + 0.3 * tall);
	float high = length(MODEL_MATRIX[1].xyz) * tall * flicker;
	vec3 world = foot + side * (VERTEX.x * wide + 0.02 * VERTEX.y * sin(TIME * 5.0 + phase * 30.0)) + vec3(0.0, VERTEX.y * high, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	vec2 uv = clamp(UV, vec2(0.02), vec2(0.98));
	float a = texture(sheet, vec2(0.75 + uv.x * 0.25, 0.5 + uv.y * 0.5)).a;
	float core = smoothstep(0.55, 1.0, a);
	ALBEDO = mix(vec3(0.35, 0.5, 1.0), vec3(0.95, 0.97, 1.0), core) * a * (0.7 + 1.1 * core) * burning;
}
