shader_type spatial;
// The top of a plunge. Ripples are sums, so nothing is simulated or read back.
// `body` is where somebody stands in it, and `jets` stirs the edge into foam.
render_mode depth_draw_never, shadows_disabled, cull_disabled, specular_schlick_ggx;

uniform sampler2D waves : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.16, 0.62, 0.55);
uniform vec3 body; // x, z, and how much it moves.
uniform float jets = 0.0;
uniform float churn = 1.0; // How restless it is with nobody in it.
uniform float rim = 1.95; // Of a round plunge. The foam comes from here.

varying vec2 place;

vec2 slope(vec2 at, float t) {
	const float e = 0.006;
	vec2 a = at * 0.42 + t * vec2(0.020, 0.013);
	vec2 b = at * 0.71 - t * vec2(0.012, 0.027);
	float here = texture(waves, a).b + texture(waves, b).b * 0.6;
	return vec2(texture(waves, a + vec2(e, 0)).b + texture(waves, b + vec2(e, 0)).b * 0.6 - here,
			texture(waves, a + vec2(0, e)).b + texture(waves, b + vec2(0, e)).b * 0.6 - here) / e;
}

void vertex() {
	place = VERTEX.xz;
}

void fragment() {
	float r = length(place);
	vec2 lean = slope(place, TIME * (1.0 + jets * 5.0)) * (0.035 * churn + 0.09 * jets);
	vec2 from = place - body.xy;
	float away = length(from);
	lean += from / max(away, 0.05) * sin(away * 26.0 - TIME * 9.0) * exp(-away * 1.9) * 0.32 * body.z;
	vec3 up = normalize(vec3(-lean.x, 1.0, -lean.y));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(up, 0.0)).xyz);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float foam = 0.0;
	if (jets > 0.01) {
		float turn = atan(place.y, place.x) * 2.0;
		vec2 at = vec2(turn, r * 1.4);
		float froth = texture(waves, at * 0.9 + vec2(0.0, TIME * 0.32)).r * texture(waves, place * 2.3 - TIME * vec2(0.11, 0.17)).g;
		float spout = 0.55 + 0.45 * cos(turn * 4.0);
		foam = smoothstep(0.24, 0.5, froth * (0.55 + spout * smoothstep(rim - 1.3, rim - 0.15, r))) * jets;
	}
	ALBEDO = mix(tint, vec3(0.93, 0.98, 0.96), foam);
	ALPHA = clamp(0.10 + edge * 0.75 + foam * 0.7 + length(lean) * 0.35, 0.0, 0.95);
	ROUGHNESS = mix(0.04, 0.6, foam);
	SPECULAR = 0.6;
	EMISSION = tint * (0.03 + 0.10 * edge) + vec3(0.25) * foam;
}
