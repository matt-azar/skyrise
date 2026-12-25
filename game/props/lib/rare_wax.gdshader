shader_type spatial;
// Sealing wax: a round pool with a lip, hot and then hard, and whatever was pressed in it.

uniform sampler2D seals : filter_linear_mipmap, repeat_disable; // Six in a row
uniform float which = 0.0;
uniform float pressed = 0.0;
uniform float heat = 0.0;
uniform vec3 color : source_color = vec3(0.5, 0.04, 0.05);

float height(vec2 uv) {
	vec2 at = uv * 2.0 - 1.0;
	float r = length(at);
	vec2 inside = (at / 0.74) * 0.5 + 0.5;
	float dish = smoothstep(0.80, 0.73, r) * pressed;
	float mark = (inside.x > 0.01 && inside.x < 0.99 && inside.y > 0.01 && inside.y < 0.99) ? texture(seals, vec2((inside.x + which) / 6.0, inside.y)).a : 0.0;
	return sqrt(max(1.0 - r * r, 0.0)) * 0.8 - dish * 0.35 + mark * dish * 0.34;
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float turn = atan(at.y, at.x);
	float edge = 0.93 + 0.035 * sin(turn * 3.0 + 1.0) + 0.02 * sin(turn * 7.0);
	if (length(at) > edge) discard;
	vec2 uv = (at / edge) * 0.5 + 0.5;
	float e = 0.004;
	vec2 slope = vec2(height(uv + vec2(e, 0.0)) - height(uv - vec2(e, 0.0)), height(uv + vec2(0.0, e)) - height(uv - vec2(0.0, e)));
	NORMAL = normalize(NORMAL - (TANGENT * slope.x + BINORMAL * slope.y) * 11.0);
	ALBEDO = color * (0.75 + 0.35 * height(uv));
	ROUGHNESS = mix(0.32, 0.08, heat);
	SPECULAR = 0.6;
	EMISSION = color * (0.12 + 0.5 * heat);
}
