shader_type spatial;
// A small still flame that turns to whoever looks at it.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "p84.gdshaderinc"

instance uniform float life = 1.0; // 0 is out.
instance uniform float nervous = 0.0; // It flickers as it is put out.
instance uniform float own = 0.0;

void vertex() {
	vec3 to = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	to.y *= 0.35;
	to = normalize(to);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to) + vec3(1e-12));
	float size = length(MODEL_MATRIX[0].xyz) * mix(0.25, 1.0, life);
	vec3 up = cross(to, side);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(MODEL_MATRIX[3].xyz + side * VERTEX.x * size + up * (VERTEX.y + 0.5) * size, 1.0)).xyz;
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);
	float time = TIME * 1.6 + own * 37.0;
	float shake = (p84_cloud(vec2(time * (2.0 + nervous * 7.0), own * 9.0)) - 0.5) * (0.12 + nervous * 0.5);
	p.x += (shake + (p84_cloud(vec2(p.y * 3.0 - time * 1.7, own * 5.0)) - 0.5) * 0.16) * p.y * p.y * 2.0;
	float tall = 0.70 * mix(0.35, 1.0, life) * (1.0 + shake * 0.7);
	float t = (p.y - 0.10) / tall;
	float wide = 0.17 * sqrt(clamp(t, 0.0, 1.0)) * pow(clamp(1.0 - t, 0.0, 1.0), 0.85) * 2.1;
	float body = smoothstep(0.0, 0.05, wide - abs(p.x)) * step(0.0, t) * step(t, 1.0);
	float core = smoothstep(0.0, 0.10, wide * 0.72 - abs(p.x) - t * 0.03) * smoothstep(0.02, 0.25, t);
	float halo = exp(-length(vec2(p.x, (p.y - 0.33) * 0.85)) * 5.2) * smoothstep(1.0, 0.72, length(vec2(p.x, (p.y - 0.4) * 1.2)));
	vec3 light = vec3(1.0, 0.45, 0.10) * body * 1.6 + vec3(1.0, 0.78, 0.42) * core * 3.4 + vec3(1.0, 0.42, 0.12) * halo * 0.55;
	light = mix(light, vec3(0.25, 0.4, 1.0) * body * 0.8, smoothstep(0.16, 0.0, t) * body * 0.6);
	ALBEDO = light * smoothstep(0.0, 0.15, life);
	ALPHA = 1.0;
}
