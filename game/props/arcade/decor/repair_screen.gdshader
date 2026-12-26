shader_type spatial;
// The glass of a machine under repair. It is screen.gdshader with a picture that
// rolls, leans, or comes from chips in the wrong sockets.
render_mode unshaded, shadows_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform vec2 dots = vec2(240.0, 320.0);
uniform float curve : hint_range(0.0, 0.2) = 0.05;
uniform float lines : hint_range(0.0, 1.0) = 0.35;
uniform float glow : hint_range(0.5, 4.0) = 2.0;
// Which quarter of the picture each quarter of the screen shows. 4 is a dead chip and -1 an empty socket.
uniform vec4 quarters = vec4(0.0, 1.0, 2.0, 3.0);
uniform float roll = 0.0; // How far the picture has slipped down, in pictures.
uniform float lean = 0.0; // How often a line wraps round from top to bottom.
uniform float now = 0.0;

float hash(vec2 at) {
	vec3 p = fract(vec3(at.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	vec2 across = UV * 2.0 - 1.0;
	across *= 1.0 + curve * across.yx * across.yx;
	vec2 at = across * 0.5 + 0.5;
	vec2 edge = smoothstep(vec2(0.0), vec2(0.012), at) * smoothstep(vec2(0.0), vec2(0.012), 1.0 - at);
	vec2 from = at;
	// One frame and the dark bar under it.
	float whole = 1.0 + 0.09 * step(0.0001, abs(roll));
	from.y = fract(at.y / whole + roll) * whole;
	float bar = step(1.0, from.y);
	float slip = lean * (from.y - 0.5) + lean * 0.05 * sin(from.y * 40.0 + now * 9.0);
	from.x = fract(from.x + slip);
	float row = clamp(floor(from.y * 4.0), 0.0, 3.0);
	float chip = quarters[int(row)];
	float in_row = clamp(from.y * 4.0 - row, 0.004, 0.996);
	vec3 color = textureLod(picture, vec2(from.x, (clamp(chip, 0.0, 3.0) + in_row) * 0.25), 0.0).rgb;
	vec2 cell = floor(from * dots / vec2(8.0, 4.0));
	if (chip > 3.5) {
		float tick = floor(now * 7.0);
		float on = step(0.52, hash(cell + vec2(tick * 3.0, 0.0)));
		color = mix(vec3(0.02), vec3(hash(cell + 7.0), 0.55 * hash(cell + 19.0), hash(cell + 31.0)), on);
	} else if (chip < -0.5) {
		color = vec3(0.05, 0.02, 0.02) + vec3(0.3, 0.06, 0.04) * step(0.8, fract(from.x * dots.x / 16.0)) * step(0.5, fract(from.y * dots.y / 8.0));
	}
	color *= 1.0 - bar;
	float fine = fwidth(at.y * dots.y);
	float beam = 0.5 + 0.5 * cos(at.y * dots.y * TAU + PI);
	color *= 1.0 - lines * (1.0 - beam) * (1.0 - smoothstep(0.25, 0.6, fine));
	color *= 1.0 - 0.28 * dot(across, across);
	ALBEDO = (color * glow + vec3(0.004, 0.005, 0.007)) * edge.x * edge.y;
}
