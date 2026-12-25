shader_type spatial;
// The almond of lapis and gold behind each of the veiled women, laid into the shell.
render_mode unshaded, cull_disabled;
#include "d87_pearl.gdshaderinc"

uniform float bright = 0.0;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

float ring_(float x, float wide) {
	float soft = fwidth(x) + 0.001;
	return smoothstep(wide + soft, wide, abs(x)) * clamp(wide * 2.0 / soft, 0.0, 1.0);
}

void fragment() {
	vec2 q = (UV - vec2(0.5, 0.5)) * vec2(2.0, 3.4); // In meters.
	q.y = -q.y;
	// Two circles that cross make an almond.
	float edge = length(vec2(abs(q.x) + 1.03, q.y)) - 1.93;
	if (edge > 0.0) {
		discard;
	}
	vec2 head = q - vec2(0.0, 0.16);
	float r = length(head);
	float a = atan(head.y, head.x);
	float gold = step(-0.035, edge) + ring_(edge + 0.075, 0.006) + ring_(edge + 0.2, 0.01);
	float dots = abs(fract(q.y * 7.0) - 0.5) / 7.0;
	gold += smoothstep(0.022, 0.018, length(vec2(dots, edge + 0.138)));
	gold += ring_(r - 0.27, 0.008) + ring_(r - 0.3, 0.004);
	float inner = step(edge, -0.22);
	float ray = abs(sin(a * 16.0)) * r / 16.0;
	float long_ = 0.34 + 0.3 * step(0.5, fract(floor(a * 16.0 / 3.1416 + 0.5) * 0.5));
	gold += inner * smoothstep(0.006 + fwidth(ray), 0.004, ray) * step(0.32, r) * smoothstep(long_ + 0.3, long_, r);
	float stars = 0.0;
	vec2 cell = q * 4.0;
	float own = pearl_chance(vec3(floor(cell), 3.0));
	stars = pearl_star((fract(cell) - 0.5) / (0.15 + own * 0.13), 8.0) * step(0.62, own) * inner * step(0.86, length((floor(cell) + 0.5) / 4.0 - vec2(0.0, 0.16)));
	gold = clamp(gold + stars, 0.0, 1.0);
	vec3 n = normalize(facing);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	n *= sign(dot(n, view));
	float cloud = pearl_cloud(vec3(q * 5.0, 1.0)) * 0.6 + pearl_cloud(vec3(q * 19.0, 4.0)) * 0.4;
	vec3 blue = PEARL_LAPIS * mix(0.6, 1.9, cloud) * (finale_light(at, n, 1.0, vec2(1.0, 0.0), 0.5) * 1.2 + 0.15);
	blue += PEARL_LAPIS * bright * 3.0 * smoothstep(0.9, 0.2, r);
	vec3 leaf = pearl_gilt(vec3(q, 0.0), at, n, view, 1.0, 0.07);
	leaf *= 1.0 + bright * 1.2 * smoothstep(1.1, 0.2, r);
	ALBEDO = mix(blue, leaf, gold);
}
