shader_type spatial;
render_mode unshaded, shadows_disabled;
// Dark water in a wooden trough. It finds its reflections in the picture itself, by stepping
// along each reflected ray, so the painted scenes tremble in it.
uniform sampler2D seen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D deep : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 color : source_color = vec3(0.012, 0.022, 0.026);
uniform float swell = 1.0;
uniform int look = 0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// The slope of a few crossing ripples.
vec2 ripples(vec2 p) {
	vec2 slope = vec2(0.0);
	float t = TIME;
	vec2 way = vec2(1.0, 0.3);
	float close = 5.0;
	for (int i = 0; i < 6; i++) {
		way = mat2(vec2(-0.45, 0.89), vec2(-0.89, -0.45)) * way;
		float phase = dot(p, way) * close + t * (0.7 + 0.23 * float(i)) + sin(p.x * 2.1 + p.y * 1.7 + t * 0.3) * 1.2;
		slope += way * cos(phase) * (0.7 + 0.3 * sin(phase * 0.31 + float(i)));
		close *= 1.52;
	}
	return slope * 0.0135;
}

void fragment() {
	vec2 slope = ripples(world.xz) * swell;
	vec3 up = normalize((VIEW_MATRIX * vec4(normalize(vec3(-slope.x, 1.0, -slope.y)), 0.0)).xyz);
	vec3 way = normalize(VERTEX);
	vec3 ray = reflect(way, up);
	vec3 p = VERTEX;
	float stride = 0.05;
	vec3 found = color * 1.5;
	for (int i = 0; i < 20; i++) {
		p += ray * stride;
		vec4 clip = PROJECTION_MATRIX * vec4(p, 1.0);
		vec2 uv = clip.xy / clip.w * 0.5 + 0.5;
		if (clip.w <= 0.0 || uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
			break;
		}
		vec4 there = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, textureLod(deep, uv, 0.0).r, 1.0);
		float behind = there.z / there.w - p.z; // Above 0 once the ray is behind what is drawn there.
		if (behind > 0.0 && behind < stride * 2.0 + 0.12) {
			float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
			found = mix(found, textureLod(seen, uv, 1.2).rgb, smoothstep(0.0, 0.08, edge));
			break;
		}
		stride *= 1.22;
	}
	float glance = pow(1.0 - clamp(dot(-way, up), 0.0, 1.0), 3.0);
	float scum = smoothstep(0.55, 1.0, sin(world.x * 23.0 + slope.x * 60.0) * sin(world.z * 19.0 + slope.y * 50.0) * sin(world.x * 5.0 - world.z * 7.0 + TIME * 0.2));
	ALBEDO = mix(color, found * vec3(0.86, 0.95, 0.94), 0.30 + 0.62 * glance) + color * scum * 1.2;
	if (look == 1) ALBEDO = found;
	if (look == 2) ALBEDO = vec3(fract(-(INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(deep, SCREEN_UV, 0.0).r, 1.0)).z / (INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(deep, SCREEN_UV, 0.0).r, 1.0)).w), fract(-VERTEX.z), 0.0);
	if (look == 3) ALBEDO = vec3((PROJECTION_MATRIX * vec4(VERTEX, 1.0)).xy / (PROJECTION_MATRIX * vec4(VERTEX, 1.0)).w * 0.5 + 0.5 - SCREEN_UV, 0.0) * 5.0 + 0.2;
	if (look == 4) ALBEDO = textureLod(seen, SCREEN_UV, 0.0).rgb;
}
