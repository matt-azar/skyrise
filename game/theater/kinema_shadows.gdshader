shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Lit muslin with paper figures between it and the lamp. The nearer a figure is to
// the lamp, the bigger and softer its shadow.

uniform sampler2D figures : filter_linear_mipmap;
uniform sampler2D town : filter_linear_mipmap;
uniform vec2 size = vec2(0.92, 0.56);
uniform vec4 shadows[4]; // Middle, size, turn.
uniform vec4 looks[4]; // Which figure, softness, darkness, facing.
uniform float flame = 1.0;
varying vec2 spot;

void vertex() {
	spot = VERTEX.xy;
}

float figure(int i) {
	vec4 cast = shadows[i];
	vec4 look = looks[i];
	vec2 p = (spot - cast.xy) / cast.z;
	float c = cos(cast.w);
	float s = sin(cast.w);
	p = vec2(p.x * c + p.y * s, p.y * c - p.x * s);
	p.x *= look.w;
	if (abs(p.x) > 0.62 || abs(p.y) > 0.62 || look.z <= 0.0) {
		return 0.0;
	}
	float dark = 0.0;
	float lod = log2(1.0 + look.y * 130.0);
	for (int j = 0; j < 7; j++) {
		float way = float(j) * 2.39996;
		vec2 at = p + vec2(cos(way), sin(way)) * sqrt(float(j) / 7.0) * look.y + 0.5;
		if (at.x > 0.002 && at.x < 0.998 && at.y > 0.002 && at.y < 0.998) {
			dark += textureLod(figures, vec2((at.x + look.x) / 3.0, 1.0 - at.y), lod).r;
		}
	}
	return dark / 7.0 * look.z;
}

void fragment() {
	vec2 at = spot / size + 0.5;
	vec2 out_by = (spot - vec2(0.0, 0.03)) * vec2(1.0, 1.25);
	vec3 color = mix(vec3(1.0, 0.77, 0.42), vec3(0.62, 0.22, 0.07), smoothstep(0.02, 0.52, length(out_by)));
	color *= 1.15 * exp(-dot(out_by, out_by) * 3.4) * flame;
	color *= 0.97 + 0.03 * sin(spot.x * 2400.0) * sin(spot.y * 2400.0);
	float dark = textureLod(town, vec2(at.x, 1.0 - clamp(at.y * 0.94, 0.0, 1.0)), 0.6).r * 0.88;
	for (int i = 0; i < 4; i++) {
		dark = max(dark, figure(i));
	}
	color *= 1.0 - dark * 0.965;
	ALBEDO = color;
}
