shader_type spatial;
render_mode unshaded, shadows_disabled;
// A film on the drive-in's painted panels. With no film it is a pale wall at night.

uniform sampler2D film : source_color, filter_linear, repeat_disable, hint_default_black;
uniform float lamp = 0.0; // How bright the arc is
uniform float has_film = 0.0; // 0 is bare light
uniform float blur = 0.0; // 0 is sharp
uniform float flicker = 0.0;
uniform float cue = 0.0; // The dot in the corner, for the projectionist
uniform float shaded = 0.0;
uniform vec4 shade = vec4(0.5); // Somebody's shadow: middle, top, bottom and half width

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 picture(vec2 uv) {
	if (blur < 0.03) {
		return texture(film, uv).rgb;
	}
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		float turn = float(i) * 2.3999;
		sum += texture(film, uv + vec2(cos(turn), sin(turn) * 1.33) * sqrt((float(i) + 0.5) / 12.0) * blur * 0.045).rgb;
	}
	return sum / 12.0;
}

void fragment() {
	// Eight by five sheets of painted steel, no two quite alike
	vec2 sheet = UV * vec2(8.0, 5.0);
	vec2 edge = min(fract(sheet), 1.0 - fract(sheet)) * vec2(1.0, 1.2);
	vec2 wide = fwidth(sheet);
	float seam = 1.0 - 0.07 * (1.0 - smoothstep(0.004, 0.012 + max(wide.x, wide.y), min(edge.x, edge.y)));
	float paint = seam * (0.965 + 0.035 * hash(floor(sheet)));
	vec3 light = mix(vec3(1.0, 0.985, 0.94), picture(UV), has_film);
	vec2 dot_at = (UV - vec2(0.94, 0.075)) * vec2(1.333, 1.0);
	light = mix(light, vec3(1.0, 0.86, 0.6), cue * (1.0 - smoothstep(0.014, 0.018, length(dot_at))));
	vec2 off = abs(UV - 0.5) * 2.0;
	float gate = smoothstep(1.0, 0.985, off.x) * smoothstep(1.0, 0.98, off.y); // The black border
	light *= gate * (1.0 - 0.18 * dot(off, off) * 0.5);
	light *= 1.0 - flicker * 0.035 * hash(vec2(floor(TIME * 24.0), 3.0));
	if (shaded > 0.5) {
		float head = length((UV - vec2(shade.x, shade.y + shade.w * 0.62)) * vec2(1.333, 1.0)) - shade.w * 0.55;
		vec2 body_at = abs(UV - vec2(shade.x, shade.y + shade.w * 1.3)) * vec2(1.333, 1.0);
		float body = UV.y > shade.y + shade.w * 1.3 ? body_at.x - shade.w * 1.05 : length(body_at) - shade.w * 1.05;
		light *= 1.0 - 0.94 * (1.0 - smoothstep(-0.006, 0.02, min(head, body)));
	}
	vec3 night = vec3(0.030, 0.038, 0.052);
	ALBEDO = paint * (night + light * lamp * 1.12);
}
