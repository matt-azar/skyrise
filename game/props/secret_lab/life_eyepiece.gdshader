shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_test_disabled;
// What one eye sees down Dr. Okafor's microscope. Some of it moves.

uniform sampler2D slides : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 cell = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 at = vec2(0.5);
uniform float zoom = 1.0;
uniform float blur = 0.0;
uniform int life = 0; // 1 lights that pulse, 2 things that swim, 3 a weave that turns

vec3 seen_at(vec2 place, float soft) {
	return textureLod(slides, cell.xy + clamp(place, 0.004, 0.996) * cell.zw, soft).rgb;
}

void fragment() {
	vec2 from = (UV - 0.5) * 2.0;
	float edge = length(from);
	vec2 place = at + from * 0.5 / zoom;
	if (life == 2) {
		place += 0.006 * vec2(sin(TIME * 0.7 + place.y * 23.0), cos(TIME * 0.9 + place.x * 19.0));
	} else if (life == 3) {
		vec2 off = place - 0.5;
		float turn = TIME * 0.05 * (1.0 - smoothstep(0.2, 0.5, length(off)));
		place = 0.5 + mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * off;
	}
	vec3 seen = seen_at(place, blur);
	seen.r = mix(seen.r, seen_at(place + from * edge * 0.012, blur).r, 0.7);
	if (life == 1) {
		float lit = smoothstep(0.35, 0.8, seen.b);
		seen *= 1.0 + lit * (0.9 * sin(TIME * 2.2 - length(place - 0.5) * 16.0) - 0.2);
	}
	seen *= 1.12 - 0.45 * edge * edge;
	ALBEDO = seen * smoothstep(0.93, 0.9, edge);
}
