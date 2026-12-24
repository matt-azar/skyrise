shader_type canvas_item;
// A still for the examination: a part of it, with one patch altered.

uniform sampler2D still : source_color, filter_linear, repeat_disable;
uniform vec2 middle = vec2(0.5);
uniform float share = 1.0; // Of the whole width.
uniform vec4 patch_area = vec4(0.0); // Left, top, width and height.
uniform int way = 0; // 1 mirrored, 2 dark, 3 gone.
uniform float blank = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 at = clamp(middle, vec2(share * 0.5), vec2(1.0 - share * 0.5)) + (UV - 0.5) * share;
	vec3 seen = texture(still, at).rgb;
	if (way > 0) {
		vec2 half_size = patch_area.zw * 0.5;
		vec2 center = patch_area.xy + half_size;
		vec2 away = abs(at - center) / half_size;
		float inside = 1.0 - smoothstep(0.86, 1.0, max(away.x, away.y));
		vec3 other = seen * 0.5;
		if (way == 1) {
			other = texture(still, vec2(center.x * 2.0 - at.x, at.y)).rgb;
		} else if (way == 3) {
			other = texture(still, at + vec2(center.x < 0.5 ? patch_area.z : -patch_area.z, 0.0)).rgb;
		}
		seen = mix(seen, other, inside);
	}
	float gray = dot(seen, vec3(0.3, 0.59, 0.11));
	seen = mix(vec3(gray), seen, 0.55) * vec3(0.94, 1.04, 0.98);
	seen = pow(seen, vec3(0.82)); // The stills are dark for a lit room.
	seen += (hash(floor(UV * vec2(640.0, 400.0)) + share) - 0.5) * 0.03;
	COLOR = vec4(mix(seen, vec3(0.03, 0.05, 0.045), blank), 1.0);
}
