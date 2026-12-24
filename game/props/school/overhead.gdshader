shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

// Up to six transparencies laid on each other, on the glass and on the screen.

uniform sampler2D sheets : source_color, filter_linear_mipmap, repeat_disable;
uniform float laid[6];
uniform vec2 slid[6];
uniform float blur = 0.0;
uniform float power = 1.0;
uniform vec3 tint : source_color = vec3(1.0, 0.95, 0.83);

void fragment() {
	vec3 light = tint;
	for (int i = 0; i < 6; i++) {
		if (laid[i] > 0.5) {
			vec2 at = UV - slid[i];
			vec2 inside = step(vec2(0.004), at) * step(at, vec2(0.996));
			vec2 cell = vec2(float(i % 3), float(i / 3));
			vec3 ink = textureLod(sheets, (cell + clamp(at, 0.004, 0.996)) / vec2(3.0, 2.0), blur).rgb;
			light *= mix(vec3(0.86), ink, inside.x * inside.y);
		}
	}
	vec2 edge = smoothstep(vec2(0.0), vec2(0.012 + blur * 0.012), UV) * smoothstep(vec2(0.0), vec2(0.012 + blur * 0.012), 1.0 - UV);
	float shine = 1.0 - 0.35 * length(UV - 0.5);
	ALBEDO = light * shine * power;
	ALPHA = edge.x * edge.y;
}
