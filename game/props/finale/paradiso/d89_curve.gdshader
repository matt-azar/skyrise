shader_type spatial;
// The line that the light on the small wheel leaves in the air.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float from = 0.0;
uniform float to = 0.0;
uniform float big = 0.42;
uniform float small = 0.17;
uniform float shown = 0.0;

varying float t;

vec2 place(float a) {
	return vec2(cos(a), sin(a)) * big + vec2(cos(a * 1.625), sin(a * 1.625)) * small;
}

void vertex() {
	t = UV.x;
	float a = mix(from, to, t);
	vec2 at = place(a);
	vec2 way = normalize(place(a + 0.01) - at);
	at += vec2(-way.y, way.x) * (UV.y - 0.5) * 0.008;
	VERTEX = vec3(at, 0.0);
}

void fragment() {
	ALBEDO = mix(vec3(1.0, 0.30, 0.34), vec3(1.0, 0.78, 0.42), t) * (0.35 + 1.4 * pow(abs(t), 6.0)) * shown * smoothstep(0.5, 0.2, abs(UV.y - 0.5));
}
