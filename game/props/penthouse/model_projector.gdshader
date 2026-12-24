shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, depth_draw_never, cull_front, shadows_disabled, fog_disabled;
// Throws a drawing of the sky from one point onto everything in the room, by
// finding what each pixel shows. One flat pass, and no lights.

uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D sky : filter_linear_mipmap, repeat_enable;
uniform vec3 from;
uniform vec3 low;
uniform vec3 high;
uniform float turn = 0.0;
uniform float level = 1.0;
uniform vec3 chosen = vec3(0.0, 1.0, 0.0); // The constellation picked on the chart.

void fragment() {
	float near = texture(depth, SCREEN_UV).r;
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, near, 1.0);
	vec3 at = (INV_VIEW_MATRIX * vec4(seen.xyz / max(seen.w, 0.00001), 1.0)).xyz;
	// Where this pixel's line of sight goes into the room and out again.
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 sight = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
	vec3 one = (low - eye) / sight;
	vec3 two = (high - eye) / sight;
	vec3 first = min(one, two);
	vec3 last = max(one, two);
	float enter = max(max(first.x, first.y), max(first.z, 0.0));
	float leave = min(last.x, min(last.y, last.z));
	float reach = near > 0.0 ? distance(at, eye) : 100000.0;
	if (reach < enter - 0.05 || (near <= 0.0 && enter > 0.0)) {
		discard; // Something stands between the eye and the room.
	}
	// Windows show the city, so there the stars lie faintly on the glass.
	float dim = 1.0;
	if (reach > leave + 0.12) {
		reach = leave;
		dim = 0.55;
	}
	at = eye + sight * reach;
	vec3 way = normalize(at - from);
	float s = sin(turn);
	float c = cos(turn);
	vec3 star = vec3(way.x * c - way.z * s, way.y, way.x * s + way.z * c);
	vec2 uv = vec2(atan(star.x, -star.z) / TAU + 0.5, acos(clamp(star.y, -1.0, 1.0)) / PI);
	float away = length(at - from);
	float lod = clamp(log2(reach / away * 0.75), 0.0, 4.0);
	vec2 drawn = textureLod(sky, uv, lod).rg;
	float picked = smoothstep(0.955, 0.985, dot(star, chosen));
	vec3 light = vec3(0.86, 0.92, 1.0) * drawn.r * 1.5 + mix(vec3(0.30, 0.38, 0.5), vec3(1.0, 0.62, 0.28), picked) * drawn.g;
	ALBEDO = light * level * dim * smoothstep(-0.45, -0.2, way.y) * smoothstep(0.35, 0.8, away) * clamp(4.5 / away, 0.5, 1.4);
}
