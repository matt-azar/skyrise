shader_type spatial;
render_mode cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, specular_disabled;
// Fog lying in the valley of the glass case, walked through in a few steps.

uniform float amount = 0.0;
uniform vec3 size = vec3(0.84, 0.4, 0.54);
uniform vec3 paint : source_color = vec3(0.72, 0.8, 0.83);
uniform sampler2D behind : hint_depth_texture, filter_nearest;

varying vec3 at;

float hash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 0) + 0.5)), hash(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y),
			mix(mix(hash(floor(i + vec3(0, 0, 1) + 0.5)), hash(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 1) + 0.5)), hash(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y), f.z);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	mat4 home = inverse(MODEL_MATRIX);
	vec3 eye = (home * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 way = normalize(at - eye);
	vec3 one = (-size * 0.5 - eye) / way;
	vec3 two = (size * 0.5 - eye) / way;
	vec3 low = min(one, two);
	vec3 high = max(one, two);
	float near = max(max(max(low.x, low.y), low.z), 0.0);
	float far = min(min(high.x, high.y), high.z);
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(behind, SCREEN_UV).r, 1.0);
	vec3 solid = (home * INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0)).xyz;
	far = min(far, dot(solid - eye, way));
	float stride = (far - near) / 12.0;
	if (stride <= 0.0) {
		discard;
	}
	float clear = 1.0;
	float start = near + stride * fract(52.9829 * fract(dot(FRAGCOORD.xy, vec2(0.06711, 0.00584))));
	for (int i = 0; i < 12; i++) {
		vec3 p = eye + way * (start + stride * float(i));
		float high_up = (p.y + size.y * 0.5) / size.y;
		float curl = noise(p * vec3(11.0, 20.0, 11.0) + vec3(TIME * 0.06, -TIME * 0.02, TIME * 0.035));
		curl = curl * 0.65 + 0.35 * noise(p * 34.0 + vec3(-TIME * 0.08, 0.0, TIME * 0.05));
		float thick = smoothstep(0.34, 0.8, curl + 0.45 * (1.0 - high_up)) * smoothstep(0.95, 0.15, high_up);
		clear *= exp(-thick * stride * 7.0 * amount);
	}
	ALBEDO = paint;
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALPHA = (1.0 - clear) * 0.93;
}
